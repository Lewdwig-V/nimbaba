-- A rune that brings its own arrow sees something else wherever it stops, so it changes as it slides. Two do here, and
-- one stands where their slots cross.
return {
    name = "View From Here",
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
        G = { 14, 6 },
        H = { 18, 0 },
        S0 = { 14, 0 },
        S1 = { 14, 2 },
    },
    bridges = {
        { "A", "D" },
        { "A", "C", via = { { 1, 2 } } },
        { "B", "D" },
        { "C", "D" },
        { "E", "F", via = { { 9, 3 }, { 9, 7 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "F", pos = { 16, 8 }, dir = 2 },
        { from = "E", pos = { 10, 4 }, dir = 3 },
    },
    sliders = {
        { node = "S0", at = 1, dir = 2, stops = { { 14, 0 }, { 14, 1 }, { 14, 2 }, { 14, 3 }, { 14, 4 } } },
        { node = "S1", at = 2, dir = 3, stops = { { 13, 2 }, { 14, 2 }, { 15, 2 }, { 16, 2 } } },
    },
}
