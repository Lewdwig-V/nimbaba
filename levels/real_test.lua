-- The first world's boss: Copycat's idea, a long chain, and one arrow that belongs aimed at nothing.
-- Found by tools/search.mjs, then I's pivot was moved: one solution in 2187 states.
return {
    name = "The Real Test",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 9, 3 }, inputs = { "R", "S" } }, { pos = { 9, 9 }, inputs = { "L", "T" } } },
    nodes = {
        L = { 6, 9 }, L1 = { 3, 6 }, L0 = { 6, 6 },
        R = { 6, 3 }, S = { 12, 3 }, T = { 12, 9 },
        A = { 4, 1 }, B = { 2, 0 }, C = { 15, 0 }, D = { 18, 11 }, E = { 16, 7 }, F = { 13, 5 }, G = { 15, 5 }, H = { 18, 3 }, I = { 11, 0 }, J = { 17, 2 },
    },
    bridges = {
        { "R", "L0" },
        { "R", "L1", via = { { 3, 3 } } },
        { "L", "L0" },
        { "L", "L1", via = { { 3, 9 } } },
        { "L1", "L0" },
        { "S", "T" },
        { "T", "D", via = { { 12, 11 } } },
        { "S", "A", via = { { 12, 1 } } },
        { "I", "C" },
        { "G", "C" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R", pos = { 6, 0 }, dir = 4 },
        { from = "I", pos = { 11, 2 }, dir = 3 },
        { from = "S", pos = { 16, 3 }, dir = 2 },
        { from = "T", pos = { 16, 9 }, dir = 2 },
        { from = "E", pos = { 13, 7 }, dir = 1 },
        { from = "C", pos = { 18, 0 }, dir = 1 },
        { from = "D", pos = { 18, 5 }, dir = 1 },
    },
}
