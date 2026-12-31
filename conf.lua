function love.conf(t)
    local testing = arg[#arg] == "test"
    t.identity = "nimbaba"
    t.version = "11.5"
    t.window.title = "Nimbaba"
    t.window.width = 1280
    t.window.height = 800
    t.window.resizable = true
    t.window.minwidth = 320
    t.window.minheight = 200
    t.window.highdpi = love._os == "Web" -- or phones would draw it blurred
    t.modules.physics = false
    t.modules.joystick = false
    t.modules.window = not testing
    t.modules.graphics = not testing
    t.modules.audio = not testing
end
