-- A secret room, and mean on purpose. Everything is in one knot, three of the four arrows start right, and a good
-- many turns set off a ripple that never ends.
return {
    name = "Are We There Yet",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 12, 4 }, inputs = { "A", "B", "C" } } },
    nodes = {
        A = { 12, 7 }, B = { 9, 9 }, C = { 16, 9 }, D = { 6, 4 }, E = { 12, 11 },
        F = { 16, 2 },
    },
    bridges = {
        { "A", "B" },
        { "D", "A" },
        { "B", "D", via = { { 6, 9 } } },
        { "A", "C" },
        { "E", "C" },
    },
    shapes = { A = 0, B = 2, D = 1 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "D", pos = { 9, 4 }, dir = 3 },
        { from = "C", pos = { 16, 6 }, dir = 1 },
        { from = "B", pos = { 9, 11 }, dir = 2 },
        { from = "E", pos = { 12, 9 }, dir = 2 },
    },
}
