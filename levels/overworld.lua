-- Where the worlds meet: a room that is already solved, with a way into each world through its altar. It grows as worlds
-- open. What isn't open yet isn't there at all, or players could count what is left.
-- A new part only looks at older ones, so that it never changes a rune that players have seen.
-- from: the room of the first world where the way here appears, and the second world with it, so that a player who is stuck
-- has somewhere else to go. Domino comes just before, and shows what a ripple is.
local OVERWORLD = { tile = 16, pivots = {}, from = 8 }

-- By world. A pair of dots, of diamonds, or of both feeds its altar, so the altars count the worlds.
-- needs: the worlds to beat first. early: reaching `from` will do instead. grows: the runes in the order that they appear. w, h: how big the room is with it.
OVERWORLD.parts = {
    {
        w = 19, h = 12, needs = {}, grows = { { "P0", "Q0" }, { "P", "Q" } },
        altar = { pos = { 4, 3 }, inputs = { "P", "Q" } },
        nodes = { P = { 1, 3 }, P0 = { 1, 6 }, Q = { 7, 3 }, Q0 = { 7, 6 } },
        bridges = { { "P", "P0" }, { "Q", "Q0" } },
    },
    {
        w = 19, h = 12, needs = { 1 }, early = true, grows = { { "C1", "C0" }, { "C", "Z" }, { "A", "B" } },
        altar = { pos = { 13, 3 }, inputs = { "C", "A" } },
        nodes = { C = { 10, 3 }, C0 = { 10, 0 }, C1 = { 10, 6 }, Z = { 16, 0 }, A = { 16, 3 }, B = { 16, 6 } },
        bridges = {
            { "C1", "Q0" }, { "C", "C0" }, { "C", "C1" }, { "Z", "C0" }, { "A", "Z" }, { "A", "B" },
            { "B", "A", via = { { 18, 6 }, { 18, 3 } } },
        },
        shapes = { A = 2, B = 0 }, -- a loop at rest, as that is what this world is about
    },
    {
        w = 38, h = 12, needs = { 1, 2 }, grows = { { "D" }, { "D2", "G", "E2" }, { "E", "F2" }, { "F" }, { "U", "V" } },
        altar = { pos = { 30, 3 }, inputs = { "U", "V" } },
        nodes = {
            D = { 27, 0 }, E = { 27, 6 }, F = { 24, 3 }, G = { 24, 6 }, U = { 27, 3 },
            D2 = { 33, 0 }, E2 = { 33, 6 }, F2 = { 36, 3 }, V = { 33, 3 },
        },
        bridges = {
            { "D", "Z" }, -- the first arrow to run off the edge of a screen
            { "D2", "D" }, { "E", "G" }, { "F", "G" }, { "F", "E" }, { "F2", "E2" }, { "F2", "D2" },
            { "U", "D" }, { "U", "E" }, { "U", "F" }, { "V", "D2" }, { "V", "E2" }, { "V", "F2" },
        },
    },
    -- It hangs from the first world's part and not the third's, which may not be there.
    {
        w = 38, h = 24, needs = { 1, 2 },
        grows = { { "H" }, { "R", "R2", "N0", "L0" }, { "N", "H2" }, { "K", "K2" }, { "L", "L2" }, { "S", "T" } },
        altar = { pos = { 30, 17 }, inputs = { "S", "T" } },
        nodes = {
            H = { 23, 17 }, R = { 27, 13 }, K = { 27, 21 }, L = { 23, 21 }, S = { 27, 17 }, N = { 30, 21 }, N0 = { 30, 23 },
            H2 = { 37, 17 }, R2 = { 33, 13 }, K2 = { 33, 21 }, L2 = { 37, 21 }, T = { 33, 17 }, L0 = { 37, 23 },
        },
        bridges = {
            { "H", "Q0", via = { { 7, 17 } } }, { "L", "P0", via = { { 1, 21 } } }, -- from two screens away
            { "H2", "R2", via = { { 37, 13 } } }, { "N", "N0" },
            { "K", "N" }, { "K", "N0", via = { { 27, 23 } } }, { "K2", "N" }, { "K2", "N0", via = { { 33, 23 } } },
            { "L", "H" }, { "L", "K" }, { "L2", "H2" }, { "L2", "K2" }, { "L2", "L0" },
            { "S", "R" }, { "S", "H" }, { "S", "K" }, { "S", "L" }, { "T", "R2" }, { "T", "H2" }, { "T", "K2" }, { "T", "L2" },
        },
    },
    -- It hangs from the fourth world's part, which is always there by now. Its pair is the square with a dot.
    {
        w = 38, h = 37, needs = { 3, 4 },
        grows = { { "I0", "M0", "M", "O0", "O" }, { "I", "M1", "O1", "J1" }, { "I2", "O2", "J2" }, { "J", "O3" }, { "O4" }, { "X", "Y" } },
        altar = { pos = { 30, 30 }, inputs = { "X", "Y" } },
        nodes = {
            I0 = { 24, 30 }, I = { 27, 27 }, I2 = { 33, 27 }, M0 = { 36, 27 }, M1 = { 36, 30 }, M = { 36, 34 },
            J = { 30, 27 }, O0 = { 30, 36 }, O1 = { 36, 36 }, O2 = { 33, 36 }, O3 = { 33, 34 }, J1 = { 27, 36 },
            J2 = { 27, 34 }, O = { 24, 34 }, O4 = { 30, 34 }, X = { 27, 30 }, Y = { 33, 30 },
        },
        bridges = {
            { "I", "I0" }, { "M1", "M" }, { "I2", "M0" }, { "I2", "M1" }, { "J", "N0" }, { "J", "I" }, { "J", "I2" },
            { "O1", "M" }, { "O2", "O0" }, { "O2", "O1" }, { "O3", "M" }, { "O3", "M1" }, { "O3", "O2" }, { "J1", "O0" },
            { "J2", "J1" }, { "J2", "O" }, { "O4", "J2" }, { "O4", "O3" }, { "O4", "O0" }, { "O4", "J1" }, { "X", "I0" },
            { "X", "I" }, { "X", "J2" }, { "X", "J" }, { "X", "O4" }, { "Y", "I2" }, { "Y", "O3" }, { "Y", "M1" },
            { "Y", "M" }, { "Y", "O4" },
        },
    },
}

