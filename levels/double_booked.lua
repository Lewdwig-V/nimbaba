-- S needs a ring, a dot and a diamond. The diamond has to be built from the dot inside S's own loop, and C looks
-- ready to use as a dot but has to be a ring, by looking at nothing.
return {
    name = "Double Booked",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 6, 5 }, inputs = { "L3", "S" } } },
    nodes = {
        L3 = { 3, 5 }, L2 = { 3, 2 }, L1 = { 0, 5 }, L0 = { 3, 8 }, Z = { 6, 2 },
        R = { 10, 3 }, S = { 10, 7 }, A = { 16, 1 }, B = { 16, 7 }, C = { 12, 1 },
        D = { 12, 11 }, E = { 14, 10 },
    },
    bridges = {
        { "L3", "L2" },
        { "L3", "L1" },
        { "L3", "L0" },
        { "L2", "L1", via = { { 0, 2 } } },
        { "L2", "Z" },
        { "L1", "L0", via = { { 0, 8 } } },
        { "R", "S" },
        { "S", "R", via = { { 11, 6 }, { 11, 4 } } },
        { "S", "D", via = { { 10, 11 } } },
        { "B", "E" },
    },
    shapes = { R = 0, S = 1 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "C", pos = { 14, 1 }, dir = 2 },
        { from = "S", pos = { 12, 7 }, dir = 3 },
        { from = "B", pos = { 16, 3 }, dir = 2 },
        { from = "R", pos = { 10, 1 }, dir = 1 },
    },
}
