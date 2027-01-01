-- The boss. Every arrow is right from the start, and nothing else is: two loops rest the wrong way round, one behind
-- the other. The only way out is to take it apart and put back exactly what was there.
return {
    name = "Where We Came In",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 7, 3 }, inputs = { "A", "E" } }, { pos = { 7, 9 }, inputs = { "B", "F" } } },
    nodes = {
        A = { 4, 3 }, B = { 4, 9 }, C = { 1, 6 }, D = { 4, 6 }, E = { 18, 0 },
        F = { 12, 4 }, G = { 11, 7 }, H = { 18, 11 }, I = { 18, 7 }, J = { 16, 9 },
        K = { 13, 11 },
    },
    bridges = {
        { "A", "D" },
        { "A", "C", via = { { 1, 3 } } },
        { "B", "D" },
        { "C", "D" },
        { "E", "F" },
        { "F", "E", via = { { 12, 0 } } },
        { "F", "J" },
        { "F", "I" },
        { "J", "K" },
        { "H", "J" },
        { "F", "D" },
    },
    shapes = { E = 1, F = 2, H = 2, J = 1 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "H", pos = { 15, 11 }, dir = 4 },
        { from = "E", pos = { 18, 4 }, dir = 3 },
        { from = "I", pos = { 13, 7 }, dir = 1 },
        { from = "J", pos = { 18, 9 }, dir = 3 },
    },
}
