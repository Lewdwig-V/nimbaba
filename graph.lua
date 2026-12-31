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

-- Returns every node's value, each altar's nim-sum, and node names ordered sinks first.
function graph.evaluate(level, dirs)
    local options, values, order, visiting = {}, {}, {}, {}
    for name in pairs(level.nodes) do options[name] = {} end
    for _, b in ipairs(level.bridges) do table.insert(options[b[1]], b[2]) end
    for i, p in ipairs(level.pivots) do
        local o = options[p.from]
        o[#o + 1] = graph.target(level, i, dirs[i]) -- nil when the beam hits nothing
    end

    local function visit(name)
        if values[name] then return values[name] end
        -- shortcut: loops are an error, upgrade when the loopy-bridge world is built
        assert(not visiting[name], "loop through node " .. name)
        visiting[name] = true
        local seen, mex = {}, 0
        for _, option in ipairs(options[name]) do seen[visit(option)] = true end
        while seen[mex] do mex = mex + 1 end
        values[name] = mex
        table.insert(order, name)
        return mex
    end
    for name in pairs(level.nodes) do visit(name) end

    local altars = {}
    for i, altar in ipairs(level.altars) do
        altars[i] = 0
        for _, name in ipairs(altar.inputs) do altars[i] = graph.xor(altars[i], values[name]) end
    end
    return values, altars, order
end

-- The room is solved when every altar is empty at once.
function graph.solved(altars)
    for _, value in ipairs(altars) do
        if value ~= 0 then return false end
    end
    return true
end

return graph
