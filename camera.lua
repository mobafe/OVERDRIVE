local camera = {
    x = 0,
    y = 0,
}

function camera.follow(targetX, targetY, worldWidth, worldHeight, screenWidth, screenHeight)
    local maxX = math.max(0, worldWidth - screenWidth)
    local maxY = math.max(0, worldHeight - screenHeight)

    -- try to keep blob centered, unless the map says "nope" lol.
    camera.x = math.max(0, math.min(maxX, targetX - screenWidth / 2))
    camera.y = math.max(0, math.min(maxY, targetY - screenHeight / 2))

end

function camera.getPosition()
    return camera.x, camera.y
end

return camera
