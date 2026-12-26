local _, ns = ...

local EchoFilter = {}
ns.EchoFilter = EchoFilter

local GetSpellInfo, band = GetSpellInfo, bit.band
local pairs, next, tonumber, type = pairs, next, tonumber, type
local huge = math.huge

local NO_FAMILY = "No family"

local state = {}
local entries, source = {}, nil

local function familiesOf(raw)
    local data = EbonAPI.ClientData
    local cards, own = data.Families(), {}
    for i = 1, raw and #raw or 0 do
        local key = data.Family(raw[i])
        for c = 1, #cards do
            if cards[c].key == key then own[key] = true end
        end
    end
    own[NO_FAMILY] = nil
    if next(own) == nil then own[NO_FAMILY] = true end
    return own
end

local function entryOf(spellId)
    local database = EbonAPI.EchoCatalog.Database()
    if source ~= database then entries, source = {}, database end
    local data = type(database) == "table" and database[spellId]
    if not entries[spellId] and type(data) == "table" then
        local name = GetSpellInfo(spellId)
        entries[spellId] = name and {
            spellId = spellId,
            name = name:lower(),
            quality = tonumber(data.quality) or 0,
            classMask = data.classMask or 0,
            families = familiesOf(data.families),
            tome = data.isTome == true,
        }
    end
    return entries[spellId]
end

local function banned(spellId)
    local build = ns.Builds.GetActive()
    local list = build and build.settings and build.settings.echoBanList
    return list and list[spellId]
end

local function tomeDisabled(spellId)
    local disabled = EbonAPI.Ebonhold.ServiceFunction("PerkService", "IsTomeEchoDisabled")
    return disabled ~= nil and disabled(spellId) == true
end

local MATCH = {}

function MATCH.text(entry, text)
    return entry.name:find(text, 1, true)
end

function MATCH.class(entry, token)
    local bit = EbonAPI.EchoCatalog.ClassBit(token)
    return entry.classMask == 0 or not bit or band(entry.classMask, bit) ~= 0
end

function MATCH.qualities(entry, wanted)
    return wanted[entry.quality]
end

function MATCH.families(entry, wanted)
    for key in pairs(entry.families) do
        if wanted[key] then return true end
    end
end

function MATCH.marks(entry, wanted)
    return wanted.wished and ns.Wishes.Has(entry.spellId) or wanted.banned and banned(entry.spellId)
end

function MATCH.tome(entry, mode)
    if not entry.tome or mode == "all" then return entry.tome end
    local found = ns.Discovery.State(entry.spellId)
    return found == "unknown" or found == "found" and tomeDisabled(entry.spellId) == (mode == "disabled")
end

function MATCH.discovery(entry, wanted)
    local found = ns.Discovery.State(entry.spellId)
    return found == "unknown" or found == wanted
end

local function matches(spellId, filters)
    local entry = entryOf(spellId)
    if not entry then return false end
    for key, value in pairs(filters) do
        if not MATCH[key](entry, value) then return false end
    end
    return true
end

function EchoFilter.Matches(spellId)
    return matches(spellId, state)
end

function EchoFilter.Count(spellIds, change)
    local filters, count = {}, 0
    for key, value in pairs(state) do filters[key] = value end
    for key, value in pairs(change or {}) do filters[key] = value or nil end
    for spellId in pairs(spellIds) do
        if matches(spellId, filters) then count = count + 1 end
    end
    return count
end

function EchoFilter.Get(key)
    return state[key]
end

function EchoFilter.Set(key, value)
    state[key] = value
    ns.Changed("filter", key)
end

function EchoFilter.Toggle(key, item, total)
    local set, count = {}, 0
    for other in pairs(state[key] or {}) do set[other] = true end
    set[item] = not set[item] or nil
    for _ in pairs(set) do count = count + 1 end
    EchoFilter.Set(key, count > 0 and count < (total or huge) and set or nil)
end

function EchoFilter.Reset()
    state = { class = ns.Class() }
    ns.Changed("filter")
end
