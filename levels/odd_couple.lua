-- The twins feed the same altar, so between them they have to make a dot and a diamond. B already looks at a dot, so
-- it can never be one.
return {
    name = "Odd Couple",
    w = 13,
    h = 8,
    altars = { { pos = { 6, 3 }, inputs = { "L3", "A", "B" } } },
    nodes = {
        Z1 = { 1, 1 }, L2 = { 1, 3 }, L1 = { 1, 5 }, L0 = { 3, 5 }, L3 = { 3, 3 },
        A = { 9, 1 }, B = { 9, 5 }, Z = { 11, 3 }, D = { 11, 7 },
    },
    bridges = {
        { "L2", "Z1" },
        { "L2", "L1" },
        { "L1", "L0" },
        { "L3", "L2" },
        { "L3", "L1" },
        { "L3", "L0" },
        { "A", "B" },
        { "B", "A", via = { { 10, 4 }, { 10, 2 } } },
        { "D", "Z", via = { { 12, 7 }, { 12, 3 } } },
        { "B", "D", via = { { 9, 7 } } },
    },
    shapes = { A = 0, B = 2 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "A", pos = { 11, 1 }, dir = 1 },
        { from = "B", pos = { 11, 5 }, dir = 2 },
    },
}
