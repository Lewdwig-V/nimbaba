-- The first room in this world with two altars, and one loop feeds both. E and F look at each other, so whatever one
-- of them is, the other can't be. The painting is for whoever has beaten the last room.
return {
    name = "Six of One",
    tile = 16,
    w = 19,
    h = 12,
    sign = { 3, 3 },
    paint = { pos = { 13, 9 }, runes = { 3, 3 }, way = 2 },
    altars = { { pos = { 7, 3 }, inputs = { "A", "E" } }, { pos = { 7, 9 }, inputs = { "B", "F" } } },
    nodes = {
        A = { 4, 3 }, B = { 4, 9 }, C = { 1, 6 }, D = { 4, 6 }, E = { 10, 4 },
        F = { 10, 11 }, G = { 12, 2 }, H = { 18, 8 }, I = { 0, 10 }, J = { 18, 4 },
        K = { 12, 6 },
    },
    bridges = {
        { "A", "D" },
        { "A", "C", via = { { 1, 3 } } },
        { "B", "D" },
        { "C", "D" },
        { "E", "F", via = { { 9, 5 }, { 9, 10 } } },
        { "F", "E", via = { { 11, 10 }, { 11, 5 } } },
    },
    shapes = { E = 1, F = 0 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "E", pos = { 10, 2 }, dir = 2 },
        { from = "F", pos = { 12, 11 }, dir = 2 },
        { from = "K", pos = { 18, 6 }, dir = 1 },
        { from = "K", pos = { 10, 6 }, dir = 3 },
    },
}
