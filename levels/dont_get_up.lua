-- A secret room, and mean on purpose. Few boards, and knowing the answer hardly helps: almost no way to it works.
return {
    name = "Dont Get Up",
    tile = 16, w = 19, h = 12,
    altars = {
        { pos = { 6, 5 }, inputs = { "A", "F" } },
    },
    nodes = {
        A = { 3, 5 },
        B = { 3, 2 },
        C = { 0, 5 },
        D = { 3, 8 },
        E = { 6, 2 },
        F = { 9, 5 },
        G = { 10, 7 },
        H = { 16, 5 },
        I = { 12, 9 },
        J = { 16, 9 },
        S0 = { 18, 1 },
        S1 = { 12, 1 },
    },
    bridges = {
        { "A", "B" },
        { "A", "C" },
        { "A", "D" },
        { "B", "C", via = { { 0, 2 } } },
        { "B", "E" },
        { "C", "D", via = { { 0, 8 } } },
        { "F", "G", via = { { 10, 5 } } },
        { "F", "H", via = { { 10, 4 }, { 15, 4 } } },
        { "F", "I", via = { { 9, 9 } } },
        { "J", "I", via = { { 15, 10 }, { 13, 10 } } },
        { "G", "I" },
        { "H", "F", via = { { 15, 6 }, { 10, 6 } } },
    },
    shapes = { F = 2, H = 0, I = 0, J = 1 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "I", pos = { 14, 9 }, dir = 2 },
        { from = "G", pos = { 12, 7 }, dir = 3 },
    },
    sliders = {
        { node = "S0", at = 1, stops = { { 18, 1 }, { 18, 2 } } },
        { node = "S1", at = 2, dir = 2, stops = { { 11, 1 }, { 12, 1 }, { 13, 1 }, { 14, 1 } } },
    },
}
