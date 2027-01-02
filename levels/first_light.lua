-- Teaches turning a pivot, that pointing at a ring makes a dot, and that matching runes cancel. Three times, so that luck
-- rarely opens the door. The top two mirror each other, so what works again is the ring and not a direction. The last one
-- wants a ring itself, which takes the dot.
return {
    name = "First Light",
    tile = 16,
    w = 19,
    h = 8,
    altars = {
        { pos = { 3, 0 }, inputs = { "L", "R" } },
        { pos = { 15, 0 }, inputs = { "M", "S" } },
        { pos = { 10, 5 }, inputs = { "N", "T" } },
    },
    nodes = {
        L = { 0, 0 }, L0 = { 0, 2 }, R = { 6, 0 }, R0 = { 4, 2 }, R1 = { 8, 2 },
        M = { 18, 0 }, M0 = { 18, 2 }, S = { 12, 0 }, S0 = { 14, 2 }, S1 = { 10, 2 },
        N = { 7, 5 }, T = { 13, 5 }, T0 = { 16, 3 }, T1 = { 18, 5 }, T2 = { 16, 7 },
    },
    bridges = {
        { "L", "L0" },
        { "R1", "R0", via = { { 8, 3 }, { 4, 3 } } },
        { "M", "M0" },
        { "S1", "S0", via = { { 10, 3 }, { 14, 3 } } },
        { "T1", "T2", via = { { 18, 7 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R", pos = { 6, 2 }, dir = 2 },
        { from = "S", pos = { 12, 2 }, dir = 4 },
        { from = "T", pos = { 16, 5 }, dir = 3 },
    },
}
