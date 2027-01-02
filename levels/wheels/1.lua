-- A rough room with wheels. Runes ride with their arrows, so one turn changes what they see and who sees them.
-- Found by tools/wheels.
return {
    name = "Round The Houses",
    six = true, w = 76, h = 27,
    altars = {
        { pos = { 31, 13 }, inputs = { "G", "O" } },
        { pos = { 65, 15 }, inputs = { "J", "P" } },
        { pos = { 9, 3 }, inputs = { "K", "Q" } },
        { pos = { 44, 8 }, inputs = { "L", "R" } },
        { pos = { 28, 4 }, inputs = { "N", "S" } },
    },
    nodes = {
        A = { 21, 9 }, -- rides
        B = { 13, 9 }, -- rides
        C = { 53, 15 }, -- rides
        D = { 53, 11 }, -- rides
        E = { 55, 13 }, -- rides
        F = { 21, 17 },
        G = { 25, 13 },
        H = { 50, 18 },
        I = { 55, 23 },
        J = { 62, 18 },
        K = { 15, 3 },
        L = { 41, 11 },
        M = { 27, 11 },
        N = { 34, 4 },
        O = { 37, 13 },
        P = { 68, 12 },
        Q = { 3, 3 },
        R = { 47, 5 },
        S = { 22, 4 },
        T = { 11, 15 },
        U = { 14, 18 },
        V = { 3, 15 },
        W = { 7, 11 },
        X = { 15, 15 },
        Y = { 20, 20 },
        A2 = { 61, 23 },
        B2 = { 3, 9 },
        G2 = { 57, 5 },
    },
    shapes = {},
    bridges = {
        { "G", "F" },
        { "H", "I" },
        { "J", "H" },
        { "N", "M" },
        { "T", "U" },
        { "T", "V" },
        { "V", "W" },
        { "X", "Y" },
        { "R", "G2" },
    },
    eyes = {
        { from = "H", dir = 5 },
        { from = "K", dir = 6 },
        { from = "L", dir = 9 },
        { from = "M", dir = 10 },
    },
    pivots = {
        { from = "F", pos = { 19, 15 }, dir = 7, reach = "six" },
    },
    wheels = {
        { pos = { 17, 9 }, r = 2, runes = {
            { node = "A", place = 2, dirs = { 9 } },
            { node = "B", place = 5, dirs = { 8 } },
        } },
        { pos = { 51, 13 }, r = 2, runes = {
            { node = "C", place = 3, dirs = { 6 } },
            { node = "D", place = 1 },
            { node = "E", place = 2, dirs = { 9 } },
        } },
    },
}
