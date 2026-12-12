-- grab the game stats and map rules so the hazards know where to go. sneaky imports!
local variables = require("variable_manager")
local map = require("map")
local viewport = require("viewport")
local events = {}

-- these are the pictures, sounds, and lil bits of state the event system remembers.
local lineImage
local rocketImage
local rocketQuad
local beepSound
local launchSound
local hitSound
local fireballImage
local fireballWhooshSound
local squirtSound
local tentacleWarningImage
local tentacleWarningQuad
local tentacleImage
local tentacleQuad
local tentacleWarningWidth
local tentacleWarningHeight
local tentacleWidth
local tentacleHeight
local tentacleRows = {}
local tentacleBeepSound
local tentacleBubbleSound
local spearImage
local spearQuad
local spearSourceWidth
local spearSourceHeight
local spearWidth
local spearHeight
local spearRows = {}
local spearWarningImage
local spearWarningQuad
local spearWarningWidth
local spearWarningHeight
local spearBeepSound
local sliceSound
local potionImage
local magicSound
local lightningImage
local lightningQuad
local lightningWidth
local lightningHeight
local lightningRows = {}
local lightningWarningImage
local lightningWarningQuad
local lightningWarningWidth
local lightningWarningHeight
local lightningBeepSound
local thunderSound
local bombImage
local bombWarningImage
local bombBeepSound
local explosionFrames = {}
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
local activeTentacle
local tentacleScale = 1
local tentacleWarningTime = 0.8
local tentacleMoveTime = 1.6
local spearWarningTime = 0.8
local spearMoveTime = 1.6
local activeSpear
local potionCount = 8
local potionDuration = 3.2
local potionOrbitRadius = 300
local potionSpinSpeed = 2.2
local potionOrbitScale = 0.55
local potionSourceScale = 1.1
local activePotionBurst
local lightningWarningTime = 0.8
local lightningStrikeTime = 0.18
local lightningChainCount = 5
local activeLightning
local bombScale = 0.18
local bombFallAcceleration = 1400
local bombBlastRadius = 75
local explosionScale = 1.5
local explosionFrameTime = 0.08
local activeBomb
local explosionSound
local automaticEventTypes = { "bomb", "fireball", "rocket", "tentacle", "potions", "lightning", "spear" }
local automaticEventTimer = 3
local eventScheduleBlocked = false
--sooooo many variables, but they are all very important for the events lol.
-- find the non-see-through part of a sprite, so empty png space dont count.
local function findVisibleBounds(imageData)
    local minX = imageData:getWidth()
    local minY = imageData:getHeight()
    local maxX = -1
    local maxY = -1

    -- find the visible bits hiding in the huge empty png lol.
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

