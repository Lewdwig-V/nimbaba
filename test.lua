-- Run with: lovec . test
local graph = require("graph")
local rooms = require("levels")

assert(graph.xor(5, 3) == 6)
assert(graph.xor(3, 3) == 0)

-- Try every pivot setting the player can reach; evaluate() errors if any makes a loop.
local function solve(level)
    local solutions, states = {}, 0
    local function try(i, dirs)
        if i > #level.pivots then
            states = states + 1
            local _, altar = graph.evaluate(level, dirs)
            if altar == 0 then table.insert(solutions, table.concat(dirs, ",")) end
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
    { start = "4,1", states = 9, solution = "3,3" },
}
assert(#rooms == #EXPECTED, "every room needs an EXPECTED entry")
for i, level in ipairs(rooms) do
    local start = {}
    for j, p in ipairs(level.pivots) do start[j] = p.dir end
    local solutions, states = solve(level)
    local want = EXPECTED[i]
    assert(table.concat(start, ",") == want.start, "room " .. i .. " starts elsewhere")
    assert(states == want.states, "room " .. i .. " has " .. states .. " states")
    assert(#solutions == 1 and solutions[1] == want.solution,
        "room " .. i .. " solutions: " .. table.concat(solutions, " "))
end

-- Twin Echoes starts as DESIGN.md describes.
local values, altar = graph.evaluate(rooms[3], { 4, 1 })
assert(values.L3 == 3 and values.R3 == 1 and altar == 2)
