-- What a save holds: the room the player has reached, by name so that adding rooms can't move anyone,
-- the names of the last room and any secret ones, once they have been beaten, and those of the secret ones that were found.
local save = {}

function save.pack(name, finished, found)
    return name .. "\n" .. (finished or 0) .. "\n" .. (found and found .. "\n" or "")
end

-- Returns a room index and the names of the finished rooms, and of the secret ones found. Anything missing, damaged or unknown means the first room, and
-- not finished. Older saves have a number instead of that name, which counted wins of whichever room was last then.
function save.unpack(text, rooms)
    -- The Real Test was the last room before Knock. Whoever had reached it or beaten it keeps that.
    -- Either Way came just before Mind the Gap.
    local name, last, all = (text or ""):gsub("The Real Test", "Knock"):gsub("Either Way", "Mind the Gap"):match("^([%a ]+)\n([%w ,]+)\n([%a ,]*)\n?$")
    local index, finished, found = 1, nil, nil
    local function check(i, room)
        if room.name == name then index = i or 1 end
        if last and ("," .. last .. ","):find("," .. room.name .. ",", 1, true) then
            finished = (finished and finished .. "," or "") .. room.name
        end
    end
    for i, room in ipairs(rooms) do check(i, room) end
    if rooms.secret then check(nil, rooms.secret) end
    for _, room in ipairs(rooms.secrets or {}) do
        check(nil, room)
        if all and ("," .. all .. ","):find("," .. room.name .. ",", 1, true) then found = (found and found .. "," or "") .. room.name end
    end
    return index, finished, found
end

-- How far a save has come in its world: whether its last room is beaten, the rooms the player can go back to, those they have done, how many of its
-- secret rooms they have yet to beat, and whether they have met one.
function save.progress(text, rooms)
    local at, finished, found = save.unpack(text, rooms)
    local function has(list, room) return list and ("," .. list .. ","):find("," .. room.name .. ",", 1, true) ~= nil end
    -- The first world's save only has one name, and its secret comes after its last room.
    local over = rooms.secret and finished or has(finished, rooms[#rooms])
    local all = { over = over and true or false, reach = over and #rooms or at, done = over and #rooms or at - 1, left = 0, met = false }
    for _, room in ipairs(rooms.secrets or { rooms.secret }) do
        local beat = has(finished, room)
        all.left = all.left + (beat and 0 or 1)
        all.met = all.met or beat or has(found, room) or false
    end
    return all
end

-- The world last played, and the altars of the overworld that the player has been shown, as a set of numbers. Older
-- saves only have the world.
function save.packWhere(last, seen)
    local all = {}
    for n in pairs(seen) do table.insert(all, n) end
    table.sort(all)
    return (last or "") .. "\n" .. table.concat(all, ",") .. "\n"
end

function save.unpackWhere(text)
    local last, list = (text or ""):match("^(%d*)\n?([%d,]*)")
    local seen = {}
    for n in list:gmatch("%d+") do seen[tonumber(n)] = true end
    return tonumber(last), seen
end

return save
