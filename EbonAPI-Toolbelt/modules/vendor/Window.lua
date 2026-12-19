local _, ns = ...

local V = {}
ns.Vendor = V

local FRAME_NAME = "EbonToolbeltVendorFrame"
local WIDTH, HEIGHT = 460, 400
local COL_W, ROW_H, LABEL_W = 56, 28, 176
local ICON_SIZE = 32
local ICON_SELL = "Interface\\Icons\\INV_Misc_Coin_01"
local ICON_REPAIR = "Interface\\Icons\\Trade_BlackSmithing"
local ICON_MERCHANT = "Interface\\Icons\\INV_Misc_Bag_10"
local TAB_KEYS = { "type", "item", "level" }
local TAB_W, TAB_H, TAB_X, TAB_Y = 56, 22, 248, -31
local frame
local view
local levelView
local subscribed = false
local pending = false
local lastSold = nil

local function Say(text)
    DEFAULT_CHAT_FRAME:AddMessage(text)
end

local function Db()
    EbonAPIToolbeltCharDB = EbonAPIToolbeltCharDB or {}
    return EbonAPIToolbeltCharDB
end

local function Live()
    local db = Db()
    if not db.vendorLive then db.vendorLive = {} end
    return db.vendorLive
end

local function Copy(t)
    local c = {}
    if t then
        for k, v in pairs(t) do c[k] = v end
    end
    return c
end

local ClassName = EbonAPI.Toolbelt.ClassName

function V.Settings()
    local P = ns.Presets
    local active = P and P.Active and P.Active("vendor")
    local src = active or Live()
    return {
        matrix = src.matrix or {},
        items = src.items or {},
        levels = src.levels or {},
    }
end

function V.Save(key, value)
    local P = ns.Presets
    if P and P.Active and P.Active("vendor") then
        P.Write("vendor", key, value)
    else
        Live()[key] = value
    end
    V.Refresh()
    ns.SellSoon()
end

function V.SetSell(on)
    Db().vendorSell = on
    if on and EbonAPI and EbonAPI.Actions and EbonAPI.Actions.SetToolbeltAutomation then
        EbonAPI.Actions.SetToolbeltAutomation({ sell = false })
    end
    if on then
        lastSold = nil
        ns.SellSoon()
    end
end

function V.SetRepair(on)
    if EbonAPI and EbonAPI.Actions and EbonAPI.Actions.SetToolbeltAutomation then
        EbonAPI.Actions.SetToolbeltAutomation({ repair = on })
    end
end

local function SellIds(ids, bag, allowOpen)
    local byHand = {}
    for _, it in ipairs(bag) do
        byHand[it.itemID] = it.quality >= 4 or it.quest
    end
    local manual, other = {}, {}
    for _, id in ipairs(ids) do
        local t = byHand[id] and manual or other
        t[#t + 1] = id
    end
    if #manual > 0 and (allowOpen or (MerchantFrame and MerchantFrame:IsShown())) then
        EbonAPI.Toolbelt.SellAtMerchant(manual)
    end
    if #other > 0 then EbonAPI.Actions.SellToolbeltList(other) end
end

function V.Preview()
    local _, count, copper = ns.VendorRules.Compute(EbonAPI.Toolbelt.BagItems(), V.Settings())
    return count, copper
end

function V.SellNow()
    local bag = EbonAPI.Toolbelt.BagItems()
    SellIds((ns.VendorRules.Compute(bag, V.Settings())), bag, true)
end

function V.AutoSell()
    if not Db().vendorSell or not ns.Owned("vendor") then return end
    local bag = EbonAPI.Toolbelt.BagItems()
    local ids, count = ns.VendorRules.Compute(bag, V.Settings())
    if #ids == 0 then
        lastSold = nil
        return
    end
    local open = MerchantFrame and MerchantFrame:IsShown() and "o" or "c"
    local signature = table.concat(ids, ",") .. ":" .. count .. ":" .. open
    if signature == lastSold then return end
    lastSold = signature
    SellIds(ids, bag, false)
end

local function SetMatrixBit(classID, q, on)
    local R = ns.VendorRules
    local s = V.Settings()
    local m = Copy(s.matrix)
    m[classID] = R.SetBit(m[classID] or 0, q, on)
    V.Save("matrix", m)
end

local function ToggleColumn(q)
    local R = ns.VendorRules
    local s = V.Settings()
    local all = true
    for _, id in ipairs(R.ClassIds) do
        if not R.Has(s.matrix[id], q) then all = false break end
    end
    local m = Copy(s.matrix)
    for _, id in ipairs(R.ClassIds) do
        m[id] = R.SetBit(m[id] or 0, q, not all)
    end
    V.Save("matrix", m)
end

local function Tip(b, key)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(ns.L[key])
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function IconButton(parent, texture, tipKey, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(ICON_SIZE, ICON_SIZE)
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(b)
    bg:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    local tex = b:CreateTexture(nil, "ARTWORK")
    tex:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -3)
    tex:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 3)
    tex:SetTexture(texture)
    tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    b.icon = tex
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(tex)
    hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    hl:SetBlendMode("ADD")
    local n = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    n:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 2)
    b.count = n
    b:SetScript("OnClick", onClick)
    Tip(b, tipKey)
    return b
