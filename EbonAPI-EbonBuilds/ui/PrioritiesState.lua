local _, ns = ...

local State = {}
ns.PrioritiesState = State

ns.Domain("prio")

local Changed, L = ns.Changed, ns.L
local pairs, tostring = pairs, tostring

local FILTERS = { all = true, modified = true, wanted = true, banned = true }
local SORTS = { name = true, weight = true }

local data = {
    buildId = nil,
    echoId = nil,
    filter = "all",
    sort = "name",
    search = "",
}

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

function State.Name(key)
    return function() return L[key] end
end

function State.Section(order, key, args, icon, sum)
    return { type = "group", place = "section", order = order, name = State.Name(key), args = args, icon = icon, sum = sum }
end

function State.Box(...)
    local box = State.Section(...)
    box.place, box.inline = nil, true
    return box
end

function State.Scored(args)
    for _, box in pairs(args) do
        box.hidden = function() return State.Build() == nil end
    end
    args.unscored = {
        type = "description", order = 0,
        name = function() return L.PRIO_PANEL_NOBUILD .. "\n" .. L.PRIO_PANEL_NOBUILD_GRID end,
        hidden = function() return State.Build() ~= nil end,
    }
    return args
end

function State.List(order, items)
    local most, list = 6, nil

    return {
        type = "frame", order = order,
        height = function()
            local value = EbonAPI.Skins.value
            return math.min(most, math.max(1, #items())) * value("kit.row") + 2 * value("kit.collection.padding")
        end,
        build = function(parent, width)
            list = list or ns.api:Create("list", parent, { frame = "FLAT", width = width, items = items })
            list:Refresh()
            return list
        end,
    }
end
