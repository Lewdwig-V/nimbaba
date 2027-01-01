-- The rule in use. One slide can uncover what one arrow saw, and step into the way of two others.
return {
    name = "While You Are Up",
    tile = 16, w = 19, h = 9,
    altars = { { pos = { 5, 4 }, inputs = { "XL", "R" } } },
    nodes = {
        XL = { 2, 4 },
        XM = { 0, 4 },
        XO = { 2, 7 },
        R = { 8, 4 },
        B = { 14, 0 },
        D = { 18, 0 },
        F = { 8, 0 },
        G = { 16, 2 },
        A = { 14, 2 },
        C = { 16, 0 },
        S0 = { 12, 4 },
    },
    bridges = {
        { "XL", "XM" },
        { "XL", "XO" },
        { "XM", "XO", via = { { 0, 7 } } },
        { "A", "G" },
        { "G", "D" },
        { "G", "C" },
        { "C", "B" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R", pos = { 8, 6 }, dir = 4 },
        { from = "R", pos = { 8, 2 }, dir = 1 },
        { from = "D", pos = { 18, 6 }, dir = 2 },
    },
    sliders = {
        { node = "S0", at = 3, stops = { { 12, 2 }, { 12, 3 }, { 12, 4 }, { 12, 5 }, { 12, 6 } } },
    },
}
