-- One rune rides each wheel, and its own arrow swings round with it. It has to be looked at, and to look.
return {
    name = "Take It For A Spin",
    six = true, w = 38, h = 13,
    altars = {
        { pos = { 8, 10 }, inputs = { "E", "F" } },
        { pos = { 30, 4 }, inputs = { "G", "H" } },
    },
    nodes = {
        A = { 17, 5 }, -- rides
        C = { 22, 8 }, -- rides
        E = { 14, 10 },
        F = { 11, 7 },
        G = { 33, 1 },
        H = { 33, 7 },
        I = { 5, 1 },
        J = { 34, 10 },
        K = { 16, 8 },
        L = { 8, 4 },
        M = { 5, 7 },
    },
    shapes = {},
    bridges = {
        { "E", "K" },
        { "F", "L" },
        { "F", "M" },
        { "L", "M" },
    },
    eyes = {
        { from = "E", dir = 9 },
        { from = "G", dir = 10 },
    },
    pivots = {},
    wheels = {
        { pos = { 15, 3 }, r = 2, runes = {
            { node = "A", place = 3, dirs = { 9 } },
        } },
        { pos = { 26, 8 }, r = 2, runes = {
            { node = "C", place = 5, dirs = { 6 } },
        } },
    },
}
