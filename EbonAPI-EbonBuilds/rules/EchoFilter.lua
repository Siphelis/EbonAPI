local _, ns = ...

local EchoFilter = {}
ns.EchoFilter = EchoFilter

local pairs, next, type, band = pairs, next, type, bit.band

local TOMES = { tome = true, tomeKnown = true, enabled = true, disabled = true }
local DISCOVERY = { all = true, found = true, notFound = true }
local ROLE_SHARE = 3
local NO_FAMILY = "No family"

local state = { text = "", classes = {}, myClass = false, qualities = {}, families = {}, specs = {}, discovery = "all", hunt = false }

local classBits = {}
local classCount = 0
local mineBit
local useText, useClasses, useQualities, useFamilies, useSpecs
local useTome, useDiscovery, useHunt
local tomeDatabase
local familyOf

local analysis
local analysisSource

local function copySet(set)
    local out = {}
    for k, v in pairs(set) do out[k] = v end
    return out
end

local function analyze(database)
    if analysis and analysisSource == database then return analysis end
    local clientData = EbonAPI.ClientData
    local catalog = EbonAPI.EchoCatalog
    local isRole = {}
    local cards = clientData.Families()
    for i = 1, #cards do isRole[cards[i].key] = true end
    local total, counts, classOf = {}, {}, {}
    for _, data in pairs(database) do
        if type(data) == "table" and type(data.families) == "table" then
            local specKeys, roleKeys = {}, {}
            for _, family in ipairs(data.families) do
                if type(family) == "string" then
                    local role = clientData.Family(family)
                    if isRole[role] then
                        if role ~= NO_FAMILY then roleKeys[role] = true end
                    else
                        local className = family:match("^(.-) %- ")
                        if className then
                            specKeys[family] = true
                            classOf[family] = className:gsub("%s", ""):upper()
                        end
                    end
                end
            end
            for key in pairs(specKeys) do
                total[key] = (total[key] or 0) + 1
                local bucket = counts[key]
                if not bucket then
                    bucket = {}
                    counts[key] = bucket
                end
                for role in pairs(roleKeys) do
                    bucket[role] = (bucket[role] or 0) + 1
                end
            end
        end
    end
    local bySpec = {}
    for key, token in pairs(classOf) do
        local roles = {}
        for role, count in pairs(counts[key]) do
            if count * ROLE_SHARE >= total[key] then roles[role] = true end
        end
        bySpec[key] = { bit = catalog.ClassBit(token), roles = roles }
    end
    analysis, analysisSource = bySpec, database
    return bySpec
end

local function matchClass(mask)
    if not mask or mask == 0 then return true end
    for i = 1, classCount do
        if band(mask, classBits[i]) ~= 0 then return true end
    end
    return false
end

local function matchQuality(entry)
    local set = state.qualities
    local qualities = entry.qualities
    if not qualities then
        return entry.quality ~= nil and set[entry.quality] == true
    end
    for q = 0, 3 do
        if set[q] and qualities[q] then return true end
    end
    return false
end

local function matchFamilies(entry)
    local set = state.families
    local list = entry.families
    local hasAny = false
    if list then
        for i = 1, #list do
            local key = familyOf(list[i])
            if key ~= NO_FAMILY then
                if set[key] then return true end
                hasAny = true
            end
        end
    end
    return set[NO_FAMILY] == true and not hasAny
end

local function hasLabel(list, label)
    for i = 1, #list do
        if list[i] == label then return true end
    end
    return false
end

local function hasRole(list, roles)
    for i = 1, #list do
        if roles[familyOf(list[i])] then return true end
    end
    return false
end

local function matchSpecs(entry, bySpec)
    local list = entry.families or {}
    local mask = entry.classMask
    for key in pairs(state.specs) do
        if hasLabel(list, key) then return true end
        local spec = bySpec and bySpec[key]
        if spec and (not mask or mask == 0 or (spec.bit and band(mask, spec.bit) ~= 0)) then
            if hasRole(list, spec.roles) then return true end
        end
    end
    return false
end

local function tomeDisabled(spellId)
    local disabled = EbonAPI.Ebonhold.ServiceFunction("PerkService", "IsTomeEchoDisabled")
    return disabled ~= nil and disabled(spellId) == true
end

local function matchTome(entry)
    local spellId = entry.spellId
    local data = tomeDatabase and tomeDatabase[spellId]
    if not (data and data.isTome == true) then return false end
    local mode = state.tome
    if mode == "tome" then return true end
    local found = ns.Discovery.State(spellId)
    if found == "unknown" then return true end
    if mode == "tomeKnown" then return found == "found" end
    if found ~= "found" then return false end
    local disabled = tomeDisabled(spellId)
    if mode == "enabled" then return not disabled end
    return disabled
end

local bySpecNow

