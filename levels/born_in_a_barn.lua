-- Getting out of the way isn't enough: the rune that lets another past has to close the way behind it.
-- The painting is one stop past where the answer is, in plain sight.
return {
    name = "Born In A Barn",
    tile = 16, w = 19, h = 12,
    paint = { floor = { { at = { 1, 1 }, rune = 1 } }, way = 1 },
    altars = {
        { pos = { 9, 6 }, inputs = { "A", "B" } },
    },
    nodes = {
        A = { 6, 6 },
        B = { 12, 6 },
        C = { 4, 8 },
        D = { 8, 2 },
        E = { 6, 4 },
        S0 = { 15, 0 },
        S1 = { 1, 4 },
        S2 = { 1, 3 },
    },
    bridges = {
        { "A", "C", via = { { 4, 6 } } },
        { "A", "E" },
        { "E", "D", via = { { 8, 4 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "B", pos = { 14, 6 }, dir = 2 },
        { from = "E", pos = { 6, 2 }, dir = 2 },
    },
    sliders = {
        { node = "S0", at = 4, stops = { { 12, 0 }, { 13, 0 }, { 14, 0 }, { 15, 0 }, { 16, 0 } } },
        { node = "S1", at = 5, dir = 3, stops = { { 1, 0 }, { 1, 1 }, { 1, 2 }, { 1, 3 }, { 1, 4 } } },
        { node = "S2", at = 2, stops = { { 0, 3 }, { 1, 3 }, { 2, 3 }, { 3, 3 }, { 4, 3 } } },
    },
}
