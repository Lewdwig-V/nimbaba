-- The example on the upper left can be turned too. Copying it as it stands never works.
-- Found by tools/search.mjs: one solution in 2187 states.
return {
    name = "Copycat",
    tile = 16,
    w = 19,
    h = 12,
    sign = { 70, 175 },
    altars = { { pos = { 9, 3 }, inputs = { "R", "S" } }, { pos = { 9, 9 }, inputs = { "L", "T" } } },
    nodes = {
        L = { 6, 9 }, L1 = { 3, 6 }, L0 = { 6, 6 },
        R = { 6, 3 }, S = { 12, 3 }, T = { 12, 9 },
        A = { 18, 1 }, B = { 0, 2 }, C = { 15, 11 }, D = { 18, 5 }, E = { 16, 3 }, F = { 2, 0 }, G = { 0, 10 }, H = { 8, 0 }, I = { 4, 1 },
    },
    bridges = {
        { "R", "L0" },
        { "R", "L1", via = { { 3, 3 } } },
        { "L", "L0" },
        { "L", "L1", via = { { 3, 9 } } },
        { "L1", "L0" },
        { "S", "T" },
        { "T", "D", via = { { 18, 9 } } },
        { "T", "C", via = { { 12, 11 } } },
        { "F", "G", via = { { 2, 10 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "D", pos = { 16, 5 }, dir = 3 },
        { from = "S", pos = { 12, 1 }, dir = 2 },
        { from = "B", pos = { 0, 6 }, dir = 2 },
        { from = "R", pos = { 6, 0 }, dir = 2 },
        { from = "S", pos = { 14, 3 }, dir = 1 },
        { from = "A", pos = { 18, 3 }, dir = 3 },
        { from = "F", pos = { 0, 0 }, dir = 1 },
    },
}
