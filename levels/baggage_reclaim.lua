-- The wheel carries a loop, which remembers. So the right place isn't enough: how it got there matters.
return {
    name = "Baggage Reclaim",
    six = true, w = 76, h = 13,
    altars = {
        { pos = { 15, 5 }, inputs = { "E", "F" } },
    },
    nodes = {
        A = { 51, 1 }, -- rides
        B = { 54, 4 }, -- rides
        C = { 45, 7 }, -- rides
        D = { 42, 4 }, -- rides
        E = { 21, 5 },
        F = { 9, 5 },
        G = { 39, 7 },
        H = { 25, 1 },
        I = { 28, 4 },
        J = { 66, 4 },
    },
    shapes = { A = 0, B = 1, C = 0, D = 1 },
    bridges = {
        { "A", "B" },
        { "B", "C" },
        { "C", "D" },
        { "D", "A" },
        { "E", "H" },
    },
    eyes = {
        { from = "G", dir = 9 },
    },
    pivots = {
        { from = "F", pos = { 11, 7 }, dir = 7, reach = "six" },
    },
    wheels = {
        { pos = { 48, 4 }, r = 3, runes = {
            { node = "A", place = 1, dirs = { 8, 5 } },
            { node = "B", place = 2 },
            { node = "C", place = 4 },
            { node = "D", place = 5, dirs = { 10 } },
        } },
    },
}
