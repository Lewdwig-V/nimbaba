-- Teaches that a ripple can come back round to where it started, and then stop. Twice, with the ring on the other side.
-- Each grey pair is the same loop, already at rest as the one beside it has to be.
-- The other two ways lead to dots: a loop remembers, so an arrow that pointed at nothing could leave the altar empty.
return {
    name = "What Goes Around",
    tile = 16,
    w = 18,
    h = 12,
    altars = { { pos = { 6, 1 }, inputs = { "G", "A" } }, { pos = { 11, 7 }, inputs = { "M", "S" } } },
    nodes = {
        G = { 3, 1 }, H = { 0, 1 }, Y = { 3, 4 },
        A = { 9, 1 }, B = { 12, 1 }, Z = { 7, 3 }, C = { 9, 5 }, D = { 11, 3 }, D0 = { 13, 3 },
        M = { 8, 7 }, N = { 5, 7 }, X = { 8, 10 },
        S = { 14, 7 }, T = { 17, 7 }, W = { 16, 9 }, U = { 14, 11 }, E = { 12, 9 }, E0 = { 10, 9 },
    },
    bridges = {
        { "G", "H" },
        { "H", "G", via = { { 0, 0 }, { 3, 0 } } },
        { "G", "Y" },
        { "A", "B" },
        { "B", "A", via = { { 12, 0 }, { 9, 0 } } },
        { "C", "Z", via = { { 7, 5 } } },
        { "D", "D0" },
        { "M", "N" },
        { "N", "M", via = { { 5, 6 }, { 8, 6 } } },
        { "M", "X" },
        { "S", "T" },
        { "T", "S", via = { { 17, 6 }, { 14, 6 } } },
        { "U", "W", via = { { 16, 11 } } },
        { "E", "E0" },
    },
    -- What the runes of each loop show at the start.
    shapes = { G = 1, H = 0, A = 0, B = 1, M = 1, N = 0, S = 0, T = 1 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "A", pos = { 9, 3 }, dir = 2 },
        { from = "S", pos = { 14, 9 }, dir = 4 },
    },
}
