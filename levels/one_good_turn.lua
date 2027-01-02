-- Two wheels, and two arrows that never move: one waits for the rune with a dot, the other for the empty one.
return {
    name = "One Good Turn",
    six = true, w = 38, h = 13,
    altars = {
        { pos = { 24, 2 }, inputs = { "C", "D" } },
        { pos = { 17, 11 }, inputs = { "J", "I" } },
    },
    nodes = {
        A = { 6, 2 }, -- rides
        B = { 10, 2 }, -- rides
        C = { 18, 2 },
        D = { 30, 2 },
        E = { 27, 5 },
        F = { 33, 5 },
        K = { 21, 5 },
        G = { 33, 9 }, -- rides
        H = { 31, 11 }, -- rides
        I = { 23, 11 },
        J = { 11, 11 },
        L = { 14, 8 },
    },
    shapes = {},
    bridges = {
        { "A", "B" },
        { "C", "K" },
        { "D", "E" },
        { "D", "F" },
        { "E", "F" },
        { "H", "G" },
        { "J", "L" },
    },
    eyes = {
        { from = "C", dir = 10 },
        { from = "I", dir = 9 },
    },
    pivots = {},
    wheels = {
        { pos = { 8, 4 }, r = 2, runes = {
            { node = "A", place = 6 },
            { node = "B", place = 1 },
        } },
        { pos = { 29, 9 }, r = 2, runes = {
            { node = "G", place = 2 },
            { node = "H", place = 3 },
        } },
    },
}
