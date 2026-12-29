local _, ns = ...

local C = {}
ns.PresetColumn = C

local WIDTH, HEIGHT, LIST_H = 48, 284, 196
local COLUMN_X, LIST_Y, ADD_Y = 12, 8, 244
local ICON, PITCH, LEFT = 36, 40, 6
local GOLD_W, GOLD_GAP = 3, 2
local QUICKSLOT = "Interface\\Buttons\\UI-Quickslot2"
local SWITCH = "Interface\\AddOns\\EbonAPI-Toolbelt\\media\\switch-petit-"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local CONFIRM = "EBONAPI_TOOLBELT_PRESET_CONFIRM"
local counter = 0

C.FLAT = { bgFile = WHITE, edgeFile = WHITE, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } }

function C.Tip(owner, read, anchor, place, gap)
    EbonAPI.Tip.bind(owner, {
        anchor = anchor,
        gap = gap,
        key = function(self)
            local title, _, clicks, action, detail = read(self)
            return title and title .. (clicks or "") .. (action or "") .. (detail or "")
        end,
        fill = function(self, tip)
            local title, color, clicks, action, detail = read(self)
            if place then place(tip) end
            if color then
                tip:SetText(title, color.r, color.g, color.b)
            else
                tip:SetText(title)
            end
            if action then tip:AddLine(action, 1, 0.82, 0) end
            if detail then tip:AddLine(detail, 1, 1, 1, true) end
            for line in string.gmatch(clicks or "", "[^\n]+") do
                tip:AddLine(line, 0.1, 1, 0.1)
            end
        end,
    })
end

function C.Fit(label, width)
    local over = label:GetStringWidth() / width
    if over > 1 then
        local font, size, flags = label:GetFont()
        label:SetFont(font, size / over, flags)
    end
end

function C.Switch(parent, text, after, onClick)
    local c = CreateFrame("CheckButton", nil, parent)
    c:SetSize(34, 16)
    if after then
        c:SetPoint("LEFT", after.label, "RIGHT", 12, 0)
    else
        c:SetPoint("TOPLEFT", parent, "TOPLEFT", 68, -34)
    end
    local tex = c:CreateTexture(nil, "ARTWORK")
    local mark = c:CreateTexture(nil, "OVERLAY")
    mark:SetPoint("RIGHT", c, "RIGHT", 4, 0)
    mark:SetSize(24, 24)
    mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    c.label = c:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    c.label:SetPoint("LEFT", c, "RIGHT", 4, 0)
    c.label:SetText(text)
    local function Paint(on)
        tex:ClearAllPoints()
        if EbonAPI.Bricks.gameArt("art.game") then
            tex:SetAllPoints(mark)
            tex:SetTexCoord(0, 1, 0, 1)
            tex:SetTexture("Interface\\Buttons\\UI-CheckBox-Up")
            if on then mark:Show() else mark:Hide() end
        else
            tex:SetAllPoints(c)
            tex:SetTexCoord(0, 0.53125, 0, 1)
            tex:SetTexture(SWITCH .. (on and "on" or "off"))
            mark:Hide()
        end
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
        onClick(v)
    end)
    return c
end

function C.TabLook(button, active)
    if active then
        button:SetBackdropBorderColor(0.9, 0.75, 0.3, 1)
    else
        button:SetBackdropBorderColor(0.35, 0.35, 0.35, 1)
    end
end

