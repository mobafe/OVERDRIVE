local variables = require("variable_manager")
local events = {}
local lineImage
local rocketImage
local rocketQuad
local beepSound
local launchSound
local hitSound
local rocketWidth
local rocketHeight
local rocketSourceWidth
local rocketSourceHeight
local rocketScale = 0.35
local rocketSpeed = 750
local activeRocket
local hitTimer = 0

local function findRocketBounds(imageData)
    local minX = imageData:getWidth()
    local minY = imageData:getHeight()
    local maxX = -1
    local maxY = -1

    -- find the rocket pixels hiding in the huge empty png lol.
    for y = 0, imageData:getHeight() - 1 do
        for x = 0, imageData:getWidth() - 1 do
            local _, _, _, alpha = imageData:getPixel(x, y)

            if alpha > 0.05 then
                minX = math.min(minX, x)
                minY = math.min(minY, y)
                maxX = math.max(maxX, x)
                maxY = math.max(maxY, y)
            end
        end
    end

    return minX, minY, maxX - minX + 1, maxY - minY + 1
end

function events.load()
    lineImage = love.graphics.newImage("assets/line.png")
    rocketImage = love.graphics.newImage("assets/rocket.png")
    beepSound = love.audio.newSource("assets/beepbeepbeeep.mp3", "static")
    launchSound = love.audio.newSource("assets/launch.mp3", "static")
    hitSound = love.audio.newSource("assets/hit.mp3", "static")

    local rocketData = love.image.newImageData("assets/rocket.png")
    local left, top, width, height = findRocketBounds(rocketData)
    rocketQuad = love.graphics.newQuad(left, top, width, height, rocketData:getWidth(), rocketData:getHeight())
    rocketSourceWidth = width
    rocketSourceHeight = height
    rocketWidth = height * rocketScale
    rocketHeight = width * rocketScale
    lineImage:setFilter("linear", "linear")
    rocketImage:setFilter("linear", "linear")

    -- beep first, rocket later. seems like a fair warning system.
end

function events.rocket()
    if activeRocket then
        return
    end

    beepSound:stop()
    beepSound:play()
    activeRocket = {
        phase = "warning",
        timer = math.max(1, beepSound:getDuration()),
        y = 0,
        x = -rocketWidth,
        hit = false,
    }

    -- events.rocket() -- oops this called itself forever, very bad.
end

function events.update(dt, playerX, playerY, playerSize, cameraX, mapWidth, mapHeight)
    hitTimer = math.max(0, hitTimer - dt)

    if not activeRocket then
        return
    end

    if activeRocket.phase == "warning" then
        activeRocket.y = playerY
        activeRocket.timer = activeRocket.timer - dt

        if activeRocket.timer <= 0 then
            local minY = rocketHeight / 2
            local maxY = math.max(minY, mapHeight - rocketHeight / 2)
            local minX = rocketWidth / 2
            local maxX = math.max(minX, mapWidth - rocketWidth / 2)

            activeRocket.phase = "flying"
            activeRocket.x = math.max(minX, math.min(maxX, cameraX - rocketWidth))
            activeRocket.y = math.max(minY, math.min(maxY, playerY))
            launchSound:stop()
            launchSound:play()
            -- start on the map, then let the rocket leave properly.
        end
    else
        local offscreenX = mapWidth + rocketWidth / 2
        activeRocket.x = math.min(activeRocket.x + rocketSpeed * dt, offscreenX)

        local touchingX = math.abs(activeRocket.x - playerX) < (rocketWidth + playerSize) / 2
        local touchingY = math.abs(activeRocket.y - playerY) < (rocketHeight + playerSize) / 2

        if touchingX and touchingY and not activeRocket.hit then
            variables.hearts = math.max(0, variables.hearts - 1)
            activeRocket.hit = true
            hitTimer = 0.3
            -- blob got bonked, play the ouch noise.
            hitSound:stop()
            hitSound:play()
        end

        if activeRocket.x >= offscreenX then
            activeRocket = nil
        end
    end
end

function events.blobIsHit()
    return hitTimer > 0
end

function events.draw(cameraX, cameraY)
    local screenWidth = love.graphics.getWidth()

    if activeRocket and activeRocket.phase == "warning" then
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(
            lineImage,
            screenWidth / 2,
            activeRocket.y - cameraY,
            0,
            screenWidth / lineImage:getWidth(),
            1,
            lineImage:getWidth() / 2,
            lineImage:getHeight() / 2
        )
    elseif activeRocket then
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(
            rocketImage,
            rocketQuad,
            activeRocket.x - cameraX,
            activeRocket.y - cameraY,
            math.pi / 2,
            rocketScale,
            rocketScale,
            rocketSourceWidth / 2,
            rocketSourceHeight / 2
        )
    end

    love.graphics.setColor(1, 1, 1, 1)
end

return events
