-- Positions are {column, row} from 0. Bridges run from a node to one of its options.
-- The locked left graph mirrors the solved right graph.
return {
    name = "Twin Echoes",
    w = 13,
    h = 8,
    sign = { 3, 3 },
    altars = { { pos = { 6, 2 }, inputs = { "L3", "R3" } } },
    nodes = {
        L3 = { 3, 2 }, L2 = { 1, 4 }, L1 = { 3, 6 }, L0 = { 5, 4 },
        R3 = { 9, 2 }, R2 = { 11, 4 }, R1 = { 9, 6 }, R0 = { 7, 4 },
    },
    bridges = {
        { "L3", "L0" },
        { "L3", "L1" },
        { "L3", "L2", via = { { 1, 2 } } },
        { "L2", "L1" },
        { "L2", "L0", via = { { 1, 7 }, { 5, 7 } } },
        { "L1", "L0" },
        { "R3", "R0" },
        { "R2", "R1" },
        { "R2", "R0", via = { { 11, 7 }, { 7, 7 } } },
        { "R1", "R0" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "R3", pos = { 9, 4 }, dir = 4 },
        { from = "R3", pos = { 11, 2 }, dir = 1 },
    },
}
