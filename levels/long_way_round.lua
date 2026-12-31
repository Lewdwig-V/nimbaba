-- Subverts Loose End and Breather: aiming at nothing gets two of the three runes R needs, and then no
-- single turn wins. The solution never does it, and its ring comes from an arrow to a dot.
-- Found by tools/search.mjs: one solution in 729 states.
return {
    name = "The Long Way Round",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 7, 3 }, inputs = { "L3", "R" } } },
    nodes = {
        L3 = { 4, 3 }, L2 = { 1, 3 }, L1 = { 1, 6 }, L0 = { 4, 6 }, Z = { 1, 0 },
        R = { 10, 3 }, A = { 14, 3 }, B = { 12, 1 }, C = { 18, 2 }, D = { 16, 11 }, E = { 16, 0 }, F = { 12, 7 },
    },
    bridges = {
        { "L3", "L2" },
        { "L3", "L1" },
        { "L3", "L0" },
        { "L2", "L1" },
        { "L2", "Z" },
        { "L1", "L0" },
        { "B", "A", via = { { 14, 1 } } },
        { "F", "D", via = { { 12, 11 } } },
        { "A", "F", via = { { 14, 7 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R", pos = { 10, 0 }, dir = 4 },
        { from = "E", pos = { 16, 2 }, dir = 2 },
        { from = "R", pos = { 12, 3 }, dir = 1 },
        { from = "E", pos = { 18, 0 }, dir = 1 },
        { from = "D", pos = { 18, 11 }, dir = 2 },
        { from = "R", pos = { 10, 7 }, dir = 2 },
    },
}
