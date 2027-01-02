local graph = require("graph")
local rooms = require("levels")
local save = require("save")
local sound = require("sound")
local touch = require("touch")

local OVERWORLD = require("levels.overworld")
local SWITCHBOARD = require("levels.switchboard") -- its functions go in it too: a file can only have 200 locals
local WORLDS = {
    { rooms = rooms, file = "save" },
    { rooms = require("levels.second"), file = "second" },
    { rooms = require("levels.third"), file = "third" },
    { rooms = require("levels.fourth"), file = "fourth" },
    { rooms = require("levels.fifth"), file = "fifth" },
}

local W, H = 320, 200
local TILE -- pixels, set by each room. touch.tall is how tall one is, which differs with triangles
local TICK, FLASH = 0.2, 0.5
-- Win sequence, in seconds after the altar empties: runes cancel, door and pulse, iris, next room. It waits at the iris
-- until the player leaves by the altar. Until then the room can still be played, and a change shuts the door again.
local PULSE, IRIS, NEXT, IRIS_TIME = 0.5, 1.7, 2.6, 0.6

local CONTROLS_Y = 178
local CONTROLS_TIME = 11 -- how long the controls show in the first world's first room, and nowhere else
local HELP_TIME = 5      -- and when a key that does nothing is pressed
local TITLE = 1.4 -- the room's name shows on black this long, then the iris opens
local LOGO = 2.6  -- the game's name shows first, when the game starts or starts over
local RESET_TIME = 5 -- how long to hold Esc to erase the save and start again
local BUMP = 0.3 -- how far a bead gets towards what is in its way, in stops: enough to shove it
local ROOM = 21 -- how far apart beads like to be, in pixels: a little more than they are wide
local TAP, SLIP = 0.4, 10 -- a touch that lasts longer, or moves further, only points
local MAX_ZOOM = 4
local SWING, OFFBEAT = 0.8, 0.5 -- a solved room's pair of beats, in seconds, and when the second falls

local WHITE = { 1, 1, 1 }
local DIM = { 0.33, 0.35, 0.45 }
local ORANGE = { 1, 0.55, 0.15 }
local GOLD = { 0.95, 0.8, 0.35 }
local KEYCAP = { 0.6, 0.62, 0.7 }
local LAYER_COLOR = { [1] = { 1, 0.9, 0.3 }, [2] = { 1, 0.35, 0.6 }, [4] = { 0.3, 0.85, 1 }, [8] = { 0.5, 1, 0.45 } }
-- Each world has a look, made only of what has no meaning: the dark, the shade of grey, the sign, and the marks on the
-- floor, as x, y from each tile's center. Everything else looks the same everywhere.
local LOOK = {
    { dark = { 0, 0, 0 }, grey = DIM, sign = KEYCAP, paint = { 0.2, 0.21, 0.31 }, floor = { 0.13, 0.13, 0.19 }, marks = { 0, 0 } },
    {
        dark = { 0, 0.05, 0.075 }, grey = { 0.25, 0.4, 0.47 }, sign = { 0.48, 0.68, 0.72 }, paint = { 0.11, 0.27, 0.33 },
        floor = { 0.07, 0.21, 0.26 }, marks = { -2, 0, -1, -1, 0, 0, 1, 1, 2, 0 }, -- a ripple
    },
    {
        dark = { 0.05, 0.02, 0.085 }, grey = { 0.38, 0.32, 0.5 }, sign = { 0.66, 0.58, 0.78 }, paint = { 0.23, 0.16, 0.34 },
        floor = { 0.19, 0.12, 0.29 }, marks = { -1, 1, 0, 0, 1, -1 }, -- a tick
    },
    {
        dark = { 0.015, 0.085, 0.035 }, grey = { 0.31, 0.42, 0.3 }, sign = { 0.55, 0.7, 0.5 }, paint = { 0.15, 0.29, 0.15 },
        floor = { 0.1, 0.235, 0.11 }, marks = { 0, 0, -2, 0, 2, 0, 0, -2, 0, 2, -1, -1, 1, 1, 1, -1, -1, 1 }, -- a star
    },
    {
        dark = { 0.11, 0.062, 0.015 }, grey = { 0.45, 0.39, 0.31 }, sign = { 0.76, 0.64, 0.46 }, paint = { 0.34, 0.24, 0.12 },
        floor = { 0.29, 0.2, 0.1 }, marks = { 0, 0, -2, 0, 2, 0, -1, -2, 1, -2, -1, 2, 1, 2 }, -- a wheel
    },
    -- The secret rooms, which have cracks and teeth instead of marks.
    secret = {
        dark = { 0.075, 0, 0.015 }, grey = { 0.49, 0.32, 0.32 }, sign = { 0.9, 0.58, 0.5 }, paint = { 0.35, 0.1, 0.11 },
        floor = { 0.27, 0.045, 0.06 }, teeth = { 0.42, 0.09, 0.1 },
    },
}

local canvas, time, frame = nil, 0, 0
local dirs, history, future = {}, {}, {} -- history: boards to undo to; future: to redo to
local world = 1        -- which of WORLDS the rooms belong to; in the overworld, the one the player came from
local kept = {}        -- by world: the board, history, future and number of the room the player left, to go back to
local places = {}      -- by world: the number of the room that the overworld's altar leads to
local leaving          -- the world whose altar the player is going through
local live             -- the runes in this room that can ever change
local look = LOOK[1]   -- the one this room has
local teeth            -- in a secret room
local roomIndex, level, OX, OY, cursor
local shown = {}       -- runes on screen, which lag behind the real values during a ripple; altars are 1, 2...
local ajar = {}        -- how far each emptied altar has opened while others still hold runes, 0 to 1
local flash = {}       -- name -> { t = seconds left, bits = layers drawn white }
local queue, wait, hop = {}, 0, 0 -- queue: the steps to come, each a change; hop: steps so far in this ripple
local stepped = {}     -- name -> the step of this ripple in which it changed
-- In a room with loops, a ripple waits, and the player steps it forward and back in time. Undo is something else: it
-- takes back a whole turn.
local coming = {}      -- the runes that change next, and what to
local cause = {}       -- why: the runes that changed in the step before, or the pivot that turned
local earlier          -- the board one step back in time, nil where the turn was made
local phase, flow = 0, 0 -- how far the next step's pulses have come, 0 to 1, and which way they move: 1, -1, or 0 to wait
local strain = 0       -- how long they have waited, in seconds
-- In a room with `knock`, the runes only answer when the player knocks on an altar, and every knock is counted. All in
-- one table, because this file has nearly as many locals as Lua allows.
-- count: knocks so far. dirs: the arrows as they were at the last one. opened: the door has opened, and from then on the
-- room plays like any other.
local knock = { count = 0, dirs = {}, opened = false }
local home             -- the board this room starts with
local hover            -- the tile under the mouse pointer, as "x,y"
local focus            -- the tile last pointed at, by mouse or cursor; its arrows are lit
local entered = 0      -- seconds since the room opened, below 0 while the game's name shows
local finished         -- the name of the first world's last room, or of the secret one, once beaten
local beaten = {}      -- by later world: the names of its last room and secret ones that have been beaten, with commas
local unlocked = {}    -- by later world: the names of the secret rooms that K leads to, with commas
local keyed            -- when this room got its K, if it just did
local saving = true    -- off while trying out one room
local helpUntil = 0 -- when the controls slide away
local holding = false  -- Esc was pressed on its own, and nothing else has been pressed since
local escHeld = 0      -- seconds Esc has been held
local won              -- seconds since the altar emptied, nil until then; stays at IRIS until the player leaves
local hops = {}        -- which beats have a rune to hop on them, 0 and 1
local rest, beat = 0, 0 -- seconds since a solved room came to rest, and the beats its runes have hopped to
local pulse = 0        -- bridges nearer the altar than this are lit white
local touching = false -- on a touch screen: a tap turns one way at a time, and there is no controls box
local fill = false     -- use all the space, in place of scaling by whole numbers
local turn = 1         -- which way a tap turns, 1 clockwise or -1
local zoom, panX, panY = 1, 0, 0 -- pan is in window units
local pressed = {}     -- finger, or "mouse" -> the name of the button it is on
local dragging = false -- the mouse is moving a zoomed room about
local fingers = {}     -- the fingers on the room, in the order they landed: { id, x, y }
local beads = {}        -- by slider: where its bead is drawn, in stops from the first, while it catches up with the real one
local carry            -- the bead being dragged: { slider, id of the finger or "mouse", and more: see grab }
local wheel = {}       -- what turns wheels, and by wheel: how far round it is drawn while it catches up with the real one
local tap              -- the touch that will turn a pivot if it ends soon and in place: { x, y, time, id }

local function zoomOut()
    zoom, panX, panY = 1, 0, 0
end

-- A room bigger than the screen is seen in part. touch.at is where its corner is, in pixels, and touch.goal where that is
-- gliding to, if it is. These go in `touch` because this file has nearly as many locals as Lua allows.
touch.at, touch.dx, touch.dy = { 0, 0 }, 0, 0

function touch.big() return level.w * TILE > W or level.h * touch.tall > H end

-- The nearest the corner can be to x, y without showing what is beyond the room. Rooms that fit stay in the middle.
function touch.clamp(x, y)
    local function axis(at, size, span, edge)
        if size <= span then return (span - size) / 2 end
        return math.max(span - edge - size, math.min(edge, at))
    end
    return { axis(x, level.w * TILE, W, 8), axis(y, level.h * touch.tall, H, 4) }
end

-- A ripple can run off the screen in several directions at once. So while one does, the view draws back until the whole room
-- is in sight. It also does when the player zooms out (touch.wide). touch.out is how far back it is, from 0 to 1, where it
-- shows twice as much each way, or three times in a room that needs it, as the overworld does with World 5.
-- shortcut: three screens each way is the most, upgrade if a room is ever bigger
touch.out, touch.pull, touch.pulled = 0, 1, 0

function touch.most() return (level.w * TILE > 2 * W or level.h * touch.tall > 2 * H) and 3 or 2 end

-- How many screens the view shows each way.
function touch.shows() return 1 + touch.out * (touch.most() - 1) end

function touch.place(at)
    touch.at = at
    OX = math.floor(at[1] + touch.out * ((touch.most() * W - level.w * TILE) / 2 - at[1]))
    OY = math.floor(at[2] + touch.out * ((touch.most() * H - level.h * touch.tall) / 2 - at[2]))
end

-- Whether a tile is off the screen, when the view isn't drawn back.
function touch.hides(pos)
    local x, y = touch.at[1] + (pos[1] + 0.5) * TILE, touch.at[2] + (pos[2] + 0.5) * touch.tall
    return x < 0 or x >= W or y < 0 or y >= H
end

-- Glide to the whole screen that a tile is on.
function touch.page(pos)
    touch.goal = touch.clamp(8 - math.floor(pos[1] * TILE / 304) * 304, 4 - math.floor(pos[2] * touch.tall / 192) * 192)
end

-- Glide no further than it takes to keep a tile away from the edges.
function touch.keep(pos)
    if not touch.big() then return end
    local from, x, y = touch.goal or touch.at, (pos[1] + 0.5) * TILE, (pos[2] + 0.5) * touch.tall
    touch.goal = touch.clamp(math.max(80 - x, math.min(W - 80 - x, from[1])), math.max(44 - y, math.min(H - 44 - y, from[2])))
end

local function residue()
    local values = {}
    for i in ipairs(level.altars) do values[i] = shown[i] end
    sound.residue(values)
end

-- Whether the player controls time here. The overworld has a loop too, but nothing to turn.
local function stepping()
    return level.shapes and (level.pivots[1] or level.wheels)
end

-- Whether the runes wait for a knock here, and whether arrows have moved since the last one.
function knock.on()
    return level.knock and not knock.opened
end
function knock.waiting()
    if not knock.on() then return false end
    for i in ipairs(dirs) do if dirs[i] ~= knock.dirs[i] then return true end end
    return false
end

function knock.open()
    knock.opened = true
    print(("%s: %d"):format(level.name, knock.count)) -- for whoever is running the test: the scratches stop at five
end

-- Everything that undo has to bring back. Only a room with loops needs the shapes: anywhere else the arrows decide them.
local function board()
    local now = {}
    for name, value in pairs(shown) do now[name] = value end
    if level.shapes then
        for _, change in ipairs(queue) do now[change[1]] = change[2] end -- the altar was about to answer
    end
    return { dirs = { unpack(dirs) }, shown = now, coming = coming, cause = cause, earlier = earlier }
end

-- Queue every rune that is out of date, sinks first, so the change runs up the graph.
local function ripple()
    local values, altars, order = graph.evaluate(level, dirs)
    queue, wait, hop, stepped = {}, TICK, 0, {}
    for _, name in ipairs(order) do
        if shown[name] ~= values[name] then table.insert(queue, { name, values[name] }) end
    end
    for i, value in ipairs(altars) do
        if shown[i] ~= value then table.insert(queue, { i, value }) end
    end
end

-- Take the next step of a ripple that waits. After the last one, the altars answer.
local function advance()
    local options = graph.look(level, dirs)
    earlier, cause, flash = board(), {}, {} -- only the newest step is white
    phase, flow, strain = 0, 0, 0
    for _, change in ipairs(coming) do
        local name, value = unpack(change)
        flash[name] = { t = FLASH, bits = graph.xor(shown[name], value) }
        shown[name], cause[name] = value, true
    end
    coming = graph.step(options, shown, graph.lookers(options, coming))
    sound.play("tick")
    if coming[1] then return end
    queue, wait, hop, stepped = {}, TICK, 0, {}
    for i in ipairs(level.altars) do
        local value = graph.altar(level, i, shown)
        if shown[i] ~= value then table.insert(queue, { i, value }) end
    end
end

local function restore(b)
    local before = dirs
    dirs = { unpack(b.dirs) }
    if knock.on() then return end
    if not level.shapes then return ripple() end
    graph.place(level, dirs)
    flash = {}
    -- Everything comes back at once, so show which arrow was turned.
    for i in ipairs(dirs) do if dirs[i] ~= before[i] then flash["pivot" .. i] = { t = FLASH } end end
    for name, value in pairs(b.shown) do
        if shown[name] ~= value then
            -- Only what is there now, and briefly: players go back and forth to compare.
            flash[name] = { t = FLASH / 2, bits = value, new = true }
            shown[name] = value
        end
    end
    queue, coming, cause, earlier = {}, b.coming, b.cause, b.earlier
    phase, flow, strain = 0, 0, 0
    residue()
end

-- Whether a rune or altar is changing, or about to, because of one that changed earlier in this ripple.
local function answers(name, source)
    local at = flash[name] and flash[name].t > 0 and stepped[name]
    if queue[1] and queue[1][1] == name then at = hop end
    return at and stepped[source] and stepped[source] < at
end

-- Whether time can move to this step, forward or back. While one is still playing, presses are dropped and not kept
-- for later, or holding a key would run them together.
local function canStep(to)
    return to and flow == 0 and not queue[1]
end

-- Whether this is a secret room. They are outside the order.
local function secret()
    return level ~= rooms[roomIndex] and level ~= OVERWORLD and level ~= SWITCHBOARD
end

local function named(list, room)
    return list and ("," .. list .. ","):find("," .. room.name .. ",", 1, true) ~= nil
end

local function hasBeaten(room)
    return named(beaten[world], room)
end

-- Whether K leads to this secret room. Older saves only have the ones that were beaten.
local function hasUnlocked(room)
    return named(unlocked[world], room) or hasBeaten(room)
end

-- How often this ripple has come back to the very board it shows now.
local function laps()
    local count, b = 0, earlier
    while b do
        local same = #b.coming == #coming
        for name in pairs(level.nodes) do same = same and b.shown[name] == shown[name] end
        if same then count = count + 1 end
        b = b.earlier
    end
    return count
end

-- Whether a rune that slides stands on this painted altar, and is the rune in it.
local function stands(spot)
    for _, s in ipairs(level.sliders) do
        local pos = level.nodes[s.node]
        if pos[1] == spot.at[1] and pos[2] == spot.at[2] and shown[s.node] == spot.rune then return true end
    end
end

-- The secret room that this room's painting is about, while everything is as it shows.
local function hidden()
    local paint = level.paint
    if not paint or not rooms.secrets or queue[1] then return end
    if paint.laps then return coming[1] and laps() >= paint.laps and rooms.secrets[paint.way] or nil end
    if coming[1] then return end
    for _, spot in ipairs(paint.floor or {}) do if carry or not stands(spot) then return end end
    for i, value in ipairs(paint.runes or {}) do if shown[i] ~= value then return end end
    return rooms.secrets[paint.way]
end

local function changing(name)
    for _, change in ipairs(coming) do if change[1] == name then return true end end
end

-- The altar of the world that the player came from.
function OVERWORLD.home()
    for _, altar in ipairs(level == OVERWORLD and level.altars or {}) do if altar.world == world then return altar end end
end

-- room: opened instead of room i, which stays the one to go back to.
-- resume: go back to the room as it was left.
local function enterRoom(i, room, resume)
    roomIndex, level = i, room or rooms[i]
    -- Rooms given on the command line are in no world, so the look of World 4, and of World 5, goes by their shape.
    look = LOOK[level == OVERWORLD and 1 or secret() and "secret" or level.six and 5 or (level.w > 19 or level.h > 12) and 4 or world]
    teeth = nil
    TILE = level.six and 8 or level.tile or 24
    touch.tall = level.six and 14 or TILE -- as near as pixels get to triangles with equal sides
    dirs, history, future, flash, queue = graph.start(level), {}, {}, {}, {}
    graph.place(level, dirs)
    local first = level.sliders and level.nodes[level.sliders[1].node] or level.wheels and level.wheels[1].pos
    cursor = { unpack(first or (level.pivots[1] or OVERWORLD.home() or level.altars[1]).pos) }
    touch.page(cursor)
    -- All of a wheel, where there is one.
    if level.wheels then touch.goal = touch.clamp(W / 2 - (cursor[1] + 0.5) * TILE, H / 2 - (cursor[2] + 0.5) * touch.tall) end
    touch.place(touch.goal)
    touch.goal, touch.click, touch.out, touch.back, touch.stay, touch.close, touch.wide, touch.lore = nil, nil, 0, 0, nil, nil, nil, nil
    touch.place(touch.at)
    entered, won, hover, focus = level.name and not resume and 0 or TITLE, nil, nil, nil
    coming, cause, earlier = {}, {}, nil
    phase, flow, strain = 0, 0, 0
    keyed = nil
    beads, carry = {}, nil
    for i in ipairs(level.wheels or {}) do wheel[i] = 1 end
    zoomOut()
    knock.count, knock.dirs, knock.opened = 0, { unpack(dirs) }, false -- shortcut: lost on leaving, upgrade when the day's knocks are saved
    live = graph.live(level)
    hops = {}
    for name in pairs(live) do
        local pos = level.nodes[name]
        hops[(pos[1] + pos[2]) % 2] = true
    end
    local function show()
        local values, altars = graph.evaluate(level, dirs)
        shown, ajar = values, {}
        for i, value in ipairs(altars) do shown[i], ajar[i] = value, 0 end
    end
    show()
    home = board()
    if resume then
        local left
        left, history, future = unpack(kept[world])
        if level.shapes then
            restore(left)
            flash = {}
        else
            dirs = left.dirs
            show()
        end
    end
    if level == OVERWORLD then won, rest, beat, focus = IRIS, 0, 0, { unpack(cursor) } end -- solved from the start
    sound.power(level == OVERWORLD)
    residue()
