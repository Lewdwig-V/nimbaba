-- Where things go on a touch screen: buttons in the margins, and the game in what is left. All in window units.
local touch = {}

local CELL, ROOMY = 56, 72 -- the least space a button takes, and the most
local EDGE = 12 -- keeps a row of buttons off the bottom of the screen, where phones have gestures of their own

touch.NEAR = 24 -- a finger this close to a rune or pivot counts as on it

-- left, right: names of the buttons on each side, or nil in place of one to leave its space empty, 3 at most.
-- w, h: the window. gw, gh: the game's shape. Returns the game's x, y and scale, and a list of { name, x, y, size }
-- with x and y the button's center.
function touch.layout(w, h, gw, gh, left, right)
    local beside = math.min((w - 2 * CELL) / gw, h / gh)
    local below = math.min(w / gw, (h - CELL - EDGE) / gh)
    local buttons = {}
    if beside >= below then
        local margin = (w - gw * beside) / 2
        local size = math.min(ROOMY, margin, h / 3)
        for i = 1, 3 do
            local y = h / 2 + (i - 2) * size
            if left[i] then table.insert(buttons, { left[i], margin / 2, y, size }) end
            if right[i] then table.insert(buttons, { right[i], w - margin / 2, y, size }) end
        end
        return margin, (h - gh * beside) / 2, beside, buttons
    end
    local size = math.min(ROOMY, (w - 8) / 6, h - EDGE - gh * below)
    for i = 1, 3 do
        local y = h - EDGE - size / 2
        if left[i] then table.insert(buttons, { left[i], w / 2 + (i - 3.5) * size, y, size }) end
        if right[i] then table.insert(buttons, { right[i], w / 2 + (i - 0.5) * size, y, size }) end
    end
    return (w - gw * below) / 2, (h - EDGE - size - gh * below) / 2, below, buttons
end

return touch
