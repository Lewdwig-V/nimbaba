-- Pure puzzle rules, no drawing. `dirs` is the player's state: one direction per pivot.
local graph = {}

graph.STEP = { { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } }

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

-- The first node a pivot's beam meets, or nil if it leaves the room.
function graph.target(level, i, dir)
    local x, y = unpack(level.pivots[i].pos)
    local dx, dy = unpack(graph.STEP[dir])
    while x >= 0 and x < level.w and y >= 0 and y < level.h do
        x, y = x + dx, y + dy
        for name, pos in pairs(level.nodes) do
            if pos[1] == x and pos[2] == y then return name end
        end
    end
end

-- Next direction, skipping the side its own node feeds in from. step: 1 clockwise, -1 the other way.
function graph.rotate(level, i, dir, step)
    repeat dir = (dir - 1 + step) % 4 + 1 until graph.target(level, i, dir) ~= level.pivots[i].from
    return dir
end

-- The nodes that a pivot could ever change: those that own one, or lead to one that does.
-- It ignores how the pivots are set, so it gives nothing away.
function graph.live(level)
    local live = {}
    for _, p in ipairs(level.pivots) do live[p.from] = true end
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

-- Runes in a room with loops. A rune settles on the least value it can't see once every undecided rune it looks at
-- can see that value. The rest are jammed: they swing between two values, as each keeps answering the other.
function graph.settle(options)
    local values, order, names = {}, {}, {}
    for name in pairs(options) do names[#names + 1] = name end
    table.sort(names)
    local function seen(name, from)
        local set = {}
        for _, o in ipairs(options[name]) do if from[o] then set[from[o]] = true end end
        return set
    end
    -- Runes that see only settled ones go first, or a ripple could reach a rune before the one that changed it.
    local grew, early
    repeat
        grew = false
        for _, name in ipairs(names) do
            if not values[name] then
                local m, sure, known = mex(seen(name, values)), true, true
                for _, o in ipairs(options[name]) do
                    known = known and values[o]
                    sure = sure and (values[o] or seen(o, values)[m])
                end
                if known or early and sure then
                    values[name], grew, early = m, true, false
                    order[#order + 1] = name
                end
            end
        end
        if not grew and not early then grew, early = true, true end
    until not grew
    -- Let the rest answer each other for a while, until all that is left is the swing between two values.
    local now, jammed = {}, {}
    for _, name in ipairs(names) do now[name] = values[name] or mex(seen(name, values)) end
    for _ = 1, 21 do
        jammed, now = now, {}
        for _, name in ipairs(names) do now[name] = values[name] or mex(seen(name, jammed)) end
    end
    local swing = {}
    for _, name in ipairs(names) do
        if not values[name] then
            values[name], swing[name] = now[name], jammed[name]
            order[#order + 1] = name
        end
    end
    return values, order, swing
end

-- Whether an arrow is part of what jams: its target leads back to its owner through jammed runes.
function graph.locked(options, jammed, from, to)
    local seen = {}
    local function reaches(name)
        if not jammed[name] or seen[name] then return false end
        if name == from then return true end
        seen[name] = true
        for _, o in ipairs(options[name]) do if reaches(o) then return true end end
        return false
    end
    return jammed[from] and reaches(to)
end

-- Returns every node's value, each altar's nim-sum, node names ordered sinks first, what is jammed, and what each node
-- looks at. A jammed node has its other value there, and a jammed altar the layers it can't settle.
function graph.evaluate(level, dirs)
    local options, values, order, visiting = {}, {}, {}, {}
    local looped, jammed = false, {}
    for name in pairs(level.nodes) do options[name] = {} end
    for _, b in ipairs(level.bridges) do table.insert(options[b[1]], b[2]) end
    for i, p in ipairs(level.pivots) do
        local o = options[p.from]
        o[#o + 1] = graph.target(level, i, dirs[i]) -- nil when the beam hits nothing
    end

    local function visit(name)
        if values[name] then return values[name] end
        if visiting[name] then looped = true return 0 end
        visiting[name] = true
        local seen, mex = {}, 0
        for _, option in ipairs(options[name]) do seen[visit(option)] = true end
        while seen[mex] do mex = mex + 1 end
        values[name] = mex
        table.insert(order, name)
        return mex
    end
    for name in pairs(level.nodes) do visit(name) end
    if looped then values, order, jammed = graph.settle(options) end

    local altars = {}
    for i, altar in ipairs(level.altars) do
        altars[i] = 0
        for _, name in ipairs(altar.inputs) do altars[i] = graph.xor(altars[i], values[name]) end
        -- A jammed rune's layers never settle here either, even if two jammed runes swing together.
        local torn = 0
        for _, layer in ipairs({ 1, 2, 4, 8 }) do
            for _, name in ipairs(altar.inputs) do
                if jammed[name] and graph.has(jammed[name], layer) ~= graph.has(values[name], layer) then
                    torn = torn + layer
                    if graph.has(altars[i], layer) then altars[i] = altars[i] - layer end
                    break
                end
            end
        end
        if torn > 0 then jammed[i] = torn end
    end
    return values, altars, order, jammed, options
end

-- The room is solved when every altar is empty at once.
function graph.solved(altars)
    for _, value in ipairs(altars) do
        if value ~= 0 then return false end
    end
    return true
end

return graph
