-- Two altars, and two runes whose ways cross, so one always has to wait.
-- Two paintings, one under a ring, and both want a ring at once.
return {
    name = "Right Of Way",
    tile = 16, w = 19, h = 12,
    paint = { floor = { { at = { 18, 5 }, rune = 0 }, { at = { 16, 5 }, rune = 0 } }, way = 3 },
    altars = {
        { pos = { 7, 2 }, inputs = { "A", "E" } },
        { pos = { 7, 8 }, inputs = { "B", "F" } },
    },
    nodes = {
        A = { 4, 2 },
        B = { 4, 8 },
        C = { 1, 5 },
        D = { 4, 5 },
        E = { 10, 2 },
        F = { 10, 8 },
        G = { 16, 0 },
        H = { 14, 2 },
        I = { 2, 0 },
        S0 = { 14, 5 },
        S1 = { 16, 5 },
    },
    bridges = {
        { "A", "D" },
        { "A", "C", via = { { 1, 2 } } },
        { "B", "D" },
        { "C", "D" },
        { "E", "H" },
        { "H", "G" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "F", pos = { 10, 4 }, dir = 1 },
        { from = "G", pos = { 18, 0 }, dir = 2 },
        { from = "E", pos = { 10, 0 }, dir = 4 },
    },
    sliders = {
        { node = "S0", at = 1, stops = { { 14, 5 }, { 15, 5 }, { 16, 5 }, { 17, 5 }, { 18, 5 } } },
        { node = "S1", at = 2, dir = 1, stops = { { 16, 4 }, { 16, 5 }, { 16, 6 }, { 16, 7 }, { 16, 8 } } },
    },
}
