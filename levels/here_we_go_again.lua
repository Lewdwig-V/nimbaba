-- Teaches that a loop of three may never come to rest. The grey one does, because one of its runes sees a ring outside.
-- Taking that ring away first sends the ripple round for ever, so the loop has to be cut before.
-- The dot that A needs has to be made as well, whenever the player likes.
return {
    name = "Here We Go Again",
    tile = 16,
    w = 19,
    h = 10,
    altars = { { pos = { 8, 1 }, inputs = { "F", "A", "B" } } },
    nodes = {
        F = { 4, 1 }, G = { 4, 4 }, H = { 1, 4 }, Y = { 1, 1 },
        A = { 12, 1 }, B = { 8, 5 }, C = { 12, 7 },
        Z = { 17, 1 }, E = { 14, 5 }, D = { 5, 7 }, X = { 8, 9 }, K = { 17, 8 },
    },
    bridges = {
        { "F", "G" },
        { "G", "H" },
        { "H", "F" },
        { "F", "Y" },
        { "A", "B" },
        { "C", "A" },
        { "K", "X", via = { { 17, 9 } } },
        { "D", "X", via = { { 5, 9 } } },
    },
    shapes = { F = 2, G = 1, H = 0, A = 2, B = 1, C = 0 },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "A", pos = { 14, 1 }, dir = 2 },
        { from = "B", pos = { 8, 7 }, dir = 2 },
        { from = "E", pos = { 17, 5 }, dir = 3 },
    },
}
