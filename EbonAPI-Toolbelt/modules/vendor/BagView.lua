local _, ns = ...

local B = {}

local R = ns.VendorRules

local ICON = 36
local GAP = 2
local STEP = ICON + GAP
local GRID_X = 6
local TITLE_H = 18
local TAB_W = 30
local TAB_H = 28
local TAB_ICON = 26
local TAB_STEP = 30
local TAB_X = 332
local TAB_Y = 6
local SCROLL_W = 318
local BAR_W = 3
local BAG_TEXTURE = "Interface\\Icons\\INV_Misc_Bag_10"
local NEUTRAL = "Interface\\Buttons\\WHITE8X8"
local BAG_TAB = "bag"
local MEDIA = "Interface\\AddOns\\EbonAPI-Toolbelt\\media\\"
local CELL = {
    empty = MEDIA .. "cellule-vide",
    sold = MEDIA .. "cellule-vendu",
    locked = MEDIA .. "cellule-verrou",
}

local EDGE = {
    bgFile = NEUTRAL,
    edgeFile = NEUTRAL,
    edgeSize = 1,
    insets = { left = 1, right = 1, top = 1, bottom = 1 },
}

local function typeName(classID)
    if GetItemClassInfo then
        local name = GetItemClassInfo(classID)
        if name then
            return name
        end
    end
    return ns.L["TB_C" .. classID] or tostring(classID)
end

local function itemTexture(itemID)
    local tex
    if GetItemIcon then
        tex = GetItemIcon(itemID)
    end
    if not tex and GetItemInfo then
        tex = select(10, GetItemInfo(itemID))
    end
    return tex
end

local function setGray(texture, gray)
    local ok = false
    if texture.SetDesaturated then
        ok = texture:SetDesaturated(gray and true or false)
    end
    if gray then
        texture:SetVertexColor(0.55, 0.55, 0.55)
    else
        texture:SetVertexColor(1, 1, 1)
    end
    return ok
end

local function setTabLook(button, active)
    if active then
        button:SetBackdropBorderColor(0.9, 0.75, 0.3, 1)
        button:SetBackdropColor(0, 0, 0, 0)
    else
        button:SetBackdropBorderColor(0.35, 0.35, 0.35, 1)
        button:SetBackdropColor(0, 0, 0, 0)
    end
end

