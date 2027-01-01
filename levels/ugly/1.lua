-- The rule alone. A rune sits in the way of an arrow. Slide it out, and the arrow sees what was behind it.
return {
    name = "Excuse Me",
    tile = 24, w = 13, h = 6,
    altars = { { pos = { 4, 2 }, inputs = { "XL", "R" } } },
    nodes = {
        XL = { 2, 2 }, XM = { 0, 2 }, XO = { 2, 4 }, R = { 6, 2 }, O = { 6, 4 }, S0 = { 10, 2 }, D = { 12, 2 }, Z = { 12, 4 },
    },
    bridges = {
        { "XL", "XM" }, { "XL", "XO" }, { "XM", "XO", via = { { 0, 4 } } }, { "R", "O" }, { "D", "Z" },
    },
    -- dir: 1 up, 2 right, 3 down, 4 left
    pivots = { { from = "R", pos = { 8, 2 }, dir = 2 } },
    sliders = { { node = "S0", at = 2, stops = { { 10, 0 }, { 10, 2 } } } },
}
