-- Teaches that a ripple can come back round to where it started, and then stop.
-- The grey pair is the same loop, already at rest as this one has to be.
return {
    name = "What Goes Around",
    w = 13,
    h = 6,
    altars = { { pos = { 6, 1 }, inputs = { "G", "A" } } },
    nodes = {
        G = { 3, 1 }, H = { 0, 1 }, Y = { 3, 4 },
        A = { 9, 1 }, B = { 12, 1 }, Z = { 7, 3 }, D = { 11, 3 },
    },
    bridges = {
        { "G", "H" },
        { "H", "G", via = { { 0, 0 }, { 3, 0 } } },
        { "G", "Y" },
        { "A", "B" },
        { "B", "A", via = { { 12, 0 }, { 9, 0 } } },
        { "D", "Z", via = { { 11, 5 }, { 7, 5 } } },
    },
    -- What the runes of each loop show at the start.
    shapes = { G = 1, H = 0, A = 0, B = 1 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = { { from = "A", pos = { 9, 3 }, dir = 2 } },
}
