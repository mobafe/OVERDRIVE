local map = require("map")
local variables = require("variable_manager")
local orbs = {}
local activeOrbs = {}
local orbImage
local popSound
local orbScale = 0.65
local spawnTimer = 0.5
local spawnInterval = 0.2
local orbBrightness = 0.85
local magnetRange = 140
local magnetSpeed = 70
local magnetApproach = 2
local magnetResponse = 5
local floatTime = 0

-- same max brightness each time, so the colors dont go blindingly bonkers.
local function makeColor()
    local red = love.math.random()
    local green = love.math.random()
    local blue = love.math.random()
    local brightest = math.max(red, green, blue)

    if brightest == 0 then
        brightest = 1
    end

    return red / brightest * orbBrightness,
        green / brightest * orbBrightness,
        blue / brightest * orbBrightness
end

local function isFarFromOtherOrbs(x, y, radius)
    for _, orb in ipairs(activeOrbs) do
        local dx = x - orb.x
        local dy = y - orb.y
        local distance = math.sqrt(dx * dx + dy * dy)

        if distance < radius + orb.radius + 10 then
            return false
        end
    end

    return true
end

local function spawnOrb(playerX, playerY, playerRadius)
    local radius = orbImage:getWidth() * orbScale / 2
    local edge = math.floor(radius + 2)

    -- try a bunch of spots cuz the trees and hitbox are picky lil gremlins.
    for attempt = 1, 80 do
        local x = love.math.random(edge, map.getWidth() - edge)
        local y = love.math.random(edge, map.getHeight() - edge)
        local dx = x - playerX
        local dy = y - playerY
        local distance = math.sqrt(dx * dx + dy * dy)

        if distance > radius + playerRadius + 40
            and map.canSpawnOrb(x, y, radius)
            and isFarFromOtherOrbs(x, y, radius) then
            local red, green, blue = makeColor()

            table.insert(activeOrbs, {
                x = x,
                y = y,
                radius = radius,
                red = red,
                green = green,
                blue = blue,
                alpha = 0,
                velocityX = 0,
                velocityY = 0,
                floatOffset = love.math.random() * math.pi * 2,
            })

            return
        end
    end
end

-- set the orb crowd limit for this level band, so it gets busier in chunks.
local function getMaxOrbsAtOnce()
    if variables.level <= 2 then
        return 25
    elseif variables.level <= 4 then
        return 75
    elseif variables.level <= 7 then
        return 125
    end

    -- level 8 and up stay at 155 for now, thats a whole lotta orbs.
    return 155
end

function orbs.load()
    local imageData = love.image.newImageData("assets/orb.png")

    -- turn red orb grey first, or tinting it made the colors look wonky.
    imageData:mapPixel(function(x, y, red, green, blue, alpha)
        local gray = (red + green + blue) / 3
        return gray, gray, gray, alpha
    end)

    orbImage = love.graphics.newImage(imageData)
    orbImage:setFilter("linear", "linear")
    popSound = love.audio.newSource("assets/pop.mp3", "static")

    -- love.graphics.newImage("assets/orb.png") -- red only, so colors looked kinda busted.
    -- love.audio.newSource("assets/sludge.mp3", "stream") -- oops, thats the wrong noise.
end

function orbs.update(dt, playerX, playerY, playerRadius)
    -- tiny floaty timer, very sciency. probably.
    floatTime = floatTime + dt
    spawnTimer = spawnTimer - dt
    if spawnTimer <= 0 then
        local maxOrbsAtOnce = getMaxOrbsAtOnce()
        -- dont spawn past the cap or the map turns into an orb soup.
        if #activeOrbs < maxOrbsAtOnce then
            spawnOrb(playerX, playerY, playerRadius)
        end

        spawnTimer = spawnInterval
    end

    for i = #activeOrbs, 1, -1 do
        local orb = activeOrbs[i]
        -- spawn fade, so the orb doesnt just pop in like a jump scare.
        orb.alpha = math.min(1, orb.alpha + dt * 2)

        local dx = playerX - orb.x
        local dy = playerY - orb.y
        local distance = math.sqrt(dx * dx + dy * dy)
        local targetX = 0
        local targetY = 0

        if distance < magnetRange and distance > 0 then
            -- magnet only wakes up when blob is close-ish, no long distance abduction.
            local speed = math.min(magnetSpeed, distance * magnetApproach)
            targetX = dx / distance * speed
            targetY = dy / distance * speed
        end

        -- ease the speed in and out so it dont slam on the brakes.
        local ease = 1 - math.exp(-magnetResponse * dt)
        orb.velocityX = orb.velocityX + (targetX - orb.velocityX) * ease
        orb.velocityY = orb.velocityY + (targetY - orb.velocityY) * ease

        local nextX = orb.x + orb.velocityX * dt
        local nextY = orb.y + orb.velocityY * dt

        -- bonk-check each direction seperately so it can slide past walls.
        if map.canSpawnOrb(nextX, orb.y, orb.radius) then
            orb.x = nextX
        else
            orb.velocityX = 0
        end
        if map.canSpawnOrb(orb.x, nextY, orb.radius) then
            orb.y = nextY
        else
            orb.velocityY = 0
        end

        if map.blobTouchesCircle(playerX, playerY, playerRadius * 2, orb.x, orb.y, orb.radius) then
            -- blob ate it. count goes up, orb goes bye-bye.
            variables.collectOrb()
            popSound:stop()
            popSound:play()
            table.remove(activeOrbs, i)
        end
    end
end

function orbs.draw(cameraX, cameraY)
    for _, orb in ipairs(activeOrbs) do
        local x = orb.x - cameraX
        local y = orb.y - cameraY + math.sin(floatTime * 2 + orb.floatOffset) * 2.5

        -- tiny glow, the orb is smol now so the shine is smol too.
        love.graphics.setBlendMode("add")
        love.graphics.setColor(orb.red, orb.green, orb.blue, orb.alpha * 0.14)
        love.graphics.circle("fill", x, y, orb.radius * 1.4)
        love.graphics.setColor(orb.red, orb.green, orb.blue, orb.alpha * 0.22)
        love.graphics.circle("fill", x, y, orb.radius * 0.95)

        love.graphics.setBlendMode("alpha")
        love.graphics.setColor(orb.red, orb.green, orb.blue, orb.alpha)
        love.graphics.draw(orbImage, x, y, 0, orbScale, orbScale, orbImage:getWidth() / 2, orbImage:getHeight() / 2)
    end

    love.graphics.setBlendMode("alpha")
    love.graphics.setColor(1, 1, 1, 1)

    -- love.graphics.draw(orbImage, x, y, 0, 2, 2) -- made it huge again. my bad.
end

return orbs
