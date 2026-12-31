-- A longer chain than Hollow's: a pivot can change a rune that another pivot needs.
-- R needs a ring, a dot and a diamond. The diamond (G) needs a dot (C), which needs a ring (E).
-- Found by a layout search: one solution in 243 states, and hard to reach by guessing.
return {
    name = "Relay",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 7, 3 }, inputs = { "L3", "R" } } },
    nodes = {
        L3 = { 4, 3 }, L2 = { 1, 3 }, L1 = { 1, 6 }, L0 = { 4, 6 }, Z = { 1, 0 },
        R = { 10, 3 }, A = { 16, 3 }, B = { 7, 10 }, C = { 14, 10 },
        D = { 13, 6 }, E = { 18, 10 }, F = { 13, 1 }, G = { 10, 8 },
    },
    bridges = {
        { "L3", "L2" },
        { "L3", "L1" },
        { "L3", "L0" },
        { "L2", "L1" },
        { "L2", "Z" },
        { "L1", "L0" },
        { "G", "B", via = { { 7, 8 } } },
        { "A", "F", via = { { 16, 1 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R", pos = { 10, 6 }, dir = 2 },
        { from = "R", pos = { 13, 3 }, dir = 1 },
        { from = "R", pos = { 10, 1 }, dir = 1 },
        { from = "G", pos = { 10, 10 }, dir = 4 },
        { from = "C", pos = { 16, 10 }, dir = 1 },
    },
}
