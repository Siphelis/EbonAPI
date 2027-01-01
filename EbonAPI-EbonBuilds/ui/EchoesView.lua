local _, ns = ...

local EchoesView = {}
ns.EchoesView = EchoesView

local PAD = 3
local GLYPH_SHARE = 0.8
local DUO_GAP = 27
local SOLID = ns.K.SOLID
local L, Reset, Column = ns.L, ns.Reset, ns.FilterColumn

local view, orbs
local header
local title
local activator
local dirty
local opened
local panels, order = {}, {}

local function placeButton(object, shown, offset)
    if not shown then
        object:Hide()
        return offset
    end
    object:ClearAllPoints()
    object:SetPoint("RIGHT", header, "RIGHT", -offset, 0)
    object:Show()
    return offset + ns.Shell.HeaderButton() + PAD
end

local function refreshHeader()
    local Rail = ns.Rail
    local offset = PAD
    local inactive = Rail.CanActivate()
    offset = placeButton(activator, inactive, offset)
    for i = #order, 1, -1 do
        local panel = order[i]
        offset = placeButton(panel.button, not (panel.active and inactive), offset)
        panel.button:SetSelected(opened == panel)
    end
    title:SetContent(Rail.DisplayedName() or "", header:GetWidth() - offset - PAD * 2, "medium")
end

local function headerShown()
    return header:IsVisible()
end

local function activate()
    ns.Rail.Activate()
end

local function activateTip(add)
    add(L.RAIL_ACTIVATE, "text")
end

local update

function EchoesView.Line(parent, anchor, relative, offset)
    local texture = parent:CreateTexture(nil, "ARTWORK")
    texture:SetTexture(SOLID)
    EbonAPI.Bricks.paint(texture, "SetVertexColor", "border")
    texture:SetHeight(1)
    texture:SetPoint("BOTTOMLEFT", anchor, relative .. "LEFT", 0, offset)
    texture:SetPoint("BOTTOMRIGHT", anchor, relative .. "RIGHT", 0, offset)
end

local function newButton(icon, onClick, tip)
    local side = ns.Shell.HeaderButton()
    local button = EbonAPI.Bricks.create("tab", header)
    button:EnableMouse(false)
    button:SetWidth(side)
    button:SetHeight(side)
    ns.Widgets.Picture(button, { icon = icon, size = side * GLYPH_SHARE, onClick = onClick }, tip)
        :SetPoint("CENTER", button, "CENTER", 0, 0)
    return button
end

local function newPanelButton(panel)
    return newButton(panel.icon, function()
        EchoesView.Open(opened ~= panel and panel.name or nil)
    end, ns.Widgets.Hint(panel.title, panel.tip))
end

local function buildHeader(parent)
    local inset = ns.Journal.MyRunInset()
    if not inset then return end
    local Shell = ns.Shell
    header = CreateFrame("Frame", nil, parent)
    header:SetHeight(Shell.HeaderHeight())
    Shell.PlaceHeader(header)

    title = ns.api:Create("text", header, { width = 80, size = "medium", color = "heading" })
    title:SetPoint("LEFT", header, "LEFT", PAD, 0)

    activator = newButton(ns.K.MEDIA .. "Activate", activate, activateTip)
    for i = 1, #order do order[i].button = newPanelButton(order[i]) end

    EchoesView.Line(header, header, "BOTTOM", 0)
    EchoesView.Line(header, inset, "TOP", Shell.RowGap())

    header:SetScript("OnShow", refreshHeader)
    dirty = ns.Painter("EchoesView", headerShown, update)
    ns.Watch("rail", dirty)
end

local function build(parent)
    if view then return view end
    view = CreateFrame("Frame", nil, parent)
    view:SetAllPoints(parent)
    ns.AutomationSwitch.Foot(view)
    orbs = ns.OrbLine.Create(view)
    for i = 1, #Column.FILLETS do Column.Fillet((i == 3 or i == 4) and orbs or view, view, i) end
    ns.EchoesFilters.Create(view)
    buildHeader(view)
    return view
end

function EchoesView.Back()
    EchoesView.Open(nil)
end

local function toggleLoop()
    if Reset.Looping() then return Reset.SetLoop(false) end
    ns.api:Dialog({
        titleKey = "LOOP_TITLE",
        text = L.LOOP_TEXT .. "\n\n" .. ns.K.RED .. string.format(L.LOOP_RISK, ns.Widgets.OrbText(ns.Hunt.Reserve())) .. "|r",
        acceptKey = "RAIL_ACTIVATE",
        cancelKey = "CANCEL",
        danger = true,
        onAccept = function() Reset.SetLoop(true) end,
    })
end

local function loopTip(add)
    add(L.LOOP, "title")
    add(Reset.Looping() and L.AUTO_ON or L.AUTO_OFF, "muted")
    add(Reset.Missing() and L.LOOP_TIP or ns.Target.Get() and L.LOOP_NOTHING or L.LOOP_PICK, "text", true)
end

function EchoesView.Loop(duo, hidden)
    ns.Widgets.Picture(duo, {
        icon = ns.K.MEDIA .. "Loop", size = ns.Shell.HeaderButton() * GLYPH_SHARE, lit = Reset.Looping, hidden = hidden, onClick = toggleLoop,
        disabled = function() return not Reset.Missing() or Reset.Running() and Reset.Search().stopping end,
    }, loopTip)
end

function EchoesView.Duo(side, first, firstTip, second, secondTip, gap, anchor)
    local duo = ns.api:Create("bar", side, { spacing = gap or DUO_GAP })
    first.size = first.size or ns.Shell.HeaderButton() * GLYPH_SHARE
    second.size = first.size
    return duo, ns.Widgets.Picture(duo, first, firstTip, anchor), ns.Widgets.Picture(duo, second, secondTip, anchor)
end

local buildPanel = ns.Lowered(function(panel)
    local main = CreateFrame("Frame", nil, view)
    ns.Shell.PlacePanel(main)
    local side = CreateFrame("Frame", nil, view)
    side:SetAllPoints(view)
    EchoesView.Line(main, main, "TOP", -ns.Shell.HeaderHeight())
    panel.main, panel.side = main, side
    panel.build(main, side)
end)

function EchoesView.Register(name, panel)
    panel.name = name
    panels[name] = panel
    order[#order + 1] = panel
end

function EchoesView.Shown(name)
    return opened == panels[name] and opened.main:IsVisible()
end

local function display()
    if opened and not opened.main then buildPanel(opened) end
    for i = 1, #order do
        local panel = order[i]
        if panel.main then
            if panel == opened then
                panel.main:Show()
                panel.side:Show()
            else
                panel.main:Hide()
                panel.side:Hide()
            end
        end
    end
    if opened and not opened.orbs then orbs:Hide() else orbs:Show() end
    ns.EchoesFilters.SetShown(opened == nil)
    ns.Journal.Catalog(opened == nil)
end

function EchoesView.Open(name)
    if not header then return end
    ns.Reset.Close()
    opened = panels[name]
    display()
    if opened then opened.open() end
    refreshHeader()
end

function update()
    if opened and opened.active and ns.Rail.CanActivate() then opened = nil end
    display()
    if opened then opened.refresh() end
    refreshHeader()
end

local function refresh()
    if not view then return end
    ns.EchoesFilters.Refresh()
    if header then update() end
end

ns.Shell.Register("echoes", {
    tab = "SHELL_TAB_ECHOES",
    build = build,
    refresh = refresh,
})
