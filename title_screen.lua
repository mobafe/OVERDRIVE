local variables = require("variable_manager")
local map = require("map")
local titleScreen = {}
local splash
local pressEnter
local music
local levelMusic
local time = 0
local started = false
local fadeTime = 0
local fadeDuration = 2

function titleScreen.load()
    splash = love.graphics.newImage("assets/splashscreen.png")
    pressEnter = love.graphics.newImage("assets/press_enter.png")
    music = love.audio.newSource("assets/Destiny Day.mp3", "stream")
    music:setLooping(true)
    music:setVolume(1)
    music:play()

    splash:setFilter("linear", "linear")
    pressEnter:setFilter("nearest", "nearest")

    -- music:setLooping(false) -- then it ends before blob finds enter, tragic.
end

function titleScreen.update(dt)
    if not started then
        time = time + dt
        return
    end

    if fadeTime < fadeDuration then
        fadeTime = math.min(fadeDuration, fadeTime + dt)
        local fade = fadeTime / fadeDuration
        music:setVolume(1 - fade)

        if levelMusic then
            levelMusic:setVolume(fade)
        end

        if fade >= 1 then
            music:stop()
        end
    end
end

function titleScreen.keypressed(key)
    if not started and (key == "return" or key == "kpenter") then
        variables.startGame()
        local musicPath = variables.getMusicForLevel()

        if musicPath then
            levelMusic = love.audio.newSource(musicPath, "stream")
            levelMusic:setLooping(true)
            levelMusic:setVolume(0)
            levelMusic:play()
        end

        -- dont stop destiny day fast, let it fade like a sleepy blob.
        started = true
    end
end

function titleScreen.hasStarted()
    return started
end

function titleScreen.draw()
    local width, height = love.graphics.getDimensions()
    local scale = math.min(width / splash:getWidth(), height / splash:getHeight()) * 0.8
    local centerX = width / 2
    local centerY = height * 0.42
    local tilt = math.sin(time * 1.4) * 0.045
    local promptScale = math.min(0.7, width * 0.6 / pressEnter:getWidth())
    local mapX = (map.getWidth() - width) / 2
    local mapY = (map.getHeight() - height) / 2

    love.graphics.clear(0, 0, 0, 1)
    -- map first, then the splash on top. no void screen, yay.
    map.drawGround(mapX, mapY)
    map.drawOverlay(mapX, mapY)

    love.graphics.setColor(1, 1, 1, 1)
    -- rotate around the middle so it dont swing off like a door.
    love.graphics.draw(
        splash,
        centerX,
        centerY,
        tilt,
        scale,
        scale,
        splash:getWidth() / 2,
        splash:getHeight() / 2
    )
    love.graphics.draw(
        pressEnter,
        width / 2,
        height * 0.84,
        0,
        promptScale,
        promptScale,
        pressEnter:getWidth() / 2,
        pressEnter:getHeight() / 2
    )

    -- press enter and blob can finally go do blob stuff.
end

return titleScreen
