-- The first room in this world with two altars, and one loop feeds both. E and F look at each other, so whatever one
-- of them is, the other can't be. The last turn changes every rune that can change, some of them twice.
return {
    name = "Six of One",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 7, 3 }, inputs = { "A", "E" } }, { pos = { 7, 9 }, inputs = { "B", "F" } } },
    nodes = {
        A = { 4, 3 },
        B = { 4, 9 },
        C = { 1, 6 },
        D = { 4, 6 },
        E = { 7, 6 },
        F = { 10, 10 },
        G = { 0, 9 },
        H = { 10, 2 },
        I = { 0, 0 },
        J = { 7, 0 },
        K = { 12, 6 },
        L = { 15, 2 },
    },
    bridges = {
        { "A", "D" },
        { "A", "C", via = { { 1, 3 } } },
        { "B", "D" },
        { "C", "D" },
        { "F", "E", via = { { 10, 6 } } },
        { "E", "H" },
        { "J", "I" },
        { "E", "F" },
        { "J", "K" },
        { "L", "K", via = { { 15, 6 } } },
        { "L", "J" },
    },
    shapes = { E = 1, F = 0 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "I", pos = { 0, 4 }, dir = 3 },
        { from = "F", pos = { 12, 10 }, dir = 2 },
        { from = "H", pos = { 10, 0 }, dir = 1 },
        { from = "K", pos = { 12, 2 }, dir = 1 },
    },
}
