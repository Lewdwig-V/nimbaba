-- A rough room, to test knocking: Two altars and a longer chain.
-- Found by tools/search.mjs: one solution in 729 states.
return {
    name = "Saturday",
    knock = true,
    scratches = { 7, 6 },
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 7, 3 }, inputs = { "L", "R" } }, { pos = { 7, 9 }, inputs = { "M", "S" } } },
    nodes = {
        L = { 4, 3 }, M = { 4, 9 }, L1 = { 1, 6 }, L0 = { 4, 6 },
        R = { 10, 3 }, S = { 10, 9 }, A = { 14, 0 }, B = { 18, 2 }, C = { 12, 2 }, D = { 12, 11 }, E = { 16, 4 }, F = { 16, 9 }, G = { 12, 7 },
    },
    bridges = {
        { "L", "L0" },
        { "L", "L1", via = { { 1, 3 } } },
        { "M", "L0" },
        { "M", "L1", via = { { 1, 9 } } },
        { "L1", "L0" },
        { "S", "D", via = { { 10, 11 } } },
        { "D", "G" },
        { "D", "F", via = { { 16, 11 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "C", pos = { 16, 2 }, dir = 2 },
        { from = "R", pos = { 10, 7 }, dir = 3 },
        { from = "R", pos = { 10, 0 }, dir = 1 },
        { from = "G", pos = { 12, 5 }, dir = 1 },
        { from = "F", pos = { 16, 7 }, dir = 4 },
        { from = "S", pos = { 14, 9 }, dir = 1 },
    },
}
