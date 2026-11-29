local _, ns = ...

local C = {}
ns.PresetColumn = C

C.WIDTH = 48
C.HEIGHT = 284
C.ICON = 36
C.PITCH = 40
C.VISIBLE = 5
C.LEFT_X = 12
C.TOP_Y = 96
C.LIST_TOP = 104
C.LIST_BOTTOM = 300
C.SEP_TOP = 68
C.SEP_BOTTOM = 380
C.ADD_TOP = 340

C.CLASS_ICON = {
    [2] = "Interface\\Icons\\INV_Sword_04",
    [4] = "Interface\\Icons\\INV_Chest_Chain",
    [0] = "Interface\\Icons\\INV_Potion_54",
    [7] = "Interface\\Icons\\INV_Fabric_Linen_01",
    [3] = "Interface\\Icons\\INV_Misc_Gem_Sapphire_02",
    [9] = "Interface\\Icons\\INV_Scroll_03",
    [16] = "Interface\\Icons\\INV_Inscription_Tradeskill01",
    [1] = "Interface\\Icons\\INV_Misc_Bag_08",
    [6] = "Interface\\Icons\\INV_Ammo_Arrow_02",
    [11] = "Interface\\Icons\\INV_Misc_Quiver_03",
    [5] = "Interface\\Icons\\INV_Misc_Dust_02",
    [15] = "Interface\\Icons\\INV_Misc_Gear_01",
}

local TOP = C.LIST_TOP - C.TOP_Y
local LEFT = 6
local GOLD = { 1, 0.82, 0, 1 }
local SEP_COLOR = { 0.353, 0.290, 0.118, 1 }
local SEP_X = 44
local GOLD_W = 3
local GOLD_GAP = 2
local ADD_Y = C.ADD_TOP - C.TOP_Y
local SEP_Y = C.SEP_TOP - C.TOP_Y
local MEDIA = "Interface\\AddOns\\EbonAPI-Toolbelt\\media\\"
local counter = 0
local windows = {}

local FRAME_W = 460
local FRAME_H = 400

