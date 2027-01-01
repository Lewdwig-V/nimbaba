-- D needs a ring and a dot. The dot has to be I, which is only one for good if it was one before its loop with J
-- closes. It gets there by looking at D, while D looks at nothing.
return {
    name = "Who Blinked",
    tile = 16,
    w = 19,
    h = 12,
    sign = { 3, 3 },
    altars = { { pos = { 6, 5 }, inputs = { "A", "D" } } },
    nodes = {
        A = { 3, 5 }, B = { 0, 5 }, C = { 3, 8 }, D = { 11, 11 }, E = { 13, 0 },
        F = { 18, 4 }, G = { 3, 11 }, H = { 3, 3 }, I = { 13, 3 }, J = { 16, 11 },
    },
    bridges = {
        { "A", "B" },
        { "A", "C" },
        { "B", "C", via = { { 0, 8 } } },
        { "E", "F", via = { { 18, 0 } } },
        { "E", "I" },
        { "J", "I", via = { { 16, 3 } } },
    },
    shapes = {},
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "D", pos = { 11, 3 }, dir = 4 },
        { from = "I", pos = { 13, 11 }, dir = 3 },
        { from = "D", pos = { 5, 11 }, dir = 4 },
    },
}