function C.Tab(parent, w, h, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    b:SetBackdrop(C.FLAT)
    b:SetBackdropColor(0, 0, 0, 0)
    b:SetScript("OnClick", onClick)
    return b
end

StaticPopupDialogs[CONFIRM] = {
    text = "%s",
    button1 = OKAY,
    button2 = CANCEL,
    timeout = 0,
    whileDead = 1,
    hideOnEscape = 1,
    OnAccept = function(self)
        self.data()
    end,
}

function C.Confirm(text, onAccept)
    StaticPopup_Show(CONFIRM, text, nil, onAccept)
end

local function EditPreset(name, icon, onAccept)
    EbonAPI.IconPicker.Open({
        name = name,
        current = icon,
        title = ns.L.TB_EDIT_TITLE,
        onAccept = onAccept,
    })
end

function C.Create(parent, y, opts)
    counter = counter + 1
    local family = opts.family
    local P = ns.Presets
    local col = {}

    local frame = CreateFrame("Frame", nil, parent)
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetPoint("TOPLEFT", parent, "TOPLEFT", COLUMN_X, y)

    local scroll = CreateFrame("ScrollFrame", nil, frame)
    scroll:SetSize(WIDTH - 2, LIST_H)
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -LIST_Y)
    scroll:EnableMouseWheel(true)
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(WIDTH - 2, LIST_H)
    scroll:SetScrollChild(child)

    local buttons = {}
    local menu = CreateFrame("Frame", "EbonAPIToolbeltPresetMenu" .. counter, frame, "UIDropDownMenuTemplate")

    local function SetScroll(v)
        scroll:SetVerticalScroll(math.max(0, math.min(v, child:GetHeight() - LIST_H)))
    end

    scroll:SetScript("OnMouseWheel", function(_, delta)
        SetScroll(scroll:GetVerticalScroll() - delta * PITCH)
    end)

    local function Use(reglage)
        if reglage and opts.activate then opts.activate(reglage) end
        opts.refresh()
    end

    local function Edit(i)
        local r = P.Get(family, i)
        if not r then return end
        EditPreset(r.name or "", r.icon, function(nom, icone)
            P.Rename(family, i, nom)
            P.SetIcon(family, i, icone)
            opts.refresh()
        end)
    end

    local function Delete(i)
        local r = P.Get(family, i)
        C.Confirm(string.format(ns.L.TB_DELETE_ASK, r and r.name or ""), function()
            P.Delete(family, i)
            opts.refresh()
        end)
    end

    local function OpenMenu(i)
        EasyMenu({
            { text = ns.L.TB_EDIT, notCheckable = 1, func = function() Edit(i) end },
            { text = ns.L.TB_DELETE, notCheckable = 1, func = function() Delete(i) end },
        }, menu, "cursor", 0, 0, "MENU")
    end

    local function MakeButton(host, read)
        local btn = CreateFrame("Button", nil, host)
        btn:SetSize(ICON, ICON)
        local back = btn:CreateTexture(nil, "BACKGROUND")
        back:SetAllPoints(btn)
        back:SetTexture(QUICKSLOT)
        C.Tip(btn, read, "ANCHOR_NONE", function(tip)
            tip:SetPoint("TOPLEFT", parent, "BOTTOMLEFT", 0, -2)
        end)
        return btn
    end

    local function GetButton(i)
        local btn = buttons[i]
        if btn then return btn end
        btn = MakeButton(child, function()
            local r = P.Get(family, i)
            return r and r.name
        end)
        btn:SetPoint("TOPLEFT", child, "TOPLEFT", LEFT, -((i - 1) * PITCH))
        btn.tex = btn:CreateTexture(nil, "ARTWORK")
        btn.tex:SetPoint("TOPLEFT", btn, "TOPLEFT", 3, -3)
        btn.tex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -3, 3)
        btn.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        btn.gold = btn:CreateTexture(nil, "OVERLAY")
        btn.gold:SetWidth(GOLD_W)
        btn.gold:SetPoint("TOPRIGHT", btn, "TOPLEFT", -GOLD_GAP, 0)
        btn.gold:SetPoint("BOTTOMRIGHT", btn, "BOTTOMLEFT", -GOLD_GAP, 0)
        btn.gold:SetTexture(1, 0.82, 0, 1)
        btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        btn:SetScript("OnClick", function(_, button)
            if button == "RightButton" then
                OpenMenu(i)
            else
                Use(P.Activate(family, i))
            end
        end)
        buttons[i] = btn
        return btn
    end

    local add = MakeButton(frame, function() return ns.L.TB_ADD end)
    add:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT, -ADD_Y)
    local plus = add:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    plus:SetPoint("CENTER", add, "CENTER", 0, 1)
    plus:SetText("+")
    plus:SetTextColor(1, 0.82, 0)
    add:SetScript("OnClick", function()
        EditPreset(string.format(ns.L.TB_NAME_DEFAULT, #P.List(family) + 1), "Interface\\Icons\\INV_Misc_Bag_08", function(nom, icone)
            local _, reglage = P.Create(family, nom, icone, opts.values())
            Use(reglage)
        end)
    end)

    function col:Refresh()
        local list = P.List(family)
        local active = P.ActiveIndex(family)
        for i = 1, #list do
            local btn = GetButton(i)
            btn.tex:SetTexture(list[i].icon)
            if i == active then btn.gold:Show() else btn.gold:Hide() end
            btn:Show()
        end
        for i = #list + 1, #buttons do
            buttons[i]:Hide()
        end
        child:SetHeight(math.max(#list * PITCH, LIST_H))
        SetScroll(scroll:GetVerticalScroll())
    end

    return col
end
