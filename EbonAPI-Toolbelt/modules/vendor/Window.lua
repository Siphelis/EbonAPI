local _, ns = ...

local R, C, T = ns.VendorRules, ns.PresetColumn, ns.Table
local V = ns.Shell.New({
    family = "vendor",
    tool = "vendor",
    name = "EbonToolbeltVendorFrame",
    title = "TB_VENDOR_TITLE",
    icon = "Interface\\Icons\\INV_Misc_Coin_02",
})
ns.Vendor = V

local ICON_SIZE = 32
local ICON_SELL = "Interface\\Icons\\INV_Misc_Coin_01"
local ICON_REPAIR = "Interface\\Icons\\Trade_BlackSmithing"
local ICON_MERCHANT = "Interface\\Icons\\INV_Misc_Bag_10"
local TAB_KEYS = { "type", "item", "level" }
local COINS = { "Copper", "Silver", "Gold" }
local TAB_X, TAB_W, SWITCH_TEXT = 262, 56, 104
local lastSold = nil

local function Live()
    local db = ns.Db()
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

function V.Settings()
    local src = ns.Presets.Active("vendor") or Live()
    return {
        matrix = src.matrix or {},
        items = src.items or {},
        levels = src.levels or {},
    }
end

local function Save(key, value)
    if not ns.Presets.Write("vendor", key, value) then Live()[key] = value end
    V:Refresh()
    ns.SellSoon()
end

local function SetSell(on)
    ns.Db().vendorSell = on
    if on then
        EbonAPI.Actions.SetToolbeltAutomation({ sell = false })
        lastSold = nil
        ns.SellSoon()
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
    local _, count, copper = R.Compute(EbonAPI.Toolbelt.BagItems(), V.Settings())
    return count, copper
end

function V.SellNow()
    local bag = EbonAPI.Toolbelt.BagItems()
    SellIds((R.Compute(bag, V.Settings())), bag, true)
end

function V.AutoSell()
    if not ns.Db().vendorSell or not ns.Owned("vendor") then return end
    local bag = EbonAPI.Toolbelt.BagItems()
    local ids, count = R.Compute(bag, V.Settings())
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

local function Full(ids, first, last)
    local matrix = V.Settings().matrix
    for _, id in ipairs(ids) do
        for q = first, last do
            if not R.Has(matrix[id], q) then return false end
        end
    end
    return true
end

local function Flip(ids, first, last)
    local on = not Full(ids, first, last)
    local matrix = Copy(V.Settings().matrix)
    for _, id in ipairs(ids) do
        for q = first, last do
            matrix[id] = R.SetBit(matrix[id], q, on)
        end
    end
    Save("matrix", matrix)
end

local function ClickText(ids, first, last)
    return Full(ids, first, last) and ns.L.TB_SELL_NONE or ns.L.TB_SELL_ALL
end

local function IconButton(parent, texture, right, tipKey, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetPoint("TOPLEFT", parent, "TOPRIGHT", -right, -61)
    b:SetSize(ICON_SIZE, ICON_SIZE)
    local bg = b:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(b)
    bg:SetTexture("Interface\\Buttons\\UI-Quickslot2")
    local tex = b:CreateTexture(nil, "ARTWORK")
    tex:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -3)
    tex:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 3)
    tex:SetTexture(texture)
    tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(tex)
    hl:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    hl:SetBlendMode("ADD")
    local n = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    n:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -1, 2)
    b.count = n
    b:SetScript("OnClick", onClick)
    C.Tip(b, function() return ns.L[tipKey] end, "ANCHOR_RIGHT")
    return b
end

function V.values()
    local s = V.Settings()
    return { matrix = Copy(s.matrix), items = Copy(s.items), levels = Copy(s.levels) }
end

local function AddCoins(f)
    f.coins = {}
    local previous
    for i, name in ipairs(COINS) do
        local icon = f:CreateTexture(nil, "ARTWORK")
        icon:SetSize(16, 16)
        icon:SetTexture("Interface\\MoneyFrame\\UI-" .. name .. "Icon")
        if previous then icon:SetPoint("RIGHT", previous, "LEFT", -8, 0) end
        local text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        text:SetPoint("RIGHT", icon, "LEFT", -3, 0)
        previous = text
        f.coins[i] = { icon = icon, text = text }
    end
end

