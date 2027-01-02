-- A rough room, to test big rooms. A breather: a far dot can raise a rune to a diamond, not only make it a ring.
-- Found by tools/big/find.rs: one solution in 9 settings.
return {
    tile = 16,
    w = 38,
    h = 12,
    altars = {
        { pos = { 3, 7 }, inputs = { "A", "B" } },
    },
    nodes = {
        A = { 6, 7 },
        B = { 3, 11 },
        C = { 22, 0 },
        D = { 9, 4 },
        E = { 22, 4 },
        F = { 16, 7 },
        G = { 6, 0 },
        H = { 16, 1 },
    },
    bridges = {
        { "A", "D", via = { { 9, 7 } } },
        { "D", "C", via = { { 9, 0 } } },
        { "E", "C" },
        { "B", "F", via = { { 16, 11 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "D", pos = { 16, 4 }, dir = 1 },
        { from = "A", pos = { 6, 4 }, dir = 2 },
    },
}
