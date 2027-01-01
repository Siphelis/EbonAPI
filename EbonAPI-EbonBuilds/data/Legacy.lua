local _, ns = ...

local type, pairs, ipairs = type, pairs, ipairs

local ACCOUNT_TABLES = { "builds", "favorites", "echoMatrix" }
local SETTINGS = { "evalDelay", "toastDuration", "huntBudget", "huntOrbsPerDraw" }
local CHAR_IDS = { "activeBuildId" }
local CHAR_TABLES = { "huntSelection", "buildIcons" }
local FORMER_THRESHOLDS = { matrixBanishBelow = -2, matrixRerollBelow = 0, matrixRerollGuard = 0, matrixFreezeAbove = 2 }
local FORMER_DRAWS = { "draws", "drawsSince", "drawLot", "drawSpec" }

local function copy(source)
    local out = {}
    for key, value in pairs(source) do
        out[key] = type(value) == "table" and copy(value) or value
    end
    return out
end

local function importAccount(store, legacy)
    if type(legacy) ~= "table" then return true end
    local account = store.account
    for i = 1, #ACCOUNT_TABLES do
        local key = ACCOUNT_TABLES[i]
        if type(legacy[key]) == "table" then account[key] = copy(legacy[key]) end
    end
    if type(legacy.minimapAngle) == "number" then account.minimapAngle = legacy.minimapAngle end
    local old = legacy.globalSettings
    if type(old) == "table" then
        local settings = account.settings
        for i = 1, #SETTINGS do
            local key = SETTINGS[i]
            if type(old[key]) == "number" then settings[key] = old[key] end
        end
    end
    return true
end

local function importCharacter(store, legacy)
    if type(legacy) ~= "table" then return true end
    local char = store.char
    for i = 1, #CHAR_IDS do
        local key = CHAR_IDS[i]
        local value = legacy[key]
        if type(value) == "string" or type(value) == "number" then char[key] = value end
    end
    for i = 1, #CHAR_TABLES do
        local key = CHAR_TABLES[i]
        if type(legacy[key]) == "table" then char[key] = copy(legacy[key]) end
    end
    if type(legacy.huntCompact) == "boolean" then char.huntCompact = legacy.huntCompact end
    return true
end

local function importFlag(key, former)
    return function(store)
        local char = store.char
        local build = store.account.builds[char.activeBuildId or ""]
        if build and former(build) == false then char[key] = false end
        return true
    end
end

local function formerAutomation(build)
    return build.automationEnabled
end

local function formerSouvenirs(build)
    local settings = build.settings
    if type(settings) ~= "table" then return nil end
    return settings.manageSouvenirs
end

local importAutomation = importFlag("automation", formerAutomation)
local importSouvenirs = importFlag("souvenirs", formerSouvenirs)

local function releaseThresholds(store)
    for _, build in pairs(store.account.builds) do
        local settings = type(build) == "table" and build.settings
        if type(settings) == "table" then
            for key, former in pairs(FORMER_THRESHOLDS) do
                if settings[key] == former then settings[key] = nil end
            end
        end
    end
    return true
end

local function forgetDraws(store)
    for _, key in ipairs(store:CharacterKeys()) do
        local char = store:CharacterAt(key)
        for i = 1, #FORMER_DRAWS do char[FORMER_DRAWS[i]] = nil end
    end
    return true
end

local function release(name, former, key, perCharacter)
    local legacy = _G[name]
    if type(legacy) == "table" and legacy ~= _G[former] and ns.db:IsMigrated(key, perCharacter) then
        _G[name] = { imported = true }
    end
end

ns.Start("Legacy", function()
    ns.db:MigrateOnce("legacy-account", EbonAPIEbonBuildsDB, importAccount)
    ns.db:MigrateOncePerCharacter("legacy-character", EbonAPIEbonBuildsCharDB, importCharacter)
    ns.db:MigrateOncePerCharacter("automation-character", nil, importAutomation)
    ns.db:MigrateOncePerCharacter("souvenirs-character", nil, importSouvenirs)
    ns.db:MigrateOnce("star-thresholds", nil, releaseThresholds)
    ns.db:MigrateOnce("former-draws", nil, forgetDraws)
    release("EbonAPIEbonBuildsDB", "EbonBuildsDB", "legacy-account")
    release("EbonAPIEbonBuildsCharDB", "EbonBuildsCharDB", "legacy-character", true)
end)