end

local function Cell(parent, x, y, onClick)
    local b = CreateFrame("CheckButton", nil, parent)
    b:SetSize(34, 22)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    local mark = b:CreateTexture(nil, "ARTWORK")
    mark:SetSize(18, 18)
    mark:SetPoint("CENTER", b, "CENTER", 0, 0)
    mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    local function Paint(on)
        ns.PresetColumn.PaintCell(b, on and "keep" or "none")
        if on then mark:Show() else mark:Hide() end
    end
    local setChecked = b.SetChecked
    b.SetChecked = function(self, v)
        setChecked(self, v)
        Paint(v and true or false)
    end
    Paint(false)
    b:SetScript("OnClick", function(self)
        local v = self:GetChecked() and true or false
        Paint(v)
        onClick(v)
    end)
    return b
end

local function BuildTable(parent)
    local R = ns.VendorRules
    local C = ns.PresetColumn
    local t = CreateFrame("Frame", nil, parent)
    t:SetAllPoints(parent)
    t.head = {}
    t.cells = {}
    t.rows = {}
    t.icons = {}
    for q = 0, 4 do
        local x = LABEL_W + q * COL_W
        C.QualityHeader(t, q, x, -104)
        t.head[q] = C.Check(t, x + 5, -120, function()
            ToggleColumn(q)
        end)
    end
    for i, id in ipairs(R.ClassIds) do
        local y = -147 - (i - 1) * ROW_H
        t.icons[id], t.rows[id] = C.TypeRow(t, id, y, ROW_H, 24, ClassName(id))
        t.cells[id] = {}
        for q = 0, 4 do
            t.cells[id][q] = Cell(t, LABEL_W + q * COL_W, y - 3, function(on)
                SetMatrixBit(id, q, on)
            end)
        end
    end
    return t
end

local function Values()
    local s = V.Settings()
    return { matrix = Copy(s.matrix), items = Copy(s.items), levels = Copy(s.levels) }
end

local function Build()
    local C = ns.PresetColumn
    local f = C.Window(FRAME_NAME, WIDTH, HEIGHT, ns.L.TB_VENDOR_TITLE, "Interface\\Icons\\INV_Misc_Coin_02")
    f.col = C.Create(f, { family = "vendor", getValues = Values, onActivate = V.Refresh })
    C.Place(f.col, f)

    f.swSell = C.Switch(f, 68, -34, function(on)
        V.SetSell(on)
        V.Refresh()
    end)
    C.SwitchLabel(f.swSell, ns.L.TB_SW_SELL)
    f.swRepair = C.Switch(f, 157, -34, function(on)
        V.SetRepair(on)
        V.Refresh()
    end)
    C.SwitchLabel(f.swRepair, ns.L.TB_SW_REPAIR, f.swSell)
    f.tabs = {}
    for i, key in ipairs(TAB_KEYS) do
        local b = C.Tab(f, TAB_W, TAB_H, TAB_X + (i - 1) * (TAB_W + 2), TAB_Y)
        local t = b:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        t:SetPoint("CENTER", b, "CENTER", 0, 0)
        t:SetText(ns.L["TB_TAB_" .. string.upper(key)])
        b.label = t
        b:SetScript("OnClick", function()
            Db().vendorTab = key
            V.Refresh()
        end)
        f.tabs[key] = b
    end

    local area = CreateFrame("Frame", nil, f)
    area:SetPoint("TOPLEFT", f, "TOPLEFT", 78, -98)
    area:SetSize(352, 277)
    f.area = area
    f.tbl = BuildTable(f)

    f.merchant = IconButton(f, ICON_MERCHANT, "TB_TIP_MERCHANT", function()
        EbonAPI.Actions.OpenToolbeltMerchant()
    end)
    f.merchant:SetPoint("TOPLEFT", f, "TOPLEFT", 402, -61)
    f.repair = IconButton(f, ICON_REPAIR, "TB_TIP_REPAIR", function()
        EbonAPI.Actions.RepairToolbelt()
    end)
    f.repair:SetPoint("TOPLEFT", f, "TOPLEFT", 364, -61)
    f.sell = IconButton(f, ICON_SELL, "TB_TIP_SELL", V.SellNow)
    f.sell:SetPoint("TOPLEFT", f, "TOPLEFT", 326, -61)

    f.coin = {}
    local anchor = nil
    for _, k in ipairs({ "copper", "silver", "gold" }) do
        local icon = f:CreateTexture(nil, "ARTWORK")
        icon:SetSize(16, 16)
        icon:SetTexture("Interface\\MoneyFrame\\UI-" .. (k == "copper" and "Copper" or k == "silver" and "Silver" or "Gold") .. "Icon")
        local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        fs:SetJustifyH("RIGHT")
        if anchor then
            icon:SetPoint("RIGHT", anchor, "LEFT", -8, 0)
        else
            icon:SetPoint("RIGHT", f, "TOPLEFT", 322, -77)
        end
        fs:SetPoint("RIGHT", icon, "LEFT", -3, 0)
        anchor = fs
        f.coin[k] = { icon = icon, text = fs }
    end

    local soon = CreateFrame("Frame")
    soon:Hide()
    soon:SetScript("OnUpdate", function(self)
        self:Hide()
        V.Refresh()
    end)
    f.soon = soon

    f:SetScript("OnEvent", function()
        if f:IsShown() then soon:Show() end
    end)
    f:SetScript("OnShow", function(self)
        self:RegisterEvent("BAG_UPDATE")
    end)
    f:SetScript("OnHide", function(self)
        self:UnregisterEvent("BAG_UPDATE")
        soon:Hide()
    end)

    return f
