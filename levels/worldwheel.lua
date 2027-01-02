-- What the switchboard turns into once World 5 has shown its wheels: each of the wheel's six places is for a world, and
-- a grey arrow looks at the one picked. Then an arrow picks the bundle of five, as the tally has it, and the last the room in it.
return {
    six = true, w = 38, h = 13,
    altars = { { pos = { 24, 10 }, inputs = {} } },
    maw = { 14, 10 },
    nodes = {
        W = { 14, 4 }, -- W1 to W6 join it, for the worlds that are open
        C = { 20, 6 }, C1 = { 18, 4 }, C2 = { 24, 2 }, C3 = { 24, 6 },
        F = { 30, 6 }, F1 = { 28, 4 }, F2 = { 30, 2 }, F3 = { 34, 2 }, F4 = { 36, 4 }, F5 = { 34, 6 },
    },
    bridges = {},
    eyes = { { from = "W", dir = 10 } },
    pivots = {
        { from = "C", pos = { 22, 4 }, dir = 10, reach = "three" },
        { from = "F", pos = { 32, 4 }, dir = 10, reach = "six" },
    },
    wheels = { { pos = { 6, 4 }, r = 2, runes = {} } },
    picks = { { 10, 5, 6 }, { 10, 8, 5, 9, 6 } }, -- by arrow: which way it points for 1, 2 and so on
}
