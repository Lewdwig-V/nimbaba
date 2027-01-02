-- The boss, and the only wagon wheel. Three of its runes never change: 2, 3 and 4. Each of the others lacks the one across the
-- wheel from it, so it has to find that outside, in T2, T3 or T4. The middle shows 5, and 1 more for each that has. H must
-- be 5, but it can't while it sees a 5 in the middle. Once the wheel is right that is a crown, which H can't count.
-- X1 is the 2 that T3 needs, but not in the nearer of the two places that T3 can see: there X3 spoils it.
return {
    name = "Uneasy Lies The Head",
    six = true, w = 76, h = 27,
    altars = { { pos = { 50, 16 }, inputs = { "H", "T4", "I" } } },
    nodes = {
        C = { 23, 13 },
        R5 = { 18, 18 }, -- rides
        R7 = { 13, 13 }, -- rides
        R6 = { 18, 8 }, -- rides
        R2 = { 28, 8 }, -- rides
        R4 = { 33, 13 }, -- rides
        R3 = { 28, 18 }, -- rides
        -- The points of the star are 0 and 1 in turn, so the wheel finds both wherever it stands.
        P0 = { 23, 3 },
        P1 = { 38, 8 },
        P2 = { 38, 18 },
        P3 = { 23, 23 },
        P4 = { 8, 18 },
        P5 = { 8, 8 },
        Z1 = { 13, 23 },
        Z2 = { 3, 13 },
        Z3 = { 13, 3 },
        -- What the wheel has to see: 2, 4 and 3.
        T2 = { 31, 5 },
        T4 = { 47, 13 },
        T3 = { 35, 25 },
        H = { 46, 18 },
        I = { 53, 19 },
        L = { 49, 5 },
        M = { 63, 11 },
        Z4 = { 47, 9 },
        Z5 = { 49, 21 },
        J = { 61, 7 },
        Z6 = { 71, 19 },
        X1 = { 59, 19 }, -- rides
        X2 = { 59, 25 }, -- rides
        X3 = { 68, 22 }, -- rides
    },
    shapes = {},
    bridges = {
        { "C", "R5" },
        { "C", "R7" },
        { "C", "R6" },
        { "C", "R2" },
        { "C", "R4" },
        { "C", "R3" },
        { "C", "P0" },
        { "C", "P3" },
        { "R5", "R4" },
        { "R5", "R3" },
        { "R7", "R5" },
        { "R7", "R6" },
        { "R7", "R2" },
        { "R7", "R3" },
        { "R6", "R5" },
        { "R6", "R2" },
        { "R6", "R4" },
        { "R4", "R2" },
        { "R4", "R3" },
        { "R3", "R2" },
        { "H", "C" },
        { "P1", "Z4" },
        { "P3", "Z1" },
        { "P5", "Z2" },
        { "T2", "L" },
        { "T2", "P0" },
        { "T4", "M" },
        { "T4", "Z4" },
        { "T4", "P1" },
        { "T4", "T3" },
        { "T3", "P2" },
        { "T3", "P3" },
        { "H", "T2" },
        { "H", "T4" },
        { "H", "T3" },
        { "H", "I" },
        { "H", "Z5" },
        { "I", "Z5" },
        { "M", "L" },
        { "J", "Z4" },
        { "X1", "X2" },
        { "X1", "X3" },
        { "X3", "X2" },
    },
    eyes = {
        { from = "T3", dir = 9 },
    },
    pivots = {
        { from = "L", pos = { 49, 7 }, dir = 5, reach = "six" },
        { from = "M", pos = { 63, 9 }, dir = 9, reach = "six" },
    },
    wheels = {
        { pos = { 23, 13 }, r = 5, hub = "C", runes = {
            { node = "R5", place = 4, dirs = { 6, 7, 10 } },
            { node = "R7", place = 5, dirs = { 7, 10, 8 } },
            { node = "R6", place = 6, dirs = { 10, 8, 5 } },
            { node = "R2", place = 1, dirs = { 8, 9 } },
            { node = "R4", place = 2, dirs = { 5, 6 } },
            { node = "R3", place = 3, dirs = { 9, 7 } },
        } },
        { pos = { 62, 22 }, r = 3, runes = {
            { node = "X1", place = 6 },
            { node = "X2", place = 4 },
            { node = "X3", place = 2, dirs = { 5 } },
        } },
    },
}