-- load the hazard art/audio and measure the real sprite shapes one time at startup.
function events.load()
    lineImage = love.graphics.newImage("assets/line.png")
    rocketImage = love.graphics.newImage("assets/rocket.png")
    beepSound = love.audio.newSource("assets/beepbeepbeeep.mp3", "static")
    tentacleBeepSound = love.audio.newSource("assets/beepbeepbeeep.mp3", "static")
    tentacleBubbleSound = love.audio.newSource("assets/bubbles.wav", "static")
    launchSound = love.audio.newSource("assets/launch.mp3", "static")
    hitSound = love.audio.newSource("assets/hit.mp3", "static")
    fireballImage = love.graphics.newImage("assets/fireball.png")
    fireballWhooshSound = love.audio.newSource("assets/firewhoosh.wav", "static")
    squirtSound = love.audio.newSource("assets/squirt.wav", "static")
    spearImage = love.graphics.newImage("assets/spear.png")
    spearWarningImage = love.graphics.newImage("assets/spearwarning.png")
    spearBeepSound = love.audio.newSource("assets/beepbeepbeeep.mp3", "static")
    sliceSound = love.audio.newSource("assets/slice.wav", "static")
    potionImage = love.graphics.newImage("assets/potion.png")
    magicSound = love.audio.newSource("assets/magic.mp3", "static")
    lightningImage = love.graphics.newImage("assets/lightning.png")
    lightningWarningImage = love.graphics.newImage("assets/lightningwarning.png")
    lightningBeepSound = love.audio.newSource("assets/beepbeepbeeep.mp3", "static")
    thunderSound = love.audio.newSource("assets/thunder.wav", "static")
    bombBeepSound = love.audio.newSource("assets/beepbeepbeeep.mp3", "static")
    explosionSound = love.audio.newSource("assets/explosion.wav", "static")
    bombImage = love.graphics.newImage("assets/bomb.png")
    bombWarningImage = love.graphics.newImage("assets/explosionwarnning.png")
    explosionFrames = {}

    -- load all the lil explosion pics in order, not alphabetical chaos.
    for i = 0, 16 do
        local framePath = string.format("assets/frame_%02d_delay-0.08s.png", i)
        local frame = love.graphics.newImage(framePath)
        -- crisp pixels, no blurry kaboom soup.
        frame:setFilter("nearest", "nearest")
        table.insert(explosionFrames, frame)
    end

    local spearData = love.image.newImageData("assets/spear.png")
    local spearLeft, spearTop, spearVisibleWidth, spearVisibleHeight = findVisibleBounds(spearData)
    spearQuad = love.graphics.newQuad(
        spearLeft,
        spearTop,
        spearVisibleWidth,
        spearVisibleHeight,
        spearData:getWidth(),
        spearData:getHeight()
    )
    spearSourceWidth = spearVisibleWidth
    spearSourceHeight = spearVisibleHeight
    -- native pixels only, dont shrink the stage-sized spear lol.
    spearWidth = spearSourceWidth
    spearHeight = spearSourceHeight
    spearRows = {}

    -- save the spear's real rows so invisible corners dont bonk blob.
    for y = 0, spearVisibleHeight - 1 do
        local minX = spearVisibleWidth
        local maxX = -1

        for x = 0, spearVisibleWidth - 1 do
            local _, _, _, alpha = spearData:getPixel(spearLeft + x, spearTop + y)
            if alpha > 0.05 then
                minX = math.min(minX, x)
                maxX = math.max(maxX, x)
            end
        end

        if maxX >= 0 then
            spearRows[y + 1] = {
                left = minX,
                right = maxX,
            }
        end
    end

    local spearWarningData = love.image.newImageData("assets/spearwarning.png")
    local warningLeft, warningTop, warningVisibleWidth, warningVisibleHeight = findVisibleBounds(spearWarningData)
    spearWarningQuad = love.graphics.newQuad(
        warningLeft,
        warningTop,
        warningVisibleWidth,
        warningVisibleHeight,
        spearWarningData:getWidth(),
        spearWarningData:getHeight()
    )
    spearWarningWidth = warningVisibleWidth
    spearWarningHeight = warningVisibleHeight

    local lightningData = love.image.newImageData("assets/lightning.png")
    local lightningLeft, lightningTop, lightningVisibleWidth, lightningVisibleHeight = findVisibleBounds(lightningData)
    lightningQuad = love.graphics.newQuad(
        lightningLeft,
        lightningTop,
        lightningVisibleWidth,
        lightningVisibleHeight,
        lightningData:getWidth(),
        lightningData:getHeight()
    )
    lightningWidth = lightningVisibleWidth
    lightningHeight = lightningVisibleHeight
    lightningRows = {}

    -- save the bolt shape row by row so its empty corners dont zap blob.
    for y = 0, lightningVisibleHeight - 1 do
        local minX = lightningVisibleWidth
        local maxX = -1

        for x = 0, lightningVisibleWidth - 1 do
            local _, _, _, alpha = lightningData:getPixel(lightningLeft + x, lightningTop + y)
            if alpha > 0.05 then
                minX = math.min(minX, x)
                maxX = math.max(maxX, x)
            end
        end

        if maxX >= 0 then
            lightningRows[y + 1] = {
                left = minX,
                right = maxX,
            }
        end
    end

    local lightningWarningData = love.image.newImageData("assets/lightningwarning.png")
    local lightningWarningLeft, lightningWarningTop, warningVisibleWidth, warningVisibleHeight =
        findVisibleBounds(lightningWarningData)
    lightningWarningQuad = love.graphics.newQuad(
        lightningWarningLeft,
        lightningWarningTop,
        warningVisibleWidth,
        warningVisibleHeight,
        lightningWarningData:getWidth(),
        lightningWarningData:getHeight()
    )
    lightningWarningWidth = warningVisibleWidth
    lightningWarningHeight = warningVisibleHeight

    local warningData = love.image.newImageData("assets/tentacle warning.png")
    local tentacleData = love.image.newImageData("assets/tentacle.png")
    tentacleWarningImage = love.graphics.newImage(warningData)
    tentacleImage = love.graphics.newImage(tentacleData)

    -- big fireball goes woosh, tiny ones go squirt. audio science lol.
    local rocketData = love.image.newImageData("assets/rocket.png")
    local left, top, width, height = findVisibleBounds(rocketData)
    rocketQuad = love.graphics.newQuad(left, top, width, height, rocketData:getWidth(), rocketData:getHeight())
    rocketSourceWidth = width
    rocketSourceHeight = height
    rocketWidth = height * rocketScale
    rocketHeight = width * rocketScale

    left, top, width, height = findVisibleBounds(warningData)
    tentacleWarningQuad = love.graphics.newQuad(left, top, width, height, warningData:getWidth(), warningData:getHeight())
    tentacleWarningWidth = width
    tentacleWarningHeight = height

    left, top, width, height = findVisibleBounds(tentacleData)
    tentacleQuad = love.graphics.newQuad(left, top, width, height, tentacleData:getWidth(), tentacleData:getHeight())
    tentacleWidth = width * tentacleScale
    tentacleHeight = height * tentacleScale
    tentacleRows = {}

    -- save the real tentacle edge so it dont bonk blob from empty space.
    for y = 0, height - 1 do
        local minX = width
        local maxX = -1

        for x = 0, width - 1 do
            local _, _, _, alpha = tentacleData:getPixel(left + x, top + y)
            if alpha > 0.05 then
                minX = math.min(minX, x)
                maxX = math.max(maxX, x)
            end
        end

        if maxX >= 0 then
            tentacleRows[y + 1] = {
                left = minX,
                right = maxX,
            }
        end
    end

    lineImage:setFilter("linear", "linear")
    rocketImage:setFilter("linear", "linear")
    spearImage:setFilter("linear", "linear")
    spearWarningImage:setFilter("linear", "linear")
    potionImage:setFilter("nearest", "nearest")
    lightningImage:setFilter("linear", "linear")
    lightningWarningImage:setFilter("linear", "linear")
    fireballImage:setFilter("nearest", "nearest")
    bombImage:setFilter("linear", "linear")
    bombWarningImage:setFilter("linear", "linear")
    tentacleWarningImage:setFilter("linear", "linear")
    tentacleImage:setFilter("nearest", "nearest")

    -- beep first, rocket later. seems like a fair warning system.
