-- Every pivot is right from the start, and turning one only hides that. What slides is what is wrong.
return {
    name = "If It Aint Broke",
    tile = 16, w = 19, h = 12,
    altars = {
        { pos = { 9, 6 }, inputs = { "A", "B" } },
    },
    nodes = {
        A = { 6, 6 },
        B = { 12, 6 },
        C = { 4, 4 },
        D = { 6, 4 },
        E = { 16, 10 },
        S0 = { 16, 2 },
        S1 = { 16, 4 },
    },
    bridges = {
        { "A", "C", via = { { 4, 6 } } },
        { "C", "D" },
        { "A", "D" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "B", pos = { 12, 4 }, dir = 2 },
        { from = "B", pos = { 14, 6 }, dir = 2 },
    },
    sliders = {
        { node = "S0", at = 1, stops = { { 16, 2 }, { 16, 3 }, { 16, 4 }, { 16, 5 }, { 16, 6 } } },
        { node = "S1", at = 2, dir = 3, stops = { { 15, 4 }, { 16, 4 }, { 17, 4 }, { 18, 4 } } },
    },
}
