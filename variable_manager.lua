local variables = {}

-- shared lil box for the game numbers. very official, trust me.
variables.level = 1
variables.maxOrbsAtOnce = 5
-- five hearts becuz blob is not made of steel lol.
variables.maxHearts = 5
variables.hearts = 5
variables.totalOrbsCollected = 0
variables.orbsCollectedThisLevel = 0
-- level goals, the orb homework gets kinda wild after level 4 lol.
variables.orbsPerLevel = { 50, 100, 200, 250 }
-- level songs go in this tiny listy thing.
variables.musicByLevel = {
    [1] = "assets/Pixelland.mp3",
    [2] = "assets/Pookatori and Friends.mp3",
}

function variables.startGame()
    variables.level = 1
    variables.hearts = variables.maxHearts
    variables.totalOrbsCollected = 0
    variables.orbsCollectedThisLevel = 0

    -- level one is pixel  time.... (changed it.....), fancy music incoming.
end

function variables.getMusicForLevel()
    return variables.musicByLevel[variables.level]
end

function variables.getOrbsNeeded()
    local goal = variables.orbsPerLevel[variables.level]
    if goal then
        return goal
    end

    -- after the list add 100 every time, cuz blob has a lot of chores now.
    return variables.orbsPerLevel[#variables.orbsPerLevel] + (variables.level - #variables.orbsPerLevel) * 100
end

function variables.collectOrb()
    variables.totalOrbsCollected = variables.totalOrbsCollected + 1
    variables.orbsCollectedThisLevel = variables.orbsCollectedThisLevel + 1

    if variables.orbsCollectedThisLevel >= variables.getOrbsNeeded() then
        variables.level = variables.level + 1
        variables.orbsCollectedThisLevel = 0
    end

    -- variables.level = 999 -- hashed out, blob got way too many levels lol.
end

return variables