end

-- start a rocket warning; the rocket itself takes off later in the update loop.
function events.rocket()
    if activeRocket then
        return
    end

    local direction = love.math.random(0, 1) == 0 and 1 or -1
    beepSound:stop()
    beepSound:play()
    activeRocket = {
        phase = "warning",
        timer = math.max(1, beepSound:getDuration()),
        y = 0,
        x = direction == 1 and -rocketWidth or viewport.width + rocketWidth,
        direction = direction,
        hit = false,
    }

    -- events.rocket() -- oops this called itself forever, very bad.
end

-- put the fireball somewhere safe first, then it pops into smaller fireballs.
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

-- mark a spot on the map floor for the tentacle to rise out of.
function events.tentacle(mapWidth, mapHeight)
    if activeTentacle then
        return
    end

    local halfWidth = math.max(tentacleWidth, tentacleWarningWidth * tentacleScale) / 2
    local minX = halfWidth
    local maxX = mapWidth - halfWidth
    local baseY = mapHeight
    activeTentacle = {
        x = love.math.random(math.ceil(minX), math.floor(maxX)),
        baseY = baseY,
        phase = "warning",
        timer = 0,
        hit = false,
    }

    -- plant it at the maps bottom, not the screens bottom. sneaky lil map.
    tentacleBeepSound:stop()
    tentacleBeepSound:play()
    -- beep beep, giant tentacle incoming, everybody panic-ish.
    -- events.tentacle() -- this would make tentacles forever. no thanks lol.
end

-- pick a map edge and height, then warn blob before the spear pokes across.
function events.spear(mapWidth, mapHeight)
    if activeSpear then
        return
    end

    local halfHeight = math.max(spearHeight, spearWarningHeight) / 2
    local minY = halfHeight
    local maxY = mapHeight - halfHeight

    if mapWidth < math.max(spearWidth, spearWarningWidth) or maxY < minY then
        return
    end

    local fromLeft = love.math.random(0, 1) == 0
    local direction = fromLeft and 1 or -1
    local startX = fromLeft and -spearWidth / 2 or mapWidth + spearWidth / 2
    local warningX = fromLeft and spearWarningWidth / 2 or mapWidth - spearWarningWidth / 2
    local y = love.math.random(math.ceil(minY), math.floor(maxY))

    activeSpear = {
        x = startX,
        startX = startX,
        warningX = warningX,
        y = y,
        direction = direction,
        timer = 0,
        phase = "warning",
        hit = false,
    }

    -- beep beep, spear warning means dont stand there, blob.
    spearBeepSound:stop()
    spearBeepSound:play()
end

