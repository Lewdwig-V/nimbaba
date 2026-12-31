-- Where the worlds meet: a room that is already solved, with a way into each world through its altar.
-- The first is fed by two runes that match, and the second by a loop at rest.
return {
    tile = 16,
    w = 19,
    h = 9,
    altars = {
        { pos = { 4, 4 }, inputs = { "P", "Q" }, world = 1 },
        { pos = { 13, 4 }, inputs = { "C", "A" }, world = 2 },
    },
    nodes = {
        P = { 1, 4 }, P0 = { 1, 7 }, Q = { 7, 4 }, Q0 = { 7, 7 },
        C = { 10, 4 }, C0 = { 10, 7 }, A = { 16, 4 }, B = { 16, 7 }, Z = { 16, 1 },
    },
    bridges = {
        { "P", "P0" },
        { "Q", "Q0" },
        { "C", "C0" },
        { "A", "Z" },
        { "A", "B" },
        { "B", "A", via = { { 18, 7 }, { 18, 4 } } },
    },
    shapes = { A = 1, B = 0 },
    pivots = {},
}
