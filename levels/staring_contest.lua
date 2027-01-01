-- Two runes that look at each other, and B has to blink first. A can't be a diamond unless B is a ring, and B is a dot
-- for as long as A is a ring. So turning A to B straight away gives the right arrows and the wrong runes.
return {
    name = "Staring Contest",
    w = 12,
    h = 5,
    altars = { { pos = { 4, 2 }, inputs = { "L", "A" } } },
    nodes = {
        L = { 2, 2 }, L1 = { 0, 2 }, L0 = { 2, 4 }, A = { 6, 2 }, B = { 8, 0 }, D = { 9, 4 }, Z = { 11, 4 },
    },
    bridges = {
        { "L", "L1" },
        { "L", "L0" },
        { "L1", "L0", via = { { 0, 4 } } },
        { "B", "A", via = { { 6, 0 } } },
        { "D", "Z" },
    },
    shapes = {},
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "A", pos = { 8, 2 }, dir = 2 },
        { from = "A", pos = { 6, 4 }, dir = 2 },
    },
}
