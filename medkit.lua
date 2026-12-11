local map = require("map")
local variables = require("variable_manager")
local medkit = {}
local medkitImage
local healSound
local activeMedkit
local spawnInterval = 60
local spawnRetryTime = 1
local spawnTimer = spawnInterval

-- try random clear map spots so the medkit dont spawn in a tree or on blob.
local function spawnMedkit(playerX, playerY, playerRadius)
    local radius = math.max(medkitImage:getWidth(), medkitImage:getHeight()) / 2
    local edge = math.ceil(radius + 2)

    for attempt = 1, 100 do
        local x = love.math.random(edge, map.getWidth() - edge)
        local y = love.math.random(edge, map.getHeight() - edge)
        local blobTooClose = map.blobTouchesCircle(
            playerX,
            playerY,
            playerRadius * 2,
            x,
            y,
            radius + playerRadius + 40
        )

        if map.canSpawnOrb(x, y, radius) and not blobTooClose then
            activeMedkit = {
                x = x,
                y = y,
                radius = radius,
            }
            return true
        end
    end

    return false
end

-- load the medkit picture and its heal-y sound.
function medkit.load()
    medkitImage = love.graphics.newImage("assets/medkit.png")
    medkitImage:setFilter("nearest", "nearest")
    healSound = love.audio.newSource("assets/heal.mp3", "static")
end

-- spawn one medkit per minute at most, and keep it around till blob needs it.
function medkit.update(dt, playerX, playerY, playerRadius)
    spawnTimer = spawnTimer - dt

    if spawnTimer <= 0 then
        if not activeMedkit then
            if spawnMedkit(playerX, playerY, playerRadius) then
                spawnTimer = spawnInterval
            else
                spawnTimer = spawnRetryTime
            end
        else
            spawnTimer = spawnInterval
        end
    end

    if activeMedkit and variables.hearts < variables.maxHearts
        and map.blobTouchesCircle(
            playerX,
            playerY,
            playerRadius * 2,
            activeMedkit.x,
            activeMedkit.y,
            activeMedkit.radius
        ) then
        variables.hearts = math.min(variables.maxHearts, variables.hearts + 1)
        activeMedkit = nil
        healSound:stop()
        healSound:play()
    end
end

-- draw the pickup in map space, so it stays put while the camera moves.
function medkit.draw(cameraX, cameraY)
    if not activeMedkit then
        return
    end

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(
        medkitImage,
        activeMedkit.x - cameraX,
        activeMedkit.y - cameraY,
        0,
        1,
        1,
        medkitImage:getWidth() / 2,
        medkitImage:getHeight() / 2
    )
end

return medkit