-- make the still potion center and its orbiting potion gang.
function events.potions(playerX, playerY, playerSize, cameraX, cameraY, mapWidth, mapHeight)
    if activePotionBurst then
        return
    end

    local potionRadius = potionImage:getWidth() * potionOrbitScale * 0.4
    local edge = potionOrbitRadius + potionRadius
    local screenWidth, screenHeight = viewport.width, viewport.height
    local minX = math.max(edge, cameraX + edge)
    local maxX = math.min(mapWidth - edge, cameraX + screenWidth - edge)
    local minY = math.max(edge, cameraY + edge)
    local maxY = math.min(mapHeight - edge, cameraY + screenHeight - edge)
    local centerX
    local centerY

    if math.ceil(minX) > math.floor(maxX) or math.ceil(minY) > math.floor(maxY) then
        return
    end

    -- find a clear spot for the potion factory, no surprise blob bonks.
    for attempt = 1, 100 do
        local tryX = love.math.random(math.ceil(minX), math.floor(maxX))
        local tryY = love.math.random(math.ceil(minY), math.floor(maxY))
        local blobTooClose = map.blobTouchesCircle(
            playerX,
            playerY,
            playerSize,
            tryX,
            tryY,
            edge + playerSize / 2
        )

        if map.canSpawnOrb(tryX, tryY, potionImage:getWidth() * potionSourceScale / 2)
            and not blobTooClose then
            centerX = tryX
            centerY = tryY
            break
        end
    end

    if not centerX then
        return
    end

    activePotionBurst = {
        x = centerX,
        y = centerY,
        timer = 0,
        potions = {},
    }

    for i = 1, potionCount do
        table.insert(activePotionBurst.potions, {
            angle = (i - 1) * (math.pi * 2 / potionCount),
            x = centerX,
            y = centerY,
            hit = false,
        })
    end

    -- magic sound starts the potion spinny thingy.
    magicSound:stop()
    magicSound:play()
    -- for i = 1, 999 do table.insert(activePotionBurst.potions, {}) end -- nope, too many potions.
end

-- lay out a chain of lightning marks along the map roof. sky bonks incoming.
function events.lightning(cameraX, mapWidth, mapHeight)
    if activeLightning then
        return
    end

    local screenWidth = viewport.width
    local edge = math.max(lightningWidth, lightningWarningWidth) / 2
    local fullHeight = math.max(lightningHeight, lightningWarningHeight)
    local minX = math.max(edge, cameraX + edge)
    local maxX = math.min(mapWidth - edge, cameraX + screenWidth - edge)

    if minX > maxX or mapHeight < fullHeight then
        return
    end

    local strikes = {}
    local span = maxX - minX
    local jitter = math.floor(span / math.max(1, lightningChainCount - 1) * 0.25)
    local fromRight = love.math.random(0, 1) == 1
    local topY = 0 -- actual map roof
    -- chain the bolts across the top, like a zig-zaggy sky noodle.
    for i = 1, lightningChainCount do
        local progress = (i - 1) / math.max(1, lightningChainCount - 1)
        if fromRight then
            progress = 1 - progress
        end

        local targetX = minX + span * progress
        targetX = targetX + love.math.random(-jitter, jitter)
        targetX = math.max(minX, math.min(maxX, targetX))
        table.insert(strikes, {
            x = targetX,
            hit = false,
        })
    end

    activeLightning = {
        strikes = strikes,
        index = 1,
        phase = "warning",
        timer = 0,
        topY = topY,
    }

    -- beep beep, the sky is about to bonk the map from above.
    lightningBeepSound:stop()
    lightningBeepSound:play()
    -- activeLightning.x = playerX ---nvm
end

-- choose a clear bomb landing spot inside the camera view.
function events.bomb(playerX, playerY, playerSize, cameraX, cameraY, mapWidth, mapHeight)
    if activeBomb then
        return
    end

    local screenWidth, screenHeight = viewport.width, viewport.height
    local edge = bombBlastRadius + 1
    local minX = math.max(edge, cameraX + edge)
    local maxX = math.min(mapWidth - edge, cameraX + screenWidth - edge)
    local minY = math.max(edge, cameraY + edge)
    local maxY = math.min(mapHeight - edge, cameraY + screenHeight - edge)
    local x
    local targetY

    if minX > maxX or minY > maxY then
        -- tiny camera/map means no bomb parking spot, so bomb sits this one out lol.
        return
    end

    -- find a clear spot in view so the warning isnt hiding in the void.
    for attempt = 1, 100 do
        local tryX = love.math.random(math.ceil(minX), math.floor(maxX))
        local tryY = love.math.random(math.ceil(minY), math.floor(maxY))

        if map.canSpawnOrb(tryX, tryY, bombBlastRadius)
            and not map.blobTouchesCircle(playerX, playerY, playerSize, tryX, tryY, bombBlastRadius) then
            x = tryX
            targetY = tryY
            break
        end
    end

    if not x then
        return
    end

    bombBeepSound:stop()
    bombBeepSound:play()
    activeBomb = {
        x = x,
        targetY = targetY,
        y = cameraY - bombImage:getHeight() * bombScale / 2,
        phase = "warning",
        timer = math.max(1, bombBeepSound:getDuration()),
        hit = false,
    }

    -- bombEvent.x = playerX --
