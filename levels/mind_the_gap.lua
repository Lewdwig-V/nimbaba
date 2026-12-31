-- A has to be the diamond and B the ring. The dot that A needs is D, which looks back at A, so there are two loops
-- through A. The right arrows can also come to rest with the wrong runes.
return {
    name = "Mind the Gap",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 7, 5 }, inputs = { "L2", "A", "B" } } },
    nodes = {
        L2 = { 4, 5 }, L1 = { 1, 5 }, L0 = { 4, 8 }, A = { 12, 2 }, B = { 12, 8 },
        D = { 16, 4 }, Z = { 18, 7 }, X = { 9, 0 }, Y1 = { 9, 10 }, Y2 = { 16, 10 },
    },
    bridges = {
        { "L2", "L1" },
        { "L2", "L0" },
        { "L1", "L0", via = { { 1, 8 } } },
        { "A", "B" },
        { "B", "A", via = { { 13, 7 }, { 13, 4 } } },
        { "D", "Z", via = { { 18, 4 } } },
        { "D", "A" },
    },
    shapes = { A = 1, B = 0 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "A", pos = { 12, 0 }, dir = 2 },
        { from = "A", pos = { 16, 2 }, dir = 1 },
        { from = "B", pos = { 12, 10 }, dir = 3 },
    },
}
