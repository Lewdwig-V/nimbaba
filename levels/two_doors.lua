-- Teaches that the unfinished side can be the left one, and that two altars can want different things: one a dot, which
-- is rings and nothing else, and the other a diamond, which is a ring and a dot. No turn touches the other altar, and
-- each altar's finished side shows what the other side needs. One solution in 81 states.
return {
    name = "Two Doors",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 8, 2 }, inputs = { "L1", "R1" } }, { pos = { 8, 9 }, inputs = { "L2", "R2" } } },
    nodes = {
        L1 = { 5, 2 }, L2 = { 5, 9 }, A = { 5, 5 }, B = { 2, 6 }, E = { 8, 5 },
        R1 = { 11, 2 }, R2 = { 11, 9 }, C = { 14, 5 }, D = { 11, 7 }, F = { 14, 9 },
        G = { 14, 0 }, G0 = { 17, 0 }, H = { 17, 2 },
    },
    bridges = {
        { "L1", "A" },
        { "B", "A", via = { { 2, 5 } } },
        { "E", "A" },
        { "D", "C", via = { { 14, 7 } } },
        { "G", "G0" },
        { "H", "C", via = { { 17, 5 } } },
        { "R2", "D" },
        { "R2", "F" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R1", pos = { 14, 2 }, dir = 1 },
        { from = "R1", pos = { 11, 5 }, dir = 4 },
        { from = "L2", pos = { 2, 9 }, dir = 4 },
        { from = "L2", pos = { 5, 7 }, dir = 2 },
    },
}
