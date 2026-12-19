local _, ns = ...

local Panel = {}
ns.PrioritiesPanel = Panel

local EbonAPI = EbonAPI
local max, type, wipe = math.max, type, wipe

local State = ns.PrioritiesState

local TABS = {
    { id = "weights", key = "PRIO_TAB_WEIGHTS", module = "PrioritiesTabWeights" },
    { id = "automation", key = "PRIO_TAB_AUTOMATION", module = "PrioritiesTabAuto" },
    { id = "wishes", key = "PRIO_TAB_WISHES", module = "PrioritiesTabWishes" },
    { id = "delays", key = "PRIO_TAB_DELAYS", module = "PrioritiesTabDelays" },
}

local tabs, building, watching
local refreshers = {}

local function valid(id)
    for i = 1, #TABS do
        if TABS[i].id == id then return true end
    end
    return false
end

local function open()
    local wanted = State.State().tab
    if valid(wanted) and tabs:Selected() ~= wanted then
        tabs:Select(wanted)
    end
end

local function refreshCurrent()
    local refresh = refreshers[State.State().tab]
    if refresh then refresh() end
    tabs:Refresh()
end

local function shown()
    return tabs ~= nil and tabs:IsShown()
end

local dirty = ns.Painter("PrioritiesPanel", shown, refreshCurrent)

function Panel.Refresh()
    open()
    refreshCurrent()
end

local function onPrio(_, key)
    if building then return end
    if key == "tab" then
        open()
        refreshCurrent()
    elseif key == "build" or key == "echo" or key == "data" then
        dirty()
    end
end

local function onSelect(_, id)
    if State.State().tab ~= id then State.SetTab(id) end
end

local function tabText(entry)
    return State.Text(entry.key)
end

function Panel.Build(parent, width, height)
    local spacing = EbonAPI.Skins.value("kit.spacing")
    local pageWidth = max(1, width or 1)

    building = true
    wipe(refreshers)

    tabs = ns.api:Create("tabs", parent, {
        width = width,
        height = height,
        columns = 2,
        onSelect = onSelect,
    })

    local pages, specs = {}, {}
    for i = 1, #TABS do
        local entry = TABS[i]
        specs[i] = {
            text = function() return tabText(entry) end,
            width = pageWidth,
        }
        pages[i] = tabs:AddTab(entry.id, specs[i])
    end

    local pageHeight = max(1, (height or 1) - tabs:StripHeight() - spacing)

    for i = 1, #TABS do
        local entry = TABS[i]
        local page = pages[i]
        if height then specs[i].height = pageHeight end
        page:SetHeight(pageHeight)
        local module = ns[entry.module]
        if module and type(module.Build) == "function" then
            local element, refresh = module.Build(page, pageWidth, pageHeight)
            if type(refresh) ~= "function" then
                refresh = function() if module.Refresh then module.Refresh(element) end end
            end
            refreshers[entry.id] = refresh
        end
    end

    building = false

    if not watching then
        watching = true
        ns.Watch("prio", onPrio)
        ns.Watch("builds", dirty)
        ns.Watch("active", dirty)
        ns.Watch("wishes", dirty)
    end

    open()
    return tabs
end
