-- Where a player goes back to any room they have reached. The first arrow picks the world, the second the room in fours
-- and the third one by one. Nothing feeds the altar: it opens when there is somewhere to go.
-- The first arrow's rune is at a diagonal, so all four ways are worlds, and its row is its own, or it would reach C4 while the
-- fourth world isn't open. A fifth world doesn't fit: see worldwheel.lua.
return {
    tile = 16,
    w = 19,
    h = 12,
    altars = { { pos = { 12, 9 }, inputs = {} } },
    maw = { 3, 8 }, -- around the number of secrets left in the world
    nodes = {
        W = { 1, 5 }, W1 = { 1, 3 }, W2 = { 3, 1 }, W3 = { 3, 5 }, W4 = { 5, 3 },
        C = { 7, 6 }, C1 = { 9, 2 }, C2 = { 11, 4 }, C3 = { 9, 6 }, C4 = { 7, 4 },
        F = { 13, 6 }, F1 = { 15, 2 }, F2 = { 17, 4 }, F3 = { 15, 6 }, F4 = { 13, 4 },
    },
    ways = { { 1, 3 }, { 3, 1 }, { 3, 5 }, { 5, 3 } }, -- by world: where W1 to W4 are, while that world is open
    bridges = {},
    -- Set on the way in, to point at the room the player came from.
    pivots = {
        { from = "W", pos = { 3, 3 }, dir = 4 },
        { from = "C", pos = { 9, 4 }, dir = 1 },
        { from = "F", pos = { 15, 4 }, dir = 1 },
    },
}
