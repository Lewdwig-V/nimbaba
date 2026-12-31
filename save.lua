-- What a save holds: the room the player has reached, by name so that adding rooms can't move anyone,
-- and how many times the last room has been beaten.
local save = {}

function save.pack(name, loops)
    return name .. "\n" .. loops .. "\n"
end

-- Returns a room index and the loops. Anything missing, damaged or unknown means the first room.
function save.unpack(text, rooms)
    local name, loops = (text or ""):match("^([%a ]+)\n(%d+)\n$")
    for i, room in ipairs(rooms) do
        if name and room.name == name then return i, tonumber(loops) end
    end
    return 1, tonumber(loops) or 0
end

return save
