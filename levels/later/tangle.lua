-- Found by tools/search.mjs. Mean presses to win: random 291, altar 303, pieces 160, picky 43, picky altar 41, picky pieces 43.
-- test.lua entry: { start = "1,3,4,2,2", states = 243, solution = "3,2,2,4,2" }
return {
    name = "Tangle",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 7, 3 }, inputs = { "L3", "R" } } },
    nodes = {
        L3 = { 4, 3 }, L2 = { 1, 3 }, L1 = { 1, 6 }, L0 = { 4, 6 }, Z = { 1, 0 },
        R = { 10, 3 }, A = { 12, 1 }, B = { 16, 8 }, C = { 12, 6 }, D = { 6, 8 }, E = { 18, 6 }, F = { 12, 11 },
    },
    bridges = {
        { "L3", "L2" },
        { "L3", "L1" },
        { "L3", "L0" },
        { "L2", "L1" },
        { "L2", "Z" },
        { "L1", "L0" },
        { "D", "F", via = { { 6, 11 } } },
        { "B", "E", via = { { 18, 8 } } },
        { "F", "C" },
        { "F", "B", via = { { 16, 11 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R", pos = { 12, 3 }, dir = 1 },
        { from = "C", pos = { 16, 6 }, dir = 3 },
        { from = "D", pos = { 6, 6 }, dir = 4 },
        { from = "R", pos = { 10, 8 }, dir = 2 },
        { from = "R", pos = { 10, 1 }, dir = 2 },
    },
}
