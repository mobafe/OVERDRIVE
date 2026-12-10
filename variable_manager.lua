local variables = {}

-- shared lil box for the game numbers. very official, trust me.
variables.level = 1
variables.maxOrbsAtOnce = 5
variables.totalOrbsCollected = 0
variables.orbsCollectedThisLevel = 0
variables.orbsPerLevel = { 5, 8, 12, 16, 20 }

function variables.getOrbsNeeded()
    local goal = variables.orbsPerLevel[variables.level]
    if goal then
        return goal
    end

    -- more levels means more shiny chores, thats how games work i think.
    return variables.orbsPerLevel[#variables.orbsPerLevel] + (variables.level - #variables.orbsPerLevel) * 5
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
