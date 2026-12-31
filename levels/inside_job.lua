-- T starts right, and so do most of the arrows, but the right arrows leave the twins the wrong way round. The
-- quickest way out is to break T and let it rebuild itself.
return {
    name = "Inside Job",
    tile = 16,
    w = 19,
    h = 12,
    sign = { 3, 3 },
    altars = { { pos = { 6, 5 }, inputs = { "T", "R", "S" } } },
    nodes = {
        R = { 10, 3 }, S = { 10, 7 }, T = { 3, 5 }, A = { 3, 11 }, B = { 0, 7 },
        C = { 0, 3 }, D = { 16, 9 },
    },
    bridges = {
        { "R", "S" },
        { "S", "R", via = { { 11, 6 }, { 11, 4 } } },
        { "D", "A", via = { { 16, 11 } } },
        { "T", "B" },
        { "B", "A" },
    },
    shapes = { R = 0, S = 1, T = 2, A = 0, B = 1 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "C", pos = { 0, 5 }, dir = 4 },
        { from = "R", pos = { 16, 3 }, dir = 2 },
        { from = "T", pos = { 3, 3 }, dir = 4 },
        { from = "A", pos = { 3, 7 }, dir = 1 },
    },
}
