-- Two wheels cross, so each is in the other's way, and the order matters.
return {
    name = "Cross Purposes",
    six = true, w = 76, h = 27,
    altars = {
        { pos = { 46, 10 }, inputs = { "E", "F" } },
        { pos = { 13, 15 }, inputs = { "H", "I" } },
    },
    nodes = {
        A = { 34, 6 }, -- rides
        B = { 34, 12 }, -- rides
        C = { 34, 18 }, -- rides
        D = { 28, 12 }, -- rides
        E = { 49, 13 },
        F = { 50, 6 },
        G = { 52, 4 },
        H = { 16, 12 },
        I = { 19, 15 },
        J = { 51, 15 },
        K = { 44, 6 },
        M = { 55, 1 },
        N = { 41, 13 },
        O = { 37, 3 },
        R = { 16, 18 },
    },
    shapes = {},
    bridges = {
        { "G", "M" },
        { "F", "G" },
        { "E", "N" },
        { "I", "R" },
    },
    eyes = {
        { from = "F", dir = 10 },
        { from = "H", dir = 9 },
        { from = "K", dir = 10 },
    },
    pivots = {
        { from = "G", pos = { 50, 2 }, dir = 8, reach = "six" },
    },
    wheels = {
        { pos = { 31, 9 }, r = 3, runes = {
            { node = "A", place = 1 },
            { node = "B", place = 3, dirs = { 6 } },
        } },
        { pos = { 31, 15 }, r = 3, runes = {
            { node = "C", place = 3 },
            { node = "D", place = 6, dirs = { 8 } },
        } },
    },
}
