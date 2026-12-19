local _, ns = ...

local Builds = {}
ns.PrioritiesBuilds = Builds

local EbonAPI = EbonAPI
local tonumber, tostring, wipe = tonumber, tostring, wipe

local State = ns.PrioritiesState

local list, seeded, stale, watching
local itemOf, items = {}, {}

function Builds.Width()
    local row = tonumber(EbonAPI.Skins.value("kit.row")) or 0
    local padding = tonumber(EbonAPI.Skins.value("kit.collection.padding")) or 0
    return row + 2 * padding
end

local function pick(item)
    State.SelectBuild(item.value)
end

function Builds.Refresh()
    if not list or not stale then return false end
    stale = false
    local selectedId = State.State().buildId
    local chosen
    local all = ns.Builds.List()
    wipe(items)
    for i = 1, #all do
        local build = all[i]
        local id = build.id
        local item = itemOf[id]
        if not item then
            item = { value = id, icon = ns.IconWindow.DEFAULT_ICON, onClick = pick }
            itemOf[id] = item
        end
        item.text = build.title or tostring(id)
        items[i] = item
        if selectedId ~= nil and id == selectedId then chosen = item end
    end
    list:SetItems(items)
    list:Select(chosen)
    return true
end

local function onPrio(_, key)
    if key == "build" or key == "data" then stale = true end
end

local function mark()
    stale = true
end

function Builds.Build(parent, width, height)
    list = ns.api:Create("list", parent, {
        items = {},
        width = width,
        height = height,
        frame = "SMALL",
        emptyKey = "WELCOME_TITLE",
        iconOnly = true,
    })
    if not seeded then
        seeded = true
        if State.State().buildId == nil then
            local active = ns.Builds.GetActive()
            if active then State.SelectBuild(active.id) end
        end
    end
    stale = true
    Builds.Refresh()
    if not watching then
        watching = true
        ns.Watch("prio", onPrio)
        ns.Watch("builds", mark)
        ns.Watch("active", mark)
    end
    return list
end
