-- A secret room, and mean on purpose. One altar with three runes, and two rings that bring arrows in one knot.
return {
    name = "Budge Up",
    tile = 16, w = 19, h = 12,
    altars = {
        { pos = { 5, 5 }, inputs = { "A", "C", "D" } },
    },
    nodes = {
        A = { 2, 5 },
        B = { 2, 8 },
        C = { 5, 2 },
        D = { 8, 5 },
        E = { 16, 11 },
        F = { 0, 9 },
        G = { 10, 3 },
        H = { 10, 7 },
        S0 = { 13, 5 },
        S1 = { 13, 4 },
        S2 = { 13, 2 },
    },
    bridges = {
        { "A", "B" },
        { "C", "F", via = { { 0, 2 } } },
        { "D", "E", via = { { 8, 11 } } },
        { "G", "D" },
        { "H", "E" },
    },
    shapes = { E = 0, H = 1 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "D", pos = { 10, 5 }, dir = 2 },
        { from = "E", pos = { 16, 7 }, dir = 4 },
    },
    sliders = {
        { node = "S0", at = 2, stops = { { 12, 5 }, { 13, 5 }, { 14, 5 } } },
        { node = "S1", at = 1, dir = 1, stops = { { 13, 4 }, { 13, 5 }, { 13, 6 } } },
        { node = "S2", at = 1, dir = 4, stops = { { 13, 2 }, { 14, 2 }, { 15, 2 }, { 16, 2 }, { 17, 2 } } },
    },
}
