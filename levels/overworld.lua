-- Where the worlds meet: a room that is already solved, with a way into each world through its altar.
-- The first is fed by two runes that match, and the second by a loop at rest.
-- shortcut: the third is open from the start and has nothing of its own, upgrade when World 2 opens it.
return {
    tile = 16,
    w = 19,
    h = 12,
    altars = {
        { pos = { 4, 3 }, inputs = { "P", "Q" }, world = 1 },
        { pos = { 13, 3 }, inputs = { "C", "A" }, world = 2 },
        { pos = { 9, 8 }, inputs = { "U", "V" }, world = 3 },
        { pos = { 16, 9 }, inputs = {} }, -- to the switchboard, once there is a room to go back to
    },
    nodes = {
        P = { 1, 3 }, P0 = { 1, 6 }, Q = { 7, 3 }, Q0 = { 7, 6 },
        C = { 10, 3 }, C0 = { 10, 0 }, A = { 16, 3 }, B = { 16, 6 }, Z = { 16, 0 },
        U = { 6, 8 }, U0 = { 6, 11 }, V = { 12, 8 }, V0 = { 12, 11 },
    },
    bridges = {
        { "P", "P0" },
        { "Q", "Q0" },
        { "C", "C0" },
        { "U", "U0" },
        { "V", "V0" },
        { "A", "Z" },
        { "A", "B" },
        { "B", "A", via = { { 18, 6 }, { 18, 3 } } },
    },
    shapes = { A = 1, B = 0 },
    pivots = {},
}
