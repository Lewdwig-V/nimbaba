-- Teaches that pointing at both a ring and a dot makes a diamond. Twice, like First Light, with the second one mirrored.
-- In each, the half to solve is First Light's plus a second pivot; the locked half mirrors it solved.
return {
    name = "Second Light",
    tile = 16,
    w = 18,
    h = 12,
    altars = { { pos = { 6, 1 }, inputs = { "L2", "R2" } }, { pos = { 11, 7 }, inputs = { "M2", "S2" } } },
    nodes = {
        L2 = { 3, 1 }, L1 = { 1, 3 }, L0 = { 5, 3 },
        R2 = { 9, 1 }, R1 = { 11, 3 }, R0 = { 7, 3 },
        M2 = { 14, 7 }, M1 = { 16, 9 }, M0 = { 12, 9 },
        S2 = { 8, 7 }, S1 = { 6, 9 }, S0 = { 10, 9 },
    },
    bridges = {
        { "L2", "L0", via = { { 3, 3 } } },
        { "L2", "L1", via = { { 1, 1 } } },
        { "L1", "L0", via = { { 1, 5 }, { 5, 5 } } },
        { "R1", "R0", via = { { 11, 5 }, { 7, 5 } } },
        { "M2", "M0", via = { { 14, 9 } } },
        { "M2", "M1", via = { { 16, 7 } } },
        { "M1", "M0", via = { { 16, 11 }, { 12, 11 } } },
        { "S1", "S0", via = { { 6, 11 }, { 10, 11 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R2", pos = { 9, 3 }, dir = 2 },
        { from = "R2", pos = { 11, 1 }, dir = 1 },
        { from = "S2", pos = { 8, 9 }, dir = 4 },
        { from = "S2", pos = { 6, 7 }, dir = 1 },
    },
}
