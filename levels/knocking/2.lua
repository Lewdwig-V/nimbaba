-- A rough room, to test knocking: Two altars that share runes.
-- Found by tools/search.mjs: one solution in 243 states.
return {
    name = "Wednesday",
    knock = true,
    scratches = { 7, 6 },
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 7, 3 }, inputs = { "L", "R" } }, { pos = { 7, 9 }, inputs = { "M", "S" } } },
    nodes = {
        L = { 4, 3 }, M = { 4, 9 }, L1 = { 1, 6 }, L0 = { 4, 6 },
        R = { 10, 3 }, S = { 10, 9 }, A = { 12, 7 }, B = { 14, 0 }, C = { 16, 3 }, D = { 18, 7 }, E = { 18, 0 }, F = { 12, 11 },
    },
    bridges = {
        { "L", "L0" },
        { "L", "L1", via = { { 1, 3 } } },
        { "M", "L0" },
        { "M", "L1", via = { { 1, 9 } } },
        { "L1", "L0" },
        { "S", "F", via = { { 10, 11 } } },
        { "D", "C", via = { { 18, 3 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R", pos = { 12, 3 }, dir = 3 },
        { from = "S", pos = { 12, 9 }, dir = 3 },
        { from = "C", pos = { 16, 0 }, dir = 2 },
        { from = "R", pos = { 10, 7 }, dir = 3 },
        { from = "A", pos = { 14, 7 }, dir = 1 },
    },
}
