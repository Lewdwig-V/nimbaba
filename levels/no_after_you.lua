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
        G = { 16, 4 },
        H = { 12, 4 },
        I = { 16, 6 },
        S0 = { 12, 0 },
        S1 = { 18, 11 },
    },
    bridges = {
        { "A", "D" },
        { "A", "C", via = { { 1, 2 } } },
        { "B", "D" },
        { "C", "D" },
        { "F", "E", via = { { 9, 7 }, { 9, 3 } } },
        { "I", "G" },
        { "H", "E" },
    },
    shapes = { E = 1, H = 0 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "E", pos = { 10, 4 }, dir = 2 },
        { from = "E", pos = { 12, 2 }, dir = 1 },
        { from = "F", pos = { 16, 8 }, dir = 1 },
    },
    sliders = {
        { node = "S0", at = 4, stops = { { 9, 0 }, { 10, 0 }, { 11, 0 }, { 12, 0 } } },
        { node = "S1", at = 5, stops = { { 14, 11 }, { 15, 11 }, { 16, 11 }, { 17, 11 }, { 18, 11 } } },
    },
}
