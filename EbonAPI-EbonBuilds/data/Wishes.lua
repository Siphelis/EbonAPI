local _, ns = ...

local EbonAPI = EbonAPI
local type, pairs, tostring, GetSpellInfo, wipe = type, pairs, tostring, GetSpellInfo, wipe
local sort, insert = table.sort, table.insert

local Wishes = {}
ns.Wishes = Wishes

ns.api:DB({ character = { huntSelection = {} } })

local gen = ns.gen
local databaseMissing = false
local shown = true
local valid, validN, validGen, validSource = {}, 0, -1, nil
local rows, armedGen, armedSource = {}, -1, nil

local function database()
    local source = EbonAPI.EchoCatalog.Database()
    if source then
        if databaseMissing then
            databaseMissing = false
            ns.api:Restore("WISHLIST.NO_DATABASE")
        end
    elseif not databaseMissing then
        databaseMissing = true
        ns.api:Degrade(ns.api:Problem("WISHLIST.NO_DATABASE"))
    end
    return source
end

local function keyOf(spellId)
    local catalog = EbonAPI.EchoCatalog
    if not catalog then return spellId end
    return catalog.GroupKey(spellId) or spellId
end

local function sync(source)
    if validGen == gen.wishes and validSource == source then return end
    validGen, validSource = gen.wishes, source
    wipe(valid)
    validN = 0
    local members = EbonAPI.EchoCatalog.GroupMembers
    for key, floor in pairs(ns.db.char.huntSelection) do
        if type(floor) == "number" and members(key) then
            valid[key] = floor
            validN = validN + 1
        end
    end
end

local function qualityOf(spellId)
    local source = database()
    local data = source and source[spellId]
    return (data and data.quality) or 0
end

local function lowestQuality(key, spellId)
    local source = database()
    local list = source and EbonAPI.EchoCatalog.GroupMembers(key)
    local lowest
    if list then
        for i = 1, #list do
            local q = source[list[i]].quality or 0
            if not lowest or q < lowest then lowest = q end
        end
    end
    return lowest or qualityOf(spellId)
end

local function byName(a, b)
    return a.name < b.name
end

function Wishes.Has(spellId)
    if not spellId then return false end
    local source = database()
    if not source then return false end
    sync(source)
    local floor = valid[keyOf(spellId)]
    if not floor then return false end
    local data = source[spellId]
    return ((data and data.quality) or 0) >= floor
end

function Wishes.Count()
    local source = database()
    if not source then return 0 end
    sync(source)
    return validN
end

function Wishes.Shown(spellId)
    return shown and Wishes.Has(spellId)
end

function Wishes.SetShown(on)
    on = on and true or false
    if shown == on then return end
    shown = on
    ns.Changed("wishes")
end

function Wishes.Toggle(spellId)
    if not spellId then return false end
    local key = keyOf(spellId)
    local selection = ns.db.char.huntSelection
    if selection[key] then
        selection[key] = nil
    else
        selection[key] = lowestQuality(key, spellId)
    end
    ns.Changed("wishes")
    return selection[key] ~= nil
end

function Wishes.SetFloor(key, quality)
    local selection = ns.db.char.huntSelection
    if key == nil or selection[key] == nil then return false end
    if selection[key] == quality then return false end
    selection[key] = quality
    ns.Changed("wishes")
    return true
end

function Wishes.Remove(spellId)
    if not spellId then return false end
    local key = keyOf(spellId)
    local selection = ns.db.char.huntSelection
    if selection[key] == nil then return false end
    selection[key] = nil
    ns.Changed("wishes")
    return true
end

function Wishes.Load()
    local source = database()
    if not source then return end
    ns.Changed("wishes")
end

function Wishes.Armed()
    local source = database()
    if armedGen == gen.wishes and armedSource == source then return rows end
    armedGen, armedSource = gen.wishes, source
    wipe(rows)
    if not source then return rows end
    sync(source)
    local members = EbonAPI.EchoCatalog.GroupMembers
    local n = 0
    for key, floor in pairs(valid) do
        local list = members(key)
        local qualities = {}
        local sample, sampleQ
        for i = 1, #list do
            local spellId = list[i]
            local q = source[spellId].quality or 0
            if not sampleQ or q < sampleQ then sample, sampleQ = spellId, q end
            local at = #qualities + 1
            for j = 1, #qualities do
                if q <= qualities[j] then
                    at = j
                    break
                end
            end
            if qualities[at] ~= q then insert(qualities, at, q) end
        end
        n = n + 1
        rows[n] = {
            key       = key,
            floor     = floor,
            sample    = sample,
            qualities = qualities,
            name      = GetSpellInfo(sample) or ("Echo " .. tostring(sample)),
        }
    end
    sort(rows, byName)
    return rows
end

function Wishes.CommonFloor()
    local common
    local source = database()
    if not source then return nil end
    sync(source)
    for _, floor in pairs(valid) do
        if common == nil then
            common = floor
        elseif common ~= floor then
            return nil
        end
    end
    return common
end