end

local function EnsureView()
    if view then return view end
    view = ns.VendorBag.Create(frame.area, {
        setItem = function(itemID, on)
            local items = Copy(V.Settings().items)
            items[itemID] = on and true or nil
            V.Save("items", items)
        end,
        clearType = function(_, itemIDs)
            local items = Copy(V.Settings().items)
            for _, itemID in ipairs(itemIDs) do
                items[itemID] = nil
            end
            V.Save("items", items)
        end,
    })
    return view
end

local function EnsureLevel()
    if levelView then return levelView end
    levelView = ns.VendorLevel.Create(frame.area, {
        setLevel = function(key, n)
            local levels = Copy(V.Settings().levels)
            levels[key] = n > 0 and n or nil
            V.Save("levels", levels)
        end,
    })
    return levelView
end

function V.Refresh()
    if not frame or not frame:IsShown() then return end
    local R = ns.VendorRules
    local s = V.Settings()
    local bag = EbonAPI.Toolbelt.BagItems()
    local _, count, copper = R.Compute(bag, s)

    local auto = EbonAPI.Toolbelt.GetAutomation()
    frame.swSell:SetChecked(Db().vendorSell and true or false)
    frame.swRepair:SetChecked(auto and auto.repair and true or false)
    local tab = Db().vendorTab
    if tab ~= "item" and tab ~= "level" then tab = "type" end
    for key, b in pairs(frame.tabs) do
        ns.PresetColumn.TabLook(b, key == tab)
        if key == tab then b.label:SetTextColor(1, 1, 1) else b.label:SetTextColor(0.6, 0.6, 0.6) end
    end

    local total = copper or 0
    local parts = { gold = math.floor(total / 10000), silver = math.floor(total / 100) % 100, copper = total % 100 }
    for k, c in pairs(frame.coin) do
        c.text:SetText(tostring(parts[k]))
        local show = k == "copper" or (k == "silver" and total >= 100) or (k == "gold" and total >= 10000)
        if show then c.icon:Show() c.text:Show() else c.icon:Hide() c.text:Hide() end
    end
    frame.sell.count:SetText(tostring(count or 0))
    local pct = EbonAPI.Toolbelt.Durability()
    frame.repair.count:SetText(pct and tostring(math.floor(pct + 0.5)) or "")

    if tab ~= "item" and view then view:Hide() end
    if tab ~= "level" and levelView then levelView:Hide() end
    if tab ~= "type" then frame.tbl:Hide() end
    if tab == "item" then
        local v = EnsureView()
        v:Show()
        v:Refresh(bag, s)
    elseif tab == "level" then
        local v = EnsureLevel()
        v:Show()
        v:Refresh(s)
    else
        frame.tbl:Show()
        for q = 0, 4 do
            local all = true
            for _, id in ipairs(R.ClassIds) do
                local on = R.Has(s.matrix[id], q)
                frame.tbl.cells[id][q]:SetChecked(on)
                if not on then all = false end
            end
            frame.tbl.head[q]:SetChecked(all)
        end
        for _, id in ipairs(R.ClassIds) do
            local any = false
            for q = 0, 4 do
                if R.Has(s.matrix[id], q) then any = true end
            end
            local icon = frame.tbl.icons[id]
            if icon.SetDesaturated then icon:SetDesaturated(not any) end
        end
    end
    frame.col:Refresh()
end

local function Show()
    if not frame then frame = Build() end
    ns.PresetColumn.Show(frame)
    V.Refresh()
end

local function Decide(owned)
    if owned == true then
        Show()
    elseif owned == false then
        Say(ns.L.TB_ERR_NOT_OWNED)
    end
end

function V.Open()
    if not ns.Present() then
        Say(ns.L.TB_ERR_NO_PE)
        return
    end
    local owned = EbonAPI.Toolbelt.Owned("vendor")
    if owned == nil then
        if not subscribed then
            subscribed = true
            EbonAPI.Decoders.subscribe(1270, function()
                local o = EbonAPI.Toolbelt.Owned("vendor")
                if pending and o ~= nil then
                    pending = false
                    Decide(o)
                elseif frame and frame:IsShown() then
                    V.Refresh()
                end
            end)
        end
        pending = true
        EbonAPI.Actions.RequestToolbeltState()
        Say(ns.L.TB_PENDING)
        return
    end
    Decide(owned)
end

function V.Close()
    if frame then HideUIPanel(frame) end
end

function V.IsShown()
    return frame ~= nil and frame:IsShown() and true or false
end
