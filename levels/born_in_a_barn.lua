-- Getting out of the way isn't enough: the rune that lets another past has to close the way behind it.
return {
    name = "Born In A Barn",
    tile = 16, w = 19, h = 12,
    altars = { { pos = { 5, 6 }, inputs = { "XL", "R" } } },
    nodes = {
        XL = { 2, 6 },
        XM = { 0, 6 },
        XO = { 2, 9 },
        R = { 8, 6 },
        A = { 10, 4 },
        B = { 10, 10 },
        C = { 18, 6 },
        D = { 12, 0 },
        E = { 8, 0 },
        S0 = { 12, 2 },
        S1 = { 16, 10 },
        S2 = { 13, 4 },
    },
    bridges = {
        { "XL", "XM" },
        { "XL", "XO" },
        { "XM", "XO", via = { { 0, 9 } } },
        { "D", "E" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R", pos = { 10, 6 }, dir = 1 },
        { from = "R", pos = { 8, 8 }, dir = 3 },
    },
    sliders = {
        { node = "S0", at = 1, dir = 1, stops = { { 12, 2 }, { 12, 3 }, { 12, 4 }, { 12, 5 }, { 12, 6 } } },
        { node = "S1", at = 5, stops = { { 16, 6 }, { 16, 7 }, { 16, 8 }, { 16, 9 }, { 16, 10 } } },
        { node = "S2", at = 2, stops = { { 12, 4 }, { 13, 4 }, { 14, 4 } } },
    },
}
