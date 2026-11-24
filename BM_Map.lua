-- Buscar monitor conectado automáticamente (o usar terminal si no hay)
local mon = peripheral.find("monitor") or term.current()
if mon.setTextScale then
    mon.setTextScale(0.5)
end
local w, h = mon.getSize()

-- Paleta de colores idéntica a la consola de Half-Life 1
mon.setPaletteColor(colors.black, 0x06090c)  -- Fondo negro consola
mon.setPaletteColor(colors.cyan, 0x28d6e8)   -- Líneas del mapa cian brillante
mon.setPaletteColor(colors.lime, 0x38a846)   -- "BLACK MESA FACILITY"
mon.setPaletteColor(colors.orange, 0xd94e1f) -- "SECTOR C"
mon.setPaletteColor(colors.red, 0xff2a2a)    -- Indicador de posición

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
-- TU MAPA CALCA-EXACTO DEL SECTOR C
-- =========================================================================
local rawMap = {
    "                                                                    ",
    "                                                                    ",
    "  #########                                                         ",
    "  #       #                                                         ",
    "  #       #                                                         ",
    "  #       #                                                         ",
    "  ######  #####                                                     ",
    "       #      ########                                              ",
    "       #      # #    #                                              ",
    "       #      # #    #                                              ",
    "       #      # #### #####        #################                 ",
    "       #      #          #       #                 #                ",
    "  ######  ############## #       #                 #                ",
    "  #   #   #           ## ##      #   ###########   #                ",
    "  #   #   #           #   #      #  #           #  ####             ",
    "  #   #   #           #   #      #  #           #      #            ",
    "  #   ### #           #   #      #  # ###   ### #      #            ",
    "  #       #           #   ########  # ###   ### #      ###########  ",
    "  #########           #                         #  #   #   #   #    ",
    "                      #                         #  #   #   #   #    ",
    "                      #   ########  # ###   ### #      ###########  ",
    "                      #   #      #  # ###   ### #      #            ",
    "             ##########   #      #  #           #      #            ",
    "            #             #      #  #           #######             ",
    "            #  ############      #   #############                  ",
    "            # #                  #           #   #                  ",
    "            # #    ###########   #           # ###                  ",
    "            # #   #           #   #######    #   #                  ",
    "            # #   #           #     ### #    #   #                  ",
    "            # #   #   #####   #     ##  #    # # #                  ",
    "            # #   #  #     #        ##  #    # # #                  ",
    "            # #####  #     #  #     #   #    #   #                  ",
    "            #    ##  #     #  #     #   #    #####                  ",
    "             ######  #     #  #     ##  #    #                      ",
    "                  #  #     #  #     ##  #    #                      ",
    "                  #  #     #  #     ### #    #                      ",
    "                  #   #####   #     #####    #                      ",
    "                  #           #         ######        #######       ",
    "                  #           #           ##  ######  #     #       ",
    "                   ###########            ##  #    #  #     #       ",
    "                                          #####    ####     ###     ",
    "                                          #####    ####     ###     ",
    "                                              #    #  #     #       ",
    "                                              ######  #     #       ",
    "                                                      #######       ",
    "                                                                    ",
    "                                                                    ",
    "                                                                    "
}

-- Recortar automáticamente filas y columnas vacías para centrar con máxima precisión
local minX, maxX = #rawMap[1], 1
local minY, maxY = #rawMap, 1
for y = 1, #rawMap do
    local row = rawMap[y]
    for x = 1, #row do
        if row:sub(x, x) == "#" then
            if x < minX then minX = x end
            if x > maxX then maxX = x end
            if y < minY then minY = y end
            if y > maxY then maxY = y end
        end
    end
end

local baseMap = {}
for y = minY, maxY do
    table.insert(baseMap, rawMap[y]:sub(minX, maxX))
end

-- Calcular escala óptima para que quepa 100% sin recortes
local mapW = #baseMap[1]
local mapH = #baseMap

local maxPxW = (w - 2) * 2
local maxPxH = (h - 6) * 3

local scale = math.max(1, math.min(math.floor(maxPxW / mapW), math.floor(maxPxH / mapH)))

local scaledGrid = {}
for y = 1, mapH do
    local row = baseMap[y]
    local expandedRow = {}
    for x = 1, mapW do
        local ch = row:sub(x, x)
        table.insert(expandedRow, string.rep(ch, scale))
    end
    local fullRow = table.concat(expandedRow)
    for sy = 1, scale do
        table.insert(scaledGrid, fullRow)
    end
end

-- Dibujar pantalla completa
local function renderScreen(blinkState)
    mon.setBackgroundColor(colors.black)
    mon.clear()

    -- 1. Título superior derecho en verde ("BLACK MESA FACILITY")
    local topTitle = "BLACK MESA FACILITY"
    mon.setTextColor(colors.lime)
    mon.setCursorPos(math.max(2, w - #topTitle - 1), 2)
    mon.write(topTitle)

    -- 2. Plano esquemático en cian centrado
    local charW = math.ceil(#scaledGrid[1] / 2)
    local charH = math.ceil(#scaledGrid / 3)
    local mapX = math.floor((w - charW) / 2) + 1
    local mapY = math.floor((h - charH) / 2) + 1

    -- "9" = colors.cyan, "f" = colors.black
    blitBitmap(mapX, mapY, scaledGrid, "9", "f")

    -- 3. Rótulo inferior izquierdo en naranja ("SECTOR C")
    mon.setTextColor(colors.orange)
    mon.setBackgroundColor(colors.black)
    mon.setCursorPos(3, h - 1)
    mon.write("SECTOR C")

    -- 4. Indicador parpadeante en el vestíbulo principal (junto a la recepción)
    if blinkState then
        local dotX = mapX + math.floor(charW * 0.80)
        local dotY = mapY + math.floor(charH * 0.36)
        mon.setCursorPos(dotX, dotY)
        mon.setTextColor(colors.red)
        mon.write("\7")
    end
end

-- Bucle principal con parpadeo sutil del punto de ubicación
local blink = true
while true do
    renderScreen(blink)
    blink = not blink
    sleep(0.8)
end
