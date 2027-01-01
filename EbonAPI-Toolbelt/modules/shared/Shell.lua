local _, ns = ...

local S = {}
S.__index = S
ns.Shell = S

local C = ns.PresetColumn
local Bricks = EbonAPI.Bricks
local WIDE, NARROW, HEIGHT = 460, 384, 400
local BAR_W, BODY_X, BODY_Y = 94, 12, -44
local BODY = {
    width = 72, height = 356, right = 72, bottom = 356,
    { "BACKGROUND", "UI-Background-Rock", 256, 256, 0, 0, 256, 256, 10, 4, 56, 346, true },
    { "ARTWORK", "UI-Frame", 128, 128, 1, 81, 14, 14, 2, 343, 14, 14 },
    { "ARTWORK", "UI-Frame", 128, 128, 17, 115, 11, 11, 57, 346, 11, 11 },
    { "ARTWORK", "_UI-Frame", 256, 128, 0, 26, 256, 9, 16, 348, 41, 9, true },
    { "ARTWORK", "!UI-Frame", 64, 256, 23, 0, 16, 256, 2, 13, 16, 330, true },
    { "ARTWORK", "!UI-Frame", 64, 256, 11, 0, 10, 256, 58, 10, 10, 336, true },
    { "BORDER", "UI-Background-Marble", 256, 256, 0, 0, 256, 256, 12, 8, 50, 340, true },
    { "OVERLAY", "UI-Frame", 128, 128, 89, 70, 6, 6, 12, 343, 6, 6 },
    { "OVERLAY", "UI-Frame", 128, 128, 97, 70, 6, 6, 56, 343, 6, 6 },
    { "OVERLAY", "_UI-Frame", 256, 128, 0, 1, 256, 3, 18, 346, 38, 3, true },
    { "OVERLAY", "!UI-Frame", 64, 256, 6, 0, 3, 256, 12, 14, 3, 329, true },
    { "OVERLAY", "!UI-Frame", 64, 256, 1, 0, 3, 256, 59, 14, 3, 329, true },
}
local shells = {}

local function Say(key)
    DEFAULT_CHAT_FRAME:AddMessage(ns.L[key])
end

local function Host(self, frame, width)
    frame:SetSize(width, HEIGHT)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:Hide()
    Bricks.drag(frame)
    frame:SetScript("OnShow", function() self:Refresh() end)
end

local function Column(self, parent, y)
    return C.Create(parent, y, {
        family = self.family,
        values = self.values,
        activate = self.activate,
        refresh = function() self:Refresh() end,
    })
end

local function Portrait(self, frame, size, x, y)
    local portrait = frame:CreateTexture(nil, "ARTWORK")
    portrait:SetPoint("TOPLEFT", frame, "TOPLEFT", x, y)
    portrait:SetSize(size, size)
    SetPortraitToTexture(portrait, self.icon)
end

local function Medal(self, parent, host, x, size, click, ...)
    local medal = CreateFrame("Button", nil, parent)
    medal:SetPoint("TOPLEFT", host, "TOPLEFT", x, 0)
    medal:SetSize(size, size)
    medal:RegisterForDrag("LeftButton")
    medal:SetScript("OnClick", click)
    medal:SetScript("OnDragStart", function()
        EbonAPI.Tip.hide(medal)
        host:GetScript("OnDragStart")(host)
    end)
    medal:SetScript("OnDragStop", function() host:GetScript("OnDragStop")(host) end)
    C.Tip(medal, ...)
    return medal
end

local function Window(self)
    if self.frame then return self.frame end
    local f = CreateFrame("Frame", self.name, UIParent)
    self.frame = f
    Host(self, f, WIDE)
    Bricks.join(f)
    UIPanelWindows[self.name] = { area = "left", pushable = 1, whileDead = 1, xoffset = 4, yoffset = -12 }
    f.parts = Bricks.drawParts(f, Bricks.PORTRAIT.sheet)
    Portrait(self, f, 61, 2, 0)
    Medal(self, f, f, 2, 61, function() self:Fold() end, function()
        return ns.L[self.title], HIGHLIGHT_FONT_COLOR, ns.L.TB_FOLD
    end, "ANCHOR_NONE", function(tip)
        tip:SetPoint("TOPLEFT", f, "TOPLEFT", 60, -44)
    end)

    local cross = f:CreateTexture(nil, "OVERLAY")
    cross:SetTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
    cross:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -3)
    cross:SetSize(32, 32)
    local close = CreateFrame("Button", nil, f)
    close:SetSize(22, 22)
    close:SetPoint("CENTER", f, "TOPRIGHT", -17, -18)
    close:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")
    close:SetScript("OnClick", function() HideUIPanel(f) end)

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("LEFT", f, "TOPLEFT", 66, -19)
    title:SetPoint("RIGHT", f, "TOPRIGHT", -30, -19)
    title:SetHeight(14)
    title:SetText(ns.L[self.title])

    local line = f:CreateTexture(nil, "ARTWORK")
    line:SetPoint("TOPLEFT", f, "TOPLEFT", 56, -68)
    line:SetSize(1, 312)
    line:SetTexture(0.353, 0.290, 0.118, 1)

    f.col = Column(self, f, -96)
    self.build(f)
    self:Layout()
    return f
end

