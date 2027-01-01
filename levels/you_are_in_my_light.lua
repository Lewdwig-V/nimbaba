-- The boss. A gate opens and shuts the line between the two altars. The last ripple runs through both.
return {
    name = "You Are In My Light",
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
        G = { 18, 0 },
        H = { 16, 0 },
        I = { 16, 4 },
        S0 = { 18, 6 },
        S1 = { 10, 6 },
        S2 = { 14, 1 },
    },
    bridges = {
        { "A", "D" },
        { "A", "C", via = { { 1, 2 } } },
        { "B", "D" },
        { "C", "D" },
        { "F", "E", via = { { 9, 7 }, { 9, 3 } } },
        { "H", "E", via = { { 16, 2 } } },
        { "G", "H" },
        { "I", "G", via = { { 18, 4 } } },
    },
    shapes = { E = 1, G = 1, H = 0, I = 0 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "E", pos = { 10, 0 }, dir = 2 },
        { from = "F", pos = { 12, 8 }, dir = 3 },
        { from = "E", pos = { 10, 4 }, dir = 2 },
    },
    sliders = {
        { node = "S0", at = 2, stops = { { 18, 5 }, { 18, 6 }, { 18, 7 }, { 18, 8 } } },
        { node = "S1", at = 1, dir = 2, stops = { { 10, 6 }, { 11, 6 } } },
        { node = "S2", at = 2, stops = { { 14, 0 }, { 14, 1 } } },
    },
}
