local camera = require("camera")
local map = require("map")
local orbs = require("orbs")
local orbBar = require("orb_bar")
local levelDisplay = require("level_display")
local titleScreen = require("title_screen")
local events = require("events")
local medkit = require("medkit")
local variables = require("variable_manager")
local viewport = require("viewport")
local blobs = {}

local playerX = 0
local playerY = 0
local playerSpeed = 200
local dashSpeed = 700
local dashDuration = 0.15
local dashTimer = 0
local dashCooldown = 3
local dashCooldownTimer = 0
local dashDirectionX = 0
local dashDirectionY = 0
local playerSize = 32
local direction = "down"
local animationFrame = 1
local animationTimer = 0
local facingSide = 1
local youDiedImage
local gameOverMusic
local gameOver = false
local victoryImage
local victorySound
local gameWon = false
local gameCanvas

-- stop the whole game and let the big sad screen take over.
local function startGameOver()
    if gameOver then
        return
    end

    gameOver = true
    love.audio.stop()
    gameOverMusic:play()
end

-- stop gameplay and swap to the victory dance track.
local function startVictory()
    if gameWon then
        return
    end

    gameWon = true
    love.audio.stop()
    victorySound:play()
end

-- read wasd once so walking and dashing agree on where blob is headed.
local function getMovementInput()
    local moveX = 0
    local moveY = 0

    if love.keyboard.isDown("w") then
        moveY = moveY - 1
    end
    if love.keyboard.isDown("s") then
        moveY = moveY + 1
    end
    if love.keyboard.isDown("a") then
        moveX = moveX - 1
    end
    if love.keyboard.isDown("d") then
        moveX = moveX + 1
    end

    return moveX, moveY
end

-- helo blob, pls dont crash into the menu or somthing.
function love.load()
    love.graphics.setDefaultFilter("nearest", "nearest")
    map.load()
    orbs.load()
    orbBar.load()
    levelDisplay.load()
    events.load()
    medkit.load()
    titleScreen.load()
    youDiedImage = love.graphics.newImage("assets/youdied.png")
    gameOverMusic = love.audio.newSource("assets/Ossuary 1 - A Beginning.mp3", "stream")
    gameOverMusic:setLooping(true)
    victoryImage = love.graphics.newImage("assets/victory.png")
    victorySound = love.audio.newSource("assets/Disco con Tutti.mp3", "stream")
    victorySound:setLooping(true)
    gameCanvas = love.graphics.newCanvas(viewport.width, viewport.height)
    gameCanvas:setFilter("nearest", "nearest")

    for i = 1, 6 do
        blobs[i] = love.graphics.newImage("assets/blobs" .. i .. ".png")
    end

    playerSize = blobs[1]:getWidth()
    playerX = map.getWidth() / 2
    playerY = map.getHeight() / 2
end

function love.update(dt)
    if gameOver or gameWon then
        return
    end

    titleScreen.update(dt)

    if not titleScreen.hasStarted() then
        return
    end
    if variables.hearts <= 0 then
        startGameOver()
        return
    end

    dashCooldownTimer = math.max(0, dashCooldownTimer - dt)

    local moveX, moveY = getMovementInput()
    local movementSpeed = playerSpeed
    local movementTime = dt

    if dashTimer > 0 then
        moveX = dashDirectionX
        moveY = dashDirectionY
        movementSpeed = dashSpeed
        movementTime = math.min(dt, dashTimer)
        dashTimer = math.max(0, dashTimer - dt)
    end

    if moveX ~= 0 or moveY ~= 0 then
        -- diaginal keypresses need a lil math or blob goes zoomier.
        local length = math.sqrt(moveX * moveX + moveY * moveY)
        moveX = moveX / length
        moveY = moveY / length

        local nextX = playerX + moveX * movementSpeed * movementTime
        local nextY = playerY + moveY * movementSpeed * movementTime
        local distanceX = nextX - playerX
        local distanceY = nextY - playerY
        local steps = math.max(1, math.ceil(math.max(math.abs(distanceX), math.abs(distanceY)) * 2))
        local stepX = distanceX / steps
        local stepY = distanceY / steps

        -- tiny steps so blob dont warp thru skinny walls on laggy frames.
        for _ = 1, steps do
            if stepX ~= 0 then
                local tryX = playerX + stepX
                if map.isBlobWalkable(tryX, playerY, playerSize) then
                    playerX = tryX
                else
                    stepX = 0
                end
            end

            if stepY ~= 0 then
                local tryY = playerY + stepY
                if map.isBlobWalkable(playerX, tryY, playerSize) then
                    playerY = tryY
                else
                    stepY = 0
                end
            end
        end

        if math.abs(moveX) > math.abs(moveY) then
            direction = "side"
            if moveX < 0 then
                facingSide = -1
            else
                facingSide = 1
            end
        elseif moveY < 0 then
            direction = "up"
        else
            direction = "down"
        end

        -- swap the lil pictures so blob looks like its actually walkin.
        animationTimer = animationTimer + dt
        if animationTimer > 0.18 then
            animationTimer = 0
            animationFrame = animationFrame == 1 and 2 or 1
        end
    else
        animationFrame = 1
        animationTimer = 0
    end

    -- let the shiny lil guys chase blob now, this is fine probably.
    orbs.update(dt, playerX, playerY, playerSize / 2)
    if variables.victory then
        startVictory()
        return
    end

    -- check for the healing pickup too, it might be hiding somewhere.
    medkit.update(dt, playerX, playerY, playerSize / 2)

    local width = map.getWidth()
    local height = map.getHeight()
    camera.follow(playerX, playerY, width, height, viewport.width, viewport.height)
    local cameraX, cameraY = camera.getPosition()
    -- both camera bits, so the bomb dont spawn in the void lol.
    events.update(dt, playerX, playerY, playerSize, cameraX, cameraY, width, height)

    if variables.hearts <= 0 then
        startGameOver()
    end

    -- i tried playerX = playerX + 9999 and blob went to space. big oaopsie.