end

-- all hazards use this so a hit takes one heart and does the ouch noise.
local function damageBlob()
    variables.hearts = math.max(0, variables.hearts - 1)
    hitTimer = 0.3
    -- bonk stuff in one place so copy-paste dont eat my homework.
    hitSound:stop()
    hitSound:play()
end

-- count whole event groups, not every tiny fireball in a group. less mathy chaos.
local function getActiveEventCount()
    local count = 0

    if activeRocket then
        count = count + 1
    end
    if fireballEvent or #flyingFireballs > 0 then
        count = count + 1
    end
    if activeTentacle then
        count = count + 1
    end
    if activeBomb then
        count = count + 1
    end
    if activeSpear then
        count = count + 1
    end
    if activePotionBurst then
        count = count + 1
    end
    if activeLightning then
        count = count + 1
    end

    return count
end

local function getEventDelay()
    -- level 3 gets a big speed-up, then each new level makes the wait shorter. yikes.
    local level = math.max(1, variables.level)
    local minDelay
    local maxDelay

    if level <= 2 then
        local earlyLevelSteps = level - 1
        minDelay = 2 - earlyLevelSteps * 0.5
        maxDelay = 4 - earlyLevelSteps
    else
        local laterLevelSteps = level - 3
        minDelay = math.max(0.2, 0.8 - laterLevelSteps * 0.08)
        maxDelay = math.max(0.4, 1.5 - laterLevelSteps * 0.15)
    end

    return minDelay + love.math.random() * (maxDelay - minDelay)
end

-- no overlaps before level 4; then allow 2, and later 3 groups so its harder but playable.
local function getMaxActiveEvents()
    return math.min(3, 1 + math.floor((variables.level - 1) / 3))
end

-- dont launch a duplicate of an event thats already doing its thing.
local function isEventActive(eventName)
    if eventName == "bomb" then
        return activeBomb ~= nil
    end
    if eventName == "fireball" then
        return fireballEvent ~= nil or #flyingFireballs > 0
    end
    if eventName == "rocket" then
        return activeRocket ~= nil
    end
    if eventName == "tentacle" then
        return activeTentacle ~= nil
    end
    if eventName == "potions" then
        return activePotionBurst ~= nil
    end
    if eventName == "lightning" then
        return activeLightning ~= nil
    end
    if eventName == "spear" then
        return activeSpear ~= nil
    end

    return false
end

