local _, ns = ...

local Grid = {}
ns.PrioritiesGrid = Grid

local EbonAPI = EbonAPI
local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min
local type, wipe, sort, GetSpellInfo = type, wipe, table.sort, GetSpellInfo

local State = ns.PrioritiesState

local VISIBLE_TILES = 60
local SPARE = 2
local COLUMNS = 4

local tileW, tileH
local grid, stale, watching
local pool, bound, snaps = {}, {}, {}
local labels, weights, list = {}, {}, {}
local catalog
local view = {}
local tipInfo, tipLines = {}, nil
local selected, firstRow, visibleRows, layoutWidth, viewHeight = nil, 0, 1, nil, nil
local buildWidth, buildHeight
local curClass, curSpec, base

local function tileSize()
    if not tileW then
        local probe = ns.api:Create("echoTile", UIParent, {})
        probe:SetData({ name = "M" })
        tileW, tileH = probe:GetWidth(), probe:GetHeight()
        probe:Hide()
    end
    return tileW, tileH
end

function Grid.Metrics()
    return (tileSize())
end

local function addLine(...)
    tipLines:Add(...)
end

local function tipFill(lines, self)
    if not bound[self] then return end
    local item = snaps[self]
    local id = State.State().buildId
    tipLines = lines
    tipInfo.entry = item.entry
    tipInfo.build = id ~= nil and ns.Builds.Get(id) or nil
    tipInfo.weight = item.weight
    tipInfo.modified = item.modified
    tipInfo.default = item.default
    tipInfo.wanted = item.wanted
    tipInfo.banned = item.banned
    ns.Widgets.EchoTip(addLine, tipInfo)
end

local function tileClick(self)
    local spellId = bound[self]
    if spellId then State.SelectEcho(spellId) end
end

local function ensurePool(count)
    for slot = #pool + 1, count do
        local tile = ns.api:Create("echoTile", grid, {
            point = { "TOPLEFT", grid, "TOPLEFT", 0, 0 },
            tipFill = tipFill,
            onClick = tileClick,
        })
        tile:Hide()
        pool[slot] = tile
        snaps[tile] = {}
    end
end