local function SetCoins(f, copper)
    for i, coin in ipairs(f.coins) do
        local unit = 100 ^ (i - 1)
        local amount = math.floor(copper / unit)
        coin.text:SetText(tostring(i == #COINS and amount or amount % 100))
        if i == 1 or copper >= unit then
            coin.icon:Show()
            coin.text:Show()
        else
            coin.icon:Hide()
            coin.text:Hide()
        end
    end
end

local function EditField(field, change)
    local value = Copy(V.Settings()[field])
    change(value)
    Save(field, value)
end

local VIEWS = {
    item = function(area)
        return ns.VendorBag.Create(area, {
            setItem = function(itemID, on)
                EditField("items", function(items) items[itemID] = on or nil end)
            end,
            clearType = function(itemIDs)
                EditField("items", function(items)
                    for _, itemID in ipairs(itemIDs) do items[itemID] = nil end
                end)
            end,
        })
    end,
    level = function(area)
        return ns.VendorLevel.Create(area, {
            setLevel = function(key, n)
                EditField("levels", function(levels) levels[key] = n > 0 and n or nil end)
            end,
        })
    end,
}

function V.build(f)
    f.sell = C.Switch(f, ns.L.TB_SW_SELL, nil, function(on)
        SetSell(on)
        V:Refresh()
    end)
    f.repair = C.Switch(f, ns.L.TB_SW_REPAIR, f.sell, function(on)
        EbonAPI.Actions.SetToolbeltAutomation({ repair = on })
        V:Refresh()
    end)

    f.tabs = {}
    for i, key in ipairs(TAB_KEYS) do
        local tab = C.Tab(f, TAB_W, 22, function()
            ns.Db().vendorTab = key
            V:Refresh()
        end)
        if i > 1 then tab:SetPoint("LEFT", f.tabs[TAB_KEYS[i - 1]], "RIGHT", 2, 0) end
        tab.label = tab:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        tab.label:SetPoint("CENTER", tab, "CENTER", 0, 0)
        tab.label:SetText(ns.L["TB_TAB_" .. string.upper(key)])
        C.Fit(tab.label, TAB_W - 4)
        f.tabs[key] = tab
    end

    f.area = CreateFrame("Frame", nil, f)
    f.views = {}
    f.table = T.Create(f, {
        ids = R.ClassIds, rowY = 147, rowH = 28, icon = 24, headY = 119, headH = 26, cellH = 22, check = 18,
        rowTip = function(id) return ClickText({ id }, 0, 4) end,
        onRow = function(id) Flip({ id }, 0, 4) end,
        headTip = function(q) return ClickText(R.ClassIds, q, q) end,
        onHead = function(q) Flip(R.ClassIds, q, q) end,
        onCell = function(id, q) Flip({ id }, q, q) end,
    })

    f.sellNow = IconButton(f, ICON_SELL, 134, "TB_TIP_SELL", V.SellNow)
    f.repairNow = IconButton(f, ICON_REPAIR, 96, "TB_TIP_REPAIR", function()
        EbonAPI.Actions.RepairToolbelt()
    end)
    IconButton(f, ICON_MERCHANT, 58, "TB_TIP_MERCHANT", function()
        EbonAPI.Actions.OpenToolbeltMerchant()
    end)
    AddCoins(f)

    local soon = CreateFrame("Frame")
    soon:Hide()
    soon:SetScript("OnUpdate", function(self)
        self:Hide()
        V:Refresh()
    end)
    f:SetScript("OnEvent", function() soon:Show() end)
    f:HookScript("OnShow", function(self) self:RegisterEvent("BAG_UPDATE") end)
    f:HookScript("OnHide", function(self)
        self:UnregisterEvent("BAG_UPDATE")
        soon:Hide()
    end)
end

function V.layout(f, shift)
    local wide = shift == 0 and f.sell.label:GetStringWidth() + f.repair.label:GetStringWidth() <= SWITCH_TEXT
    local first = f.tabs[TAB_KEYS[1]]
    first:ClearAllPoints()
    f.coins[1].icon:ClearAllPoints()
    f.area:ClearAllPoints()
    if wide then
        first:SetPoint("TOPLEFT", f, "TOPLEFT", TAB_X, -31)
        f.coins[1].icon:SetPoint("RIGHT", f, "TOPRIGHT", -138, -77)
        f.area:SetPoint("TOPLEFT", f, "TOPLEFT", 78, -98)
        f.area:SetSize(352, 277)
    else
        first:SetPoint("TOPLEFT", f, "TOPLEFT", 64, -66)
        f.coins[1].icon:SetPoint("RIGHT", f, "TOPRIGHT", -26, -106)
        f.area:SetPoint("TOPLEFT", f, "TOPLEFT", 78, -115)
        f.area:SetSize(352 + shift, 270)
    end
end

function V.refresh(f)
    local s = V.Settings()
    local bag = EbonAPI.Toolbelt.BagItems()
    local _, count, copper = R.Compute(bag, s)
    local auto = EbonAPI.Toolbelt.GetAutomation()
    local durability = EbonAPI.Toolbelt.Durability()
    local current = ns.Db().vendorTab or "type"

    f.sell:SetChecked(ns.Db().vendorSell)
    f.repair:SetChecked(auto and auto.repair)
    f.sellNow.count:SetText(tostring(count))
    f.repairNow.count:SetText(durability and tostring(math.floor(durability + 0.5)) or "")
    SetCoins(f, copper)

    for key, tab in pairs(f.tabs) do
        local shade = key == current and 1 or 0.6
        C.TabLook(tab, key == current)
        tab.label:SetTextColor(shade, shade, shade)
    end
    for key, view in pairs(f.views) do
        if key ~= current then view.frame:Hide() end
    end

    if current == "type" then
        f.table.frame:Show()
        for _, id in ipairs(R.ClassIds) do
            f.table:SetRow(id, (s.matrix[id] or 0) > 0)
            for q = 0, 4 do
                f.table:SetCell(id, q, R.Has(s.matrix[id], q) and T.LOOT or T.LEAVE)
            end
        end
        return
    end
    f.table.frame:Hide()
    f.views[current] = f.views[current] or VIEWS[current](f.area)
    f.views[current].frame:Show()
    f.views[current]:Refresh(bag, s)
end
