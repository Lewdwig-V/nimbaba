-- Looking out at a dot frees nothing. The way out (X) is there from the start, but it is a dot, and has to become a
-- ring by looking at a dot itself, as in Hollow. Aiming X at another ring keeps it a dot.
return {
    name = "Cold Comfort",
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 7, 3 }, inputs = { "L", "A" } } },
    nodes = {
        L = { 4, 3 }, L0 = { 4, 6 },
        A = { 10, 3 }, B = { 14, 3 }, X = { 10, 6 }, Y = { 14, 8 }, Z1 = { 6, 8 }, Z2 = { 10, 11 }, Z3 = { 17, 5 },
    },
    bridges = {
        { "L", "L0" },
        { "A", "B" },
        { "B", "A", via = { { 14, 1 }, { 10, 1 } } },
        { "A", "X" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = {
        { from = "X", pos = { 10, 8 }, dir = 3 },
        { from = "Y", pos = { 17, 8 }, dir = 2 },
    },
}
