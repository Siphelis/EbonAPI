local _, ns = ...

local Shell = {}
ns.Shell = Shell

local abs, ceil = math.abs, math.ceil
local Journal = ns.Journal
local M = Journal.Metrics

local RAIL_WIDTH = M.rail
local JOURNAL_LEFT = M.left
local MARGIN_LEFT = M.margin
local ORB_ROW = M.orbRow
local PANEL_PAD = M.pad
local ROW_GAP = M.rowGap
local MYRUN_WIDTH = M.myRun
local FILTER_WIDTH = 180
local WIDE_ZONE = 350
local PE_PAD = 20
local MARGIN_RIGHT = 10
local MARGIN_BOTTOM = 16
local LANE_TOP = 120
local TABS_X = 10
local TABS_TOP = 34
local TABS_GAP = 4
local HEADER_BUTTON = 36
local HEADER_HEIGHT = HEADER_BUTTON + 2 * PANEL_PAD
local ECHOES_WIDTH = M.panels + FILTER_WIDTH + MARGIN_RIGHT
local WIDE_WIDTH = JOURNAL_LEFT + M.peWidth + PE_PAD + WIDE_ZONE + MARGIN_RIGHT
local ABOVE_WINDOW = 20
local SAFE_LEVEL = 64
local LEVEL_JUMP = 128

local ART = { echoes = "echoes", affixes = "affixes", players = "playerBuilds" }

local frame
local lane
local tabs
local rail
local content
local entries = {}
local defs = {}
local order = {}
local floats = {}
local floatFrames = {}
local current
local wanted
local attached = false
local seedActive = true
local isLow = false
local repaint

local function lift(level)
    for _ = 1, ceil((level - frame:GetFrameLevel()) / LEVEL_JUMP) do
        frame:SetFrameLevel(level)
    end
end

local function settle(above, ok, ...)
    isLow = false
    lift(Journal.Window():GetFrameLevel() + above)
    if not ok then error(..., 0) end
    return ...
end

local function lowered(fn, ...)
    local level = frame and frame:GetFrameLevel() or 0
    if isLow or level <= SAFE_LEVEL then return fn(...) end
    isLow = true
    frame:SetFrameLevel(SAFE_LEVEL)
    return settle(level - Journal.Window():GetFrameLevel(), pcall(fn, ...))
end

function ns.Lowered(fn)
    return function(...)
        return lowered(fn, ...)
    end
end

local function jpilot()
    return EbonAPI.JournalPilot
end

local function clearPilot()
    seedActive = true
    local pilot = jpilot()
    if not pilot then return end
    if pilot.SetFilter then pilot.SetFilter(nil) end
    if pilot.SetPreview then pilot.SetPreview(nil) end
    if pilot.SetPreviewBuild then pilot.SetPreviewBuild(nil) end
end

local function seedActivePreview()
    seedActive = false
    local pilot = jpilot()
    if not pilot or not pilot.SetPreview then return end
    local _, slot = EbonAPI.State.activeBuild()
    slot = tonumber(slot)
    if slot then
        pilot.SetPreview(slot)
        if rail then ns.Rail.Refresh() end
    end
end

local function isWide(key)
    local def = defs[key]
    return key == "players" or (def and def.full) or false
end

local function tabsBottom()
    local strip = tabs and tabs.strip
    return TABS_TOP + (strip and strip:GetHeight() or 0) + TABS_GAP
end

local function laneTop()
    if current == "echoes" then
        return tabsBottom()
    end
    return LANE_TOP
end

local function screenWidth(key)
    local def = defs[key]
    local zone = def and def.contentWidth and def.contentWidth()
    if not zone then
        return ECHOES_WIDTH
    end
    return MARGIN_LEFT + zone + MARGIN_RIGHT
end

local function targetWidth()
    if current == "echoes" then
        return ECHOES_WIDTH
    end
    if isWide(current) then
        return screenWidth(current)
    end
    return WIDE_WIDTH
end

