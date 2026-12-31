-- Every sound is synthesized at startup. Sound repeats what the board shows; the game must work muted.
local graph = require("graph")

local sound = {}

local RATE = 22050
local TAU = 2 * math.pi

-- All levels in one place. Sounds that overlap must sum to under 1, or they will clip.
local VOLUME = {
    drone = 0.09, bus = 0.13, bounce = 0.035, snag = 0.1, -- bus and bounce: all their voices together
    hop = 0.12, click = 0.12, clack = 0.3, tick = 0.18, thwip = 0.35, clunk = 0.7,
    rune1 = 0.09, rune2 = 0.12, rune4 = 0.05, rune8 = 0.03, live0 = 0.06,
}
for _, layer in ipairs({ 1, 2, 4, 8 }) do VOLUME["live" .. layer] = VOLUME["rune" .. layer] end
local DRONES, BOUNCES = 6, 3 -- how many drones, and versions of each layer's bounces, there are
local HOLD, BLEND = { 60, 120 }, 20 -- how long a drone plays before the next, and how slowly that one takes over

local sources, undos = {}, {}
local last = "click"
local stuck, snagWait = false, 0 -- stuck: a jam feeds an altar
local ducked, voices = 0, {} -- voices: how many altars hold each layer
local bag, drone, coming, blend, hold = {}, nil, nil, 0, 0 -- drones left in the shuffle, the one playing, the next one
local moods = {} -- by layer: when an altar's voice bounces next, and how loud its hum is now and is heading for
local DEAD = 0.08 -- how long an empty rune cuts the drone

