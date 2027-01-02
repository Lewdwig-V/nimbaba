-- A rough room, to test big rooms. A turn here goes out, changes a rune there, and comes back to spoil something that was right.
-- Found by tools/big/find.rs: one solution in 81 settings.
return {
    tile = 16,
    w = 38,
    h = 12,
    altars = {
        { pos = { 5, 6 }, inputs = { "A", "B" } },
    },
    nodes = {
        A = { 5, 9 },
        B = { 5, 3 },
        C = { 23, 9 },
        D = { 15, 6 },
        E = { 17, 3 },
        F = { 30, 9 },
        G = { 25, 11 },
        H = { 17, 8 },
        I = { 25, 3 },
    },
    bridges = {
        { "A", "G", via = { { 5, 11 } } },
        { "C", "E", via = { { 23, 3 } } },
        { "A", "C" },
        { "E", "D", via = { { 17, 6 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "B", pos = { 7, 3 }, dir = 1 },
        { from = "F", pos = { 30, 11 }, dir = 2 },
        { from = "C", pos = { 25, 9 }, dir = 1 },
        { from = "D", pos = { 15, 8 }, dir = 3 },
    },
}
