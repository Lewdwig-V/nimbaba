-- No example shows what to build, only the ring to match. A and B need to close on each other with A as the dot, so
-- A has to become one first, by looking at another ring.
return {
    name = "Thin Air",
    tile = 16,
    w = 19,
    h = 12,
    sign = { 240, 175 },
    altars = { { pos = { 6, 5 }, inputs = { "N", "R" } } },
    nodes = {
        R = { 10, 3 }, S = { 10, 7 }, T = { 3, 5 }, A = { 3, 0 }, B = { 1, 3 },
        C = { 3, 10 }, D = { 1, 8 }, N = { 7, 8 },
    },
    bridges = {
        { "R", "S" },
        { "S", "R", via = { { 11, 6 }, { 11, 4 } } },
        { "S", "C", via = { { 10, 10 } } },
        { "D", "C", via = { { 1, 10 } } },
        { "B", "A", via = { { 1, 0 } } },
    },
    shapes = { R = 1, S = 0, T = 0, A = 0, B = 1, C = 1 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "A", pos = { 3, 3 }, dir = 2 },
        { from = "T", pos = { 1, 5 }, dir = 1 },
        { from = "C", pos = { 3, 8 }, dir = 1 },
    },
}
