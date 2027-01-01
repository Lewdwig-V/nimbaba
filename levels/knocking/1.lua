-- A rough room, to test knocking: One altar, and the first meeting with knocking.
-- Found by tools/search.mjs: one solution in 243 states.
return {
    name = "Monday",
    knock = true,
    scratches = { 7, 8 },
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 7, 3 }, inputs = { "L3", "R" } } },
    nodes = {
        L3 = { 4, 3 }, L2 = { 1, 3 }, L1 = { 1, 6 }, L0 = { 4, 6 }, Z = { 1, 0 },
        R = { 10, 3 }, A = { 14, 1 }, B = { 18, 3 }, C = { 14, 6 }, D = { 18, 9 }, E = { 10, 9 },
    },
    bridges = {
        { "L3", "L2" },
        { "L3", "L1" },
        { "L3", "L0" },
        { "L2", "L1" },
        { "L2", "Z" },
        { "L1", "L0" },
        { "C", "D", via = { { 14, 9 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R", pos = { 10, 6 }, dir = 3 },
        { from = "R", pos = { 10, 0 }, dir = 4 },
        { from = "R", pos = { 14, 3 }, dir = 1 },
        { from = "B", pos = { 18, 1 }, dir = 1 },
        { from = "C", pos = { 18, 6 }, dir = 3 },
    },
}
