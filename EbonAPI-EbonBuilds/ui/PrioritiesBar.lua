local _, ns = ...

local Bar = {}
ns.PrioritiesBar = Bar

local upper, floor = string.upper, math.floor

local State = ns.PrioritiesState
local L = ns.L

local FILTERS = { "all", "modified", "wanted", "banned" }
local SORTS = { "name", "weight" }
local MENU_SHARE = 0.31

local row, search, show, sort, auto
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

local function repaint()
    search:Refresh()
    show:Refresh()
    sort:Refresh()
    auto:Refresh()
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
    auto = ns.AutomationSwitch.Create(row, true)

    auto:Refresh()

    local autoWidth = auto:GetWidth()
    local _, _, _, gap = show:GetPoint()
    gap = (gap or search:GetWidth()) - search:GetWidth()

    local usable = width - gap * 3 - autoWidth
    local wShow = floor(usable * MENU_SHARE)

    search.spec.width = usable - wShow - wShow
    show.spec.width = wShow
    sort.spec.width = wShow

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
