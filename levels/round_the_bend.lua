-- Two wheels, and one of them carries a loop.
return {
    name = "Round The Bend",
    six = true, w = 76, h = 27,
    altars = {
        { pos = { 25, 17 }, inputs = { "G", "H" } },
        { pos = { 71, 3 }, inputs = { "J", "K" } },
    },
    nodes = {
        A = { 7, 3 }, -- rides
        B = { 13, 3 }, -- rides
        C = { 13, 9 }, -- rides
        D = { 7, 9 }, -- rides
        E = { 49, 17 }, -- rides
        G = { 28, 20 },
        H = { 28, 14 },
        I = { 32, 20 },
        J = { 65, 3 },
        K = { 74, 6 },
        L = { 28, 6 },
        M = { 5, 11 },
        N = { 74, 20 },
        O = { 28, 24 },
        P = { 32, 16 },
        Q = { 18, 20 },
        R = { 58, 6 },
        U = { 15, 23 },
        V = { 25, 9 },
    },
    shapes = { A = 0, B = 1, C = 0, D = 1 },
    bridges = {
        { "C", "D" },
        { "D", "A" },
        { "A", "B" },
        { "B", "C" },
        { "G", "I" },
        { "O", "I" },
        { "G", "P" },
        { "Q", "U" },
        { "L", "V" },
    },
    eyes = {
        { from = "I", dir = 9 },
        { from = "J", dir = 10 },
        { from = "K", dir = 10 },
    },
    pivots = {
        { from = "H", pos = { 24, 14 }, dir = 10, reach = "six" },
    },
    wheels = {
        { pos = { 10, 6 }, r = 3, runes = {
            { node = "A", place = 6, dirs = { 8 } },
            { node = "B", place = 1, dirs = { 5 } },
            { node = "C", place = 3 },
            { node = "D", place = 4 },
        } },
        { pos = { 43, 17 }, r = 3, runes = {
            { node = "E", place = 2, dirs = { 8 } },
        } },
    },
}
