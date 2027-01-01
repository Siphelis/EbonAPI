local _, ns = ...

local Journal = {}
ns.Journal = Journal

ns.Domain("journal")

local abs = math.abs
local unpack = unpack
local wipe = wipe
local hooksecurefunc = hooksecurefunc
local FRAME = ns.K.FRAME

local RAIL_WIDTH = 70
local RAIL_GAP = 10
local PE_WIDTH = 920
local MARGIN_LEFT = 5
local JOURNAL_TOP = 40
local ALERT_GAP = 20
local ALERT_OVERLAP = 4
local ROW_GAP = 4
local BLOCK_GAP = 10
local TRAIT_HEIGHT = 1
local MYRUN_WIDTH = 300
local CATALOG_WIDTH = 545
local PANEL_PAD = 6
local BAR_WIDTH = 8
local HEADER_HEIGHT = 36 + 2 * PANEL_PAD
local JOURNAL_LEFT = RAIL_WIDTH + RAIL_GAP
local PANELS_LEFT = MARGIN_LEFT + RAIL_WIDTH
local MYRUN_ZONE = MYRUN_WIDTH + 2 * PANEL_PAD + BAR_WIDTH
local CATALOG_ZONE = CATALOG_WIDTH + 2 * PANEL_PAD + BAR_WIDTH
local SCROLL_LEFT = PANELS_LEFT + PANEL_PAD - JOURNAL_LEFT

Journal.Metrics = {
    rail = RAIL_WIDTH,
    left = JOURNAL_LEFT,
    margin = MARGIN_LEFT,
    pad = PANEL_PAD,
    bar = BAR_WIDTH,
    rowGap = ROW_GAP,
    myRun = MYRUN_WIDTH,
    peWidth = PE_WIDTH,
    panels = PANELS_LEFT + MYRUN_ZONE + CATALOG_ZONE,
}

local WINDOW = "CollectionsJournal"
local HOST = "ProjectEbonholdEchoJournal"
local MYRUN_INSET = "ProjectEbonholdEchoJournalMyRunInset"
local CATALOG_INSET = "ProjectEbonholdEchoJournalCatalogInset"
local MYRUN_SCROLL = "ProjectEbonholdEchoJournalMyRunScroll"
local CATALOG_SCROLL = "ProjectEbonholdEchoJournalScroll"
local BUBBLE = "EbonholdOrbBubble"
local ORB_ALERT = "EbonholdOrbAlert"

local LIST_CATALOG = { CATALOG_SCROLL }
local LIST_PANELS = { MYRUN_SCROLL, CATALOG_SCROLL }
local LIST_CONTROLS = { "ProjectEbonholdEchoJournalSearchBox" }
local LIST_INSETS = { MYRUN_INSET, CATALOG_INSET }

local SEPARATORS = {
    { MYRUN_INSET, "TOPLEFT", "BOTTOMLEFT", 0 },
    { CATALOG_INSET, "TOPLEFT", "BOTTOMLEFT", 0 },
    { CATALOG_INSET, "TOPRIGHT", "BOTTOMRIGHT", BAR_WIDTH },
}

local BAR_PANELS = {
    { "ProjectEbonholdEchoJournalMyRunScrollScrollBar", MYRUN_INSET },
    { "ProjectEbonholdEchoJournalScrollScrollBar", CATALOG_INSET },
}

local SCROLLS = { CATALOG_SCROLL, MYRUN_SCROLL }

local shellFrame
local bottomOf
local anchorsOf
local hooked = {}
local hiddenByUs = {}
local groupOf = {}
local groupOn = { panels = false, catalog = false, controls = false, slots = false, insets = false }
local playersOn = false
local playersMoved = {}
local applying = false
local docked = false
local bubbleDocked = false
local hooksReady = false
local bubbleHooked = false
local bubbleOrigin, bubbleLift
local orbHome, orbShade, orbAlert
local originalWidth
local barPoints = {}
local panelOrigin = {}
local placedHooked = {}
local specOf = {}
local separators
local list = {}
local pointBuffer = {}
local wired = {}
local wiredAll = false

