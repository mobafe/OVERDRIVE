local variables = require("variable_manager")
local orbBar = {}
local barImage
local titleImage
local fullHeart
local emptyHeart
local barQuad
local titleQuad
local barWidth
local barHeight
local barX = 16
local barY = 44
local barScale = 0.5
local titleY = 12

local function findVisibleBounds(imageData)
    local minX = imageData:getWidth()
    local minY = imageData:getHeight()
    local maxX = -1
    local maxY = -1

    -- hunt for the not-transparent bits, like a pixel detective lol.
    for y = 0, imageData:getHeight() - 1 do
        for x = 0, imageData:getWidth() - 1 do
            local red, green, blue, alpha = imageData:getPixel(x, y)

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

function orbBar.load()
    local barData = love.image.newImageData("assets/orb_bar.png")
    local titleData = love.image.newImageData("assets/orb_bar_title.png")
    local barLeft, barTop, croppedBarWidth, croppedBarHeight = findVisibleBounds(barData)
    local titleLeft, titleTop, titleWidth, titleHeight = findVisibleBounds(titleData)

    barImage = love.graphics.newImage(barData)
    titleImage = love.graphics.newImage(titleData)
    fullHeart = love.graphics.newImage("assets/heart1.png")
    emptyHeart = love.graphics.newImage("assets/heart2.png")
    barQuad = love.graphics.newQuad(barLeft, barTop, croppedBarWidth, croppedBarHeight, barData:getWidth(), barData:getHeight())
    titleQuad = love.graphics.newQuad(titleLeft, titleTop, titleWidth, titleHeight, titleData:getWidth(), titleData:getHeight())
    barWidth = croppedBarWidth * barScale
    barHeight = croppedBarHeight * barScale
    barImage:setFilter("linear", "linear")
    titleImage:setFilter("nearest", "nearest")
end

function orbBar.draw()
    -- see how much orb homework blob has done so far, very important stuff.
    local needed = variables.getOrbsNeeded()
    local progress = math.min(1, variables.orbsCollectedThisLevel / needed)
    local fillWidth = barWidth * progress

    love.graphics.setColor(1, 1, 1, 1)
    -- the real orb-o-meter pic, not my terrible font writing.
    love.graphics.draw(titleImage, titleQuad, barX, titleY)

    -- square corners, no rounded jelly-bean nonsense.
    love.graphics.setColor(0.04, 0.12, 0.22, 0.9)
    love.graphics.rectangle("fill", barX, barY, barWidth, barHeight)

    if fillWidth > 0 then
        -- the blue bit fills the whole bar left to rite as orbs get got.
        love.graphics.setColor(0.04, 0.38, 0.9, 1)
        love.graphics.rectangle("fill", barX, barY, fillWidth, barHeight)

        -- scissors!!!! but only for the picture, dont cut ur homework.
        love.graphics.setScissor(barX, barY, fillWidth, barHeight)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(barImage, barQuad, barX, barY, 0, barScale, barScale)
        love.graphics.setScissor()
    end

    -- lil hearts go right here, dont let blob eat all five lol.
    local heartScale = barHeight / fullHeart:getHeight()
    local heartWidth = fullHeart:getWidth() * heartScale
    local heartY = barY + (barHeight - fullHeart:getHeight() * heartScale) / 2
    local heartX = barX + barWidth + 12

    for i = 1, variables.maxHearts do
        local heart = fullHeart
        if i > variables.hearts then
            heart = emptyHeart
        end

        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(heart, heartX, heartY, 0, heartScale, heartScale)
        heartX = heartX + heartWidth + 4
    end

    love.graphics.setColor(1, 1, 1, 1)

    -- love.graphics.print("orb-o-meter", barX, titleY) -- tried it, asset looks cooler.
end

return orbBar
