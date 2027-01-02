-- Pure puzzle rules, no drawing. `dirs` is the player's state: one direction per pivot, then one stop per slider, then
-- for each wheel how far round it is: 1 as it's written, up to 6.
local graph = {}

-- In a room with triangles, the runes of every other row are half a tile along. So its tiles count as two wide there, those
-- where x + y is odd don't exist, and 9 and 10 are right and left.
graph.STEP = { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 }, { 1, -1 }, { 1, 1 }, { -1, 1 }, { -1, -1 }, { 2, 0 }, { -2, 0 } }
-- The ways that each kind of pivot can point, clockwise. A pivot's `reach` says which, and most have none.
local WAYS = { straight = { 1, 2, 3, 4 }, diagonal = { 5, 6, 7, 8 }, all = { 1, 5, 2, 6, 3, 7, 4, 8 }, six = { 5, 9, 6, 7, 10, 8 }, three = { 5, 6, 10 } }

function graph.ways(pivot)
    return WAYS[pivot.reach or "straight"]
end

function graph.has(value, layer)
    return math.floor(value / layer) % 2 == 1
end

function graph.xor(a, b)
    local sum = 0
    for _, layer in ipairs({ 1, 2, 4, 8 }) do
        if graph.has(a, layer) ~= graph.has(b, layer) then sum = sum + layer end
    end
    return sum
end

