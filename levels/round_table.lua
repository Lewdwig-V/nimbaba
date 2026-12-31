-- A loop of three. One way out frees all of it, and whichever rune has the way out is the diamond.
-- It starts free, with the diamond in the wrong place. Opening the right way out as well changes nothing: the wrong
-- one has to go, and closing it first jams the loop.
return {
    name = "Round Table",
    w = 13,
    h = 8,
    altars = { { pos = { 4, 2 }, inputs = { "L2", "A" } } },
    nodes = {
        L2 = { 1, 2 }, L1 = { 1, 4 }, L0 = { 3, 4 },
        A = { 7, 2 }, B = { 10, 2 }, C = { 7, 5 }, X = { 10, 0 }, Y = { 4, 7 }, Z = { 10, 7 },
    },
    bridges = {
        { "L2", "L1" },
        { "L2", "L0" },
        { "L1", "L0" },
        { "A", "B" },
        { "B", "C" },
        { "C", "A" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "A", pos = { 7, 0 }, dir = 4 },
        { from = "C", pos = { 7, 7 }, dir = 4 },
    },
}
