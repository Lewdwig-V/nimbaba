-- A rough room, to test big rooms. The rule in use: a rune over there has its own pivot, and can look back at this screen.
-- Found by tools/big/find.rs: one solution in 27 settings.
return {
    tile = 16,
    w = 38,
    h = 12,
    altars = {
        { pos = { 9, 3 }, inputs = { "A", "B" } },
    },
    nodes = {
        A = { 0, 3 },
        B = { 14, 3 },
        C = { 27, 8 },
        D = { 25, 6 },
        E = { 0, 8 },
        F = { 25, 11 },
        G = { 14, 6 },
    },
    bridges = {
        { "B", "G" },
        { "B", "D", via = { { 25, 3 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "A", pos = { 0, 6 }, dir = 3 },
        { from = "D", pos = { 25, 8 }, dir = 2 },
        { from = "E", pos = { 0, 11 }, dir = 3 },
    },
}