function C.Window(name, width, height, titleText, icon, texture)
    local f = CreateFrame("Frame", name, UIParent)
    f:SetSize(FRAME_W, FRAME_H)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:Hide()
    UIPanelWindows[name] = { area = "left", pushable = 1, whileDead = 1, xoffset = 4, yoffset = -12 }
    f:SetFrameStrata("HIGH")

    local bg = f:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture(MEDIA .. (texture or "eye-cadre"))
    bg:SetAllPoints(f)
    bg:SetTexCoord(0, 0.8984, 0, 0.7813)

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("LEFT", f, "TOPLEFT", 66, -19)
    title:SetPoint("RIGHT", f, "TOPLEFT", 430, -19)
    title:SetJustifyH("CENTER")
    title:SetJustifyV("MIDDLE")
    title:SetHeight(14)
    title:SetText(titleText)
    f.title = title

    local close = CreateFrame("Button", nil, f)
    close:SetSize(22, 22)
    close:SetPoint("CENTER", f, "TOPLEFT", 443, -18)
    close:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")
    close:SetScript("OnClick", function() HideUIPanel(f) end)
    f.close = close
    windows[#windows + 1] = f
    return f
end

function C.Show(f)
    for i = 1, #windows do
        local w = windows[i]
        if w ~= f and w:IsShown() then HideUIPanel(w) end
    end
    ShowUIPanel(f)
end

function C.Place(col, parent)
    col.frame:ClearAllPoints()
    col.frame:SetPoint("TOPLEFT", parent, "TOPLEFT", C.LEFT_X, -C.TOP_Y)
end

function C.Check(parent, x, y, onClick, labelKey)
    local c = CreateFrame("CheckButton", nil, parent)
    c:SetSize(24, 24)
    c:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    c:SetNormalTexture(MEDIA .. "case-vide")
    c:GetNormalTexture():SetTexCoord(0, 0.75, 0, 0.75)
    c:SetCheckedTexture(MEDIA .. "case-cochee")
    c:GetCheckedTexture():SetTexCoord(0, 0.75, 0, 0.75)
    local t = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetPoint("LEFT", c, "RIGHT", 2, 0)
    if labelKey then t:SetText(ns.L[labelKey]) end
    c.label = t
    c:SetScript("OnClick", function(self)
        onClick(self:GetChecked() and true or false)
    end)
    return c
end

function C.Switch(parent, x, y, onClick, labelKey, size)
    local c = CreateFrame("CheckButton", nil, parent)
    local sw = size and size.w or 34
    local sh = size and size.h or 16
    local big = sw >= 50
    c:SetSize(sw, sh)
    c:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    local tex = c:CreateTexture(nil, "ARTWORK")
    tex:SetAllPoints(c)
    if big then tex:SetTexCoord(0, 1, 0, 0.875) else tex:SetTexCoord(0, 0.53125, 0, 1) end
    local base = MEDIA .. (big and "switch-grand-" or "switch-petit-")
    local t = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    t:SetPoint("LEFT", c, "RIGHT", 2, 0)
    if labelKey then t:SetText(ns.L[labelKey]) end
    c.label = t
    local function Paint(on)
        tex:SetTexture(base .. (on and "on" or "off"))
    end
    local setChecked = c.SetChecked
    c.SetChecked = function(self, v)
        setChecked(self, v)
        Paint(v and true or false)
    end
    Paint(false)
    c:SetScript("OnClick", function(self)
        local v = self:GetChecked() and true or false
        Paint(v)
        if onClick then onClick(v) end
    end)
    return c
end

function C.SwitchLabel(sw, text, after)
    if after then
        sw:ClearAllPoints()
        sw:SetPoint("LEFT", after.label, "RIGHT", 12, 0)
    end
    sw.label:ClearAllPoints()
    sw.label:SetPoint("LEFT", sw, "RIGHT", 4, 0)
    if text then sw.label:SetText(text) end
end

function C.QualityHeader(t, q, x, y)
    local fs = t:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("TOP", t, "TOPLEFT", x + 17, y)
    fs:SetText(ns.L["TB_Q" .. q])
    local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    if c then fs:SetTextColor(c.r, c.g, c.b) end
    return fs
end

function C.TypeRow(t, id, y, rowH, iconSize, text)
    local icon = t:CreateTexture(nil, "ARTWORK")
    icon:SetSize(iconSize, iconSize)
    icon:SetTexture(C.CLASS_ICON[id])
    icon:SetPoint("LEFT", t, "TOPLEFT", 62, y - rowH / 2)
    local fs = t:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    fs:SetPoint("LEFT", t, "TOPLEFT", 89, y - rowH / 2)
    fs:SetWidth(89)
    fs:SetJustifyH("LEFT")
    fs:SetText(text)
    return icon, fs
end

function C.Segment(parent, x, y, w, h, color, label, quality)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    local base = MEDIA .. "segment-" .. (quality or "commun") .. "-"
    local tex = b:CreateTexture(nil, "BACKGROUND")
    tex:SetAllPoints(b)
    tex:SetTexCoord(0, 0.96875, 0, 0.75)
    tex:SetTexture(base .. "on")
    local t = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    t:SetPoint("CENTER", b, "CENTER", 0, 0)
    if label then t:SetText(label) end
    b.label = t
    local function Tint()
        local q = quality or "commun"
        if not b.checked then
            t:SetTextColor(0.6, 0.6, 0.6)
            t:SetShadowOffset(1, -1)
        elseif q == "rare" or q == "epique" then
            t:SetTextColor(1, 1, 1)
            t:SetShadowOffset(1, -1)
        else
            t:SetTextColor(0.08, 0.08, 0.08)
            t:SetShadowOffset(0, 0)
        end
    end
    b.checked = true
    Tint()
    function b:SetChecked(v)
        self.checked = v and true or false
        tex:SetTexture(base .. (self.checked and "on" or "off"))
        Tint()
    end
    function b:GetChecked()
        return self.checked
    end
    return b
end

local TOKEN_FILE = { [60] = { "jeton-or-60", 0.9375 }, [90] = { "jeton-or-90", 0.7031 }, [120] = { "jeton-or-120", 0.9375 }, [160] = { "jeton-or-160", 0.625 } }

function C.Token(parent, x, y, w, label, onClick)
    local k = 60
    if w >= 140 then k = 160 elseif w >= 105 then k = 120 elseif w >= 75 then k = 90 end
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, 22)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    local tex = b:CreateTexture(nil, "BACKGROUND")
    tex:SetAllPoints(b)
    tex:SetTexture(MEDIA .. TOKEN_FILE[k][1])
    tex:SetTexCoord(0, TOKEN_FILE[k][2], 0, 0.6875)
    local t = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    t:SetPoint("CENTER", b, "CENTER", 0, 0)
    if label then t:SetText(label) end
    b.label = t
    if onClick then b:SetScript("OnClick", onClick) end
    return b
