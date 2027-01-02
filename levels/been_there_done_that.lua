-- Everything stands right but the runes. The wheel has to go away and come back, and the other way round.
return {
    name = "Been There Done That",
    six = true, w = 38, h = 13,
    altars = {
        { pos = { 16, 2 }, inputs = { "G", "H" } },
    },
    nodes = {
        A = { 30, 4 }, -- rides
        B = { 33, 7 }, -- rides
        C = { 30, 10 }, -- rides
        D = { 24, 10 }, -- rides
        E = { 21, 7 }, -- rides
        F = { 24, 4 }, -- rides
        G = { 22, 2 },
        H = { 13, 5 },
        J = { 27, 1 },
        M = { 18, 6 },
        N = { 4, 4 },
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
        { from = "H", pos = { 11, 7 }, dir = 9, reach = "six" },
    },
    wheels = {
        { pos = { 27, 7 }, r = 3, runes = {
            { node = "A", place = 1 },
            { node = "B", place = 2 },
            { node = "C", place = 3, dirs = { 7 } },
            { node = "D", place = 4, dirs = { 6 } },
            { node = "E", place = 5, dirs = { 8 } },
            { node = "F", place = 6 },
        } },
    },
}
