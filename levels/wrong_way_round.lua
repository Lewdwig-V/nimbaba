-- The same place, reached the other way, leaves other runes in the loop.
return {
    name = "Wrong Way Round",
    six = true, w = 76, h = 13,
    altars = {
        { pos = { 68, 8 }, inputs = { "I", "J" } },
        { pos = { 3, 5 }, inputs = { "M", "N" } },
    },
    nodes = {
        A = { 30, 8 }, -- rides
        B = { 33, 5 }, -- rides
        C = { 39, 5 }, -- rides
        D = { 42, 8 }, -- rides
        E = { 33, 11 }, -- rides
        F = { 59, 5 }, -- rides
        G = { 53, 3 }, -- rides
        H = { 55, 1 }, -- rides
        I = { 71, 11 },
        J = { 71, 5 },
        K = { 67, 5 },
        L = { 31, 3 },
        M = { 9, 5 },
        N = { 6, 8 },
        O = { 56, 8 },
        P = { 7, 3 },
        Q = { 4, 10 },
        R = { 2, 8 },
        S = { 74, 8 },
    },
    shapes = { A = 1, C = 0, D = 1, E = 0 },
    bridges = {
        { "C", "D" },
        { "D", "E" },
        { "E", "A" },
        { "A", "C" },
        { "J", "K" },
        { "M", "P" },
        { "N", "Q" },
        { "N", "R" },
        { "I", "S" },
        { "R", "Q" },
    },
    eyes = {
        { from = "K", dir = 10 },
        { from = "M", dir = 9 },
    },
    pivots = {},
    wheels = {
        { pos = { 36, 8 }, r = 3, runes = {
            { node = "A", place = 5, dirs = { 10 } },
            { node = "B", place = 6, dirs = { 8 } },
            { node = "C", place = 1 },
            { node = "D", place = 2 },
            { node = "E", place = 4, dirs = { 7 } },
        } },
        { pos = { 57, 3 }, r = 2, runes = {
            { node = "F", place = 3 },
            { node = "G", place = 5 },
            { node = "H", place = 6 },
        } },
    },
}
