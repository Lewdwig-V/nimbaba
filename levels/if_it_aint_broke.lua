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
        C = { 14, 8 },
        D = { 10, 2 },
        E = { 14, 6 },
        S0 = { 3, 4 },
        S1 = { 4, 2 },
    },
    bridges = {
        { "B", "C", via = { { 12, 8 } } },
        { "B", "E" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "A", pos = { 4, 6 }, dir = 1 },
        { from = "D", pos = { 10, 0 }, dir = 2 },
    },
    sliders = {
        { node = "S0", at = 5, stops = { { 3, 0 }, { 3, 1 }, { 3, 2 }, { 3, 3 }, { 3, 4 } } },
        { node = "S1", at = 2, dir = 2, stops = { { 3, 2 }, { 4, 2 }, { 5, 2 }, { 6, 2 }, { 7, 2 } } },
    },
}
