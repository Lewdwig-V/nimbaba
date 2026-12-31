-- Teaches the jam: two runes that look at each other, and would both be rings alone, never settle.
-- Letting one of them see a ring as well frees both.
return {
    name = "Staring Contest",
    w = 12,
    h = 7,
    altars = { { pos = { 4, 2 }, inputs = { "L", "A" } } },
    nodes = { L = { 1, 2 }, L0 = { 1, 5 }, A = { 7, 2 }, B = { 10, 2 }, Z = { 7, 6 } },
    bridges = {
        { "L", "L0" },
        { "A", "B" },
        { "B", "A", via = { { 10, 0 }, { 7, 0 } } },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = { { from = "A", pos = { 7, 4 }, dir = 4 } },
}
