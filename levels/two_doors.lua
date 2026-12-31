-- Teaches that every altar must be emptied, and that the unfinished side can be the left one. Neither turn touches
-- the other altar, and each altar's finished side shows what the other side needs.
return {
    name = "Two Doors",
    w = 13,
    h = 7,
    sign = { 3, 3 },
    altars = { { pos = { 6, 1 }, inputs = { "L1", "R1" } }, { pos = { 6, 5 }, inputs = { "L2", "R2" } } },
    nodes = {
        L1 = { 3, 1 }, L2 = { 3, 5 }, A = { 3, 3 }, B = { 1, 3 },
        R1 = { 9, 1 }, R2 = { 9, 5 }, C = { 9, 3 }, D = { 11, 3 },
    },
    bridges = {
        { "L1", "A" },
        { "L2", "A" },
        { "B", "A" },
        { "R2", "C" },
        { "R2", "D", via = { { 11, 5 } } },
        { "C", "D" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R1", pos = { 11, 1 }, dir = 2 },
        { from = "L2", pos = { 1, 5 }, dir = 4 },
    },
}
