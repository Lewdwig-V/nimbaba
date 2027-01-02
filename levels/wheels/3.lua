-- A rough room with wheels. A wheel as big as the room. Arrows that never move look through its gaps.
-- Found by tools/wheels.
return {
    name = "Mind The Gap",
    six = true, w = 76, h = 27,
    altars = {
        { pos = { 64, 4 }, inputs = { "E", "L" } },
        { pos = { 14, 10 }, inputs = { "G", "M" } },
        { pos = { 46, 12 }, inputs = { "I", "N" } },
        { pos = { 49, 25 }, inputs = { "K", "O" } },
    },
    nodes = {
        A = { 57, 13 }, -- rides
        B = { 48, 4 }, -- rides
        C = { 30, 22 }, -- rides
        D = { 62, 8 },
        E = { 58, 4 },
        F = { 20, 4 },
        G = { 17, 7 },
        H = { 35, 9 },
        I = { 49, 9 },
        J = { 33, 25 },
        K = { 43, 25 },
        L = { 70, 4 },
        M = { 11, 13 },
        N = { 43, 15 },
        O = { 55, 25 },
        Q = { 66, 16 },
        R = { 62, 20 },
        S = { 69, 13 },
        T = { 61, 13 },
        U = { 66, 10 },
        V = { 72, 10 },
        W = { 52, 2 },
        Y = { 60, 16 },
        Z = { 55, 21 },
        A2 = { 24, 22 },
        B2 = { 18, 22 },
        C2 = { 6, 8 },
        D2 = { 47, 19 },
    },
    shapes = {},
    bridges = {
        { "E", "D" },
        { "G", "F" },
        { "I", "H" },
        { "K", "J" },
        { "Q", "R" },
        { "Q", "S" },
        { "S", "T" },
        { "U", "V" },
        { "Y", "Z" },
        { "A2", "B2" },
        { "M", "C2" },
        { "N", "D2" },
    },
    eyes = {
        { from = "F", dir = 9 },
        { from = "H", dir = 8 },
        { from = "J", dir = 8 },
    },
    pivots = {
        { from = "D", pos = { 60, 10 }, dir = 10, reach = "six" },
    },
    wheels = {
        { pos = { 39, 13 }, r = 9, runes = {
            { node = "A", place = 2, dirs = { 9 } },
            { node = "B", place = 1 },
            { node = "C", place = 4, dirs = { 10 } },
        } },
    },
}