local function isShellWidth(width)
    if abs(width - ECHOES_WIDTH) <= 0.5 or abs(width - WIDE_WIDTH) <= 0.5 then
        return true
    end
    for i = 1, #order do
        if isWide(order[i]) and abs(width - screenWidth(order[i])) <= 0.5 then
            return true
        end
    end
    return abs(width - ECHOES_WIDTH) <= 0.5
end

local function playersAnchors()
    return ns.PlayersDetail.Anchors()
end

local function applyGeometry()
    Journal.Apply(current, targetWidth(), isShellWidth)
end

local function placeContent()
    if not content then return end
    content:ClearAllPoints()
    if current == "echoes" then
        content:SetPoint("TOPLEFT", lane, "TOPRIGHT", -FILTER_WIDTH, 0)
    elseif isWide(current) then
        content:SetPoint("TOPLEFT", lane, "TOPLEFT", 0, LANE_TOP - tabsBottom())
    else
        content:SetPoint("TOPLEFT", lane, "TOPLEFT", RAIL_WIDTH + 10, 0)
    end
    content:SetPoint("BOTTOMRIGHT", lane, "BOTTOMRIGHT", 0, 0)
end

local function layout()
    if not frame then return end
    tabs:ClearAllPoints()
    tabs:SetPoint("TOPLEFT", frame, "TOPLEFT", JOURNAL_LEFT + TABS_X, -TABS_TOP)
    lane:ClearAllPoints()
    lane:SetPoint("TOPLEFT", frame, "TOPLEFT", MARGIN_LEFT, -laneTop())
    lane:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -MARGIN_RIGHT, MARGIN_BOTTOM)
    if rail then
        rail:ClearAllPoints()
        rail:SetPoint("TOPLEFT", lane, "TOPLEFT", 0, current == "echoes" and -ORB_ROW or 0)
        rail:SetPoint("BOTTOMLEFT", lane, "BOTTOMLEFT", 0, 0)
        if isWide(current) then
            rail:Hide()
        else
            rail:Show()
        end
    end
    placeContent()
end

local function hideScreen(key)
    local def = defs[key]
    if def and def.hide and entries[key] then
        def.hide(entries[key])
    end
end

local function refreshScreen(key)
    local def = defs[key]
    if entries[key] and def and def.refresh then
        lowered(def.refresh, entries[key], ns.Builds.GetActive())
    end
end

local function shown()
    return frame and frame:IsShown()
end

local function paint()
    if current then
        refreshScreen(current)
    end
    if rail then
        ns.Rail.Refresh()
    end
end

local function select(key)
    if not frame then return false end
    if current and entries[current] and current ~= key then
        hideScreen(current)
        entries[current]:Hide()
        if current == "echoes" or current == "players" then
            clearPilot()
        end
    end
    current = key
    applyGeometry()
    layout()
    EbonAPI.DressTree.echoArt(ART[key] or "echoes")
    local def = defs[key]
    if def and not entries[key] and def.build then
        local built = lowered(def.build, content)
        if built then
            entries[key] = built
            built:ClearAllPoints()
            built:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
            built:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", 0, 0)
        end
    end
    if key == "echoes" and seedActive then
        seedActivePreview()
    end
    Journal.Pieces(key, isWide(key))
    if tabs:Selected() ~= key then
        tabs:Select(key)
    end
    if entries[key] then
        entries[key]:Show()
    end
    refreshScreen(key)
    return true
end

local function onSelect(_, id)
    if id ~= current then
        select(id)
    end
end

local function onFrameHide()
    if current then
        hideScreen(current)
    end
end

local function furnish()
    lane = CreateFrame("Frame", nil, frame)

    content = CreateFrame("Frame", nil, lane)

    tabs = ns.api:Create("tabs", frame, { onSelect = onSelect })
    for i = 1, #order do
        local def = defs[order[i]]
        if def.tab then
            local textKey = def.tab
            tabs:AddTab(order[i], {
                text = function()
                    return ns.Text(textKey)
                end,
            })
        end
    end

    rail = ns.Rail.Create(lane)
    Journal.Bind(frame, tabsBottom, playersAnchors)
