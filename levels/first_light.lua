-- Teaches turning a pivot, that pointing at a ring makes a dot, and that matching runes cancel.
-- The pivot starts on a dot, which leaves its node a ring: the smallest rune missing.
return {
    name = "First Light",
    w = 11,
    h = 5,
    altars = { { pos = { 5, 1 }, inputs = { "L1", "R" } } },
    nodes = {
        L1 = { 2, 1 }, L0 = { 2, 3 },
        R = { 8, 1 }, R0 = { 6, 3 }, R1 = { 10, 3 },
    },
    bridges = {
        { "L1", "L0" },
        { "R1", "R0", via = { { 10, 4 }, { 6, 4 } } },
    },
    pivots = {
        { from = "R", pos = { 8, 3 }, dir = 2 },
    },
}
