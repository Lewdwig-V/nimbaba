-- Finds rough rooms with wheels, two screens by two, on triangles. Run it from the top folder:
--   lovec tools/wheels KIND SECONDS SEED FOLDER
-- It writes the best rooms to FOLDER/KIND_SEED_1.lua and so on, and prints what each is like.
-- KIND: together (two wheels, whose runes bring arrows), loop (a wheel that carries a loop) or shutter (one as big as the
-- room, with gaps to look through).
-- It puts pieces down at random where there is room for them, and keeps a room if only one setting opens it, every piece
-- matters, and the shortest way there is long.
local graph = assert(loadfile("graph.lua"))()
local STEP, SIX = graph.STEP, graph.ways({ reach = "six" })
local WIDE, TALL = 76, 27

local function key(x, y) return y * 100 + x end
local function pick(list) return list[math.random(#list)] end
local function back(dir) return graph.swing(dir, 4) end
local function apart(a, b) return math.sqrt(((a[1] - b[1]) * 8) ^ 2 + ((a[2] - b[2]) * 14) ^ 2) end -- in pixels

local function build(kind)
    local room = { six = true, w = WIDE, h = TALL, altars = {}, nodes = {}, shapes = {}, bridges = {}, eyes = {}, pivots = {}, wheels = {} }
    local things, names, lines, fixed = {}, 0, {}, {} -- lines: by tile and axis, where a grey arrow runs

    local function fits(pos, room_)
        local x, y = pos[1], pos[2]
        if x < 2 or x > WIDE - 3 or y < 1 or y > TALL - 2 or (x + y) % 2 == 1 then return false end
        if y > TALL - 4 and x < 22 then return false end -- the name
        for _, t in ipairs(things) do if apart(t, pos) < (room_ or 30) then return false end end
        for _, w in ipairs(room.wheels) do
            local far = apart(w.pos, pos)
            if math.abs(far - w.r * 16) < 26 or w.r < 5 and far < w.r * 16 then return false end
        end
        return not lines[key(x, y)]
    end
    local function put(pos) things[#things + 1] = pos end
    local function name()
        names = names + 1
        local n = (names - 1) % 26
        return string.char(65 + n) .. (names > 26 and math.floor((names - 1) / 26) + 1 or "")
    end
    local function rune(pos)
        local n = name()
        room.nodes[n] = pos
        put(pos)
        return n
    end
    -- Whether a grey arrow can run k steps this way, without touching anything on the way.
    local function clear(pos, dir, k)
        for i = 1, k - 1 do
            local x, y = pos[1] + STEP[dir][1] * i, pos[2] + STEP[dir][2] * i
            for _, t in ipairs(things) do if apart(t, { x, y }) < 14 then return false end end
            for _, w in ipairs(room.wheels) do
                local far = apart(w.pos, { x, y })
                if w.r < 5 and far < w.r * 16 + 14 then return false end
                for p = 1, 6 do if apart(graph.rim(w, p), { x, y }) < 20 then return false end end
            end
            if lines[key(x, y)] then return false end
        end
        return true
    end
    local function bridge(from, to, dir, k)
        local pos = room.nodes[from]
        for i = 1, k - 1 do lines[key(pos[1] + STEP[dir][1] * i, pos[2] + STEP[dir][2] * i)] = dir end
        table.insert(room.bridges, { from, to })
    end
    -- Give a rune that looks at nothing else a value, with grey arrows to others.
    local function make(n, value)
        fixed[n] = value
        for want = 0, value - 1 do
            local found
            for _ = 1, 40 do
                local dir, k, pos = pick(SIX), math.random(3, 5), room.nodes[n]
                local to = { pos[1] + STEP[dir][1] * k, pos[2] + STEP[dir][2] * k }
                if clear(pos, dir, k) then
                    for other, at in pairs(room.nodes) do
                        if fixed[other] == want and at[1] == to[1] and at[2] == to[2] then found = other end
                    end
                    if not found and fits(to) then
                        found = rune(to)
                        bridge(n, found, dir, k)
                        if not make(found, want) then return false end
                        break
                    elseif found then
                        bridge(n, found, dir, k)
                        break
                    end
                end
            end
            if not found then return false end
        end
        return true
    end

    -- The wheels.
    local function wheel(pos, r, places, arrows)
        local w = { pos = pos, r = r, runes = {} }
        for _, place in ipairs(places) do
            local n = name()
            room.nodes[n] = graph.rim(w, place)
            w.runes[#w.runes + 1] = { node = n, place = place, dirs = {} }
        end
        for _ = 1, arrows do
            local rider = pick(w.runes)
            local out = SIX[rider.place]
            local dir = graph.swing(out, pick({ 1, 1, 1, 2, 6 })) -- outwards, or nearly
            for _, d in ipairs(rider.dirs) do if d == dir then return false end end
            table.insert(rider.dirs, dir)
        end
        room.wheels[#room.wheels + 1] = w
        put(pos)
        return true
    end
    local function even(x, y) return { x + (x + y) % 2, y } end
    local function some(n)
        local all, out = { 1, 2, 3, 4, 5, 6 }, {}
        for _ = 1, n do out[#out + 1] = table.remove(all, math.random(#all)) end
        return out
    end
    local readers, eyes, targets
    if kind == "together" then
        if not wheel(even(math.random(14, 24), math.random(7, 11)), pick({ 2, 3 }), some(math.random(2, 3)), 2) then return end
        if not wheel(even(math.random(50, 60), math.random(13, 18)), pick({ 2, 3 }), some(math.random(2, 3)), 2) then return end
        readers, eyes, targets = pick({ 1, 1, 2 }), pick({ 3, 4 }), 6
    elseif kind == "loop" then
        if not wheel(even(math.random(22, 50), math.random(9, 16)), 3, { 1, 2, 4, 5 }, 0) then return end
        local r = room.wheels[1].runes
        for i = 1, 4 do table.insert(room.bridges, { r[i].node, r[i % 4 + 1].node }) end
        for i = 1, math.random(2, 3) do r[i].dirs = { SIX[r[i].place] } end
        readers, eyes, targets = pick({ 1, 2 }), 2, 6
    else
        if not wheel(even(38, 13), pick({ 9, 10 }), some(math.random(3, 4)), 2) then return end
        readers, eyes, targets = pick({ 1, 2 }), 3, 7
    end

    -- Pivots and eyes, each with a place on a wheel that it could look at.
    local heads = {}
    for i = 1, readers + eyes do
        local done
        for _ = 1, 60 do
            local w, dir, k = room.wheels[(i - 1) % #room.wheels + 1], pick(SIX), math.random(2, 7)
            local place = graph.rim(w, math.random(6))
            local pos = { place[1] - STEP[dir][1] * k, place[2] - STEP[dir][2] * k }
            local e = pick(SIX)
            local own = i > readers and pos or { pos[1] + STEP[e][1] * 2, pos[2] + STEP[e][2] * 2 }
            if e ~= dir and fits(pos) and fits(own) then
                local n
                if i > readers then
                    n = rune(own)
                    room.eyes[#room.eyes + 1] = { from = n, dir = dir }
                    e = back(dir)
                    if math.random() < 0.4 and not make(n, 1) then return end -- it sees a ring too, so it can be more
                else
                    put(pos)
                    n = rune(own)
                    room.pivots[#room.pivots + 1] = { from = n, pos = pos, dir = 0, reach = "six" }
                end
                -- Sometimes another rune looks at this one, to make the ripple longer.
                if math.random() < 0.6 then
                    for _ = 1, 30 do
                        local d, far = pick(SIX), math.random(3, 7)
                        local to = { own[1] + STEP[d][1] * far, own[2] + STEP[d][2] * far }
                        if d ~= back(e) and fits(to) and clear(own, d, far) then
                            local up = rune(to)
                            bridge(up, n, back(d), far)
                            n = up
                            break
                        end
                    end
                end
                heads[#heads + 1] = n
                done = true
                break
            end
        end
        if not done then return end
    end
    -- Altars, between one of those and a rune that never changes, or one that looks at another of those.
    local wants = {} -- by altar: a rune still to be given a value, by judge
    for i = 1, #heads do
        local done
        for _ = 1, 80 do
            local head = i <= #heads and heads[i] or nil
            local at, d = head and room.nodes[head] or even(math.random(8, 68), math.random(3, 23)), pick(SIX)
            local a = { at[1] + STEP[d][1] * 3, at[2] + STEP[d][2] * 3 }
            local b = { at[1] + STEP[d][1] * 6, at[2] + STEP[d][2] * 6 }
            if fits(a, 40) and fits(b) and clear(at, d, 3) and (head or fits(at)) then
                if not head then head = rune(at) end
                put(a)
                lines[key(a[1], a[2])] = d
                for j = 1, 2 do
                    lines[key(at[1] + STEP[d][1] * j, at[2] + STEP[d][2] * j)] = d
                    lines[key(a[1] + STEP[d][1] * j, a[2] + STEP[d][2] * j)] = d
                end
                local other = rune(b)
                table.insert(room.altars, { pos = a, inputs = { head, other } })
                for _, n in ipairs(i <= #heads and { other } or { head, other }) do
                    -- Look at a rune that can change, if one is in line.
                    local linked
                    if math.random() < 0.25 then
                        for _, to in ipairs(heads) do
                            local p, q = room.nodes[n], room.nodes[to]
                            for _, dir in ipairs(SIX) do
                                for k = 2, 14 do
                                    if not linked and to ~= n and to ~= head and p[1] + STEP[dir][1] * k == q[1] and p[2] + STEP[dir][2] * k == q[2]
                                        and clear(p, dir, k) then
                                        bridge(n, to, dir, k)
                                        linked = true
                                    end
                                end
                            end
                        end
                    end
                    if not linked then wants[i] = n end
                end
                done = true
                break
            end
        end
        if not done then return end
    end
    -- Things for the arrows on the wheels, and those through the gaps, to find.
    for _ = 1, targets do
        for _ = 1, 20 do
            local w = pick(room.wheels)
            local r = pick(w.runes)
            local turn, k, from, dir = math.random(6), math.random(2, 9), nil, nil
            if kind == "shutter" and math.random() < 0.6 or not r.dirs[1] then
                local p = pick(room.pivots)
                from, dir, k = p.pos, pick(SIX), math.random(3, 16)
            else
                from, dir = graph.rim(w, r.place + turn - 1), graph.swing(pick(r.dirs), turn)
            end
            local to = { from[1] + STEP[dir][1] * k, from[2] + STEP[dir][2] * k }
            if fits(to) then
                if not make(rune(to), math.random(0, 2)) then return end
                break
            end
        end
    end
    return room, wants, make
end

-- Arrows that move must not run over a pivot or an altar, or along a grey arrow.
local function legible(room)
    local at, along = {}, {}
    local riding = {}
    for _, w in ipairs(room.wheels) do for _, r in ipairs(w.runes) do riding[r.node] = true end end
    for n, pos in pairs(room.nodes) do if not riding[n] then at[key(pos[1], pos[2])] = "rune" end end
    for _, p in ipairs(room.pivots) do at[key(p.pos[1], p.pos[2])] = "no" end
    for _, w in ipairs(room.wheels) do at[key(w.pos[1], w.pos[2])] = "no" end -- it would seem to start there
    for _, a in ipairs(room.altars) do
        at[key(a.pos[1], a.pos[2])] = "no"
        for _, dir in ipairs(SIX) do -- its corners stick out
            local k = key(a.pos[1] + STEP[dir][1], a.pos[2] + STEP[dir][2])
            at[k] = at[k] or "no"
        end
    end
    local function mark(a, b)
        for _, dir in ipairs(SIX) do
            for k = 1, 40 do
                if a[1] + STEP[dir][1] * k == b[1] and a[2] + STEP[dir][2] * k == b[2] then
                    for j = 1, k do along[key(a[1] + STEP[dir][1] * j, a[2] + STEP[dir][2] * j)] = dir end
                end
            end
        end
    end
    for _, b in ipairs(room.bridges) do if not riding[b[1]] then mark(room.nodes[b[1]], room.nodes[b[2]]) end end
    for _, a in ipairs(room.altars) do for _, n in ipairs(a.inputs) do mark(room.nodes[n], a.pos) end end
    local function check(from, dir)
        local x, y, over = from[1], from[2], false
        while x >= 0 and x < WIDE and y >= 0 and y < TALL do
            x, y = x + STEP[dir][1], y + STEP[dir][2]
            local here, line = at[key(x, y)], along[key(x, y)]
            if here == "rune" then return not over end
            if here or line and (line == dir or line == back(dir)) then over = true end
        end
        return true
    end
    for _, p in ipairs(room.pivots) do
        local own = room.nodes[p.from]
        for _, dir in ipairs(SIX) do
            local home = p.pos[1] + STEP[dir][1] * 2 == own[1] and p.pos[2] + STEP[dir][2] * 2 == own[2]
            if not home and not check(p.pos, dir) then return false end
        end
    end
    for _, e in ipairs(room.eyes) do if not check(room.nodes[e.from], e.dir) then return false end end
    for _, w in ipairs(room.wheels) do
        for _, r in ipairs(w.runes) do
            for _, dir in ipairs(r.dirs) do
                for turn = 1, 6 do
                    if not check(graph.rim(w, r.place + turn - 1), graph.swing(dir, turn)) then return false end
                end
            end
        end
    end
    return true
end

-- What each rune looks at, fast. s: the ways of the pivots, then the turns of the wheels.
local function looker(room)
    local np, own, still, moving, base = #room.pivots, {}, {}, {}, {}
    local riding = {}
    for i, w in ipairs(room.wheels) do
        moving[i] = {}
        for turn = 1, 6 do
            moving[i][turn] = {}
            for _, r in ipairs(w.runes) do
                local p = graph.rim(w, r.place + turn - 1)
                moving[i][turn][key(p[1], p[2])] = r.node
                riding[r.node] = true
            end
        end
    end
    for n, p in pairs(room.nodes) do
        if not riding[n] then still[key(p[1], p[2])] = n end
        base[n] = {}
    end
    for _, b in ipairs(room.bridges) do table.insert(base[b[1]], b[2]) end
    local function beam(s, x, y, dir)
        local dx, dy = STEP[dir][1], STEP[dir][2]
        while x >= 0 and x < WIDE and y >= 0 and y < TALL do
            x, y = x + dx, y + dy
            local k = key(x, y)
            if still[k] then return still[k] end
            for i = 1, #moving do
                local n = moving[i][s[np + i]][k]
                if n then return n end
            end
        end
    end
    return function(s)
        local options = {}
        for n, list in pairs(base) do options[n] = { unpack(list) } end
        for i, p in ipairs(room.pivots) do
            table.insert(options[p.from], (beam(s, p.pos[1], p.pos[2], s[i])))
        end
        for _, e in ipairs(room.eyes) do
            table.insert(options[e.from], (beam(s, room.nodes[e.from][1], room.nodes[e.from][2], e.dir)))
        end
        for i, w in ipairs(room.wheels) do
            for _, r in ipairs(w.runes) do
                for _, dir in ipairs(r.dirs) do
                    local p = graph.rim(w, r.place + s[np + i] - 1)
                    table.insert(options[r.node], (beam(s, p[1], p[2], graph.swing(dir, s[np + i]))))
                end
            end
        end
        return options
    end, beam
end

local function mex(seen)
    local m = 0
    while seen[m] do m = m + 1 end
    return m
end

-- Every rune's value, or nil if there is a loop.
local function settle(options)
    local values, open = {}, {}
    local function visit(n)
        if values[n] then return values[n] end
        if open[n] then return end
        open[n] = true
        local seen = {}
        for _, o in ipairs(options[n]) do
            local v = visit(o)
            if not v then return end
            seen[v] = true
        end
        values[n] = mex(seen)
        return values[n]
    end
    for n in pairs(options) do if not visit(n) then return end end
    return values
end

-- The ways each pivot can go, round from the first.
local function rounds(room, beam)
    local all = {}
    for i, p in ipairs(room.pivots) do
        all[i] = {}
        local own = room.nodes[p.from]
        for _, dir in ipairs(SIX) do
            if not (p.pos[1] + STEP[dir][1] * 2 == own[1] and p.pos[2] + STEP[dir][2] * 2 == own[2]) then table.insert(all[i], dir) end
        end
    end
    for _ in ipairs(room.wheels) do all[#all + 1] = { 1, 2, 3, 4, 5, 6 } end
    return all
end

-- Leave out the runes that nothing ever looks at, in any of these settings.
local function prune(room, settings)
    local look, sees, kept = looker(room), {}, {}
    for _, s in ipairs(settings) do
        for n, list in pairs(look(s)) do
            sees[n] = sees[n] or {}
            for _, o in ipairs(list) do sees[n][o] = true end
        end
    end
    local function keep(n)
        if kept[n] then return end
        kept[n] = true
        for o in pairs(sees[n]) do keep(o) end
    end
    for _, a in ipairs(room.altars) do for _, n in ipairs(a.inputs) do keep(n) end end
    for _, w in ipairs(room.wheels) do for _, r in ipairs(w.runes) do keep(r.node) end end
    for n in pairs(room.nodes) do if not kept[n] then room.nodes[n] = nil end end
    for i = #room.bridges, 1, -1 do if not kept[room.bridges[i][1]] then table.remove(room.bridges, i) end end
end

-- Without loops: the one setting that opens it, and how much each altar relies on.
local judge
function judge(room, wants, make)
    local look, beam = looker(room)
    local ways = rounds(room, beam)
    local boards, most = 0, 0
    local sums, same = {}, {}
    local function try(i, s)
        if i > #ways then
            boards = boards + 1
            local options = look(s)
            local values = settle(options)
            if not values then return false end
            for _, v in pairs(values) do most = math.max(most, v) end
            local id, bits = table.concat(s, ","), {}
            for a, altar in ipairs(room.altars) do bits[a] = graph.xor(values[altar.inputs[1]], values[altar.inputs[2]]) end
            sums[id] = bits
            -- What no other setting shows can be what opens the altars.
            local face = table.concat(bits, ",")
            same[face] = same[face] == nil and { unpack(s) } or false
            return true
        end
        for _, way in ipairs(ways[i]) do
            s[i] = way
            if not try(i + 1, s) then return false end
        end
        return true
    end
    if not try(1, {}) or most > 3 then return end
    local faces = {}
    for face, s in pairs(same) do
        local good = s
        local a = 0
        for v in face:gmatch("%d+") do
            a = a + 1
            good = good and (wants[a] and tonumber(v) < 3 or v == "0") and s
        end
        if good then faces[#faces + 1] = face end
    end
    if not faces[1] then return end
    table.sort(faces)
    local face, a = pick(faces), 0
    local solution = same[face]
    for v in face:gmatch("%d+") do
        a = a + 1
        if wants[a] and not make(wants[a], tonumber(v)) then return end
    end
    if not legible(room) then return end
    -- What that added can be in the way of an arrow, so judge the whole room again.
    if next(wants) then return judge(room, {}) end
    -- How many altars each piece can change.
    local reach = 0
    for i = 1, #ways do
        local touches = {}
        for id, bits in pairs(sums) do
            local s = {}
            for v in id:gmatch("%d+") do s[#s + 1] = tonumber(v) end
            if s[i] == ways[i][1] then
                for _, way in ipairs(ways[i]) do
                    s[i] = way
                    for a, b in ipairs(sums[table.concat(s, ",")]) do if b ~= bits[a] then touches[a] = true end end
                end
            end
        end
        local n = 0
        for _ in pairs(touches) do n = n + 1 end
        if n == 0 then return end
        reach = reach + n
    end
    local settings = {}
    for id in pairs(sums) do
        local s = {}
        for v in id:gmatch("%d+") do s[#s + 1] = tonumber(v) end
        settings[#settings + 1] = s
    end
    prune(room, settings)
    return solution, boards, reach, ways
end

-- With loops: every order of turns, as in the test.
local explore
function explore(room, s, wants, make)
    local look = looker(room)
    -- The loop starts one way round, and everything else as it would be without it.
    local cut, r = look(s), room.wheels[1].runes
    for _, rider in ipairs(r) do cut[rider.node] = {} end
    local shapes = settle(cut)
    if not shapes then return end
    for i = 1, 4 do shapes[r[i].node] = i % 2 end
    local np, all = #room.pivots, {}
    for n in pairs(room.nodes) do all[#all + 1] = n end
    table.sort(all)
    local function run(options, values)
        local now, front, count = {}, all, 0
        for n, v in pairs(values) do now[n] = v end
        while true do
            local changes = graph.step(options, now, front)
            if not changes[1] then return now end
            for _, c in ipairs(changes) do
                if c[2] > 3 then return nil, true end
                now[c[1]] = c[2]
            end
            front = graph.lookers(options, changes)
            count = count + 1
            if count > 40 then return end
        end
    end
    local values = run(look(s), shapes)
    if not values then return end
    local found, met, endless = {}, {}, 0
    local function add(d, v, n)
        local full = { table.concat(d, ","), ":" }
        for _, name in ipairs(all) do full[#full + 1] = v[name] end
        full = table.concat(full)
        if not met[full] then
            met[full] = true
            found[#found + 1] = { d, v, n }
        end
    end
    add(s, values, 0)
    local at, ways = 1, rounds(room)
    while found[at] do
        local d, v, n = unpack(found[at])
        for i = 1, #d do
            for step = -1, 1, 2 do
                local e, k = { unpack(d) }, 1
                for j, way in ipairs(ways[i]) do if way == d[i] then k = j end end
                e[i] = ways[i][(k - 1 + step) % #ways[i] + 1]
                local after, big = run(look(e), v)
                if big then return end
                if after then add(e, after, n + 1) else endless = endless + 1 end
            end
        end
        at = at + 1
        if at > 3000 then return end
    end
    -- The altars ask for what only one setting shows, and only when the loop remembers the right thing there.
    local same, twice = {}, {}
    for _, f in ipairs(found) do
        local face, id = {}, table.concat(f[1], ",")
        for a, altar in ipairs(room.altars) do face[a] = graph.xor(f[2][altar.inputs[1]], f[2][altar.inputs[2]]) end
        face = table.concat(face, ",")
        if same[face] == nil then same[face] = { id = id, turns = f[3], n = 1 }
        elseif same[face] and same[face].id ~= id then same[face] = false
        elseif same[face] then same[face].n = same[face].n + 1 end
        twice[id] = (twice[id] or 0) + 1
    end
    local best, bestFace
    for face, f in pairs(same) do
        local a, good = 0, f and twice[f.id] > f.n
        for v in face:gmatch("%d+") do
            a = a + 1
            good = good and (wants[a] and tonumber(v) < 3 or v == "0")
        end
        if good and (not best or f.turns > best.turns or f.turns == best.turns and face < bestFace) then best, bestFace = f, face end
    end
    if not best or best.turns < 4 then return end
    local a = 0
    for v in bestFace:gmatch("%d+") do
        a = a + 1
        if wants[a] and not make(wants[a], tonumber(v)) then return end
    end
    if not legible(room) then return end
    -- What that added can be in the way of an arrow, so judge the whole room again.
    if next(wants) then return explore(room, s, {}) end
    local settings = {}
    for i, f in ipairs(found) do settings[i] = f[1] end
    prune(room, settings)
    return best.id, best.turns, #found, endless, values
end

-- Write the wheels as they stand, so that the room starts there.
local function begin(room, s)
    for i, p in ipairs(room.pivots) do p.dir = s[i] end
    for i, w in ipairs(room.wheels) do
        local turn = s[#room.pivots + i]
        for _, r in ipairs(w.runes) do
            r.place = (r.place + turn - 2) % 6 + 1
            room.nodes[r.node] = graph.rim(w, r.place)
            for k, dir in ipairs(r.dirs) do r.dirs[k] = graph.swing(dir, turn) end
        end
    end
end

local function write(room, file, note)
    local out = { "-- " .. note, "return {", '    name = "Rough",', "    six = true, w = " .. WIDE .. ", h = " .. TALL .. ",", "    altars = {" }
    local function add(...) out[#out + 1] = (...):format(select(2, ...)) end
    for _, a in ipairs(room.altars) do add('        { pos = { %d, %d }, inputs = { "%s" } },', a.pos[1], a.pos[2], table.concat(a.inputs, '", "')) end
    add("    },") add("    nodes = {")
    local all, riding = {}, {}
    for _, w in ipairs(room.wheels) do for _, r in ipairs(w.runes) do riding[r.node] = true end end
    for n in pairs(room.nodes) do all[#all + 1] = n end
    table.sort(all, function(a, b) return #a == #b and a < b or #a < #b end)
    for _, n in ipairs(all) do add("        %s = { %d, %d },%s", n, room.nodes[n][1], room.nodes[n][2], riding[n] and " -- rides" or "") end
    add("    },")
    local shapes = {}
    for _, n in ipairs(all) do if room.shapes[n] then shapes[#shapes + 1] = n .. " = " .. room.shapes[n] end end
    add("    shapes = {%s},", shapes[1] and " " .. table.concat(shapes, ", ") .. " " or "")
    add("    bridges = {")
    for _, b in ipairs(room.bridges) do add('        { "%s", "%s" },', b[1], b[2]) end
    add("    },") add("    eyes = {")
    for _, e in ipairs(room.eyes) do add('        { from = "%s", dir = %d },', e.from, e.dir) end
    add("    },") add("    pivots = {")
    for _, p in ipairs(room.pivots) do add('        { from = "%s", pos = { %d, %d }, dir = %d, reach = "six" },', p.from, p.pos[1], p.pos[2], p.dir) end
    add("    },") add("    wheels = {")
    for _, w in ipairs(room.wheels) do
        add("        { pos = { %d, %d }, r = %d, runes = {", w.pos[1], w.pos[2], w.r)
        for _, r in ipairs(w.runes) do
            add('            { node = "%s", place = %d%s },', r.node, r.place, r.dirs[1] and ", dirs = { " .. table.concat(r.dirs, ", ") .. " }" or "")
        end
        add("        } },")
    end
    add("    },") add("}")
    local f = assert(io.open(file, "w"))
    f:write(table.concat(out, "\n") .. "\n")
    f:close()
end

-- Pieces on all four screens, and altars on two at least.
local function spread(room)
    local pages, holy = {}, {}
    local function page(pos) return math.floor(pos[1] / 38) + 2 * math.floor(pos[2] / 13.7) end
    for _, pos in pairs(room.nodes) do pages[page(pos)] = (pages[page(pos)] or 0) + 1 end
    for _, a in ipairs(room.altars) do holy[page(a.pos)] = true end
    for p = 0, 3 do if (pages[p] or 0) < 3 then return false end end
    local n = 0
    for _ in pairs(holy) do n = n + 1 end
    return n > 1
end

function love.load(args)
    local kind, seconds, seed, folder = args[1], tonumber(args[2]), tonumber(args[3]), args[4]
    math.randomseed(seed)
    local start, tried, sound, best = os.time(), 0, 0, {}
    while os.time() - start < seconds do
        local room, wants, make = build(kind)
        tried = tried + 1
        if room and spread(room) and legible(room) then
            sound = sound + 1
            local score, note, s
            if kind == "loop" then
                -- The loop can start either way round, and the pivots anywhere.
                local ways = rounds(room)
                s = {}
                for i, w in ipairs(ways) do s[i] = pick(w) end
                local r, solution, turns, boards, endless, values = room.wheels[1].runes, explore(room, s, wants, make)
                if solution then
                    score = turns * 10 - (endless > 0 and 15 or 0)
                    note = ("solution %s from %s, turns %d, boards %d, endless %d"):format(solution, table.concat(s, ","), turns, boards, endless)
                    for i = 1, 4 do room.shapes[r[i].node] = values[r[i].node] end
                end
            else
                local solution, boards, reach, ways = judge(room, wants, make)
                if solution then
                    -- Start as far away as there is, by the shorter way round.
                    s = {}
                    local turns = 0
                    for i, list in ipairs(ways) do
                        local k
                        for j, way in ipairs(list) do if way == solution[i] then k = j end end
                        local far = math.random(1, math.floor(#list / 2))
                        s[i], turns = list[(k - 1 + far * pick({ 1, -1 })) % #list + 1], turns + far
                    end
                    score = reach * 10 / #ways * 3 + turns
                    note = ("solution %s from %s, turns %d, boards %d, reach %d"):format(table.concat(solution, ","), table.concat(s, ","), turns, boards, reach)
                end
            end
            if score and spread(room) then
                begin(room, s)
                best[#best + 1] = { score, room, note }
                table.sort(best, function(a, b) return a[1] > b[1] end)
                best[7] = nil
            end
        end
    end
    print(kind, seed, "tried", tried, "legible", sound, "kept", #best)
    for i, b in ipairs(best) do
        local file = ("%s/%s_%d_%d.lua"):format(folder, kind, seed, i)
        write(b[2], file, b[3])
        print(file, math.floor(b[1]), b[3])
    end
    love.event.quit()
end
function love.errorhandler(m) print(debug.traceback(m)) return function() return 1 end end
