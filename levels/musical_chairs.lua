-- Three runes that slide, and they all want to get past each other.
-- The painting is under a ring, and wants a dot there.
return {
    name = "Musical Chairs",
    tile = 16, w = 19, h = 12,
    paint = { floor = { { at = { 1, 4 }, rune = 1 } }, way = 2 },
    altars = {
        { pos = { 9, 6 }, inputs = { "A", "B" } },
    },
    nodes = {
        A = { 6, 6 },
        B = { 12, 6 },
        C = { 12, 2 },
        D = { 8, 0 },
        E = { 14, 6 },
        S0 = { 1, 9 },
        S1 = { 1, 6 },
        S2 = { 1, 4 },
    },
    bridges = {
        { "C", "D", via = { { 12, 0 } } },
        { "B", "C" },
        { "B", "E" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "A", pos = { 4, 6 }, dir = 4 },
        { from = "C", pos = { 8, 2 }, dir = 1 },
    },
    sliders = {
        { node = "S0", at = 1, stops = { { 1, 9 }, { 2, 9 }, { 3, 9 }, { 4, 9 } } },
        { node = "S1", at = 5, dir = 3, stops = { { 1, 2 }, { 1, 3 }, { 1, 4 }, { 1, 5 }, { 1, 6 } } },
        { node = "S2", at = 1, stops = { { 1, 4 }, { 2, 4 }, { 3, 4 } } },
    },
}
