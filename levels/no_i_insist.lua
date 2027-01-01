-- A secret room, and mean on purpose. Two altars, six pieces, and a good many turns that never stop rippling.
return {
    name = "No I Insist",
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
        G = { 12, 4 },
        H = { 14, 4 },
        I = { 14, 6 },
        S0 = { 16, 2 },
        S1 = { 14, 2 },
        S2 = { 0, 0 },
    },
    bridges = {
        { "A", "D" },
        { "A", "C", via = { { 1, 2 } } },
        { "B", "D" },
        { "C", "D" },
        { "H", "I" },
        { "I", "F", via = { { 14, 8 } } },
        { "G", "H" },
    },
    shapes = { F = 0, I = 1 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "F", pos = { 10, 6 }, dir = 2 },
        { from = "E", pos = { 12, 2 }, dir = 3 },
        { from = "E", pos = { 10, 0 }, dir = 4 },
    },
    sliders = {
        { node = "S0", at = 3, stops = { { 16, 0 }, { 16, 1 }, { 16, 2 }, { 16, 3 } } },
        { node = "S1", at = 1, dir = 3, stops = { { 14, 2 }, { 15, 2 }, { 16, 2 }, { 17, 2 } } },
        { node = "S2", at = 1, stops = { { 0, 0 }, { 0, 1 }, { 0, 2 }, { 0, 3 } } },
    },
}
