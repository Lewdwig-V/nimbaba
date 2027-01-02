-- The first slide in a room with a loop. The arrows and the ring are right from the start and the runes are not: the
-- ring only has to step out of sight for a moment, and back.
return {
    name = "Dont Mind Me",
    tile = 16, w = 19, h = 12,
    altars = {
        { pos = { 5, 6 }, inputs = { "A", "C" } },
    },
    nodes = {
        A = { 2, 6 },
        B = { 2, 9 },
        C = { 8, 6 },
        D = { 8, 4 },
        E = { 12, 8 },
        F = { 10, 6 },
        G = { 11, 9 },
        H = { 11, 11 },
        I = { 8, 11 },
        S0 = { 14, 0 },
    },
    bridges = {
        { "A", "B" },
        { "C", "F" },
        { "F", "E", via = { { 10, 8 } } },
        { "C", "D" },
        { "G", "H" },
        { "I", "H" },
        { "F", "D" },
        { "D", "F", via = { { 10, 4 } } },
    },
    shapes = { D = 1, F = 0 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "E", pos = { 14, 8 }, dir = 1 },
        { from = "C", pos = { 8, 9 }, dir = 4 },
    },
    sliders = {
        { node = "S0", at = 3, stops = { { 12, 0 }, { 13, 0 }, { 14, 0 }, { 15, 0 } } },
    },
}
