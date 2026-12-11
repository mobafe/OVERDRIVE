local map = {}
local ground
local overlay
local overlayData
local hitbox
local blobPoints = {}
local blobHitboxWidth
local groundX
local groundY
local worldWidth
local worldHeight

function map.load()
    -- map pices are arriving, dont drop the hitbox or blob go walkies.
    ground = love.graphics.newImage("assets/map.png")
    overlay = love.graphics.newImage("assets/map_overlay.png")
    overlayData = love.image.newImageData("assets/map_overlay.png")
    hitbox = love.image.newImageData("assets/map_hitbox.png")
    local blobHitbox = love.image.newImageData("assets/blobhitbox.png")
    blobPoints = {}
    blobHitboxWidth = blobHitbox:getWidth()

    -- save the blob shape once, so it dont check empty pixels all day.
    for y = 0, blobHitbox:getHeight() - 1 do
        for x = 0, blobHitboxWidth - 1 do
            local _, _, _, alpha = blobHitbox:getPixel(x, y)
            if alpha > 0.05 then
                table.insert(blobPoints, {
                    x = x + 0.5 - blobHitboxWidth / 2,
                    y = y + 0.5 - blobHitbox:getHeight() / 2,
                })
            end
        end
    end

    if #blobPoints == 0 then
        error("assets/blobhitbox.png has no visible hitbox pixels")
    end

    worldWidth = overlay:getWidth()
    worldHeight = overlay:getHeight()
    groundX = math.floor((worldWidth - ground:getWidth()) / 2)
    groundY = math.floor((worldHeight - ground:getHeight()) / 2)

    -- grass goes in the middel so the edge stuff has somewhere to sit, neat-ish.
end

function map.getWidth()
    return worldWidth
end

function map.getHeight()
    return worldHeight
end

local function pointIsWalkable(x, y)
    x = math.floor(x)
    y = math.floor(y)

    if x < 0 or y < 0 or x >= worldWidth or y >= worldHeight then
        return false
    end

    local red, green, blue, alpha = hitbox:getPixel(x, y)
    local brightness = (red + green + blue) / 3

    -- black pixel judges are harsh, white ones say blob can go there.
    return alpha < 0.5 or brightness > 0.5
end

function map.isWalkable(x, y, radius)
    -- check blob corners so it dont phase thru a wall like a spoopy gost.
    local edge = radius * 0.7

    return pointIsWalkable(x, y)
        and pointIsWalkable(x - edge, y - edge)
        and pointIsWalkable(x + edge, y - edge)
        and pointIsWalkable(x - edge, y + edge)
        and pointIsWalkable(x + edge, y + edge)
end

function map.isBlobWalkable(x, y, size)
    local scale = size / blobHitboxWidth
    local halfPixel = scale / 2

    -- check every bit of the blob, not an imaginary square blob.
    for _, point in ipairs(blobPoints) do
        local centerX = x + point.x * scale
        local centerY = y + point.y * scale
        local firstX = math.floor(centerX - halfPixel + 0.000001)
        local lastX = math.ceil(centerX + halfPixel - 0.000001) - 1
        local firstY = math.floor(centerY - halfPixel + 0.000001)
        local lastY = math.ceil(centerY + halfPixel - 0.000001) - 1

        for mapY = firstY, lastY do
            for mapX = firstX, lastX do
                if not pointIsWalkable(mapX, mapY) then
                    return false
                end
            end
        end
    end

    return true
end

function map.blobTouchesCircle(x, y, size, circleX, circleY, radius)
    local scale = size / blobHitboxWidth
    local radiusSquared = radius * radius
    local halfPixel = scale / 2

    for _, point in ipairs(blobPoints) do
        local dx = x + point.x * scale - circleX
        local dy = y + point.y * scale - circleY
        local nearestX = math.max(0, math.abs(dx) - halfPixel)
        local nearestY = math.max(0, math.abs(dy) - halfPixel)
        if nearestX * nearestX + nearestY * nearestY <= radiusSquared then
            return true
        end
    end

    return false
end

function map.blobTouchesBox(x, y, size, boxX, boxY, boxWidth, boxHeight)
    local scale = size / blobHitboxWidth
    local halfWidth = boxWidth / 2
    local halfHeight = boxHeight / 2
    local halfPixel = scale / 2

    for _, point in ipairs(blobPoints) do
        local blobX = x + point.x * scale
        local blobY = y + point.y * scale
        if math.abs(blobX - boxX) <= halfWidth + halfPixel
            and math.abs(blobY - boxY) <= halfHeight + halfPixel then
            return true
        end
    end

    return false
end

function map.blobTouchesRows(x, y, size, rows, shapeX, shapeY, shapeScale, clipBottom)
    local blobScale = size / blobHitboxWidth
    local blobHalf = blobScale / 2

    -- check the actual skinny shape, not its giant invisible rectangle lol.
    for _, point in ipairs(blobPoints) do
        local blobX = x + point.x * blobScale
        local blobY = y + point.y * blobScale
        local firstRow = math.floor((blobY - blobHalf - shapeY) / shapeScale + 0.000001)
        local lastRow = math.ceil((blobY + blobHalf - shapeY) / shapeScale - 0.000001) - 1

        for rowIndex = firstRow, lastRow do
            local row = rows[rowIndex + 1]
            if row then
                local rowTop = shapeY + rowIndex * shapeScale
                local rowBottom = math.min(rowTop + shapeScale, clipBottom)
                local blobLeft = blobX - blobHalf
                local blobRight = blobX + blobHalf
                local rowLeft = shapeX + row.left * shapeScale
                local rowRight = shapeX + (row.right + 1) * shapeScale

                if blobY + blobHalf >= rowTop and blobY - blobHalf <= rowBottom
                    and blobRight >= rowLeft and blobLeft <= rowRight then
                    return true
                end
            end
        end
    end

    return false
end

local function pointIsOverlayClear(x, y)
    x = math.floor(x)
    y = math.floor(y)

    if x < 0 or y < 0 or x >= worldWidth or y >= worldHeight then
        return false
    end

    -- see if a tree pixel is lurking here, sneaky little branch.
    local red, green, blue, alpha = overlayData:getPixel(x, y)
    return alpha < 0.1
end

function map.canSpawnOrb(x, y, radius)
    -- orbs need personal space or they bonk into the decor and cry.
    local edge = radius + 1

    return map.isWalkable(x, y, radius)
        and pointIsOverlayClear(x, y)
        and pointIsOverlayClear(x - edge, y)
        and pointIsOverlayClear(x + edge, y)
        and pointIsOverlayClear(x, y - edge)
        and pointIsOverlayClear(x, y + edge)
        and pointIsOverlayClear(x - edge, y - edge)
        and pointIsOverlayClear(x + edge, y - edge)
        and pointIsOverlayClear(x - edge, y + edge)
        and pointIsOverlayClear(x + edge, y + edge)
end

function map.drawGround(cameraX, cameraY)
    -- grass goes under the whole party, what a ground-breaking idea.
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(ground, groundX - cameraX, groundY - cameraY)
end

function map.drawOverlay(cameraX, cameraY) --heehee
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(overlay, -cameraX, -cameraY)

    -- love.graphics.draw(overlay, 0, 0, 0, 2, 2) -- made the trees huuuge. very bad.
end

return map
