-- Two altars tied together by loops, and two rings to cut them with.
return {
    name = "No After You",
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
        G = { 18, 8 },
        H = { 16, 0 },
        I = { 18, 10 },
        S0 = { 13, 4 },
        S1 = { 16, 3 },
    },
    bridges = {
        { "A", "D" },
        { "A", "C", via = { { 1, 2 } } },
        { "B", "D" },
        { "C", "D" },
        { "F", "E", via = { { 9, 7 }, { 9, 3 } } },
        { "G", "I" },
    },
    shapes = {  },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "E", pos = { 10, 0 }, dir = 2 },
        { from = "F", pos = { 14, 8 }, dir = 2 },
        { from = "E", pos = { 10, 4 }, dir = 2 },
    },
    sliders = {
        { node = "S0", at = 4, stops = { { 13, 1 }, { 13, 2 }, { 13, 3 }, { 13, 4 } } },
        { node = "S1", at = 4, stops = { { 13, 3 }, { 14, 3 }, { 15, 3 }, { 16, 3 }, { 17, 3 } } },
    },
}
