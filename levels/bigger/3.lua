-- A rough room, to test big rooms. The rule as a trap: what matches here is wrong, as something out of view feeds the altar too.
-- Found by tools/big/find.rs: one solution in 27 settings.
return {
    tile = 16,
    w = 38,
    h = 12,
    altars = {
        { pos = { 16, 5 }, inputs = { "A", "B", "C" } },
    },
    nodes = {
        A = { 16, 1 },
        B = { 13, 5 },
        C = { 29, 5 },
        D = { 13, 9 },
        E = { 33, 9 },
        F = { 8, 7 },
        G = { 33, 5 },
        H = { 29, 11 },
        I = { 1, 5 },
        J = { 22, 7 },
    },
    bridges = {
        { "C", "G" },
        { "E", "H", via = { { 33, 11 } } },
        { "A", "I", via = { { 1, 1 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "B", pos = { 13, 7 }, dir = 4 },
        { from = "D", pos = { 8, 9 }, dir = 3 },
        { from = "C", pos = { 29, 9 }, dir = 2 },
    },
}
