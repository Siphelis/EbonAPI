local _, ns = ...

local Builds = {}
ns.Builds = Builds

local date, time, random, format = date, time, math.random, string.format
local pairs, type, tostring, tonumber = pairs, type, tostring, tonumber
local sort, concat, wipe = table.sort, table.concat, wipe
local EMPTY = {}
local QUALITIES = { 0, 1, 2, 3, 4 }
local FAMILIES = { "Tank", "Survivability", "Healer", "Caster", "Melee", "Ranged", "No family" }
local DEFAULTS = {
    scoreSource = "matrix",
    matrixBanishBelow = -2,
    matrixRerollBelow = 0,
    matrixRerollGuard = 0,
    matrixFreezeAbove = 2,
    matrixWeightFactor = 1,
    autoBanishPct = 20,
    autoRerollPct = 120,
    rerollGuardPct = 90,
    autoFreezePct = 80,
    echoBanAllMode = "highestScore",
    manageSouvenirs = true,
}
local ID_FORMAT = "%08x" .. ("%04x"):rep(4)

ns.api:DB({ account = { builds = {} } })

local function each(list, value)
    local out = {}
    for i = 1, #list do out[list[i]] = value end
    return out
end

function Builds.DefaultSettings()
    local settings = {
        banishFamilyWhitelist = {},
        echoBanList = {},
        qualityBonus = each(QUALITIES, 0),
        qualityBonusMode = each(QUALITIES, false),
        familyBonus = each(FAMILIES, 0),
        familyBonusMode = each(FAMILIES, false),
    }
    for name, value in pairs(DEFAULTS) do settings[name] = value end
    return settings
end
local DefaultSettings = Builds.DefaultSettings

local function complete(build)
    local settings = build.settings
    if not settings then
        settings = DefaultSettings()
        build.settings = settings
    else
        for key, default in pairs(DefaultSettings()) do
            local current = settings[key]
            if current == nil then
                settings[key] = default
            elseif type(default) == "table" and type(current) == "table" then
                for subKey, subDefault in pairs(default) do
                    if current[subKey] == nil then current[subKey] = subDefault end
                end
            end
        end
    end
    settings.noveltyValue = nil
    settings.noveltyMode = nil
    if build.automationEnabled == nil then build.automationEnabled = true end
    if not build.author then build.author = "Unknown" end
    if not build.lastModified then build.lastModified = date("%Y-%m-%d %H:%M:%S") end
end

function Builds.Settings(build)
    return build.settings
end

local function keyLess(a, b)
    local kind, other = type(a), type(b)
    if kind ~= other then return kind < other end
    if kind ~= "number" then a, b = tostring(a), tostring(b) end
    return a < b
end

local parts, sbuf, names, keyPool = {}, {}, {}, {}