end

function C.DangerZone(parent, x, y)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(368, 74)
    f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    local tex = f:CreateTexture(nil, "BACKGROUND")
    tex:SetAllPoints(f)
    tex:SetTexture(MEDIA .. "danger-zone")
    tex:SetTexCoord(0, 0.71875, 0, 0.578125)
    return f
end

function C.EditPreset(name, icon, onAccept)
    EbonAPI.IconPicker.Open({
        name = name,
        current = icon,
        title = ns.L.TB_EDIT_TITLE,
        onAccept = onAccept,
    })
end

local function EnsureConfirm(key)
    if StaticPopupDialogs[key] then return end
    StaticPopupDialogs[key] = {
        text = "%s",
        button1 = OKAY,
        button2 = CANCEL,
        timeout = 0,
        whileDead = 1,
        hideOnEscape = 1,
        OnAccept = function(self)
            local d = self.data
            if d and d.fn then d.fn() end
        end,
    }
end

local function Confirm(text, fn)
    EnsureConfirm("EBONAPI_TOOLBELT_PRESET_CONFIRM")
    StaticPopup_Show("EBONAPI_TOOLBELT_PRESET_CONFIRM", text, nil, { fn = fn })
end

local function MakeButton(parent, plain)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetWidth(C.ICON)
    btn:SetHeight(C.ICON)
    btn.tex = btn:CreateTexture(nil, "ARTWORK")
    if plain then
        btn.tex:SetAllPoints(btn)
    else
        local frame = btn:CreateTexture(nil, "BACKGROUND")
        frame:SetAllPoints(btn)
        frame:SetTexture(MEDIA .. "bouton-icone")
        btn.tex:SetPoint("TOPLEFT", btn, "TOPLEFT", 3, -3)
        btn.tex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -3, 3)
        btn.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    end
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    return btn
end

local function ShowTip(owner, frame, text)
    GameTooltip:SetOwner(owner, "ANCHOR_NONE")
    GameTooltip:SetPoint("TOPLEFT", frame:GetParent(), "BOTTOMLEFT", 0, -2)
    GameTooltip:SetText(text)
    GameTooltip:Show()
end

