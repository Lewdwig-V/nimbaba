-- Teaches that a ripple can come back round to where it started, and then stop. Twice, and below, the ring that the loop
-- needs has to be made first.
-- Each grey pair is the same loop, already at rest as the one beside it has to be.
-- No arrow can point at nothing where that would help: a loop remembers, so it could leave a solved altar empty.
return {
    name = "What Goes Around",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 6, 1 }, inputs = { "G", "A" } }, { pos = { 8, 7 }, inputs = { "M", "S" } } },
    nodes = {
        G = { 3, 1 }, H = { 0, 1 }, Y = { 3, 4 },
        A = { 9, 1 }, B = { 12, 1 }, Z = { 7, 3 }, C = { 9, 5 }, D = { 11, 3 }, D0 = { 13, 3 },
        M = { 5, 7 }, N = { 2, 7 }, X = { 5, 10 },
        S = { 11, 7 }, T = { 14, 7 }, U = { 11, 11 }, U0 = { 9, 11 }, E = { 9, 9 }, E0 = { 7, 9 },
        W = { 13, 9 }, P = { 16, 7 }, Q = { 18, 9 }, Q0 = { 16, 11 },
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
        { "N", "M", via = { { 2, 6 }, { 5, 6 } } },
        { "M", "X" },
        { "S", "T" },
        { "T", "S", via = { { 14, 6 }, { 11, 6 } } },
        { "U", "U0" },
        { "E", "E0" },
        { "Q", "Q0", via = { { 18, 11 } } },
    },
    -- What the runes of each loop show at the start.
    shapes = { G = 1, H = 0, A = 0, B = 1, M = 1, N = 0, S = 0, T = 1 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "A", pos = { 9, 3 }, dir = 2 },
        { from = "S", pos = { 11, 9 }, dir = 4 },
        { from = "W", pos = { 16, 9 }, dir = 1 },
    },
}
