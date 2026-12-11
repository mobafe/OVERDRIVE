local variables = require("variable_manager")
local map = require("map")
local events = {}
local lineImage
local rocketImage
local rocketQuad
local beepSound
local launchSound
local hitSound
local fireballImage
local fireballWhooshSound
local squirtSound
local rocketWidth
local rocketHeight
local rocketSourceWidth
local rocketSourceHeight
local rocketScale = 0.35
local rocketSpeed = 750
local activeRocket
local hitTimer = 0
local fireballEvent
local flyingFireballs = {}
local fireballFadeTime = 0.7
local fireballSpeed = 240
local fireballLife = 1.6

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
    fireballImage = love.graphics.newImage("assets/fireball.png")
    fireballWhooshSound = love.audio.newSource("assets/firewhoosh.wav", "static")
    squirtSound = love.audio.newSource("assets/squirt.wav", "static")

    -- big fireball goes woosh, tiny ones go squirt. audio science lol.
    local rocketData = love.image.newImageData("assets/rocket.png")
    local left, top, width, height = findRocketBounds(rocketData)
    rocketQuad = love.graphics.newQuad(left, top, width, height, rocketData:getWidth(), rocketData:getHeight())
    rocketSourceWidth = width
    rocketSourceHeight = height
    rocketWidth = height * rocketScale
    rocketHeight = width * rocketScale
    lineImage:setFilter("linear", "linear")
    rocketImage:setFilter("linear", "linear")
    fireballImage:setFilter("nearest", "nearest")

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

function events.fireball(playerX, playerY, playerSize)
    if fireballEvent then
        return
    end

    local radius = fireballImage:getWidth() * 0.9
    local edge = math.ceil(radius + 1)
    local x
    local y

    -- try safe spots so the fireball dont spawn on blob or in a wall lol.
    for attempt = 1, 100 do
        local tryX = love.math.random(edge, map.getWidth() - edge)
        local tryY = love.math.random(edge, map.getHeight() - edge)

        if map.canSpawnOrb(tryX, tryY, radius)
            and not map.blobTouchesCircle(playerX, playerY, playerSize, tryX, tryY, radius) then
            x = tryX
            y = tryY
            break
        end
    end

    if not x then
        return
    end

    fireballWhooshSound:stop()
    fireballWhooshSound:play()
    fireballEvent = {
        x = x,
        y = y,
        timer = 0,
        alpha = 0,
    }

    -- random map spot so blob cant predict the spicy orb lol.
    -- fireballEvent.alpha = 999 -- whoops, blob got flashbanged.
end

local function damageBlob()
    variables.hearts = math.max(0, variables.hearts - 1)
    hitTimer = 0.3
    -- bonk stuff in one place so copy-paste dont eat my homework.
    hitSound:stop()
    hitSound:play()
end

function events.update(dt, playerX, playerY, playerSize, cameraX, mapWidth, mapHeight)
    hitTimer = math.max(0, hitTimer - dt)

    if fireballEvent then
        fireballEvent.timer = fireballEvent.timer + dt
        fireballEvent.alpha = math.min(1, fireballEvent.timer / fireballFadeTime)

        if not fireballEvent.hit
            and map.blobTouchesCircle(playerX, playerY, playerSize, fireballEvent.x, fireballEvent.y, fireballImage:getWidth() * 0.9) then
            damageBlob()
            fireballEvent.hit = true
        end

        if fireballEvent.timer >= fireballFadeTime then
            -- spit out four lil fireballs like a spicy sprinkler.
            squirtSound:stop()
            squirtSound:play()

            for i = 1, 4 do
                local angle = (i - 1) * math.pi / 2
                local startDistance = fireballImage:getWidth() * 0.9 + 2
                table.insert(flyingFireballs, {
                    x = fireballEvent.x + math.cos(angle) * startDistance,
                    y = fireballEvent.y + math.sin(angle) * startDistance,
                    speedX = math.cos(angle) * fireballSpeed,
                    speedY = math.sin(angle) * fireballSpeed,
                    life = fireballLife,
                    hit = false,
                })
            end

            fireballEvent = nil
        end
    end

    for i = #flyingFireballs, 1, -1 do
        local fireball = flyingFireballs[i]
        fireball.x = fireball.x + fireball.speedX * dt
        fireball.y = fireball.y + fireball.speedY * dt
        fireball.life = fireball.life - dt

        if not fireball.hit
            and map.blobTouchesCircle(playerX, playerY, playerSize, fireball.x, fireball.y, fireballImage:getWidth() * 0.4) then
            damageBlob()
            table.remove(flyingFireballs, i)
        elseif fireball.life <= 0 or fireball.x < 0 or fireball.x > mapWidth or fireball.y < 0 or fireball.y > mapHeight then
            table.remove(flyingFireballs, i)
        end
    end

    -- for i = 1, 999 do flyingFireballs = flyingFireballs end -- this did nothing. shocking.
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

        if map.blobTouchesBox(playerX, playerY, playerSize, activeRocket.x, activeRocket.y, rocketWidth, rocketHeight)
            and not activeRocket.hit then
            activeRocket.hit = true
            -- blob got bonked, play the ouch noise.
            damageBlob()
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

    if fireballEvent then
        love.graphics.setColor(1, 1, 1, fireballEvent.alpha)
        love.graphics.draw(
            fireballImage,
            fireballEvent.x - cameraX,
            fireballEvent.y - cameraY,
            0,
            1.8,
            1.8,
            fireballImage:getWidth() / 2,
            fireballImage:getHeight() / 2
        )
    end

    for _, fireball in ipairs(flyingFireballs) do
        love.graphics.setColor(1, 1, 1, math.min(1, fireball.life / 0.25))
        love.graphics.draw(
            fireballImage,
            fireball.x - cameraX,
            fireball.y - cameraY,
            0,
            0.8,
            0.8,
            fireballImage:getWidth() / 2,
            fireballImage:getHeight() / 2
        )
    end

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
