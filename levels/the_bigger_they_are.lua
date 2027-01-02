-- One wheel as big as the room, with its middle where the screens meet.
return {
    name = "The Bigger They Are",
    six = true, w = 76, h = 27,
    altars = {
        { pos = { 65, 17 }, inputs = { "D", "E" } },
        { pos = { 10, 6 }, inputs = { "F", "G" } },
    },
    nodes = {
        A = { 52, 14 }, -- rides
        B = { 25, 23 }, -- rides
        C = { 25, 5 }, -- rides
        D = { 61, 13 },
        E = { 69, 21 },
        F = { 4, 6 },
        G = { 13, 3 },
        H = { 58, 8 },
        I = { 56, 22 },
        J = { 11, 9 },
        K = { 65, 9 },
        L = { 61, 5 },
        N = { 29, 1 },
        P = { 59, 11 },
        S = { 7, 9 },
    },
    shapes = {},
    bridges = {
        { "C", "B" },
        { "D", "P" },
        { "K", "L" },
        { "F", "S" },
        { "J", "S" },
    },
    eyes = {
        { from = "D", dir = 5 },
        { from = "H", dir = 7 },
        { from = "L", dir = 7 },
    },
    pivots = {
        { from = "E", pos = { 71, 23 }, dir = 5, reach = "six" },
        { from = "G", pos = { 15, 5 }, dir = 6, reach = "six" },
    },
    wheels = {
        { pos = { 34, 14 }, r = 9, runes = {
            { node = "A", place = 2, dirs = { 7 } },
            { node = "B", place = 4, dirs = { 8 } },
            { node = "C", place = 6 },
        } },
    },
}