local function serialize(value, depth)
    if type(value) ~= "table" then
        sbuf[#sbuf + 1] = tostring(value)
        return
    end
    local keys = keyPool[depth]
    if not keys then
        keys = {}
        keyPool[depth] = keys
    end
    wipe(keys)
    local n = 0
    for key in pairs(value) do
        n = n + 1
        keys[n] = key
    end
    sort(keys, keyLess)
    sbuf[#sbuf + 1] = "{"
    for i = 1, n do
        local key = keys[i]
        sbuf[#sbuf + 1] = tostring(key) .. "="
        serialize(value[key], depth + 1)
    end
    sbuf[#sbuf + 1] = "}"
end

local checksums = setmetatable({}, { __mode = "k" })

local function checksum(build)
    wipe(parts)
    parts[1] = build.title or ""
    parts[2] = build.class or ""
    parts[3] = tostring(build.spec or 1)
    parts[4] = build.comments or ""
    local locked = build.lockedEchoes or EMPTY
    for i = 1, ns.K.LOCKED_SLOTS do
        parts[#parts + 1] = tostring(locked[i] or "nil")
    end
    local weights = build.echoWeights
    if weights then
        wipe(names)
        local n = 0
        for name, weight in pairs(weights) do
            if type(weight) == "number" and weight > 0 then
                n = n + 1
                names[n] = name
            end
        end
        sort(names, keyLess)
        for i = 1, n do
            local name = names[i]
            parts[#parts + 1] = name .. "=" .. tostring(weights[name])
        end
    end
    parts[#parts + 1] = build.automationEnabled and "1" or "0"
    wipe(sbuf)
    serialize(build.settings, 1)
    parts[#parts + 1] = concat(sbuf)
    return concat(parts, "|")
end

local function word()
    return random(0, 65535)
end

function Builds.NewObjectId()
    return format(ID_FORMAT, time(), word(), word(), word(), word())
end

local listCache, listGen = {}, -1

local function titleLess(a, b)
    local ta, tb = a.title or "", b.title or ""
    if ta ~= tb then return ta < tb end
    return (a.id or "") < (b.id or "")
end

function Builds.List()
    local gen = ns.gen
    if listGen ~= gen.builds then
        wipe(listCache)
        local n = 0
        for _, build in pairs(ns.db.account.builds) do
            n = n + 1
            listCache[n] = build
        end
        sort(listCache, titleLess)
        listGen = gen.builds
    end
    return listCache
end

function Builds.Get(id)
    if not id then return nil end
    return ns.db.account.builds[id]
end

function Builds.GetActive()
    local id = ns.db.char.activeBuildId
    if not id then return nil end
    return ns.db.account.builds[id]
end

function Builds.SetActive(id)
    if not ns.db.account.builds[id] then return nil end
    local char = ns.db.char
    if char.activeBuildId == id then return end
    char.activeBuildId = id
    ns.Changed("active", id)
end

function Builds.Create(data)
    local weights = data.echoWeights
    local draft = ns.Weights.TakeDraft()
    if not (weights and next(weights)) and draft then weights = draft end
    local build = {
        id = Builds.NewObjectId(),
        title = data.title or "Untitled",
        class = data.class or ns.Class(),
        spec = data.spec or ns.Spec(),
        comments = data.comments or "",
        lockedEchoes = data.lockedEchoes or {},
        echoWeights = weights or {},
        settings = data.settings,
        version = 1,
        author = data.author or UnitName("player") or "Unknown",
        lastModified = data.lastModified or date("%Y-%m-%d %H:%M:%S"),
        automationEnabled = data.automationEnabled,
        copiedFrom = data.copiedFrom,
    }
    complete(build)
    checksums[build] = checksum(build)
    ns.db.account.builds[build.id] = build
    ns.Changed("builds", build.id)
    return build
end

function Builds.Save(id, data)
    local account, char = ns.db.account, ns.db.char
    local build = account.builds[id]
    if not build then return nil end
    local old = checksums[build]
    build.title = data.title or build.title
    build.class = data.class or build.class
    build.spec = data.spec or build.spec
    build.comments = data.comments or build.comments
    build.lockedEchoes = data.lockedEchoes or build.lockedEchoes
    if data.settings then build.settings = data.settings end
    if data.echoWeights then build.echoWeights = data.echoWeights end
    if data.automationEnabled ~= nil then build.automationEnabled = data.automationEnabled end
    complete(build)
    build.version = (build.version or 1) + 1
    local new = checksum(build)
    checksums[build] = new
    if new ~= old then
        build.lastModified = date("%Y-%m-%d %H:%M:%S")
        local player = UnitName("player") or "Unknown"
        if build.author and build.author ~= player then
            local newId = Builds.NewObjectId()
            build.copiedFrom = build.author
            build.author = player
            build.id = newId
            account.builds[newId] = build
            account.builds[id] = nil
            if char.activeBuildId == id then char.activeBuildId = newId end
        end
    end
    if char.activeBuildId == build.id then ns.Changed("active", build.id) end
    ns.Changed("builds", build.id)
    return build
end

function Builds.Delete(id)
    if not id then return end
    ns.db.account.builds[id] = nil
    ns.Changed("builds", id)
    local char = ns.db.char
    if char.activeBuildId == id then
        char.activeBuildId = nil
        ns.Changed("active")
    end
end

function Builds.BanLists(class)
    local lists = {}
    for _, build in pairs(ns.db.account.builds) do
        local banned = build.class == class and build.settings and build.settings.echoBanList
        if banned and next(banned) then
            local ids = {}
            for spellId in pairs(banned) do ids[#ids + 1] = tonumber(spellId) end
            if #ids > 0 then lists[#lists + 1] = ids end
        end
    end
    return lists
end

function Builds.Stacks(build, spellId)
    local stacks = build and build.echoStacks and build.echoStacks[spellId]
    if type(stacks) == "number" and stacks >= 1 then return stacks end
    return 1
end

local byKey = {}

local function slot(out, banList, name, info)
    local key = EbonAPI.EchoCatalog.GroupKey(info.spellId) or info.spellId
    local item = byKey[key]
    if not item then
        item = {
            key = key,
            name = name,
            spellIds = info.spellIds,
            spellId = info.spellId,
            quality = info.quality,
            weight = 0,
            locked = false,
            banned = false,
            chosen = false,
        }
        for _, spellId in pairs(info.spellIds) do
            if banList[spellId] then item.banned = true end
        end
        byKey[key] = item
        out[#out + 1] = item
    end
    return item
end

local function keyOrder(a, b)
    return a.key < b.key
end

function Builds.Echoes(build)
    local out, unknown = {}, {}
    if not build then return out, unknown end
    local catalog = EbonAPI.EchoCatalog
    local byName = catalog.Names()
    local settings = build.settings
    local banList = settings and settings.echoBanList or EMPTY
    wipe(byKey)

    local locked = build.lockedEchoes
    if locked then
        for i = 1, ns.K.LOCKED_SLOTS do
            local spellId = locked[i]
            if type(spellId) == "number" then
                local name = byName and catalog.NameKey(spellId)
                local info = name and byName[name]
                if info then
                    local item = slot(out, banList, name, info)
                    item.locked = true
                    item.chosen = true
                    item.spellId = spellId
                    local entry = catalog.Entry(spellId)
                    item.quality = entry and tonumber(entry.quality) or item.quality
                else
                    unknown[#unknown + 1] = spellId
                end
            end
        end
    end

    local weights = build.echoWeights
    if weights then
        for key, weight in pairs(weights) do
            if type(weight) == "number" and weight > 0 then
                local name = key
                if type(key) == "number" then
                    name = byName and catalog.NameKey(key)
                end
                local info = byName and name and byName[name]
                if info then
                    slot(out, banList, name, info).weight = weight
                else
                    unknown[#unknown + 1] = key
                end
            end
        end
    end

    for i = 1, #out do
        out[i].stacks = Builds.Stacks(build, out[i].spellId)
    end
    sort(out, keyOrder)
    wipe(byKey)
    return out, unknown
end

ns.Start("Builds", function()
    for _, build in pairs(ns.db.account.builds) do
        complete(build)
        checksums[build] = checksum(build)
    end
end)
