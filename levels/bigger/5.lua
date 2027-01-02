-- A rough room, to test big rooms. Rooms go on below too, and one rune there settles both sides of the altar here.
-- Found by tools/big/find.rs: one solution in 27 settings.
return {
    tile = 16,
    w = 19,
    h = 24,
    altars = {
        { pos = { 12, 5 }, inputs = { "A", "B" } },
    },
    nodes = {
        A = { 7, 5 },
        B = { 12, 8 },
        C = { 3, 21 },
        D = { 3, 5 },
        E = { 7, 18 },
        F = { 1, 18 },
        G = { 17, 8 },
    },
    bridges = {
        { "B", "G" },
        { "B", "E", via = { { 12, 18 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "A", pos = { 7, 8 }, dir = 2 },
        { from = "E", pos = { 3, 18 }, dir = 3 },
        { from = "F", pos = { 1, 21 }, dir = 3 },
    },
}
