local _, ns = ...

local Discovery = {}
ns.Discovery = Discovery

local pairs, type = pairs, type

local snapshot
local foundTotal = 0
local databaseSeen
local databaseTotal = 0

function Discovery.Refresh()
    local state = ns.api:State()
    local catalog = type(state) == "table" and type(state.GetCatalog) == "function" and state.GetCatalog()
    if type(catalog) ~= "table" then
        snapshot = false
        return false
    end
    snapshot = type(catalog.counts) == "table" and catalog.counts or {}
    local found = 0
    for _, count in pairs(snapshot) do
        if type(count) == "number" and count >= 1 then found = found + 1 end
    end
    foundTotal = found
    return true
end

function Discovery.State(spellId)
    if snapshot == nil then Discovery.Refresh() end
    if snapshot == false then return "unknown" end
    local count = snapshot[spellId]
    if type(count) == "number" and count >= 1 then return "found" end
    return "notFound"
end

function Discovery.Counts()
    if snapshot == nil then Discovery.Refresh() end
    if snapshot == false then return nil, "UNKNOWN" end
    local database = EbonAPI.EchoCatalog.Database()
    if type(database) ~= "table" then return nil, "UNKNOWN" end
    if database ~= databaseSeen then
        local total = 0
        for _ in pairs(database) do total = total + 1 end
        databaseSeen, databaseTotal = database, total
    end
    return foundTotal, databaseTotal
end
