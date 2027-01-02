-- One arrow looks through both wheels, and has to get out at the far side.
return {
    name = "Nothing In It",
    six = true, w = 76, h = 13,
    altars = {
        { pos = { 62, 6 }, inputs = { "G", "H" } },
    },
    nodes = {
        A = { 25, 3 }, -- rides
        B = { 31, 3 }, -- rides
        C = { 25, 9 }, -- rides
        D = { 15, 3 }, -- rides
        E = { 18, 6 }, -- rides
        F = { 9, 9 }, -- rides
        G = { 65, 9 },
        H = { 65, 3 },
        I = { 43, 3 },
        L = { 63, 1 },
        N = { 71, 9 },
    },
    shapes = {},
    bridges = {
        { "H", "L" },
        { "G", "N" },
    },
    eyes = {
        { from = "H", dir = 10 },
        { from = "I", dir = 10 },
    },
    pivots = {},
    wheels = {
        { pos = { 28, 6 }, r = 3, runes = {
            { node = "A", place = 6 },
            { node = "B", place = 1 },
            { node = "C", place = 4 },
        } },
        { pos = { 12, 6 }, r = 3, runes = {
            { node = "D", place = 1 },
            { node = "E", place = 2 },
            { node = "F", place = 4 },
        } },
    },
}
