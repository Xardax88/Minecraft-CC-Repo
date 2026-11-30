-- Buscar monitor conectado automáticamente (o usar terminal si no hay)
local mon = peripheral.find("monitor") or term.current()
if mon.setTextScale then
    mon.setTextScale(0.5)
end
local w, h = mon.getSize()

-- Paleta de colores estilo Half-Life 1
mon.setPaletteColor(colors.black, 0x0d131a)
mon.setPaletteColor(colors.blue, 0x2b455e)
mon.setPaletteColor(colors.cyan, 0x6ca6cd)
mon.setPaletteColor(colors.white, 0xeef5fc)
mon.setPaletteColor(colors.lightGray, 0x8fa8be)

-- Función auxiliar para dibujar texto estándar centrado
local function centerText(y, text, fg, bg)
    local x = math.floor((w - #text) / 2) + 1
    mon.setCursorPos(x, y)
    mon.setTextColor(fg)
    mon.setBackgroundColor(bg)
    mon.write(text)
end

-- Limpiar pantalla con el color base del panel
mon.setBackgroundColor(colors.blue)
mon.clear()

-- =========================================================================
-- MOTOR DE RENDERIZADO DE SUBPÍXELES (2x3 por celda)
-- =========================================================================
local function blitBitmap(startX, startY, grid, fgHex, bgHex)
    local pxH = #grid
    local pxW = #grid[1]

    for cy = 0, math.ceil(pxH / 3) - 1 do
        local chars = {}
        local fgs = {}
        local bgs = {}

        for cx = 0, math.ceil(pxW / 2) - 1 do
            local px = cx * 2 + 1
            local py = cy * 3 + 1

            local function getBit(x, y, bitVal)
                local row = grid[y]
                if not row or x > #row then return 0 end
                return (row:sub(x, x) == "#") and bitVal or 0
            end

            local code =
                getBit(px, py, 1) +
                getBit(px + 1, py, 2) +
                getBit(px, py + 1, 4) +
                getBit(px + 1, py + 1, 8) +
                getBit(px, py + 2, 16) +
                getBit(px + 1, py + 2, 32)

            if code == 63 then
                table.insert(chars, " ")
                table.insert(fgs, bgHex)
                table.insert(bgs, fgHex)
            elseif code > 31 then
                local inv = 63 - code
                table.insert(chars, string.char(128 + inv))
                table.insert(fgs, bgHex)
                table.insert(bgs, fgHex)
            else
                table.insert(chars, string.char(128 + code))
                table.insert(fgs, fgHex)
                table.insert(bgs, bgHex)
            end
        end

        mon.setCursorPos(startX, startY + cy)
        mon.blit(table.concat(chars), table.concat(fgs), table.concat(bgs))
    end
end

-- =========================================================================
-- FUENTE DE PÍXELES EXACTA (4x9 subpíxeles = 3 filas completas de monitor)
-- =========================================================================
local font4x9 = {
    A = {
        "    ",
        " ## ",
        "#  #",
        "#  #",
        "####",
        "#  #",
        "#  #",
        "#  #",
        "    "
    },
    B = {
        "    ",
        "### ",
        "#  #",
        "#  #",
        "### ",
        "#  #",
        "#  #",
        "### ",
        "    "
    },
    C = {
        "    ",
        " ###",
        "#   ",
        "#   ",
        "#   ",
        "#   ",
        "#   ",
        " ###",
        "    "
    },
    E = {
        "    ",
        "####",
        "#   ",
        "#   ",
        "### ",
        "#   ",
        "#   ",
        "####",
        "    "
    },
    F = {
        "    ",
        "####",
        "#   ",
        "#   ",
        "### ",
        "#   ",
        "#   ",
        "#   ",
        "    "
    },
    H = {
        "    ",
        "#  #",
        "#  #",
        "#  #",
        "####",
        "#  #",
        "#  #",
        "#  #",
        "    "
    },
    I = {
        "    ",
        "####",
        " ## ",
        " ## ",
        " ## ",
        " ## ",
        " ## ",
        "####",
        "    "
    },
    K = {
        "    ",
        "#  #",
        "#  #",
        "# # ",
        "##  ",
        "# # ",
        "#  #",
        "#  #",
        "    "
    },
    L = {
        "    ",
        "#   ",
        "#   ",
        "#   ",
        "#   ",
        "#   ",
        "#   ",
        "####",
        "    "
    },
    M = {
        "    ",
        "#  #",
        "####",
        "####",
        "#  #",
        "#  #",
        "#  #",
        "#  #",
        "    "
    },
    R = {
        "    ",
        "### ",
        "#  #",
        "#  #",
        "### ",
        "# # ",
        "#  #",
        "#  #",
        "    "
    },
    S = {
        "    ",
        " ###",
        "#   ",
        "#   ",
        " ## ",
        "   #",
        "   #",
        "### ",
        "    "
    },
    T = {
        "    ",
        "####",
        " ## ",
        " ## ",
        " ## ",
        " ## ",
        " ## ",
        " ## ",
        "    "
    },
    Y = {
        "    ",
        "#  #",
        "#  #",
        "#  #",
        " ## ",
        " ## ",
        " ## ",
        " ## ",
        "    "
    },
    [" "] = {
        "   ",
        "   ",
        "   ",
        "   ",
        "   ",
        "   ",
        "   ",
        "   ",
        "   "
    }
}

-- Franja blanca superior de 3 filas de alto (filas 1, 2 y 3)
mon.setBackgroundColor(colors.white)
mon.setTextColor(colors.black)
for row = 1, 3 do
    mon.setCursorPos(1, row)
    mon.write(string.rep(" ", w))
end

-- Construir lienzo de píxeles para el título (9 subpíxeles = 3 filas exactas)
local title = "BLACK MESA RESEARCH FACILITY"
local titleGrid = { "", "", "", "", "", "", "", "", "" }

for i = 1, #title do
    local ch = title:sub(i, i)
    local glyph = font4x9[ch] or font4x9[" "]
    local sep = (i < #title) and "  " or ""
    for r = 1, 9 do
        titleGrid[r] = titleGrid[r] .. glyph[r] .. sep
    end
end

local titleCharW = math.ceil(#titleGrid[1] / 2)

if titleCharW <= w - 2 then
    local startX = math.floor((w - titleCharW) / 2) + 1
    blitBitmap(startX, 1, titleGrid, "f", "0")
else
    centerText(2, title, colors.black, colors.white)
end

-- =========================================================================
-- RENDERIZADO DEL LOGO DE BLACK MESA
-- =========================================================================
local logoRadius = math.min(math.floor(w * 0.45), math.floor((h - 7) * 1.3))
local pxW = logoRadius * 2 + 4
local pxH = logoRadius * 2 + 4

pxW = pxW + (pxW % 2)
pxH = pxH + (3 - (pxH % 3)) % 3

local logoGrid = {}
local cx = pxW / 2
local cy = pxH / 2
local outerR = logoRadius
local innerR = logoRadius * 0.76

for py = 0, pxH - 1 do
    local rowChars = {}
    for px = 0, pxW - 1 do
        local dx = px - cx
        local dy = py - cy
        local dist = math.sqrt(dx * dx + dy * dy)
        local filled = false

        if dist <= outerR and dist >= innerR then
            filled = true
        elseif dist < innerR then
            if dy > innerR * 0.35 then
                filled = true
            else
                local mesaTop = -innerR * 0.12
                local mesaLeft = -innerR * 0.18
                if dy >= mesaTop and dy <= innerR * 0.35 and dx >= mesaLeft then
                    local slopeLimit = innerR * 0.45 + (dy - mesaTop) * 0.85
                    if dx <= slopeLimit then
                        filled = true
                    end
                end
            end
        end

        table.insert(rowChars, filled and "#" or " ")
    end
    table.insert(logoGrid, table.concat(rowChars))
end

local charW = pxW / 2
local charH = pxH / 3
local availableTop = 4
local availableH = h - 5
local logoX = math.floor((w - charW) / 2) + 1
local logoY = availableTop + math.floor((availableH - charH) / 2)

blitBitmap(logoX, logoY, logoGrid, "9", "b")

-- Texto inferior decorativo
if h >= 12 then
    --centerText(h - 1, "SECTOR C TEST LABS - ANOMALOUS MATERIALS", colors.lightGray, colors.blue)
end