function C.Create(parent, opts)
    counter = counter + 1
    local id = counter
    local family = opts.family
    local P = ns.Presets
    local col = {}

    local frame = CreateFrame("Frame", nil, parent)
    frame:SetWidth(C.WIDTH)
    frame:SetHeight(C.HEIGHT)
    col.frame = frame

    local sep = frame:CreateTexture(nil, "ARTWORK")
    sep:SetWidth(1)
    sep:SetPoint("TOPLEFT", frame, "TOPLEFT", SEP_X, -SEP_Y)
    sep:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", SEP_X, 0)
    sep:SetTexture(SEP_COLOR[1], SEP_COLOR[2], SEP_COLOR[3], SEP_COLOR[4])

    local listH = C.LIST_BOTTOM - C.LIST_TOP
    local scroll = CreateFrame("ScrollFrame", nil, frame)
    scroll:SetWidth(C.WIDTH - 2)
    scroll:SetHeight(listH)
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -TOP)
    scroll:EnableMouseWheel(true)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetWidth(C.WIDTH - 2)
    child:SetHeight(listH)
    scroll:SetScrollChild(child)

    local buttons = {}
    local menu = CreateFrame("Frame", "EbonAPIToolbeltPresetMenu" .. id, frame, "UIDropDownMenuTemplate")
    local menuList = {}

    local function Max()
        local m = child:GetHeight() - listH
        if m < 0 then m = 0 end
        return m
    end

    local function SetScroll(v)
        local m = Max()
        if v < 0 then v = 0 end
        if v > m then v = m end
        scroll:SetVerticalScroll(v)
    end

    scroll:SetScript("OnMouseWheel", function(_, delta)
        SetScroll(scroll:GetVerticalScroll() - delta * C.PITCH)
    end)

    local function Activate(i)
        local reglage = P.Activate(family, i)
        if opts.onActivate and reglage then opts.onActivate(reglage) end
        col:Refresh()
    end

    local function Edit(i)
        local r = P.Get(family, i)
        if not r then return end
        C.EditPreset(r.name or "", r.icon, function(nom, icone)
            P.Rename(family, i, nom)
            P.SetIcon(family, i, icone)
            col:Refresh()
        end)
    end

    local function Delete(i)
        local r = P.Get(family, i)
        Confirm(string.format(ns.L.TB_DELETE_ASK, r and r.name or ""), function()
            P.Delete(family, i)
            col:Refresh()
        end)
    end

    local function OpenMenu(_, i)
        menuList = {
            { text = ns.L.TB_EDIT, notCheckable = 1, func = function() Edit(i) end },
            { text = ns.L.TB_DELETE, notCheckable = 1, func = function() Delete(i) end },
        }
        EasyMenu(menuList, menu, "cursor", 0, 0, "MENU")
    end

    local function GetButton(i)
        local btn = buttons[i]
        if btn then return btn end
        btn = MakeButton(child)
        btn.gold = btn:CreateTexture(nil, "OVERLAY")
        btn.gold:SetWidth(GOLD_W)
        btn.gold:SetPoint("TOPRIGHT", btn, "TOPLEFT", -GOLD_GAP, 0)
        btn.gold:SetPoint("BOTTOMRIGHT", btn, "BOTTOMLEFT", -GOLD_GAP, 0)
        btn.gold:SetTexture(GOLD[1], GOLD[2], GOLD[3], GOLD[4])
        btn:SetScript("OnClick", function(self, button)
            if button == "RightButton" then
                OpenMenu(self, self.index)
            else
                Activate(self.index)
            end
        end)
        btn:SetScript("OnEnter", function(self)
            local r = P.Get(family, self.index)
            if r then
                ShowTip(self, frame, r.name or "")
            end
        end)
        btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
        buttons[i] = btn
        return btn
    end

    local add = MakeButton(frame, true)
    add:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT, -ADD_Y)
    add.tex:SetTexture(MEDIA .. "emplacement-plus")
    add.tex:SetTexCoord(0, 1, 0, 1)
    local plus = add:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    plus:SetPoint("CENTER", add, "CENTER", 0, 1)
    plus:SetText("+")
    plus:SetTextColor(1, 0.82, 0)
    add:SetScript("OnClick", function()
        local n = #P.List(family)
        C.EditPreset(string.format(ns.L.TB_NAME_DEFAULT, n + 1), "Interface\\Icons\\INV_Misc_Bag_08", function(nom, icone)
            local valeurs = opts.getValues and opts.getValues() or {}
            local _, reglage = P.Create(family, nom, icone, valeurs)
            col:Refresh()
            if opts.onActivate and reglage then opts.onActivate(reglage) end
        end)
    end)
    add:SetScript("OnEnter", function(self)
        ShowTip(self, frame, ns.L.TB_ADD)
    end)
    add:SetScript("OnLeave", function() GameTooltip:Hide() end)

    function col:Refresh()
        local list = P.List(family) or {}
        local active = P.ActiveIndex(family)
        local n = #list
        for i = 1, n do
            local btn = GetButton(i)
            btn.index = i
            btn:ClearAllPoints()
            btn:SetPoint("TOPLEFT", child, "TOPLEFT", LEFT, -((i - 1) * C.PITCH))
            btn.tex:SetTexture(list[i].icon)
            if i == active then btn.gold:Show() else btn.gold:Hide() end
            btn:Show()
        end
        for i = n + 1, #buttons do
            buttons[i]:Hide()
        end
        local h = n * C.PITCH
        if h < listH then h = listH end
        child:SetHeight(h)
        SetScroll(scroll:GetVerticalScroll())
    end

    col:Refresh()
    return col
end
