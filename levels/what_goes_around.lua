-- Teaches that a ripple can come back round to where it started, and then stop. Twice, and below, the ring that the loop
-- needs has to be made first.
-- The grey pair is the same loop, already at rest as the one beside it has to be.
-- No arrow can point at nothing where that would help: a loop remembers, so it could leave a solved altar empty.
return {
    name = "What Goes Around",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 6, 2 }, inputs = { "A", "G" } }, { pos = { 8, 9 }, inputs = { "M", "S" } } },
    nodes = {
        G = { 9, 2 }, H = { 12, 2 }, Y = { 9, 5 },
        A = { 3, 2 }, B = { 0, 2 }, Z = { 5, 4 }, C = { 3, 6 }, D = { 1, 4 }, D0 = { 1, 7 },
        M = { 5, 9 }, X = { 2, 9 },
        S = { 11, 9 }, T = { 14, 9 }, U = { 11, 5 }, U0 = { 13, 5 }, E = { 9, 7 }, E0 = { 6, 7 },
        W = { 13, 7 }, P = { 16, 5 }, Q = { 18, 7 }, Q0 = { 16, 9 },
    },
    bridges = {
        { "G", "H" },
        { "H", "G", via = { { 12, 0 }, { 9, 0 } } },
        { "G", "Y" },
        { "A", "B" },
        { "B", "A", via = { { 0, 0 }, { 3, 0 } } },
        { "C", "Z", via = { { 5, 6 } } },
        { "D", "D0" },
        { "M", "X" },
        { "S", "T" },
        { "T", "S", via = { { 14, 11 }, { 11, 11 } } },
        { "U", "U0" },
        { "E", "E0" },
        { "Q", "Q0", via = { { 18, 9 } } },
    },
    -- What the runes of each loop show at the start.
    shapes = { G = 1, H = 0, A = 0, B = 1, S = 0, T = 1 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "A", pos = { 3, 4 }, dir = 4 },
        { from = "S", pos = { 11, 7 }, dir = 4 },
        { from = "W", pos = { 16, 7 }, dir = 1 },
    },
}
