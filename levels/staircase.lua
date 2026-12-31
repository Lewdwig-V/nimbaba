-- Three altars, needing a dot, a diamond and both. The runes built for the lower ones are options for the higher ones,
-- so it goes best from the bottom up.
-- One solution in 729 states.
return {
    name = "Staircase",
    tile = 16,
    w = 19,
    h = 12,
    sign = { 3, 3 },
    altars = { { pos = { 7, 2 }, inputs = { "L3", "R" } }, { pos = { 7, 6 }, inputs = { "L2", "S" } }, { pos = { 7, 10 }, inputs = { "L1", "T" } } },
    nodes = {
        L3 = { 4, 2 }, L2 = { 4, 6 }, L1 = { 4, 10 }, P = { 1, 2 }, Z = { 1, 5 }, L0 = { 2, 8 },
        R = { 10, 2 }, S = { 10, 6 }, T = { 10, 10 }, A = { 14, 0 }, B = { 16, 2 }, C = { 16, 8 }, D = { 18, 11 }, E = { 14, 5 }, F = { 18, 6 }, G = { 12, 4 },
    },
    bridges = {
        { "L3", "L2" },
        { "L3", "P" },
        { "L3", "Z" },
        { "P", "Z" },
        { "L2", "L1" },
        { "L2", "L0" },
        { "L1", "L0" },
        { "S", "C", via = { { 10, 8 } } },
        { "R", "A", via = { { 10, 0 } } },
        { "A", "B", via = { { 16, 0 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R", pos = { 10, 4 }, dir = 2 },
        { from = "S", pos = { 16, 6 }, dir = 3 },
        { from = "C", pos = { 18, 8 }, dir = 1 },
        { from = "R", pos = { 14, 2 }, dir = 1 },
        { from = "T", pos = { 16, 10 }, dir = 1 },
        { from = "B", pos = { 18, 2 }, dir = 1 },
    },
}
