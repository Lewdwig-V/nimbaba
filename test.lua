-- Run with: lovec . test
local graph = require("graph")
local rooms = require("levels")

assert(graph.xor(5, 3) == 6)
assert(graph.xor(3, 3) == 0)

-- Whether any arrows lead back to where they started.
local function looped(options)
    local state = {}
    local function visit(name)
        if state[name] then return state[name] == "open" end
        state[name] = "open"
        for _, o in ipairs(options[name]) do if visit(o) then return true end end
        state[name] = "done"
        return false
    end
    for name in pairs(options) do if visit(name) then return true end end
    return false
end

-- Every jam must be one a player can prove: careful reasoning may not find a single answer for a jammed rune.
local function checkJam(values, jams, options)
    local names, found, answers = {}, {}, 0
    for name in pairs(options) do
        if jams[name] then
            assert(jams[name] ~= values[name], name .. " is jammed but holds still")
            table.insert(names, name)
            found[name] = {}
        end
    end
    local guess = {}
    for name, value in pairs(values) do guess[name] = value end
    local function try(i)
        if i <= #names then
            for value = 0, #options[names[i]] do
                guess[names[i]] = value
                try(i + 1)
            end
            return
        end
        for _, name in ipairs(names) do
            local seen, mex = {}, 0
            for _, o in ipairs(options[name]) do seen[guess[o]] = true end
            while seen[mex] do mex = mex + 1 end
            if mex ~= guess[name] then return end
        end
        answers = answers + 1
        for _, name in ipairs(names) do found[name][guess[name]] = true end
    end
    if #names == 0 then return end
    try(1)
    if answers == 0 then return end
    for _, name in ipairs(names) do
        assert(next(found[name], next(found[name])) ~= nil, "a player could prove that jammed " .. name .. " has one answer")
    end
end

-- The rules for loops. Each case: what every node looks at, then what each settles on, with nil for jammed.
for _, case in ipairs({
    { { a = { "b" }, b = { "a" } }, {} },
    { { a = { "b", "z" }, b = { "a" }, z = {} }, { a = 1, b = 0, z = 0 } },
    { { a = { "b", "z" }, b = { "a", "z" }, z = {} }, { z = 0 } },
    { { a = { "b" }, b = { "c" }, c = { "a" } }, {} },
    { { a = { "b", "z" }, b = { "c" }, c = { "a" }, z = {} }, { a = 2, b = 1, c = 0, z = 0 } },
    { { a = { "b", "d" }, b = { "c" }, c = { "a" }, d = { "z" }, z = {} }, { d = 1, z = 0 } }, -- a dot is no way out
    { { a = { "b", "z" }, b = { "a", "z" }, c = { "a" }, d = { "a", "z" }, z = {} }, { c = 0, z = 0 } }, -- c settles anyway
}) do
    local options, want = unpack(case)
    local values, _, jams = graph.settle(options)
    for name in pairs(options) do
        local got = jams[name] == nil and values[name] or nil
        assert(got == want[name], "a loop has " .. name .. " at " .. tostring(got))
    end
    checkJam(values, jams, options)
end
-- A ripple follows this order, so a rune comes after what it sees, even when it could settle sooner.
local _, order = graph.settle({ x = { "y" }, y = { "z" }, z = {} })
assert(table.concat(order) == "zyx", "settles in the order " .. table.concat(order))
assert(not pcall(checkJam, { a = 2, b = 1, c = 0 }, { a = 0, b = 0, c = 1 }, { a = { "b", "c" }, b = { "c" }, c = { "a" } }),
    "missed a jam that has one answer")

-- Try every pivot setting the player can reach.
local function solve(level, loops)
    local solutions, states = {}, 0
    local function try(i, dirs)
        if i > #level.pivots then
            states = states + 1
            local values, altars, _, jams, options = graph.evaluate(level, dirs)
            assert(loops or not looped(options), "a loop in a room of the first world")
            checkJam(values, jams, options)
            local open = graph.solved(altars)
            for a in ipairs(altars) do open = open and not jams[a] end
            if open then table.insert(solutions, table.concat(dirs, ",")) end
            return
        end
        local first = level.pivots[i].dir
        dirs[i] = first
        repeat
            try(i + 1, dirs)
            local before = dirs[i]
            dirs[i] = graph.rotate(level, i, before, 1)
            assert(graph.rotate(level, i, dirs[i], -1) == before, "turning back does not undo a turn")
        until dirs[i] == first
    end
    try(1, {})
    return solutions, states
