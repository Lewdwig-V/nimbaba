-- A loop of three. Whichever rune has the way out is the diamond, and it starts in the wrong place. Opening the
-- right way out as well changes nothing. The wrong one has to go, and closing it first leaves a ripple that never
-- ends.
return {
    name = "Round Table",
    w = 13,
    h = 8,
    altars = { { pos = { 4, 2 }, inputs = { "L2", "A" } } },
    nodes = {
        L2 = { 1, 2 }, L1 = { 1, 4 }, L0 = { 3, 4 }, A = { 7, 2 }, B = { 10, 2 },
        C = { 7, 5 }, X = { 10, 0 }, Y = { 4, 7 }, Z = { 10, 7 },
    },
    bridges = {
        { "L2", "L1" },
        { "L2", "L0" },
        { "L1", "L0" },
        { "A", "B" },
        { "B", "C" },
        { "C", "A" },
    },
    shapes = { A = 1, B = 0, C = 2 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "A", pos = { 7, 0 }, dir = 4 },
        { from = "C", pos = { 7, 7 }, dir = 4 },
    },
}
