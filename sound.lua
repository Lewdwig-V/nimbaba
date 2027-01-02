-- Every sound is synthesized at startup. Sound repeats what the board shows; the game must work muted.
local graph = require("graph")

local sound = {}

local RATE = 22050
local LOW = 8000 -- enough for the drones, and the bus, which would take a phone seconds longer to make at the full rate
local TAU = 2 * math.pi

-- All levels in one place. Sounds that overlap must sum to under 1, or they will clip.
local VOLUME = {
    drone = 0.072, bus = 0.09, bounce = 0.0585, -- bus and bounce: all their voices together
    static = 0.05, tone = 0.07, mutter = 0.2, -- during a memory, when the drone and the bus are silent
    hop = 0.12, click = 0.12, clack = 0.3, tick = 0.18, thwip = 0.35, clunk = 0.7,
    rune0 = 0.128, rune1 = 0.09, rune2 = 0.12, rune4 = 0.05, rune8 = 0.03,
}
for _, layer in ipairs({ 0, 1, 2, 4, 8 }) do VOLUME["live" .. layer] = VOLUME["rune" .. layer] end
local DRONES, BOUNCES = 12, 3 -- how many drones, and versions of each layer's bounces, there are
local HOLD, BLEND = { 20, 40 }, 6 -- how long a drone plays before the next, and how slowly that one takes over

local sources, undos = {}, {}
local last = "click"
local ducked = 0
local runes, said, wait, loud = {}, 0, 0, 1 -- what the altars show, unless empty, and the one being heard
local strain = 1 -- how far the hum is pushed up
local bag, drone, coming, blend, hold = { [0] = {}, {}, last = {} }, nil, nil, 0, 0 -- drones left in the shuffle, by sort, the one playing, the next one
local moods = {} -- by layer: how loud the bus's hum is now and is heading for, and how far it has faded in

-- Fills a buffer from wave(t). One-shots get a tiny fade at each end so they never pop.
local function synth(seconds, wave, loop, rate)
    rate = rate or RATE
    local n = math.floor(seconds * rate)
    local data = love.sound.newSoundData(n, rate, 16, 1)
    for i = 0, n - 1 do
        local fade = loop and 1 or math.min(1, i / 10, (n - 1 - i) / 60)
        data:setSample(i, math.max(-1, math.min(1, wave(i / rate) * fade)))
    end
    return data
end

