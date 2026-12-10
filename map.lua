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

    -- check the actual blob shape, not an imaginary square blob.
    for _, point in ipairs(blobPoints) do
        if not pointIsWalkable(x + point.x * scale, y + point.y * scale) then
            return false
        end
    end

    return true
end

function map.blobTouchesCircle(x, y, size, circleX, circleY, radius)
    local scale = size / blobHitboxWidth
    local radiusSquared = radius * radius

    for _, point in ipairs(blobPoints) do
        local dx = x + point.x * scale - circleX
        local dy = y + point.y * scale - circleY
        if dx * dx + dy * dy <= radiusSquared then
            return true
        end
    end

    return false
end

function map.blobTouchesBox(x, y, size, boxX, boxY, boxWidth, boxHeight)
    local scale = size / blobHitboxWidth
    local halfWidth = boxWidth / 2
    local halfHeight = boxHeight / 2

    for _, point in ipairs(blobPoints) do
        local blobX = x + point.x * scale
        local blobY = y + point.y * scale
        if math.abs(blobX - boxX) <= halfWidth and math.abs(blobY - boxY) <= halfHeight then
            return true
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
