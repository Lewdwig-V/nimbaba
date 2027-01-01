-- F needs a ring, a dot and a diamond. The dot, G, is inside F's own loop, and only appears once F has been a
-- diamond without it. J is the diamond that F needs, and is built last.
return {
    name = "Double Booked",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 6, 5 }, inputs = { "A", "F" } } },
    nodes = {
        A = { 3, 5 }, B = { 3, 2 }, C = { 0, 5 }, D = { 3, 8 }, E = { 6, 2 },
        F = { 10, 4 }, G = { 12, 10 }, H = { 9, 1 }, I = { 16, 10 }, J = { 18, 3 },
    },
    bridges = {
        { "A", "B" },
        { "A", "C" },
        { "A", "D" },
        { "B", "C", via = { { 0, 2 } } },
        { "B", "E" },
        { "C", "D", via = { { 0, 8 } } },
        { "G", "F" },
        { "F", "G", via = { { 10, 10 } } },
        { "F", "I", via = { { 16, 4 } } },
        { "F", "J" },
        { "H", "J" },
    },
    shapes = { F = 1, G = 0 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "G", pos = { 14, 10 }, dir = 3 },
        { from = "J", pos = { 18, 10 }, dir = 2 },
        { from = "J", pos = { 18, 1 }, dir = 2 },
        { from = "H", pos = { 9, 8 }, dir = 2 },
    },
}
