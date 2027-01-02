-- Run with: lovec . test
local graph = require("graph")
local rooms = require("levels")

assert(graph.xor(5, 3) == 6)
assert(graph.xor(3, 3) == 0)

-- Whether any arrows lead back to where they started.
local function looped(options)
    local state = {}
    local function visit(name)
        if state[name] then return state[name] == "open" end
        state[name] = "open"
        for _, o in ipairs(options[name]) do if visit(o) then return true end end
        state[name] = "done"
        return false
    end
    for name in pairs(options) do if visit(name) then return true end end
    return false
end

-- Let a ripple run, one step at a time. Returns where it comes to rest, or nil if it goes round for ever.
-- Keeps the biggest that each rune becomes on the way in moved, if given.
local function run(options, values, front, moved)
    local now, met, steps = {}, {}, 0
    for name, value in pairs(values) do now[name] = value end
    while true do
        local changes = graph.step(options, now, front)
        if not changes[1] then return now end
        for _, change in ipairs(changes) do
            now[change[1]] = change[2]
            if moved then moved[change[1]] = math.max(moved[change[1]] or 0, change[2]) end
        end
        front = graph.lookers(options, changes)
        steps = steps + 1
        if steps > 12 then -- hardly any ripple is as long, and looking for laps is slow
            table.sort(front)
            local key = { table.concat(front, " ") }
            for name, value in pairs(now) do key[#key + 1] = name .. value end
            table.sort(key)
            key = table.concat(key, " ")
            if met[key] then return end
            met[key] = true
        end
    end
end

local function same(a, b)
    for name, value in pairs(a) do if b[name] ~= value then return false end end
    return true
end

-- Try every pivot setting the player can reach.
local function solve(level)
    local solutions, states = {}, 0
    local function try(i, dirs)
        if i > #level.pivots then
            states = states + 1
            local values, altars, _, options = graph.evaluate(level, dirs)
            assert(not looped(options), "a loop in a room of the first world")
            if graph.solved(altars) then table.insert(solutions, table.concat(dirs, ",")) end
            -- Taken a step at a time, every turn ends where working from the bottom up does.
            for p, pivot in ipairs(level.pivots) do
                local before = dirs[p]
                dirs[p] = graph.rotate(level, p, before, 1)
                local after, _, _, looks = graph.evaluate(level, dirs)
                assert(same(after, run(looks, values, { pivot.from })), "stepping ends elsewhere in " .. level.name)
                dirs[p] = before
            end
            return
        end
        local first = level.pivots[i].dir
        dirs[i] = first
        repeat
            try(i + 1, dirs)
            local before = dirs[i]
            dirs[i] = graph.rotate(level, i, before, 1)
            assert(graph.rotate(level, i, dirs[i], -1) == before, "turning back does not undo a turn")
        until dirs[i] == first
    end
    try(1, {})
    return solutions, states
end

local EXPECTED = {
    { start = "2,4,3", states = 27, solution = "4,2,2" },
    { start = "2,1,4,1", states = 81, solution = "4,3,2,3" },
    { start = "1,4,4,2", states = 81, solution = "3,2,1,1" },
    { start = "1,4,1,2", states = 81, solution = "2,3,4,3" },
    { start = "2,3,3,4", states = 81, solution = "3,4,1,2" },
    { start = "2,1,1,4,1", states = 243, solution = "3,2,2,2,2" },
    { start = "2,2,4,4,3", states = 243, solution = "3,1,1,4,2" },
    { start = "1,2,1,2,2", states = 243, solution = "2,2,2,1,1" },
    { start = "1,1,3,3,1", states = 243, solution = "3,2,2,3,4" },
    { start = "1,4,1,1,2,2", states = 729, solution = "2,2,4,1,3,3" },
    { start = "4,2,1,1,2,2", states = 729, solution = "2,3,2,3,1,2" },
    { start = "1,3,4,2,2", states = 243, solution = "3,2,2,4,2" },
    { start = "3,2,2,2,1,3,1", states = 2187, solution = "1,2,3,4,2,4,3" },
    { start = "2,3,1,1,1,1", states = 729, solution = "3,1,2,2,1,3" },
    { start = "1,1,2,2,2,1", states = 729, solution = "2,3,3,1,4,1" },
}
assert(#rooms == #EXPECTED, "every room needs an EXPECTED entry")
local function check(i, level, want)
    local start = {}
    for j, p in ipairs(level.pivots) do start[j] = p.dir end
    local solutions, states = solve(level)
    assert(level.name:match("^[%a ]+$") and #level.name <= 20, "room " .. i .. " needs a name made of letters")
    assert(table.concat(start, ",") == want.start, "room " .. i .. " starts elsewhere")
    assert(states == want.states, "room " .. i .. " has " .. states .. " states")
    assert(#solutions == 1 and solutions[1] == want.solution,
        "room " .. i .. " solutions: " .. table.concat(solutions, " "))
end
for i, level in ipairs(rooms) do check(i, level, EXPECTED[i]) end
check("secret", rooms.secret, { start = "2,1,1,1,2,1,2", states = 2187, solution = "1,2,2,1,1,2,4" })

-- The rough rooms for knocking. The square is Knock's to show first, so none may have it.
for i, want in ipairs({
    { start = "3,4,1,1,3", states = 243, solution = "2,4,2,4,1" },
    { start = "3,3,2,3,1", states = 243, solution = "2,1,1,2,1" },
    { start = "2,3,1,1,4,1", states = 729, solution = "1,2,2,1,1,2" },
}) do
    local level = require("levels.knocking." .. i)
    check("knocking " .. i, level, want)
    assert(level.knock and level.scratches, level.name .. " must wait for a knock, and count it")
    local function most(p, dirs)
        if p > #level.pivots then
            for name, value in pairs((graph.evaluate(level, dirs))) do assert(value < 4, name .. " can be a square") end
            return
        end
        for dir = 1, 4 do
            dirs[p] = dir
            if graph.target(level, p, dir) ~= level.pivots[p].from then most(p + 1, dirs) end
        end
    end
    most(1, {})
end

-- The rough rooms that are bigger than the screen. Each must need something that is out of view at the start.
for i, want in ipairs({
    { start = "4,1", states = 9, solution = "2,2" },
    { start = "3,2,3", states = 27, solution = "2,4,2" },
    { start = "4,3,2", states = 27, solution = "3,1,3" },
    { start = "1,2", states = 9, solution = "2,1" },
    { start = "2,3,3", states = 27, solution = "3,4,2" },
    { start = "1,2,1,3", states = 81, solution = "2,4,2,2" },
    { start = "1,1,1,3", states = 81, solution = "2,2,4,4" },
}) do
    local level = require("levels.bigger." .. i)
    level.name = "Rough" -- they get real ones if they stay
    check("bigger " .. i, level, want)
    assert(level.w > 19 or level.h > 12, "bigger " .. i .. " fits the screen")
end

-- The second world has loops, which can rest in more than one way, so try every order of turns, up to a solution. The
-- third has runes that slide too. In a room with loops, a slide stops where it starts a ripple.
local second = require("levels.second")
local function explore(level)
    local dirs = graph.start(level)
    local values, _, _, options = graph.evaluate(level, dirs)
    local all = {}
    for name in pairs(level.nodes) do all[#all + 1] = name end
    table.sort(all)
    assert(not graph.step(options, values, all)[1], level.name .. " doesn't start at rest")
    local found, met, solutions, turns, endless, moved = {}, {}, {}, nil, 0, {}
    local function add(d, v, n)
        local key = table.concat(d, ",") .. ":"
        for _, name in ipairs(all) do key = key .. v[name] end
        if not met[key] then met[key] = true table.insert(found, { d, v, n }) end
    end
    add(dirs, values, 0)
    local at = 1
    while found[at] do
        local d, v, n = unpack(found[at])
        local altars = {}
        for i in ipairs(level.altars) do altars[i] = graph.altar(level, i, v) end
        if graph.solved(altars) then
            solutions[table.concat(d, ",")], turns = true, turns or n
        else
            for i, p in ipairs(level.pivots) do
                for step = -1, 1, 2 do
                    local e = { unpack(d) }
                    e[i] = graph.rotate(level, i, d[i], step)
                    local after = run(graph.look(level, e), v, { p.from }, moved)
                    if after then add(e, after, n + 1) else endless = endless + 1 end
                end
            end
            for i, slider in ipairs(level.sliders or {}) do
                for step = -1, 1, 2 do
                    local e, p = { unpack(d) }, #level.pivots + i
                    while slider.stops[e[p] + step] do
                        graph.place(level, e)
                        if not graph.free(level, i, e[p], e[p] + step) then break end
                        e = { unpack(e) }
                        e[p] = e[p] + step
                        local looks = graph.look(level, e)
                        local starts = graph.step(looks, v, all)[1]
                        local after = run(looks, v, all, moved)
                        if after then add(e, after, n + 1) else endless = endless + 1 end
                        if level.shapes and starts then break end
                    end
                end
            end
            for i in ipairs(level.wheels or {}) do
                for step = -1, 1, 2 do
                    local e, p = { unpack(d) }, #level.pivots + #(level.sliders or {}) + i
                    graph.place(level, e)
                    if graph.turns(level, i, e[p], step) then
                        e[p] = (e[p] - 1 + step) % 6 + 1
                        local after = run(graph.look(level, e), v, all, moved)
                        if after then add(e, after, n + 1) else endless = endless + 1 end
                    end
                end
            end
        end
        at = at + 1
    end
    return found, solutions, turns, endless, moved
end
-- turns: the fewest that solve it. endless: how many turns lead to a ripple that never ends.
local SECOND = {
    { start = "4,4,1", boards = 85, solution = "2,2,2", turns = 3, endless = 0 },
    { start = "4,1,4", boards = 48, solution = "4,1,4", turns = 4, endless = 0 },
    { start = "2,2,3", boards = 23, solution = "3,4,1", turns = 3, endless = 15 },
    { start = "4,1,4", boards = 21, solution = "2,3,3", turns = 3, endless = 24 },
    { start = "2,2", boards = 11, solution = "1,2", turns = 3, endless = 0 },
    { start = "2,1,3", boards = 40, solution = "4,3,3", turns = 4, endless = 0 },
    { start = "1,2,2", boards = 44, solution = "2,2,2", turns = 5, endless = 0 },
    { start = "4,3,4", boards = 38, solution = "2,2,4", turns = 6, endless = 0 },
    { start = "4,2,4,1", boards = 79, solution = "2,3,4,1", turns = 6, endless = 36 },
    { start = "2,1,1", boards = 29, solution = "4,1,1", turns = 4, endless = 27 },
    { start = "4,1,4,4", boards = 134, solution = "4,4,1,2", turns = 5, endless = 4 },
    { start = "2,3,1", boards = 34, solution = "4,3,2", turns = 6, endless = 15 },
    { start = "3,2,1,1", boards = 97, solution = "3,1,4,2", turns = 6, endless = 18 },
    { start = "3,2,2,2", boards = 115, solution = "2,4,4,4", turns = 6, endless = 0 },
    { start = "2,2,1,3", boards = 127, solution = "2,2,1,3", turns = 6, endless = 34 },
    -- the secret ones
    { start = "3,1,2,2", boards = 86, solution = "3,1,2,4", turns = 7, endless = 102 },
    { start = "2,2,4,4,1", boards = 246, solution = "3,2,3,1,1", turns = 7, endless = 0 },
}
local every = { unpack(second) }
for _, level in ipairs(second.secrets) do table.insert(every, level) end
assert(#every == #SECOND, "every room needs a SECOND entry")
local ways = {}
for i, level in ipairs(every) do
    local want, start = SECOND[i], {}
    for j, p in ipairs(level.pivots) do start[j] = p.dir end
    assert(level.shapes, level.name .. " must let the player step its ripples")
    local boards, solutions, turns, endless, moved = explore(level)
    assert(level.name:match("^[%a ]+$") and #level.name <= 20, "room two " .. i .. " needs a name made of letters")
    local list = {}
    for solution in pairs(solutions) do list[#list + 1] = solution end
    local got = ("start %s, boards %d, solution %s, turns %s, endless %d"):format(table.concat(start, ","), #boards,
        table.concat(list, " "), tostring(turns), endless)
    assert(got == ("start %s, boards %d, solution %s, turns %d, endless %d"):format(want.start, want.boards,
        want.solution, want.turns, want.endless), level.name .. ": " .. got)
    -- Players can be here before Knock, which has to show them the first square. Runes that only pass count too.
    for name, value in pairs(boards[1][2]) do
        assert(math.max(value, moved[name] or 0) < 4, level.name .. ": " .. name .. " can be a square")
    end
    -- What a painting asks for can be done, and never by accident: few boards do it.
    if level.paint then
        ways[level.paint.way] = true
        local count = 0
        for _, board in ipairs(boards) do
            local match = level.paint.runes ~= nil
            for j, value in ipairs(level.paint.runes or {}) do match = match and graph.altar(level, j, board[2]) == value end
            if match then count = count + 1 end
        end
        assert(level.paint.laps and endless > 0 or count > 0 and count < #boards / 20, level.name .. "'s painting can't be followed")
    end
    -- Runes called fixed never change, and all the others do, if only partway through a ripple.
    local live = graph.live(level)
    for name in pairs(level.nodes) do
        assert((live[name] or false) == (moved[name] ~= nil), level.name .. " is wrong about whether " .. name .. " can change")
    end
end

for i in ipairs(second.secrets) do assert(ways[i], "no painting leads to secret room " .. i) end

local third = require("levels.third")
-- However far an arrow can reach, with every rune that slides out of its way, it may not run over a pivot or an altar: two arrows
-- drawn on top of each other can't be told apart.
local function checkArrows(level, name)
    local at, riding, slots = {}, {}, {}
    for _, s in ipairs(level.sliders or {}) do
        riding[s.node] = true
        for _, pos in ipairs(s.stops) do slots[pos[1] .. "," .. pos[2]] = true end
    end
    for _, w in ipairs(level.wheels or {}) do
        for _, r in ipairs(w.runes) do riding[r.node] = true end
        -- nothing gets past a full wheel
        for k = 1, 6 do (#w.runes == 6 and at or slots)[table.concat(graph.rim(w, k), ",")] = "rune" end
        at[w.pos[1] .. "," .. w.pos[2]] = "the middle of a wheel" -- it would seem to start there
    end
    for node, pos in pairs(level.nodes) do if not riding[node] then at[pos[1] .. "," .. pos[2]] = "rune" end end
    for _, p in ipairs(level.pivots) do at[p.pos[1] .. "," .. p.pos[2]] = "a pivot" end
    for _, a in ipairs(level.altars) do at[a.pos[1] .. "," .. a.pos[2]] = "an altar" end
    local function check(from, dir)
        local x, y, over = from[1], from[2], nil
        while x >= 0 and x < level.w and y >= 0 and y < level.h do
            x, y = x + graph.STEP[dir][1], y + graph.STEP[dir][2]
            local key = x .. "," .. y
            if at[key] == "rune" or slots[key] then assert(not over, name .. " has an arrow over " .. (over or "")) end
            if at[key] == "rune" then return end
            over = over or at[key]
        end
    end
    for _, p in ipairs(level.pivots) do
        local from = level.nodes[p.from]
        local function sign(n) return n > 0 and 1 or n < 0 and -1 or 0 end
        for _, dir in ipairs(graph.ways(p)) do
            local step = graph.STEP[dir]
            if sign(step[1]) ~= sign(from[1] - p.pos[1]) or sign(step[2]) ~= sign(from[2] - p.pos[2]) then check(p.pos, dir) end
        end
    end
    for _, s in ipairs(level.sliders or {}) do
        if s.dir then for _, pos in ipairs(s.stops) do check(pos, s.dir) end end
    end
    for _, e in ipairs(level.eyes or {}) do check(level.nodes[e.from], e.dir) end
    for _, w in ipairs(level.wheels or {}) do
        for _, r in ipairs(w.runes) do
            for _, dir in ipairs(r.dirs or {}) do
                for turn = 1, 6 do check(graph.rim(w, r.place + turn - 1), graph.swing(dir, turn)) end
            end
        end
    end
end

-- Rooms with wheels: the three rough ones, and World 5.
-- want: boards, solution, fewest turns, turns that lead to an endless ripple. most: the biggest rune it may have.
local function checkWheels(level, want, most)
    local boards, solutions, turns, endless, moved = explore(level)
    local list = {}
    for solution in pairs(solutions) do list[#list + 1] = solution end
    local got = ("%d, %s, %s, %d"):format(#boards, table.concat(list, " "), tostring(turns), endless)
    assert(got == ("%d, %s, %d, %d"):format(unpack(want)), level.name .. ": " .. got)
    for name, value in pairs(boards[1][2]) do
        assert(math.max(value, moved[name] or 0) <= most, level.name .. " has too big a rune")
    end
    assert(level.six and level.shapes and level.name:match("^[%a ]+$") and #level.name <= 20, level.name .. " needs a name made of letters")
    graph.place(level, graph.start(level))
    checkArrows(level, level.name)
    local at, rims = {}, {}
    for _, pos in pairs(level.nodes) do at[#at + 1] = pos end
    for _, list in ipairs({ level.altars, level.pivots, level.wheels }) do for _, thing in ipairs(list) do at[#at + 1] = not thing.hub and thing.pos or nil end end
    for a, pos in ipairs(at) do
        assert((pos[1] + pos[2]) % 2 == 0, level.name .. " has something between the triangles")
        for b = 1, a - 1 do assert(pos[1] ~= at[b][1] or pos[2] ~= at[b][2], level.name .. " has two things in one place") end
    end
    for _, w in ipairs(level.wheels) do for k = 1, 6 do rims[table.concat(graph.rim(w, k), ",")] = w end end
    for _, w in ipairs(level.wheels) do
        local hub = w.hub and level.nodes[w.hub]
        assert(not w.hub or hub[1] == w.pos[1] and hub[2] == w.pos[2], level.name .. " has " .. tostring(w.hub) .. " off the middle")
        for _, r in ipairs(w.runes) do
            local pos, rim = level.nodes[r.node], graph.rim(w, r.place)
            assert(pos[1] == rim[1] and pos[2] == rim[2], level.name .. " has " .. r.node .. " off its wheel")
            rims[table.concat(rim, ",")] = nil
        end
    end
    for _, pos in pairs(level.nodes) do assert(not rims[table.concat(pos, ",")], level.name .. " has a rune in a wheel's way") end
    -- The crown is this room's to show first: in the middle, and on no board but the one that opens it.
    for _, board in ipairs(most == 8 and boards or {}) do
        for name, value in pairs(board[2]) do
            local crowned = name == "C" and table.concat(board[1], ",") == want[2]
            assert(crowned and value == 8 or not crowned and value < 8, level.name .. " has a crown in the wrong place, or none")
            assert((moved[name] or 0) < (name == "C" and 9 or 8), name .. " gets too big on the way")
        end
    end
end
for i, want in ipairs({ { 180, "9,4,4", 7, 0 }, { 200, "9,6,1", 8, 0 }, { 30, "8,4", 4, 0 } }) do checkWheels(require("levels.wheels." .. i), want, 3) end
-- The fifth world.
local fifth = require("levels.fifth")
local FIFTH = {
    -- boards, solution, fewest turns, turns that lead to an endless ripple
    { 36, "2,3", 3, 0 },
    { 36, "4,6", 4, 0 },
    { 36, "4,2", 4, 0 },
    { 36, "5,2", 3, 0 },
    { 150, "9,10,2", 4, 0 },
    { 35, "9,3", 6, 0 },
    { 45, "9,1", 6, 0 },
    { 48, "1,3", 6, 0 },
    { 38, "3,5", 6, 1 },
    { 175, "10,9,3", 6, 0 },
    { 140, "7,3,3", 8, 0 },
    { 275, "8,1,3", 7, 0 },
    { 280, "9,5,2", 7, 0 },
    { 252, "4,5,3", 9, 54 },
    { 1296, "7,10,4,4", 12, 0 },
}
assert(#fifth == #FIFTH, "every room needs a FIFTH entry")
for i, want in ipairs(FIFTH) do checkWheels(fifth[i], want, i <= 10 and 4 or i < 15 and 5 or 8) end
assert(graph.swing(9, 2) == 6 and graph.swing(9, 7) == 9 and graph.swing(5, 4) == 7)

-- The fewest turns that open each room, and how many boards a player can reach up to then.
local THIRD = {
    { turns = 3, boards = 36 },
    { turns = 4, boards = 36 },
    { turns = 3, boards = 27 },
    { turns = 2, boards = 39 },
    { turns = 4, boards = 62 },
    { turns = 4, boards = 126 },
    { turns = 4, boards = 135 },
    { turns = 3, boards = 171 },
    { turns = 4, boards = 180 },
    { turns = 4, boards = 60 },
    { turns = 6, boards = 1080 },
    { turns = 6, boards = 504 },
    { turns = 5, boards = 648 },
    { turns = 5, boards = 924 },
    { turns = 8, boards = 636 },
    -- the secret ones
    { turns = 6, boards = 96 },
    { turns = 7, boards = 480 },
    { turns = 8, boards = 1971 },
}
every = { unpack(third) }
for _, level in ipairs(third.secrets) do table.insert(every, level) end
assert(#every == #THIRD, "every room needs a THIRD entry")
ways = {}
for i, want in ipairs(THIRD) do
    local level = every[i]
    checkArrows(level, level.name)
    -- A rune can stop on every tile that its slot covers, or the picture would promise stops that aren't there.
    for _, slider in ipairs(level.sliders) do
        for k = 2, #slider.stops do
            local a, b = slider.stops[k - 1], slider.stops[k]
            assert(math.abs(a[1] - b[1]) + math.abs(a[2] - b[2]) == 1, "a gap between the stops of " .. level.name)
        end
    end
    local boards, solutions, fewest = explore(level)
    if not level.shapes then
        for _, board in ipairs(boards) do assert(not looped(graph.look(level, board[1])), "a loop needs its starting shapes in " .. level.name) end
    end
    local count = 0
    for _ in pairs(solutions) do count = count + 1 end
    local got = ("turns %s, boards %d, solutions %d"):format(tostring(fewest), #boards, count)
    assert(got == ("turns %d, boards %d, solutions 1"):format(want.turns, want.boards), level.name .. ": " .. got)
    assert(level.name:match("^[%a ]+$") and #level.name <= 20, level.name .. " needs a name made of letters")
    -- What is painted on the floor can be done, but not by accident, nor at the start or by solving the room.
    if level.paint then
        ways[level.paint.way] = true
        local count = 0
        for k, board in ipairs(boards) do
            local match = true
            for _, spot in ipairs(level.paint.floor) do
                local stands = false
                for j, slider in ipairs(level.sliders) do
                    local pos = slider.stops[board[1][#level.pivots + j]]
                    stands = stands or pos[1] == spot.at[1] and pos[2] == spot.at[2] and board[2][slider.node] == spot.rune
                end
                match = match and stands
            end
            local altars = {}
            for j in ipairs(level.altars) do altars[j] = graph.altar(level, j, board[2]) end
            assert(not match or k > 1 and not graph.solved(altars), level.name .. "'s painting needs nothing")
            if match then count = count + 1 end
        end
        assert(count > 0 and count < #boards / 20, level.name .. "'s painting can't be followed")
    end
end
for i in ipairs(third.secrets) do assert(ways[i], "no painting leads to secret room " .. i) end

-- The fourth world's rooms. None may fit the screen, and only the bosses may have the square with a dot.
local fourth = require("levels.fourth")
local FOURTH = {
    -- start, boards, solution, fewest turns, turns that lead to an endless ripple
    { "4,2,3", 27, "2,3,4", 3, 0 },
    { "1,1,3", 27, "2,4,1", 3, 0 },
    { "4,7,7", 27, "3,8,8", 3, 0 },
    { "1,6,8", 27, "3,5,7", 3, 0 },
    { "4,5", 21, "6,6", 3, 0 },
    { "2,4,7,5", 189, "2,3,5,6", 3, 0 },
    { "3,2,6,8", 189, "3,3,5,6", 3, 0 },
    { "5,7,6,1", 189, "8,5,6,6", 5, 0 },
    { "6,7,5,7", 189, "7,5,5,5", 6, 104 },
    { "8,7,5", 112, "8,7,5", 6, 0 },
    { "6,4,5,8", 441, "1,2,5,7", 6, 0 },
    { "7,5,2,7", 248, "7,5,4,8", 6, 23 },
    { "1,7,8", 72, "7,7,8", 6, 24 },
    { "8,7,6,5", 192, "6,8,6,5", 6, 0 },
    { "8,6,4,6,5", 3087, "4,6,6,7,3", 8, 0, true },
    -- the secret ones
    { "8,4,6,6", 462, "8,2,7,1", 9, 0 },
    { "7,6,5,6", 213, "7,6,6,6", 7, 83 },
    { "8,7,2,2", 441, "7,8,1,4", 9, 187 },
    { "7,7,8,3", 504, "4,5,8,3", 6, 0 },
    -- two spare bosses, which are in no order
    { "5,5,3,2", 588, "5,5,2,8", 8, 0, true },
    { "7,5,7,8,6", 3087, "1,7,2,1,5", 9, 0, true },
}
every = { unpack(fourth) }
for _, level in ipairs(fourth.secrets) do table.insert(every, level) end
local spare = #every + 1
for _, name in ipairs({ "boss2", "boss3" }) do table.insert(every, require("levels.fourth." .. name)) end
assert(#every == #FOURTH, "every room needs a FOURTH entry")
ways = {}
for i, want in ipairs(FOURTH) do
    local level = every[i]
    checkArrows(level, level.name)
    assert(level.w > 19 or level.h > 12, level.name .. " fits the screen")
    assert(level.name:match("^[%a ]+$") and #level.name <= 20 and level.shapes, level.name .. " needs a name made of letters, and shapes")
    local boards, solutions, turns, endless = explore(level)
    local list, painted = {}, 0
    for solution in pairs(solutions) do list[#list + 1] = solution end
    for k, board in ipairs(boards) do
        local match = level.paint and level.paint.runes ~= nil
        for j, value in ipairs(match and level.paint.runes or {}) do match = match and graph.altar(level, j, board[2]) == value end
        assert(not match or k > 1, level.name .. " starts as it is painted")
        painted = painted + (match and 1 or 0)
        for _, value in pairs(board[2]) do assert(value < (want[6] and 6 or 5), level.name .. " has too big a rune") end
    end
    if level.paint then
        assert(level.paint.laps and endless > 0 or painted > 0 and painted < #boards / 20, level.name .. "'s painting can't be followed")
        if i < spare then ways[level.paint.way] = (ways[level.paint.way] or 0) + 1 end
    end
    local got = ("%s, %d, %s, %d, %d"):format(table.concat(graph.start(level), ","), #boards, table.concat(list, " "), turns, endless)
    assert(got == ("%s, %d, %s, %d, %d"):format(unpack(want)), level.name .. ": " .. got)
end
for i in ipairs(fourth.secrets) do assert(ways[i] == 1, "one painting has to lead to secret room " .. i) end

-- A stub reaches for a slot in its way: in Down In Front to the right, where the ring could be, and nowhere else.
local pivot = third[2].pivots[1].pos
for dir = 1, 4 do assert(graph.reach(third[2], pivot, dir) == (dir == 2 and third[2].sliders[1].stops[2] or nil)) end

-- The overworld is solved however much of it is open. Each world's altar is fed by two runes that are its number, and a
-- part that opens later never changes the runes before it.
local overworld = require("levels.overworld")
local before = {}
for open = 1, #overworld.parts do
    local which = {}
    for w = 1, open do which[w] = true end
    overworld.grow(which)
    assert(overworld.w * 16 <= 960 and overworld.h * 16 <= 600, "zoomed out, it has to fit")
    for _, b in ipairs(overworld.bridges) do assert(overworld.nodes[b[1]] and overworld.nodes[b[2]], "an arrow to nothing") end
    local runes, doors, _, looks = graph.evaluate(overworld, {})
    local all = {}
    for name in pairs(runes) do table.insert(all, name) end
    assert(graph.solved(doors) and not next(graph.step(looks, runes, all)) and #overworld.altars == open + 1)
    for w = 1, open do
        local altar = overworld.altars[w]
        assert(altar.world == w and #altar.inputs == 2)
        for _, name in ipairs(altar.inputs) do assert(runes[name] == w, name .. " is not its world's number") end
    end
    for name, rune in pairs(before) do assert(runes[name] == rune) end
    before = runes
    local grows = {}
    for _, names in ipairs(overworld.parts[open].grows) do for _, name in ipairs(names) do grows[name] = true end end
    for name in pairs(overworld.parts[open].nodes) do assert(grows[name], name .. " never appears") end
end
-- Nobody has to have World 3 to have World 4.
overworld.grow({ true, true, false, true })
for _, b in ipairs(overworld.bridges) do assert(overworld.nodes[b[1]] and overworld.nodes[b[2]], "World 4 hangs from World 3") end

-- What opens when. Nobody loses a world that they have been in, or have been shown.
local function opens(want, seen, last, ...)
    local progress = {}
    for w = 1, #overworld.parts do
        local p = select(w, ...) or { 0 }
        progress[w] = { done = p[1], reach = math.min(15, p[1] + 1), over = p[1] == 15, met = p[2] }
    end
    local open, got = overworld.opened(progress, seen, last), ""
    for w = 0, #overworld.parts do got = got .. (open[w] and w or "") end
    assert(got == want, "opens " .. got .. ", not " .. want)
end
opens("1", {}, nil, { 0 }, { 0 }, { 0 })
opens("01", {}, 1, { 1 }, { 0 }, { 0 })
opens("01", {}, 1, { 6 }, { 0 }, { 0 })
opens("012", {}, 1, { 7 }, { 0 }, { 0 })
opens("012", {}, 2, { 14 }, { 15 }, { 0 }) -- the square is Knock's to show first
opens("012", {}, 1, { 15 }, { 0 }, { 0 })
opens("01234", {}, 2, { 15 }, { 15 }, { 0 })
opens("012", {}, 1, { 3 }, { 4 }, { 0 })
opens("123", {}, 3, { 0 }, { 0 }, { 0 })
opens("0123", {}, 1, { 1 }, { 0 }, { 0, true })
opens("0123", { [0] = true, [2] = true, [3] = true }, 1, { 0 }, { 0 }, { 0 })
opens("01234", { [0] = true, [2] = true, [3] = true }, 3, { 15 }, { 15 }, { 15 }) -- a save from before there was a fourth
opens("124", {}, 4, { 0 }, { 0 }, { 0 })
opens("01234", {}, 4, { 15 }, { 15 }, { 14 }, { 15 })
opens("012345", {}, 4, { 15 }, { 15 }, { 15 }, { 15 })
opens("012345", { [99] = true }, 5, { 15 }, { 15 }, { 15 }, { 15 }, { 3 }) -- 99 is the switchboard's wheel

-- The switchboard's arrows can be turned to every world and room: four ways each.
local board = require("levels.switchboard")
for i = 1, 3 do
    local count = 0
    for dir = 1, 4 do
        local target = graph.target(board, i, dir)
        assert(target, "an arrow of the switchboard points at nothing")
        if target ~= board.pivots[i].from then count = count + 1 end
    end
    assert(count == 4)
end
-- The first arrow points at nothing where a world isn't open.
for w, dir in ipairs({ 4, 1, 3, 2 }) do
    assert(graph.target(board, 1, dir) == "W" .. w)
    board.nodes["W" .. w] = nil
    assert(not graph.target(board, 1, dir), "the switchboard points past world " .. w)
    board.nodes["W" .. w] = board.ways[w]
end

-- Once it has a wheel, each world comes past its grey arrow, and the others point at every bundle and room.
board = require("levels.worldwheel")
for i, count in ipairs({ 3, 5 }) do
    assert(#board.picks[i] == count)
    local dir = board.pivots[i].dir
    for _ = 1, count do
        local target = assert(graph.target(board, i, dir), "an arrow of the switchboard points at nothing")
        assert(dir == board.picks[i][tonumber(target:match("%d"))], "the switchboard's arrows are out of order")
        dir = graph.rotate(board, i, dir, 1)
    end
    assert(dir == board.pivots[i].dir)
end
for k = 1, 6 do
    board.nodes["W" .. k] = { 0, 0 }
    board.wheels[1].runes[k] = { node = "W" .. k, place = (1 - k + 1) % 6 + 1 }
end
for turn = 1, 6 do
    graph.place(board, { 10, 10, turn })
    assert(graph.beam(board, board.nodes.W, board.eyes[1].dir) == "W" .. turn, "a click doesn't bring the next world")
end
for k = 1, 6 do board.nodes["W" .. k] = nil end
board.wheels[1].runes = {}

-- Twin Echoes starts as DESIGN.md describes.
local values, altars = graph.evaluate(rooms[4], graph.start(rooms[4]))
assert(values.L3 == 3 and values.R3 == 1 and altars[1] == 2)

assert(graph.solved({ 0, 0 }) and not graph.solved({ 0, 1 }) and not graph.solved({ 2, 0 }))

-- How likely chance is to win a room within 30 moves, worked out exactly: each move turns any arrow clockwise, or nudges any
-- slider or wheel either way. A ripple that never ends is taken back, and the move is lost.
local function luck(level)
    local np, ns, all, known = #level.pivots, #(level.sliders or {}), {}, {}
    for name in pairs(level.nodes) do all[#all + 1] = name end
    table.sort(all)
    local function key(d, v)
        local k = { table.concat(d, ",") }
        for _, name in ipairs(all) do k[#k + 1] = v[name] end
        return table.concat(k, " ")
    end
    local function go(d, v, p, step)
        local e = { unpack(d) }
        if p <= np then
            e[p] = graph.rotate(level, p, d[p], 1)
        elseif p > np + ns then
            graph.place(level, d)
            if not graph.turns(level, p - np - ns, d[p], step) then return d, v end
            e[p] = (d[p] - 1 + step) % 6 + 1
        else
            graph.place(level, d)
            e[p] = d[p] + step
            if not level.sliders[p - np].stops[e[p]] or not graph.free(level, p - np, d[p], e[p]) then return d, v end
        end
        if not level.shapes then return e, (graph.evaluate(level, e)) end
        local after = run(graph.look(level, e), v, p <= np and { level.pivots[p].from } or all)
        if after then return e, after end
        return d, v
    end
    -- Where each move leads from a board. Nothing leads on from one that is solved.
    local function visit(d, v)
        local k = key(d, v)
        if known[k] then return known[k] end
        local sums = {}
        for i in ipairs(level.altars) do sums[i] = graph.altar(level, i, v) end
        known[k] = { d = d, v = v, won = graph.solved(sums) }
        return known[k]
    end
    local parts = np + ns + #(level.wheels or {})
    local first = visit(graph.start(level), (graph.evaluate(level, graph.start(level))))
    local now, won = { [first] = 1 }, 0
    for _ = 1, 30 do
        local after = {}
        for board, chance in pairs(now) do
            if not board.ways then
                board.ways = {}
                for p = 1, parts do
                    for step = -1, 1, 2 do table.insert(board.ways, visit(go(board.d, board.v, p, step))) end
                end
            end
            for _, to in ipairs(board.ways) do
                local share = chance / #board.ways
                if to.won then won = won + share else after[to] = (after[to] or 0) + share end
            end
        end
        now = after
    end
    return won
end
for _, world in ipairs({ rooms, second, third, fourth, fifth }) do
    for i, level in ipairs(world) do
        local most, chance = i <= 5 and 0.85 or i <= 10 and 0.5 or 0.2, luck(level)
        assert(chance <= most, ("%s: chance wins %.0f%%, and the limit is %.0f%%"):format(level.name, chance * 100, most * 100))
    end
end

-- A save survives a round trip, and a bad one starts from the first room.
local save = require("save")
-- Runes called fixed never change, however the pivots are set. All the others do, in some setting.
local function checkLive(i, level)
    local live, dirs, first, changed = graph.live(level), {}, nil, {}
    local function try(p)
        if p <= #level.pivots then
            for dir = 1, 4 do
                dirs[p] = dir
                if graph.target(level, p, dir) ~= level.pivots[p].from then try(p + 1) end
            end
            return
        end
        local values = graph.evaluate(level, dirs)
        first = first or values
        for name, value in pairs(values) do
            if value ~= first[name] then changed[name] = true end
        end
    end
    try(1)
    for name in pairs(level.nodes) do
        assert(live[name] == changed[name], "room " .. i .. " is wrong about whether " .. name .. " can change")
    end
end
for i, level in ipairs(rooms) do checkLive(i, level) end
checkLive("secret", rooms.secret)
local live = graph.live(rooms[6])
assert(live.R and live.G and live.C and not live.A and not live.L3)

for i, level in ipairs(rooms) do
    local room, finished = save.unpack(save.pack(level.name), rooms)
    assert(room == i and not finished)
end
for i, level in ipairs(second) do
    local room, finished = save.unpack(save.pack(level.name), second)
    assert(room == i and not finished)
end
for i, level in ipairs(third) do
    assert(#level.name <= 20 and not level.name:match("[^%a ]") and save.unpack(save.pack(level.name), third) == i)
end
for i, level in ipairs(fourth) do assert(save.unpack(save.pack(level.name), fourth) == i) end
for i, level in ipairs(fifth) do assert(save.unpack(save.pack(level.name), fifth) == i) end
for _, name in ipairs({ rooms[#rooms].name, rooms.secret.name }) do
    local room, finished = save.unpack(save.pack("Relay", name), rooms)
    assert(room == 6 and finished == name)
end
-- The later worlds can have several rooms to remember.
local both = third[#third].name .. "," .. third.secrets[3].name
assert(select(2, save.unpack(save.pack("Two Birds", both), third)) == both)
-- Secret rooms that were found but not beaten, and a save from before those were kept.
local at, done, found = save.unpack(save.pack("Two Birds", nil, "Budge Up,Gone"), third)
assert(at == 3 and not done and found == "Budge Up")
assert(select(3, save.unpack("Two Birds\n0\n", third)) == nil)
local names = second[#second].name .. "," .. second.secrets[2].name
for _, last in ipairs({ second[#second].name, second.secrets[1].name, names, names .. ",Gone" }) do
    local at, done = save.unpack(save.pack("Round Table", last), second)
    assert(second[at].name == "Round Table" and done == last:gsub(",Gone", ""))
end
for _, text in ipairs({ "", "Relay", "Relay\n", "\0\255\n1\n", "Whos There\n0\n" }) do
    local room, finished = save.unpack(text, rooms)
    assert(room == 1 and not finished)
end
assert(save.unpack(nil, rooms) == 1)
-- Older saves count wins of whichever room was last then, so the count can't say which room was beaten.
local room, finished = save.unpack("Relay\n3\n", rooms)
assert(room == 6 and not finished)
room, finished = save.unpack("Gone\nKnock\n", rooms)
assert(room == 1 and finished == "Knock")
-- The Real Test was the last room before Knock was.
room, finished = save.unpack("The Real Test\n0\n", rooms)
assert(room == #rooms and not finished)
room, finished = save.unpack("First Light\nThe Real Test\n", rooms)
assert(room == 1 and finished == "Knock")
-- Either Way came just before Mind the Gap.
room = save.unpack("Either Way\n0\n", second)
assert(second[room].name == "Mind the Gap")

-- Where the player was last, with the altars they have seen. Older saves only have the world.
for _, last in ipairs({ 1, 3, false }) do
    local where, seen = save.unpackWhere(save.packWhere(last or nil, { [0] = true, [3] = true }))
    assert(where == (last or nil) and seen[0] and seen[3] and not seen[2])
end
for text, want in pairs({ [""] = 0, ["2"] = 2, ["2\n"] = 2, ["\0?"] = 0 }) do
    local where, seen = save.unpackWhere(text)
    assert((where or 0) == want and not next(seen))
end
assert(not save.unpackWhere(nil))

-- What the overworld and the switchboard show. A finished world's save used to go back to its first room.
local p = save.progress(save.pack("Excuse Me", "You Are In My Light"), third)
assert(p.reach == 15 and p.done == 15 and p.left == 3 and not p.met)
p = save.progress(save.pack("Two Birds", "Budge Up", "Budge Up,Dont Get Up"), third)
assert(p.reach == 3 and p.done == 2 and p.left == 2 and p.met)
p = save.progress(save.pack("The Bigger Picture", "The Bigger Picture,Two Steps Back", "Two Steps Back"), fourth)
assert(p.over and p.done == 15 and p.left == 3 and p.met)
p = save.progress("", third)
assert(p.reach == 1 and p.done == 0 and p.left == 3 and not p.met)
p = save.progress(save.pack("First Light", "Knock"), rooms)
assert(p.done == #rooms and p.left == 1 and not p.met)
p = save.progress(save.pack("First Light", rooms.secret.name), rooms)
assert(p.done == #rooms and p.left == 0 and p.met)

-- Every sound is audible and unclipped, one-shots end quietly, and loops join up.
local data, reversed = require("sound").build()
local function checkSound(name, d, loop)
    local n, peak = d:getSampleCount(), 0
    for i = 0, n - 1 do peak = math.max(peak, math.abs(d:getSample(i))) end
    assert(peak > 0.1 and peak < 0.999, name .. " peaks at " .. peak)
    if loop then
        assert(math.abs(d:getSample(0) - d:getSample(n - 1)) < 0.1, name .. " jumps where it loops")
    else
        assert(math.abs(d:getSample(n - 1)) < 0.01, name .. " ends with a pop")
    end
end
for name, d in pairs(data) do checkSound(name, d, (name:match("^drone") or name:match("^bus")) ~= nil or name == "static" or name == "tone") end
for name, d in pairs(reversed) do checkSound("reversed " .. name, d) end
-- The memories: short, in letters that the script has, and no coordinates twice. Nobody has to have seen a square yet, and the
-- pair that is never given is two rings.
local memory = require("memory")
local given = {}
assert(#memory.all == 15, "three memories for each world")
for n, one in ipairs(memory.all) do
    local pair = table.concat(one.at, ",")
    assert(not given[pair] and pair ~= "0,0" and math.max(unpack(one.at)) < 4, "memory " .. n .. " has the wrong coordinates")
    given[pair] = true
    assert(one.line:match("^[%a ]+$") and #one.line * 8 <= 300, "memory " .. n .. " needs a line that fits")
    assert(memory.length(n) >= 10 and memory.length(n) - memory.DARK <= 20, "memory " .. n .. " is too long, or too short")
    assert(memory.state(n, memory.length(n) - 1).letters == #one.line)
    assert(memory.state(n, memory.DARK).on == 0 and memory.state(n, memory.DARK + 1).on == 1, "the scope comes on after the dark")
end

-- The drones go back and forth between the two sorts, and every one gets its turn.
local heard, turns, before = {}, 0, nil
for _ = 1, 36 do
    local i = require("sound").draw()
    assert(data["drone" .. i] and (not before or (i - before) % 2 == 1), "two drones of the same sort in a row")
    if not heard[i] then heard[i], turns = true, turns + 1 end
    before = i
end
assert(turns == 12, "only " .. turns .. " drones were heard")

-- In any window, buttons stay in the window, clear of the game and each other, and are big enough to hit.
local touch = require("touch")
for _, size in ipairs({ { 750, 340 }, { 568, 232 }, { 390, 660 }, { 320, 450 }, { 1024, 698 }, { 820, 1106 }, { 640, 400 },
    { 1440, 800, true }, { 432, 200, true }, { 1920, 1080, true }, { 700, 900, true } }) do
    local w, h, whole = unpack(size)
    for _, right in ipairs({ { "e", "f", "g" }, { "e", "f", "g", "h", not whole and "i" or nil } }) do -- only touch has 5
        local left = { "a", "b", "c", "d", h > 200 and "z" or nil } -- shortcut: a window this low gets small ones once there is a K
        local x, y, scale, buttons = touch.layout(w, h, 320, 200, left, right, whole)
        local where = " at " .. w .. "x" .. h
        assert(not whole or scale % 1 == 0, "uneven pixels" .. where)
        assert(#buttons == #left + #right and x >= 0 and y >= 0 and x + 320 * scale <= w + 0.01 and y + 200 * scale <= h, "game" .. where)
        for i, b in ipairs(buttons) do
            local bx, by, half = b[2], b[3], b[4] / 2 - 0.01
            assert(b[4] >= 44, "small button" .. where)
            assert(bx - half >= 0 and bx + half <= w and by - half >= 0 and by + half <= h, "button outside" .. where)
            assert(bx + half <= x or bx - half >= x + 320 * scale or by - half >= y + 200 * scale, "button on the game" .. where)
            for j = 1, i - 1 do
                local c = buttons[j]
                assert(math.abs(bx - c[2]) >= 2 * half or math.abs(by - c[3]) >= 2 * half, "buttons overlap" .. where)
            end
        end
    end
end
assert(select(3, touch.layout(1440, 800, 320, 200, {}, {}, true)) == 4, "the window opens at four times the game's size")
