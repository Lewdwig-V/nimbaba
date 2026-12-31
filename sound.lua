-- Every sound is synthesized at startup. Sound repeats what the board shows; the game must work muted.
local graph = require("graph")

local sound = {}

local RATE = 22050
local TAU = 2 * math.pi

-- All levels in one place. Sounds that overlap must sum to under 1, or they will clip.
local VOLUME = {
    hum = 0.09, bus = 0.13, -- bus: all its voices together
    hop = 0.12, click = 0.12, clack = 0.3, tick = 0.18, thwip = 0.35, clunk = 0.7,
    rune1 = 0.09, rune2 = 0.12, rune4 = 0.05, rune8 = 0.03, live0 = 0.06,
}
for _, layer in ipairs({ 1, 2, 4, 8 }) do VOLUME["live" .. layer] = VOLUME["rune" .. layer] end
local LOOPS = { hum = true, bus1 = true, bus2 = true, bus4 = true, bus8 = true }

local sources, undos = {}, {}
local last = "click"
local ducked, voices = 0, {} -- voices: how many altars hold each layer
local DEAD = 0.08 -- how long an empty rune cuts the hum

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
        -- Mains hum. The 100 and 150 Hz parts are what small speakers can actually play.
        hum = synth(1, function(t) return 0.5 * sin(50, t) + 0.3 * sin(100, t) + 0.15 * sin(150, t) end, true),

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

    -- The bus has a voice for each layer: a comb-filtered hum at its own pitch, and the layer's own sound bouncing
    -- like a dropped ball, each gap shorter than the one before.
    for layer, hz in pairs({ [1] = 107, [2] = 75, [4] = 56.5, [8] = 151 }) do
        local hit, bounced = data["rune" .. layer], {}
        local length = math.min(hit:getSampleCount(), math.floor(0.05 * RATE))
        -- Muffled, as if through a wall, so that the crisp bounces of a rune being pointed at stand out.
        local soft, level = {}, 0
        for s = 0, length - 1 do
            level = level + 0.3 * (hit:getSample(s) - level)
            soft[s] = level * (1 - s / length)
        end
        for _, start in ipairs({ 0.13, 0.9, 1.38 }) do
            local at, gap = start, 0.12 + rng:random() * 0.03
            for i = 1, 6 do
                for s = 0, length - 1 do
                    local n = math.floor(at * RATE) + s
                    bounced[n] = (bounced[n] or 0) + 0.35 * 0.75 ^ i * soft[s]
                end
                at, gap = at + gap, gap * 0.7
            end
        end
        data["bus" .. layer] = synth(2, function(t)
            local sum = 0
            local delay = 0.004 + 0.002 * sin(0.5, t) -- the comb sweeps once per loop
            for k = 1, 8 do sum = sum + sin(hz * k, t) * math.cos(math.pi * hz * k * delay) / k * 0.25 end
            return sum + (bounced[math.floor(t * RATE + 0.5)] or 0)
        end, true)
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
        if not LOOPS[name] then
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

function sound.load()
    local data, reversed = sound.build()
    for name, d in pairs(data) do
        sources[name] = love.audio.newSource(d)
        sources[name]:setVolume(VOLUME[name] or 0) -- the bus is set in update
    end
    for name, d in pairs(reversed) do
        undos[name] = love.audio.newSource(d)
        undos[name]:setVolume(VOLUME[name])
    end
    for name in pairs(LOOPS) do
        sources[name]:setLooping(true)
        sources[name]:setVolume(0)
        sources[name]:play()
    end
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

-- Cut the room's hum for a moment.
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

-- The bus hums while any altar still holds layers, with a voice for each. Two altars holding the same one drive
-- its voice higher and faster.
function sound.residue(altars)
    voices = {}
    for _, value in ipairs(altars) do
        for _, layer in ipairs({ 1, 2, 4, 8 }) do
            if graph.has(value, layer) then voices[layer] = (voices[layer] or 0) + 1 end
        end
    end
    for layer, count in pairs(voices) do sources["bus" .. layer]:setPitch(1 + 0.25 * (count - 1)) end
end

-- low: the hum drops an octave once the door is open.
function sound.power(low)
    sources.hum:setPitch(low and 0.5 or 1)
end

function sound.update(dt)
    local on = ducked <= 0
    sources.hum:setVolume(on and VOLUME.hum or 0)
    local count = 0
    for _ in pairs(voices) do count = count + 1 end
    for _, layer in ipairs({ 1, 2, 4, 8 }) do
        sources["bus" .. layer]:setVolume(on and voices[layer] and VOLUME.bus / math.sqrt(count) or 0)
    end
    ducked = math.max(0, ducked - dt)
end

return sound
