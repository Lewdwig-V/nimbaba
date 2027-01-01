-- C needs a ring and no dot, but D is a dot and looks back at it. G is the ring, but only after it has been a dot
-- for long enough to make D a diamond.
return {
    name = "Cold Comfort",
    tile = 16,
    w = 19,
    h = 12,
    paint = { pos = { 9, 2 }, laps = 5, way = 1 },
    altars = { { pos = { 6, 5 }, inputs = { "A", "C" } } },
    nodes = {
        A = { 3, 5 }, B = { 3, 8 }, C = { 5, 10 }, D = { 9, 7 }, E = { 16, 6 },
        F = { 14, 2 }, G = { 14, 10 },
    },
    bridges = {
        { "A", "B" },
        { "C", "D", via = { { 5, 7 } } },
        { "D", "C" },
        { "E", "G" },
        { "D", "F" },
    },
    shapes = { C = 0, D = 1, E = 1, G = 0 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "G", pos = { 14, 6 }, dir = 2 },
        { from = "F", pos = { 16, 2 }, dir = 3 },
        { from = "C", pos = { 8, 10 }, dir = 1 },
    },
}