-- The settings a room starts with.
function graph.start(level)
    local dirs = {}
    for i, p in ipairs(level.pivots) do dirs[i] = p.dir end
    for _, s in ipairs(level.sliders or {}) do dirs[#dirs + 1] = s.at end
    for _ in ipairs(level.wheels or {}) do dirs[#dirs + 1] = 1 end
    return dirs
end

-- Where a wheel has its place k, clockwise from the top right. Only triangles have wheels: a sixth of a turn fits them.
function graph.rim(wheel, k)
    local step = graph.STEP[WAYS.six[(k - 1) % 6 + 1]]
    return { wheel.pos[1] + step[1] * wheel.r, wheel.pos[2] + step[2] * wheel.r }
end

-- Which way an arrow points once its wheel is at `turn`.
function graph.swing(dir, turn)
    for k, way in ipairs(WAYS.six) do if way == dir then return WAYS.six[(k + turn - 2) % 6 + 1] end end
end

-- Put the runes that slide where the settings say.
function graph.place(level, dirs)
    for i, s in ipairs(level.sliders or {}) do level.nodes[s.node] = s.stops[dirs[#level.pivots + i]] end
    for i, w in ipairs(level.wheels or {}) do
        local turn = dirs[#level.pivots + #(level.sliders or {}) + i]
        for _, r in ipairs(w.runes) do level.nodes[r.node] = graph.rim(w, r.place + turn - 1) end
    end
end

-- Whether slider i can get from one stop to another: no two runes can be in the same place.
function graph.free(level, i, from, to)
    local s = level.sliders[i]
    for at = from, to, from < to and 1 or -1 do
        for name, pos in pairs(level.nodes) do
            if name ~= s.node and pos[1] == s.stops[at][1] and pos[2] == s.stops[at][2] then return false end
        end
    end
    return true
end

-- Whether wheel i can turn by one place, from the setting that is in place now.
function graph.turns(level, i, turn, step)
    local w, own = level.wheels[i], {}
    for _, r in ipairs(w.runes) do own[r.node] = true end
    for _, r in ipairs(w.runes) do
        local to = graph.rim(w, r.place + turn - 1 + step)
        for name, pos in pairs(level.nodes) do
            if not own[name] and pos[1] == to[1] and pos[2] == to[2] then return false end
        end
    end
    return true
end

-- The first node an arrow from here meets, or nil if it leaves the room.
function graph.beam(level, from, dir)
    local x, y = unpack(from)
    local dx, dy = unpack(graph.STEP[dir])
    while x >= 0 and x < level.w and y >= 0 and y < level.h do
        x, y = x + dx, y + dy
        for name, pos in pairs(level.nodes) do
            if pos[1] == x and pos[2] == y then return name end
        end
    end
end

-- The last place in an arrow's way where a rune could slide or ride into view, or nil. own: the slider or wheel that brings
-- the arrow, if any.
function graph.reach(level, from, dir, own)
    local step, far, last = graph.STEP[dir], 0, nil
    local function try(stop)
        local dx, dy = stop[1] - from[1], stop[2] - from[2]
        local k = math.max(math.abs(dx), math.abs(dy)) / math.max(math.abs(step[1]), math.abs(step[2]))
        if k > far and dx == k * step[1] and dy == k * step[2] then far, last = k, stop end
    end
    for i, s in ipairs(level.sliders or {}) do
        for _, stop in ipairs(i ~= own and s.stops or {}) do try(stop) end
    end
    for _, w in ipairs(level.wheels or {}) do
        for k = 1, w ~= own and 6 or 0 do try(graph.rim(w, k)) end
    end
    return last
end

-- Whether the rune of one slider looks at the rune of another.
function graph.sees(level, i, j)
    local s = level.sliders[i]
    return s.dir and graph.beam(level, level.nodes[s.node], s.dir) == level.sliders[j].node
end

function graph.target(level, i, dir)
    return graph.beam(level, level.pivots[i].pos, dir)
end

-- Next direction, skipping the side its own node feeds in from. step: 1 clockwise, -1 the other way.
function graph.rotate(level, i, dir, step)
    local ways, at = graph.ways(level.pivots[i]), nil
    for k, way in ipairs(ways) do if way == dir then at = k end end
    repeat at = (at - 1 + step) % #ways + 1 until graph.target(level, i, ways[at]) ~= level.pivots[i].from
    return ways[at]
end

-- The nodes that a pivot could ever change: those that own one, or lead to one that does.
-- It ignores how the pivots are set, so it gives nothing away.
function graph.live(level)
    local live = {}
    for _, p in ipairs(level.pivots) do live[p.from] = true end
    for _, s in ipairs(level.sliders or {}) do live[s.node] = true end
    for _, w in ipairs(level.wheels or {}) do for _, r in ipairs(w.runes) do live[r.node] = true end end
    for _, e in ipairs(level.eyes or {}) do live[e.from] = true end
    local grew
    repeat
        grew = false
        for _, b in ipairs(level.bridges) do
            if live[b[2]] and not live[b[1]] then live[b[1]], grew = true, true end
        end
    until not grew
    return live
end

local function mex(seen)
    local m = 0
    while seen[m] do m = m + 1 end
    return m
end

-- What each node looks at.
function graph.look(level, dirs)
    graph.place(level, dirs)
    local options = {}
    for name in pairs(level.nodes) do options[name] = {} end
    for _, b in ipairs(level.bridges) do table.insert(options[b[1]], b[2]) end
    for i, p in ipairs(level.pivots) do
        local o = options[p.from]
        o[#o + 1] = graph.target(level, i, dirs[i]) -- nil when the beam hits nothing
    end
    -- A rune that slides can bring one arrow along, which always points the same way.
    for _, s in ipairs(level.sliders or {}) do
        local o = options[s.node]
        if s.dir then o[#o + 1] = graph.beam(level, level.nodes[s.node], s.dir) end
    end
    -- An eye is an arrow that never moves, and sees whatever comes past.
    for _, e in ipairs(level.eyes or {}) do
        local o = options[e.from]
        o[#o + 1] = graph.beam(level, level.nodes[e.from], e.dir)
    end
    -- One that rides a wheel can bring several, and they swing with it.
    for i, w in ipairs(level.wheels or {}) do
        local turn = dirs[#level.pivots + #(level.sliders or {}) + i]
        for _, r in ipairs(w.runes) do
            local o = options[r.node]
            for _, dir in ipairs(r.dirs or {}) do o[#o + 1] = graph.beam(level, level.nodes[r.node], graph.swing(dir, turn)) end
        end
    end
    return options
end

-- One step of a ripple: which of these runes change, and to what. They all change at once, so none comes first.
function graph.step(options, values, front)
    local changes = {}
    for _, name in ipairs(front) do
        local seen = {}
        for _, o in ipairs(options[name]) do seen[values[o]] = true end
        local value = mex(seen)
        if value ~= values[name] then table.insert(changes, { name, value }) end
    end
    return changes
end

-- The runes that look at any that just changed. They are next to work themselves out again.
function graph.lookers(options, changes)
    local changed, front = {}, {}
    for _, change in ipairs(changes) do changed[change[1]] = true end
    for name, looks in pairs(options) do
        for _, o in ipairs(looks) do
            if changed[o] then table.insert(front, name) break end
        end
    end
    return front
end

function graph.altar(level, i, values)
    local sum = 0
    for _, name in ipairs(level.altars[i].inputs) do sum = graph.xor(sum, values[name]) end
    return sum
end

-- Returns every node's value, each altar's nim-sum, node names ordered sinks first, and what each node looks at.
-- The runes of a loop can rest in more than one way, so a room lists the shapes that its own start with.
function graph.evaluate(level, dirs)
    local options, values, order, visiting = graph.look(level, dirs), {}, {}, {}

    local function visit(name)
        if values[name] then return values[name] end
        assert(not visiting[name], "a loop needs its starting shapes")
        visiting[name] = true
        local value = level.shapes and level.shapes[name]
        if not value then
            local seen = {}
            for _, option in ipairs(options[name]) do seen[visit(option)] = true end
            value = mex(seen)
        end
        values[name] = value
        table.insert(order, name)
        return value
    end
    for name in pairs(level.nodes) do visit(name) end

    local altars = {}
    for i in ipairs(level.altars) do altars[i] = graph.altar(level, i, values) end
    return values, altars, order, options
end

-- The room is solved when every altar is empty at once.
function graph.solved(altars)
    for _, value in ipairs(altars) do
        if value ~= 0 then return false end
    end
    return true
end

return graph
