-- A rough room, to test big rooms. The rule alone: an arrow can leave the screen, and something out there answers it.
-- Found by tools/big/find.rs: one solution in 9 settings.
return {
    tile = 16,
    w = 38,
    h = 12,
    altars = {
        { pos = { 5, 7 }, inputs = { "A", "B" } },
    },
    nodes = {
        A = { 8, 7 },
        B = { 5, 10 },
        C = { 17, 10 },
        D = { 20, 8 },
        E = { 15, 8 },
        F = { 20, 5 },
        G = { 17, 6 },
    },
    bridges = {
        { "D", "F" },
        { "A", "F", via = { { 8, 5 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "C", pos = { 17, 8 }, dir = 4 },
        { from = "B", pos = { 8, 10 }, dir = 1 },
    },
}