-- Which altars are open, by world, with 0 for the one to the switchboard. progress: by world, from save.progress.
-- seen: the altars that the player has been shown. last: the world last played. Nobody loses a world they are in.
function OVERWORLD.opened(progress, seen, last)
    local open = { [0] = seen[0] }
    for w = #OVERWORLD.parts, 1, -1 do
        local p, ready = progress[w], true
        for _, n in ipairs(OVERWORLD.parts[w].needs) do
            ready = ready and (progress[n].over or OVERWORLD.parts[w].early and progress[n].reach >= OVERWORLD.from)
        end
        open[w] = open[w] or ready or seen[w] or p.reach > 1 or p.met or last == w
        open[0] = open[0] or p.done > 0
        -- It hangs from the ones before.
        if open[w] then for _, n in ipairs(OVERWORLD.parts[w].needs) do open[n] = true end end
    end
    return open
end

-- Build the room from the parts that are open.
function OVERWORLD.grow(open)
    OVERWORLD.w, OVERWORLD.h, OVERWORLD.altars, OVERWORLD.nodes, OVERWORLD.bridges, OVERWORLD.shapes = 0, 0, {}, {}, {}, {}
    for w, part in ipairs(OVERWORLD.parts) do
        if open[w] then
            OVERWORLD.w, OVERWORLD.h = math.max(OVERWORLD.w, part.w), math.max(OVERWORLD.h, part.h)
            table.insert(OVERWORLD.altars, { pos = part.altar.pos, inputs = part.altar.inputs, world = w })
            for name, pos in pairs(part.nodes) do OVERWORLD.nodes[name] = pos end
            for _, b in ipairs(part.bridges) do table.insert(OVERWORLD.bridges, b) end
            for name, shape in pairs(part.shapes or {}) do OVERWORLD.shapes[name] = shape end
        end
    end
    -- To the switchboard, which is shut until there is a room to go back to.
    table.insert(OVERWORLD.altars, { pos = { 16, 9 }, inputs = {}, shut = not open[0] })
end

return OVERWORLD
