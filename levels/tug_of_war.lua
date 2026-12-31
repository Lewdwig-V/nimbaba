-- Two altars, both needing a diamond, and both diamonds need the same dot. Each altar can be emptied
-- more than 40 ways, but only one setting empties both.
-- Found by tools/search.mjs: one solution in 243 states.
return {
    name = "Tug of War",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 7, 3 }, inputs = { "L", "R" } }, { pos = { 7, 9 }, inputs = { "M", "S" } } },
    nodes = {
        L = { 4, 3 }, M = { 4, 9 }, L1 = { 1, 6 }, L0 = { 4, 6 },
        R = { 10, 3 }, S = { 10, 9 }, A = { 12, 7 }, B = { 16, 1 }, C = { 17, 9 }, D = { 12, 0 }, E = { 14, 3 }, F = { 18, 3 }, G = { 14, 11 },
    },
    bridges = {
        { "L", "L0" },
        { "L", "L1", via = { { 1, 3 } } },
        { "M", "L0" },
        { "M", "L1", via = { { 1, 9 } } },
        { "L1", "L0" },
        { "F", "G", via = { { 18, 11 } } },
        { "D", "E", via = { { 14, 0 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "S", pos = { 10, 7 }, dir = 1 },
        { from = "R", pos = { 10, 0 }, dir = 2 },
        { from = "R", pos = { 12, 3 }, dir = 1 },
        { from = "S", pos = { 14, 9 }, dir = 2 },
        { from = "E", pos = { 16, 3 }, dir = 2 },
    },
}
