-- The twins feed the same altar, so between them they have to make a dot and a diamond. G starts as the dot, but F
-- has to be it, and needs to see another ring before G will give it up.
return {
    name = "Odd Couple",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 6, 5 }, inputs = { "A", "F", "G" } } },
    nodes = {
        A = { 3, 5 }, B = { 3, 2 }, C = { 0, 5 }, D = { 3, 8 }, E = { 6, 2 },
        F = { 12, 2 }, G = { 9, 6 }, H = { 17, 9 }, I = { 14, 0 }, J = { 14, 9 },
        K = { 16, 2 },
    },
    bridges = {
        { "A", "B" },
        { "A", "C" },
        { "A", "D" },
        { "B", "C", via = { { 0, 2 } } },
        { "B", "E" },
        { "C", "D", via = { { 0, 8 } } },
        { "F", "G", via = { { 12, 6 } } },
        { "G", "F" },
        { "J", "H" },
    },
    shapes = { F = 0, G = 1 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "F", pos = { 12, 0 }, dir = 1 },
        { from = "H", pos = { 17, 0 }, dir = 4 },
        { from = "I", pos = { 14, 2 }, dir = 4 },
        { from = "G", pos = { 9, 9 }, dir = 3 },
    },
}
