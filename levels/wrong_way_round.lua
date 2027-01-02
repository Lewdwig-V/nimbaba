-- The same place, reached the other way, leaves other runes in the loop.
return {
    name = "Wrong Way Round",
    six = true, w = 76, h = 13,
    altars = {
        { pos = { 68, 8 }, inputs = { "I", "J" } },
        { pos = { 3, 5 }, inputs = { "M", "N" } },
    },
    nodes = {
        A = { 39, 5 }, -- rides
        B = { 42, 8 }, -- rides
        C = { 39, 11 }, -- rides
        D = { 33, 11 }, -- rides
        E = { 33, 5 }, -- rides
        F = { 59, 1 }, -- rides
        G = { 59, 5 }, -- rides
        H = { 55, 5 }, -- rides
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
    shapes = { A = 0, C = 1, D = 0, E = 1 },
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
            { node = "A", place = 1, dirs = { 5 } },
            { node = "B", place = 2, dirs = { 9 } },
            { node = "C", place = 3 },
            { node = "D", place = 4 },
            { node = "E", place = 6, dirs = { 8 } },
        } },
        { pos = { 57, 3 }, r = 2, runes = {
            { node = "F", place = 1 },
            { node = "G", place = 3 },
            { node = "H", place = 4 },
        } },
    },
}
