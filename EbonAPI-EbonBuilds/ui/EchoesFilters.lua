local _, ns = ...

local Filters = {}
ns.EchoesFilters = Filters

local L = ns.L

local ALL_KEY = "all"
local FAMILY_COUNT = 6
local NO_FAMILY = "No family"

local TOMES_CHOICES = {
    { ALL_KEY, "ECH_RA_TOMES_ALL" },
    { "tome", "ECH_RA_TOMES_TOME" },
    { "tomeKnown", "ECH_RA_TOMES_KNOWN" },
    { "enabled", "ECH_RA_TOMES_ENABLED" },
    { "disabled", "ECH_RA_TOMES_DISABLED" },
}

local QUALITIES = {
    { 0, "ECH_RA_RARITY_COMMON" },
    { 1, "ECH_RA_RARITY_UNCOMMON" },
    { 2, "ECH_RA_RARITY_RARE" },
    { 3, "ECH_RA_RARITY_EPIC" },
}

local ALL_QUALITIES = { 0, 1, 2, 3 }

local GetSpellInfo = GetSpellInfo
local pairs, next, tonumber, type = pairs, next, tonumber, type

local column
local frame
local onChangeHook
local dirty
local publishDue = false
local familyKeys = {}
local specClass = {}
local entryCache = { byId = {} }
local extra = { wished = false, banned = false }

local function notify()
    if onChangeHook then onChangeHook() end
end

local function entryFor(spellId)
    local database = EbonAPI.EchoCatalog.Database()
    if type(database) ~= "table" then return nil end
    if entryCache.source ~= database then
        entryCache = { source = database, byId = {} }
    end
    local cached = entryCache.byId[spellId]
    if cached then return cached end
    local data = database[spellId]
    local name = type(data) == "table" and GetSpellInfo(spellId)
    if not name then return nil end
    local entry = {
        spellId = spellId,
        name = name,
        lname = name:lower(),
        quality = tonumber(data.quality) or 0,
        classMask = data.classMask or 0,
        families = data.families or {},
        tome = data.isTome == true,
    }
    entryCache.byId[spellId] = entry
    return entry
end

function Filters.PassesExtra(spellId)
    if not (extra.wished or extra.banned) then return true end
    if extra.wished and ns.Wishes.Has(spellId) then return true end
    if extra.banned then
        local build = ns.Builds.GetActive()
        local list = build and build.settings and build.settings.echoBanList
        if list and list[spellId] then return true end
    end
    return false
end

local function passes(spellId)
    local entry = entryFor(spellId)
    return entry ~= nil and ns.EchoFilter.Matches(entry) and Filters.PassesExtra(spellId)
end

local function publish()
    local pilot = EbonAPI.JournalPilot
    if not (pilot and pilot.SetFilter) then return end
    pilot.SetFilter(passes)
    if pilot.Refresh then pilot.Refresh() end
end

local function setFilter(key, value)
    ns.EchoFilter.Set(key, value)
end

local function setExtra(key, checked)
    extra[key] = checked and true or false
    if frame:IsVisible() then publish() end
end

local function countKeys(set)
    local count = 0
    for _ in pairs(set) do count = count + 1 end
    return count
end

local function commitSet(key, set, total)
    if countKeys(set) >= total then
        set = {}
    end
    setFilter(key, set)
end

local function effectiveSet(current, all)
    local set = {}
    if next(current) == nil then
        for i = 1, #all do set[all[i]] = true end
    else
        for k, v in pairs(current) do set[k] = v end
    end
    return set
end

local function selectMine()
    local token = ns.Class()
    setFilter("classes", token and { [token] = true } or {})
end

local function pruneSpecs(state, token)
    local pruned = false
    for key in pairs(state.specs) do
        if specClass[key] ~= token then
            state.specs[key] = nil
            pruned = true
        end
    end
    if pruned then setFilter("specs", state.specs) end
end

local function resetState()
    extra.wished = false
    extra.banned = false
    ns.EchoFilter.Reset()
    selectMine()
    setFilter("myClass", true)
end

local function className(token)
    return EbonAPI.ClientData.Class(token).name
end

local function classItems()
    local classes = EbonAPI.ClientData.Classes()
    local items = {}
    for i = 1, #classes do
        local token = classes[i].token
        items[i] = { token = token, name = function() return className(token) end }
        for index = 1, #classes[i].specs do
            specClass[classes[i].specs[index].key] = token
        end
    end
    return items
end

local function specList(token)
    local classes = EbonAPI.ClientData.Classes()
    for i = 1, #classes do
        if classes[i].token == token then
            local list = {}
            for index = 1, #classes[i].specs do
                local spec = EbonAPI.ClientData.Spec(token, index)
                list[index] = { key = classes[i].specs[index].key, name = spec.name, icon = spec.icon }
            end
            return list
        end
    end
    return {}
end

local function qualityItems()
    local items = {}
    for i = 1, #QUALITIES do
        local quality = QUALITIES[i][1]
        local qc = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality + 1]
        items[i] = {
            key = quality,
            color = qc and { qc.r, qc.g, qc.b } or nil,
            text = L[QUALITIES[i][2]],
            read = function()
                local qualities = ns.EchoFilter.Get().qualities
                return next(qualities) == nil or qualities[quality] == true
            end,
            write = function(checked)
                local set = effectiveSet(ns.EchoFilter.Get().qualities, ALL_QUALITIES)
                set[quality] = checked and true or nil
                commitSet("qualities", set, 4)
            end,
        }
    end
    return items
end

