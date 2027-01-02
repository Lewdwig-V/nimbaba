-- A rough room, to test big rooms. An altar on each screen, and each needs something from the other.
-- Found by tools/big/find.rs: one solution in 81 settings.
return {
    tile = 16,
    w = 38,
    h = 12,
    altars = {
        { pos = { 4, 6 }, inputs = { "A", "B" } },
        { pos = { 29, 8 }, inputs = { "C", "D" } },
    },
    nodes = {
        A = { 9, 6 },
        B = { 4, 9 },
        C = { 29, 11 },
        D = { 25, 8 },
        E = { 25, 0 },
        F = { 16, 11 },
        G = { 16, 4 },
        H = { 22, 4 },
        I = { 16, 9 },
    },
    bridges = {
        { "G", "E", via = { { 16, 0 } } },
        { "D", "H", via = { { 22, 8 } } },
        { "F", "B", via = { { 4, 11 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "B", pos = { 9, 9 }, dir = 1 },
        { from = "A", pos = { 9, 4 }, dir = 1 },
        { from = "C", pos = { 25, 11 }, dir = 1 },
        { from = "E", pos = { 25, 4 }, dir = 3 },
    },
}