-- choose randomly from events unlocked for this level and start the chosen one.
local function startAutomaticEvent(playerX, playerY, playerSize, cameraX, cameraY, mapWidth, mapHeight)
    -- each level unlocks one more event: bomb, fireball, rocket, tentacle, etc.
    local unlockedCount = math.min(variables.level, #automaticEventTypes)
    local availableEvents = {}
    for i = 1, unlockedCount do
        local eventName = automaticEventTypes[i]
        if not isEventActive(eventName) then
            table.insert(availableEvents, eventName)
        end
    end

    if #availableEvents == 0 then
        return
    end

    local eventName = availableEvents[love.math.random(1, #availableEvents)]

    -- events unlock one by one, so level one only gets the bomb. fair enough.
    if eventName == "bomb" then
        events.bomb(playerX, playerY, playerSize, cameraX, cameraY, mapWidth, mapHeight)
    elseif eventName == "fireball" then
        events.fireball(playerX, playerY, playerSize)
    elseif eventName == "rocket" then
        events.rocket()
    elseif eventName == "tentacle" then
        events.tentacle(mapWidth, mapHeight)
    elseif eventName == "potions" then
        events.potions(playerX, playerY, playerSize, cameraX, cameraY, mapWidth, mapHeight)
    elseif eventName == "lightning" then
        events.lightning(cameraX, mapWidth, mapHeight)
    elseif eventName == "spear" then
        events.spear(mapWidth, mapHeight)
    end
end

-- tick the event clock, move each hazard, and check if blob got bonked.
function events.update(dt, playerX, playerY, playerSize, cameraX, cameraY, mapWidth, mapHeight)
    hitTimer = math.max(0, hitTimer - dt)

    -- wait between events; pause the clock at the overlap limit, no dogpile please.
    local activeEventCount = getActiveEventCount()
    local maxActiveEvents = getMaxActiveEvents()
    if activeEventCount >= maxActiveEvents then
        eventScheduleBlocked = true
    else
        if eventScheduleBlocked then
            automaticEventTimer = getEventDelay()
            eventScheduleBlocked = false
        end

        automaticEventTimer = automaticEventTimer - dt
        if automaticEventTimer <= 0 then
            startAutomaticEvent(playerX, playerY, playerSize, cameraX, cameraY, mapWidth, mapHeight)
            automaticEventTimer = getEventDelay()
            if getActiveEventCount() >= maxActiveEvents then
                eventScheduleBlocked = true
            end
        end
    end

    -- tentacle: beep, rise up, check its visible rows, then sink away.
    if activeTentacle then
        activeTentacle.timer = activeTentacle.timer + dt

        if activeTentacle.phase == "warning" and activeTentacle.timer >= tentacleWarningTime then
            activeTentacle.phase = "rising"
            activeTentacle.timer = 0
            tentacleBubbleSound:stop()
            tentacleBubbleSound:play()
            -- bubbles when the tentacle pops out, very swampy.
        elseif activeTentacle.phase == "rising" and activeTentacle.timer >= tentacleMoveTime then
            activeTentacle = nil
        end

        if activeTentacle and activeTentacle.phase == "rising" then
            local progress = activeTentacle.timer / tentacleMoveTime
            local visibleHeight = tentacleHeight * math.sin(progress * math.pi)
            local tentacleTop = activeTentacle.baseY - tentacleHeight
                + tentacleHeight * (1 - math.sin(progress * math.pi))

            if visibleHeight > 0 and not activeTentacle.hit
                and map.blobTouchesRows(
                    playerX,
                    playerY,
                    playerSize,
                    tentacleRows,
                    activeTentacle.x - tentacleWidth / 2,
                    tentacleTop,
                    tentacleScale,
                    activeTentacle.baseY
                ) then
                activeTentacle.hit = true
                -- tentacle got blob, bonk time. very rude.
                damageBlob()
            end
        end
    end

    -- bomb: warning first, then fall, explode, and retire from the world.
    if activeBomb then
        if activeBomb.phase == "warning" then
            activeBomb.timer = activeBomb.timer - dt

            if activeBomb.timer <= 0 then
                activeBomb.phase = "falling"
                activeBomb.startY = cameraY - bombImage:getHeight() * bombScale / 2
                activeBomb.y = activeBomb.startY
                activeBomb.fallVelocity = 0
            end
        elseif activeBomb.phase == "falling" then
            local previousY = activeBomb.y
            activeBomb.fallVelocity = activeBomb.fallVelocity + bombFallAcceleration * dt
            activeBomb.y = math.min(activeBomb.y + activeBomb.fallVelocity * dt, activeBomb.targetY)
            -- gravity keeps adding speed, like the bomb is actually falling. wild concept.

            if not activeBomb.hit then
                local bombHitRadius = bombImage:getWidth() * bombScale * 0.4
                local travelDistance = activeBomb.y - previousY
                local sampleCount = math.max(1, math.ceil(math.abs(travelDistance) / math.max(1, bombHitRadius)))

                for sample = 0, sampleCount do
                    local sampleY = previousY + travelDistance * sample / sampleCount
                    if map.blobTouchesCircle(
                        playerX,
                        playerY,
                        playerSize,
                        activeBomb.x,
                        sampleY,
                        bombHitRadius
                    ) then
                        activeBomb.hit = true
                        damageBlob()
                        break
                    end
                end
            end

            if activeBomb.y >= activeBomb.targetY then
                activeBomb.phase = "exploding"
                activeBomb.frame = 1
                activeBomb.frameTimer = 0
                -- kaboom plays once when the animation starts, not every frame.
                explosionSound:stop()
                explosionSound:play()
            end
        elseif activeBomb.phase == "exploding" then
            if not activeBomb.hit
                and map.blobTouchesCircle(playerX, playerY, playerSize, activeBomb.x, activeBomb.targetY, bombBlastRadius) then
                activeBomb.hit = true
                damageBlob()
            end

            activeBomb.frameTimer = activeBomb.frameTimer + dt
            while activeBomb and activeBomb.frameTimer >= explosionFrameTime do
                activeBomb.frameTimer = activeBomb.frameTimer - explosionFrameTime
                activeBomb.frame = activeBomb.frame + 1

                if activeBomb.frame > #explosionFrames then
                    activeBomb = nil
                end
            end
        end
    end

    -- spear: give a warning, poke out, test the sprite shape, and retract.
    if activeSpear then
        activeSpear.timer = activeSpear.timer + dt

        if activeSpear.phase == "warning" and activeSpear.timer >= spearWarningTime then
            activeSpear.phase = "poking"
            activeSpear.timer = 0
            sliceSound:stop()
            sliceSound:play()
        elseif activeSpear.phase == "poking" then
            local progress = math.min(1, activeSpear.timer / spearMoveTime)
            local extension = math.sin(progress * math.pi)
            activeSpear.x = activeSpear.startX + activeSpear.direction * spearWidth * extension

            if extension > 0 and not activeSpear.hit
                and map.blobTouchesRows(
                    playerX,
                    playerY,
                    playerSize,
                    spearRows,
                    activeSpear.x - spearWidth / 2,
                    activeSpear.y - spearHeight / 2,
                    1,
                    activeSpear.y + spearHeight / 2
                ) then
                activeSpear.hit = true
                damageBlob()
            end

            if activeSpear.timer >= spearMoveTime then
                activeSpear = nil
            end
        end
    end

    -- potions spin outward from their center until their timer runs out.
    if activePotionBurst then
        activePotionBurst.timer = activePotionBurst.timer + dt
        local progress = math.min(1, activePotionBurst.timer / potionDuration)
        local orbitRadius = potionOrbitRadius * progress
        local potionHitRadius = potionImage:getWidth() * potionOrbitScale * 0.4

        for _, potion in ipairs(activePotionBurst.potions) do
            local angle = potion.angle + activePotionBurst.timer * potionSpinSpeed
            potion.x = activePotionBurst.x + math.cos(angle) * orbitRadius
            potion.y = activePotionBurst.y + math.sin(angle) * orbitRadius

            if not potion.hit
                and map.blobTouchesCircle(
                    playerX,
                    playerY,
                    playerSize,
                    potion.x,
                    potion.y,
                    potionHitRadius
                ) then
                potion.hit = true
                damageBlob()
            end
        end

        if activePotionBurst.timer >= potionDuration then
            activePotionBurst = nil
        end
    end

    -- lightning walks through its warning/strike chain from the top of the map.
    if activeLightning then
        activeLightning.timer = activeLightning.timer + dt
        local strike = activeLightning.strikes[activeLightning.index]

        if activeLightning.phase == "warning" and activeLightning.timer >= lightningWarningTime then
            activeLightning.phase = "striking"
            activeLightning.timer = 0
            thunderSound:stop()
            thunderSound:play()
        elseif activeLightning.phase == "striking" then
            if not strike.hit
                and map.blobTouchesRows(
                    playerX,
                    playerY,
                    playerSize,
                    lightningRows,
                    strike.x - lightningWidth / 2,
                    activeLightning.topY,
                    1,
                    activeLightning.topY + lightningHeight
                ) then
                strike.hit = true
                damageBlob()
            end

            if activeLightning.timer >= lightningStrikeTime then
                activeLightning.index = activeLightning.index + 1

                if activeLightning.index > #activeLightning.strikes then
                    activeLightning = nil
                else
                    activeLightning.phase = "warning"
                    activeLightning.timer = 0
                    lightningBeepSound:stop()
                    lightningBeepSound:play()
                end
            end
        end
    end

    -- big fireball fades in, bonks, then spits out the smaller fast ones.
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

    -- move little fireballs and remove them backwards so the list dont skip any.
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
    -- rocket waits on its warning line, then zooms in from its chosen side.
    if not activeRocket then
        return
    end

    if activeRocket.phase == "warning" then
        activeRocket.y = playerY
        activeRocket.timer = activeRocket.timer - dt

        if activeRocket.timer <= 0 then
            local minY = rocketHeight / 2
            local maxY = math.max(minY, mapHeight - rocketHeight / 2)

            activeRocket.phase = "flying"
            if activeRocket.direction == 1 then
                activeRocket.x = cameraX - rocketWidth
            else
                activeRocket.x = cameraX + viewport.width + rocketWidth
            end
            activeRocket.y = math.max(minY, math.min(maxY, playerY))
            launchSound:stop()
            launchSound:play()
            -- pop in just outside the view from the side we picked.
        end
    else
        local offscreenX
        if activeRocket.direction == 1 then
            offscreenX = mapWidth + rocketWidth / 2
            activeRocket.x = math.min(activeRocket.x + rocketSpeed * dt, offscreenX)
        else
            offscreenX = -rocketWidth / 2
            activeRocket.x = math.max(activeRocket.x - rocketSpeed * dt, offscreenX)
        end

        if map.blobTouchesBox(playerX, playerY, playerSize, activeRocket.x, activeRocket.y, rocketWidth, rocketHeight)
            and not activeRocket.hit then
            activeRocket.hit = true
            -- blob got bonked, play the ouch noise.
            damageBlob()
        end

        if (activeRocket.direction == 1 and activeRocket.x >= offscreenX)
            or (activeRocket.direction == -1 and activeRocket.x <= offscreenX) then
            activeRocket = nil
        end
    end
end

-- main.lua asks this to flash blob after a hazard hit.
function events.blobIsHit()
    return hitTimer > 0
end

-- draw every active hazard in camera coordinates, then reset the color for later.
function events.draw(cameraX, cameraY)
    local screenWidth = viewport.width

    -- draw the tentacle warning first, then its rising sprite.
    if activeTentacle and activeTentacle.phase == "warning" then
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(
            tentacleWarningImage,
            tentacleWarningQuad,
            activeTentacle.x - cameraX - tentacleWarningWidth * tentacleScale / 2,
            activeTentacle.baseY - cameraY - tentacleWarningHeight * tentacleScale,
            0,
            tentacleScale,
            tentacleScale
        )
    elseif activeTentacle then
        local progress = activeTentacle.timer / tentacleMoveTime
        local hiddenAmount = tentacleHeight * (1 - math.sin(progress * math.pi))

        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(
            tentacleImage,
            tentacleQuad,
            activeTentacle.x - cameraX - tentacleWidth / 2,
            activeTentacle.baseY - cameraY - tentacleHeight + hiddenAmount,
            0,
            tentacleScale,
            tentacleScale
        )
    end

    -- draw the bomb warning, falling bomb, or boom frame for its current phase.
    if activeBomb and activeBomb.phase == "warning" then
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(
            bombWarningImage,
            activeBomb.x - cameraX,
            activeBomb.targetY - cameraY,
            0,
            bombScale,
            bombScale,
            bombWarningImage:getWidth() / 2,
            bombWarningImage:getHeight() / 2
        )
    elseif activeBomb and activeBomb.phase == "falling" then
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(
            bombImage,
            activeBomb.x - cameraX,
            activeBomb.y - cameraY,
            0,
            bombScale,
            bombScale,
            bombImage:getWidth() / 2,
            bombImage:getHeight() / 2
        )
    elseif activeBomb and activeBomb.phase == "exploding" then
        local frame = explosionFrames[activeBomb.frame]
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(
            frame,
            activeBomb.x - cameraX,
            activeBomb.targetY - cameraY,
            0,
            explosionScale,
            explosionScale,
            frame:getWidth() / 2,
            frame:getHeight() / 2
        )
    end

    -- show the spear warning or the spear itself as it pokes across.
    if activeSpear and activeSpear.phase == "warning" then
        local flipX = -activeSpear.direction
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(
            spearWarningImage,
            spearWarningQuad,
            activeSpear.warningX - cameraX,
            activeSpear.y - cameraY,
            0,
            flipX,
            1,
            spearWarningWidth / 2,
            spearWarningHeight / 2
        )
    elseif activeSpear then
        local flipX = -activeSpear.direction
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(
            spearImage,
            spearQuad,
            activeSpear.x - cameraX,
            activeSpear.y - cameraY,
            0,
            flipX,
            1,
            spearSourceWidth / 2,
            spearSourceHeight / 2
        )
    end

    -- lightning swaps its warning marker for the actual zap.
    if activeLightning then
        local strike = activeLightning.strikes[activeLightning.index]

        if activeLightning.phase == "warning" then
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.draw(
                lightningWarningImage,
                lightningWarningQuad,
                strike.x - cameraX,
                activeLightning.topY + lightningWarningHeight / 2 - cameraY,
                0,
                1,
                1,
                lightningWarningWidth / 2,
                lightningWarningHeight / 2
            )
        else
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.draw(
                lightningImage,
                lightningQuad,
                strike.x - cameraX,
                activeLightning.topY + lightningHeight / 2 - cameraY,
                0,
                1,
                1,
                lightningWidth / 2,
                lightningHeight / 2
            )
        end
    end

    -- show the potion factory and all the orbiting bottles, with a fade at the end.
    if activePotionBurst then
        local fade = math.min(1, (potionDuration - activePotionBurst.timer) / 0.35)
        love.graphics.setColor(1, 1, 1, fade)
        love.graphics.draw(
            potionImage,
            activePotionBurst.x - cameraX,
            activePotionBurst.y - cameraY,
            0,
            potionSourceScale,
            potionSourceScale,
            potionImage:getWidth() / 2,
            potionImage:getHeight() / 2
        )

        for _, potion in ipairs(activePotionBurst.potions) do
            local angle = potion.angle + activePotionBurst.timer * potionSpinSpeed
            love.graphics.draw(
                potionImage,
                potion.x - cameraX,
                potion.y - cameraY,
                angle,
                potionOrbitScale,
                potionOrbitScale,
                potionImage:getWidth() / 2,
                potionImage:getHeight() / 2
            )
        end
    end

    -- draw the big fireball and then its smaller outgoing fireballs.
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

    -- the line warns about the rocket; once it launches, draw the moving rocket.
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
        local rocketAngle = activeRocket.direction == 1 and math.pi / 2 or -math.pi / 2
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(
            rocketImage,
            rocketQuad,
            activeRocket.x - cameraX,
            activeRocket.y - cameraY,
            rocketAngle,
            rocketScale,
            rocketScale,
            rocketSourceWidth / 2,
            rocketSourceHeight / 2
        )
    end

    love.graphics.setColor(1, 1, 1, 1)
end

return events