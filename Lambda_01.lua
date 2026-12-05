--[[
    SISTEMA DE CARTELERIA HD - ComputerCraft: Tweaked
    Usa los caracteres 128-159 (bloques de 2x3 subpixeles)
    Principal: 5x2 bloques = 200x72 pixeles
    Laterales: 2x1 bloques =  72x30 pixeles
]]

local CONFIG = {
    monitors = { main = "monitor_0", left = "monitor_1", right = "monitor_2" },
    main  = { title = "HELIX", subtitle = "PLANTA DE ENERGIA", id = "H-01" },
    left  = { title = "COOLANT", message = "SYSTEM", id = "C1", arrow = "<" },
    right = { title = "REACTOR", message = "ACCESS", id = "R1", arrow = ">" },
}

-- Colores propios (se redefine la paleta de cada monitor)
local BG, TXT, ACC, EMB, DARK =
    colors.blue, colors.white, colors.yellow, colors.cyan, colors.black
local PALETTE = {
    [BG] = 0x16243A, [TXT] = 0xF2F2F2, [ACC] = 0xF2C230,
    [EMB] = 0x3FC7C0, [DARK] = 0x0B0F16,
}

-- Fuente 5x7: cada numero es una fila (5 bits)
local FONT = {
    A={14,17,17,31,17,17,17}, B={30,17,17,30,17,17,30}, C={14,17,16,16,16,17,14},
    D={30,17,17,17,17,17,30}, E={31,16,16,30,16,16,31}, F={31,16,16,30,16,16,16},
    G={14,17,16,23,17,17,15}, H={17,17,17,31,17,17,17}, I={14,4,4,4,4,4,14},
    J={7,2,2,2,2,18,12},      K={17,18,20,24,20,18,17}, L={16,16,16,16,16,16,31},
    M={17,27,21,21,17,17,17}, N={17,25,21,19,17,17,17}, O={14,17,17,17,17,17,14},
    P={30,17,17,30,16,16,16}, Q={14,17,17,17,21,18,13}, R={30,17,17,30,20,18,17},
    S={15,16,16,14,1,1,30},   T={31,4,4,4,4,4,4},       U={17,17,17,17,17,17,14},
    V={17,17,17,17,17,10,4},  W={17,17,17,21,21,21,10}, X={17,17,10,4,10,17,17},
    Y={17,17,10,4,4,4,4},     Z={31,1,2,4,8,16,31},
    ["0"]={14,17,19,21,25,17,14}, ["1"]={4,12,4,4,4,4,14},
    ["2"]={14,17,1,2,4,8,31},     ["3"]={30,1,1,14,1,1,30},
    ["4"]={2,6,10,18,31,2,2},     ["5"]={31,16,30,1,1,17,14},
    ["6"]={6,8,16,30,17,17,14},   ["7"]={31,1,2,4,8,8,8},
    ["8"]={14,17,17,14,17,17,14}, ["9"]={14,17,17,15,1,2,12},
    ["-"]={0,0,0,31,0,0,0},       ["<"]={2,4,8,16,8,4,2},
    [">"]={8,4,2,1,2,4,8},        [" "]={0,0,0,0,0,0,0},
}

--------------------------------------------------
-- LIENZO (coordenadas en pixeles, empiezan en 0)
--------------------------------------------------
local function newCanvas(mon)
    local cw, ch = mon.getSize()
    local c = { cw = cw, ch = ch, w = cw * 2, h = ch * 3, px = {} }
    for i = 0, c.w * c.h - 1 do c.px[i] = BG end
    return c
end

local function set(c, x, y, col)
    if x >= 0 and y >= 0 and x < c.w and y < c.h then
        c.px[y * c.w + x] = col
    end
end

local function rect(c, x, y, w, h, col)
    for j = y, y + h - 1 do
        for i = x, x + w - 1 do set(c, i, j, col) end
    end
end

local function textWidth(s, sx) return #s * 6 * sx - sx end

local function drawText(c, x, y, s, col, sx, sy)
    for n = 1, #s do
        local g = FONT[s:sub(n, n):upper()] or FONT[" "]
        for row = 1, 7 do
            for bit = 0, 4 do
                if math.floor(g[row] / 2 ^ (4 - bit)) % 2 == 1 then
                    rect(c, x + (n - 1) * 6 * sx + bit * sx,
                         y + (row - 1) * sy, sx, sy, col)
                end
            end
        end
    end
