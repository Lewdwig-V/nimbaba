-- The secret room, and mean on purpose. Three runes go into each altar, and U, which goes into both, always sees a ring,
-- so it is never one: at the top, three different runes have to cancel. Copying the examples can't work.
-- It starts with a lone dot on each altar, which looks close and isn't. One solution in 2187 states.
return {
    name = "Whos There",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 9, 3 }, inputs = { "L3", "R", "U" } }, { pos = { 9, 9 }, inputs = { "L2", "S", "U" } } },
    nodes = {
        L3 = { 6, 3 }, L2 = { 6, 9 }, L1 = { 3, 6 }, L0 = { 6, 6 },
        R = { 12, 3 }, S = { 12, 9 }, U = { 9, 6 }, A = { 18, 0 }, B = { 16, 9 }, C = { 14, 0 }, D = { 18, 6 }, E = { 14, 11 }, F = { 16, 2 }, G = { 14, 4 },
    },
    bridges = {
        { "L3", "L2", via = { { 0, 3 }, { 0, 9 } } },
        { "L3", "L1" },
        { "L3", "L0" },
        { "L2", "L1" },
        { "L2", "L0" },
        { "L1", "L0" },
        { "U", "L0" },
        { "B", "R", via = { { 16, 3 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "U", pos = { 12, 6 }, dir = 2 },
        { from = "D", pos = { 18, 2 }, dir = 1 },
        { from = "S", pos = { 14, 9 }, dir = 1 },
        { from = "B", pos = { 18, 9 }, dir = 1 },
        { from = "C", pos = { 16, 0 }, dir = 2 },
        { from = "R", pos = { 12, 0 }, dir = 1 },
        { from = "C", pos = { 14, 2 }, dir = 2 },
    },
}
