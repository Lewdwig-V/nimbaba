-- Aiming at nothing again, as in Breather, but in a longer chain: A must stay a ring, and its arrow has to miss everything.
-- B turns A's ring into a dot, E turns both into a diamond, and R also needs the ring at the far left.
-- Found by tools/search.mjs: one solution in 729 states.
return {
    name = "Loose End",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 7, 3 }, inputs = { "L3", "R" } } },
    nodes = {
        L3 = { 4, 3 }, L2 = { 1, 3 }, L1 = { 1, 6 }, L0 = { 4, 6 }, Z = { 1, 0 },
        R = { 10, 3 }, A = { 16, 7 }, B = { 12, 9 }, C = { 18, 10 }, D = { 6, 9 }, E = { 12, 5 }, F = { 18, 3 },
    },
    bridges = {
        { "L3", "L2" },
        { "L3", "L1" },
        { "L3", "L0" },
        { "L2", "L1" },
        { "L2", "Z" },
        { "L1", "L0" },
        { "E", "A", via = { { 16, 5 } } },
        { "D", "E", via = { { 6, 5 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "A", pos = { 18, 7 }, dir = 1 },
        { from = "R", pos = { 10, 9 }, dir = 4 },
        { from = "R", pos = { 10, 0 }, dir = 1 },
        { from = "B", pos = { 16, 9 }, dir = 1 },
        { from = "E", pos = { 12, 7 }, dir = 2 },
        { from = "R", pos = { 12, 3 }, dir = 2 },
    },
}