-- Fills a buffer from wave(t). One-shots get a tiny fade at each end so they never pop.
local function synth(seconds, wave, loop)
    local n = math.floor(seconds * RATE)
    local data = love.sound.newSoundData(n, RATE, 16, 1)
    for i = 0, n - 1 do
        local fade = loop and 1 or math.min(1, i / 10, (n - 1 - i) / 60)
        data:setSample(i, math.max(-1, math.min(1, wave(i / RATE) * fade)))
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
        clunk = synth(1.1, function(t)
            return 0.45 * ring(55, 4, t) + 0.25 * ring(83, 5, t) + 0.2 * ring(147, 7, t) + 0.15 * ring(211, 9, t)
                + 0.3 * burst(70, t)
        end),

        -- Soft and round, like a finger on a pipe. Not wood, which would mean a diamond.
        hop = synth(0.22, function(t) return (0.6 * ring(196, 18, t) + 0.3 * ring(392, 30, t)) * math.min(1, t / 0.004) end),

        rune1 = synth(0.02, function(t) return burst(350, t) end),
        rune2 = synth(0.2, function(t) return 0.7 * ring(245, 30, t) + 0.25 * ring(676, 60, t) end),
        rune4 = synth(0.28, function(t)
            local flicker = sin(23, t) + sin(37, t) > -0.6 and 1 or 0.25
            return (sin(110, t) >= 0 and 0.7 or -0.7) * flicker
        end),
        rune8 = synth(0.35, function(t) return 0.7 * math.sin(TAU * 2400 * t + 5 * sin(6, t)) end),
    }

    -- The room's drones, all low and uneasy. Small speakers can only play the parts from 100 Hz up. Every pitch is a
    -- multiple of 0.5 Hz, so that the loops join up, and pairs that are nearly the same beat slowly.
    for i, parts in ipairs({
        { { 50, 0.5 }, { 100, 0.3 }, { 150, 0.15 } }, -- the mains
        { { 55, 0.4 }, { 82.5, 0.2 }, { 110, 0.2 }, { 110.5, 0.2 } }, -- two generators, slightly apart
        { { 65, 0.4 }, { 130, 0.2 }, { 130.5, 0.15 }, { 195, 0.12 } }, -- a pipe, somewhere
        { { 43.5, 0.4 }, { 103.5, 0.25 }, { 146.5, 0.12 }, { 147, 0.12 } }, -- something out of tune
        { { 73.5, 0.45 }, { 110, 0.12 }, { 147, 0.2 }, { 220.5, 0.08 } }, -- a hollow machine
    }) do
        data["drone" .. i] = synth(2, function(t)
            local sum = 0
            for _, part in ipairs(parts) do sum = sum + part[2] * sin(part[1], t) end
            return sum
        end, true)
    end
    -- The last is air in a shaft: muffled noise. The second time round, the filter starts as it ended, so it joins up.
    local air, near, far, most = {}, 0, 0, 0
    for i = 0, 4 * RATE - 1 do air[i] = noise() end
    for pass = 1, 2 do
        for i = 0, 4 * RATE - 1 do
            near = near + 0.04 * (air[i] - near)
            far = far + 0.04 * (near - far)
            if pass == 2 then air[i], most = far, math.max(most, math.abs(far)) end
        end
    end
    data["drone" .. DRONES] = synth(4, function(t) return 0.9 / most * air[math.floor(t * RATE + 0.5)] end, true)

    -- The bus has a voice for each layer: a comb-filtered hum at its own pitch, and the layer's own sound bouncing
    -- like a dropped ball, each gap shorter than the one before. No two versions fall quite alike.
    for layer, hz in pairs({ [1] = 107, [2] = 75, [4] = 56.5, [8] = 151 }) do
        data["bus" .. layer] = synth(2, function(t)
            local sum = 0
            local delay = 0.004 + 0.002 * sin(0.5, t) -- the comb sweeps once per loop
            for k = 1, 8 do sum = sum + sin(hz * k, t) * math.cos(math.pi * hz * k * delay) / k * 0.25 end
            return sum
        end, true)

        local hit = data["rune" .. layer]
        local length = math.min(hit:getSampleCount(), math.floor(0.05 * RATE))
        -- Muffled, as if through a wall, so that the crisp bounces of a rune being pointed at stand out.
        local soft, level = {}, 0
        for s = 0, length - 1 do
            level = level + 0.3 * (hit:getSample(s) - level)
            soft[s] = level * (1 - s / length)
        end
        for version = 1, BOUNCES do
            local bounced, peak = {}, 0
            local at, gap = 0, 0.1 + rng:random() * 0.08
            for i = 1, 3 + version do
                local loud = 0.75 ^ i * (0.8 + 0.4 * rng:random())
                for s = 0, length - 1 do
                    local n = math.floor(at * RATE) + s
                    bounced[n] = (bounced[n] or 0) + loud * soft[s]
                    peak = math.max(peak, math.abs(bounced[n]))
                end
                at, gap = at + gap, gap * (0.6 + 0.2 * rng:random())
            end
            data["bounce" .. layer .. version] = synth(at + 0.06, function(t)
                return 0.8 / peak * (bounced[math.floor(t * RATE + 0.5)] or 0)
            end)
        end
    end

    -- A jam: tape that catches and slips, never evenly.
    for version = 1, 3 do
        local starts, at = {}, 0
        for i = 1, 4 + version do starts[i] = at at = at + 0.025 + rng:random() ^ 2 * 0.13 end
        data["snag" .. version] = synth(at + 0.05, function(t)
            local sum = 0
            for i, start in ipairs(starts) do
                sum = sum + 0.45 * burst(260, t - start) + 0.3 * ring(150 + 23 * i, 90, t - start)
            end
            return sum
        end)
    end

    -- A rune that can't change is cut short. One that can also bounces, quieter and quicker each time. The bounces
    -- must stay too far apart to blur into a note.
    for _, layer in ipairs({ 1, 2, 4, 8 }) do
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
        -- An empty rune that can change: dead air, then a dot's bounces without the dot.
        if layer == 1 then data.live0 = synth(0.4, bounces) end
    end

    local reversed = {}
    for name, d in pairs(data) do
        if not name:match("^drone") and not name:match("^bus") and not name:match("^bounce") and not name:match("^snag") then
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