local function clampRow(row)
    local top = max(0, ceil(#list / COLUMNS) - visibleRows)
    return min(max(floor(row), 0), top)
end

local function isModified(entry, weight, default)
    return view.build ~= nil and weight ~= (default or ns.Weights.Default(entry, view.class, view.spec))
end

local function isWanted(entry)
    return view.build ~= nil and view.wanted[ns.Matrix.Key(entry.spellId)] == true
end

local function isBanned(entry)
    return view.build ~= nil and view.bans ~= nil and ns.Settings.IsBanned(entry, view.bans)
end

local function bindTile(tile, index)
    local snap = snaps[tile]
    if not index then
        if bound[tile] ~= nil or tile:IsShown() then
            bound[tile] = nil
            snap.spellId = nil
            tile:Hide()
        end
        return
    end

    local entry, label, weight = catalog[index], labels[index], weights[index]
    local spellId = entry.spellId
    local picked = spellId == selected
    local quality = min((entry.quality or 0) + 1, 5)
    local _, _, icon = GetSpellInfo(spellId)
    local default = ns.Weights.Default(entry, view.class, view.spec)
    local modified, wanted, banned = isModified(entry, weight, default), isWanted(entry), isBanned(entry)
    bound[tile] = spellId
    snap.entry, snap.default = entry, default

    if snap.spellId ~= spellId or snap.label ~= label or snap.tile ~= quality or snap.icon ~= icon
        or snap.wanted ~= wanted or snap.banned ~= banned or snap.modified ~= modified
        or snap.weight ~= weight or snap.picked ~= picked or snap.class ~= curClass or snap.spec ~= curSpec then
        snap.class, snap.spec = curClass, curSpec
        snap.spellId, snap.label, snap.tile, snap.icon = spellId, label, quality, icon
        snap.wanted, snap.banned, snap.modified, snap.weight, snap.picked = wanted, banned, modified, weight, picked
        tile:SetData({
            icon = icon,
            name = label,
            quality = quality,
            tipTitle = label,
            marked = wanted == true,
            locked = banned == true,
            stacks = modified and type(weight) == "number" and weight or nil,
            selected = picked,
            badge = ns.Weights.SpecBadge(entry),
        })
        tile:SetState(banned and "dim" or "normal")
    end

    if not tile:IsShown() then tile:Show() end
end

local function bind()
    curClass, curSpec = ns.Class(), ns.Spec()
    local first = firstRow * COLUMNS + 1
    local visible = COLUMNS * visibleRows
    for slot = 1, #pool do
        bindTile(pool[slot], slot <= visible and list[first + slot - 1] or nil)
    end
end

local function place(width)
    local tw, th = tileSize()
    local rows = max(1, ceil(VISIBLE_TILES / COLUMNS))
    if viewHeight then rows = max(1, floor(viewHeight / th)) end
    visibleRows = rows

    ensurePool(COLUMNS * rows + SPARE)

    for slot = 1, COLUMNS * rows do
        local index = slot - 1
        local tile = pool[slot]
        tile:ClearAllPoints()
        tile:SetPoint("TOPLEFT", grid, "TOPLEFT", (index % COLUMNS) * tw, -floor(index / COLUMNS) * th)
    end

    grid:SetWidth(COLUMNS * tw)
    grid:SetHeight(rows * th)
    layoutWidth = width
    firstRow = clampRow(firstRow)
end

local function fit(width, height)
    if height and height ~= viewHeight then
        viewHeight = height
        place(width or layoutWidth or 1)
        bind()
    elseif width and width ~= layoutWidth then
        place(width)
        bind()
    elseif not layoutWidth then
        place(1)
        bind()
    end
end

local function onShow()
    fit(buildWidth, buildHeight)
end

local function onWheel(_, delta)
    local row = clampRow(firstRow - delta)
    if row ~= firstRow then
        firstRow = row
        bind()
    end
end

local function byLabel(a, b)
    return labels[a] < labels[b]
end

local function byWeight(a, b)
    if weights[a] ~= weights[b] then return weights[a] > weights[b] end
    return labels[a] < labels[b]
end

local function collect()
    local state = State.State()
    local build = state.buildId ~= nil and ns.Builds.Get(state.buildId) or nil
    local class = build and build.class or ns.Class()
    local spec = build and build.spec or ns.Spec()
    local needle = state.search ~= "" and state.search:lower() or nil
    local filter = state.filter
    local Weights = ns.Weights
    local n = 0

    catalog = EbonAPI.EchoCatalog.NameList()
    view.build, view.class, view.spec = build, class, spec
    view.bans = build and build.settings and build.settings.echoBanList
    view.wanted = build and ns.PrioritiesCount.ArmedSet()
    wipe(list)
    if catalog then
        for i = 1, #catalog do
            local entry = catalog[i]
            local name = entry.name or ""
            local spellName = GetSpellInfo(entry.spellId)
            local label = (type(spellName) == "string" and spellName ~= "") and spellName or name
            local weight = build and Weights.Get(name, build) or Weights.Default(entry, class, spec)
            labels[i], weights[i] = label, weight

            local keep = true
            if filter == "modified" then keep = isModified(entry, weight)
            elseif filter == "wanted" then keep = isWanted(entry)
            elseif filter == "banned" then keep = isBanned(entry) end
            if keep and needle and not label:lower():find(needle, 1, true) then keep = false end
            if keep then
                n = n + 1
                list[n] = i
            end
        end
    end

    sort(list, state.sort == "weight" and byWeight or byLabel)
end

local function onPrio(_, key)
    if key ~= "echo" and key ~= "tab" then stale = true end
end

local function mark()
    stale = true
end

function Grid.Refresh()
    if not grid then return end
    local echo = State.State().echoId
    local database = EbonAPI.EchoCatalog.Database()
    if base ~= database then
        base = database
        stale = true
    end
    if stale then
        stale = false
        collect()
        selected = echo
        firstRow = clampRow(firstRow)
        bind()
    elseif selected ~= echo then
        selected = echo
        bind()
    end
end

function Grid.Build(parent, width, height)
    local carrier = ns.api:Create("bar", parent, { width = width, height = height, layout = "NONE" })
    grid = CreateFrame("Frame", nil, carrier)
    grid:SetPoint("TOPLEFT", carrier, "TOPLEFT", 0, 0)
    grid:EnableMouse(true)
    grid:EnableMouseWheel(true)

    wipe(pool)
    wipe(bound)
    wipe(snaps)
    selected, firstRow, layoutWidth, viewHeight = nil, 0, nil, nil
    buildWidth, buildHeight = width, height
    ensurePool(1)
    grid:SetScript("OnMouseWheel", onWheel)

    grid:SetSize(width, height)
    fit(width, height)
    grid:SetScript("OnShow", onShow)

    stale = true
    if not watching then
        watching = true
        ns.Watch("prio", onPrio)
        ns.Watch("builds", mark)
        ns.Watch("active", mark)
        ns.Watch("wishes", mark)
    end
    Grid.Refresh()
    return carrier
end
