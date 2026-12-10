local map = {}
local ground
local overlay
local hitbox
local groundX
local groundY
local worldWidth
local worldHeight

function map.load()
    ground = love.graphics.newImage("assets/map.png")
    overlay = love.graphics.newImage("assets/map_overlay.png")
    hitbox = love.image.newImageData("assets/map_hitbox.png")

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

    -- clear bits and white bits are walkable; black bits say nope to blob, how rude.
    return alpha < 0.5 or brightness > 0.5
end

function map.isWalkable(x, y, radius)
    local edge = radius * 0.7

    return pointIsWalkable(x, y)
        and pointIsWalkable(x - edge, y - edge)
        and pointIsWalkable(x + edge, y - edge)
        and pointIsWalkable(x - edge, y + edge)
        and pointIsWalkable(x + edge, y + edge)
end

function map.drawGround(cameraX, cameraY)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(ground, groundX - cameraX, groundY - cameraY)
end

function map.drawOverlay(cameraX, cameraY)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(overlay, -cameraX, -cameraY)

    -- love.graphics.draw(overlay, 0, 0, 0, 2, 2) -- made the trees huuuge. very bad.
end

return map
