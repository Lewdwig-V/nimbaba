-- Everything starts in its place, and turning arrows away and back is not enough here. The ring has to leave too.
return {
    name = "As You Were",
    tile = 16, w = 19, h = 12,
    altars = {
        { pos = { 5, 6 }, inputs = { "A", "D" } },
    },
    nodes = {
        A = { 2, 6 },
        B = { 0, 6 },
        C = { 2, 9 },
        D = { 8, 6 },
        E = { 12, 2 },
        F = { 10, 4 },
        G = { 10, 10 },
        S0 = { 15, 8 },
    },
    bridges = {
        { "A", "B" },
        { "A", "C" },
        { "B", "C", via = { { 0, 9 } } },
        { "E", "F", via = { { 12, 4 } } },
        { "F", "D", via = { { 8, 4 } } },
        { "F", "E", via = { { 10, 2 } } },
    },
    shapes = { D = 1, E = 1, F = 0 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "D", pos = { 10, 6 }, dir = 1 },
        { from = "D", pos = { 8, 8 }, dir = 2 },
    },
    sliders = {
        { node = "S0", at = 2, stops = { { 15, 7 }, { 15, 8 }, { 15, 9 }, { 15, 10 } } },
    },
}
