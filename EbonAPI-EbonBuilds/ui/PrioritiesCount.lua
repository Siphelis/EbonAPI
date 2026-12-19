local _, ns = ...

local Count = {}
ns.PrioritiesCount = Count

local EbonAPI = EbonAPI
local format, type, wipe = string.format, type, wipe

local State = ns.PrioritiesState
local gen = ns.gen
local L = ns.L

local armed, armedGen = {}, -1
local version, shownVersion, shownBase = 0, -1, nil
local cachedId, cachedVersion, cachedBase = nil, -1, nil
local total, weighted, wanted, banned = 0, 0, 0, 0
local element, watching

function Count.ArmedSet()
    if armedGen ~= gen.wishes then
        armedGen = gen.wishes
        wipe(armed)
        local rows = ns.Wishes.Armed()
        for i = 1, #rows do armed[rows[i].key] = true end
    end
    return armed
end

function Count.Count(buildId)
    local database = EbonAPI.EchoCatalog.Database()
    if cachedVersion == version and cachedId == buildId and cachedBase == database then
        return total, weighted, wanted, banned
    end
    cachedId, cachedVersion, cachedBase = buildId, version, database
    total, weighted, wanted, banned = 0, 0, 0, 0
    local catalog = EbonAPI.EchoCatalog.NameList()
    if not catalog then return total, weighted, wanted, banned end
    total = #catalog
    local build = buildId ~= nil and ns.Builds.Get(buildId) or nil
    if not build then return total, weighted, wanted, banned end
    local weights = build.echoWeights
    local bans = build.settings and build.settings.echoBanList
    local set = Count.ArmedSet()
    local class = build.class or ns.Class()
    local spec = build.spec or ns.Spec()
    local Weights, Settings, Key = ns.Weights, ns.Settings, ns.Matrix.Key
    for i = 1, total do
        local entry = catalog[i]
        local value = weights and weights[entry.name]
        if type(value) == "number" and value ~= Weights.Default(entry, class, spec) then
            weighted = weighted + 1
        end
        if set[Key(entry.spellId)] == true then wanted = wanted + 1 end
        if bans and Settings.IsBanned(entry, bans) then banned = banned + 1 end
    end
    return total, weighted, wanted, banned
end

local function currentText()
    local a, b, c, d = Count.Count(State.State().buildId)
    return format(L.PRIO_PAGE_COUNT, a, b, c, d)
end

local function onPrio(_, key)
    if key == "build" or key == "data" then version = version + 1 end
end

local function bump()
    version = version + 1
end

function Count.Refresh()
    if not element then return false end
    local database = EbonAPI.EchoCatalog.Database()
    if shownVersion == version and shownBase == database then return false end
    shownVersion, shownBase = version, database
    element:Refresh()
    return true
end

function Count.Build(parent, width)
    element = parent:Add("text", { text = currentText, width = width })
    shownVersion, shownBase = version, EbonAPI.EchoCatalog.Database()
    if not watching then
        watching = true
        ns.Watch("prio", onPrio)
        ns.Watch("builds", bump)
        ns.Watch("active", bump)
        ns.Watch("wishes", bump)
    end
    return element
end