end

local function drawGame()
    if gameWon then
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(
            victoryImage,
            0,
            0,
            0,
            viewport.width / victoryImage:getWidth(),
            viewport.height / victoryImage:getHeight()
        )
        return
    end

    if gameOver then
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(
            youDiedImage,
            0,
            0,
            0,
            viewport.width / youDiedImage:getWidth(),
            viewport.height / youDiedImage:getHeight()
        )
        return
    end

    if not titleScreen.hasStarted() then
        titleScreen.draw()
        return
    end

    local cameraX, cameraY = camera.getPosition()
    map.drawGround(cameraX, cameraY)
    orbs.draw(cameraX, cameraY)
    medkit.draw(cameraX, cameraY)

    local blobNumber = 1
    if direction == "down" then
        blobNumber = animationFrame
    elseif direction == "side" then
        blobNumber = animationFrame + 2
    else
        blobNumber = animationFrame + 4
    end

    local blob = blobs[blobNumber]
    local scale = playerSize / blob:getWidth()
    local flip = 1
    if direction == "side" then
        -- flip the sideways blob for a, the other way looked wierd.
        flip = facingSide
    end

    -- i crashed out and tried drawing the whole blobs table. table is not blob :(
    -- love.graphics.draw(blobs, playerX, playerY)
    -- blob got bonked, red mode for a tiny sec lol.
    if events.blobIsHit() then
        love.graphics.setColor(1, 0.2, 0.2, 1)
    else
        love.graphics.setColor(1, 1, 1, 1)
    end
    love.graphics.draw(blob, playerX - cameraX, playerY - cameraY, 0, scale * flip, scale, blob:getWidth() / 2, blob:getHeight() / 2)
    love.graphics.setColor(1, 1, 1, 1)

    map.drawOverlay(cameraX, cameraY)
    -- hud last so fireballs dont cover the lil hearts.
    events.draw(cameraX, cameraY)
    orbBar.draw()
    levelDisplay.draw()
end

-- draw the same 720p game view, then scale it evenly to fit the whole display.
function love.draw()
    love.graphics.setCanvas(gameCanvas)
    love.graphics.clear(0, 0, 0, 1)
    drawGame()
    love.graphics.setCanvas()

    local windowWidth, windowHeight = love.graphics.getDimensions()
    local scale = math.min(windowWidth / viewport.width, windowHeight / viewport.height)
    local drawWidth = viewport.width * scale
    local drawHeight = viewport.height * scale
    local offsetX = (windowWidth - drawWidth) / 2
    local offsetY = (windowHeight - drawHeight) / 2

    love.graphics.clear(0, 0, 0, 1)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(gameCanvas, offsetX, offsetY, 0, scale, scale)
end

function love.keypressed(key)
    if key == "f11" then
        -- f11 flips fullscreen on/off, no more tiny window prison.
        love.window.setFullscreen(not love.window.getFullscreen(), "desktop")
        return
    end

    if gameOver or gameWon then
        return
    end

    titleScreen.keypressed(key)
end

function love.mousepressed(x, y, button)
    if button ~= 1 or gameOver or gameWon or not titleScreen.hasStarted() or dashCooldownTimer > 0 then
        return
    end

    -- click to go zoom in the current direction, then wait 3 sec before next zoom.
    local moveX, moveY = getMovementInput()
    if moveX == 0 and moveY == 0 then
        if direction == "side" then
            moveX = facingSide
        elseif direction == "up" then
            moveY = -1
        else
            moveY = 1
        end
    end

    local length = math.sqrt(moveX * moveX + moveY * moveY)
    dashDirectionX = moveX / length
    dashDirectionY = moveY / length
    dashTimer = dashDuration
    dashCooldownTimer = dashCooldown
end
