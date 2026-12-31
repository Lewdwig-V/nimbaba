-- Teaches that a jammed rune never cancels. The twins both feed the altar. As it starts, either way of settling would open it,
-- but while they are jammed it stays shut. The way out has to become a ring first, as in Cold Comfort.
return {
    name = "Either Way",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 7, 5 }, inputs = { "L", "A", "B" } } },
    nodes = {
        L = { 4, 5 }, L0 = { 4, 8 },
        A = { 12, 2 }, B = { 12, 8 }, X = { 16, 6 }, D = { 16, 11 }, Z1 = { 14, 9 }, Z2 = { 13, 11 }, Z3 = { 18, 9 },
    },
    bridges = {
        { "L", "L0" },
        { "A", "B" },
        { "B", "A", via = { { 14, 7 }, { 14, 3 } } },
        { "D", "Z2" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "A", pos = { 16, 2 }, dir = 1 },
        { from = "X", pos = { 16, 9 }, dir = 4 },
    },
}