end

local function build()
    local window = Journal.Window()
    if not window then return false end
    frame = CreateFrame("Frame", nil, window)
    frame:SetAllPoints(window)
    lift(window:GetFrameLevel() + ABOVE_WINDOW)
    frame:Hide()
    lowered(furnish)
    frame:SetScript("OnHide", onFrameHide)
    return true
end

local function open()
    if not EbonAPI.Ebonhold.IsPresent() or not Journal.Active() then
        return false
    end
    if not frame and not build() then
        return false
    end
    applyGeometry()
    frame:Show()
    layout()
    Journal.Open()
    local first = wanted or current
    wanted = nil
    if not first then
        for i = 1, #order do
            if defs[order[i]].tab then
                first = order[i]
                break
            end
        end
        first = first or order[1]
    end
    select(first)
    if rail then
        ns.Rail.Refresh()
    end
    return true
end

local function hide()
    if frame and frame:IsShown() then
        frame:Hide()
        clearPilot()
    end
    Journal.Close(isShellWidth)
end

local function evaluate()
    if not attached then return end
    local open_ = shown()
    if Journal.Active() then
        if not open_ then
            open()
        else
            applyGeometry()
        end
    elseif open_ or Journal.Dirty() then
        hide()
    end
end

local function onJournal(_, event, kind)
    if event == "found" then
        attached = true
        Journal.InstallHooks()
        evaluate()
    elseif event == "shown" or event == "hidden" then
        evaluate()
    elseif event == "window" then
        if kind == "point" then
            applyGeometry()
        else
            evaluate()
        end
    end
end

local function openAffixes()
    return Shell.OpenOn("affixes")
end

function Shell.Register(key, def)
    if type(key) ~= "string" or type(def) ~= "table" or defs[key] then
        return false
    end
    defs[key] = def
    order[#order + 1] = key
    return true
end

function Shell.RegisterFloat(key, def)
    if type(key) ~= "string" or type(def) ~= "table" or floats[key] then
        return false
    end
    floats[key] = def
    return true
end

function Shell.OpenFloat(key)
    local def = floats[key]
    if not def then return false end
    local float = floatFrames[key]
    if not float and def.build then
        float = def.build(UIParent)
        floatFrames[key] = float
    end
    if float then
        float:Show()
    end
    return true
end

function Shell.OpenOn(key)
    if not EbonAPI.Ebonhold.IsPresent() or not defs[key] then
        return false
    end
    if frame and frame:IsShown() then
        if current == key then
            return EbonAPI.Ebonhold.ShowEchoes(false)
        end
        return select(key)
    end
    wanted = key
    if not EbonAPI.Ebonhold.ShowEchoes(true) then
        wanted = nil
        return false
    end
    return true
end

function Shell.RailWidth()
    return RAIL_WIDTH
end

function Shell.HeaderHeight()
    return HEADER_HEIGHT
end

function Shell.HeaderButton()
    return HEADER_BUTTON
end

function Shell.RowGap()
    return ROW_GAP
end

function Shell.PlaceHeader(header)
    if not lane then return end
    header:ClearAllPoints()
    header:SetPoint("TOPLEFT", lane, "TOPLEFT", RAIL_WIDTH, 0)
    header:SetPoint("TOPRIGHT", lane, "TOPLEFT", RAIL_WIDTH + MYRUN_WIDTH + 2 * PANEL_PAD, 0)
end

function Shell.PlaceOnTabs(element)
    if not lane then return end
    element:ClearAllPoints()
    element:SetPoint("RIGHT", lane, "TOPRIGHT", 0, TABS_GAP + tabs.strip:GetHeight() / 2)
end

ns.Start("Shell", function()
    repaint = ns.Painter("Shell.paint", shown, paint)
    ns.Watch("journal", onJournal)
    ns.Watch("active", repaint)
    local Toolbelt = EbonAPI.Toolbelt
    if Toolbelt and Toolbelt.SetOpener then
        Toolbelt.SetOpener("anvil", openAffixes)
    end
end)
