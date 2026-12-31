-- The loop is now a step and not the end. R has a ring already and needs a dot as well, and that has to be A.
return {
    name = "Who Blinked",
    tile = 16,
    w = 19,
    h = 9,
    altars = { { pos = { 7, 2 }, inputs = { "L2", "R" } } },
    nodes = {
        L2 = { 4, 2 }, L1 = { 1, 2 }, L0 = { 4, 5 }, R = { 10, 2 }, Z1 = { 10, 5 },
        A = { 16, 2 }, B = { 13, 5 }, Z2 = { 18, 6 },
    },
    bridges = {
        { "L2", "L1" },
        { "L2", "L0" },
        { "L1", "L0", via = { { 1, 5 } } },
        { "R", "Z1" },
        { "A", "B" },
        { "B", "A", via = { { 16, 5 } } },
        { "B", "R" },
        { "B", "Z2" },
    },
    shapes = { R = 1, A = 0, B = 2 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R", pos = { 13, 2 }, dir = 3 },
        { from = "A", pos = { 18, 2 }, dir = 2 },
    },
}
