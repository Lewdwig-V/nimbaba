-- The pivot has to find the wheel, and the wheel has to bring it the right rune.
return {
    name = "Meet Me Halfway",
    six = true, w = 76, h = 13,
    altars = {
        { pos = { 49, 7 }, inputs = { "C", "D" } },
    },
    nodes = {
        A = { 61, 5 }, -- rides
        B = { 61, 1 }, -- rides
        C = { 53, 3 },
        D = { 55, 7 },
        E = { 58, 10 },
        F = { 61, 7 },
        G = { 33, 3 },
        I = { 72, 8 },
        J = { 52, 10 },
    },
    shapes = {},
    bridges = {
        { "D", "E" },
        { "D", "F" },
        { "E", "J" },
    },
    eyes = {
    },
    pivots = {
        { from = "C", pos = { 55, 1 }, dir = 10, reach = "six" },
        { from = "C", pos = { 49, 3 }, dir = 7, reach = "six" },
    },
    wheels = {
        { pos = { 63, 3 }, r = 2, runes = {
            { node = "A", place = 4 },
            { node = "B", place = 6, dirs = { 9 } },
        } },
    },
}
