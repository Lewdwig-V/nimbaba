-- A rune that brings its own arrow sees something else from everywhere it stops, so it changes as it slides.
return {
    name = "View From Here",
    tile = 16, w = 19, h = 12,
    altars = {
        { pos = { 5, 6 }, inputs = { "A", "C" } },
    },
    nodes = {
        A = { 2, 6 },
        B = { 2, 9 },
        C = { 8, 6 },
        D = { 6, 0 },
        E = { 8, 0 },
        S0 = { 16, 6 },
    },
    bridges = {
        { "A", "B" },
        { "E", "D" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "C", pos = { 8, 4 }, dir = 1 },
    },
    sliders = {
        { node = "S0", at = 5, dir = 4, stops = { { 16, 2 }, { 16, 3 }, { 16, 4 }, { 16, 5 }, { 16, 6 } } },
    },
}