local function prepare()
    classCount = 0
    local catalog = EbonAPI.EchoCatalog
    for token in pairs(state.classes) do
        local value = catalog.ClassBit(token)
        if value then
            classCount = classCount + 1
            classBits[classCount] = value
        end
    end
    useClasses = next(state.classes) ~= nil
    mineBit = nil
    if state.myClass then
        local token = ns.Class()
        mineBit = token and catalog.ClassBit(token)
    end
    useText = state.text ~= ""
    useQualities = next(state.qualities) ~= nil
    useFamilies = next(state.families) ~= nil
    useSpecs = next(state.specs) ~= nil
    useTome = state.tome ~= nil
    useDiscovery = state.discovery ~= "all"
    useHunt = state.hunt
    familyOf = EbonAPI.ClientData.Family
    tomeDatabase = useTome and catalog.Database() or nil
    bySpecNow = nil
    if useSpecs then
        local database = catalog.Database()
        if type(database) == "table" then bySpecNow = analyze(database) end
    end
end

local function pass(entry)
    if useText and not (entry.lname or entry.name:lower()):find(state.text, 1, true) then return false end
    local mask = entry.classMask
    if mask and mask ~= 0 then
        if useClasses and not matchClass(mask) then return false end
        if mineBit and band(mask, mineBit) == 0 then return false end
    end
    if useQualities and not matchQuality(entry) then return false end
    if useDiscovery then
        local found = ns.Discovery.State(entry.spellId)
        if found ~= "unknown" and found ~= state.discovery then return false end
    end
    if useHunt and ns.Wishes.Has(entry.spellId) ~= true then return false end
    if useTome and not matchTome(entry) then return false end
    if useFamilies and not matchFamilies(entry) then return false end
    if useSpecs and not matchSpecs(entry, bySpecNow) then return false end
    return true
end

function EchoFilter.Get()
    local specs = state.specs
    local key
    if next(specs) then
        local keys = {}
        for k in pairs(specs) do keys[#keys + 1] = k end
        table.sort(keys)
        key = table.concat(keys, "|")
    end
    return {
        text = state.text,
        classes = copySet(state.classes),
        myClass = state.myClass,
        qualities = copySet(state.qualities),
        families = copySet(state.families),
        spec = key,
        specs = copySet(specs),
        tome = state.tome,
        discovery = state.discovery,
        hunt = state.hunt,
    }
end

local function flags(value)
    if type(value) ~= "table" then return nil end
    local fresh = {}
    for k, v in pairs(value) do
        if v then fresh[k] = true end
    end
    return fresh
end

function EchoFilter.Set(key, value)
    if key == "text" then
        if type(value) ~= "string" then return nil, "FILTER_BAD_VALUE" end
        state.text = value:lower()
    elseif key == "classes" or key == "families" then
        local fresh = flags(value)
        if not fresh then return nil, "FILTER_BAD_VALUE" end
        state[key] = fresh
    elseif key == "qualities" then
        local fresh = flags(value)
        if not fresh then return nil, "FILTER_BAD_VALUE" end
        for q in pairs(fresh) do
            if type(q) ~= "number" or q < 0 or q > 3 then return nil, "FILTER_BAD_VALUE" end
        end
        state.qualities = fresh
    elseif key == "myClass" or key == "hunt" then
        if type(value) ~= "boolean" then return nil, "FILTER_BAD_VALUE" end
        state[key] = value
    elseif key == "spec" or key == "specs" then
        local fresh = {}
        if type(value) == "string" then
            fresh[value] = true
        elseif value ~= nil then
            fresh = flags(value)
            if not fresh then return nil, "FILTER_BAD_VALUE" end
        end
        state.specs = fresh
    elseif key == "tome" then
        if value ~= nil and not TOMES[value] then return nil, "FILTER_BAD_VALUE" end
        state.tome = value
    elseif key == "discovery" then
        if not DISCOVERY[value] then return nil, "FILTER_BAD_VALUE" end
        state.discovery = value
    else
        return nil, "FILTER_BAD_KEY"
    end
    ns.Changed("filter", key)
    return true
end

function EchoFilter.Reset()
    state = { text = "", classes = {}, myClass = false, qualities = {}, families = {}, specs = {}, discovery = "all", hunt = false }
    ns.Changed("filter")
    return true
end

local out = {}

function EchoFilter.Apply(entries)
    wipe(out)
    if type(entries) ~= "table" then return out end
    prepare()
    local n = 0
    for i = 1, #entries do
        local entry = entries[i]
        if pass(entry) then
            n = n + 1
            out[n] = entry
        end
    end
    return out
end

function EchoFilter.Matches(entry)
    prepare()
    return pass(entry)
end

function EchoFilter.Counts(entries)
    if type(entries) ~= "table" then return 0, 0 end
    local discoveryState = ns.Discovery.State
    local found = 0
    for i = 1, #entries do
        if discoveryState(entries[i].spellId) == "found" then found = found + 1 end
    end
    return found, #entries
end