local function familyItems()
    local list = EbonAPI.ClientData.Families()
    local items = {}
    for i = 1, #list do
        local key = list[i].key
        if key ~= NO_FAMILY and #items < FAMILY_COUNT then
            familyKeys[#items + 1] = key
            items[#items + 1] = {
                key = key,
                icon = list[i].icon,
                name = function() return ns.FamilyName(key) end,
                read = function()
                    local families = ns.EchoFilter.Get().families
                    return next(families) == nil or families[key] == true
                end,
                write = function(on)
                    local set = effectiveSet(ns.EchoFilter.Get().families, familyKeys)
                    set[key] = on and true or nil
                    commitSet("families", set, #familyKeys)
                end,
            }
        end
    end
    return items
end

local function tomesItems()
    local items = {}
    for i = 1, #TOMES_CHOICES do
        items[i] = { value = TOMES_CHOICES[i][1], text = L[TOMES_CHOICES[i][2]] }
    end
    return items
end

local function huntChecksGroup()
    return {
        kind = "checks",
        columns = 1,
        height = 24,
        items = {
            {
                key = "hunt",
                text = L.TOGGLE,
                read = function() return ns.Hunt.GetArmed() end,
                write = function(checked) ns.Hunt.SetArmed(checked and true or false) end,
            },
        },
    }
end

local function groups()
    local list = {
        {
            kind = "search",
            title = L.ECH_RA_SEARCH_LABEL,
            hint = L.ECH_RA_SEARCH,
            read = function() return ns.EchoFilter.Get().text end,
            write = function(value) setFilter("text", value) end,
        },
        {
            kind = "classes",
            title = L.ECH_RA_CLASS,
            items = classItems(),
            read = function() return next(ns.EchoFilter.Get().classes) end,
            write = function(token)
                local state = ns.EchoFilter.Get()
                if state.myClass then setFilter("myClass", false) end
                setFilter("classes", token and { [token] = true } or {})
            end,
            specs = {
                of = specList,
                read = function()
                    local state = ns.EchoFilter.Get()
                    pruneSpecs(state, next(state.classes))
                    return state.specs
                end,
                write = function(key, on)
                    local current = ns.EchoFilter.Get().specs
                    current[key] = on and true or nil
                    setFilter("specs", current)
                end,
            },
            mine = {
                text = L.ECH_RA_MY_CLASS,
                read = function() return ns.EchoFilter.Get().myClass == true end,
                write = function(checked)
                    if checked then selectMine() end
                    setFilter("myClass", checked and true or false)
                end,
            },
        },
        {
            kind = "checks",
            title = L.ECH_RA_RARITY,
            columns = 2,
            items = qualityItems(),
        },
        {
            kind = "checks",
            columns = 2,
            items = {
                {
                    key = "wished",
                    text = L.RB_TAB_HUNT,
                    read = function() return extra.wished end,
                    write = function(checked) setExtra("wished", checked) end,
                },
                {
                    key = "banned",
                    text = L.RB_AUTO_BANNED,
                    read = function() return extra.banned end,
                    write = function(checked) setExtra("banned", checked) end,
                },
            },
        },
        {
            kind = "icons",
            title = L.ECH_RA_FAMILY,
            items = familyItems(),
        },
        {
            kind = "dropdown",
            title = L.ECH_RA_TOMES,
            items = tomesItems(),
            read = function() return ns.EchoFilter.Get().tome or ALL_KEY end,
            write = function(value)
                if value == ALL_KEY then value = nil end
                setFilter("tome", value)
            end,
        },
        {
            kind = "dropdown",
            title = L.ECH_RA_DISCOVERY,
            items = {
                { value = "all", text = L.ECH_RA_DISC_ALL },
                { value = "found", text = L.ECH_RA_DISC_FOUND },
                { value = "notFound", text = L.ECH_RA_DISC_NOT },
            },
            read = function() return ns.EchoFilter.Get().discovery or "all" end,
            write = function(value) setFilter("discovery", value) end,
            note = function()
                ns.Discovery.Refresh()
                local _, reason = ns.Discovery.Counts()
                if reason == "UNKNOWN" then return L.ECH_RA_DISC_UNKNOWN end
                return nil
            end,
        },
    }
    local reset = {
        kind = "reset",
        text = L.ECH_RA_RESET,
        onClick = resetState,
    }
    local emblem = EbonAPI.Emblem
    if emblem and emblem.available and emblem.available("hunt") then
        list[#list + 1] = reset
        list[#list + 1] = { kind = "emblem", name = "hunt", fallback = huntChecksGroup() }
    else
        list[#list + 1] = huntChecksGroup()
        list[#list + 1] = reset
    end
    return list
end

function Filters.Reset()
    if column then
        column.Reset()
    else
        resetState()
        notify()
    end
end

function Filters.Refresh()
    if column then column.Refresh() end
end

local function shown()
    return frame:IsVisible()
end

local function paint()
    if publishDue then
        publishDue = false
        publish()
    end
    column.Refresh()
end

local function onFilter()
    if frame:IsVisible() then
        publishDue = true
        dirty()
    end
end

local function onHunt()
    dirty()
end

function Filters.Create(parent, onChange)
    onChangeHook = onChange
    if frame then return frame end

    if not ns.EchoFilter.Get().myClass then
        setFilter("myClass", true)
    end
    if next(ns.EchoFilter.Get().classes) == nil then
        selectMine()
    end

    column = ns.FilterColumn.Create(parent, groups(), notify)
    frame = column.Frame
    frame:SetScript("OnShow", publish)
    dirty = ns.Painter("EchoesFilters", shown, paint)
    ns.Watch("filter", onFilter)
    ns.Watch("hunt", onHunt)
    return frame
end
