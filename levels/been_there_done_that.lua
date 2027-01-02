-- Everything stands right but the runes. The wheel has to go away and come back, and the other way round.
return {
    name = "Been There Done That",
    six = true, w = 76, h = 13,
    altars = {
        { pos = { 20, 2 }, inputs = { "G", "H" } },
    },
    nodes = {
        A = { 34, 4 }, -- rides
        B = { 37, 7 }, -- rides
        C = { 34, 10 }, -- rides
        D = { 28, 10 }, -- rides
        E = { 25, 7 }, -- rides
        F = { 28, 4 }, -- rides
        G = { 26, 2 },
        H = { 17, 5 },
        J = { 31, 1 },
        M = { 22, 6 },
        N = { 8, 4 },
    },
    shapes = { A = 0, B = 1, D = 0, E = 1 },
    bridges = {
        { "D", "E" },
        { "E", "A" },
        { "A", "B" },
        { "B", "D" },
        { "F", "A" },
        { "G", "M" },
    },
    eyes = {
        { from = "G", dir = 6 },
    },
    pivots = {
        { from = "H", pos = { 15, 7 }, dir = 9, reach = "six" },
    },
    wheels = {
        { pos = { 31, 7 }, r = 3, runes = {
            { node = "A", place = 1 },
            { node = "B", place = 2 },
            { node = "C", place = 3, dirs = { 7 } },
            { node = "D", place = 4, dirs = { 6 } },
            { node = "E", place = 5, dirs = { 8 } },
            { node = "F", place = 6 },
        } },
    },
}
