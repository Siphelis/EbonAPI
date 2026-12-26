local _, ns = ...

local Discovery = {}
ns.Discovery = Discovery

local type = type

local snapshot

function Discovery.Refresh()
    local state = ns.api:State()
    local catalog = type(state) == "table" and type(state.GetCatalog) == "function" and state.GetCatalog()
    if type(catalog) ~= "table" then
        snapshot = false
        return false
    end
    snapshot = type(catalog.counts) == "table" and catalog.counts or {}
    return true
end

function Discovery.State(spellId)
    if snapshot == nil then Discovery.Refresh() end
    if snapshot == false then return "unknown" end
    local count = snapshot[spellId]
    if type(count) == "number" and count >= 1 then return "found" end
    return "notFound"
end
