-- Run with: lovec . test
local graph = require("graph")
local level = require("levels.twin_echoes")

assert(graph.xor(5, 3) == 6)
assert(graph.xor(3, 3) == 0)

local start = {}
for i, p in ipairs(level.pivots) do start[i] = p.dir end
local values, altar = graph.evaluate(level, start)
assert(values.L3 == 3 and values.R3 == 1 and altar == 2, "starting state differs from DESIGN.md")

-- Try every pivot setting the player can reach; evaluate() errors if any makes a loop.
local solutions, states = {}, 0
local function try(i, dirs)
    if i > #level.pivots then
        states = states + 1
        local v, a = graph.evaluate(level, dirs)
        if a == 0 then
            assert(v.R3 == 3)
            table.insert(solutions, table.concat(dirs, ","))
        end
        return
    end
    local first = level.pivots[i].dir
    dirs[i] = first
    repeat
        try(i + 1, dirs)
        dirs[i] = graph.rotate(level, i, dirs[i])
    until dirs[i] == first
end
try(1, {})
assert(states == 9, "expected 9 reachable states, got " .. states)
assert(#solutions == 1 and solutions[1] == "3,3", "expected one solution, got " .. table.concat(solutions, " "))
