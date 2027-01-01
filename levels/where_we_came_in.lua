-- The boss. Every arrow is right from the start, and nothing else is: two loops rest the wrong way round, and G ties them
-- into a third. The only way out is to take it apart and put back exactly what was there. The last turn sends a ripple
-- of nine steps through the whole knot, round both loops, before the door opens.
return {
    name = "Where We Came In",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 7, 3 }, inputs = { "A", "E" } }, { pos = { 7, 9 }, inputs = { "B", "F" } } },
    nodes = {
        A = { 4, 3 },
        B = { 4, 9 },
        C = { 1, 6 },
        D = { 4, 6 },
        E = { 12, 2 },
        F = { 12, 9 },
        G = { 15, 11 },
        H = { 18, 11 },
        I = { 18, 5 },
        J = { 16, 9 },
        K = { 16, 2 },
    },
    bridges = {
        { "A", "D" },
        { "A", "C", via = { { 1, 3 } } },
        { "B", "D" },
        { "C", "D" },
        { "E", "F" },
        { "H", "J" },
        { "I", "E" },
        { "K", "I" },
        { "G", "E" },
        { "G", "J" },
    },
    shapes = { E = 1, F = 0, G = 2, H = 1, I = 2, J = 0, K = 0 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "F", pos = { 12, 11 }, dir = 2 },
        { from = "E", pos = { 14, 2 }, dir = 2 },
        { from = "I", pos = { 18, 2 }, dir = 4 },
        { from = "J", pos = { 18, 9 }, dir = 3 },
    },
}
