-- Where things go in the window: buttons in the margins, and the game in what is left. All in window units.
local touch = {}

local CELL, ROOMY = 56, 72 -- the least space a button takes, and the most
local EDGE = 12 -- keeps a row of buttons off the bottom of the screen, where phones have gestures of their own

touch.NEAR = 24 -- a finger this close to a rune or pivot counts as on it

-- left, right: names of the buttons on each side, 5 at most. Below the game they make two rows.
-- w, h: the window. gw, gh: the game's shape. whole: only scale by whole numbers. Returns the game's x, y and scale, and a list of { name, x, y, size }
-- with x and y the button's center.
function touch.layout(w, h, gw, gh, left, right, whole)
    local beside = math.min((w - 2 * CELL) / gw, h / gh)
    local below = math.min(w / gw, (h - 2 * CELL - EDGE) / gh)
    if whole then beside, below = math.max(1, math.floor(beside)), math.floor(below) end
    local buttons = {}
    local most = math.max(4, #left, #right)
    if beside >= below then
        local margin = (w - gw * beside) / 2
        local size = math.min(ROOMY, margin, h / most)
        for side, names in pairs({ [margin / 2] = left, [w - margin / 2] = right }) do
            for i, name in ipairs(names) do
                table.insert(buttons, { name, side, h / 2 + (i - (#names + 1) / 2) * size, size })
            end
        end
        return margin, (h - gh * beside) / 2, beside, buttons
    end
    local size = math.min(ROOMY, (w - 8) / most, (h - EDGE - gh * below) / 2)
    for row, names in ipairs({ left, right }) do
        for i, name in ipairs(names) do
            table.insert(buttons, { name, w / 2 + (i - (#names + 1) / 2) * size, h - EDGE - (2.5 - row) * size, size })
        end
    end
    return (w - gw * below) / 2, (h - EDGE - 2 * size - gh * below) / 2, below, buttons
end

return touch
