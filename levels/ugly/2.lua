-- The rule in use. One slide can block one arrow, uncover what another saw, and step into the way of a third.
return {
    name = "While You Are Up",
    tile = 16, w = 19, h = 9,
    altars = { { pos = { 5, 4 }, inputs = { "XL", "R" } } },
    nodes = {
        XL = { 2, 4 },
        XM = { 0, 4 },
        XO = { 2, 7 },
        R = { 8, 4 },
        D = { 14, 6 },
        E = { 16, 2 },
        G = { 14, 8 },
        F = { 18, 2 },
        B = { 10, 0 },
        A = { 18, 4 },
        S0 = { 12, 8 },
    },
    bridges = {
        { "XL", "XM" },
        { "XL", "XO" },
        { "XM", "XO", via = { { 0, 7 } } },
        { "F", "E" },
        { "A", "F" },
        { "D", "G" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "E", pos = { 14, 2 }, dir = 3 },
        { from = "R", pos = { 10, 4 }, dir = 1 },
        { from = "R", pos = { 8, 2 }, dir = 2 },
    },
    sliders = {
        { node = "S0", at = 7, stops = { { 12, 2 }, { 12, 3 }, { 12, 4 }, { 12, 5 }, { 12, 6 }, { 12, 7 }, { 12, 8 } } },
    },
}
