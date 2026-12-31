-- Teaches that a loop remembers: the same arrows can rest in two ways. Both grey pairs have the arrows this one starts
-- with. Turning the pivot away and back moves it from the left one's shapes to the right one's.
return {
    name = "There and Back Again",
    w = 13,
    h = 6,
    altars = { { pos = { 8, 1 }, inputs = { "B", "R" } } },
    nodes = {
        K = { 0, 1 }, L = { 2, 1 }, L1 = { 2, 3 }, L0 = { 0, 3 },
        A = { 4, 1 }, B = { 6, 1 }, C = { 6, 3 }, Z = { 4, 5 },
        R = { 10, 1 }, S = { 12, 1 }, R1 = { 10, 3 }, R0 = { 12, 3 },
    },
    bridges = {
        { "K", "L" },
        { "L", "K", via = { { 2, 0 }, { 0, 0 } } },
        { "L", "L1" },
        { "L1", "L0" },
        { "A", "B" },
        { "B", "A", via = { { 6, 0 }, { 4, 0 } } },
        { "B", "C" },
        { "S", "R" },
        { "R", "S", via = { { 10, 0 }, { 12, 0 } } },
        { "R", "R1" },
        { "R1", "R0" },
    },
    shapes = { K = 1, L = 0, A = 1, B = 0, R = 2, S = 0 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = { { from = "C", pos = { 6, 5 }, dir = 4 } },
}