end

local EXPECTED = {
    { start = "2", states = 3, solution = "4" },
    { start = "2,1", states = 9, solution = "4,3" },
    { start = "2,4", states = 9, solution = "3,1" },
    { start = "4,1", states = 9, solution = "3,3" },
    { start = "2,3,3", states = 27, solution = "3,4,1" },
    { start = "2,1,1,4,1", states = 243, solution = "3,2,2,2,2" },
    { start = "1,4,1,1,2,2", states = 729, solution = "2,2,4,1,3,3" },
    { start = "2,2,4,4,3", states = 243, solution = "3,1,1,4,2" },
    { start = "1,2,1,2,2", states = 243, solution = "2,2,2,1,1" },
    { start = "1,1,3,3,1", states = 243, solution = "3,2,2,3,4" },
    { start = "4,2,1,1,2,2", states = 729, solution = "2,3,2,3,1,2" },
    { start = "1,3,4,2,2", states = 243, solution = "3,2,2,4,2" },
    { start = "3,2,2,2,1,3,1", states = 2187, solution = "1,2,3,4,2,4,3" },
    { start = "2,3,1,1,1,1", states = 729, solution = "3,1,2,2,1,3" },
    { start = "1,1,2,2,2,1", states = 729, solution = "2,3,3,1,4,1" },
}
assert(#rooms == #EXPECTED, "every room needs an EXPECTED entry")
local function check(i, level, want, loops)
    local start = {}
    for j, p in ipairs(level.pivots) do start[j] = p.dir end
    local solutions, states = solve(level, loops)
    assert(level.name:match("^[%a ]+$") and #level.name <= 20, "room " .. i .. " needs a name made of letters")
    assert(table.concat(start, ",") == want.start, "room " .. i .. " starts elsewhere")
    assert(states == want.states, "room " .. i .. " has " .. states .. " states")
    assert(#solutions == 1 and solutions[1] == want.solution,
        "room " .. i .. " solutions: " .. table.concat(solutions, " "))
end
for i, level in ipairs(rooms) do check(i, level, EXPECTED[i]) end
check("secret", rooms.secret, { start = "2,1,1,1,2,1,2", states = 2187, solution = "1,2,2,1,1,2,4" })

-- The second world, which has loops.
local second = require("levels.second")
local SECOND = {
    { start = "4", states = 3, solution = "3" },
    { start = "3,1", states = 9, solution = "2,3" },
    { start = "3,2", states = 9, solution = "2,1" },
    { start = "4,4", states = 9, solution = "2,3" },
    { start = "2,1,4", states = 27, solution = "4,3,3" },
    { start = "1,2,4", states = 27, solution = "3,1,2" },
}
assert(#second == #SECOND, "every room needs a SECOND entry")
for i, level in ipairs(second) do check("two " .. i, level, SECOND[i], true) end

-- The overworld is solved as it stands, with an altar for each world.
local overworld = require("levels.overworld")
local _, ways, _, stuck = graph.evaluate(overworld, {})
assert(graph.solved(ways) and next(stuck) == nil and #overworld.pivots == 0)
for i, altar in ipairs(overworld.altars) do assert(altar.world == i) end

-- Twin Echoes starts as DESIGN.md describes.
local values, altars = graph.evaluate(rooms[4], { 4, 1 })
assert(values.L3 == 3 and values.R3 == 1 and altars[1] == 2)

assert(graph.solved({ 0, 0 }) and not graph.solved({ 0, 1 }) and not graph.solved({ 2, 0 }))

-- A save survives a round trip, and a bad one starts from the first room.
local save = require("save")
-- Runes called fixed never change, however the pivots are set. All the others do, in some setting.
local function checkLive(i, level)
    local live, dirs, first, changed = graph.live(level), {}, nil, {}
    local function try(p)
        if p <= #level.pivots then
            for dir = 1, 4 do
                dirs[p] = dir
                if graph.target(level, p, dir) ~= level.pivots[p].from then try(p + 1) end
            end
            return
        end
        local values, _, _, jammed = graph.evaluate(level, dirs)
        first = first or { values, jammed }
        for name, value in pairs(values) do
            if value ~= first[1][name] or jammed[name] ~= first[2][name] then changed[name] = true end
        end
    end
    try(1)
    for name in pairs(level.nodes) do
        assert(live[name] == changed[name], "room " .. i .. " is wrong about whether " .. name .. " can change")
    end
end
for i, level in ipairs(rooms) do checkLive(i, level) end
checkLive("secret", rooms.secret)
for i, level in ipairs(second) do checkLive("two " .. i, level) end
local live = graph.live(rooms[6])
assert(live.R and live.G and live.C and not live.A and not live.L3)

for i, level in ipairs(rooms) do
    local room, finished = save.unpack(save.pack(level.name), rooms)
    assert(room == i and not finished)
end
for i, level in ipairs(second) do
    local room, finished = save.unpack(save.pack(level.name), second)
    assert(room == i and not finished)
end
for _, name in ipairs({ rooms[#rooms].name, rooms.secret.name }) do
    local room, finished = save.unpack(save.pack("Relay", name), rooms)
    assert(room == 6 and finished == name)
end
for _, text in ipairs({ "", "Relay", "Relay\n", "\0\255\n1\n", "Whos There\n0\n" }) do
    local room, finished = save.unpack(text, rooms)
    assert(room == 1 and not finished)
end
assert(save.unpack(nil, rooms) == 1)
-- Older saves count wins of whichever room was last then, so the count can't say which room was beaten.
local room, finished = save.unpack("Relay\n3\n", rooms)
assert(room == 6 and not finished)
room, finished = save.unpack("Gone\nKnock\n", rooms)
assert(room == 1 and finished == "Knock")
-- The Real Test was the last room before Knock was.
room, finished = save.unpack("The Real Test\n0\n", rooms)
assert(room == #rooms and not finished)
room, finished = save.unpack("First Light\nThe Real Test\n", rooms)
assert(room == 1 and finished == "Knock")
-- Either Way came just before Mind the Gap.
room = save.unpack("Either Way\n0\n", second)
assert(second[room].name == "Mind the Gap")

-- Every sound is audible and unclipped, one-shots end quietly, and loops join up.
local data, reversed = require("sound").build()
local function checkSound(name, d, loop)
    local n, peak = d:getSampleCount(), 0
    for i = 0, n - 1 do peak = math.max(peak, math.abs(d:getSample(i))) end
    assert(peak > 0.1 and peak < 0.999, name .. " peaks at " .. peak)
    if loop then
        assert(math.abs(d:getSample(0) - d:getSample(n - 1)) < 0.1, name .. " jumps where it loops")
    else
        assert(math.abs(d:getSample(n - 1)) < 0.01, name .. " ends with a pop")
    end
end
for name, d in pairs(data) do checkSound(name, d, (name:match("^drone") or name:match("^bus")) ~= nil) end
for name, d in pairs(reversed) do checkSound("reversed " .. name, d) end

-- In any window, buttons stay in the window, clear of the game and each other, and are big enough to hit.
local touch = require("touch")
for _, size in ipairs({ { 750, 340 }, { 568, 232 }, { 390, 660 }, { 320, 450 }, { 1024, 698 }, { 820, 1106 }, { 640, 400 },
    { 1440, 800, true }, { 432, 200, true }, { 1920, 1080, true }, { 700, 900, true } }) do
    local w, h, whole = unpack(size)
    local x, y, scale, buttons = touch.layout(w, h, 320, 200, { "a", "b", "c", "d" }, { "e", "f", "g" }, whole)
    local where = " at " .. w .. "x" .. h
    assert(not whole or scale % 1 == 0, "uneven pixels" .. where)
    assert(#buttons == 7 and x >= 0 and y >= 0 and x + 320 * scale <= w + 0.01 and y + 200 * scale <= h, "game" .. where)
    for i, b in ipairs(buttons) do
        local bx, by, half = b[2], b[3], b[4] / 2 - 0.01
        assert(b[4] >= 44, "small button" .. where)
        assert(bx - half >= 0 and bx + half <= w and by - half >= 0 and by + half <= h, "button outside" .. where)
        assert(bx + half <= x or bx - half >= x + 320 * scale or by - half >= y + 200 * scale, "button on the game" .. where)
        for j = 1, i - 1 do
            local c = buttons[j]
            assert(math.abs(bx - c[2]) >= 2 * half or math.abs(by - c[3]) >= 2 * half, "buttons overlap" .. where)
        end
    end
end
assert(select(3, touch.layout(1440, 800, 320, 200, {}, {}, true)) == 4, "the window opens at four times the game's size")
