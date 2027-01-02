-- A loop of three. Whichever rune has the way out is the diamond, and it starts in the wrong place. Opening the
-- right way out as well changes nothing. The wrong one has to go, and closing it first leaves a ripple that never
-- ends. B has to stop looking at a dot, or it is the diamond itself.
return {
    name = "Round Table",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 5, 3 }, inputs = { "L2", "A" } } },
    nodes = {
        L2 = { 2, 3 }, L1 = { 2, 5 }, L0 = { 4, 5 }, A = { 8, 3 }, B = { 12, 3 }, C = { 8, 7 },
        X = { 11, 1 }, P = { 15, 1 }, Q = { 15, 6 }, T = { 17, 3 }, Y = { 5, 9 }, Z = { 11, 9 },
    },
    bridges = {
        { "L2", "L1" },
        { "L2", "L0" },
        { "L1", "L0" },
        { "A", "B" },
        { "B", "C" },
        { "C", "A" },
        { "P", "X" },
        { "T", "Q", via = { { 17, 6 } } },
    },
    shapes = { A = 1, B = 0, C = 2 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "A", pos = { 8, 1 }, dir = 4 },
        { from = "B", pos = { 15, 3 }, dir = 1 },
        { from = "C", pos = { 8, 9 }, dir = 4 },
    },
}
