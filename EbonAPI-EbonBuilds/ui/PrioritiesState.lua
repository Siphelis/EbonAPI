local _, ns = ...

local State = {}
ns.PrioritiesState = State

ns.Domain("prio")

local Changed = ns.Changed
local tostring, upper, gsub = tostring, string.upper, string.gsub

local TABS = { weights = true, automation = true, wishes = true, delays = true }
local FILTERS = { all = true, modified = true, wanted = true, banned = true }
local SORTS = { name = true, weight = true }

local data = {
    buildId = nil,
    echoId = nil,
    tab = "weights",
    filter = "all",
    sort = "name",
    search = "",
}

local keys = {}

function State.Text(key)
    local converted = keys[key]
    if not converted then
        converted = upper((gsub(key, "[^%w]", "_")))
        keys[key] = converted
    end
    return ns.Text(converted)
end

function State.State()
    return data
end

function State.Build()
    if data.buildId == nil then return nil end
    return ns.Builds.Get(data.buildId)
end

function State.SelectBuild(id)
    local new
    if id ~= nil and id ~= data.buildId and ns.Builds.Get(id) ~= nil then new = id end
    if data.buildId == new then return end
    data.buildId = new
    Changed("prio", "build")
end

function State.SelectEcho(spellId)
    local new
    if spellId ~= nil and spellId ~= data.echoId then new = spellId end
    if data.echoId == new then return end
    data.echoId = new
    Changed("prio", "echo")
end

function State.SetTab(name)
    if not TABS[name] or data.tab == name then return end
    data.tab = name
    Changed("prio", "tab")
end

function State.SetFilter(name)
    if not FILTERS[name] or data.filter == name then return end
    data.filter = name
    Changed("prio", "filter")
end

function State.SetSort(name)
    if not SORTS[name] or data.sort == name then return end
    data.sort = name
    Changed("prio", "sort")
end

function State.SetSearch(text)
    text = text == nil and "" or tostring(text)
    if data.search == text then return end
    data.search = text
    Changed("prio", "search")
end

function State.Changed()
    Changed("prio", "data")
end