end

-- Escala horizontal mas grande que entre en el ancho dado
local function fit(s, width, max)
    local sx = max
    while sx > 1 and textWidth(s, sx) > width do sx = sx - 1 end
    return sx
end

local function centerText(c, x, w, y, s, col, sx, sy)
    drawText(c, x + math.floor((w - textWidth(s, sx)) / 2), y, s, col, sx, sy)
end

-- Convierte el lienzo en caracteres de 2x3
local function render(mon, c)
    local hex = colors.toBlit
    for cy = 0, c.ch - 1 do
        local chars, fgs, bgs = {}, {}, {}
        for cx = 0, c.cw - 1 do
            local p = {}
            for i = 0, 5 do
                p[i + 1] = c.px[(cy * 3 + math.floor(i / 2)) * c.w + cx * 2 + i % 2]
            end
            local bg, fg, mask = p[6], nil, 0
            for i = 1, 5 do
                if p[i] ~= bg then
                    fg = fg or p[i]
                    mask = mask + 2 ^ (i - 1)
                end
            end
            chars[#chars + 1] = string.char(128 + mask)
            fgs[#fgs + 1] = hex(fg or bg)
            bgs[#bgs + 1] = hex(bg)
        end
        mon.setCursorPos(1, cy + 1)
        mon.blit(table.concat(chars), table.concat(fgs), table.concat(bgs))
    end
end

--------------------------------------------------
-- CARTELES
--------------------------------------------------

-- Emblema original: anillo hexagonal con nucleo
local function emblem(c, cx, cy, r)
    for y = -r, r do
        for x = -r, r do
            local ax, ay = math.abs(x), math.abs(y)
            local d = math.max(ax, ax * 0.5 + ay * 0.866)
            if (d <= r and d >= r - 4) or x * x + y * y <= (r / 3) ^ 2 then
                set(c, cx + x, cy + y, EMB)
            end
        end
    end
end

local function drawMain(c, cfg)
    -- franja superior de advertencia
    for y = 0, 5 do
        for x = 0, c.w - 1 do
            set(c, x, y, (x + y) % 12 < 6 and ACC or DARK)
        end
    end
    local textArea = c.w - 62
    local sx = fit(cfg.title, textArea, 4)
    drawText(c, 8, 15, cfg.title, TXT, sx, 3)
    rect(c, 8, 39, textArea - 6, 3, ACC)
    drawText(c, 8, 47, cfg.subtitle, TXT, fit(cfg.subtitle, textArea, 2), 2)
    emblem(c, c.w - 28, 36, 22)
    rect(c, 0, c.h - 6, c.w, 6, DARK)
    drawText(c, c.w - textWidth(cfg.id, 1) - 4, c.h - 15, cfg.id, ACC, 1, 1)
end

local function drawSide(c, cfg)
    local side = 14
    local body = c.w - side * 2
    rect(c, 0, 0, side, c.h, DARK)
    rect(c, c.w - side, 0, side, c.h, TXT)
    centerText(c, 0, side, 8, cfg.arrow, ACC, 2, 2)
    centerText(c, side, body, 6, cfg.title, TXT, 1, 1)
    centerText(c, side, body, 17, cfg.message, ACC, 1, 1)
    centerText(c, c.w - side, side, 11, cfg.id, DARK, 1, 1)
end

--------------------------------------------------
-- INICIO
--------------------------------------------------
local function show(name, draw, cfg)
    local mon = peripheral.wrap(name)
    if not mon or not mon.blit then
        print("ERROR: no se encontro " .. name)
        return
    end
    mon.setTextScale(0.5)
    for col, rgb in pairs(PALETTE) do mon.setPaletteColour(col, rgb) end
    local c = newCanvas(mon)
    draw(c, cfg)
    render(mon, c)
    print("OK: " .. name)
end

show(CONFIG.monitors.main, drawMain, CONFIG.main)
show(CONFIG.monitors.left, drawSide, CONFIG.left)
show(CONFIG.monitors.right, drawSide, CONFIG.right)

run()
