local variables = {}

-- shared lil box for the game numbers. very official, trust me.
variables.level = 1
variables.maxOrbsAtOnce = 5
-- five hearts becuz blob is not made of steel lol.
variables.maxHearts = 5
variables.hearts = variables.maxHearts
variables.totalOrbsCollected = 0
variables.orbsCollectedThisLevel = 0
variables.maxLevel = 11
variables.victory = false
-- halved the orb chores through level 11, still a lot but less bonkers.
variables.orbsPerLevel = { 25, 50, 100, 125, 175, 225, 275, 325, 375, 425, 475 }

function variables.startGame()
    variables.level = 1
    variables.hearts = variables.maxHearts
    variables.totalOrbsCollected = 0
    variables.orbsCollectedThisLevel = 0
    variables.victory = false

    -- level one is pixel  time.... (changed it.....), fancy music incoming.
end

function variables.getMusicForLevel()
    -- pick the level tune by range, so blob gets a fresh jam as things get harder.
    if variables.level <= 2 then
        return "assets/Pixelland.mp3"
    elseif variables.level <= 4 then
        return "assets/Pookatori and Friends.mp3"
    elseif variables.level <= 5 then
        return "assets/Space Fighter Loop.mp3"
    elseif variables.level <= 8 then
        return "assets/Go Cart - Loop Mix.mp3"
    elseif variables.level <= 10 then
        return "assets/Cyborg Ninja.mp3"
    end

    -- level 11 and beyond keep the robot jam going, no awkward silence pls.
    return "assets/Ropocalypse 2.mp3"
end

function variables.getOrbsNeeded()
    local goal = variables.orbsPerLevel[variables.level]
    if goal then
        return goal
    end

    -- after level 11 keep the samr pattern going.
    return variables.orbsPerLevel[#variables.orbsPerLevel] + (variables.level - #variables.orbsPerLevel) * 50
end

function variables.collectOrb()
    if variables.victory then
        return
    end

    variables.totalOrbsCollected = variables.totalOrbsCollected + 1
    variables.orbsCollectedThisLevel = variables.orbsCollectedThisLevel + 1

    if variables.orbsCollectedThisLevel >= variables.getOrbsNeeded() then
        if variables.level >= variables.maxLevel then
            -- finishing level 11 is the big win, not level 12. confetti brain!
            variables.victory = true
        else
            variables.level = variables.level + 1
            variables.orbsCollectedThisLevel = 0
        end
    end

    -- variables.level = 999 -- hashed out, blob got way too many levels lol.
end

return variables
