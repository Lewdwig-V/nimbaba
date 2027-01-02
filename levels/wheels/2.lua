-- A rough room with wheels. The wheel carries a loop, which remembers what it was turned past. The right setting isn't enough.
-- Found by tools/wheels.
return {
    name = "Carry On Regardless",
    six = true, w = 76, h = 27,
    altars = {
        { pos = { 38, 20 }, inputs = { "E", "L" } },
        { pos = { 60, 4 }, inputs = { "G", "M" } },
        { pos = { 64, 10 }, inputs = { "I", "N" } },
        { pos = { 11, 17 }, inputs = { "K", "O" } },
    },
    nodes = {
        A = { 35, 7 }, -- rides
        B = { 41, 7 }, -- rides
        C = { 41, 13 }, -- rides
        D = { 35, 13 }, -- rides
        E = { 35, 17 },
        F = { 57, 7 },
        G = { 63, 7 },
        H = { 51, 17 },
        I = { 58, 10 },
        J = { 21, 13 },
        K = { 17, 17 },
        L = { 41, 23 },
        M = { 57, 1 },
        N = { 70, 10 },
        O = { 5, 17 },
        P = { 30, 18 },
        Q = { 24, 18 },
        R = { 48, 2 },
        S = { 42, 2 },
        T = { 54, 10 },
        U = { 49, 5 },
        V = { 45, 17 },
        W = { 67, 21 },
        Y = { 22, 10 },
        B2 = { 44, 20 },
        C2 = { 67, 13 },
        D2 = { 9, 21 },
    },
    shapes = { A = 1, B = 0, C = 1, D = 0 },
    bridges = {
        { "A", "B" },
        { "B", "C" },
        { "C", "D" },
        { "D", "A" },
        { "G", "F" },
        { "I", "H" },
        { "K", "J" },
        { "P", "Q" },
        { "R", "S" },
        { "T", "U" },
        { "L", "B2" },
        { "N", "C2" },
        { "O", "D2" },
    },
    eyes = {
        { from = "H", dir = 8 },
        { from = "J", dir = 9 },
    },
    pivots = {
        { from = "E", pos = { 39, 17 }, dir = 7, reach = "six" },
        { from = "F", pos = { 53, 7 }, dir = 8, reach = "six" },
    },
    wheels = {
        { pos = { 38, 10 }, r = 3, runes = {
            { node = "A", place = 6, dirs = { 8 } },
            { node = "B", place = 1, dirs = { 5 } },
            { node = "C", place = 3 },
            { node = "D", place = 4 },
        } },
    },
}
