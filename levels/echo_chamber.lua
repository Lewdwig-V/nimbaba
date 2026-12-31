-- C has the right arrow from the start, but it and G rest the wrong way round. C has to be sent away to change, and
-- then brought back.
return {
    name = "Echo Chamber",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 8, 8 }, inputs = { "A", "C", "L" } } },
    nodes = {
        L = { 4, 4 }, L1 = { 1, 4 }, L0 = { 4, 7 }, F = { 5, 2 }, F0 = { 5, 0 },
        A = { 10, 4 }, B = { 13, 4 }, C = { 13, 7 }, D = { 16, 10 }, E = { 16, 2 },
        Z1 = { 18, 0 }, Z2 = { 18, 5 }, G = { 18, 7 },
    },
    bridges = {
        { "L", "L1" },
        { "L", "L0" },
        { "L1", "L0", via = { { 1, 7 } } },
        { "F", "F0" },
        { "A", "B" },
        { "B", "C" },
        { "D", "A", via = { { 10, 10 } } },
        { "G", "C", via = { { 18, 9 }, { 13, 9 } } },
    },
    shapes = { C = 1, G = 0 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "A", pos = { 10, 2 }, dir = 1 },
        { from = "C", pos = { 16, 7 }, dir = 2 },
        { from = "E", pos = { 18, 2 }, dir = 2 },
    },
}
