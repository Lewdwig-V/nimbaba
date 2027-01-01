-- A ring can be a help as well as in the way: slide one into view.
return {
    name = "Down In Front",
    tile = 16, w = 19, h = 12,
    altars = {
        { pos = { 5, 6 }, inputs = { "A", "C" } },
    },
    nodes = {
        A = { 2, 6 },
        B = { 2, 9 },
        C = { 8, 6 },
        D = { 10, 4 },
        E = { 12, 4 },
        S0 = { 16, 8 },
    },
    bridges = {
        { "A", "B" },
        { "E", "D" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "C", pos = { 12, 6 }, dir = 1 },
    },
    sliders = {
        { node = "S0", at = 3, stops = { { 16, 6 }, { 16, 7 }, { 16, 8 } } },
    },
}