local function Bar(self)
    if self.bar then return self.bar end
    local place = ns.Presets.Bar(self.family)
    local bar = CreateFrame("Frame", nil, UIParent)
    self.bar = bar
    Host(self, bar, BAR_W)
    bar:SetHitRectInsets(BODY_X, BAR_W - BODY_X - BODY.width, -BODY_Y, 0)
    bar:SetPoint(place.point, UIParent, place.relativePoint, place.x, place.y)
    bar.onMoved = function()
        local _
        place.point, _, place.relativePoint, place.x, place.y = bar:GetPoint(1)
    end

    local body = CreateFrame("Frame", nil, bar)
    body:SetPoint("TOPLEFT", bar, "TOPLEFT", BODY_X, BODY_Y)
    body:SetSize(BODY.width, BODY.height)
    Bricks.drawParts(body, BODY)
    bar.col = Column(self, body, -96 - BODY_Y)

    local medal = Medal(self, body, bar, 3, 88, function() self:Unfold() end, function()
        return ns.L[self.title], HIGHLIGHT_FONT_COLOR, ns.L.TB_UNFOLD .. "\n" .. ns.L.TB_MOVE
    end, function()
        return bar:GetCenter() > UIParent:GetWidth() / 2 and "ANCHOR_LEFT" or "ANCHOR_RIGHT"
    end, nil, 5)
    Portrait(self, medal, 73.5, 8.6, -4.6)
    local ring = medal:CreateTexture(nil, "OVERLAY")
    ring:SetTexture("Interface\\AddOns\\EbonAPI-Toolbelt\\media\\medaillon")
    ring:SetTexCoord(0, 0.609375, 0, 0.609375)
    ring:SetPoint("TOPLEFT", medal, "TOPLEFT", -1, -1)
    ring:SetSize(94, 94)
    return bar
end

local function ShowBar(self)
    local place = ns.Presets.Bar(self.family)
    place.folded, place.shown = true, true
    Bar(self):Show()
end

function S.New(shell)
    shells[#shells + 1] = shell
    return setmetatable(shell, S)
end

function S:IsShown()
    return (self.frame and self.frame:IsShown() or self.bar and self.bar:IsShown()) and true or false
end

function S:Refresh()
    local f, bar = self.frame, self.bar
    if bar and bar:IsShown() then bar.col:Refresh() end
    if f and f:IsShown() then
        f.col:Refresh()
        self.refresh(f)
    end
end

function S:Layout()
    local f = self.frame
    local shift = ns.Db().hideNames and NARROW - WIDE or 0
    if f:IsShown() then
        local left, top = f:GetLeft(), f:GetTop()
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    end
    f:SetWidth(WIDE + shift)
    Bricks.drawParts(f, Bricks.PORTRAIT.sheet, f.parts)
    f.table:Layout(shift)
    if self.layout then self.layout(f, shift) end
    if f:IsShown() and (GetUIPanel("center") or GetUIPanel("right")) then UpdateUIPanelPositions(f) end
    self:Refresh()
end

function S.ToggleNames()
    ns.Db().hideNames = not ns.Db().hideNames or nil
    for _, shell in ipairs(shells) do
        if shell.frame then shell:Layout() end
    end
end

function S:Fold()
    local place, f = ns.Presets.Bar(self.family), self.frame
    if not place.point then
        place.point, place.relativePoint = "TOPLEFT", "BOTTOMLEFT"
        place.x, place.y = f:GetLeft() - BODY_X, f:GetTop()
    end
    HideUIPanel(f)
    ShowBar(self)
end

function S:Unfold()
    local place = ns.Presets.Bar(self.family)
    place.folded, place.shown = nil, nil
    if self.bar then self.bar:Hide() end
    for _, other in ipairs(shells) do
        if other ~= self then HideUIPanel(other.frame) end
    end
    ShowUIPanel(Window(self))
end

function S:Reveal()
    self.waiting = nil
    if ns.Presets.Bar(self.family).folded then ShowBar(self) else self:Unfold() end
end

function S:Open()
    if not ns.Present() then return Say("TB_ERR_NO_PE") end
    local owned = EbonAPI.Toolbelt.Owned(self.tool)
    if owned == false then return Say("TB_ERR_NOT_OWNED") end
    EbonAPI.Actions.RequestToolbeltState()
    if owned then return self:Reveal() end
    self.waiting = true
    Say("TB_PENDING")
end

function S:Close()
    ns.Presets.Bar(self.family).shown = nil
    if self.bar then self.bar:Hide() end
    HideUIPanel(self.frame)
end

function S:Toggle()
    if self:IsShown() then self:Close() else self:Open() end
end

local function OnState()
    for _, shell in ipairs(shells) do
        local owned = EbonAPI.Toolbelt.Owned(shell.tool)
        if shell.received then shell.received() end
        if owned and (shell.waiting or ns.Presets.Bar(shell.family).shown) then
            shell:Reveal()
        elseif owned == false then
            if shell.waiting then Say("TB_ERR_NOT_OWNED") end
            shell.waiting = nil
            if shell.bar then shell.bar:Hide() end
        end
        shell:Refresh()
    end
end

function S.Start()
    for _, shell in ipairs(shells) do
        if shell.start then shell.start() end
        EbonAPI.Toolbelt.SetOpener(shell.tool, function() shell:Toggle() end)
    end
    EbonAPI.Decoders.subscribe(1270, OnState)
    OnState()
end
