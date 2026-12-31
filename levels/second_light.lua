-- Teaches that pointing at both a ring and a dot makes a diamond.
-- The right half is First Light plus a second pivot; the locked left half mirrors it solved.
return {
    name = "Second Light",
    w = 13,
    h = 7,
    altars = { { pos = { 6, 1 }, inputs = { "L2", "R2" } } },
    nodes = {
        L2 = { 3, 1 }, L1 = { 1, 3 }, L0 = { 5, 3 },
        R2 = { 9, 1 }, R1 = { 11, 3 }, R0 = { 7, 3 },
    },
    bridges = {
        { "L2", "L0", via = { { 3, 3 } } },
        { "L2", "L1", via = { { 1, 1 } } },
        { "L1", "L0", via = { { 1, 5 }, { 5, 5 } } },
        { "R1", "R0", via = { { 11, 5 }, { 7, 5 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R2", pos = { 9, 3 }, dir = 2 },
        { from = "R2", pos = { 11, 1 }, dir = 1 },
    },
}