local function frameOf(name)
    return EbonAPI.Ebonhold.Frame(name)
end

local function lastSlot()
    local service = EbonAPI.Ebonhold.Service("EchoJournal")
    return service and service.lastPermanentSlot
end

local function findBar()
    local slot = lastSlot()
    return slot and slot:GetParent() or nil
end

local function slotMetrics()
    local slot = lastSlot()
    if not slot then return nil end
    local _, _, _, _, y = slot:GetPoint(1)
    return slot:GetHeight(), y or 0
end

local function laneDrop()
    return bottomOf() - JOURNAL_TOP
end

local function listOffset()
    local height = slotMetrics()
    return HEADER_HEIGHT + ROW_GAP + (height or 0) + BLOCK_GAP + TRAIT_HEIGHT + ROW_GAP + PANEL_PAD
end

local function barTopY()
    local _, slotY = slotMetrics()
    return -laneDrop() - HEADER_HEIGHT - ROW_GAP - (slotY or 0)
end

local function myRunY()
    return -laneDrop() - listOffset()
end

local function catalogY()
    return -laneDrop() - PANEL_PAD
end

local function findMyRun()
    return frameOf(MYRUN_SCROLL)
end

local function findCatalog()
    return frameOf(CATALOG_SCROLL)
end

local function findMyRunInset()
    return frameOf(MYRUN_INSET)
end

local PLACED = {
    {
        find = findMyRun,
        x = { TOPLEFT = SCROLL_LEFT, BOTTOMLEFT = SCROLL_LEFT },
        y = { TOPLEFT = myRunY },
    },
    {
        find = findCatalog,
        x = {
            TOPLEFT = PANELS_LEFT + MYRUN_ZONE + PANEL_PAD - JOURNAL_LEFT,
            BOTTOMRIGHT = PANELS_LEFT + MYRUN_ZONE + PANEL_PAD + CATALOG_WIDTH - JOURNAL_LEFT - PE_WIDTH,
        },
        y = { TOPLEFT = catalogY },
    },
    {
        find = findMyRunInset,
        rel = findMyRun,
        x = { TOPLEFT = -6 },
        y = { TOPLEFT = listOffset },
    },
    {
        find = findBar,
        x = { TOPLEFT = SCROLL_LEFT, TOPRIGHT = SCROLL_LEFT + MYRUN_WIDTH },
        anchor = { TOPRIGHT = "TOPLEFT" },
        y = { TOPLEFT = barTopY, TOPRIGHT = barTopY },
    },
}

local function dockBars()
    for i = 1, #BAR_PANELS do
        local pair = BAR_PANELS[i]
        local bar = frameOf(pair[1])
        local inset = frameOf(pair[2])
        if bar and inset and bar._duiReskinned then
            if not barPoints[bar] then
                local points = {}
                for n = 1, bar:GetNumPoints() do
                    points[n] = { bar:GetPoint(n) }
                end
                barPoints[bar] = points
            end
            bar:ClearAllPoints()
            bar:SetPoint("TOPLEFT", inset, "TOPRIGHT", 0, 0)
            bar:SetPoint("BOTTOMLEFT", inset, "BOTTOMRIGHT", 0, 0)
        end
    end
end

local function undockBars()
    for bar, points in pairs(barPoints) do
        bar:ClearAllPoints()
        for i = 1, #points do
            bar:SetPoint(unpack(points[i]))
        end
    end
    barPoints = {}
end

local function holdsPeMenu(f)
    local count = f:GetNumChildren()
    for i = 1, count do
        local kid = select(i, f:GetChildren())
        if type(kid.opts) == "table" and type(kid.SetItems) == "function" then
            return true
        end
    end
    return false
end

