-- A rest after Tug of War, and the first room where aiming at nothing is useful: that turn sets off the chain.
-- Found by tools/search.mjs: one solution in 243 states.
return {
    name = "Breather",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 7, 3 }, inputs = { "L3", "R" } } },
    nodes = {
        L3 = { 4, 3 }, L2 = { 1, 3 }, L1 = { 1, 6 }, L0 = { 4, 6 }, Z = { 1, 0 },
        R = { 10, 3 }, A = { 16, 9 }, B = { 12, 5 }, C = { 14, 6 }, D = { 12, 1 }, E = { 18, 11 }, F = { 15, 3 }, G = { 10, 11 }, H = { 18, 5 },
    },
    bridges = {
        { "L3", "L2" },
        { "L3", "L1" },
        { "L3", "L0" },
        { "L2", "L1" },
        { "L2", "Z" },
        { "L1", "L0" },
        { "C", "A", via = { { 16, 6 } } },
        { "F", "H", via = { { 15, 5 } } },
        { "F", "D", via = { { 15, 1 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "E", pos = { 16, 11 }, dir = 1 },
        { from = "R", pos = { 12, 3 }, dir = 1 },
        { from = "R", pos = { 10, 6 }, dir = 3 },
        { from = "H", pos = { 18, 8 }, dir = 3 },
        { from = "R", pos = { 10, 0 }, dir = 1 },
    },
}
