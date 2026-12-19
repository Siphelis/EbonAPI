local _, ns = ...

local Bar = {}
ns.PrioritiesBar = Bar

local upper, max, floor = string.upper, math.max, math.floor

local State = ns.PrioritiesState
local L = ns.L

local FILTERS = { "all", "modified", "wanted", "banned" }
local SORTS = { "name", "weight" }
local MENU_SHARE = 0.31

local row, search, show, sort, column, auto, souvenirs
local showList, sortList
local version, shownVersion = 0, -1
local watching

local function options(keys, prefix)
    local out = {}
    for i = 1, #keys do
        out[i] = { value = keys[i], text = ns.Text(prefix .. upper(keys[i])) }
    end
    return out
end

local function getSearch() return State.State().search end
local function getFilter() return State.State().filter end
local function getSort() return State.State().sort end
local function showValues() return showList end
local function sortValues() return sortList end
local function onSearch(_, text) State.SetSearch(text) end
local function onFilter(_, key) State.SetFilter(key) end
local function onSort(_, key) State.SetSort(key) end
local function autoOn() return ns.PrioritiesTabAuto.AutomationOn() end
local function autoOff() return not ns.PrioritiesTabAuto.AutomationAvailable() end
local function setAuto(_, value) ns.PrioritiesTabAuto.SetAutomationOn(value) end
local function souvenirsOn() return ns.PrioritiesTabAuto.SouvenirsOn() end
local function setSouvenirs(_, value) ns.PrioritiesTabAuto.SetSouvenirsOn(value) end

local function repaint()
    search:Refresh()
    show:Refresh()
    sort:Refresh()
    auto:Refresh()
    souvenirs:Refresh()
    column:Layout()
    row:Layout()
end

function Bar.Refresh()
    if not row or shownVersion == version then return false end
    shownVersion = version
    repaint()
    return true
end

local function onPrio(_, key)
    if key ~= "echo" and key ~= "tab" then version = version + 1 end
end

local function bump()
    version = version + 1
end

function Bar.Build(parent, width)
    if not showList then
        showList = options(FILTERS, "PRIO_BAR_SHOW_")
        sortList = options(SORTS, "PRIO_BAR_SORT_")
    end

    row = ns.api:Create("bar", parent, { width = width })
    search = row:Add("input", { text = L.PRIO_BAR_SEARCH, get = getSearch, onChange = onSearch })
    show = row:Add("select", { text = L.PRIO_BAR_SHOW, values = showValues, get = getFilter, onChange = onFilter })
    sort = row:Add("select", { text = L.PRIO_BAR_SORT, values = sortValues, get = getSort, onChange = onSort })
    column = row:Add("bar", { layout = "VERTICAL" })
    auto = column:Add("toggle", { text = L.PRIO_BAR_AUTO, get = autoOn, disabled = autoOff, onChange = setAuto })
    souvenirs = column:Add("toggle", { text = L.PRIO_AUTO_SOUVENIRS, get = souvenirsOn, disabled = autoOff, onChange = setSouvenirs })

    auto:Refresh()
    souvenirs:Refresh()

    local columnWidth = max(auto:GetWidth(), souvenirs:GetWidth())
    local _, _, _, gap = show:GetPoint()
    gap = (gap or search:GetWidth()) - search:GetWidth()

    local usable = width - gap * 3 - columnWidth
    local wShow = floor(usable * MENU_SHARE)

    search.spec.width = usable - wShow - wShow
    show.spec.width = wShow
    sort.spec.width = wShow
    auto.spec.width = columnWidth
    souvenirs.spec.width = columnWidth

    repaint()
    shownVersion = version

    if not watching then
        watching = true
        ns.Watch("prio", onPrio)
        ns.Watch("builds", bump)
        ns.Watch("active", bump)
        ns.Watch("wishes", bump)
    end
    return row
end
