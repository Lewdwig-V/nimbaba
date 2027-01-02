-- An altar that looks finished has to be broken first.
return {
    name = "So Far So Good",
    six = true, w = 76, h = 27,
    altars = {
        { pos = { 42, 8 }, inputs = { "G", "H" } },
        { pos = { 38, 4 }, inputs = { "I", "J" } },
    },
    nodes = {
        A = { 50, 14 }, -- rides
        B = { 50, 20 }, -- rides
        C = { 44, 20 }, -- rides
        D = { 44, 14 }, -- rides
        E = { 64, 16 }, -- rides
        F = { 60, 16 }, -- rides
        G = { 50, 8 },
        H = { 39, 11 },
        I = { 35, 7 },
        J = { 41, 1 },
        K = { 55, 25 },
        L = { 72, 20 },
        M = { 35, 11 },
        P = { 60, 10 },
        T = { 4, 14 },
    },
    shapes = { A = 0, B = 1, C = 0, D = 1 },
    bridges = {
        { "D", "A" },
        { "A", "B" },
        { "B", "C" },
        { "C", "D" },
        { "H", "M" },
        { "I", "H" },
    },
    eyes = {
        { from = "G", dir = 7 },
        { from = "M", dir = 6 },
    },
    pivots = {},
    wheels = {
        { pos = { 47, 17 }, r = 3, runes = {
            { node = "A", place = 1, dirs = { 8 } },
            { node = "B", place = 3, dirs = { 6 } },
            { node = "C", place = 4 },
            { node = "D", place = 6, dirs = { 7 } },
        } },
        { pos = { 62, 18 }, r = 2, runes = {
            { node = "E", place = 1 },
            { node = "F", place = 6, dirs = { 8 } },
        } },
    },
}
