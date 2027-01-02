-- Teaches that a ring, a dot and a diamond make a diamond with a dot. The first room that clicking at random won't open:
-- there is one altar, and it stays shut until all four pivots are right. T has to be made a diamond first, as in
-- Second Light. One solution in 81 states.
-- The locked left graph mirrors the solved right graph.
return {
    name = "Twin Echoes",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 6, 4 }, inputs = { "L3", "R3" } } },
    nodes = {
        L3 = { 3, 4 }, L2 = { 1, 6 }, L1 = { 3, 8 }, L0 = { 5, 6 },
        R3 = { 9, 4 }, A = { 5, 1 }, B = { 12, 2 }, C = { 12, 8 }, D = { 7, 8 }, E = { 9, 10 },
        T = { 16, 4 }, T0 = { 16, 2 }, U = { 18, 7 }, V = { 16, 10 },
    },
    bridges = {
        { "L3", "L0" },
        { "L3", "L1" },
        { "L3", "L2", via = { { 1, 4 } } },
        { "L2", "L1" },
        { "L2", "L0", via = { { 1, 10 }, { 5, 10 } } },
        { "L1", "L0" },
        { "E", "D", via = { { 7, 10 } } },
        { "T", "T0" },
        { "V", "U", via = { { 18, 10 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R3", pos = { 12, 4 }, dir = 1 },
        { from = "R3", pos = { 9, 8 }, dir = 4 },
        { from = "R3", pos = { 9, 1 }, dir = 1 },
        { from = "T", pos = { 16, 7 }, dir = 2 },
    },
}