function B.Create(parent, opts)
    opts = opts or {}
    local view = {}
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)
    view.frame = frame

    local current = BAG_TAB
    local lastBag, lastSettings
    local known = {}

    local function typeItems(classID, settings)
        local list = {}
        for itemID, on in pairs(settings.items or {}) do
            if on == true and R.Bucket(known[itemID]) == classID then
                table.insert(list, itemID)
            end
        end
        table.sort(list)
        return list
    end

    local icons = {}
    local titles = {}
    local tabs = {}

    local scroll = CreateFrame("ScrollFrame", nil, frame)
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    scroll:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    scroll:SetWidth(SCROLL_W)
    scroll:EnableMouseWheel(true)

    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(SCROLL_W, 1)
    scroll:SetScrollChild(content)

    local track = CreateFrame("Frame", nil, frame)
    track:SetPoint("TOPLEFT", frame, "TOPLEFT", SCROLL_W + 6, 0)
    track:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", SCROLL_W + 6, 0)
    track:SetWidth(BAR_W)
    local trackTex = track:CreateTexture(nil, "BACKGROUND")
    trackTex:SetAllPoints(track)
    trackTex:SetTexture(NEUTRAL)
    trackTex:SetVertexColor(0.04, 0.04, 0.04, 1)
    local thumb = track:CreateTexture(nil, "ARTWORK")
    thumb:SetTexture(NEUTRAL)
    thumb:SetVertexColor(0.54, 0.54, 0.54, 1)
    thumb:SetWidth(BAR_W)
    thumb:Hide()

    local function updateBar()
        local viewH = scroll:GetHeight() or 0
        local range = scroll:GetVerticalScrollRange() or 0
        local trackH = track:GetHeight() or 0
        if range <= 0 or viewH <= 0 or trackH <= 0 then
            thumb:Hide()
            return
        end
        local thumbH = math.max(16, trackH * viewH / (viewH + range))
        local pos = (scroll:GetVerticalScroll() or 0) / range
        thumb:SetHeight(thumbH)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOPLEFT", track, "TOPLEFT", 0, -pos * (trackH - thumbH))
        thumb:Show()
    end

    scroll:SetScript("OnVerticalScroll", function(self, offset)
        self:SetVerticalScroll(offset)
        updateBar()
    end)
    scroll:SetScript("OnScrollRangeChanged", function()
        updateBar()
    end)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local range = self:GetVerticalScrollRange() or 0
        local v = (self:GetVerticalScroll() or 0) - delta * STEP
        if v < 0 then
            v = 0
        elseif v > range then
            v = range
        end
        self:SetVerticalScroll(v)
        updateBar()
    end)

    local function setHeight(h)
        content:SetHeight(math.max(1, h))
        local range = scroll:GetVerticalScrollRange() or 0
        if (scroll:GetVerticalScroll() or 0) > range then
            scroll:SetVerticalScroll(range)
        end
        updateBar()
    end

    local function setScrollBottom(offset)
        scroll:ClearAllPoints()
        scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
        scroll:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, offset)
    end

    local clearButton = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
    clearButton:SetSize(90, 22)
    clearButton:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
    clearButton:SetText(ns.L.TB_CLEAR_TYPE)
    clearButton:Hide()
    clearButton:SetScript("OnClick", function()
        if type(current) == "number" and opts.clearType then
            opts.clearType(current, typeItems(current, lastSettings or {}))
        end
    end)

    local function getIcon(index)
        local b = icons[index]
        if b then
            return b
        end
        b = CreateFrame("Button", nil, content)
        b:SetSize(ICON, ICON)
        b.cell = b:CreateTexture(nil, "BACKGROUND")
        b.cell:SetAllPoints(b)
        b.cell:SetTexCoord(0, 0.53125, 0, 0.6875)
        b.tex = b:CreateTexture(nil, "ARTWORK")
        b.tex:SetPoint("TOPLEFT", b, "TOPLEFT", 1, -1)
        b.tex:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 1)
        b.border = CreateFrame("Frame", nil, b)
        b.border:SetAllPoints(b)
        b.border:SetBackdrop({ edgeFile = NEUTRAL, edgeSize = 1 })
        b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
        b.count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
        b:SetScript("OnClick", function(self)
            if self.itemID and not self.locked and opts.setItem then
                opts.setItem(self.itemID, not self.chosen)
            end
        end)
        b:SetScript("OnEnter", function(self)
            if self.itemID and GameTooltip then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetHyperlink("item:" .. self.itemID)
                GameTooltip:Show()
            end
        end)
        b:SetScript("OnLeave", function()
            if GameTooltip then
                GameTooltip:Hide()
            end
        end)
        icons[index] = b
        return b
    end

    local function getTitle(index)
        local t = titles[index]
        if not t then
            t = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            t:SetJustifyH("LEFT")
            titles[index] = t
        end
        return t
    end

    local function paintIcon(b, itemID, count, chosen, locked, quality)
        b.itemID = itemID
        b.chosen = chosen
        b.locked = locked
        local tex = itemTexture(itemID)
        b.tex:SetTexture(tex or NEUTRAL)
        if not tex then
            b.tex:SetVertexColor(0.2, 0.2, 0.2)
        else
            setGray(b.tex, locked or not chosen)
        end
        if locked then
            b.cell:SetTexture(CELL.locked)
        elseif chosen then
            b.cell:SetTexture(CELL.sold)
        else
            b.cell:SetTexture(CELL.empty)
        end
        if locked then
            b:SetAlpha(0.4)
            b.border:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)
        else
            b:SetAlpha(1)
            if chosen then
                if quality == 2 then
                    b.border:SetBackdropBorderColor(0.1, 1, 0.1, 1)
                else
                    b.border:SetBackdropBorderColor(1, 1, 1, 1)
                end
            else
                b.border:SetBackdropBorderColor(0.3, 0.3, 0.3, 1)
            end
        end
        b.count:SetText(count and count > 0 and tostring(count) or "")
        b:Show()
    end

    local function hideFrom(iconIndex, titleIndex)
        for i = iconIndex, #icons do
            icons[i]:Hide()
            icons[i].itemID = nil
        end
        for i = titleIndex, #titles do
            titles[i]:Hide()
        end
    end

    local function columns()
        local w = content:GetWidth()
        if not w or w < ICON then
            w = 320
        end
        return math.max(1, math.floor((w - GRID_X + GAP) / STEP))
    end

    local function aggregate(bag)
        local byItem = {}
        local order = {}
        for _, e in ipairs(bag or {}) do
            local id = e.itemID
            if id then
                known[id] = e.classID
                local a = byItem[id]
                if a then
                    a.count = a.count + (e.count or 0)
                else
                    a = { itemID = id, count = e.count or 0, quality = e.quality or 0, classID = e.classID }
                    byItem[id] = a
                    table.insert(order, a)
                end
            end
        end
        return byItem, order
    end

    local function drawBag(order, settings)
        local cols = columns()
        local iconIndex, titleIndex = 1, 1
        local y = 0
        for quality = 4, 0, -1 do
            local group = {}
            for _, a in ipairs(order) do
                if a.quality == quality then
                    table.insert(group, a)
                end
            end
            if #group > 0 then
                table.sort(group, function(x, z)
                    return x.itemID < z.itemID
                end)
                local t = getTitle(titleIndex)
                titleIndex = titleIndex + 1
                t:ClearAllPoints()
                t:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -y)
                t:SetText(ns.L["TB_Q" .. quality])
                local qr, qg, qb = 0.8, 0.8, 0.8
                if GetItemQualityColor then
                    qr, qg, qb = GetItemQualityColor(quality)
                end
                t:SetTextColor(qr, qg, qb)
                t:Show()
                y = y + TITLE_H
                for n, a in ipairs(group) do
                    local b = getIcon(iconIndex)
                    iconIndex = iconIndex + 1
                    local col = (n - 1) % cols
                    local row = math.floor((n - 1) / cols)
                    b:ClearAllPoints()
                    b:SetPoint("TOPLEFT", content, "TOPLEFT", GRID_X + col * STEP, -(y + row * STEP))
                    paintIcon(b, a.itemID, a.count, R.Chosen(a, { mode = "item", items = settings.items }), false, a.quality)
                end
                y = y + math.ceil(#group / cols) * (ICON + GAP) + 4
            end
        end
        hideFrom(iconIndex, titleIndex)
        clearButton:Hide()
        setScrollBottom(0)
        setHeight(y)
    end

    local function drawType(classID, byItem, settings)
        local cols = columns()
        local list = typeItems(classID, settings)
        local iconIndex = 1
        for n, itemID in ipairs(list) do
            local b = getIcon(iconIndex)
            iconIndex = iconIndex + 1
            local col = (n - 1) % cols
            local row = math.floor((n - 1) / cols)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", content, "TOPLEFT", GRID_X + col * STEP, -(row * STEP))
            local inBag = byItem[itemID]
            paintIcon(b, itemID, inBag and inBag.count or 0, true, inBag == nil, GetItemInfo and select(3, GetItemInfo(itemID)) or nil)
        end
        hideFrom(iconIndex, 1)
        clearButton:Show()
        setScrollBottom(26)
        setHeight(math.ceil(#list / cols) * STEP)
    end

    local function refreshTabs()
        for key, btn in pairs(tabs) do
            setTabLook(btn, key == current)
            if btn.icon then
                setGray(btn.icon, key ~= current)
            end
        end
    end

    local function makeTab(key, index)
        local btn = CreateFrame("Button", nil, frame)
        btn:SetSize(TAB_W, TAB_H)
        btn:SetPoint("TOPLEFT", frame, "TOPLEFT", TAB_X, -(TAB_Y + (index - 1) * TAB_STEP))
        btn:SetBackdrop(EDGE)
        if key == BAG_TAB then
            local tex = btn:CreateTexture(nil, "ARTWORK")
            tex:SetSize(TAB_ICON, TAB_ICON)
            tex:SetPoint("CENTER", btn, "CENTER", 0, 0)
            tex:SetTexture(BAG_TEXTURE)
            btn.icon = tex
        else
            local tex = btn:CreateTexture(nil, "ARTWORK")
            tex:SetSize(TAB_ICON, TAB_ICON)
            tex:SetPoint("CENTER", btn, "CENTER", 0, 0)
            tex:SetTexture(ns.PresetColumn.CLASS_ICON[key])
            btn.icon = tex
        end
        btn:SetScript("OnEnter", function(self)
            if GameTooltip and key ~= BAG_TAB then
                GameTooltip:SetOwner(self, "ANCHOR_LEFT")
                GameTooltip:SetText(typeName(key))
                GameTooltip:Show()
            end
        end)
        btn:SetScript("OnLeave", function()
            if GameTooltip then
                GameTooltip:Hide()
            end
        end)
        btn:SetScript("OnClick", function()
            if current ~= key then
                scroll:SetVerticalScroll(0)
            end
            current = key
            refreshTabs()
            if lastBag then
                view:Refresh(lastBag, lastSettings)
            end
        end)
        tabs[key] = btn
    end

    makeTab(BAG_TAB, 1)
    for i, classID in ipairs(R.ClassIds) do
        makeTab(classID, i + 1)
    end
    refreshTabs()

    function view:Refresh(bag, settings)
        lastBag = bag or {}
        lastSettings = settings or {}
        for classID, btn in pairs(tabs) do
            if btn.label then
                btn.label:SetText(typeName(classID))
            end
        end
        clearButton:SetText(ns.L.TB_CLEAR_TYPE)
        local byItem, order = aggregate(lastBag)
        if current == BAG_TAB then
            drawBag(order, lastSettings)
        else
            drawType(current, byItem, lastSettings)
        end
    end

    function view:Show()
        frame:Show()
    end

    function view:Hide()
        frame:Hide()
    end

    return view
end

ns.VendorBag = B
