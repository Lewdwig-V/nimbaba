-- Everything starts in its place again, with no example, and a knot of loops that remembers what it saw last.
return {
    name = "Nothing To See Here",
    tile = 16, w = 19, h = 12,
    altars = {
        { pos = { 9, 6 }, inputs = { "A", "B" } },
    },
    nodes = {
        A = { 6, 6 },
        B = { 12, 6 },
        C = { 4, 8 },
        D = { 4, 4 },
        E = { 2, 6 },
        S0 = { 15, 8 },
    },
    bridges = {
        { "A", "C" },
        { "A", "D", via = { { 6, 4 } } },
        { "E", "D", via = { { 2, 4 } } },
    },
    shapes = { D = 0, E = 1 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "D", pos = { 4, 6 }, dir = 4 },
        { from = "C", pos = { 6, 8 }, dir = 2 },
    },
    sliders = {
        { node = "S0", at = 3, stops = { { 15, 6 }, { 15, 7 }, { 15, 8 }, { 15, 9 }, { 15, 10 } } },
    },
}
