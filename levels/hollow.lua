-- Teaches that a rune with no ring to point at is a ring itself, whatever else it points at: the example is one that
-- points at a diamond with a dot. The altar shows R as it is, so emptying it is plainly the aim, not building it up.
-- Also a short chain, before Relay's long one: X has to stop being a ring. One solution in 81 states.
return {
    name = "Hollow",
    tile = 16,
    w = 19,
    h = 12,
    sign = { 3, 3 },
    altars = { { pos = { 7, 3 }, inputs = { "L", "R" } } },
    nodes = {
        L = { 4, 3 }, L3 = { 4, 8 }, L2 = { 1, 8 }, L1 = { 1, 11 }, L0 = { 4, 11 }, Z = { 1, 5 },
        R = { 10, 3 }, X = { 13, 6 }, A = { 13, 0 }, B = { 16, 3 }, C = { 13, 8 }, D = { 10, 11 },
        E = { 16, 8 }, F = { 18, 6 },
        G = { 16, 1 }, H = { 10, 0 }, I = { 7, 1 },
    },
    bridges = {
        { "L", "L3" },
        { "L3", "L2" },
        { "L3", "L1" },
        { "L3", "L0" },
        { "L2", "L1" },
        { "L2", "Z" },
        { "L1", "L0" },
        { "E", "C" },
        { "F", "B", via = { { 18, 3 } } },
        { "G", "B" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R", pos = { 13, 3 }, dir = 2 },
        { from = "R", pos = { 10, 8 }, dir = 3 },
        { from = "X", pos = { 16, 6 }, dir = 3 },
        { from = "R", pos = { 10, 1 }, dir = 4 },
    },
}
