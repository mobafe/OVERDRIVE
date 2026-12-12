local variables = require("variable_manager")
local map = require("map")
local viewport = require("viewport")
local titleScreen = {}
local splash
local pressEnter
local music
local nextMusic
local currentMusicPath = "assets/Destiny Day.mp3"
local time = 0
local started = false
local fadeTime = 0
local fadeDuration = 2
local fadeFromVolume = 1

local function fadeToMusic(path)
    if not path or path == currentMusicPath then
        return
    end

    if nextMusic then
        music:stop()
        music = nextMusic
        nextMusic = nil
    end

    fadeFromVolume = music:getVolume()
    nextMusic = love.audio.newSource(path, "stream")
    nextMusic:setLooping(true)
    nextMusic:setVolume(0)
    nextMusic:play()
    currentMusicPath = path
    fadeTime = 0

    -- new song gets louder while the old one gets sleepier, easy peasy.
end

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

    -- peek at the level song so level-ups dont get ignored, sneaky lil number.
    fadeToMusic(variables.getMusicForLevel())

    if nextMusic then
        fadeTime = math.min(fadeDuration, fadeTime + dt)
        local fade = fadeTime / fadeDuration
        music:setVolume(fadeFromVolume * (1 - fade))
        nextMusic:setVolume(fade)

        if fade >= 1 then
            music:stop()
            music = nextMusic
            nextMusic = nil
            fadeFromVolume = 1
        end
    end
end

function titleScreen.keypressed(key)
    if not started and (key == "return" or key == "kpenter") then
        variables.startGame()
        fadeToMusic(variables.getMusicForLevel())

        -- dont stop destiny day fast, let it fade like a sleepy blob.
        started = true
    end
end

function titleScreen.hasStarted()
    return started
end

function titleScreen.draw()
    local width, height = viewport.width, viewport.height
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
