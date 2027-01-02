-- Both wheels work on both altars, so putting one right spoils the other.
return {
    name = "A Turn For The Worse",
    six = true, w = 76, h = 13,
    altars = {
        { pos = { 8, 10 }, inputs = { "F", "G" } },
        { pos = { 43, 3 }, inputs = { "H", "I" } },
    },
    nodes = {
        A = { 28, 6 }, -- rides
        B = { 28, 10 }, -- rides
        C = { 19, 1 }, -- rides
        D = { 19, 5 }, -- rides
        E = { 15, 1 }, -- rides
        F = { 4, 6 },
        G = { 14, 10 },
        H = { 40, 6 },
        I = { 46, 6 },
        J = { 10, 6 },
        K = { 37, 9 },
        L = { 42, 10 },
        M = { 50, 10 },
    },
    shapes = {},
    bridges = {
        { "H", "K" },
        { "F", "J" },
        { "I", "L" },
        { "I", "M" },
        { "M", "L" },
        { "G", "J" },
    },
    eyes = {
        { from = "G", dir = 9 },
        { from = "H", dir = 10 },
        { from = "J", dir = 5 },
    },
    pivots = {},
    wheels = {
        { pos = { 26, 8 }, r = 2, runes = {
            { node = "A", place = 1 },
            { node = "B", place = 3, dirs = { 9 } },
        } },
        { pos = { 17, 3 }, r = 2, runes = {
            { node = "C", place = 1 },
            { node = "D", place = 3 },
            { node = "E", place = 6 },
        } },
    },
}
