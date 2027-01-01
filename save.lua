-- What a save holds: the room the player has reached, by name so that adding rooms can't move anyone,
-- and the names of the last room and any secret ones, once they have been beaten.
local save = {}

function save.pack(name, finished)
    return name .. "\n" .. (finished or 0) .. "\n"
end

-- Returns a room index and the names of the finished rooms. Anything missing, damaged or unknown means the first room, and
-- not finished. Older saves have a number instead of that name, which counted wins of whichever room was last then.
function save.unpack(text, rooms)
    -- The Real Test was the last room before Knock. Whoever had reached it or beaten it keeps that.
    -- Either Way came just before Mind the Gap.
    local name, last = (text or ""):gsub("The Real Test", "Knock"):gsub("Either Way", "Mind the Gap"):match("^([%a ]+)\n([%w ,]+)\n$")
    local index, finished = 1, nil
    local function check(i, room)
        if room.name == name then index = i or 1 end
        if last and ("," .. last .. ","):find("," .. room.name .. ",", 1, true) then
            finished = (finished and finished .. "," or "") .. room.name
        end
    end
    for i, room in ipairs(rooms) do check(i, room) end
    if rooms.secret then check(nil, rooms.secret) end
    for _, room in ipairs(rooms.secrets or {}) do check(nil, room) end
    return index, finished
end

return save
