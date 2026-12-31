-- A secret room, and mean on purpose. Two altars take three runes each and share C, with no example to say what any
-- of them should be.
return {
    name = "Well You Asked",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 3, 2 }, inputs = { "A", "B", "C" } }, { pos = { 6, 9 }, inputs = { "D", "E", "C" } } },
    nodes = {
        A = { 3, 7 }, B = { 8, 2 }, C = { 6, 5 }, D = { 9, 10 }, E = { 10, 7 },
        F = { 18, 0 }, G = { 18, 5 }, H = { 6, 0 }, I = { 11, 5 }, J = { 18, 10 },
    },
    bridges = {
        { "I", "G" },
        { "I", "B" },
        { "E", "A" },
        { "E", "I" },
        { "F", "G" },
    },
    shapes = { B = 0, I = 1 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "I", pos = { 11, 10 }, dir = 2 },
        { from = "B", pos = { 8, 5 }, dir = 2 },
        { from = "G", pos = { 18, 8 }, dir = 4 },
        { from = "I", pos = { 11, 0 }, dir = 4 },
        { from = "C", pos = { 6, 3 }, dir = 1 },
    },
}
