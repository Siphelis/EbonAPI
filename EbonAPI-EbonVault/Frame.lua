local _, ns = ...

local api = ns.api
local L = ns.L

local Frame = {}
ns.Frame = Frame

local floor, max = math.floor, math.max
local format, concat = string.format, table.concat

local TITLES = {
    inventory = "EV_TITLE_INVENTORY",
    bank = "EV_TITLE_BANK",
}

local LAYOUT_KEYS = {
    columns = true,
    spacing = true,
    reverseSlots = true,
    bagBreak = true,
    hiddenBags = true,
    showKeyring = true,
    byFamily = true,
}

local CELL_KEYS = {
    qualityBorder = true,
    questBorder = true,
    emptyTexture = true,
    colorSlots = true,
    ammoColor = true,
    tradeColor = true,
    shardColor = true,
    keyringColor = true,
    borderAlpha = true,
}

local ICONS = {
    inventory = "Interface\\Buttons\\Button-Backpack-Up",
    bank = "Interface\\Icons\\INV_Misc_Bag_09",
}

local F = {}
local searchText = ""
local openFrames = 0
local sigParts = {}

local REGROUP_DELAY = 0.05

local function setShown(frame, show)
    if show then frame:Show() else frame:Hide() end
end

local sizeOf = ns.SizeOf
local Grid, Column = ns.Grid, ns.Column
local applyLook = Grid.Look

local function familyColor(bag, family)
    if not ns.Get("global", "colorSlots") then return nil end
    local key
    if bag == -2 or family == 256 then
        key = "keyringColor"
    elseif family == 1 or family == 2 then
        key = "ammoColor"
    elseif family == 4 then
        key = "shardColor"
    elseif family and family > 0 then
        key = "tradeColor"
    end
    local color = key and ns.Get("global", key)
    if color then return color[1], color[2], color[3] end
    return nil
end

local function matches(f, link)
    return (searchText == "" or ns.Search.Matches(link, searchText)) and ns.Filters.Matches(f, link)
end

local function filtering(f)
    return searchText ~= "" or ns.Filters.Active(f)
end

local function bagHasMatch(f, bag)
    for slot = 1, GetContainerNumSlots(bag) or 0 do
        if matches(f, GetContainerItemLink(bag, slot)) then return true end
    end
    return false
end

local function markBags(f)
    Column.Light(f, filtering(f) and f.bagHasMatch or nil)
end

local function updateCell(cell, f)
    local bag, slot = cell.bag, cell.slot
    if not bag or not slot then return end
    local texture, count, locked, quality, link = ns.Bags.Info(bag, slot)
    if texture then
        cell:SetItem(texture, count, locked, ns.Get("global", "qualityBorder") and quality or nil, link)
    else
        cell:SetEmpty(ns.Get("global", "emptyTexture"))
    end
    if GetContainerItemQuestInfo and ns.Get("global", "questBorder") then
        local isQuest, questId, isActive = GetContainerItemQuestInfo(bag, slot)
        cell:SetQuest(isQuest and true or false, questId and not isActive and true or false)
    else
        cell:SetQuest(false, false)
    end
    cell:UpdateCooldown()
    cell:SetSearchMatch(matches(f, cell.link))
    ns.Marks.Paint(cell)
    ns.Marks.ItemLevel(cell, texture and link or nil, f and f.id == "bank" and "bank" or "bags")
end

local function updateFree(f)
    local free, total = 0, 0
    local bags = ns.Bags.For(f.id)
    for i = 1, #bags do
        local bag = bags[i]
        total = total + (f.size[bag] or 0)
        free = free + (f.free[bag] or 0)
    end
    local shown = format(L.EV_FREE_SLOTS, free, total)
    f.freeStr = shown
    f.freeText.text:SetText(shown)
end

local function readBag(f, bag)
    f.size[bag] = GetContainerNumSlots(bag) or 0
    local free, family = GetContainerNumFreeSlots(bag)
    f.free[bag] = free or 0
    f.family[bag] = family or 0
end

local function updateMoney(f)
    if f.moneyText:IsShown() then
        f.moneyStr = GetCoinTextureString(GetMoney())
        f.moneyText.text:SetText(f.moneyStr)
    end
end

local function pickMoney(self)
    if GetCursorMoney() > 0 then
        DropCursorMoney()
    elseif self.hasPickup == 1 then
        CoinPickupFrame:Hide()
    else
        OpenCoinPickupFrame(COPPER_PER_GOLD, GetMoney(), self)
        self.hasPickup = 1
    end
end

local function onMoney()
    for _, f in pairs(F) do
        if f.open then updateMoney(f) end
    end
