-- Two runes look at each other. Alone, both would be rings, so they jam.
return {
    w = 12, h = 7,
    altars = { { pos = { 4, 2 }, inputs = { "L", "A" } } },
    nodes = { L = { 1, 2 }, L0 = { 1, 5 }, A = { 7, 2 }, B = { 10, 2 }, D = { 10, 4 }, Z = { 7, 6 } },
    bridges = {
        { "L", "L0" },
        { "A", "B" },
        { "B", "A", via = { { 10, 0 }, { 7, 0 } } },
        { "D", "Z", via = { { 10, 6 } } },
    },
    pivots = { { from = "A", pos = { 7, 4 }, dir = 4 } },
}