-- The next drone, shuffled: none follows itself, and none is left out for long.
local function draw()
    if #bag == 0 then
        for i = 1, DRONES do
            if i ~= drone then table.insert(bag, i) end
        end
    end
    return table.remove(bag, love.math.random(#bag))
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
        if name:match("^bus") or name:match("^drone") then source:setLooping(true) end
        if name:match("^bus") then source:play() end
    end
    drone, hold = draw(), between(HOLD[1], HOLD[2])
    sources["drone" .. drone]:play()
    for _, layer in ipairs({ 1, 2, 4, 8 }) do moods[layer] = { wait = 0, hum = 1, to = 1 } end
end

function sound.play(name, pitch)
    sources[name]:stop()
    sources[name]:setPitch(pitch or 1)
    sources[name]:play()
    last = name
end

-- The start of the last sound, backwards.
function sound.undo()
    undos[last]:stop()
    undos[last]:play()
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

-- One texture per layer. Zero is dead air. live: the rune can change, so it bounces.
function sound.rune(value, live)
    sources.live0:stop()
    for _, layer in ipairs({ 1, 2, 4, 8 }) do
        sources["rune" .. layer]:stop()
        sources["live" .. layer]:stop()
        if graph.has(value, layer) then sound.play((live and "live" or "rune") .. layer) end
    end
    if value > 0 then return end
    sound.duck(DEAD)
    if live then sources.live0:play() end -- not sound.play: undo should still repeat the last action
end

-- The bus sounds while any altar still holds layers, with a voice for each. Two altars holding the same one drive
-- its voice higher and faster.
-- jam: some altar is fed by a jammed rune. The hum holds taut, and only the snags break it.
function sound.residue(altars, jam)
    voices, stuck = {}, jam
    for _, value in ipairs(altars) do
        for _, layer in ipairs({ 1, 2, 4, 8 }) do
            if graph.has(value, layer) then voices[layer] = (voices[layer] or 0) + 1 end
        end
    end
    for layer, count in pairs(voices) do sources["bus" .. layer]:setPitch(1 + 0.25 * (count - 1)) end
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
            coming, hold = draw(), between(HOLD[1], HOLD[2])
            sources["drone" .. coming]:play()
        end
    end
    -- Two different sounds blend evenly when their squares add up to one.
    sources["drone" .. drone]:setVolume(on and VOLUME.drone * math.cos(blend * math.pi / 2) or 0)
    if coming then sources["drone" .. coming]:setVolume(on and VOLUME.drone * math.sin(blend * math.pi / 2) or 0) end

    local count = 0
    for _ in pairs(voices) do count = count + 1 end
    for _, layer in ipairs({ 1, 2, 4, 8 }) do
        local mood, many = moods[layer], voices[layer]
        local share = on and many and 1 / math.sqrt(count) or 0
        -- The hum swells and sinks, and bounces come when they like: at times in a flurry, at times not for a while.
        if math.abs(mood.to - mood.hum) < 0.02 then mood.to = between(0.35, 1) end
        mood.hum = mood.hum + (mood.to > mood.hum and 1 or -1) * math.min(0.15 * dt, math.abs(mood.to - mood.hum))
        sources["bus" .. layer]:setVolume(share * VOLUME.bus * (stuck and 0.6 or mood.hum))
        mood.wait = mood.wait - dt
        if many and on and not stuck and mood.wait <= 0 then
            local version = love.math.random(BOUNCES)
            local source = sources["bounce" .. layer .. version]
            mood.loud = between(0.5, 1)
            source:stop()
            source:setPitch((1 + 0.25 * (many - 1)) * between(0.94, 1.06))
            source:play()
            mood.wait = (love.math.random() < 0.25 and between(0.5, 0.8) or between(1.2, 4)) / many
        end
        for version = 1, BOUNCES do
            sources["bounce" .. layer .. version]:setVolume(share * VOLUME.bounce * (mood.loud or 1))
        end
    end
    snagWait = snagWait - dt
    if stuck and on and snagWait <= 0 then
        local source = sources["snag" .. love.math.random(3)]
        source:stop()
        source:setPitch(between(0.85, 1.1))
        source:setVolume(VOLUME.snag * between(0.5, 1))
        source:play()
        snagWait = between(1.5, 5)
    end
    ducked = math.max(0, ducked - dt)
end

return sound