-- Raw sound data by name, plus the reversed version of each one-shot for undo. Needs no audio device.
function sound.build()
    local rng = love.math.newRandomGenerator(1)
    local function noise() return rng:random() * 2 - 1 end
    local function sin(hz, t) return math.sin(TAU * hz * t) end
    local function ring(hz, decay, t) return t < 0 and 0 or sin(hz, t) * math.exp(-decay * t) end
    local function burst(decay, t) return t < 0 and 0 or noise() * math.exp(-decay * t) end

    local data = {
        click = synth(0.03, function(t) return 0.5 * burst(900, t) + 0.6 * ring(1800, 400, t) end),
        -- Two hits: the solenoid throws, then seats.
        clack = synth(0.13, function(t)
            return 0.5 * burst(300, t) + 0.5 * ring(180, 60, t)
                + 0.3 * burst(400, t - 0.03) + 0.3 * ring(260, 70, t - 0.03)
        end),
        tick = synth(0.06, function(t) return 0.7 * ring(620, 80, t) + 0.3 * burst(700, t) end),
        -- An implosion: it swells, then stops dead.
        thwip = synth(0.12, function(t)
            return (t / 0.12) ^ 3 * (0.5 * noise() + 0.5 * math.sin(TAU * (300 * t + 5000 * t * t)))
        end),
        -- An altar saying a letter, grudgingly: low, rough, and sagging as it goes. Small speakers need the upper parts.
        mutter = synth(0.24, function(t)
            local turn, sum = TAU * (98 * t - 70 * t * t), 0
            for k = 1, 6 do sum = sum + math.sin(turn * k) / k end
            return 0.42 * sum * (0.75 + 0.25 * sin(27, t)) * math.min(1, t / 0.015, (0.24 - t) / 0.12)
        end),
        clunk = synth(1.1, function(t)
            return 0.45 * ring(55, 4, t) + 0.25 * ring(83, 5, t) + 0.2 * ring(147, 7, t) + 0.15 * ring(211, 9, t)
                + 0.3 * burst(70, t)
        end),

        -- Soft and round, like a finger on a pipe. Not wood, which would mean a diamond.
        hop = synth(0.22, function(t) return (0.6 * ring(196, 18, t) + 0.3 * ring(392, 30, t)) * math.min(1, t / 0.004) end),

        -- Nothing: a beep from several rooms away. It was silence, drone and all, but that sounded like a fault.
        rune0 = synth(0.08, function(t)
            return (0.55 * sin(87.5, t) + 0.35 * sin(175, t) + 0.1 * sin(262.5, t)) * math.min(1, t / 0.012, (0.08 - t) / 0.03)
        end),
        rune1 = synth(0.02, function(t) return burst(350, t) end),
        rune2 = synth(0.2, function(t) return 0.7 * ring(245, 30, t) + 0.25 * ring(676, 60, t) end),
        rune4 = synth(0.28, function(t)
            local flicker = sin(23, t) + sin(37, t) > -0.6 and 1 or 0.25
            return (sin(110, t) >= 0 and 0.7 or -0.7) * flicker
        end),
        rune8 = synth(0.35, function(t) return 0.7 * math.sin(TAU * 2400 * t + 5 * sin(6, t)) end),
    }

    -- The room's drones, all low and uneasy. Small speakers can only play the parts from 100 Hz up, so each needs something
    -- there to know it by. Every pitch is a multiple of 0.5 Hz, and every swell of 0.25 Hz, so that the loops join up.
    local function chord(parts, t)
        local sum = 0
        for _, part in ipairs(parts) do sum = sum + part[2] * sin(part[1], t) end
        return sum
    end
    local function swell(hz, low, t, phase) return low + (1 - low) * (0.5 - 0.5 * math.cos(TAU * (hz * t + (phase or 0)))) end
    -- Four seconds of noise around a pitch that may drift. The second time round, the filter starts as it ended, so it joins up.
    local function air(damping, pitch)
        local raw, out, low, band, most = {}, {}, 0, 0, 0
        for i = 0, 4 * LOW - 1 do raw[i] = noise() end
        for pass = 1, 2 do
            for i = 0, 4 * LOW - 1 do
                local f = 2 * math.sin(math.pi * pitch(i / LOW) / LOW)
                low = low + f * band
                band = band + f * (raw[i] - low - damping * band)
                if pass == 2 then out[i], most = low, math.max(most, math.abs(low)) end
            end
        end
        return function(t) return out[math.floor(t * LOW + 0.5)] / most end
    end
    local shaft = air(1.4, function() return 170 end)
    local blades = air(0.7, function() return 750 end)
    local crack = air(0.06, function(t) return 430 + 45 * sin(0.25, t) + 20 * sin(0.75, t) end)
    -- Odd ones hold still, even ones move: the shuffle goes from one sort to the other, so that every change is heard.
    -- The first number evens out how loud they seem, on small speakers and big ones.
    for i, d in ipairs({
        -- The mains, with a buzz.
        { 0.63, function(t) return chord({ { 50, 0.3 }, { 100, 0.3 }, { 150, 0.15 }, { 250, 0.1 }, { 350, 0.08 }, { 450, 0.06 } }, t) end },
        -- Air in a shaft, in gusts.
        { 0.77, function(t) return shaft(t) * swell(0.25, 0.35, t) end },
        -- Something out of tune.
        { 0.86, function(t) return chord({ { 43.5, 0.3 }, { 103.5, 0.25 }, { 146.5, 0.2 }, { 207.5, 0.12 }, { 293.5, 0.08 } }, t) end },
        -- A pump.
        { 0.97, function(t) return chord({ { 55, 0.15 }, { 110, 0.2 }, { 165, 0.2 }, { 220, 0.2 }, { 275, 0.12 } }, t) * swell(1.5, 0.4, t) ^ 2 end },
        -- A hollow machine: an open fifth.
        { 0.90, function(t) return chord({ { 73.5, 0.35 }, { 110, 0.2 }, { 147, 0.2 }, { 220.5, 0.15 } }, t) end },
        -- A big fan, somewhere behind a grille.
        { 0.27, function(t) return 0.6 * blades(t) * swell(5, 0.5, t) + 0.25 * sin(90, t) + 0.1 * sin(180, t) end },
        -- Metal that has been struck, and hasn't stopped.
        { 0.54, function(t) return chord({ { 69.5, 0.25 }, { 191.5, 0.2 }, { 313, 0.13 }, { 509.5, 0.06 } }, t) end },
        -- Two generators, slightly apart.
        { 0.57, function(t) return chord({ { 55, 0.15 }, { 110, 0.1 }, { 111, 0.1 }, { 220, 0.16 }, { 222, 0.16 }, { 330, 0.08 }, { 333, 0.08 } }, t) end },
        -- A pipe, somewhere.
        { 0.68, function(t) return chord({ { 65, 0.35 }, { 130, 0.3 }, { 390, 0.1 } }, t) end },
        -- Wind in a crack.
        { 0.34, function(t) return crack(t) * swell(0.25, 0.3, t, 0.75) end },
        -- A transformer.
        { 0.40, function(t) return chord({ { 60, 0.2 }, { 120, 0.15 }, { 240, 0.2 }, { 360, 0.14 }, { 480, 0.07 }, { 600, 0.05 } }, t) end },
        -- A siren, far below.
        { 0.98, function(t) return (0.5 * math.sin(TAU * 82 * t + 24 * sin(0.25, t)) + 0.35 * math.sin(TAU * 164 * t + 48 * sin(0.25, t))
            + 0.1 * math.sin(TAU * 328 * t + 96 * sin(0.25, t))) * swell(0.25, 0.5, t) end },
    }) do
        data["drone" .. i] = synth(i % 2 == 0 and 4 or 2, function(t) return d[1] * d[2](t) end, true, LOW)
    end

    -- For the memories. The tone has the shape of the trace on the scope.
    local hiss = {}
    for i = 0, LOW - 1 do hiss[i] = 0.6 * noise() * (noise() > 0.9 and 1 or 0.35) end
    hiss[LOW - 1] = hiss[0]
    data.static = synth(1, function(t) return hiss[math.floor(t * LOW + 0.5)] end, true, LOW)
    data.tone = synth(1, function(t) return 0.8 * sin(110, t) + 0.15 * sin(220, t) end, true, LOW)

    -- The bus has a voice for each layer: a comb-filtered hum at its own pitch, and the layer's own sound bouncing
    -- like a dropped ball, each gap shorter than the one before. No two versions fall quite alike, but the layers of one
    -- rune fall together.
    local falls = {}
    for version = 1, BOUNCES do
        falls[version] = {}
        local at, gap = 0, 0.12 + rng:random() * 0.08
        for i = 1, 3 + version do
            falls[version][i] = { at, 0.75 ^ i * (0.8 + 0.4 * rng:random()) }
            at, gap = at + gap, gap * (0.6 + 0.2 * rng:random())
        end
    end
    for layer, hz in pairs({ [1] = 56.5, [2] = 75, [4] = 107, [8] = 151 }) do
        data["bus" .. layer] = synth(2, function(t)
            local sum = 0
            local delay = 0.004 + 0.002 * sin(0.5, t) -- the comb sweeps once per loop
            for k = 1, 8 do sum = sum + sin(hz * k, t) * math.cos(math.pi * hz * k * delay) / k * 0.25 end
            return sum
        end, true, LOW)

        local hit = data["rune" .. layer]
        local length = math.min(hit:getSampleCount(), math.floor(0.08 * RATE)) -- as long as when a rune is pointed at
        -- A little muffled, as if through a wall, so that the crisp bounces of a rune being pointed at stand out.
        local soft, level = {}, 0
        for s = 0, length - 1 do
            level = level + 0.6 * (hit:getSample(s) - level)
            soft[s] = level * (1 - s / length)
        end
        for version = 1, BOUNCES do
            local bounced, peak = {}, 0
            local fall = falls[version]
            for _, hop in ipairs(fall) do
                for s = 0, length - 1 do
                    local n = math.floor(hop[1] * RATE) + s
                    bounced[n] = (bounced[n] or 0) + hop[2] * soft[s]
                    peak = math.max(peak, math.abs(bounced[n]))
                end
            end
            data["bounce" .. layer .. version] = synth(fall[#fall][1] + 0.1, function(t)
                return 0.8 / peak * (bounced[math.floor(t * RATE + 0.5)] or 0)
            end)
        end
    end

    -- A rune that can't change is cut short. One that can also bounces, quieter and quicker each time. The bounces
    -- must stay too far apart to blur into a note.
    for _, layer in ipairs({ 0, 1, 2, 4, 8 }) do
        local full = data["rune" .. layer]
        local length = math.min(full:getSampleCount() / RATE, 0.08)
        local function hit(t)
            local i = math.floor(t * RATE + 0.5)
            if i < 0 or i >= length * RATE - 0.5 then return 0 end
            return full:getSample(i) * math.min(1, (length * RATE - i) / 60)
        end
        local function bounces(t)
            return 0.5 * hit(t - 0.1) + 0.3 * hit(t - 0.18) + 0.18 * hit(t - 0.24) + 0.1 * hit(t - 0.285)
        end
        -- Made as loops, which skips the usual fade: fading the start twice would dull the click.
        data["rune" .. layer] = synth(length, hit, true)
        data["live" .. layer] = synth(0.4, function(t) return hit(t) + bounces(t) end, true)
    end

    local reversed = {}
    for name, d in pairs(data) do
        if not name:match("^drone") and not name:match("^bus") and not name:match("^bounce") and name ~= "static" and name ~= "tone" then
            local n = math.min(d:getSampleCount(), math.floor(0.15 * RATE))
            reversed[name] = synth(n / RATE, function(t)
                local i = math.floor(t * RATE + 0.5)
                local squeak = 0.12 * math.sin(TAU * (900 * t + 3000 * t * t))
                return 0.8 * d:getSample(math.max(0, n - 1 - i)) + squeak
            end)
        end
    end
    return data, reversed
end

-- The next drone, shuffled: always one of the other sort, and none is left out for long.
function sound.draw()
    local sort = bag.last[1] == bag.now and 0 or 1
    if #bag[sort] == 0 then
        for i = 1, DRONES do
            if i % 2 == sort and i ~= bag.last[sort] then table.insert(bag[sort], i) end
        end
    end
    local next = table.remove(bag[sort], love.math.random(#bag[sort]))
    bag.last[sort], bag.now = next, next
    return next
end

local function between(low, high) return low + (high - low) * love.math.random() end

function sound.load()
    local data, reversed = sound.build()
    for name, d in pairs(data) do
        sources[name] = love.audio.newSource(d)
        sources[name]:setVolume(VOLUME[name] or 0) -- the drones and the bus are set in update
    end
    for name, d in pairs(reversed) do
        undos[name] = love.audio.newSource(d)
        undos[name]:setVolume(VOLUME[name])
    end
    for name, source in pairs(sources) do
        if name:match("^bus") or name:match("^drone") or name == "static" or name == "tone" then source:setLooping(true) end
        if name:match("^bus") then source:play() end
    end
    drone, hold = sound.draw(), between(HOLD[1], HOLD[2])
    sources["drone" .. drone]:play()
    for _, layer in ipairs({ 1, 2, 4, 8 }) do moods[layer] = { hum = 1, to = 1, near = 0 } end
end

function sound.play(name, pitch)
    sources[name]:stop()
    sources[name]:setPitch(pitch or 1)
    sources[name]:play()
    last = name
end

-- The start of a sound, backwards: the last one, or the one named.
function sound.undo(name)
    undos[name or last]:stop()
    undos[name or last]:play()
end

-- A solved room's runes hop, on beat 0 or 1. It quietens over some seconds, for players who stay to think.
-- Not sound.play: undo should still repeat the last action.
function sound.hop(beat, rest)
    sources.hop:stop()
    sources.hop:setPitch(beat == 1 and 4 / 3 or 1)
    sources.hop:setVolume(VOLUME.hop * math.max(0.35, 1 - rest / 12))
    sources.hop:play()
end

-- Cut the drone and the bus for a moment.
function sound.duck(seconds)
    ducked = math.max(ducked, seconds)
end

-- A memory's static and its tone, by how loud, or silence. They stop, and don't just fade, so that phones can rest.
function sound.recall(static, tone, pitch)
    for name, loud in pairs({ static = static or 0, tone = tone or 0 }) do
        local source = sources[name]
        source:setVolume(VOLUME[name] * loud)
        if loud == 0 then source:stop() elseif not source:isPlaying() then source:play() end
    end
    if pitch then sources.tone:setPitch(pitch) end
end

-- One texture per layer, and one for zero. live: the rune can change, so it bounces.
function sound.rune(value, live)
    for _, layer in ipairs({ 0, 1, 2, 4, 8 }) do
        sources["rune" .. layer]:stop()
        sources["live" .. layer]:stop()
        if layer == 0 and value == 0 or layer > 0 and graph.has(value, layer) then sound.play((live and "live" or "rune") .. layer) end
    end
end

-- The bus sounds while any altar still holds a rune. It only ever says one that an altar shows: a dot on one altar and
-- a diamond on another must not sound like a diamond with a dot.
function sound.residue(altars)
    runes = {}
    local still = false
    for _, value in ipairs(altars) do
        if value > 0 then table.insert(runes, value) end
        still = still or value == said
    end
    if still then return end
    said, wait = runes[1] and runes[love.math.random(#runes)] or 0, 0.3
    for name, source in pairs(sources) do if name:match("^bounce") then source:stop() end end
end

-- low: the drone drops an octave once the door is open.
function sound.power(low)
    for i = 1, DRONES do sources["drone" .. i]:setPitch(low and 0.5 or 1) end
end

function sound.update(dt)
    local on = ducked <= 0
    if coming then
        blend = blend + dt / BLEND
        if blend >= 1 then
            sources["drone" .. drone]:stop()
            drone, coming, blend = coming, nil, 0
        end
    else
        hold = hold - dt
        if hold <= 0 then
            coming, hold = sound.draw(), between(HOLD[1], HOLD[2])
            sources["drone" .. coming]:play()
        end
    end
    -- Two different sounds blend evenly when their squares add up to one.
    sources["drone" .. drone]:setVolume(on and VOLUME.drone * math.cos(blend * math.pi / 2) or 0)
    if coming then sources["drone" .. coming]:setVolume(on and VOLUME.drone * math.sin(blend * math.pi / 2) or 0) end

    local speaking = on and runes[1]
    if speaking then
        wait = wait - dt
        if wait <= 0 then
            -- Bounces come when they like: at times in a flurry, at times not for a while. But one rune at a time.
            said, loud = runes[love.math.random(#runes)], between(0.6, 1)
            wait = love.math.random() < 0.25 and between(0.7, 1) or between(1.2, 4)
            local version, pitch = love.math.random(BOUNCES), between(0.97, 1.03)
            for _, layer in ipairs({ 1, 2, 4, 8 }) do
                local source = sources["bounce" .. layer .. version]
                source:stop()
                source:setPitch(pitch)
                if graph.has(said, layer) then source:play() end
            end
        end
    end
    local count, top = 0, 1
    for _, layer in ipairs({ 1, 2, 4, 8 }) do
        if graph.has(said, layer) then count, top = count + 1, layer end
    end
    -- The bigger the rune, the higher the hum: the altar grumbles as it gets further from a ring. Each layer hums higher
    -- than the one below, and those below push it up, but never as far as the next.
    if said > 0 then strain = strain + (1 + 0.25 * (said - top) / top - strain) * math.min(1, 4 * dt) end
    for _, layer in ipairs({ 1, 2, 4, 8 }) do
        local mood = moods[layer]
        local share = speaking and 1 / math.sqrt(math.max(1, count)) or 0
        -- The hum swells and sinks, and passes from one rune to the next.
        if math.abs(mood.to - mood.hum) < 0.02 then mood.to = between(0.35, 1) end
        mood.hum = mood.hum + (mood.to > mood.hum and 1 or -1) * math.min(0.15 * dt, math.abs(mood.to - mood.hum))
        mood.near = math.max(0, math.min(1, mood.near + (graph.has(said, layer) and 2 or -2) * dt))
        sources["bus" .. layer]:setPitch(strain)
        sources["bus" .. layer]:setVolume(share * VOLUME.bus * mood.hum * mood.near)
        for version = 1, BOUNCES do
            sources["bounce" .. layer .. version]:setVolume(share * VOLUME.bounce * loud)
        end
    end
    ducked = math.max(0, ducked - dt)
end

return sound
