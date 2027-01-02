-- Teaches turning a pivot, that pointing at a ring makes a dot, and that matching runes cancel. Twice, so that one lucky
-- click doesn't open the door. The halves mirror each other, so what works again is the ring and not a direction.
-- Each pivot starts on a dot, which leaves its node a ring: the smallest rune missing.
return {
    name = "First Light",
    tile = 16,
    w = 19,
    h = 5,
    altars = { { pos = { 3, 1 }, inputs = { "L", "R" } }, { pos = { 15, 1 }, inputs = { "M", "S" } } },
    nodes = {
        L = { 0, 1 }, L0 = { 0, 3 }, R = { 6, 1 }, R0 = { 4, 3 }, R1 = { 8, 3 },
        M = { 18, 1 }, M0 = { 18, 3 }, S = { 12, 1 }, S0 = { 14, 3 }, S1 = { 10, 3 },
    },
    bridges = {
        { "L", "L0" },
        { "R1", "R0", via = { { 8, 4 }, { 4, 4 } } },
        { "M", "M0" },
        { "S1", "S0", via = { { 10, 4 }, { 14, 4 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R", pos = { 6, 3 }, dir = 2 },
        { from = "S", pos = { 12, 3 }, dir = 4 },
    },
}