end

local function acquire(f, bag)
    local pool = bag == -1 and f.bankPool or f.pool
    local cell = table.remove(pool)
    if not cell then
        cell = f.owner:Create("itemSlot", f.grid.body, { bag = bag })
        cell:SetBorderAlpha(ns.Get("global", "borderAlpha") or 0.5)
        if f.id == "inventory" then
            cell:SetScript("PreClick", ns.Vault.AimDeposit)
            cell:SetScript("PostClick", ns.Vault.EndDeposit)
        end
        ns.Marks.Attach(cell)
    end
    return cell
end

local function release(f, cell)
    cell:Hide()
    cell:ClearAllPoints()
    local pool = cell.bag == -1 and f.bankPool or f.pool
    pool[#pool + 1] = cell
end

local function hiddenBags(f)
    local hidden = ns.Get(f.id, "hiddenBags")
    for bag in pairs(hidden) do
        if bag > 0 and not GetInventoryItemTexture("player", ContainerIDToInventoryID(bag)) then hidden[bag] = nil end
    end
    return hidden
end

local function layoutFooter(f, width)
    local money = ns.Get(f.id, "showMoney") and true or false
    local half = max(1, floor(width / 2))
    local freeWidth = money and half or max(1, width)
    f.freeText.text:SetWidth(freeWidth)
    sizeOf(f.freeText, freeWidth)
    f.moneyText.text:SetWidth(half)
    sizeOf(f.moneyText, half)
    setShown(f.moneyText, money)
    if money then updateMoney(f) end
    sizeOf(f.footer, max(1, width), max(f.freeText:GetHeight(), 12))
end

local function layoutBands(f, width)
    ns.Filters.Layout(f, width)
    if f.tokenBar then ns.Tokens.Layout(f, width) end
    layoutFooter(f, width)
end

local function slotGroup(bag, slot)
    return Grid.GroupOf(GetContainerItemID(bag, slot))
end

local function readGroups(f, bags, hidden)
    local changed = false
    for i = 1, #bags do
        local bag = bags[i]
        if not hidden[bag] then
            local at = f.groupAt[bag]
            if not at then
                at = {}
                f.groupAt[bag] = at
            end
            for slot = 1, f.size[bag] or 0 do
                local group = slotGroup(bag, slot)
                if at[slot] ~= group then
                    at[slot] = group
                    changed = true
                end
            end
        end
    end
    return changed
end

local function adopt(cell, host)
    local holder = cell:GetParent()
    if holder and holder:GetParent() ~= host then
        holder:SetParent(host)
        holder:SetAllPoints(host)
    end
end

local function arrange(f)
    Grid.Place(f, #f.cells)
    Grid.Arrange(f)
end

local function relayout(f, bags, hidden)
    local reverse = ns.Get(f.id, "reverseSlots")
    for i = #f.cells, 1, -1 do
        release(f, f.cells[i])
        f.cells[i] = nil
    end
    for _, tbl in pairs(f.cellAt) do
        for slot in pairs(tbl) do tbl[slot] = nil end
    end
    local count = 0
    local first, last, step = 1, #bags, 1
    if reverse then first, last, step = #bags, 1, -1 end
    for b = first, last, step do
        local bag = bags[b]
        if not hidden[bag] then
            local n = f.size[bag] or 0
            local s1, s2, ss = 1, n, 1
            if reverse then s1, s2, ss = n, 1, -1 end
            local at = f.cellAt[bag]
            if not at then
                at = {}
                f.cellAt[bag] = at
            end
            for slot = s1, s2, ss do
                local cell = acquire(f, bag)
                cell:SetSlot(bag, slot)
                adopt(cell, f.host)
                count = count + 1
                f.cells[count] = cell
                at[slot] = cell
            end
        end
    end
end

local function signature(f, bags, hidden)
    local n = 0
    local function add(value)
        n = n + 1
        sigParts[n] = tostring(value)
    end
    add(ns.Get(f.id, "reverseSlots"))
    for i = 1, #bags do
        local bag = bags[i]
        add(bag .. ":" .. (hidden[bag] and "h" or (f.size[bag] or 0)))
    end
    for i = n + 1, #sigParts do sigParts[i] = nil end
    return concat(sigParts, ",")
end

local function refreshAll(f)
    local bags = ns.Bags.For(f.id)
    local hidden = hiddenBags(f)
    for bag in pairs(f.size) do f.size[bag] = nil end
    for i = 1, #bags do readBag(f, bags[i]) end
    f.grouped = ns.Get(f.id, "byFamily") == true
    if f.grouped then readGroups(f, bags, hidden) end
    local sig = signature(f, bags, hidden)
    if sig ~= f.sig then
        f.sig = sig
        relayout(f, bags, hidden)
    end
    Column.Fill(f, bags)
    arrange(f)
    for i = 1, #f.cells do
        local cell = f.cells[i]
        local r, g, b = familyColor(cell.bag, f.family[cell.bag])
        cell:SetSlotColor(r, g, b)
        updateCell(cell, f)
    end
    updateFree(f)
    markBags(f)
end

local function regroup(f)
    if not (f.open and f.grouped) then return end
    if readGroups(f, ns.Bags.For(f.id), hiddenBags(f)) then arrange(f) end
end

local function onBag(f, bag, slot, extra)
    if bag == nil then
        refreshAll(f)
        return
    end
    local at = f.cellAt[bag]
    local cell = at and at[slot]
    if cell then
        updateCell(cell, f)
        if f.grouped and not extra and slotGroup(bag, slot) ~= f.groupAt[bag][slot] then
            api:After("ev_regroup_" .. f.id, REGROUP_DELAY, f.regroup)
        end
    end
    local free = GetContainerNumFreeSlots(bag)
    if free ~= f.free[bag] then
        f.free[bag] = free or 0
        updateFree(f)
        markBags(f)
    elseif filtering(f) then
        markBags(f)
    end
end

local function applySearch(f)
    for i = 1, #f.cells do
        local cell = f.cells[i]
        cell:SetSearchMatch(matches(f, cell.link))
    end
    markBags(f)
end

local function setSearch(text, origin)
    searchText = text or ""
    for _, f in pairs(F) do
        if f.open then
            if f ~= origin and f.win.search then f.win.search:SetValue(searchText) end
            applySearch(f)
        end
    end
end

local function applyLock(f)
    f.win:SetMovable(not ns.Get("global", "locked"))
end

local function onTokens()
    local f = F.inventory
    if f and f.open then Grid.Arrange(f) end
end

local function opened(f)
    if f.open then return end
    f.open = true
    f.sig = nil
    applyLook(f)
    applyLock(f)
    if not f.fn then
        f.fn = function(bag, slot, extra) onBag(f, bag, slot, extra) end
        f.regroup = function() regroup(f) end
    end
    ns.Bags.Watch(f.id, f.fn)
    if openFrames == 0 then api:OnEvent("PLAYER_MONEY", onMoney) end
    openFrames = openFrames + 1
    f.win.search:SetValue(searchText)
    ns.Marks.Watch(f.id, true)
    refreshAll(f)
    updateMoney(f)
end

local function closed(f)
    if not f.open then return end
    f.open = false
    ns.Marks.Watch(f.id, false)
    if f.id ~= "bank" then
        local bags = ns.Bags.For(f.id)
        for i = 1, #bags do ns.Marks.ClearNew(bags[i]) end
    end
    ns.Bags.Unwatch(f.id, f.fn)
    openFrames = max(0, openFrames - 1)
    if openFrames == 0 then api:OffEvent("PLAYER_MONEY", onMoney) end
end

local function build(id)
    local f = {
        id = id,
        cellAt = {},
        pool = {},
        bankPool = {},
        size = {},
        free = {},
        family = {},
        adopt = adopt,
        owner = setmetatable({ addonName = "EbonVault:" .. id }, { __index = api }),
    }
    F[id] = f
    local point = ns.Get(id, "point")
    local inventory = id == "inventory"
    f.bands = function(width) layoutBands(f, width) end
    f.arrange = function() Grid.Arrange(f) end
    f.hidden = function() return hiddenBags(f) end
    f.bagHasMatch = function(bag) return bagHasMatch(f, bag) end
    local win = Grid.Window(f, {
        text = function() return L[TITLES[id]] end,
        point = { point, UIParent, point, ns.Get(id, "x"), ns.Get(id, "y") },
        buttons = {
            ns.BagsButton(id),
            ns.ClientSort(inventory and "bags" or "bank", inventory and "EV_SORT_BAGS" or "EV_SORT_BANK"),
            {
                icon = "INV_Misc_Key_03",
                text = function() return rawget(_G, "KEYRING") end,
                tip = function() return nil end,
                hidden = not inventory,
                onClick = function() Frame.ToggleKeyring() end,
            },
            ns.SettingsButton(),
        },
        search = {
            hint = function() return L.EV_SEARCH end,
            get = function() return searchText end,
            onInput = function(_, text) setSearch(text, f) end,
        },
    })
    Column.Attach(f, {})
    f.refilter = function() applySearch(f) end
    if inventory then ns.Tokens.Attach(f, win) end
    ns.AddFoot(f, win)
    ns.Marks.AltMoney(f.moneyText)
    if inventory then
        f.moneyText.moneyType = "PLAYER"
        f.moneyText:EnableMouse(true)
        f.moneyText:SetScript("OnMouseUp", pickMoney)
        api:OnEvent("CURRENCY_DISPLAY_UPDATE", onTokens)
        hooksecurefunc("BackpackTokenFrame_Update", onTokens)
    end
    win:HookScript("OnShow", function()
        opened(f)
        ns.Vault.Shown(id)
    end)
    win:HookScript("OnHide", function()
        closed(f)
        ns.Vault.Hidden(id)
    end)
    applyLook(f)
    applyLock(f)
    return f
end

function Frame.Open(frameId)
    if not TITLES[frameId] or not ns.Get(frameId, "enabled") then return end
    local f = F[frameId] or build(frameId)
    if f.win:IsShown() then return end
    f.win:Open()
end

function Frame.Close(frameId)
    local f = F[frameId]
    if f and f.win:IsShown() then f.win:Close() end
end

function Frame.ToggleKeyring()
    local f = F.inventory
    local show = not (f and f.win:IsShown() and ns.Get("inventory", "showKeyring"))
    ns.Set("inventory", "showKeyring", show)
    api:RefreshOptions()
    if show then ns.Vault.Show("inventory") end
end

ns.OnChange(function(frameId, key)
    if frameId == "global" then
        if key == "locked" then
            for _, f in pairs(F) do applyLock(f) end
        elseif key == "borderAlpha" then
            local a = ns.Get("global", "borderAlpha") or 0.5
            for _, f in pairs(F) do
                for i = 1, #f.cells do f.cells[i]:SetBorderAlpha(a) end
                for _, pool in ipairs({ f.pool, f.bankPool }) do
                    for i = 1, #pool do pool[i]:SetBorderAlpha(a) end
                end
            end
        end
        if CELL_KEYS[key] then
            for _, f in pairs(F) do
                if f.open then refreshAll(f) end
            end
        end
        return
    end
    local f = F[frameId]
    if not f then return end
    if key == "enabled" then
        if not ns.Get(frameId, "enabled") then ns.Vault.Hide(frameId) end
    elseif key == "alpha" or key == "scale" then
        applyLook(f)
        if f.open and key == "scale" then arrange(f) end
    elseif key == "showMoney" then
        if f.open then Grid.Arrange(f) end
    elseif key == "showBags" then
        f.win:Refresh()
        if f.open then Column.Toggle(f) end
    elseif key == "showFilters" then
        if f.open then
            Grid.Arrange(f)
            applySearch(f)
        end
    elseif LAYOUT_KEYS[key] then
        if f.open then refreshAll(f) end
    end
end)

ns.Marks.OnRefresh(function()
    for _, f in pairs(F) do
        if f.open then refreshAll(f) end
    end
end)

local function window(id)
    return function()
        local f = F[id]
        return f and f.win or nil
    end
end

local function readBank(bags, visit)
    for i = 1, #bags do
        local bag = bags[i]
        local _, family = GetContainerNumFreeSlots(bag)
        for slot = 1, GetContainerNumSlots(bag) or 0 do
            local _, count, locked = GetContainerItemInfo(bag, slot)
            visit(GetContainerItemID(bag, slot), count, locked, family)
        end
    end
end

local function endYield()
    EbonAPI.ExtBank.Yield(false)
end

ns.Vault.Register("inventory", {
    open = function() Frame.Open("inventory") end,
    close = function() Frame.Close("inventory") end,
    window = window("inventory"),
    available = function() return true end,
    remote = function() return false end,
    label = function() return L.EV_TAB_BAGS end,
    icon = function() return ICONS.inventory end,
    tip = function() return nil end,
})

ns.Vault.Register("bank", {
    open = function() Frame.Open("bank") end,
    close = function() Frame.Close("bank") end,
    window = window("bank"),
    available = function() return ns.Bags.AtBank() end,
    remote = function() return ns.OwnsTool("bank") end,
    request = function()
        if EbonAPI and EbonAPI.Actions and EbonAPI.Actions.OpenToolbeltBank then EbonAPI.Actions.OpenToolbeltBank() end
    end,
    aim = function(fits)
        if not fits(readBank, ns.Bags.For("bank")) then return false end
        EbonAPI.ExtBank.Yield(true)
        return true, endYield
    end,
    label = function() return L.EV_TAB_BANK end,
    icon = function() return ICONS.bank end,
    tip = function() return L.EV_TAB_BANK_TIP end,
})
