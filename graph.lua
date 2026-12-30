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

-- Returns every node's value, the altar's nim-sum, and node names ordered sinks first.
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

    local altar = 0
    for _, name in ipairs(level.inputs) do altar = graph.xor(altar, values[name]) end
    return values, altar, order
end

return graph
