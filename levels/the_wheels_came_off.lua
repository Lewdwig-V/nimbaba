-- Three wheels, and one carries a loop. Some ripples never end, which is a trap.
return {
    name = "The Wheels Came Off",
    six = true, w = 76, h = 27,
    altars = {
        { pos = { 71, 13 }, inputs = { "L", "M" } },
        { pos = { 34, 2 }, inputs = { "N", "O" } },
    },
    nodes = {
        A = { 17, 7 }, -- rides
        B = { 20, 10 }, -- rides
        C = { 17, 13 }, -- rides
        D = { 8, 10 }, -- rides
        E = { 11, 7 }, -- rides
        G = { 53, 13 }, -- rides
        H = { 66, 18 }, -- rides
        I = { 64, 20 }, -- rides
        J = { 60, 16 }, -- rides
        K = { 14, 16 },
        L = { 65, 13 },
        M = { 74, 16 },
        N = { 37, 5 },
        O = { 26, 2 },
        P = { 5, 13 },
        Q = { 39, 7 },
        R = { 45, 5 },
        S = { 38, 20 },
        U = { 25, 25 },
        W = { 22, 2 },
    },
    shapes = { B = 1, C = 0, D = 1, E = 0 },
    bridges = {
        { "B", "C" },
        { "C", "D" },
        { "D", "E" },
        { "E", "B" },
        { "N", "R" },
        { "Q", "N" },
        { "O", "W" },
    },
    eyes = {
        { from = "K", dir = 8 },
        { from = "M", dir = 10 },
        { from = "O", dir = 6 },
        { from = "R", dir = 7 },
        { from = "S", dir = 9 },
    },
    pivots = {},
    wheels = {
        { pos = { 14, 10 }, r = 3, runes = {
            { node = "A", place = 1 },
            { node = "B", place = 2, dirs = { 9, 6 } },
            { node = "C", place = 3 },
            { node = "D", place = 5 },
            { node = "E", place = 6, dirs = { 5 } },
        } },
        { pos = { 45, 13 }, r = 4, runes = {
            { node = "G", place = 2, dirs = { 9, 5 } },
        } },
        { pos = { 62, 18 }, r = 2, runes = {
            { node = "H", place = 2 },
            { node = "I", place = 3 },
            { node = "J", place = 6 },
        } },
    },
}
