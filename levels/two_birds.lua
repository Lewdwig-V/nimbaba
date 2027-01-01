-- One ring, and two altars that could use it.
return {
    name = "Two Birds",
    tile = 16, w = 19, h = 12,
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
        G = { 12, 2 },
        H = { 14, 2 },
        I = { 14, 8 },
        S0 = { 18, 7 },
    },
    bridges = {
        { "A", "D" },
        { "A", "C", via = { { 1, 2 } } },
        { "B", "D" },
        { "C", "D" },
        { "E", "G" },
        { "G", "H" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "F", pos = { 12, 8 }, dir = 1 },
        { from = "E", pos = { 10, 6 }, dir = 3 },
    },
    sliders = {
        { node = "S0", at = 3, stops = { { 18, 5 }, { 18, 6 }, { 18, 7 } } },
    },
}
