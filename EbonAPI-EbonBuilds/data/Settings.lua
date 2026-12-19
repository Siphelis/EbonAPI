local _, ns = ...

local Settings = {}
ns.Settings = Settings

local floor, pairs = math.floor, pairs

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
    if value == nil then value = entry.absolute and entry.min or 0 end
    return value
end

function Settings.ToggleAutomation(build)
    local target
    if build ~= nil then target = ns.Weights.ResolveBuild(build) else target = ns.Builds.GetActive() end
    if not target then return false end
    target.automationEnabled = not target.automationEnabled
    return true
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
