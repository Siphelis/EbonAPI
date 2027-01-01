local _, ns = ...

local Settings = {}
ns.Settings = Settings

local floor, pairs = math.floor, pairs

Settings.AUTOMATION = { automation = true, souvenirs = true, wishPicks = true }

function Settings.Settings(build)
    local target
    if build == nil then
        target = ns.Builds.GetActive()
    else
        target = ns.Weights.ResolveBuild(build)
    end
    return target and target.settings
end

local function writable(build)
    if build ~= nil then
        local target = ns.Weights.ResolveBuild(build)
        if not target then return nil, nil end
        return target.settings, target
    end
    return Settings.Settings(), nil
end

local function persistFor(build)
    if not build then build = ns.Builds.GetActive() end
    if not build then return end
    ns.Builds.Save(build.id, { settings = build.settings })
end

local function write(container, key, value, build)
    container[key] = value
    persistFor(build)
end

function Settings.IsBanned(entry, list)
    local ids = entry.spellIds
    if ids then
        for _, spellId in pairs(ids) do
            if list[spellId] then return true end
        end
        return false
    end
    return list[entry.spellId] and true or false
end

function Settings.Quantise(entry, value)
    if entry.absolute then return floor(value * 10 + 0.5) / 10 end
    return floor(value + 0.5)
end

function Settings.ThresholdValue(entry, build)
    local value = Settings.Settings(build)[entry.key]
    if value == nil and not entry.stars then value = entry.absolute and entry.min or 0 end
    return value
end

function Settings.ThresholdsSet(entries, build)
    local settings = Settings.Settings(build)
    for i = 1, #entries do
        if settings and entries[i].stars and settings[entries[i].key] ~= nil then return true end
    end
    return false
end

function Settings.ClearThresholds(entries, build)
    local settings, target = writable(build)
    if not settings then return end
    for i = 1, #entries do
        if entries[i].stars then settings[entries[i].key] = nil end
    end
    persistFor(target)
end

function Settings.AutomationOn()
    return ns.db.char.automation
end

local function setCharacterFlag(key, value)
    local char = ns.db.char
    local wanted = value and true or false
    if char[key] == wanted then return end
    char[key] = wanted
    ns.Changed("settings", key)
end

function Settings.SetAutomation(value)
    setCharacterFlag("automation", value)
end

function Settings.SouvenirsOn()
    return ns.db.char.souvenirs
end

function Settings.SetSouvenirs(value)
    setCharacterFlag("souvenirs", value)
end

function Settings.WishesOn()
    return ns.db.char.wishPicks
end

function Settings.SetWishes(value)
    setCharacterFlag("wishPicks", value)
end

function Settings.ToggleScoreSource(build)
    local settings, target = writable(build)
    write(settings, "scoreSource", settings.scoreSource == "weights" and "matrix" or "weights", target)
end

function Settings.ToggleBanAllMode(build)
    local settings, target = writable(build)
    write(settings, "echoBanAllMode", (settings.echoBanAllMode or "highestScore") == "highestScore" and "random" or "highestScore", target)
end

function Settings.SetFamilyProtected(family, value, build)
    if family == nil then return end
    local settings, target = writable(build)
    write(settings.banishFamilyWhitelist, family, value and true or nil, target)
end

function Settings.SetThreshold(entry, value, target)
    if target then
        local build = ns.Weights.ResolveBuild(target)
        if not build then return false end
        write(build.settings, entry.key, Settings.Quantise(entry, value), build)
        return
    end
    write(Settings.Settings(), entry.key, Settings.Quantise(entry, value))
end

function Settings.AddBan(spellId, name, target)
    if spellId == nil then return false end
    local current, build
    if target then
        build = ns.Weights.ResolveBuild(target)
        if not build then return false end
        current = build.settings
    else
        current = Settings.Settings()
    end
    if not current then return false end
    write(current.echoBanList, spellId, name, build)
    return true
end

function Settings.RemoveBan(spellId, target)
    local settings, build
    if target then
        build = ns.Weights.ResolveBuild(target)
        if not build then return false end
        settings = build.settings
    else
        settings = Settings.Settings()
        if not settings then
            EbonAPI.Log.trace("fail", "EbonBuilds", "Settings.RemoveBan", "no build")
            return false
        end
    end
    if spellId then
        write(settings.echoBanList, spellId, nil, build)
        return true
    end
    return false
end