end

-- The room the player has reached in a world, and what they have finished there.
local function place(w)
    if kept[w] then return kept[w][4] end
    local text, all = love.filesystem.read(WORLDS[w].file), WORLDS[w].rooms
    return save.progress(text, all).reach, select(2, save.unpack(text, all))
end

-- How far the player has come in each world.
function SWITCHBOARD.count()
    local all = {}
    for w, one in ipairs(WORLDS) do
        all[w] = not SWITCHBOARD.trial and save.progress(love.filesystem.read(one.file), one.rooms)
            or { over = true, reach = #one.rooms, done = #one.rooms, left = ({ 0, 1, 3, 4, 0 })[w] }
    end
    return all
end

-- It has two layouts: this one, and the wheel that it turns into.
SWITCHBOARD.old, SWITCHBOARD.new = {}, require("levels.worldwheel")
for key, value in pairs(SWITCHBOARD) do if type(value) ~= "function" and key ~= "old" and key ~= "new" then SWITCHBOARD.old[key] = value end end

function SWITCHBOARD.become(layout)
    for key in pairs(SWITCHBOARD.old) do SWITCHBOARD[key] = nil end
    for key in pairs(SWITCHBOARD.new) do SWITCHBOARD[key] = nil end
    for key, value in pairs(layout) do SWITCHBOARD[key] = value end
end

-- Turn the wheel to world w and the arrows to room n. A click brings the next world.
function SWITCHBOARD.set(w, n)
    local wheel, picks = SWITCHBOARD.wheels[1], SWITCHBOARD.picks
    wheel.runes = {}
    for k in ipairs(WORLDS) do
        local name = "W" .. k
        SWITCHBOARD.nodes[name] = nil
        if OVERWORLD.open[k] then
            table.insert(wheel.runes, { node = name, place = (w - k + 1) % 6 + 1 })
            SWITCHBOARD.nodes[name] = { 0, 0 } -- the wheel puts it in its place
        end
    end
    SWITCHBOARD.pivots[1].dir, SWITCHBOARD.pivots[2].dir = picks[1][math.floor((n - 1) / 5) + 1], picks[2][(n - 1) % 5 + 1]
end

-- The first time, the player sees the old one turn into the new.
-- The save keeps that among the altars seen, as 99.
function SWITCHBOARD.turn()
    if SWITCHBOARD.wheels or not SWITCHBOARD.wheeled() or entered < TITLE + IRIS_TIME + 1.5 or won and won ~= IRIS then return end
    local w, n = world, roomIndex
    if history[1] then w, n = SWITCHBOARD.picked() end -- what the player has turned it to since
    SWITCHBOARD.become(SWITCHBOARD.new)
    SWITCHBOARD.set(w or world, math.min(n, 15)) -- the old one counts to 16
    OVERWORLD.seen[99] = true
    OVERWORLD.save()
    enterRoom(roomIndex, SWITCHBOARD)
    entered, wheel.born = TITLE + IRIS_TIME, time
    sound.play("clunk")
end

-- Not before the player has beaten a room with a wheel, which should be where they meet one.
function SWITCHBOARD.wheeled() return SWITCHBOARD.progress[5].done > 0 end

-- The world and room that the switchboard points to, and whether the player can go there. No world if it isn't open.
function SWITCHBOARD.picked()
    local w, n
    if SWITCHBOARD.wheels then
        -- Where the wheel has a gap, the arrow sees across it, to the world on the other side.
        w = tonumber((graph.beam(level, level.nodes.W, level.eyes[1].dir) or ""):match("%d"))
        local at = {}
        for i, ways in ipairs(SWITCHBOARD.picks) do for k, dir in ipairs(ways) do if dir == dirs[i] then at[i] = k end end end
        n = at[1] * 5 - 5 + at[2]
    else
        w, n = ({ [4] = 1, [1] = 2, [3] = 3, [2] = 4 })[dirs[1]], dirs[2] * 4 - 4 + dirs[3]
    end
    if not OVERWORLD.open[w] then return nil, n, false end
    return w, n, n <= SWITCHBOARD.progress[w].reach
end

-- Whether K works in that room, for a secret that the player has found there. In the first world it works in every room.
function SWITCHBOARD.bites(w, n)
    local all = WORLDS[w].rooms
    local room = all[n]
    if all.secret then return room and finished end
    local found = room and room.paint and all.secrets and all.secrets[room.paint.way]
    return found and (named(unlocked[w], found) or named(beaten[w], found))
end

function SWITCHBOARD.enter()
    SWITCHBOARD.progress = SWITCHBOARD.count()
    wheel.born = nil
    SWITCHBOARD.since, SWITCHBOARD.came, SWITCHBOARD.fell = time, time, nil -- drawn once before its first update
    if OVERWORLD.seen[99] and SWITCHBOARD.wheeled() then
        SWITCHBOARD.become(SWITCHBOARD.new)
        SWITCHBOARD.set(world, roomIndex)
        return enterRoom(roomIndex, SWITCHBOARD)
    end
    SWITCHBOARD.become(SWITCHBOARD.old)
    -- There is nothing to point at for a world that isn't open, or the switchboard would give it away.
    for w in ipairs(SWITCHBOARD.ways) do SWITCHBOARD.nodes["W" .. w] = OVERWORLD.open[w] and SWITCHBOARD.ways[w] or nil end
    for i, dir in ipairs({ ({ 4, 1, 3, 2 })[world] or 3, math.floor((roomIndex - 1) / 4) + 1, (roomIndex - 1) % 4 + 1 }) do
        SWITCHBOARD.pivots[i].dir = dir
    end
    enterRoom(roomIndex, SWITCHBOARD)
end

-- all: open every altar.
local function enterOverworld(all)
    for w in ipairs(WORLDS) do places[w] = place(w) end
    OVERWORLD.progress = SWITCHBOARD.count()
    OVERWORLD.open = OVERWORLD.opened(OVERWORLD.progress, OVERWORLD.seen, OVERWORLD.last)
    if all then for w = 0, #OVERWORLD.parts do OVERWORLD.open[w] = true end end
    OVERWORLD.grow(OVERWORLD.open)
    OVERWORLD.prepare()
    enterRoom(roomIndex, OVERWORLD)
end

-- n: the room to go to, if not the one the player left.
local function enterWorld(w, n)
    world, rooms = w, WORLDS[w].rooms
    OVERWORLD.last = w -- where to start next time
    OVERWORLD.save()
    if n and kept[w] and kept[w][4] ~= n then kept[w] = nil end
    enterRoom(n or place(w), nil, kept[w] ~= nil)
    if w == 1 and roomIndex == 1 and not finished then helpUntil = time + CONTROLS_TIME end -- its pivot is a player's first
end

-- Whether there is nothing to reset.
function OVERWORLD.untouched()
    if coming[1] then return false end
    for i, at in ipairs(graph.start(level)) do if dirs[i] ~= at then return false end end
    -- A loop can rest in other shapes than it started with, although every arrow is back.
    if level.shapes then
        for name in pairs(level.nodes) do if shown[name] ~= home.shown[name] then return false end end
    end
    return true
end

-- Whether R leads to the overworld, or back from it. It does where there is nothing to reset, once the player has got far
-- enough in the first world.
-- early: an older save can have been in later worlds without having got that far.
local function leadsOut()
    if level == OVERWORLD or level == SWITCHBOARD then return true end
    if SWITCHBOARD.trial then return OVERWORLD.untouched() end
    if not saving or level == rooms.secret then return false end
    if world == 1 and roomIndex < OVERWORLD.from and not OVERWORLD.early and not next(OVERWORLD.seen) then return false end
    return OVERWORLD.untouched()
end

-- The way to the overworld blinks for a while when it is new. Only the time that it can be seen counts, as the first turn
-- makes it a reset again.
function OVERWORLD.beckons() return (OVERWORLD.shone or 0) < 20 and not next(OVERWORLD.seen) and leadsOut() end

function OVERWORLD.beckon(dt)
    if entered >= TITLE + IRIS_TIME and not won and OVERWORLD.beckons() then OVERWORLD.shone = (OVERWORLD.shone or 0) + dt end
end

-- Whether K does something here: in the whole first world once it is beaten, and later in the room where a secret was
-- found. In a secret room it leads back.
local function knows()
    if level == OVERWORLD or level == SWITCHBOARD then return false end
    if rooms.secret then return finished end
    return rooms.secrets and (secret() or level.paint and hasUnlocked(rooms.secrets[level.paint.way]))
end

-- Sound the rune on a tile, if there is one.
local function listen(x, y)
    for i, altar in ipairs(level.altars) do
        if x == altar.pos[1] and y == altar.pos[2] then return sound.rune(shown[i], true) end
    end
    for name, pos in pairs(level.nodes) do
        if pos[1] == x and pos[2] == y then sound.rune(shown[name], live[name]) end
    end
    if level.maw and x == level.maw[1] and y == level.maw[2] and SWITCHBOARD.picked() then sound.rune(SWITCHBOARD.number(), true) end
end

OVERWORLD.seen = {}

function OVERWORLD.save() if saving then love.filesystem.write("world", save.packWhere(OVERWORLD.last, OVERWORLD.seen)) end end

-- Altars that have opened since the player was last here open in front of them, one after the other: the first world's,
-- the switchboard's, then those of later worlds. First the runes of a
-- new part appear, each as the pulses on its arrows reach it.
-- show: the steps to come. hidden: by rune, true until its step comes, and then how far its pulses have got.
function OVERWORLD.prepare()
    local show = {}
    OVERWORLD.hidden = {}
    for i = 1, #OVERWORLD.altars do
        local altar = OVERWORLD.altars[i == 1 and 1 or i == 2 and #OVERWORLD.altars or i - 1]
        local part = OVERWORLD.parts[altar.world] or { grows = {}, bridges = {} }
        if not altar.shut and not OVERWORLD.seen[altar.world or 0] then
            altar.shut, altar.hidden = true, true
            for _, names in ipairs(part.grows) do
                local far = 0
                for _, name in ipairs(names) do
                    OVERWORLD.hidden[name] = true
                    for _, b in ipairs(part.bridges) do
                        local p, q = part.nodes[name], OVERWORLD.nodes[b[2]]
                        if b[1] == name then far = math.max(far, math.abs(p[1] - q[1]), math.abs(p[2] - q[2])) end
                    end
                end
                table.insert(show, { names = names, pos = part.nodes[names[1]], time = 0.25 + far * 0.05 })
            end
            table.insert(show, { altar = altar, pos = altar.pos, time = 0.4 })
            table.insert(show, { door = altar, pos = altar.pos, time = 0.8 })
        end
    end
    OVERWORLD.show = show[1] and show or nil
end

function OVERWORLD.begin(step)
    step.since = time
    touch.page(step.pos)
    if step.altar then step.altar.hidden = nil end
    local altar = step.door
    if not altar then return end
    altar.shut, altar.woke = false, time
    level.seen[altar.world or 0] = true
    level.save()
    if altar.world then cursor, focus = { unpack(altar.pos) }, { unpack(altar.pos) } end
end

function OVERWORLD.watch()
    local step = level.show and level.show[1]
    if not step or entered < TITLE + IRIS_TIME + 0.4 then return end
    if not step.since then
        level.begin(step)
        if step.door then sound.play("clunk") end
    end
    local along = (time - step.since) / step.time
    for _, name in ipairs(step.names or {}) do
        level.hidden[name] = along < 1 and along or nil
        if along >= 1 then flash[name] = { t = FLASH, bits = shown[name], new = true } end
    end
    if along < 1 then return end
    if step.names then
        level.grown = (level.grown or 0) + 1
        sound.play("tick", 2 ^ (level.grown * 2.1 / 12)) -- as in a ripple
    end
    table.remove(level.show, 1)
    if not level.show[1] then level.show, level.grown = nil, nil end
end

-- Show at once what is left to show.
function OVERWORLD.skip()
    for _, step in ipairs(level.show) do if not step.since then level.begin(step) end end
    level.show, level.hidden, level.grown = nil, {}, nil
    if touch.goal then touch.place(touch.goal) end
    touch.goal = nil
    sound.play("clunk")
end

-- The altar at a tile. A tile next to one counts too, if it has nothing of its own.
function OVERWORLD.altarAt(x, y)
    if not x then return end
    for _, pos in pairs(level.nodes) do if pos[1] == x and pos[2] == y then return end end
    for _, p in ipairs(level.pivots) do if p.pos[1] == x and p.pos[2] == y then return end end
    for _, altar in ipairs(level.altars) do
        if math.abs(altar.pos[1] - x) <= (level.six and 2 or 1) and math.abs(altar.pos[2] - y) <= 1 then return altar end
    end
end

-- The same, if its door is open.
function OVERWORLD.doorAt(x, y)
    local altar = won == IRIS and not queue[1] and OVERWORLD.altarAt(x, y)
    return altar and not altar.shut and altar or nil
end

-- Knock on an altar, or leave by it if its door is open. Returns whether there was one to use.
local function useAltar(x, y)
    if knock.on() then
        if not OVERWORLD.altarAt(x, y) then return false end
        -- Knocking again with nothing changed is free, so a double tap costs nothing.
        if knock.waiting() and not queue[1] then
            knock.count, knock.dirs = knock.count + 1, { unpack(dirs) }
            sound.play("clack")
            ripple()
        end
        return true
    end
    local door = OVERWORLD.doorAt(x, y)
    if door then won, leaving = IRIS + 0.001, door.world end
    return door ~= nil
end

local function remember()
    table.insert(history, board())
    future = {}
end

local function rotateAtCursor(step)
    for i, p in ipairs(level.pivots) do
        if p.pos[1] == cursor[1] and p.pos[2] == cursor[2] then
            -- One turn at a time. Trying shows the controls, for the way to step on.
            if coming[1] then helpUntil = time + HELP_TIME return end
            if knock.on() and queue[1] then return end -- the knock is still being answered
            remember()
            dirs[i] = graph.rotate(level, i, dirs[i], step)
            sound.play("clack")
            if knock.on() then return end
            if not level.shapes then return ripple() end
            cause, earlier = { [i] = true }, nil
            coming = graph.step(graph.look(level, dirs), shown, { p.from })
        end
    end
end

-- Move slider i to a stop that it can get to. Where the player steps the ripples, it halts at the first stop that
-- starts one: everything sees it pass.
local function slideTo(i, to)
    local n = #level.pivots + i
    if not level.shapes then
        dirs[n] = to
        return ripple()
    end
    local all, hit = {}, {}
    for name in pairs(level.nodes) do all[#all + 1] = name end
    for p in ipairs(level.pivots) do hit[p] = graph.target(level, p, dirs[p]) end
    cause, earlier = {}, nil
    while dirs[n] ~= to and not coming[1] do
        dirs[n] = dirs[n] + (to > dirs[n] and 1 or -1)
        coming = graph.step(graph.look(level, dirs), shown, all)
    end
    for p in ipairs(level.pivots) do cause[p] = graph.target(level, p, dirs[p]) ~= hit[p] end
end

-- Where wheel i's setting is.
function wheel.n(i) return #level.pivots + #(level.sliders or {}) + i end

-- Turn wheel i by one place. Returns whether it could.
function wheel.turn(i, step)
    local n = wheel.n(i)
    if not graph.turns(level, i, dirs[n], step) then
        wheel[i] = dirs[n] + step * BUMP -- it lunges, and falls back
        return false
    end
    local all, hit = {}, {}
    for name in pairs(level.nodes) do all[#all + 1] = name end
    for p in ipairs(level.pivots) do hit[p] = graph.target(level, p, dirs[p]) end
    dirs[n] = (dirs[n] - 1 + step) % 6 + 1
    if level.shapes then
        cause, earlier = {}, nil
        coming = graph.step(graph.look(level, dirs), shown, all)
        for p in ipairs(level.pivots) do cause[p] = graph.target(level, p, dirs[p]) ~= hit[p] end
    else
        ripple()
    end
    sound.play("clack")
    return true
end

-- The wheel that a tile belongs to: its middle, or a place on its rim. Where wheels cross, it is the one whose rune is there.
function wheel.at(x, y)
    local found
    for i, w in ipairs(level.wheels or {}) do
        if w.pos[1] == x and w.pos[2] == y then return i end
        for k = 1, 6 do
            local pos = graph.rim(w, k)
            if pos[1] == x and pos[2] == y then found = found or i end
        end
        for _, r in ipairs(w.runes) do
            local pos = level.nodes[r.node]
            if pos[1] == x and pos[2] == y then return i end
        end
    end
    return found
end

-- Turn the wheel under the cursor, which stays where it is, so that pressing again turns it on. Returns whether there is one.
function wheel.press(step)
    local i = wheel.at(cursor[1], cursor[2])
    if not i then return false end
    if coming[1] then helpUntil = time + HELP_TIME return true end
    if graph.turns(level, i, dirs[wheel.n(i)], step) then remember() end
    wheel.turn(i, step)
    return true
end

-- Slide the rune under the cursor on by one stop, or bring the one in this slot here. Returns whether there is a slot.
local function slideAtCursor(step)
    local found
    for i, s in ipairs(level.sliders or {}) do
        for at, stop in ipairs(s.stops) do
            if stop[1] == cursor[1] and stop[2] == cursor[2] then
                -- Where slots cross, the rune that is there goes first, or else the one that is fewer stops away.
                local far = math.abs(at - dirs[#level.pivots + i])
                if not found or far < found[3] then found = { i, at, far } end
            end
        end
    end
    if not found then return wheel.press(step) end
    if coming[1] then helpUntil = time + HELP_TIME return true end
    local i, to, far = unpack(found)
    local s, n = level.sliders[i], #level.pivots + i
    beads.ways = beads.ways or {}
    local ways = beads.ways
    if far == 0 then
        -- Clicks take it to the end of its slot, and then back.
        ways[i] = ways[i] or 1
        if not s.stops[to + step * ways[i]] then ways[i] = -ways[i] end
        to = to + step * ways[i]
    end
    if not graph.free(level, i, dirs[n], to) then
        beads[i] = dirs[n] + (to > dirs[n] and 1 or -1) * BUMP -- it lunges, and falls back
        if far == 0 then ways[i] = -ways[i] end -- the next click leads away
        return true
    end
    remember()
    slideTo(i, to)
    cursor, focus = { unpack(s.stops[dirs[n]]) }, { unpack(s.stops[dirs[n]]) }
    sound.play("clack")
    return true
end

-- Open the game at a room, or without one in the overworld, once the first world is beaten. The game's name comes first.
local function start(i)
    if i then
        enterRoom(i)
    else
        roomIndex = place(world)
        enterOverworld()
    end
    helpUntil = level == WORLDS[1].rooms[1] and CONTROLS_TIME or -math.huge -- time starts below 0, for the logo
    if level.name or not i then entered, time = -LOGO, -LOGO end
end

local function eraseSave()
    finished, beaten, unlocked, SWITCHBOARD.owed = nil, {}, {}, {}
    OVERWORLD.seen, OVERWORLD.last, OVERWORLD.early, OVERWORLD.shone, OVERWORLD.owes = {}, nil, nil, nil, nil
    if saving then
        kept, world, rooms = {}, 1, WORLDS[1].rooms
        -- Written, not removed: another open browser tab would put a removed save back.
        for _, w in ipairs(WORLDS) do love.filesystem.write(w.file, save.pack(w.rooms[1].name)) end
        love.filesystem.write("world", "")
    end
    start(1)
end

-- Fill the screen with a borderless window, or go back to an ordinary one. On Windows, LÖVE's own is exactly as big as
-- the screen, which can get it treated as true full screen, and then the displays go black for a moment on Alt+Tab.
-- One pixel taller, it stays a window.
local sdl
local windowed -- where the window was before it filled the screen, on Windows
local function fillScreen(full)
    if love.system.getOS() ~= "Windows" then return love.window.setFullscreen(full) end
    if full == (windowed ~= nil) then return end
    local ffi = require("ffi")
    if not sdl then
        ffi.cdef("void *SDL_GL_GetCurrentWindow(); void SDL_SetWindowBordered(void *, int); void SDL_SetWindowSize(void *, int, int);")
        sdl = ffi.load("SDL2")
    end
    local window = sdl.SDL_GL_GetCurrentWindow()
    if full then
        local maximized = love.window.isMaximized()
        if maximized then love.window.restore() end
        local w, h = love.window.getMode()
        local x, y, display = love.window.getPosition()
        windowed = { x = x, y = y, display = display, w = w, h = h, maximized = maximized }
        w, h = love.window.getDesktopDimensions(display)
        sdl.SDL_SetWindowBordered(window, 0) -- only now, or the frame would count towards the size
        love.window.setPosition(0, 0, display)
        sdl.SDL_SetWindowSize(window, w, h + 1)
    else
        sdl.SDL_SetWindowBordered(window, 1)
        love.window.setPosition(windowed.x, windowed.y, windowed.display)
        sdl.SDL_SetWindowSize(window, windowed.w, windowed.h)
        if windowed.maximized then love.window.maximize() end
        windowed = nil
    end
end

function love.load(args)
    if args[1] == "test" then
        local ok, err = pcall(require, "test")
        print(ok and "ok" or err)
        os.exit(ok and 0 or 1)
    end
    local system = love.system.getOS()
    touching = args[1] == "touch" or system == "Android" or system == "iOS" -- the web page passes "touch"
    fill = touching or system == "Web"
    if system ~= "Web" and love.filesystem.getInfo("fullscreen") and love.filesystem.read("fullscreen") == "on" then
        fillScreen(true)
    end
    -- Try out one room, or several in a row: lovec . path/to/room.lua
    if args[1] and args[1]:match("%.lua$") then
        rooms = {}
        for i, path in ipairs(args) do rooms[i] = assert(loadfile(path))() end
        time = CONTROLS_TIME + 1 -- no controls box
        saving = false
    end
    -- See all the memories: lovec . memories
    if args[1] == "memories" then saving = false end
    -- Try the switchboard with five worlds: lovec . switchboard
    if args[1] == "switchboard" then
        saving, SWITCHBOARD.trial = false, true
        OVERWORLD.open = { true, true, true, true, true }
    end
    love.graphics.setDefaultFilter("nearest", "nearest")
    canvas = love.graphics.newCanvas(W, H, { dpiscale = 1 })
    sound.load()
    love.keyboard.setKeyRepeat(true) -- a big room takes many steps to cross
    local first, _ = 1
    if saving then
        -- All of these have to exist: an open browser tab deletes any file that it doesn't know of from the browser's storage.
        -- Ask, and don't just read: a missing file freezes the browser version.
        for w = 0, #WORLDS do
            local file = w == 0 and "world" or WORLDS[w].file
            if not love.filesystem.getInfo(file) then love.filesystem.write(file, "") end
        end
        _, finished = place(1)
        for w = 2, #WORLDS do _, beaten[w], unlocked[w] = place(w) end
        local last
        last, OVERWORLD.seen = save.unpackWhere(love.filesystem.read("world"))
        OVERWORLD.last = WORLDS[last or 0] and last
        -- The first world's altar was there from the start once, so older saves don't say that it has been seen.
        if next(OVERWORLD.seen) then OVERWORLD.seen[1] = true end
        for w = 2, #WORLDS do OVERWORLD.early = OVERWORLD.early or place(w) > 1 end
        world = OVERWORLD.last or 1
        rooms = WORLDS[world].rooms
        first = place(world)
    end
    start(first)
    if args[1] == "memories" then OVERWORLD.recall(1, true) end
    if SWITCHBOARD.trial then
        world, rooms, roomIndex, helpUntil = 5, WORLDS[5].rooms, 1, -math.huge
        SWITCHBOARD.enter()
    end
end

-- Where a slider's bead is along its slot: a place in the room, between tiles while it moves.
local function beadOn(i)
    local stops = level.sliders[i].stops
    local at = beads[i] or dirs[#level.pivots + i]
    local a = math.max(1, math.min(#stops - 1, math.floor(at)))
    local p, q, k = stops[a], stops[a + 1], at - a
    return { p[1] + (q[1] - p[1]) * k, p[2] + (q[2] - p[2]) * k }
end

-- Beads are wider than a tile, so neighbors scooch over, each by half of what is missing. On a spring, so they wobble.
local function scooch(dt)
    local fresh = not beads.leans
    beads.leans = beads.leans or {}
    for i in ipairs(level.sliders) do
        local at, x, y = beadOn(i), 0, 0
        for j in ipairs(level.sliders) do
            local other = beadOn(j)
            local dx, dy = at[1] - other[1], at[2] - other[2]
            local far = math.sqrt(dx * dx + dy * dy)
            if j ~= i and far > 0 then
                local want = ROOM + ((graph.sees(level, i, j) or graph.sees(level, j, i)) and 6 or 0) -- and for an arrowhead
                local push = math.max(0, want / TILE - far) / 2 / far
                x, y = x + dx * push, y + dy * push
            end
        end
        local lean = not fresh and beads.leans[i] or { x, y, 0, 0 }
        for k, goal in ipairs({ x, y }) do
            lean[k + 2] = lean[k + 2] + ((goal - lean[k]) * 400 - lean[k + 2] * 16) * dt
            lean[k] = lean[k] + lean[k + 2] * dt
        end
        beads.leans[i] = lean
    end
end

-- Let the beads catch up with their runes. Returns whether one is being held.
local function settleBeads(dt)
    for i in ipairs(level.sliders or {}) do
        local at = dirs[#level.pivots + i]
        if not (carry and carry.i == i and carry.slipped) then beads[i] = at + ((beads[i] or at) - at) * math.max(0, 1 - dt * 16) end
    end
    if level.sliders then scooch(math.min(dt, 1 / 30)) end
    for i in ipairs(level.wheels or {}) do
        local left = (wheel[i] - dirs[wheel.n(i)] + 3) % 6 - 3 -- the short way round
        if not (carry and carry.wheel == i and carry.slipped) then wheel[i] = dirs[wheel.n(i)] + left * math.max(0, 1 - dt * 12) end
    end
    return carry ~= nil
end

-- Show memory n before whatever comes next, which waits as it is. Every guard against playing too early looks at `entered`.
-- all: the ones after it too.
OVERWORLD.memory = require("memory")

function OVERWORLD.recall(n, all)
    OVERWORLD.recalling = { n = n, at = 0, entered = entered, all = all }
    entered = -math.huge
end

function OVERWORLD.forget()
    local r = OVERWORLD.recalling
    OVERWORLD.recalling, entered = nil, r.entered
    sound.recall()
    if r.all and OVERWORLD.memory.all[r.n + 1] then OVERWORLD.recall(r.n + 1, true) end
end

-- Returns whether there is one to show.
function OVERWORLD.remembers(dt)
    local r = OVERWORLD.recalling
    if not r then return false end
    OVERWORLD.memory.play(r.n, r.at, r.at + dt)
    r.at = r.at + dt
    if r.at >= OVERWORLD.memory.length(r.n) then OVERWORLD.forget() end
    return true
end

-- Go where the door leads.
local function moveOn()
    helpUntil = 0
    if level == SWITCHBOARD then
        local w, n = SWITCHBOARD.picked()
        enterWorld(w, n)
    elseif level == OVERWORLD then
        if leaving then enterWorld(leaving) else SWITCHBOARD.enter() end
    elseif secret() then
        enterRoom(roomIndex, nil, true)
    elseif saving and roomIndex == #rooms then
        kept[world] = nil
        if world == 1 then start() else enterOverworld() end -- the game's name has changed
    else
        enterRoom(roomIndex % #rooms + 1)
    end
    if OVERWORLD.owes then
        OVERWORLD.recall(OVERWORLD.owes)
        OVERWORLD.owes = nil
    end
end

-- As the room is solved, so that closing the game during the win sequence loses nothing.
local function saveWin()
    local before = saving and secret() and SWITCHBOARD.count()[world].left
    local next = math.min(roomIndex + 1, #rooms)
    if level == rooms.secret then
        next, finished = roomIndex, level.name
    elseif saving and roomIndex == #rooms and rooms.secret then
        finished = finished or level.name
    elseif saving and world > 1 and (roomIndex == #rooms or secret()) and not hasBeaten(level) then
        beaten[world] = (beaten[world] and beaten[world] .. "," or "") .. level.name
    end
    if secret() then next = roomIndex end
    -- A memory for every fifth room, the first time. It shows after the next door.
    -- shortcut: lost if the game closes before that, upgrade when what they say matters
    if saving and not secret() and roomIndex % 5 == 0 and roomIndex > save.progress(love.filesystem.read(WORLDS[world].file), rooms).done then
        OVERWORLD.owes = (world - 1) * 3 + roomIndex / 5
    end
    -- Beating a room again must not lose the way to later ones.
    if saving then next = math.max(next, (save.unpack(love.filesystem.read(WORLDS[world].file), rooms))) end
    -- shortcut: a second open copy of the game overwrites this one's save, upgrade if anyone loses progress to it
    if saving then love.filesystem.write(WORLDS[world].file, save.pack(rooms[next].name, world == 1 and finished or beaten[world], unlocked[world])) end
    if before and SWITCHBOARD.count()[world].left < before then SWITCHBOARD.owed[world] = SWITCHBOARD.owed[world] or before end
end

-- By world: the number of secrets that the player last saw here, if they have beaten one since.
-- shortcut: forgotten when the game closes, upgrade if players miss it
SWITCHBOARD.owed = {}

function SWITCHBOARD.number()
    local w = SWITCHBOARD.picked()
    return w and (level.owed[w] or level.progress[w].left)
end

-- The switchboard looks like the world it points to, and its altar opens if the player can go there.
function SWITCHBOARD.watch()
    SWITCHBOARD.turn()
    local w, n, open = SWITCHBOARD.picked()
    look = LOOK[w or 1]
    local at = (w or 0) * 16 + n
    if level.last ~= at then level.last, level.since = at, time end
    if level.world ~= w or entered < TITLE + IRIS_TIME then level.world, level.came = w, time end
    -- The player gets to see a secret that they beat come off the number.
    if w and level.owed[w] and time - level.came > 1 then
        level.owed[w], level.fell = nil, time
        sound.play("tick")
    end
    if open and not won then
        won, rest, beat = IRIS, 0, -1
        sound.play("clunk")
        sound.power(true)
    elseif won == IRIS and not open then
        won = nil
        sound.power(false)
    end
end

function love.update(dt)
    sound.update(dt)
    if OVERWORLD.remembers(dt) then return end
    time = time + dt
    entered = entered + dt
    if entered >= 0 and not level.name then entered = math.max(entered, TITLE) end -- no name to show
    frame = math.floor(time * 5) % 3
    for _, f in pairs(flash) do f.t = math.max(0, f.t - dt) end
    local held = settleBeads(dt)

    -- Steps are capped, so a long pause, such as a hidden browser tab, can't count as holding the key.
    local before = escHeld
    local down = love.keyboard.isDown("escape")
    for id, name in pairs(pressed) do
        down = down or name == "escape" and (id ~= "mouse" or love.mouse.isDown(1))
    end
    escHeld = holding and down and before + math.min(dt, 0.1) or 0
    if before < RESET_TIME and escHeld >= RESET_TIME then return eraseSave() end

    if flow ~= 0 then
        phase = phase + flow * dt / TICK
        if phase >= 1 then advance() elseif phase <= 0 then phase, flow = 0, 0 end
    elseif coming[1] or knock.waiting() then
        strain = strain + dt
    end

    touch.follow(dt)
    touch.drawBack(dt)
    wait = wait - dt
    if queue[1] and wait <= 0 then
        local cancelled = false
        local name, value = unpack(table.remove(queue, 1))
        local bits = graph.xor(shown[name], value)
        if level.altars[name] then
            -- Flash the layers that meet and cancel, not only the ones that changed.
            for _, layer in ipairs({ 1, 2, 4, 8 }) do
                local count = 0
                for _, input in ipairs(level.altars[name].inputs) do
                    if graph.has(shown[input], layer) then count = count + 1 end
                end
                if count > 1 then
                    cancelled = true
                    if not graph.has(bits, layer) then bits = bits + layer end
                end
            end
        end
        shown[name], stepped[name] = value, hop
        flash[name] = { t = FLASH, bits = bits }
        residue()
        if cancelled then
            sound.play("thwip")
        else
            sound.play("tick", 2 ^ (hop * 2.1 / 12)) -- a whole tone per step, slightly sharp
        end
        hop = hop + 1
        wait = TICK * 0.9 ^ hop
    end

    -- Finding a secret can be an accident, so it only brings K. Going in is up to the player.
    local room = hidden()
    if room and not hasUnlocked(room) then
        unlocked[world] = (unlocked[world] and unlocked[world] .. "," or "") .. room.name
        keyed = time
        sound.play("clunk")
        if saving then
            local at = save.unpack(love.filesystem.read(WORLDS[world].file), rooms) -- perhaps further on than this room
            love.filesystem.write(WORLDS[world].file, save.pack(rooms[at].name, beaten[world], unlocked[world]))
        end
    end

    -- Any change to a solved room undoes the win.
    if won and won <= IRIS and (queue[1] or coming[1] or not graph.solved(shown)) then
        won = nil
        sound.power(false)
    end
    if level.watch and not queue[1] and not (won and won > IRIS) then level.watch() end -- not behind a closing iris
    if won == IRIS then
        rest = rest + dt
        local now = 2 * math.floor(rest / SWING) + (rest % SWING >= OFFBEAT and 1 or 0)
        if now ~= beat then
            beat = now
            if hops[beat % 2] then sound.hop(beat % 2, rest) end
        end
        frame = beat % 3 -- the wobble keeps time too
    end
    if won then
        if won < PULSE and won + dt >= PULSE then
            sound.play("clunk")
            sound.power(true)
        end
        if won < IRIS then
            won = math.min(IRIS, won + dt)
            -- Back out, so that the altar is seen opening.
            local left = math.max(0, 1 - dt * 8)
            zoom, panX, panY = zoom < 1.01 and 1 or 1 + (zoom - 1) * left, panX * left, panY * left
            if won == IRIS then
                rest, beat = 0, -1
                -- Point at the altar, which shows what feeds it and what cancels.
                cursor = { unpack(level.altars[1].pos) }
                focus = { unpack(cursor) }
            end
        elseif won > IRIS then
            won = won + dt
        end
        if won >= NEXT then moveOn() end
    elseif level ~= SWITCHBOARD and graph.solved(shown) and not queue[1] and not coming[1] and not held then -- a drag only passes through
        won = 0
        touch.toWin()
        if knock.on() then knock.open() end
        helpUntil = math.min(helpUntil, time)
        sound.duck(PULSE)
        saveWin()
    end
    if #level.altars > 1 then
        for i in ipairs(level.altars) do
            local step = shown[i] == 0 and dt * 5 or -dt * 5
            ajar[i] = math.max(0, math.min(1, ajar[i] + step))
        end
    end
end

local viewport -- defined below

-- Zoomed in, move the room so that the keyboard's cursor stays in the middle part of the window.
local function followCursor()
    local vx, vy, scale = viewport()
    local ww, wh = love.graphics.getDimensions()
    local x, y = vx + (OX + (cursor[1] + 0.5) * TILE) * scale, vy + (OY + (cursor[2] + 0.5) * touch.tall) * scale
    panX = panX + math.max(0, ww * 0.25 - x) - math.max(0, x - ww * 0.75)
    panY = panY + math.max(0, wh * 0.25 - y) - math.max(0, y - wh * 0.75)
end

-- Any key or click skips a name, or altars opening, and does nothing else.
local function skipName()
    if OVERWORLD.recalling then
        -- Not while it is dark: the press that left the last room can come twice, and nobody has seen what they would skip.
        if OVERWORLD.recalling.at > OVERWORLD.memory.DARK then OVERWORLD.forget() end
        return true
    end
    if entered >= TITLE then
        if level.show then level.skip() return true end
        return false
    end
    entered = entered < 0 and 0 or TITLE
    return true
end

local MOVES = {
    up = 1, right = 2, down = 3, left = 4,
    w = 1, d = 2, s = 3, a = 4,
}
local ACTIONS = { space = true, ["return"] = true, e = true, q = true, z = true, x = true, r = true, m = true }

-- Keys for leaving the game or controlling the computer, not for playing.
local function isSystemKey(key)
    return key:match("alt$") or key:match("ctrl$") or key:match("gui$") or key:match("^volume") or key:match("^audio") or key == "printscreen"
end

-- Playing on moves the controls out of the way, if they cover part of the room.
local function hideControls()
    touch.lore = nil
    if OY + level.h * touch.tall > CONTROLS_Y - 17 then helpUntil = math.min(helpUntil, time) end
end

-- Let go. A whole drag is one turn to undo, and none if the bead is back where it was.
local function drop()
    if carry.saved and dirs[carry.n] == carry.home then
        table.remove(history)
        future = carry.future
    end
    carry = nil
end

function love.keypressed(key, _, again)
    if again and (not MOVES[key] or carry or entered < TITLE or level.show) then return end -- holding a key skips nothing
    -- Browsers on a Mac never report Esc released if Cmd was down, so that must not count as a hold.
    if carry then drop() end
    holding = key == "escape" and not love.keyboard.isDown("lgui", "rgui")
    -- Browsers have their own way to fill the screen.
    if key == "f11" or (key == "return" or key == "kpenter") and love.keyboard.isDown("lalt", "ralt") then
        if love.system.getOS() ~= "Web" then
            local full = not (windowed or love.window.getFullscreen())
            fillScreen(full)
            love.filesystem.write("fullscreen", full and "on" or "off") -- for next time
            return
        end
    end
    if key == "m" then love.audio.setVolume(love.audio.getVolume() > 0 and 0 or 1) end
    if key == "m" and OVERWORLD.recalling then return end -- muting is no reason to skip
    if won and won ~= IRIS and not (won < IRIS and (key == "z" or key == "c")) then return end
    if skipName() then return end
    -- A way for testers to open every altar, with buttons that phones have too and that do no harm here. It works in
    -- the very first room as well, where a new game can't get to the overworld yet.
    if level == OVERWORLD or level == WORLDS[1].rooms[1] and not SWITCHBOARD.trial then
        level.code = ((level.code or "") .. key):sub(-10)
        if level.code == "zzxxzxzxmm" then
            level.code = nil
            local again = level == OVERWORLD
            enterOverworld(true)
            if again then OVERWORLD.recall(1, true) end -- from there it shows all the memories too, as phones have no command line
            return
        end
    end
    if key == "k" and knows() then
        helpUntil = 0
        if secret() then return enterRoom(roomIndex, nil, true) end
        kept[world] = { board(), history, future, roomIndex }
        return enterRoom(roomIndex, rooms.secret or rooms.secrets[level.paint.way])
    end
    if key == "/" or key == "?" then
        -- shortcut: a keyboard where neither is a key of its own has only the button, upgrade if anyone misses it
        helpUntil = 0
        touch.lore = not touch.lore and touch.known() or nil
        if touch.lore then zoomOut() end -- to show all of it
        return sound.play("click")
    end
    if not MOVES[key] and not ACTIONS[key] and not (stepping() and (key == "c" or key == "v")) then
        if not isSystemKey(key) then helpUntil = time + HELP_TIME end
        return
    end
    hideControls()
    if MOVES[key] then
        local step = graph.STEP[MOVES[key]]
        -- With triangles, up and down zigzag, to stay in the same column.
        if level.six then step = step[1] ~= 0 and { step[1] * 2, 0 } or { cursor[2] % 2 == 0 and 1 or -1, step[2] } end
        local x = math.max(0, math.min(level.w - 1, cursor[1] + step[1]))
        local y = math.max(0, math.min(level.h - 1, cursor[2] + step[2]))
        -- Half a move would end between the triangles.
        if level.six and (x ~= cursor[1] + step[1] or y ~= cursor[2] + step[2]) then x, y = cursor[1], cursor[2] end
        if x ~= cursor[1] or y ~= cursor[2] then
            cursor, focus = { x, y }, { x, y }
            sound.play("click")
            listen(x, y)
            touch.keep(cursor)
            if zoom > 1 then followCursor() end
        end
    elseif key == "space" or key == "return" or key == "e" then
        if not useAltar(cursor[1], cursor[2]) and not slideAtCursor(1) then rotateAtCursor(1) end
    elseif key == "q" then
        if not useAltar(cursor[1], cursor[2]) and not slideAtCursor(-1) then rotateAtCursor(-1) end
    elseif knock.on() and queue[1] and (key == "z" or key == "x" or key == "r") then
        return -- the knock is still being answered
    elseif key == "z" and #history > 0 then
        table.insert(future, board())
        sound.undo(level.shapes and "clack" or nil) -- the last sound may have been a step, which goes back differently
        restore(table.remove(history))
    elseif key == "x" and #future > 0 then
        table.insert(history, board())
        sound.play("clack")
        restore(table.remove(future))
    elseif key == "v" and canStep(coming[1]) then
        flow = 1
    elseif key == "c" and canStep(earlier) then
        sound.undo("tick")
        restore(earlier)
        phase, flow = 1, -1
    elseif key == "r" and leadsOut() then
        sound.play("clack")
        if level == OVERWORLD then return enterWorld(world) end
        if SWITCHBOARD.trial and level == SWITCHBOARD then return enterWorld(world, roomIndex) end
        if not secret() and level ~= SWITCHBOARD then kept[world] = { board(), history, future, roomIndex } end
        if SWITCHBOARD.trial then return SWITCHBOARD.enter() end
        enterOverworld()
    elseif key == "r" and not OVERWORLD.untouched() then
        remember()
        sound.play("clack")
        restore(home)
    end
end

-- Where the game is in the window, its scale, and the buttons to draw over it.
function viewport()
    local ww, wh = love.graphics.getDimensions()
    local dpi = love.graphics.getDPIScale()
    local right = touching and { "turn", "m", "escape" } or { "m", "escape" } -- a mouse has a button for each way
    if stepping() then
        table.insert(right, 1, "c")
        table.insert(right, 2, "v")
    end
    local x, y, scale, buttons = touch.layout(ww, wh, W, H, { "z", "x", "r", "/", (finished or next(unlocked) or knows()) and "k" or nil }, right, not fill)
    -- Its place stays empty where K does nothing, so that the others don't move from under a finger.
    for i, b in ipairs(buttons) do if b[1] == "k" and not knows() then table.remove(buttons, i) break end end
    -- Zoomed in, the game still covers all the space it had.
    panX = math.max(W * scale * (1 - zoom), math.min(0, panX))
    panY = math.max(H * scale * (1 - zoom), math.min(0, panY))
    return math.floor((x + panX) * dpi) / dpi, math.floor((y + panY) * dpi) / dpi, scale * zoom / touch.shows(), buttons
end

-- The room tile under a window position, or nil outside the room.
local function tileAt(mx, my)
    local vx, vy, scale = viewport()
    local px, py = (mx - vx) / scale, (my - vy) / scale
    if px < 0 or py < 0 or px >= W * touch.shows() or py >= H * touch.shows() then return end -- what is there can't be seen
    local x, y = math.floor((px - OX) / TILE), math.floor((py - OY) / touch.tall)
    if level.six then x = 2 * math.floor(((px - OX) / TILE - 0.5 - y % 2) / 2 + 0.5) + y % 2 end
    if x >= 0 and x < level.w and y >= 0 and y < level.h then return x, y end
end

-- Move the room with the pointer, by window units. Zoomed in, first the picture moves as far as it can.
function touch.drag(dx, dy)
    if touch.out > 0 then return end
    local _, _, scale = viewport()
    local x, y = panX, panY
    panX, panY = panX + dx, panY + dy
    viewport()
    if not touch.big() then return end
    touch.goal = nil
    touch.place(touch.clamp(touch.at[1] + (dx - panX + x) / scale, touch.at[2] + (dy - panY + y) / scale))
end

function touch.follow(dt)
    OVERWORLD.beckon(dt)
    local goal = touch.goal
    if not goal then return end
    local left, at = math.exp(-dt * 5), touch.at
    local x, y = goal[1] + (at[1] - goal[1]) * left, goal[2] + (at[2] - goal[2]) * left
    if math.abs(x - goal[1]) + math.abs(y - goal[2]) < 0.5 then x, y, touch.goal = goal[1], goal[2], nil end
    touch.place({ x, y })
    if zoom > 1 then followCursor() end
end

-- From when a ripple gets to something out of view until a moment after it ends, or after the altars have opened.
-- A ripple can wait for ever, so zooming in brings the view back (touch.close) until the next one.
function touch.drawBack(dt)
    if not touch.big() then return end
    local far = touch.stay
    for _, change in ipairs(coming[1] and coming or { queue[1] }) do
        far = far or touch.hides(level.altars[change[1]] and level.altars[change[1]].pos or level.nodes[change[1]])
    end
    if not coming[1] and not queue[1] then touch.close = nil end
    if touch.close then far, touch.stay = nil, nil end
    if far and (coming[1] or queue[1] or won and won < IRIS) then touch.stay = time + 1 end
    if touch.stay and time > touch.stay then touch.stay = nil end
    far = touch.stay or touch.wide
    if far and zoom > 1 then
        local left = math.max(0, 1 - dt * 8)
        zoom, panX, panY = zoom < 1.01 and 1 or 1 + (zoom - 1) * left, panX * left, panY * left
    end
    touch.back = math.max(0, math.min(1, touch.back + (far and dt or -dt) * 2.5))
    local out = touch.back * touch.back * (3 - 2 * touch.back)
    if out ~= touch.out then
        touch.out = out
        touch.place(touch.at)
    end
end

-- Where the edge of the screen points to an open altar out of view, or nil.
function touch.rim(altar)
    if not touch.big() or altar.shut or level.show or touch.out > 0 then return end
    local x, y = OX + (altar.pos[1] + 0.5) * TILE, OY + (altar.pos[2] + 0.5) * touch.tall
    if x >= 0 and x < W and y >= 0 and y < H then return end
    return math.max(7, math.min(W - 7, x)), math.max(7, math.min(H - 7, y)), x < 0 and 4 or x >= W and 2 or y < 0 and 1 or 3
end

-- A win has to be seen, but the last turn can be far from any altar.
function touch.toWin()
    if level == OVERWORLD then return end
    for _, altar in ipairs(level.altars) do if not touch.hides(altar.pos) then return end end
    touch.page(level.altars[1].pos)
end

-- Go to the altar that the edge points to here, if it does: the nearest, where one place points to two. Returns whether it did.
function touch.toRim(mx, my)
    local vx, vy, scale = viewport()
    local best, found = math.huge, nil
    -- What turns under the pointer goes first.
    local tx, ty = tileAt(mx, my)
    if wheel.at(tx, ty) then return false end
    for _, p in ipairs(level.pivots) do if p.pos[1] == tx and p.pos[2] == ty then return false end end
    for _, altar in ipairs(level.altars) do
        local x, y = touch.rim(altar)
        if x and math.max(math.abs(vx + x * scale - mx), math.abs(vy + y * scale - my)) < math.max(10 * scale, touching and touch.NEAR or 0) then
            local far = math.abs(OX + altar.pos[1] * TILE - x) + math.abs(OY + altar.pos[2] * touch.tall - y)
            if far < best then best, found = far, altar end
        end
    end
    if not found then return false end
    cursor, focus = { unpack(found.pos) }, { unpack(found.pos) }
    sound.play("click")
    touch.page(cursor)
    return true
end

local function buttonAt(mx, my)
    local _, _, _, buttons = viewport()
    for _, b in ipairs(buttons) do
        if math.abs(mx - b[2]) <= b[4] / 2 and math.abs(my - b[3]) <= b[4] / 2 then return b[1] end
    end
end

-- id: the finger, or "mouse".
local function press(id, name)
    pressed[id] = name
    if name == "turn" then
        holding = false
        turn = -turn
        sound.play("click")
        return
    end
    if name == "escape" then zoomOut() end -- to show the hold
    love.keypressed(name)
end

-- Zoom by a factor, moving what was at ox, oy to nx, ny.
local function zoomAt(ox, oy, nx, ny, factor)
    if level.show then return end -- it would follow the cursor, not what is opening
    touch.lore = nil
    if carry and touch.big() then return end -- the bead would jump to where the pointer is then
    local vx, vy, scale = viewport()
    local far = touch.stay or touch.wide or touch.out > 0
    if touch.big() and (far or zoom == 1 and factor < 1) then
        -- All the way out or back in, and only when it's meant: two fingers are never quite still.
        touch.pull = (time - touch.pulled > 0.3 and 1 or touch.pull) * factor
        touch.pulled = time
        if touch.pull < 0.87 then
            touch.wide, touch.close, touch.pull = true, nil, 1
        elseif touch.pull > 1.15 and (touch.stay or touch.wide) then
            -- What the player points to stays there, and this leaves a ripple that may wait for ever. Nothing jumps, because
            -- from all the way out, the view is the same wherever it came from. From halfway, it goes back there.
            touch.goal = nil
            if touch.out == 1 then
                local part = (1 - 1 / touch.most()) / scale
                touch.place(touch.clamp(OX - (ox - vx) * part, OY - (oy - vy) * part))
            end
            touch.close, touch.wide, touch.stay, touch.pull = true, nil, nil, 1
        end
        return
    end
    local grown = math.max(1, math.min(MAX_ZOOM, zoom * factor)) / zoom
    zoom = zoom * grown
    panX = panX + nx - vx - (ox - vx) * grown
    panY = panY + ny - vy - (oy - vy) * grown
end

local function turnAt(x, y, step)
    if x ~= cursor[1] or y ~= cursor[2] then sound.play("click") end
    cursor, focus = { x, y }, { x, y }
    touch.keep(cursor)
    if not slideAtCursor(step) then rotateAtCursor(step) end
end

-- Where a window position is along a slot, in stops.
local function along(s, mx, my)
    local vx, vy, scale = viewport()
    local p = { ((mx - vx) / scale - OX) / TILE - 0.5, ((my - vy) / scale - OY) / TILE - 0.5 }
    local axis, at = s.stops[1][1] == s.stops[2][1] and 2 or 1, 1
    for k = 1, #s.stops - 1 do
        local a, b = s.stops[k][axis], s.stops[k + 1][axis]
        at = at + math.max(0, math.min(1, (p[axis] - a) / (b - a)))
    end
    return at
end

-- How far round its middle a window position is, in places from the top.
function wheel.along(w, mx, my)
    local vx, vy, scale = viewport()
    local x, y = (mx - vx) / scale - OX - (w.pos[1] + 0.5) * TILE, (my - vy) / scale - OY - (w.pos[2] + 0.5) * touch.tall
    return math.atan2(x, -y) / math.pi * 3
end

-- If the view has moved since the last time, what is held stays where it is, under a pointer that is now elsewhere.
-- at: where it is. along: where the pointer is, in the same measure.
function wheel.hold(at, along)
    local _, _, scale = viewport()
    local view = OX .. " " .. OY .. " " .. scale
    if carry.view and carry.view ~= view then carry.off = at - along end
    carry.view = view
end

-- It turns as the pointer goes round its middle, place by place, until something is in the way or a ripple starts.
function wheel.drag(mx, my)
    local i, n = carry.wheel, carry.n
    wheel.hold(wheel[i], wheel.along(level.wheels[i], mx, my))
    local function left() return (wheel.along(level.wheels[i], mx, my) + carry.off - dirs[n] + 3) % 6 - 3 end
    carry.slipped = true
    while math.abs(left()) > 0.5 do
        local step = left() > 0 and 1 or -1
        if not graph.turns(level, i, dirs[n], step) then break end
        if not carry.saved then
            remember()
            carry.saved = true
        end
        wheel.turn(i, step)
        if coming[1] then return end
    end
    wheel[i] = dirs[n] + math.max(graph.turns(level, i, dirs[n], -1) and -1 or -BUMP, math.min(graph.turns(level, i, dirs[n], 1) and 1 or BUMP, left()))
end

-- Take hold of the bead on a tile, if there is one. It moves once the pointer has, so that a tap is still a tap.
local function grab(id, x, y, mx, my)
    if coming[1] then return end
    for i, s in ipairs(level.sliders or {}) do
        local pos, at = level.nodes[s.node], dirs[#level.pivots + i]
        if pos[1] == x and pos[2] == y then
            carry = { i = i, n = #level.pivots + i, pos = pos, id = id, x = mx, y = my, home = at, off = at - along(s, mx, my), future = future }
            wheel.hold()
            return true
        end
    end
    for i, w in ipairs(level.wheels or {}) do
        for _, r in ipairs(w.runes) do
            local pos, at = level.nodes[r.node], dirs[wheel.n(i)]
            if pos[1] == x and pos[2] == y then
                carry = { wheel = i, n = wheel.n(i), pos = pos, id = id, x = mx, y = my, home = at, off = at - wheel.along(w, mx, my), future = future }
                wheel.hold()
                return true
            end
        end
    end
end

-- The bead follows the pointer as far as its way is free, and everything else sees it at the nearest stop.
local function drag(mx, my)
    if carry.wheel then
        wheel.drag(mx, my)
        if coming[1] then drop() end
        return
    end
    local i, s, n = carry.i, level.sliders[carry.i], carry.n
    carry.slipped = true
    local low, high = dirs[n], dirs[n]
    while s.stops[low - 1] and graph.free(level, i, low, low - 1) do low = low - 1 end
    while s.stops[high + 1] and graph.free(level, i, high, high + 1) do high = high + 1 end
    wheel.hold(beads[i] or dirs[n], along(s, mx, my))
    local at = along(s, mx, my) + carry.off
    beads[i] = math.max(math.max(1, low - BUMP), math.min(math.min(#s.stops, high + BUMP), at))
    local to = math.max(low, math.min(high, math.floor(at + 0.5)))
    if to == dirs[n] then return end
    if not carry.saved then
        remember()
        carry.saved = true
    end
    slideTo(i, to)
    cursor, focus = { unpack(s.stops[dirs[n]]) }, { unpack(s.stops[dirs[n]]) }
    sound.play("clack")
    if coming[1] then drop() end
end

local function pointAt(x, y)
    if level.show then return end
    -- All of an open door lights up, and all of the round mouth sounds.
    local door, maw = OVERWORLD.doorAt(x, y), level.maw
    if door then
        x, y = door.pos[1], door.pos[2]
    elseif maw and x and math.abs(x - maw[1]) <= (level.six and 2 or 1) and math.abs(y - maw[2]) <= 1 then
        x, y = maw[1], maw[2]
    end
    local tile = x and x .. "," .. y
    if tile ~= hover and x then listen(x, y) end
    if tile ~= hover then focus = x and { x, y } end
    hover = tile
end

function love.mousepressed(mx, my, button, istouch)
    if istouch then return end -- see love.touchpressed
    local name = buttonAt(mx, my)
    if name then
        if button == 1 then press("mouse", name) end
        return
    end
    holding = false
    if won and won ~= IRIS then return end
    if skipName() then return end
    if touch.lore then touch.lore = nil return end -- it may hide what was pressed
    hideControls()
    local x, y = tileAt(mx, my)
    -- Zoomed in, or in a big room, a drag that doesn't start on a pivot moves the room.
    dragging = zoom > 1 or touch.big()
    for _, p in ipairs(level.pivots) do
        if button <= 2 and p.pos[1] == x and p.pos[2] == y then dragging = false end
    end
    for _, w in ipairs(level.wheels or {}) do
        if button <= 2 and w.pos[1] == x and w.pos[2] == y then dragging = false end
    end
    if carry then drop() end
    if button == 1 and grab("mouse", x, y, mx, my) then
        dragging = false
        return
    end
    -- In a big room, wait to see whether this is a drag, which must not go through a door.
    if dragging and touch.big() then touch.click = { mx, my } return end
    if button <= 2 and x and not useAltar(x, y) then turnAt(x, y, button == 2 and -1 or 1) end
end

function love.mousereleased(mx, my, button, istouch)
    if istouch then return end
    dragging = false
    if touch.click then
        touch.click = nil
        if button > 2 or won and won ~= IRIS or touch.toRim(mx, my) then return end
        local x, y = tileAt(mx, my)
        if x and not useAltar(x, y) then turnAt(x, y, button == 2 and -1 or 1) end
    end
    if button == 1 and carry and carry.id == "mouse" then
        local pos, slipped = carry.pos, carry.slipped
        drop()
        if not slipped then turnAt(pos[1], pos[2], 1) end
    end
    if button == 1 then pressed.mouse = nil end
end

-- Letting go outside the window may never be heard of, and the erase button must not stay held.
function love.focus(focused)
    if focused then return end
    pressed, dragging, touch.click = {}, false, nil
    if carry then drop() end
end

function love.mousemoved(mx, my, dx, dy, istouch)
    if istouch then return end
    local name = buttonAt(mx, my)
    if name ~= pressed.mouse then pressed.mouse = nil end
    if won and won ~= IRIS or entered < TITLE then return end
    if carry and carry.id == "mouse" then
        if carry.slipped or math.max(math.abs(mx - carry.x), math.abs(my - carry.y)) > 3 then drag(mx, my) end
    elseif dragging then
        local from = touch.click
        if from and math.max(math.abs(mx - from[1]), math.abs(my - from[2])) <= 3 then return end
        touch.click = nil
        touch.drag(dx, dy)
    elseif name then
        pointAt()
    else
        pointAt(tileAt(mx, my))
    end
end

function love.wheelmoved(_, dy)
    if won and won ~= IRIS or entered < TITLE then return end
    if love.system.getOS() == "Web" then dy = dy / 60 end -- browsers count pixels, not notches, and trackpads only a few
    local mx, my = love.mouse.getPosition()
    zoomAt(mx, my, mx, my, 1.2 ^ math.max(-1, math.min(1, dy)))
end

-- The tile a finger means: the one under it or, if that has nothing to point at, the nearest close by that does.
local function tileNear(mx, my)
    local vx, vy, scale = viewport()
    local x, y = tileAt(mx, my)
    local best, bx, by = touch.NEAR, x, y
    local function try(pos)
        if pos[1] == x and pos[2] == y then best, bx, by = -1, x, y end
        local dx = vx + (OX + (pos[1] + 0.5) * TILE) * scale - mx
        local dy = vy + (OY + (pos[2] + 0.5) * touch.tall) * scale - my
        local far = math.sqrt(dx * dx + dy * dy)
        if far < best then best, bx, by = far, pos[1], pos[2] end
    end
    for _, pos in pairs(level.nodes) do try(pos) end
    for _, altar in ipairs(level.altars) do try(altar.pos) end
    for _, p in ipairs(level.pivots) do try(p.pos) end
    for _, s in ipairs(level.sliders or {}) do for _, pos in ipairs(s.stops) do try(pos) end end
    for _, w in ipairs(level.wheels or {}) do
        try(w.pos)
        for k = 1, 6 do try(graph.rim(w, k)) end
    end
    return bx, by
end

-- One finger points, and turns a pivot if it is a tap. Zoomed in, or in a big room, it moves the room about. Two fingers zoom.
function love.touchpressed(id, x, y)
    touching, fill = true, true
    local name = buttonAt(x, y)
    if name then return press(id, name) end
    holding, tap = false, nil
    table.insert(fingers, { id, x, y })
    if carry then drop() end
    if won and won ~= IRIS or skipName() or fingers[2] then return end
    if touch.lore then touch.lore = nil return end
    tap = { x, y, love.timer.getTime(), id }
    local tx, ty = tileNear(x, y)
    pointAt(tx, ty)
    grab(id, tx, ty, x, y)
end

function love.touchmoved(id, x, y)
    local a, b = fingers[1], fingers[2]
    local f = a and a[1] == id and a or b and b[1] == id and b
    if not f then return end
    local function spread()
        if not b then return a[2], a[3], 1 end
        return (a[2] + b[2]) / 2, (a[3] + b[3]) / 2, math.max(1, math.sqrt((a[2] - b[2]) ^ 2 + (a[3] - b[3]) ^ 2))
    end
    if tap and not b then
        if math.abs(x - tap[1]) <= SLIP and math.abs(y - tap[2]) <= SLIP then return end
        tap = nil
    end
    local ox, oy, before = spread()
    f[2], f[3] = x, y
    if won and won ~= IRIS or entered < TITLE then return end
    if carry and carry.id == id then return drag(x, y) end
    if not b and zoom == 1 and not touch.big() then return pointAt(tileNear(x, y)) end
    local nx, ny, after = spread()
    if not b then return touch.drag(nx - ox, ny - oy) end
    zoomAt(ox, oy, nx, ny, after / before)
end

function love.touchreleased(id, x, y)
    pressed[id] = nil
    if carry and carry.id == id then drop() end
    for i, f in ipairs(fingers) do
        if f[1] == id then table.remove(fingers, i) break end
    end
    if tap and tap[4] == id then
        local tx, ty = tileNear(tap[1], tap[2])
        if love.timer.getTime() - tap[3] < TAP then
            if (not won or won == IRIS) and not touch.toRim(tap[1], tap[2]) and tx and not useAltar(tx, ty) then turnAt(tx, ty, turn) end
        end
        tap = nil
    end
    if not fingers[1] then hover = nil end -- what was pointed at stays lit, out from under the finger
end

function love.resize()
    zoomOut()
end

local function center(pos)
    return OX + pos[1] * TILE + TILE / 2, OY + pos[2] * touch.tall + touch.tall / 2
end

-- 0 or 1, fixed for each seed and animation frame. Never the same in all three frames, because holding still
-- means something: see drawRune.
local function jitter(seed)
    local n = math.sin(seed * 12.9898) * 43758.5453
    local pattern = 1 + math.floor((n - math.floor(n)) * 6) -- 1 to 6: a bit per frame, never all alike
    return math.floor(pattern / 2 ^ frame) % 2
end

-- By the place in the room, not on the screen, or what holds still would seem to move as a big room scrolls.
local function wobble(x, y)
    local rx, ry = x - touch.dx, y - touch.dy
    return x + jitter(rx * 3 + ry), y + jitter(rx + ry * 5)
end

-- A straight, chunky line.
local function line(px, py, x, y, color, size)
    local n = math.max(1, math.ceil(math.max(math.abs(x - px), math.abs(y - py))))
    for s = 0, n do
        local t = s / n
        local bx, by = px + (x - px) * t, py + (y - py) * t
        local lit = false
        for _, altar in ipairs(pulse > 0 and level.altars or {}) do
            local ax, ay = center(altar.pos)
            lit = lit or (bx - ax) ^ 2 + (by - ay) ^ 2 < pulse ^ 2
        end
        love.graphics.setColor(lit and WHITE or color)
        love.graphics.rectangle("fill", math.floor(bx - size / 2 + 0.5),
            math.floor(by - size / 2 + 0.5), size, size)
    end
end

-- Every shape is a chunky line through these points, with each corner wobbling a pixel.
local function stroke(points, color, size)
    local px, py
    for i = 1, #points, 2 do
        local x, y = wobble(points[i], points[i + 1])
        if px then line(px, py, x, y, color, size or 2) end
        px, py = x, y
    end
end

local GLYPH = {
    [1] = function(x, y, c) stroke({ x, y, x, y }, c, 4) end,
    [2] = function(x, y, c) stroke({ x, y - 6, x + 6, y, x, y + 6, x - 6, y, x, y - 6 }, c) end,
    [4] = function(x, y, c) stroke({ x - 8, y - 8, x + 8, y - 8, x + 8, y + 8, x - 8, y + 8, x - 8, y - 8 }, c) end,
    [8] = function(x, y, c)
        for _, s in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
            stroke({ x + s[1] * 7, y + s[2] * 11, x + s[1] * 11, y + s[2] * 11, x + s[1] * 11, y + s[2] * 7 }, c)
        end
    end,
}

local function drawRing(x, y, color)
    love.graphics.setColor(color)
    for i = 0, 7 do
        local a = i * math.pi / 4 + frame * 0.12
        love.graphics.rectangle("fill", math.floor(x + math.cos(a) * 6), math.floor(y + math.sin(a) * 6), 2, 2)
    end
end

-- In a solved room the runes that can change hop, neighbors in turn. The ones that can't still hold still.
local function hop(name)
    local pos = level.nodes[name]
    if won ~= IRIS or not pos or not live[name] then return 0 end
    local since = (rest - (pos[1] + pos[2]) % 2 * OFFBEAT) % SWING
    return since < 0.25 and math.floor(math.sin(math.pi * since / 0.25) * 4 + 0.5) or 0
end

-- paired: layers to draw faded, because their twins cancel them.
local function drawRune(name, x, y, paired)
    y = y - hop(name)
    local f = flash[name]
    local flashing = f and f.t > 0
    local moving = frame
    if level.nodes[name] and not live[name] then frame = 0 end -- runes that can never change hold still; altars always can
    if shown[name] == 0 and (not flashing or f.new) then drawRing(x, y, flashing and WHITE or look.grey) end
    for _, layer in ipairs({ 1, 2, 4, 8 }) do
        if flashing and graph.has(f.bits, layer) then
            GLYPH[layer](x, y, WHITE)
        elseif graph.has(shown[name], layer) then
            GLYPH[layer](x, y, graph.has(paired or 0, layer) and look.grey or LAYER_COLOR[layer])
        end
    end
    frame = moving
end

-- Small shapes are fixed bitmaps, because the wobble would make them unreadable.
local ICON = {
    lore = { -- a rune, looking at two others
        "...###...",
        "...###...",
        "...###...",
        "...#.#...",
        "..#...#..",
        ".#.....#.",
        "###...###",
        "#.#...#.#",
        "###...###",
    },
    Q = { ".###.", "#...#", "#.#.#", "#..#.", ".##.#" },
    E = { "#####", "#....", "####.", "#....", "#####" },
    Z = { "#####", "...#.", "..#..", ".#...", "#####" },
    W = { "#...#", "#...#", "#.#.#", "##.##", "#...#" },
    X = { "#...#", ".#.#.", "..#..", ".#.#.", "#...#" },
    A = { ".###.", "#...#", "#####", "#...#", "#...#" },
    S = { ".####", "#....", ".###.", "....#", "####." },
    D = { "####.", "#...#", "#...#", "#...#", "####." },
    C = { ".####", "#....", "#....", "#....", ".####" },
    V = { "#...#", "#...#", "#...#", ".#.#.", "..#.." },
    R = { "####.", "#...#", "####.", "#..#.", "#...#" },
    ["/"] = { "....#", "...#.", "..#..", ".#...", "#...." },
    M = { "#...#", "##.##", "#.#.#", "#...#", "#...#" },
    clockwise = {
        "..####..#",
        ".#....#.#",
        "#......##",
        "#....####",
        "#........",
        "#.......#",
        "#.......#",
        ".#.....#.",
        "..#####..",
    },
    undo = {
        "..#......",
        ".#.......",
        "########.",
        ".#......#",
        "..#.....#",
        "........#",
        "...#####.",
    },
    reset = {
        "#...#...#",
        "#..##..##",
        "#.###.###",
        "#########",
        "#.###.###",
        "#..##..##",
        "#...#...#",
    },
    step = {
        "##.#.....",
        "##.###...",
        "##.#####.",
        "##.######",
        "##.#####.",
        "##.###...",
        "##.#.....",
    },
    globe = {
        "...##ooo...",
        "..###oo##..",
        ".####ooo##.",
        "#####oo####",
        "o###oo#####",
        "oo##ooo####",
        "ooo##ooo##o",
        "oo####oo##o",
        ".o####oo#o.",
        "..###oooo..",
        "...#oooo...",
    },
    speaker = {
        "...#...#.",
        "..##.#..#",
        "####..#.#",
        "####..#.#",
        "####..#.#",
        "..##.#..#",
        "...#...#.",
    },
    muted = {
        "...#.....",
        "..##.....",
        "####.#.#.",
        "####..#..",
        "####.#.#.",
        "..##.....",
        "...#.....",
    },
    bomb = {
        ".....##..",
        "....#..#.",
        "...###...",
        "..#####..",
        ".#..####.",
        ".#.#####.",
        ".#######.",
        "..#####..",
        "...###...",
    },
    Esc = {
        "###.###.###",
        "#...#...#..",
        "##..###.#..",
        "#.....#.#..",
        "###.###.###",
    },
}

-- "#" is drawn in the color, and "o" is dim.
local function drawIcon(name, x, y, color, mirrored)
    local rows = ICON[name]
    local w, h = #rows[1], #rows
    for row, line in ipairs(rows) do
        for col = 1, w do
            local from = mirrored and w + 1 - col or col
            local dot = line:sub(from, from)
            if dot ~= "." then
                love.graphics.setColor(dot == "#" and color or DIM)
                love.graphics.rectangle("fill", x + col - (w + 1) / 2, y + row - (h + 1) / 2, 1, 1)
            end
        end
    end
end

-- A bridge through tile positions, stopping short of the last one with an arrowhead.
local function drawBridge(tiles, color, gap)
    local points = {}
    for _, pos in ipairs(tiles) do
        local x, y = center(pos)
        table.insert(points, x)
        table.insert(points, y)
    end
    local n = #points
    local dx, dy = points[n - 1] - points[n - 3], points[n] - points[n - 2]
    local len = math.sqrt(dx * dx + dy * dy)
    dx, dy = dx / len, dy / len
    local x, y = points[n - 1] - dx * gap, points[n] - dy * gap
    points[n - 1], points[n] = x, y
    stroke(points, color)
    -- The head is a fan of lines from its tip, a pixel apart at most, so that wobbling can't open a gap.
    local lx, ly = wobble(x - dx * 5 - dy * 4, y - dy * 5 + dx * 4)
    local rx, ry = wobble(x - dx * 5 + dy * 4, y - dy * 5 - dx * 4)
    x, y = wobble(x, y)
    for i = 0, 10 do
        line(x, y, lx + (rx - lx) * i / 10, ly + (ry - ly) * i / 10, color, 2)
    end
end

-- A pulse carries a change up an arrow, from what a rune or altar looks at to the rune or altar itself.
-- tiles: the arrow, from its owner. from: how far short of the far end its tail waits. to: how far short of the owner its
-- nose stops.
local function drawPulse(tiles, along, from, to)
    local points, total, slant = {}, 0, 1
    for i, pos in ipairs(tiles) do
        local x, y = center(pos)
        local last = points[i - 1]
        if last then
            local dx, dy = math.abs(x - last[1]), math.abs(y - last[2])
            local length = math.sqrt(dx ^ 2 + dy ^ 2)
            total, slant = total + length, length / math.max(dx, dy) -- a slanted line covers more ground per pixel
        end
        points[i] = { x, y, total }
    end
    local start = math.max(to + 8, total - from - 9 * slant) -- even a short arrow leaves some way to go
    -- While it waits, it keeps straining to go: a nudge the way it will travel, twice a second, after a moment's rest.
    -- It sets off from wherever that had got to.
    local nudge = math.max(0, -math.sin(strain * 4 * math.pi)) * math.min(5, (start - to) / 3)
    local head = start + (to - start) * along - nudge * (1 - along)
    -- A black edge first, to stand out from a white arrow. An altar's arrow is so short that it would eat the head.
    for edge = queue[1] and 0 or 2, 0, -2 do
        love.graphics.setColor(edge > 0 and { 0, 0, 0 } or WHITE)
        for back = 0, 17 do
            -- A nose, a body and a tail. The tail stays tucked in, clear of the arrowhead, until the pulse moves.
            local size = back < 2 and 2 or back < 4 and 4 or back < 9 and 6 or back < 13 and 4 or 2
            local at = math.min(head + back * slant, start + (9 - size / 2) * slant)
            size = size + edge
            for i = 2, #points do
                local a, b = points[i - 1], points[i]
                if at >= a[3] and at < b[3] then
                    local k = (at - a[3]) / (b[3] - a[3])
                    love.graphics.circle("fill", math.floor(a[1] + (b[1] - a[1]) * k + 0.5),
                        math.floor(a[2] + (b[2] - a[2]) * k + 0.5), size / 2)
                end
            end
        end
    end
end

-- An arrow that hits nothing: a stub from `a` to `b` pixels out. Dots lead on to where a rune could slide into view.
local function drawStub(x, y, a, b, dir, stop, color)
    local dx, dy = unpack(graph.STEP[dir])
    local ex, ey = center(stop or { 0, 0 })
    local far = math.max(math.abs(ex - x), math.abs(ey - y))
    if level.six then
        far = math.sqrt((ex - x) ^ 2 + (ey - y) ^ 2)
        local len = math.sqrt((dx * TILE) ^ 2 + (dy * touch.tall) ^ 2)
        dx, dy = dx * TILE / len, dy * touch.tall / len
    elseif dx ~= 0 and dy ~= 0 then
        a, b = math.floor(a * 0.8), math.floor(b * 0.8) -- a slanted pixel goes further
    end
    stroke({ x + dx * a, y + dy * a, x + dx * b, y + dy * b }, color)
    if not stop then return end
    love.graphics.setColor(color)
    for at = 0, far - b - 4, 6 do -- from the far end, to land on the slot's own dot
        local px, py = wobble(ex - dx * at, ey - dy * at)
        love.graphics.rectangle("fill", px - 1, py - 1, 2, 2)
    end
end

-- A pivot that reaches further has a spike for each way that it can point.
local function drawPivot(x, y, color, pivot)
    love.graphics.setColor(color)
    for _, way in ipairs(pivot and pivot.reach and graph.ways(pivot) or {}) do
        local step = graph.STEP[way]
        local far = step[1] ~= 0 and step[2] ~= 0 and 5 or 7
        if level.six then
            step, far = { step[1] / 2, step[2] * 0.87 }, 7
        end
        love.graphics.rectangle("fill", math.floor(x + step[1] * far - 0.5), math.floor(y + step[2] * far - 0.5), 2, 2)
    end
    love.graphics.circle("fill", x, y, 5)
    love.graphics.setColor(look.dark)
    love.graphics.circle("fill", x, y, 2)
end

-- Where a slider's bead is drawn: on its slot, but for how far it leans.
local function beadAt(i)
    local at, lean = beadOn(i), beads.leans and beads.leans[i] or { 0, 0 }
    return { at[1] + lean[1], at[2] + lean[2] }
end

-- What a rune slides in: a slot with a dot at each stop, narrower than the ring, to leave room for everything else.
-- It never changes, so it is grey and holds still.
function wheel.drawSlots()
    love.graphics.setLineStyle("rough")
    love.graphics.setLineWidth(2)
    for _, style in ipairs({ "fill", "line" }) do
        love.graphics.setColor(style == "fill" and look.dark or look.grey)
        -- Each has its whole outline, even where two cross, or it would look as if a rune could turn the corner.
        for _, s in ipairs(level.sliders or {}) do
            local x1, y1 = center(s.stops[1])
            local x2, y2 = center(s.stops[#s.stops])
            love.graphics.rectangle(style, x1 - 7, y1 - 7, x2 - x1 + 14, y2 - y1 + 14, 7)
        end
    end
    for _, s in ipairs(level.sliders or {}) do
        for _, pos in ipairs(s.stops) do
            local x, y = center(pos)
            love.graphics.rectangle("fill", x - 1, y - 1, 2, 2)
        end
    end
end

-- Where each rune of a wheel is drawn, by name: a place in the room, between tiles while it turns. One in the middle (its
-- `hub`) gets the same orange ring, in place of the wheel's own.
function wheel.places()
    local all, size = {}, wheel.size()
    for i, w in ipairs(level.wheels or {}) do
        for _, r in ipairs(w.runes) do
            local at = r.place + wheel[i] - 1
            local angle = (at - 0.5) * math.pi / 3
            all[r.node] = { w.pos[1] + math.sin(angle) * w.r * 2 * size, w.pos[2] - math.cos(angle) * w.r * 2 / math.sqrt(3) * size }
        end
        if w.hub then all[w.hub] = w.pos end
    end
    return all
end

-- A round slot, like a slider's.
-- How much of a wheel has grown out of its middle, on the switchboard. It overshoots a little, and springs back.
function wheel.size()
    local t = level == SWITCHBOARD and wheel.born and math.min(1, (time - wheel.born) / 0.7) or 1
    return 1 + 2.7 * (t - 1) ^ 3 + 1.7 * (t - 1) ^ 2
end

function wheel.drawRims()
    love.graphics.setLineStyle("rough")
    for _, w in ipairs(level.wheels or {}) do
        local x, y = center(w.pos)
        love.graphics.setLineWidth(18)
        love.graphics.setColor(look.dark)
        love.graphics.circle("line", x, y, w.r * TILE * 2 * wheel.size(), 96)
    end
    -- Each has its whole outline, even where two cross, like the slots of sliders.
    for _, w in ipairs(level.wheels or {}) do
        local x, y = center(w.pos)
        love.graphics.setColor(w.hub and look.paint or look.grey) -- darker where arrows run right along it
        love.graphics.setLineWidth(2)
        for side = -8, 8, 16 do love.graphics.circle("line", x, y, w.r * TILE * 2 * wheel.size() + side, 96) end
        for k = 1, wheel.size() == 1 and 6 or 0 do
            local px, py = center(graph.rim(w, k))
            love.graphics.rectangle("fill", px - 1, py - 1, 2, 2)
        end
    end
end

-- The middle, like a pivot, with a stub towards each rune. Lines all the way out would look like arrows.
function wheel.drawHubs(color)
    for i, w in ipairs(level.wheels or {}) do
        if not w.hub then
            local x, y = center(w.pos)
            love.graphics.setLineStyle("rough")
            love.graphics.setLineWidth(2)
            love.graphics.setColor(look.grey)
            for _, r in ipairs(w.runes) do
                local angle = (r.place + wheel[i] - 1.5) * math.pi / 3
                love.graphics.line(x + math.sin(angle) * 8, y - math.cos(angle) * 8, x + math.sin(angle) * 14, y - math.cos(angle) * 14)
            end
            love.graphics.setColor(color)
            love.graphics.circle("fill", x, y, 7)
            love.graphics.setColor(look.dark)
            love.graphics.circle("fill", x, y, 4)
        end
    end
end

-- What holds a rune that slides: an orange ring like a pivot's, big enough for a rune.
function wheel.drawBead(x, y, color)
    love.graphics.setColor(look.dark)
    love.graphics.circle("fill", x, y, 9)
    local points = {}
    for i = 0, 12 do
        points[2 * i + 1] = math.floor(x + math.cos(i * math.pi / 6) * 8.5 + 0.5)
        points[2 * i + 2] = math.floor(y + math.sin(i * math.pi / 6) * 8.5 + 0.5)
    end
    stroke(points, color)
end

-- The cursor: four ticks pointing in from `reach` pixels out, which breathe. Corners belong to altars.
local function drawCursor(x, y, reach, length)
    love.graphics.setColor(WHITE)
    reach = reach + math.floor(time * 2.5) % 2
    for _, s in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
        for i = 0, length - 1 do
            love.graphics.rectangle("fill", x + s[1] * (reach - i) - 1, y + s[2] * (reach - i) - 1, 2, 2)
        end
    end
end

-- A bomb with a lit fuse, for erasing the save.
local function drawBomb(x, y)
    drawIcon("bomb", x, y, WHITE)
    love.graphics.setColor(frame == 1 and GOLD or ORANGE)
    love.graphics.rectangle("fill", x + 3, y - 3, 1, 1)
    if frame == 0 then
        love.graphics.rectangle("fill", x + 4, y - 4, 1, 1)
    elseif frame == 1 then
        love.graphics.rectangle("fill", x + 4, y - 2, 1, 1)
        love.graphics.rectangle("fill", x + 4, y - 4, 1, 1)
    else
        love.graphics.rectangle("fill", x + 5, y - 3, 1, 1)
        love.graphics.rectangle("fill", x + 3, y - 5, 1, 1)
    end
end

-- hold: fill the key over and over, to show that it takes a hold and not a press.
local function drawKey(letter, x, y, hold)
    local half = hold and 8 or 6
    if hold then
        love.graphics.setColor(DIM)
        love.graphics.rectangle("fill", x - half, y - 6, math.floor(math.min(1, time / 2 % 1.25) * 2 * half), 12)
    end
    stroke({ x - half, y - 6, x + half, y - 6, x + half, y + 6, x - half, y + 6, x - half, y - 6 }, KEYCAP, 1)
    if letter then drawIcon(letter, x, y, WHITE) end
end

-- side: -1 lights the left button, 1 the right.
function wheel.drawMouse(side, x, y)
    love.graphics.setColor(ORANGE)
    love.graphics.rectangle("fill", side < 0 and x - 4 or x + 1, y - 7, 4, 6)
    stroke({ x - 5, y - 7, x + 5, y - 7, x + 5, y + 7, x - 5, y + 7, x - 5, y - 7 }, KEYCAP, 1)
    stroke({ x - 5, y - 1, x + 5, y - 1 }, KEYCAP, 1)
    stroke({ x, y - 7, x, y - 1 }, KEYCAP, 1)
end

-- Nimbaba, the script the names are written in, is made up but consistent. Every letter hangs a stem from the word's
-- top line, and its number (A is 1) says which of these strokes it has, layered like the runes.
local LETTER = {
    [1] = { { 3, 4 }, { 2, 4 }, { 1, 4 }, { 1, 5 } },
    [2] = { { 5, 4 }, { 6, 4 }, { 7, 4 }, { 7, 3 } },
    [4] = { { 3, 7 }, { 2, 8 }, { 1, 9 } },
    [8] = { { 5, 7 }, { 6, 8 }, { 7, 9 } },
    [16] = {}, -- a gap in the stem
}

-- solid: how many of the pixels to draw, 0 to 1, so that words can scatter in and out.
local function drawLetter(char, x, y, size, solid, color)
    love.graphics.setColor(color or WHITE)
    local function dot(col, row)
        local n = math.sin((x + col) * 12.9898 + row * 78.233) * 43758.5453
        if n - math.floor(n) < solid then
            love.graphics.rectangle("fill", x + col * size, y + row * size, size, size)
        end
    end
    local number = char:byte() - 64
    for col = 0, 7 do dot(col, 1) end
    for row = 2, 9 do
        if not (graph.has(number, 16) and (row == 5 or row == 6)) then dot(4, row) end
    end
    for layer, dots in pairs(LETTER) do
        if graph.has(number, layer) then
            for _, d in ipairs(dots) do dot(d[1], d[2] + jitter(x + layer)) end
        end
    end
end

-- Without a place, it goes in the middle.
local function drawScript(text, size, solid, color, x, y)
    x, y = x or W / 2 - #text * size * 4, y or H / 2 - size * 5
    for char in text:upper():gmatch(".") do
        if char ~= " " then drawLetter(char, x, y, size, solid, color) end
        x = x + size * 8
    end
end

-- Which room this is, scratched like days on a wall. The secret one is outside the order, so it has none.
local function tally()
    return level == rooms[roomIndex] and roomIndex or 0
end

-- shade: the color of each scratch, if they differ.
local function drawTally(count, x, y, size, color, shade)
    local function scratch(x1, y1, x2, y2)
        x1, y1, x2, y2 = x + x1 * size, y + y1 * size, x + x2 * size, y + y2 * size
        -- Small ones keep still, or they are hard to count.
        if size > 1 then stroke({ x1, y1, x2, y2 }, color, size) else line(x1, y1, x2, y2, color, size) end
    end
    for i = 0, count - 1 do
        local left, nth = math.floor(i / 5) * 17, i % 5
        color = shade and shade(i + 1) or color
        if nth < 4 then
            scratch(left + 2 + nth * 3, 0, left + 2 + nth * 3, 8)
        else
            scratch(left, 6, left + 13, 2)
        end
    end
end

-- The room's name and number, small, for players who want to crack the script or say where they are.
local function drawSign()
    -- In the overworld, each altar has the rooms done in its world. White is the one it leads to.
    if level == OVERWORLD then
        for _, altar in ipairs(level.altars) do
            if altar.world and not altar.shut then
                local x, y = center(altar.pos)
                local at, done = places[altar.world], level.progress[altar.world].done
                local count = math.max(at, done)
                drawTally(count, math.floor(x - (math.ceil(count / 5) * 17 - 4) / 2), y + 40, 1, nil, function(i) return i == at and WHITE or KEYCAP end)
            end
        end
        return
    end
    if level == SWITCHBOARD then return SWITCHBOARD.draw() end
    if not level.name then return end
    local x, y = unpack(level.sign or { 3, 175 })
    if tally() > 0 then drawTally(tally(), x, y, 1, look.sign) else y = y - 12 end
    drawScript(level.name, 1, 1, look.sign, x, y + 12)
end

-- The one place letters appear: keycaps, briefly, in the very first room or when a key that does nothing is pressed.
local function drawControls()
    if touching then return end
    local away = math.max(time - helpUntil, won and won ~= IRIS and won or 0) * 4
    if away >= 1 then return end
    local y = CONTROLS_Y + math.floor(math.max(0, away) * 40)
    love.graphics.setColor(0, 0, 0)
    love.graphics.rectangle("fill", 8, y - 17, 304, 34)
    stroke({ 8, y - 17, 312, y - 17, 312, y + 17, 8, y + 17, 8, y - 17 }, DIM, 1)
    drawKey("W", 32, y - 7)
    drawKey("A", 19, y + 6)
    drawKey("S", 32, y + 6)
    drawKey("D", 45, y + 6)
    drawCursor(64, y, 7, 3)

    -- Rooms that can be stepped have more keys to fit in.
    local mid, gap = stepping() and 119 or 137, stepping() and 13 or 15
    drawKey("Q", mid - 14 - 2 * gap, y)
    wheel.drawMouse(1, mid - 14 - gap, y)
    drawIcon("clockwise", mid - 14, y, ORANGE, true)
    drawPivot(mid, y, ORANGE)
    drawIcon("clockwise", mid + 14, y, ORANGE)
    wheel.drawMouse(-1, mid + 14 + gap, y)
    drawKey("E", mid + 14 + 2 * gap, y)

    if stepping() then
        drawKey("C", 212, y - 7)
        drawIcon("step", 226, y - 7, WHITE, true)
        drawKey("V", 212, y + 6)
        drawIcon("step", 226, y + 6, WHITE)
    end
    local undo = stepping() and 180 or 207
    drawKey("Z", undo, y - 7)
    drawIcon("undo", undo + 14, y - 7, WHITE)
    drawKey("X", undo, y + 6)
    drawIcon("undo", undo + 14, y + 6, WHITE, true)

    drawKey("R", 243, y - 7)
    OVERWORLD.drawWay(257, y - 7, WHITE, true)
    drawKey("M", 243, y + 6)
    drawIcon("speaker", 257, y + 6, WHITE)

    drawKey("Esc", 281, y - 7, true)
    drawBomb(298, y - 7)
    local lore = knows() and 272 or 281 -- makes room for one more key
    drawKey("/", lore, y + 6)
    drawIcon("lore", lore + 14, y + 6, WHITE)
    if knows() then
        drawKey(nil, 301, y + 6)
        drawLetter("K", 297, y + 1, 1, 1)
    end
end

-- One grey example with every rune that the player has met, each looking at all the smaller ones. A new one joins it, and the
-- others stay where they were, until the square completes a pentagram. It is one graph and not a list of recipes, as the player is meant to work those out.
touch.LORE = { [0] = { 60, 0 }, { 117, 41 }, { 95, 108 }, { 25, 108 }, { 3, 41 } }
function touch.known()
    local most = 1
    for name in pairs(level.nodes) do most = math.max(most, shown[name] or 0) end -- some are made before a room shows them
    local all = SWITCHBOARD.count()
    for i = 1, math.max(all[1].reach, world == 1 and roomIndex or 1) do
        for _, value in pairs((graph.evaluate(WORLDS[1].rooms[i], graph.start(WORLDS[1].rooms[i])))) do most = math.max(most, value) end
    end
    -- Only the last bosses go past the square.
    return math.max(most, all[4].over and 5 or 0, all[5].over and 8 or 0)
end

-- Where the panel's runes are: as above, and with more of them round a circle.
function touch.ring(most)
    if most <= 4 then return touch.LORE end
    local at = {}
    for value = 0, most do
        local turn = 2 * math.pi * value / (most + 1)
        at[value] = { 76 * math.sin(turn), -76 * math.cos(turn) }
    end
    return at
end

function touch.drawLore()
    local most, moving = touch.lore, frame
    if not most or won and won ~= IRIS then return end
    frame = 0 -- these never change
    local at = touch.ring(most)
    local x1, y1, x2, y2 = W, H, 0, 0
    for value = 0, most do
        local x, y = unpack(at[value])
        x1, y1, x2, y2 = math.min(x1, x), math.min(y1, y), math.max(x2, x), math.max(y2, y)
    end
    local dx, dy = math.floor((W - x1 - x2) / 2), H - 20 - y2
    x1, y1, x2, y2 = x1 + dx - 18, y1 + dy - 18, x2 + dx + 18, y2 + dy + 18
    love.graphics.setColor(look.dark)
    love.graphics.rectangle("fill", x1, y1, x2 - x1, y2 - y1)
    stroke({ x1, y1, x2, y1, x2, y2, x1, y2, x1, y1 }, look.grey, 1)
    local function tile(x, y) return { (x - OX) / TILE - 0.5, (y - OY) / touch.tall - 0.5 } end
    for value = 0, most do
        local x, y = at[value][1] + dx, at[value][2] + dy
        if value == 0 then drawRing(x, y, look.grey) end
        for _, layer in ipairs({ 1, 2, 4, 8 }) do if graph.has(value, layer) then GLYPH[layer](x, y, LAYER_COLOR[layer]) end end
        for seen = 0, value - 1 do
            local ax, ay = at[seen][1] + dx, at[seen][2] + dy
            local far = 14 / math.sqrt((ax - x) ^ 2 + (ay - y) ^ 2)
            drawBridge({ tile(x + (ax - x) * far, y + (ay - y) * far), tile(ax, ay) }, look.grey, 14)
        end
    end
    frame = moving
end

local function drawFrame(x, y, slide, color)
    stroke({ x - 6, y - 15 - slide, x - 15, y - 15 - slide, x - 15, y - 5 - slide }, color, 3)
    stroke({ x + 6, y - 15 - slide, x + 15, y - 15 - slide, x + 15, y - 5 - slide }, color, 3)
    stroke({ x - 6, y + 15 + slide, x - 15, y + 15 + slide, x - 15, y + 5 + slide }, color, 3)
    stroke({ x + 6, y + 15 + slide, x + 15, y + 15 + slide, x + 15, y + 5 + slide }, color, 3)
end

-- Some slots have a small altar painted on their floor, perhaps under a ring, with the rune that has to stand there. An
-- empty one is for a ring. It lights up around a rune that fits.
local function drawFloorAltars(lit)
    for _, spot in ipairs(rooms.secrets and level.paint and level.paint.floor or {}) do
        local x, y = center(spot.at)
        local moving, room = frame, rooms.secrets[level.paint.way]
        local known = hasUnlocked(room)
        local size, arm = lit and 11 or 5, lit and 4 or 2 -- clear of the slot's walls, or of the ring
        local faint = { (look.paint[1] + look.grey[1]) / 2, (look.paint[2] + look.grey[2]) / 2, (look.paint[3] + look.grey[3]) / 2 }
        frame = 0 -- paint holds still
        if not lit then
            love.graphics.setColor(look.dark)
            love.graphics.rectangle("fill", x - 1, y - 1, 2, 2) -- instead of the stop's dot
            for _, layer in ipairs({ 1, 2, 4 }) do
                if graph.has(spot.rune, layer) then GLYPH[layer](x, y, hasBeaten(room) and LAYER_COLOR[layer] or known and WHITE or faint) end
            end
        end
        if not lit or stands(spot) then
            love.graphics.setColor(lit and GOLD or known and look.sign or faint)
            for _, d in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
                local cx, cy = x + d[1] * size, y + d[2] * size
                love.graphics.rectangle("fill", math.min(cx, cx - d[1] * (arm - 1)), cy, arm, 1)
                love.graphics.rectangle("fill", cx, math.min(cy, cy - d[2] * (arm - 1)), 1, arm)
            end
        end
        frame = moving
    end
end

-- World 4's paintings are of the same altars, but as big as the room, so each screen shows a few strokes that only make
-- sense together. If it's of several altars, each fills the screen that the real one is on.
function touch.painting()
    local paint, room = level.paint, rooms.secrets and rooms.secrets[level.paint.way]
    local unlit = 0.55 * (1 - touch.out) -- seen whole, it would give itself away
    local function between(a, b, k) return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k } end
    for i, value in ipairs(paint.runes or { 0 }) do
        local x, y, w, h = OX, OY, level.w * TILE, level.h * touch.tall
        if paint.runes and paint.runes[2] then
            local at = level.altars[i].pos
            x, y, w, h = x + math.floor(at[1] / 19) * 304, y + math.floor(at[2] / 12) * 192, 304, 192
        end
        local lit = room and hasUnlocked(room) or not paint.laps and not coming[1] and shown[i] == value
        local color = between(look.dark, look.paint, lit and 1 or unlit) -- always fainter than an arrow
        -- the lines run where tiles meet, because arrows run through the middle of them
        local l, t, r, b, cx, cy = x + 16, y + 16, x + w - 16, y + h - 16, x + w / 2, y + h / 2
        -- Even in the color of the floor, they would leave gaps in its marks.
        local hidden = unlit == 0 and not lit
        for _, d in ipairs(hidden and {} or { { l, t, 1, 1 }, { r, t, -1, 1 }, { r, b, -1, -1 }, { l, b, 1, -1 } }) do
            stroke({ d[1] + 48 * d[3], d[2], d[1], d[2], d[1], d[2] + 48 * d[4] }, color, 6)
        end
        local function tint(layer) return room and hasBeaten(room) and between(look.paint, LAYER_COLOR[layer], 0.35) or color end
        if graph.has(value, 1) and not hidden then
            love.graphics.setColor(tint(1))
            love.graphics.rectangle("fill", cx - 32, cy - 32, 64, 64)
        end
        if graph.has(value, 2) and not hidden then stroke({ cx, t, r, cy, cx, b, l, cy, cx, t }, tint(2), 6) end
        for k = 1, paint.laps or 0 do
            local done = room and hasUnlocked(room) or laps() >= k
            local at = l + math.floor((r - l) / 80 + 0.5) * 16 * k
            if done or unlit > 0 then
                stroke(k < 5 and { at, t + 32, at, b - 32 } or { l + 16, b - 48, r - 16, t + 48 }, between(look.dark, look.paint, done and 1 or unlit), 6)
            end
        end
    end
end

-- Some rooms have a painting of an open altar, with what opens it: runes to leave there, or how many times to go round.
local function drawPainting()
    local paint = level.paint
    if paint and paint.big then
        local moving = frame
        frame = 0 -- paint holds still
        touch.painting()
        frame = moving
        return
    end
    if not paint or not paint.pos or not rooms.secrets then return end
    local moving, room = frame, rooms.secrets[paint.way]
    frame = 0 -- paint holds still
    local x, y = center(paint.pos)
    for i, value in ipairs(paint.runes or { 0 }) do
        local px = x + (i - 1) * 36
        drawFrame(px, y, 4, look.paint)
        for _, layer in ipairs({ 1, 2, 4 }) do
            if graph.has(value, layer) then GLYPH[layer](px, y, hasBeaten(room) and LAYER_COLOR[layer] or hasUnlocked(room) and WHITE or look.paint) end
        end
    end
    if paint.laps then
        drawTally(paint.laps, x - 7, y - 4, 1, look.paint)
        drawTally(hasUnlocked(room) and paint.laps or math.min(paint.laps, laps()), x - 7, y - 4, 1, WHITE)
    end
    frame = moving
end

-- The way on: through an open altar, one doorway after another, each further off than the last.
local function drawWay(x, y, color)
    for i = 0, 2 do
        local near = (i + 1 - (won and rest or time) / SWING % 1) / 3 -- 1 at the door, 0 far away
        local w, h, arm = math.floor(2 + 10 * near), math.floor(2 + 17 * near), math.floor(1 + 5 * near)
        local shade = {}
        for c = 1, 3 do shade[c] = color[c] * math.min(1, 0.15 + near) end
        love.graphics.setColor(shade)
        for _, d in ipairs({ { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } }) do
            local cx, cy = x + d[1] * w, y + d[2] * h
            love.graphics.rectangle("fill", math.min(cx, cx - d[1] * arm), cy, arm + 1, 1)
            love.graphics.rectangle("fill", cx, math.min(cy, cy - d[2] * arm), 1, arm + 1)
        end
    end
end

-- The same number from 0 to 1 every time, or the floor would move, and only what can change may do that.
local function fixed(seed)
    local n = math.sin(seed * 12.9898) * 43758.5453
    return n - math.floor(n)
end

-- A crack wanders from a point on the edge, and sometimes forks.
local function drawCrack(seed, x, y, angle, length)
    for i = 1, length do
        if i % 7 == 1 then angle = angle + (fixed(seed + i) - 0.5) * 1.9 end
        x, y = x + math.cos(angle), y + math.sin(angle)
        love.graphics.rectangle("fill", math.floor(x), math.floor(y), 1, 1)
        if i % 24 == 0 then drawCrack(seed + i, x, y, angle + (fixed(seed - i) < 0.5 and 0.9 or -0.9), (length - i) * 0.6) end
    end
end

-- Worked out as a secret room opens. Teeth reach into it only where nothing is in their way, however the pivots point.
-- Each is its left edge, width, whether it is an upper one, and how far it goes in and out.
local function growTeeth()
    local room = { {}, {} } -- by column: how much is free above, and below
    local function keep(x, y, r)
        for cx = math.floor(x - r), math.ceil(x + r) do
            room[1][cx] = math.min(room[1][cx] or H, y - r)
            room[2][cx] = math.min(room[2][cx] or H, H - y - r)
        end
    end
    local function along(a, b)
        local x1, y1 = center(a)
        local x2, y2 = center(b)
        for i = 0, 40 do keep(x1 + (x2 - x1) * i / 40, y1 + (y2 - y1) * i / 40, 4) end
    end
    for _, pos in pairs(level.nodes) do local x, y = center(pos) keep(x, y, 9) end
    for _, b in ipairs(level.bridges) do
        local from = level.nodes[b[1]]
        for _, pos in ipairs(b.via or {}) do along(from, pos) from = pos end
        along(from, level.nodes[b[2]])
    end
    for _, altar in ipairs(level.altars) do
        local x, y = center(altar.pos)
        keep(x, y, 26) -- it grows as it opens
        for _, name in ipairs(altar.inputs) do along(level.nodes[name], altar.pos) end
    end
    for i, p in ipairs(level.pivots) do
        local x, y = center(p.pos)
        keep(x, y, 11)
        along(level.nodes[p.from], p.pos)
        for _, dir in ipairs(graph.ways(p)) do
            local target = graph.target(level, i, dir)
            if target then along(p.pos, level.nodes[target]) end
        end
    end
    for _, s in ipairs(level.sliders or {}) do
        along(s.stops[1], s.stops[#s.stops])
        for _, pos in ipairs(s.stops) do
            local x, y = center(pos)
            keep(x, y, 12)
            if s.dir then along(pos, { pos[1] + graph.STEP[s.dir][1] * level.w, pos[2] + graph.STEP[s.dir][2] * level.h }) end
        end
    end
    for x = 0, #level.name * 8 do keep(3 + x, 187, 2) end -- the name
    teeth = {}
    local x, i = 0, 0
    while x < W do
        i = i + 1
        local width = math.min(W - x, 10 + math.floor(fixed(i) * 9))
        for side = 1, 2 do
            local length = 10 + math.floor(fixed(i + side * 90) * 12)
            for cx = x, x + width do length = math.min(length, math.floor((room[side][cx] or H) - 2)) end
            -- The jaws curve, and close at the corners.
            local out = 6 + math.floor(math.sin((x + width / 2) / W * math.pi) * 16 + fixed(i * side) * 5)
            teeth[#teeth + 1] = { x, width, side == 1, math.max(0, length), out }
        end
        x = x + width
    end
end

-- Drawn twice: on the canvas, which cuts off what is outside it, and around it, where there is space.
local function drawTeeth(shade)
    for _, t in ipairs(teeth) do
        local x, width, upper, into, out = unpack(t)
        local function bar(row, left, w, color)
            love.graphics.setColor(color[1] * shade, color[2] * shade, color[3] * shade)
            love.graphics.rectangle("fill", left, upper and row or H - 1 - row, w, 1)
        end
        for row = -out - 7, -out - 1 do bar(row, x, width, look.floor) end
        for row = -out, into - 1 do
            local w = math.max(1, math.floor((into - row) / (into + out) * width))
            bar(row, x + math.floor((width - w) / 2), w, look.teeth)
        end
    end
end

-- A round mouth, with teeth like those of the secret rooms, around a number.
-- shortcut: 8 would show the crown before its time, upgrade if a world ever has that many secrets
-- red: whether the teeth are.
function SWITCHBOARD.drawMaw(x, y, red)
    for dx = -22, 22 do
        for dy = -22, 22 do
            local far, turn = math.sqrt(dx * dx + dy * dy), (math.atan2(dy, dx) / math.pi / 2 + 0.52) * 11
            local long = (5 + fixed(math.floor(turn) % 11 + 3) * 3.5) * (1 - math.abs(turn % 1 * 2 - 1))
            if far < 22.5 and far > 19 - long then
                love.graphics.setColor(far > 19 and look.paint or red and LOOK.secret.teeth or look.grey)
                love.graphics.rectangle("fill", x + dx, y + dy, 1, 1)
            end
        end
    end
    local number, fresh = SWITCHBOARD.number(), level.fell and time - level.fell < 0.25
    if number == 0 then drawRing(x, y, fresh and WHITE or look.grey) end
    for _, layer in ipairs({ 1, 2, 4 }) do
        if graph.has(number, layer) then GLYPH[layer](x, y, fresh and WHITE or LAYER_COLOR[layer]) end
    end
end

-- On the switchboard's wall: a scratch for each room of the world it points to, bright if the player has done it and
-- white for the one picked, whose sign is in the corner. In the mouth, the number of secret rooms not yet
-- beaten, as a rune.
function SWITCHBOARD.draw()
    local w, n, open = SWITCHBOARD.picked()
    if not w then return end
    local mine, moving = level.progress[w], frame
    frame = 0 -- paint holds still
    drawTally(#WORLDS[w].rooms, 109, 8, 2, nil, function(i) return i == n and WHITE or i <= mine.done and look.sign or look.grey end)
    frame = moving -- the number can change, and wobbles like a rune that can
    local x, y = center(level.maw)
    SWITCHBOARD.drawMaw(x, y, SWITCHBOARD.bites(w, n))
    frame = 0
    if n <= #WORLDS[w].rooms then
        local color = time - level.since < 0.3 and WHITE or look.sign
        drawTally(n, 3, 175, 1, color)
        if open then drawScript(WORLDS[w].rooms[n].name, 1, 1, color, 3, 187) end
    end
    frame = moving
end

-- Before the sign, or the marks would notch its letters.
local function drawFloor()
    love.graphics.setColor(look.floor)
    if not look.marks then
        local seed = #level.name * 100
        for i = 0, 5 do
            local down = i % 2 == 0
            drawCrack(seed + i * 17, (i + 0.2 + fixed(seed + i) * 0.6) * W / 6, down and 0 or H, down and 1.57 or -1.57, 60 + fixed(seed - i) * 70)
        end
        -- No crack runs behind the name, which is hard enough to read.
        love.graphics.setColor(look.dark)
        love.graphics.rectangle("fill", 0, 184, #level.name * 8 + 6, H - 184)
        if not teeth then growTeeth() end
        return drawTeeth(1)
    end
    for gx = 0, level.w - 1 do
        for gy = 0, level.h - 1 do
            local x, y = center({ gx, gy })
            for i = 1, level.six and (gx + gy) % 2 == 1 and 0 or #look.marks, 2 do
                love.graphics.rectangle("fill", x + look.marks[i], y + look.marks[i + 1], 1, 1)
            end
        end
    end
end

local function drawRoom()
    local function pointedAt(pos)
        return focus and (not won or won == IRIS) and focus[1] == pos[1] and focus[2] == pos[2]
    end
    -- Pointing at a rune or an altar lights the arrows it is worked out from, and tints those of whatever relies on it.
    -- A ripple lights the arrows that each step follows.
    local function tint(color, owner, source)
        local pos = level.altars[owner] and level.altars[owner].pos or level.nodes[owner]
        if pointedAt(pos) or answers(owner, source) then return WHITE end
        if not pointedAt(level.nodes[source]) then return color end
        return { (color[1] + 1) / 2, (color[2] + 1) / 2, (color[3] + 1) / 2 }
    end
    -- Pointing at an altar also fades the layers that cancel in the runes that feed it.
    -- Each layer cancels in pairs, in the order of the inputs. An odd one out keeps its color: it is what is left over.
    local paired = {}
    for _, altar in ipairs(level.altars) do
        if pointedAt(altar.pos) then
            for _, name in ipairs(altar.inputs) do paired[name] = 0 end
            for _, layer in ipairs({ 1, 2, 4, 8 }) do
                local twin
                for _, name in ipairs(altar.inputs) do
                    if graph.has(shown[name], layer) then
                        if twin then
                            paired[name], paired[twin] = paired[name] + layer, paired[twin] + layer
                            twin = nil
                        else
                            twin = name
                        end
                    end
                end
            end
        end
    end

    pulse = won and won < IRIS and math.max(0, won - PULSE) * 300 or 0
    -- After the last room, the first has a decorated wall.
    if finished and level == WORLDS[1].rooms[1] then
        local moving = frame
        frame = 0 -- paint holds still
        for value = 0, 4 do
            local x, y = W / 2 + (value - 2) * 36, 20
            if value == 0 then drawRing(x, y, look.paint) end
            for _, layer in ipairs({ 1, 2, 4 }) do
                local bright = layer == 4 and finished == rooms.secret.name
                if graph.has(value, layer) then GLYPH[layer](x, y, bright and LAYER_COLOR[4] or look.paint) end
            end
        end
        frame = moving
    end
    if level.knock then
        -- Five scratches, lit one a knock. Nothing stops after the fifth.
        local x, y = center(level.scratches)
        drawTally(5, x - 7, y - 4, 1, look.paint)
        drawTally(math.min(5, knock.count), x - 7, y - 4, 1, WHITE)
    end
    wheel.drawSlots()
    wheel.drawRims()
    drawFloorAltars()
    local moving = frame
    frame = 0 -- grey arrows can never change, so they hold still too
    local pulses = {}
    local hidden = level.hidden or {}
    local rides = wheel.places()
    for _, b in ipairs(level.bridges) do
        local tiles, late = { rides[b[1]] or level.nodes[b[1]] }, hidden[b[1]]
        for _, pos in ipairs(b.via or {}) do table.insert(tiles, pos) end
        table.insert(tiles, rides[b[2]] or level.nodes[b[2]])
        -- With one tile left after its last corner, an arrow would be all head. So it comes in at a slant.
        local a, v, z = unpack(tiles, math.max(1, #tiles - 2))
        if z and math.max(math.abs(v[1] - z[1]), math.abs(v[2] - z[2])) < 2 then
            local dx, dy = a[1] - v[1], a[2] - v[2]
            local back = math.min(0.5, 1.5 / math.max(math.abs(dx), math.abs(dy)))
            tiles[#tiles - 1] = { v[1] + dx * back, v[2] + dy * back }
        end
        if late ~= true then drawBridge(tiles, tint(look.grey, b[1], b[2]), 13) end
        if changing(b[1]) or tonumber(late) then table.insert(pulses, { tiles, late or phase, 20, 12 }) end
    end
    for _, e in ipairs(level.eyes or {}) do
        local pos, target = level.nodes[e.from], graph.beam(level, level.nodes[e.from], e.dir)
        if target then
            local tiles = { pos, rides[target] or level.nodes[target] }
            drawBridge(tiles, tint(look.grey, e.from, target), 13)
            if changing(e.from) then table.insert(pulses, { tiles, phase, 20, 12 }) end
        else
            local x, y = center(pos)
            drawStub(x, y, 9, 17, e.dir, graph.reach(level, pos, e.dir), look.grey)
        end
    end
    frame = moving
    for i, altar in ipairs(level.altars) do
        for _, name in ipairs(altar.hidden and {} or altar.inputs) do
            drawBridge({ level.nodes[name], altar.pos }, tint(GOLD, i, name), 20)
            if level.shapes and queue[1] and queue[1][1] == i then
                table.insert(pulses, { { altar.pos, level.nodes[name] }, 1 - wait / TICK, 12, 17 })
            end
        end
    end
    -- No pivot turns until the ripple is over, so until then they are grey and hold still, like the other grey arrows.
    local able = coming[1] and look.grey or ORANGE
    if coming[1] then frame = 0 end
    for i, p in ipairs(level.pivots) do
        local x, y = center(p.pos)
        local fx, fy = center(level.nodes[p.from])
        local target = graph.target(level, i, dirs[i])
        -- An arrow that hits nothing doesn't count, so it has no head, and pointing at its rune doesn't light it.
        local color = target and tint(able, p.from, target) or able
        local turned = flash["pivot" .. i]
        if turned and turned.t > 0 then color = WHITE end
        stroke({ fx, fy, x, y }, color)
        if target then
            drawBridge({ p.pos, rides[target] or level.nodes[target] }, color, 13)
        else
            drawStub(x, y, 5, 10, dirs[i], graph.reach(level, p.pos, dirs[i]), color)
        end
        if changing(p.from) then
            if target then
                table.insert(pulses, { { level.nodes[p.from], p.pos, rides[target] or level.nodes[target] }, phase, 20, 12 })
            elseif cause[i] then
                table.insert(pulses, { { level.nodes[p.from], p.pos }, phase, 7, 12 }) -- there is no rune to start from
            end
        end
        -- Every arrow that has moved since the last knock waits, whether or not it will change anything: that would be a hint.
        if knock.on() and dirs[i] ~= knock.dirs[i] then
            table.insert(pulses, target and { { level.nodes[p.from], p.pos, level.nodes[target] }, 0, 20, 12 }
                or { { level.nodes[p.from], p.pos }, 0, 7, 12 })
        end
    end

    -- The arrow that a rune that slides brings along.
    for i, s in ipairs(level.sliders or {}) do
        if s.dir then
            local from, target = beadAt(i), graph.beam(level, level.nodes[s.node], s.dir)
            if target then
                local to, gap = level.nodes[target], 13
                for j, other in ipairs(level.sliders) do
                    if other.node == target then
                        to = beadAt(j)
                        if math.abs(to[1] - from[1]) + math.abs(to[2] - from[2]) < 2 then gap = 11 end -- only the head fits
                    end
                end
                drawBridge({ from, to }, tint(able, s.node, target), gap)
                if changing(s.node) then table.insert(pulses, { { from, to }, phase, 20, 12 }) end
            else
                local x, y = center(from)
                drawStub(x, y, 11, 19, s.dir, graph.reach(level, level.nodes[s.node], s.dir, i), able)
            end
        end
    end
    for i, w in ipairs(level.wheels or {}) do
        for _, r in ipairs(w.runes) do
            for _, dir in ipairs(r.dirs or {}) do
                dir = graph.swing(dir, dirs[wheel.n(i)])
                local from, target = rides[r.node], graph.beam(level, level.nodes[r.node], dir)
                if target then
                    local tiles = { from, rides[target] or level.nodes[target] }
                    drawBridge(tiles, tint(able, r.node, target), 13)
                    if changing(r.node) then table.insert(pulses, { tiles, phase, 20, 12 }) end
                else
                    local x, y = center(from)
                    drawStub(x, y, 11, 19, dir, graph.reach(level, level.nodes[r.node], dir, w), able)
                end
            end
        end
    end
    frame = moving

    for _, p in ipairs(pulses) do drawPulse(unpack(p)) end
    pulse = 0 -- runes keep their colors
    local riding = {}
    for i, s in ipairs(level.sliders or {}) do riding[s.node] = i end
    for name, pos in pairs(level.nodes) do
        local x, y = center(riding[name] and beadAt(riding[name]) or rides[name] or pos)
        if riding[name] or rides[name] then
            wheel.drawBead(x, y, able)
        elseif not hidden[name] then
            love.graphics.setColor(look.dark)
            love.graphics.circle("fill", x, y, 11)
        end
        if not hidden[name] then drawRune(name, x, y, paired[name]) end
    end
    drawFloorAltars(true)

    for _, p in ipairs(level.pivots) do
        local x, y = center(p.pos)
        drawPivot(x, y, able, p)
    end
    wheel.drawHubs(able)

    -- An altar's two door halves slide apart on a win. Emptied before the others, it stands ajar.
    local open = won and math.max(0, math.min(1, (won - PULSE) * 4)) or 0
    local color = open == 1 and WHITE or knock.waiting() and ORANGE or GOLD
    for i, altar in ipairs(level.altars) do
        local x, y = center(altar.pos)
        -- Shut, whatever it holds: the switchboard with nowhere to go, and the way to it before there is any.
        local shut = level == SWITCHBOARD and not won or altar.shut
        if won == IRIS and not shut then
            drawWay(x, y, pointedAt(altar.pos) and WHITE or GOLD)
        elseif not shut then
            drawRune(i, x, y)
        end
        local part = altar.woke and math.min(1, (time - altar.woke) * 4) or open
        local slide = math.floor(math.max(part * 12, ajar[i] * 4))
        if not altar.hidden then drawFrame(x, y, shut and 0 or slide, shut and look.grey or color) end
    end

    if won and won ~= IRIS or level.show then return end
    for _, altar in ipairs(level.altars) do
        if won and not altar.shut and cursor[1] == altar.pos[1] and cursor[2] == altar.pos[2] then return end -- the way on is lit instead
    end
    local x, y = center(cursor)
    for i, s in ipairs(level.sliders or {}) do
        local pos = level.nodes[s.node]
        if pos[1] == cursor[1] and pos[2] == cursor[2] then
            x, y = center(beadAt(i))
            return drawCursor(x, y, 15, 4)
        end
    end
    for name, pos in pairs(rides) do
        local at = level.nodes[name]
        if at[1] == cursor[1] and at[2] == cursor[2] then
            x, y = center(pos)
            return drawCursor(x, y, 15, 4)
        end
    end
    drawCursor(x, y, 10, 4)
end

-- At the edge of the screen, a gold arrowhead for each open altar out of view.
function touch.drawRim()
    if won and won ~= IRIS then return end
    for _, altar in ipairs(level.altars) do
        local x, y, way = touch.rim(altar)
        local step = graph.STEP[way]
        for edge = x and 1 or -1, 0, -1 do
            love.graphics.setColor(edge > 0 and look.dark or GOLD)
            for i = 0, 5 do
                local cx, cy, half = x + step[1] * (3 - i), y + step[2] * (3 - i), i + edge
                love.graphics.rectangle("fill", cx - (step[2] ~= 0 and half or edge), cy - (step[1] ~= 0 and half or edge),
                    step[2] ~= 0 and half * 2 + 1 or 1 + edge * 2, step[1] ~= 0 and half * 2 + 1 or 1 + edge * 2)
            end
        end
    end
end

-- How far the iris is open, 0 to 1.
local function iris()
    local size = (entered - TITLE) / IRIS_TIME
    if won then size = math.min(size, 1 - (won - IRIS) / IRIS_TIME) end
    return math.max(0, math.min(1, size))
end

-- Black out everything outside a circle, centered between the altars, that opens on entry and closes on a win.
local function drawIris()
    local size = iris()
    if size >= 1 then return end
    local x, y = 0, 0
    for _, altar in ipairs(level.altars) do
        local ax, ay = center(altar.pos)
        x, y = x + ax / #level.altars, y + ay / #level.altars
    end
    if touch.big() then x, y = W / 2, H / 2 end
    love.graphics.setColor(0, 0, 0)
    if size <= 0 then
        love.graphics.rectangle("fill", 0, 0, W, H)
    else
        love.graphics.setLineStyle("rough")
        love.graphics.setLineWidth(2 * W)
        love.graphics.circle("line", x, y, size * 240 + W, 64) -- 240 reaches every corner
    end
end

local function drawTitle()
    if entered < 0 then
        drawScript(finished and "Nimbabka" or "Nimbaba", 4, math.min((entered + LOGO) / 0.6, -entered / 0.4))
    elseif level.name then
        local solid = math.min(entered / 0.4, 1 - (entered - TITLE) / 0.7)
        drawScript(level.name, 2, solid)
        local width = math.ceil(tally() / 5) * 34 - 8
        drawTally(math.ceil(tally() * math.min(1, solid)), (W - width) / 2, H / 2 + 20, 2, WHITE)
    end
end

-- A pie that fills while Esc is held, to show that it takes a hold and not a press.
local function drawHold()
    if escHeld == 0 or escHeld >= RESET_TIME then return end
    local x, y, top = W / 2, H / 2, -math.pi / 2
    love.graphics.setColor(0, 0, 0)
    love.graphics.circle("fill", x, y, 17)
    love.graphics.setColor(WHITE)
    love.graphics.circle("fill", x, y, 14)
    love.graphics.setColor(0, 0, 0)
    love.graphics.circle("fill", x, y, 12)
    love.graphics.setColor(WHITE)
    love.graphics.arc("fill", x, y, 10, top, top + 2 * math.pi * escHeld / RESET_TIME, 32)
end

-- What R does. Back from the overworld, it has the rune and the shade of the world it goes to, as on that world's altar.
function OVERWORLD.drawWay(x, y, color, plain)
    if level ~= OVERWORLD then return drawIcon(leadsOut() and "globe" or "reset", x, y, color) end
    if not plain then
        love.graphics.setColor(LOOK[world].paint)
        love.graphics.rectangle("fill", x - 7, y - 7, 15, 15)
    end
    for _, layer in ipairs({ 1, 2 }) do if graph.has(world, layer) then GLYPH[layer](x, y, LAYER_COLOR[layer]) end end
    -- At its own size, a square would hide the button's edge.
    if graph.has(world, 4) then stroke({ x - 5, y - 5, x + 5, y - 5, x + 5, y + 5, x - 5, y + 5, x - 5, y - 5 }, LAYER_COLOR[4]) end
end

-- Buttons for fingers and mice, in the margins and never in the game's own picture.
local function drawButtons(buttons)
    local dpi = love.graphics.getDPIScale()
    pulse = 0 -- a win must not light them
    -- During a ripple, the step buttons take the orange from the pivots. Forward blinks with the pulses, but only until
    -- the first step: some ripples never end, and it must not urge players on for ever.
    local step = coming[1] and ORANGE or WHITE
    -- Once one has come round again it never will, so undo does both instead: it is the way out.
    local trapped = coming[1] and laps() > 0
    local blink = (trapped or coming[1] and not earlier) and flow == 0 and math.sin(strain * 4 * math.pi) < 0
    local under = not touching and buttonAt(love.mouse.getPosition())
    for _, b in ipairs(buttons) do
        local name, size = b[1], b[4]
        local on = name == "/" and touch.lore
        local held = on -- a toggle stays down
        for _, other in pairs(pressed) do held = held or other == name end
        love.graphics.push()
        love.graphics.translate(math.floor(b[2] * dpi) / dpi, math.floor(b[3] * dpi) / dpi)
        love.graphics.scale(math.max(1, math.floor(size * dpi / 18)) / dpi)
        local steps = name == "v" and coming[1] or name == "c" and earlier
        local out = name == "z" and trapped
        local new = name == "k" and keyed and time - keyed < 20 or name == "r" and level ~= OVERWORLD and OVERWORLD.beckons()
        local full = blink and (out or name == "v" and not trapped)
            or new and math.sin((time - (name == "k" and keyed or 0)) * 4 * math.pi) > 0
        love.graphics.setColor(held and DIM or full and ORANGE or { 0, 0, 0 })
        love.graphics.rectangle("fill", -8, -8, 17, 17)
        stroke({ -8, -8, 8, -8, 8, 8, -8, 8, -8, -8 }, (out or steps and coming[1]) and ORANGE or KEYCAP, 1)
        if name == "turn" then
            drawIcon("clockwise", 0, 0, (coming[1] or not (level.pivots[1] or level.sliders or level.wheels)) and DIM or ORANGE, turn < 0)
        elseif name == "z" then
            drawIcon("undo", 0, 0, full and not held and { 0, 0, 0 } or out and ORANGE or history[1] and WHITE or DIM)
        elseif name == "x" then
            drawIcon("undo", 0, 0, future[1] and WHITE or DIM, true)
        elseif name == "c" then
            drawIcon("step", 0, 0, steps and step or DIM, true)
        elseif name == "v" then
            drawIcon("step", 0, 0, full and not held and { 0, 0, 0 } or steps and step or DIM)
        elseif name == "r" then
            OVERWORLD.drawWay(0, 0, full and not held and { 0, 0, 0 } or (leadsOut() or not OVERWORLD.untouched()) and WHITE or DIM, held)
        elseif name == "m" then
            drawIcon(love.audio.getVolume() > 0 and "speaker" or "muted", 0, 0, WHITE)
        elseif name == "escape" then
            drawBomb(0, 0)
        elseif name == "/" then
            drawIcon("lore", 0, 0, WHITE)
        else
            drawLetter("K", -4, -5, 1, 1, full and not held and { 0, 0, 0 } or nil)
        end
        if not touching and name ~= under and not on and not steps and not out and not new then
            -- Mice have keys to use instead, so the buttons keep to the shadows until pointed at.
            love.graphics.setColor(0, 0, 0, 0.55)
            love.graphics.rectangle("fill", -8, -8, 18, 18)
        end
        love.graphics.pop()
    end
end

-- A scope, with the grey trace that the other one has to match. What it gives back holds still: it's over.
function OVERWORLD.drawMemory()
    local r, memory = OVERWORLD.recalling, OVERWORLD.memory
    local s, one, shade = memory.state(r.n, r.at), memory.all[r.n], LOOK[math.ceil(r.n / 3)]
    local left, wide, mid, moving = 40, 240, 62, frame
    love.graphics.clear(0, 0, 0)
    if s.on == 0 then return end
    frame = 0
    love.graphics.setColor(shade.paint)
    for x = 0, wide, 20 do
        for y = -40, 40, 20 do
            if math.abs(x - wide / 2) <= s.on * wide / 2 then love.graphics.rectangle("fill", left + x, mid + y, 1, 1) end
        end
    end
    local fresh = r.at >= memory.LOCK and r.at < memory.LOCK + 0.3
    local function trace(color, slip, noise)
        love.graphics.setColor(color)
        local last
        for x = 0, wide do
            local off = (fixed(x + math.floor(r.at * 15) * 311) - 0.5) * noise
            local y = math.floor(mid + (memory.trace(r.n, x / wide, slip) * 28 * (1 - 0.6 * s.lost) + off) * s.on + 0.5)
            last = last or y
            if math.abs(x - wide / 2) <= s.on * wide / 2 then
                love.graphics.rectangle("fill", left + x, math.min(last, y), 1, math.abs(last - y) + 1)
            end
            last = y
        end
    end
    if s.lost > 0 then
        trace(shade.grey, 0, 0)
        trace(shade.sign, 2.5 * s.lost ^ 2, 40 * s.lost)
    else
        trace(fresh and WHITE or shade.sign, 0, 0)
    end
    if s.on == 1 then
        for i = 1, s.pair do
            local x, y = W / 2 + (i * 2 - 3) * 16, 130
            if one.at[i] == 0 then drawRing(x, y, shade.sign) end
            for _, layer in ipairs({ 1, 2, 4, 8 }) do if graph.has(one.at[i], layer) then GLYPH[layer](x, y, LAYER_COLOR[layer]) end end
        end
        love.graphics.setColor(shade.sign)
        for i = 0, s.torn and 35 or -1 do -- static, where the next rune is about to be
            if fixed(i * 7 + math.floor(r.at * 15) * 53) > 0.6 then
                love.graphics.rectangle("fill", W / 2 + (s.pair * 2 - 1) * 16 - 6 + i % 6 * 2, 124 + math.floor(i / 6) * 2, 2, 2)
            end
        end
        drawScript(one.line:sub(1, s.letters), 1, 1, shade.sign, math.floor(W / 2 - #one.line * 4), 160)
    end
    frame = moving
end

function love.draw()
    -- Drawn back, the room has a canvas of its own, and the other, clear, is for what lies over it.
    local wide = touch.out > 0 and not OVERWORLD.recalling
    if wide and not touch.canvas then
        touch.canvas = love.graphics.newCanvas(W * 3, H * 3, { dpiscale = 1 })
        touch.canvas:setFilter("linear", "nearest") -- on a small phone it is less than life size
    end
    love.graphics.setCanvas(wide and touch.canvas or canvas)
    if OVERWORLD.recalling then
        OVERWORLD.drawMemory()
    else
        love.graphics.clear(look.dark)
        touch.dx, touch.dy = OX, OY
        drawFloor()
        drawPainting() -- before the sign too: it can be as big as the room
        love.graphics.push()
        if level.name then love.graphics.translate(0, math.floor(H * (touch.shows() - 1))) end -- the name stays in the corner
        drawSign()
        love.graphics.pop()
        drawRoom()
        touch.dx, touch.dy = 0, 0
        if wide then
            love.graphics.setCanvas(canvas)
            love.graphics.clear(0, 0, 0, 0)
        end
        touch.drawRim()
        drawControls()
        touch.drawLore()
        drawIris()
        drawTitle()
        drawHold()
    end
    love.graphics.setCanvas()
    -- Around the room, the dark goes on. It shows once the iris has reached the edge.
    local around, open = look.dark, math.max(0, iris() * 3 - 2)
    love.graphics.clear(around[1] * open, around[2] * open, around[3] * open)
    love.graphics.setColor(1, 1, 1)
    local vx, vy, scale, buttons = viewport()
    if won and won > PULSE and won < PULSE + 0.3 then
        vx = vx + math.floor(math.sin(won * 70) * 1.5 + 0.5) * scale
    end
    if teeth then
        love.graphics.push()
        love.graphics.translate(vx, vy)
        love.graphics.scale(scale)
        drawTeeth(open)
        love.graphics.pop()
        love.graphics.setColor(1, 1, 1)
    end
    if wide then
        local shows = touch.shows()
        love.graphics.draw(touch.canvas, love.graphics.newQuad(0, 0, W * shows, H * shows, W * 3, H * 3), vx, vy, 0, scale, scale)
        scale = scale * shows
    end
    love.graphics.draw(canvas, vx, vy, 0, scale, scale)
    drawButtons(buttons)
end
