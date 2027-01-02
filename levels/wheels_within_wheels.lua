-- A wheel with a loop, inside a wheel as big as the room.
return {
    name = "Wheels Within Wheels",
    six = true, w = 76, h = 27,
    altars = {
        { pos = { 4, 4 }, inputs = { "H", "I" } },
        { pos = { 48, 8 }, inputs = { "J", "K" } },
    },
    nodes = {
        A = { 35, 5 }, -- rides
        B = { 38, 8 }, -- rides
        C = { 35, 11 }, -- rides
        D = { 29, 11 }, -- rides
        E = { 29, 5 }, -- rides
        F = { 48, 2 }, -- rides
        G = { 28, 22 }, -- rides
        H = { 7, 7 },
        I = { 7, 1 },
        J = { 45, 5 },
        K = { 45, 11 },
        L = { 32, 14 },
        N = { 40, 14 },
        P = { 44, 14 },
        Q = { 13, 17 },
        R = { 3, 11 },
        S = { 1, 13 },
        T = { 15, 1 },
        U = { 42, 8 },
    },
    shapes = { A = 1, C = 0, D = 1, E = 0 },
    bridges = {
        { "C", "D" },
        { "D", "E" },
        { "E", "A" },
        { "A", "C" },
        { "L", "N" },
        { "R", "S" },
        { "H", "R" },
        { "I", "T" },
        { "U", "J" },
        { "K", "U" },
    },
    eyes = {
        { from = "I", dir = 6 },
        { from = "J", dir = 5 },
        { from = "K", dir = 10 },
    },
    pivots = {
        { from = "H", pos = { 9, 5 }, dir = 8, reach = "six" },
    },
    wheels = {
        { pos = { 32, 8 }, r = 3, runes = {
            { node = "A", place = 1 },
            { node = "B", place = 2 },
            { node = "C", place = 3 },
            { node = "D", place = 4, dirs = { 8 } },
            { node = "E", place = 6, dirs = { 5 } },
        } },
        { pos = { 38, 12 }, r = 10, runes = {
            { node = "F", place = 1 },
            { node = "G", place = 4, dirs = { 6 } },
        } },
    },
}
