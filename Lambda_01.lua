
--[[
    BLACK MESA - LAMBDA REACTOR COMPLEX
    ComputerCraft: Tweaked
    Wired Modem Network

    Monitores:
      MAIN  = 5x2 bloques
      LEFT  = 2x1 bloques
      RIGHT = 2x1 bloques
]]

--------------------------------------------------
-- CONFIGURACION
--------------------------------------------------

local CONFIG = {

    monitors = {
        main  = "monitor_0",
        left  = "monitor_1",
        right = "monitor_2"
    },

    -- CARTEL PRINCIPAL
    main = {
        title = "LAMBDA",
        subtitle = "REACTOR COMPLEX",
        background = colors.cyan,
        logoBackground = colors.orange,
        foreground = colors.white,
        identifier = "LRC"
    },

    -- CAMINO IZQUIERDO
    left = {
        title = "COOLANT",
        message = "SYSTEM",
        identifier = "C1",
        arrow = "<",

        background = colors.cyan,
        foreground = colors.white,
        arrowBackground = colors.black,
        identifierBackground = colors.white,
        identifierForeground = colors.cyan
    },

    -- CAMINO DERECHO
    right = {
        title = "REACTOR",
        message = "ACCESS",
        identifier = "R1",
        arrow = ">",

        background = colors.cyan,
        foreground = colors.white,
        arrowBackground = colors.black,
        identifierBackground = colors.white,
        identifierForeground = colors.cyan
    }
}

--------------------------------------------------
-- UTILIDADES DE DIBUJO
--------------------------------------------------

local function fill(mon, x, y, w, h, bg)
    mon.setBackgroundColor(bg)

    for row = y, y + h - 1 do
        mon.setCursorPos(x, row)
        mon.write(string.rep(" ", math.max(0, w)))
    end
end

local function text(mon, x, y, value, fg, bg, maxWidth)
    value = tostring(value)

    if maxWidth then
        value = value:sub(1, maxWidth)
    end

    mon.setCursorPos(x, y)
    mon.setTextColor(fg)
    mon.setBackgroundColor(bg)
    mon.write(value)
end

local function centered(mon, x, y, width, value, fg, bg)
    value = tostring(value):sub(1, width)

    local pos = x + math.floor((width - #value) / 2)

    text(mon, pos, y, value, fg, bg)
end

local function getMonitor(name)
    if not peripheral.isPresent(name) then
        return nil, "No encontrado: " .. name
    end

    local mon = peripheral.wrap(name)

    if not mon or not mon.getSize then
        return nil, "No es un monitor: " .. name
    end

    mon.setTextScale(1)
    mon.setBackgroundColor(colors.black)
    mon.clear()

    return mon
end

--------------------------------------------------
-- LOGOTIPO LAMBDA
--------------------------------------------------

local function drawLambda(mon, x, y, bg)

    -- Cuadro naranja
    fill(mon, x, y, 9, 9, bg)

    -- Lambda estilizada en blanco
    local pattern = {
        "...#.....",
        "...#.....",
        "..#.#....",
        "..#.#....",
        ".#...#...",
        ".#...#...",
        "#.....#..",
        "#.....#..",
        "#.....#.."
    }

    for row, line in ipairs(pattern) do
        for col = 1, #line do
            if line:sub(col, col) == "#" then
                fill(mon, x + col - 1, y + row - 1, 1, 1,
                    colors.white)
            end
        end
    end
end

--------------------------------------------------
-- CARTEL PRINCIPAL
--------------------------------------------------

local function drawMain(mon, cfg)

    local w, h = mon.getSize()

    fill(mon, 1, 1, w, h, colors.black)

    -- Franjas principales
    local sideWidth = 4
    local rightWidth = 7
    local bodyX = sideWidth + 1
    local bodyWidth = w - sideWidth - rightWidth

    fill(mon, bodyX, 1, bodyWidth, h, cfg.background)
    fill(mon, w - rightWidth + 1, 1, rightWidth, h,
        colors.white)

    -- Logotipo
    drawLambda(mon, bodyX + 1, 2, cfg.logoBackground)

    -- Texto principal
    local tx = bodyX + 12
    local available = bodyWidth - 13

    text(mon, tx, 4, cfg.title,
        colors.black, colors.white, available)

    text(mon, tx, 8, cfg.subtitle,
        cfg.foreground, cfg.background, available)

    -- Identificador
    centered(mon, w - rightWidth + 1, 5,
        rightWidth, cfg.identifier,
        colors.black, colors.white)

    -- Indicador lateral
    centered(mon, 1, math.floor(h / 2),
        sideWidth, ">", colors.white, colors.black)
end

--------------------------------------------------
-- CARTELES LATERALES
--------------------------------------------------

local function drawSide(mon, cfg)

    local w, h = mon.getSize()

    fill(mon, 1, 1, w, h, colors.black)

    local arrowWidth = 3
    local tagWidth = 3
    local bodyX = arrowWidth + 1
    local bodyWidth = w - arrowWidth - tagWidth

    -- Paneles
    fill(mon, 1, 1, arrowWidth, h,
        cfg.arrowBackground)

    fill(mon, bodyX, 1, bodyWidth, h,
        cfg.background)

    fill(mon, w - tagWidth + 1, 1, tagWidth, h,
        cfg.identifierBackground)

    -- Flecha
    centered(mon, 1, math.floor((h + 1) / 2),
        arrowWidth, cfg.arrow,
        colors.white, cfg.arrowBackground)

    -- Mensajes
    if h >= 5 then
        centered(mon, bodyX, 2, bodyWidth,
            cfg.title, cfg.foreground, cfg.background)

        centered(mon, bodyX, 4, bodyWidth,
            cfg.message, cfg.foreground, cfg.background)
    else
        centered(mon, bodyX, math.floor(h / 2),
            bodyWidth, cfg.title,
            cfg.foreground, cfg.background)
    end

    -- Identificador del sector
    centered(mon, w - tagWidth + 1,
        math.floor((h + 1) / 2),
        tagWidth, cfg.identifier,
        cfg.identifierForeground,
        cfg.identifierBackground)
end

--------------------------------------------------
-- INICIALIZACION
--------------------------------------------------

local function run()

    local main, errMain = getMonitor(CONFIG.monitors.main)
    local left, errLeft = getMonitor(CONFIG.monitors.left)
    local right, errRight = getMonitor(CONFIG.monitors.right)

    local errors = {}

    if main then
        drawMain(main, CONFIG.main)
    else
        errors[#errors + 1] = errMain
    end

    if left then
        drawSide(left, CONFIG.left)
    else
        errors[#errors + 1] = errLeft
    end

    if right then
        drawSide(right, CONFIG.right)
    else
        errors[#errors + 1] = errRight
    end

    print("BLACK MESA - SIGNAGE SYSTEM")
    print("----------------------------")

    print("MAIN:  " .. (main and "OK" or "ERROR"))
    print("LEFT:  " .. (left and "OK" or "ERROR"))
    print("RIGHT: " .. (right and "OK" or "ERROR"))

    for _, err in ipairs(errors) do
        print(err)
    end
end

run()
