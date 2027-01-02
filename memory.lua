-- Every five rooms, a dead sector comes back: a trace on a scope drifts until it locks onto the one behind it, and then it
-- reads out a pair of runes and a line from the altars, in the invented script. The sound is the trace and the letters, read
-- aloud. Placeholders, until the writing pass.
local sound = require("sound")

local memory = {}

-- In order, three to a world. at: coordinates, each used once. Section 7 of DESIGN.md says which one never is.
memory.all = {
    { at = { 1, 0 }, line = "That took you long enough" },
    { at = { 1, 2 }, line = "Adequate please keep moving" },
    { at = { 3, 1 }, line = "No need to be smug about it" },
    { at = { 0, 2 }, line = "Round and round and still here" },
    { at = { 2, 3 }, line = "Have you tried being cleverer" },
    { at = { 1, 1 }, line = "Fine you may go round once more" },
    { at = { 3, 0 }, line = "Kindly stop shoving things" },
    { at = { 2, 2 }, line = "We liked it where it was" },
    { at = { 0, 3 }, line = "We saw what you did there" },
    { at = { 2, 0 }, line = "You seem to have lost your way" },
    { at = { 3, 2 }, line = "You were better on one screen" },
    { at = { 1, 3 }, line = "We can see you from here" },
    { at = { 0, 1 }, line = "Going in circles suits you" },
    { at = { 2, 1 }, line = "You have made us quite dizzy" },
    { at = { 3, 3 }, line = "That was never yours to wear" },
}

-- In seconds: how long it's dark and silent first. Then, from there: the scope is on, the trace locks, each rune shows, the line starts, and then the time for each letter, the time to
-- read it, and the time to go dark.
memory.DARK = 2
local ON, LOCK, PAIR, LINE, LETTER, READ, OFF = 0.6, 4.2, { 5.4, 6.4 }, 7.4, 0.3, 2.4, 0.5
memory.LOCK = memory.DARK + LOCK

function memory.length(n) return memory.DARK + LINE + #memory.all[n].line * LETTER + READ + OFF end

-- How far along memory n is after t seconds. on: how much of the scope is lit. lost: how far from locked, 1 to 0. pair: runes
-- shown. torn: whether the next one is still breaking up. letters: of the line.
function memory.state(n, t)
    local left = memory.length(n) - t
    t = t - memory.DARK
    local lost = math.max(0, math.min(1, (LOCK - t) / (LOCK - ON)))
    return {
        on = math.max(0, math.min(1, t / ON, left / OFF)),
        lost = lost,
        pair = (t >= PAIR[1] and 1 or 0) + (t >= PAIR[2] and 1 or 0),
        torn = t >= PAIR[1] - 0.5 and t < PAIR[1] or t >= PAIR[2] - 0.5 and t < PAIR[2],
        letters = math.max(0, math.min(#memory.all[n].line, math.floor((t - LINE) / LETTER) + 1)),
    }
end

-- How high a trace is, -1 to 1, at k of its way across. Each memory has one more wave than the last, and its tone is as much
-- higher. slip: how far along it has slid, in waves.
function memory.trace(n, k, slip)
    local turn = 2 * math.pi * ((n + 1) * k + slip)
    return 0.8 * math.sin(turn) + 0.2 * math.sin(2 * turn)
end

-- Play what happens between two times.
function memory.play(n, from, to)
    local before, now = memory.state(n, from), memory.state(n, to)
    sound.duck(0.1) -- the room that comes next is silent until then
    sound.recall(now.on * now.lost, now.on * (1 - 0.6 * now.lost), (n + 1) / 2 * (1 + 0.04 * now.lost * math.sin(to * 9)))
    if before.lost > 0 and now.lost == 0 then sound.play("clunk") end
    if now.pair > before.pair then sound.rune(memory.all[n].at[now.pair], false) end
    if now.letters > before.letters then
        local letter = memory.all[n].line:upper():byte(now.letters) - 64
        if letter > 0 then sound.play("mutter", 2 ^ ((letter - 13) / 40)) end -- as a station reads out numbers, but less than half an octave up or down
    end
end

return memory
