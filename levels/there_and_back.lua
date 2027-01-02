-- Teaches that a loop remembers: the same arrows can rest in two ways. The two grey pairs at the top have the arrows that
-- this one starts with. Turning the pivot away and back moves it from the left one's shapes to the right one's.
-- Then again below, mirrored, and with only the grey pair to match. The loose arrow is right from the start.
return {
    name = "There and Back Again",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 12, 1 }, inputs = { "B", "R" } }, { pos = { 11, 7 }, inputs = { "E", "T" } } },
    nodes = {
        K = { 0, 1 }, L = { 3, 1 }, L1 = { 3, 3 }, L0 = { 0, 3 },
        A = { 6, 1 }, B = { 9, 1 }, C = { 9, 3 }, Z = { 6, 5 },
        R = { 15, 1 }, S = { 18, 1 }, R1 = { 15, 3 }, R0 = { 18, 3 }, V = { 11, 5 }, V0 = { 14, 5 },
        D = { 17, 7 }, E = { 14, 7 }, F = { 14, 9 }, Y = { 17, 11 },
        T = { 8, 7 }, U = { 5, 7 }, T1 = { 8, 9 }, T0 = { 5, 9 },
    },
    bridges = {
        { "K", "L" },
        { "L", "K", via = { { 3, 0 }, { 0, 0 } } },
        { "L", "L1" },
        { "L1", "L0" },
        { "A", "B" },
        { "B", "A", via = { { 9, 0 }, { 6, 0 } } },
        { "B", "C" },
        { "S", "R" },
        { "R", "S", via = { { 15, 0 }, { 18, 0 } } },
        { "R", "R1" },
        { "R1", "R0" },
        { "V", "V0" },
        { "D", "E" },
        { "E", "D", via = { { 14, 6 }, { 17, 6 } } },
        { "E", "F" },
        { "U", "T" },
        { "T", "U", via = { { 8, 6 }, { 5, 6 } } },
        { "T", "T1" },
        { "T1", "T0" },
    },
    shapes = { K = 1, L = 0, A = 1, B = 0, R = 2, S = 0, D = 1, E = 0, T = 2, U = 0 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "C", pos = { 9, 5 }, dir = 4 },
        { from = "C", pos = { 11, 3 }, dir = 1 },
        { from = "F", pos = { 14, 11 }, dir = 2 },
    },
}
