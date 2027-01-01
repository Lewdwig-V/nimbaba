-- The rule alone, both ways round. A ring sits in the way of each arrow. Slide it out, and the arrow sees what was behind
-- it, which is the same dot for both. The second arrow has to be turned there first.
return {
    name = "Excuse Me",
    tile = 16, w = 19, h = 12,
    altars = {
        { pos = { 7, 2 }, inputs = { "A", "E" } },
        { pos = { 7, 8 }, inputs = { "B", "F" } },
    },
    nodes = {
        A = { 4, 2 },
        B = { 4, 8 },
        C = { 1, 5 },
        D = { 4, 5 },
        E = { 10, 2 },
        F = { 10, 8 },
        G = { 10, 5 },
        H = { 16, 2 },
        I = { 18, 2 },
        S0 = { 14, 2 },
        S1 = { 16, 5 },
    },
    bridges = {
        { "A", "D" },
        { "A", "C", via = { { 1, 2 } } },
        { "B", "D" },
        { "B", "C", via = { { 1, 8 } } },
        { "C", "D" },
        { "E", "G" },
        { "F", "G" },
        { "H", "I" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "E", pos = { 12, 2 }, dir = 2 },
        { from = "F", pos = { 16, 8 }, dir = 2 },
    },
    sliders = {
        { node = "S0", at = 2, stops = { { 14, 1 }, { 14, 2 } } },
        { node = "S1", at = 1, stops = { { 16, 5 }, { 17, 5 } } },
    },
}
