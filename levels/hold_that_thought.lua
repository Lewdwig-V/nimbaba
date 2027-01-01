-- The rule as a trap. The rune with an arrow of its own brings it along. The other is where it belongs from the start, but
-- it is in the way: it has to step aside, and then come back.
return {
    name = "Hold That Thought",
    tile = 16, w = 19, h = 9,
    altars = { { pos = { 5, 4 }, inputs = { "XL", "R" } } },
    nodes = {
        XL = { 2, 4 },
        XM = { 0, 4 },
        XO = { 2, 7 },
        R = { 8, 4 },
        C = { 14, 0 },
        D = { 10, 8 },
        G = { 18, 6 },
        F = { 10, 2 },
        A = { 18, 4 },
        B = { 16, 4 },
        S0 = { 16, 6 },
        S1 = { 14, 6 },
    },
    bridges = {
        { "XL", "XM" },
        { "XL", "XO" },
        { "XM", "XO", via = { { 0, 7 } } },
        { "G", "A" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R", pos = { 8, 0 }, dir = 2 },
        { from = "R", pos = { 10, 4 }, dir = 2 },
    },
    sliders = {
        { node = "S0", at = 7, dir = 2, stops = { { 10, 6 }, { 11, 6 }, { 12, 6 }, { 13, 6 }, { 14, 6 }, { 15, 6 }, { 16, 6 } } },
        { node = "S1", at = 3, stops = { { 14, 4 }, { 14, 5 }, { 14, 6 } } },
    },
}
