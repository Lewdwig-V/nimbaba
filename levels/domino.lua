-- Teaches nothing new: one turn, B's, runs through the room and changes two of R's three runes at once.
-- Found by tools/search.mjs: one solution in 243 states.
return {
    name = "Domino",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 7, 3 }, inputs = { "L3", "R" } } },
    nodes = {
        L3 = { 4, 3 }, L2 = { 1, 3 }, L1 = { 1, 6 }, L0 = { 4, 6 }, Z = { 1, 0 },
        R = { 10, 3 }, A = { 6, 7 }, B = { 18, 5 }, C = { 10, 9 }, D = { 14, 5 }, E = { 12, 7 }, F = { 12, 1 }, G = { 16, 3 }, H = { 18, 1 },
    },
    bridges = {
        { "L3", "L2" },
        { "L3", "L1" },
        { "L3", "L0" },
        { "L2", "L1" },
        { "L2", "Z" },
        { "L1", "L0" },
        { "C", "A", via = { { 6, 9 } } },
        { "C", "B", via = { { 18, 9 } } },
        { "D", "E", via = { { 14, 7 } } },
        { "H", "B" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R", pos = { 10, 7 }, dir = 2 },
        { from = "R", pos = { 12, 3 }, dir = 2 },
        { from = "B", pos = { 16, 5 }, dir = 4 },
        { from = "R", pos = { 10, 0 }, dir = 4 },
        { from = "F", pos = { 14, 1 }, dir = 3 },
    },
}
