local background
local blobs = {}

local playerX = 0
local playerY = 0
local playerSpeed = 200
local playerSize = 32
local direction = "down"
local animationFrame = 1
local animationTimer = 0
local facingSide = 1

-- helo blob, pls dont crash into the menu or somthing.
function love.load()
    love.graphics.setDefaultFilter("nearest", "nearest")
    background = love.graphics.newImage("assets/map.png")

    for i = 1, 6 do
        blobs[i] = love.graphics.newImage("assets/blobs" .. i .. ".png")
    end

    playerSize = blobs[1]:getWidth()
    playerX = love.graphics.getWidth() / 2
    playerY = love.graphics.getHeight() / 2
end

function love.update(dt)
    local moveX = 0
    local moveY = 0

    -- w is up, s is down. i checked like 4 times becuase my brain said no.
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

    if moveX ~= 0 or moveY ~= 0 then
        -- diaginal keypresses need a lil math or blob goes zoomier.
        local length = math.sqrt(moveX * moveX + moveY * moveY)
        moveX = moveX / length
        moveY = moveY / length

        playerX = playerX + moveX * playerSpeed * dt
        playerY = playerY + moveY * playerSpeed * dt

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

    local width, height = love.graphics.getDimensions()
    local edge = playerSize / 2
    playerX = math.max(edge, math.min(width - edge, playerX))
    playerY = math.max(edge, math.min(height - edge, playerY))

    -- i tried playerX = playerX + 9999 and blob went to space. big oaopsie.
end

function love.draw()
    local width, height = love.graphics.getDimensions()
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(background, 0, 0, 0, width / background:getWidth(), height / background:getHeight())

    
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
    love.graphics.draw(blob, playerX, playerY, 0, scale * flip, scale, blob:getWidth() / 2, blob:getHeight() / 2)

end