local function nativeFrames(names, group)
    wipe(list)
    for i = 1, #names do
        local f = frameOf(names[i])
        if f then
            groupOf[f] = group
            list[#list + 1] = f
        end
    end
    if group == "controls" then
        local host = frameOf(HOST)
        if host then
            local filter = host.filterDropdown
            if filter then
                groupOf[filter] = group
                list[#list + 1] = filter
            end
            for i = 1, host:GetNumChildren() do
                local f = select(i, host:GetChildren())
                if f ~= filter and holdsPeMenu(f) then
                    groupOf[f] = group
                    list[#list + 1] = f
                end
            end
        end
    end
    return list
end

local function suppress(f)
    if f:IsShown() then
        hiddenByUs[f] = true
        f:Hide()
    end
end

local function onShowHook(self)
    if groupOn[groupOf[self]] then
        suppress(self)
    end
end

local function hookShow(f)
    if hooked[f] then return end
    hooked[f] = true
    hooksecurefunc(f, "Show", onShowHook)
end

local function suppressList(frames)
    for i = 1, #frames do
        hookShow(frames[i])
        suppress(frames[i])
    end
end

local function restoreList(frames)
    for i = 1, #frames do
        if hiddenByUs[frames[i]] then
            hiddenByUs[frames[i]] = nil
            frames[i]:Show()
        end
    end
end

local function hideGroup(names, group)
    groupOn[group] = true
    suppressList(nativeFrames(names, group))
end

local function showGroup(names, group)
    groupOn[group] = false
    restoreList(nativeFrames(names, group))
end

local function slotFrames()
    wipe(list)
    local slot = lastSlot()
    local bar = slot and slot:GetParent()
    if bar then
        for i = 1, bar:GetNumChildren() do
            local child = select(i, bar:GetChildren())
            if child._bg and child:GetObjectType() == "Button" then
                groupOf[child] = "slots"
                list[#list + 1] = child
            end
        end
    end
    return list
end

local function hideSlots()
    groupOn.slots = true
    suppressList(slotFrames())
end

local function showSlots()
    groupOn.slots = false
    restoreList(slotFrames())
end

local function recordPoint(f, point, rel, relPoint, x, y)
    local points = panelOrigin[f]
    if not points then
        points = {}
        panelOrigin[f] = points
    end
    points[point] = { point, rel, relPoint, x, y }
end

local function shiftPoint(f, point, rel, relPoint, y)
    local spec = specOf[f]
    if spec and spec.x[point] and rel == (spec.rel and spec.rel() or frameOf(HOST)) then
        local top = spec.y and spec.y[point]
        f:SetPoint(point, rel, spec.anchor and spec.anchor[point] or relPoint, spec.x[point], top and top() or y)
    end
end

local function placeBubble()
    local bubble = frameOf(BUBBLE)
    if bubble and orbHome then
        bubble:ClearAllPoints()
        bubble:SetAllPoints(orbHome.orb)
    end
end

local function onBubblePoint(_, point, rel, relPoint, x, y)
    if applying then return end
    bubbleOrigin = { point, rel, relPoint, x, y }
    if groupOn.slots then
        hideSlots()
    end
    if bubbleDocked then
        applying = true
        placeBubble()
        applying = false
    end
end

local function hookBubble()
    local bubble = frameOf(BUBBLE)
    if not bubble or bubbleHooked then return end
    bubbleHooked = true
    hooksecurefunc(bubble, "SetPoint", onBubblePoint)
end

local function turnRight(texture, frame)
    local ulx, uly, llx, lly, urx, ury, lrx, lry = texture:GetTexCoord()
    local width, height = texture:GetWidth(), texture:GetHeight()
    texture:SetTexCoord(urx, ury, ulx, uly, lrx, lry, llx, lly)
    texture:SetWidth(height)
    texture:SetHeight(width)
    texture:ClearAllPoints()
    texture:SetPoint("LEFT", frame, "LEFT", 0, 0)
end

local function seatAlert()
    if orbAlert or not orbHome then return end
    orbAlert = frameOf(ORB_ALERT)
    if not orbAlert then return end
    for _, child in ipairs({ orbAlert:GetChildren() }) do
        if child:GetObjectType() == "Frame" then
            for _, texture in ipairs({ child:GetRegions() }) do turnRight(texture, child) end
            child:ClearAllPoints()
            child:SetPoint("LEFT", orbAlert, "RIGHT", -ALERT_OVERLAP, 0)
        end
    end
    orbAlert:ClearAllPoints()
    orbAlert:SetPoint("RIGHT", orbHome.line, "BOTTOMLEFT", -ALERT_GAP, orbHome.y)
    hooksecurefunc(orbAlert, "Show", orbHome.changed)
    hooksecurefunc(orbAlert, "Hide", orbHome.changed)
end

local function dockBubble()
    hookBubble()
    seatAlert()
    bubbleDocked = true
    local bubble, host = frameOf(BUBBLE), frameOf(HOST)
    if not bubble or bubble:GetParent() == orbShade then return end
    if not bubbleOrigin and bubble:GetNumPoints() > 0 then
        bubbleOrigin = { bubble:GetPoint(1) }
    end
    bubbleLift = bubble:GetFrameLevel() - host:GetFrameLevel()
    bubble:SetParent(orbShade)
    placeBubble()
end

local function undockBubble()
    bubbleDocked = false
    local bubble, host = frameOf(BUBBLE), frameOf(HOST)
    if bubble and bubbleOrigin then
        bubble:SetParent(host)
        bubble:SetFrameLevel(host:GetFrameLevel() + bubbleLift)
        bubble:ClearAllPoints()
        bubble:SetPoint(unpack(bubbleOrigin))
    end
    bubbleOrigin = nil
end

function Journal.SeatOrbs(home)
    orbHome = home
    placeBubble()
    seatAlert()
end

local function playersAnchors()
    local anchors = anchorsOf()
    if anchors and anchors.panel and anchors.bar then
        return anchors
    end
    return nil
end

local function captureOrigin(f)
    for n = 1, f:GetNumPoints() do
        local point, rel, relPoint, x, y = f:GetPoint(n)
        if not (panelOrigin[f] and panelOrigin[f][point]) then
            recordPoint(f, point, rel, relPoint, x, y)
        end
    end
end

local function placePlayers()
    local anchors = playersAnchors()
    local panel = frameOf(MYRUN_SCROLL)
    local bar = findBar()
    if not anchors or not panel or not bar then
        return false
    end
    captureOrigin(panel)
    captureOrigin(bar)
    local wasApplying = applying
    applying = true
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", anchors.panel, "TOPLEFT", 0, 0)
    panel:SetPoint("BOTTOMRIGHT", anchors.panel, "BOTTOMRIGHT", 0, 0)
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", anchors.bar, "TOPLEFT", 0, 0)
    bar:SetPoint("TOPRIGHT", anchors.bar, "TOPRIGHT", 0, 0)
    applying = wasApplying
    playersMoved[1], playersMoved[2] = panel, bar
    playersOn = true
    return true
end

local hookPlaced

local function onPlacedPoint(self, point, rel, relPoint, x, y)
    if applying then return end
    if playersOn and (self == playersMoved[1] or self == playersMoved[2]) then
        applying = true
        placePlayers()
        applying = false
        return
    end
    recordPoint(self, point, rel, relPoint, x, y)
    if docked then
        applying = true
        hookPlaced()
        dockBubble()
        shiftPoint(self, point, rel, relPoint, y)
        applying = false
    end
end

function hookPlaced()
    for i = 1, #PLACED do
        local spec = PLACED[i]
        local f = spec.find()
        if f then
            specOf[f] = spec
            if not placedHooked[f] then
                placedHooked[f] = true
                hooksecurefunc(f, "SetPoint", onPlacedPoint)
            end
        end
    end
end

local function dockPanels()
    hookPlaced()
    for i = 1, #PLACED do
        local f = PLACED[i].find()
        if f then
            wipe(pointBuffer)
            for n = 1, f:GetNumPoints() do
                pointBuffer[n] = { f:GetPoint(n) }
            end
            for n = 1, #pointBuffer do
                local point, rel, relPoint, x, y = unpack(pointBuffer[n])
                if not (panelOrigin[f] and panelOrigin[f][point]) then
                    recordPoint(f, point, rel, relPoint, x, y)
                end
                shiftPoint(f, point, rel, relPoint, y)
            end
        end
    end
end

local function undockPanels()
    for f, points in pairs(panelOrigin) do
        for _, p in pairs(points) do
            f:SetPoint(unpack(p))
        end
    end
    wipe(panelOrigin)
end

local function releasePlayers()
    if not playersOn then return end
    playersOn = false
    for i = 1, #playersMoved do
        playersMoved[i]:ClearAllPoints()
    end
    wipe(playersMoved)
    undockPanels()
end

local function buildSeparators()
    separators = CreateFrame("Frame", nil, shellFrame)
    separators.lines = {}
    for i = 1, #SEPARATORS do
        local line = separators:CreateTexture(nil, "ARTWORK")
        line:SetTexture(ns.K.SOLID)
        EbonAPI.Bricks.paint(line, "SetVertexColor", "border")
        line:SetWidth(1)
        separators.lines[i] = line
    end
end

local function placeSeparators()
    for i = 1, #SEPARATORS do
        local spec = SEPARATORS[i]
        local rel = frameOf(spec[1])
        local line = separators.lines[i]
        line:ClearAllPoints()
        if rel then
            line:SetPoint("TOPLEFT", rel, spec[2], spec[4], 0)
            line:SetPoint("BOTTOMLEFT", rel, spec[3], spec[4], 0)
        end
    end
end

function Journal.Bind(frame, bottom, anchors)
    shellFrame = frame
    bottomOf = bottom
    anchorsOf = anchors
    orbShade = CreateFrame("Frame", nil, frame)
    orbShade:Hide()
    buildSeparators()
end

function Journal.Window()
    return frameOf(WINDOW)
end

function Journal.Grids()
    return frameOf(MYRUN_SCROLL), frameOf(CATALOG_SCROLL)
end

function Journal.MyRunInset()
    return findMyRunInset()
end

function Journal.Active()
    local window = frameOf(WINDOW)
    local host = frameOf(HOST)
    if not window or not host or not window:IsVisible() then
        return false
    end
    if PanelTemplates_GetSelectedTab(window) ~= 1 then
        return false
    end
    return host:GetParent() == window and host:IsVisible() and true or false
end

function Journal.Dirty()
    return groupOn.panels or groupOn.controls or groupOn.insets or groupOn.slots or originalWidth ~= nil
end

function Journal.Apply(key, target, isOwn)
    local window = frameOf(WINDOW)
    local host = frameOf(HOST)
    if applying or not window or not host then return end
    applying = true
    releasePlayers()
    local width = window:GetWidth()
    if not isOwn(width) then
        originalWidth = width
    end
    if abs(width - target) > 0.5 then
        window:SetSize(target, window:GetHeight())
    end
    host:ClearAllPoints()
    host:SetPoint("TOPLEFT", window, "TOPLEFT", JOURNAL_LEFT, -JOURNAL_TOP)
    docked = key == "echoes"
    dockBubble()
    if docked then
        dockPanels()
        placeSeparators()
        separators:Show()
    else
        undockPanels()
        separators:Hide()
    end
    if key == "players" then placePlayers() end
    dockBars()
    applying = false
end

function Journal.Open()
    hideGroup(LIST_CONTROLS, "controls")
    hideGroup(LIST_INSETS, "insets")
end

local function sinkFrame()
    local anchors, host = playersAnchors(), frameOf(HOST)
    if anchors and host then anchors.frame:SetFrameLevel(host:GetFrameLevel() - 1) end
end

function Journal.Pieces(key)
    if key == "echoes" then
        showGroup(LIST_CATALOG, "catalog")
        showGroup(LIST_PANELS, "panels")
        showSlots()
    elseif key == "players" then
        showGroup(LIST_PANELS, "panels")
        hideGroup(LIST_CATALOG, "catalog")
        showSlots()
        placePlayers()
        sinkFrame()
    else
        showGroup(LIST_CATALOG, "catalog")
        hideGroup(LIST_PANELS, "panels")
        hideSlots()
    end
end

function Journal.Catalog(shown)
    if shown then showGroup(LIST_CATALOG, "catalog") else hideGroup(LIST_CATALOG, "catalog") end
end

function Journal.Close(isOwn)
    showGroup(LIST_CATALOG, "catalog")
    showGroup(LIST_PANELS, "panels")
    showGroup(LIST_CONTROLS, "controls")
    showGroup(LIST_INSETS, "insets")
    showSlots()
    local window = frameOf(WINDOW)
    if originalWidth and window and not applying and isOwn(window:GetWidth()) then
        applying = true
        window:SetSize(originalWidth, window:GetHeight())
        applying = false
    end
    applying = true
    docked = false
    releasePlayers()
    undockPanels()
    undockBubble()
    applying = false
    undockBars()
    originalWidth = nil
end

local function onTab()
    ns.Changed("journal", "window", "tab")
end

local function onWindowHide()
    ns.Changed("journal", "window", "hide")
end

local function onWindowSize()
    if not applying and shellFrame and shellFrame:IsShown() then
        ns.Changed("journal", "window", "size")
    end
end

local function onHostPoint()
    if not applying and shellFrame and shellFrame:IsShown() then
        ns.Changed("journal", "window", "point")
    end
end

function Journal.InstallHooks()
    if hooksReady then return end
    local window = frameOf(WINDOW)
    local host = frameOf(HOST)
    if not window or not host then return end
    hooksReady = true
    hooksecurefunc("CollectionsJournal_UpdateSelectedTab", onTab)
    hooksecurefunc(window, "SetSize", onWindowSize)
    hooksecurefunc(host, "SetPoint", onHostPoint)
    hookPlaced()
    window:HookScript("OnHide", onWindowHide)
end

local function topOf(frame)
    local f = frame
    while f do
        local parent = f:GetParent()
        if not parent or parent == UIParent then return f end
        f = parent
    end
    return frame
end

local function echoesVisible()
    for i = 1, #SCROLLS do
        local scroll = wired[i]
        if scroll and scroll:IsVisible() then return true end
    end
    return false
end

local function notify()
    ns.Changed("journal", echoesVisible() and "shown" or "hidden")
end

local function discover()
    local all = true
    for i = 1, #SCROLLS do
        if not wired[i] then
            local scroll = frameOf(SCROLLS[i])
            if scroll then
                wired[i] = scroll
                ns.Changed("journal", "found", topOf(scroll))
                scroll:HookScript("OnShow", notify)
                scroll:HookScript("OnHide", notify)
                notify()
            end
        end
        if not wired[i] then all = false end
    end
    wiredAll = all
end

local function armDiscovery()
    if wiredAll then return end
    ns.api:After("Journal.discover", FRAME, discover)
end

local function afterShow(...)
    armDiscovery()
    return ...
end

local function onJournalShow(original, ...)
    return afterShow(original(...))
end

ns.Start("Journal", function()
    local journal = EbonAPI.Ebonhold.EchoJournal()
    if journal and journal.Show then
        ns.api:HookEbonhold("EchoJournal", "Show", onJournalShow)
        if frameOf(CATALOG_SCROLL) then armDiscovery() end
    elseif EbonAPI.Ebonhold.IsPresent() then
        ns.api:Degrade(ns.api:Problem("WISHLIST.NO_JOURNAL"))
    end
end)
