-- Teaches that a loop remembers: the same arrows can rest in two ways. Turning its pivot away and back moves each loop at the
-- sides from the shapes it starts with to those of the grey one in the middle, which both altars match against.
-- The loose arrow is right from the start, or chance would win this nearly every time.
return {
    name = "There and Back Again",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 5, 3 }, inputs = { "B", "R" } }, { pos = { 13, 3 }, inputs = { "E", "R" } } },
    nodes = {
        A = { 0, 1 }, B = { 2, 3 }, C = { 2, 6 }, Z = { 0, 9 }, V = { 5, 9 },
        S = { 11, 1 }, R = { 9, 3 }, R1 = { 9, 6 }, R0 = { 9, 9 },
        D = { 18, 1 }, E = { 16, 3 }, F = { 16, 6 },
    },
    bridges = {
        { "B", "A" },
        { "A", "B", via = { { 2, 1 } } },
        { "B", "C" },
        { "R", "S" },
        { "S", "R", via = { { 9, 1 } } },
        { "R", "R1" },
        { "R1", "R0" },
        { "V", "R0" },
        { "E", "D" },
        { "D", "E", via = { { 16, 1 } } },
        { "E", "F" },
    },
    shapes = { A = 1, B = 0, R = 2, S = 0, D = 1, E = 0 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "C", pos = { 2, 9 }, dir = 4 },
        { from = "C", pos = { 5, 6 }, dir = 1 },
        { from = "F", pos = { 16, 9 }, dir = 4 },
    },
}
