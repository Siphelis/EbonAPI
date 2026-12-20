local _, ns = ...

local EchoesView = {}
ns.EchoesView = EchoesView

local PAD = 3
local SOLID = ns.K.SOLID

local view
local header
local title
local button
local reset
local auto
local dirty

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
    offset = placeButton(button, inactive, offset)
    offset = placeButton(reset, not inactive, offset)
    title:SetContent(Rail.DisplayedName() or "", header:GetWidth() - offset - PAD * 2, "medium")
end

local function headerShown()
    return header:IsVisible()
end

local function activate()
    ns.Rail.Activate()
end

local function openReset()
    ns.Rail.OpenReset()
end

local function activateTip(add)
    add(ns.L.RAIL_ACTIVATE, "text")
end

local function border(anchor, relative, offset)
    local texture = header:CreateTexture(nil, "ARTWORK")
    texture:SetTexture(SOLID)
    EbonAPI.Bricks.paint(texture, "SetVertexColor", "border")
    texture:SetHeight(1)
    texture:SetPoint("BOTTOMLEFT", anchor, relative .. "LEFT", 0, offset)
    texture:SetPoint("BOTTOMRIGHT", anchor, relative .. "RIGHT", 0, offset)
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

    button = ns.Widgets.Kit("button", header, {
        glyph = "check", width = Shell.HeaderButton(), height = Shell.HeaderButton(),
        onClick = activate,
    })
    button:SetPoint("RIGHT", header, "RIGHT", -PAD, 0)
    ns.Widgets.Tip(button, activateTip, "ANCHOR_TOP")

    reset = ns.api:Create("icon", header, {
        icon = ns.Rail.ResetIcon(),
        size = Shell.HeaderButton(),
        key = "RESET_TIP_TITLE",
        tipKey = "RESET_TIP_TEXT",
        onClick = openReset,
    })

    border(header, "BOTTOM", 0)
    border(inset, "TOP", Shell.RowGap())

    header:SetScript("OnShow", refreshHeader)
    dirty = ns.Painter("EchoesView", headerShown, refreshHeader)
    ns.Watch("rail", dirty)
end

local function build(parent)
    if view then return view end
    view = CreateFrame("Frame", nil, parent)
    view:SetAllPoints(parent)
    ns.EchoesFilters.Create(view)
    buildHeader(view)
    auto = ns.AutomationSwitch.Create(view)
    return view
end

local function refresh()
    if not view then return end
    ns.EchoesFilters.Refresh()
    ns.Shell.PlaceOnTabs(auto)
    if header then refreshHeader() end
end

ns.Shell.Register("echoes", {
    tab = "SHELL_TAB_ECHOES",
    build = build,
    refresh = refresh,
})
