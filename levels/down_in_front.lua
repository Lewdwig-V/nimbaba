-- A ring can be a help as well as in the way: slide one into view from the side, and one from above.
return {
    name = "Down In Front",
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
        G = { 14, 2 },
        H = { 16, 2 },
        S0 = { 16, 7 },
        S1 = { 11, 6 },
    },
    bridges = {
        { "A", "D" },
        { "A", "C", via = { { 1, 2 } } },
        { "B", "D" },
        { "C", "D" },
        { "E", "G", via = { { 11, 1 }, { 13, 1 } } },
        { "G", "H" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "F", pos = { 14, 8 }, dir = 1 },
        { from = "E", pos = { 12, 2 }, dir = 2 },
    },
    sliders = {
        { node = "S0", at = 1, stops = { { 16, 7 }, { 16, 8 } } },
        { node = "S1", at = 1, stops = { { 11, 6 }, { 12, 6 } } },
    },
}
