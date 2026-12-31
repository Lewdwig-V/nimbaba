-- The first loop that players close themselves. Only one of A and B can be the dot, and the altar needs A. With a
-- ring as well, A goes past the dot to the diamond, and the ripple brings it back.
return {
    name = "Staring Contest",
    w = 12,
    h = 7,
    altars = { { pos = { 4, 3 }, inputs = { "L", "A" } } },
    nodes = {
        L = { 1, 3 }, L0 = { 1, 6 }, A = { 7, 3 }, B = { 10, 1 }, Z1 = { 10, 6 },
        Z2 = { 11, 3 }, Z3 = { 7, 6 },
    },
    bridges = {
        { "L", "L0" },
        { "A", "B", via = { { 7, 1 } } },
    },
    shapes = {},
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "B", pos = { 10, 3 }, dir = 3 },
        { from = "A", pos = { 7, 5 }, dir = 2 },
    },
}
