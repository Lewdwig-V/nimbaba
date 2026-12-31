-- The first world's boss. Its altar holds a square, the only one in the world, and the example on the left shows
-- how one is made.
-- One solution in 729 states.
return {
    name = "Knock",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 10, 6 }, inputs = { "L4", "R" } } },
    nodes = {
        L4 = { 7, 6 }, L3 = { 7, 2 }, L2 = { 3, 2 }, L1 = { 3, 6 }, L0 = { 5, 4 }, Z = { 15, 4 },
        R = { 13, 6 },
        A = { 18, 11 }, B = { 17, 6 }, C = { 13, 11 }, D = { 17, 2 }, E = { 9, 9 }, F = { 15, 9 },
    },
    bridges = {
        { "L4", "L3" },
        { "L4", "L1" },
        { "L4", "L0" },
        { "L3", "L2" },
        { "L3", "L0" },
        { "L2", "L1" },
        { "L2", "L0" },
        { "L1", "L0" },
        { "R", "Z" },
        { "L4", "L2", via = { { 7, 8 }, { 1, 8 }, { 1, 2 } } },
        { "L3", "L1", via = { { 7, 0 }, { 0, 0 }, { 0, 6 } } },
        { "C", "E", via = { { 9, 11 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "B", pos = { 17, 4 }, dir = 1 },
        { from = "R", pos = { 15, 6 }, dir = 1 },
        { from = "R", pos = { 13, 9 }, dir = 2 },
        { from = "C", pos = { 15, 11 }, dir = 2 },
        { from = "R", pos = { 13, 2 }, dir = 2 },
        { from = "F", pos = { 17, 9 }, dir = 1 },
    },
}
