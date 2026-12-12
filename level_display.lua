local variables = require("variable_manager")
local viewport = require("viewport")
local levelDisplay = {}
local levelImages = {}
local levelQuads = {}
local levelFiles = {
    "assets/levelone.png",
    "assets/leveltwo.png",
    "assets/levelthree.png",
    "assets/levelfour.png",
    "assets/levelfive.png",
    "assets/levelsix.png",
    "assets/levelseven.png",
    "assets/leveleight.png",
    "assets/levelnine.png",
    "assets/levelten.png",
    "assets/crankedtoeleven.png",
}

local levelScale = 0.45
local edge = 16

function levelDisplay.load()
    -- big pngs have loads of empty space, so crop the middle label bit.
    for level, file in ipairs(levelFiles) do
        levelImages[level] = love.graphics.newImage(file)
        levelImages[level]:setFilter("nearest", "nearest")

        local width = levelImages[level]:getWidth()
        local height = levelImages[level]:getHeight()
        levelQuads[level] = love.graphics.newQuad(
            width * 0.29,
            height * 0.44,
            width * 0.42,
            height * 0.12,
            width,
            height
        )
    end
end

function levelDisplay.draw()
    local level = math.max(1, math.min(variables.level, #levelImages))
    local image = levelImages[level]
    local quad = levelQuads[level]
    local _, _, width = quad:getViewport()
    local drawWidth = width * levelScale
    local screenWidth = viewport.width

    -- level badge stays in the corner, camera cant yoink it away.
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(image, quad, screenWidth - drawWidth - edge, edge, 0, levelScale, levelScale)

    -- local level = 11 -- for testing the cranked to 11 level badge, very important stuff.
end

return levelDisplay
