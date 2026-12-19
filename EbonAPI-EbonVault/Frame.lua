local _, ns = ...

local api = ns.api
local L = ns.L

local Frame = {}
ns.Frame = Frame

local floor, max, min = math.floor, math.max, math.min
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
    showBags = true,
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

local BAG_ICONS = {
    [0] = "Interface\\Buttons\\Button-Backpack-Up",
    [-1] = "Interface\\Icons\\INV_Misc_Bag_09",
    [-2] = "Interface\\Icons\\INV_Misc_Key_03",
}

local F = {}
local searchText = ""
local moneyWatchers = 0
local sigParts = {}

local Toolbelt = EbonAPI.Toolbelt
local FREE = "free"
local REGROUP_DELAY = 0.05
local GROUPS = {}
for i, family in ipairs(Toolbelt.Families()) do GROUPS[i] = family end
GROUPS[#GROUPS + 1] = FREE

local function setShown(frame, show)
    if show then frame:Show() else frame:Hide() end
end

local function sizeOf(frame, width, height)
    if width then
        frame.spec.width = width
        frame:SetWidth(width)
    end
    if height then
        frame.spec.height = height
        frame:SetHeight(height)
    end
end

local function gridSettings(id)
    return ns.Get(id, "spacing") or 2, ns.Get(id, "columns") or 8
end

local function trueSet(tbl)
    return type(tbl) == "table" and tbl or nil
end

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

local function matches(link)
    return searchText == "" or ns.Search.Matches(link, searchText)
end

local function bagHasMatch(bag)
    for slot = 1, GetContainerNumSlots(bag) or 0 do
        if matches(GetContainerItemLink(bag, slot)) then return true end
    end
    return false
end

local function markBags(f)
    for i = 1, #f.rail do
        local cell = f.rail[i]
        local bag = cell.bagId
        ns.SearchMark(cell, searchText ~= "" and bag ~= nil and cell:IsShown() and bagHasMatch(bag))
    end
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
    cell:SetSearchMatch(matches(cell.link))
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
        cell:SetScript("PreClick", function(self, mouse) ns.GuildBank.AimDeposit(self, mouse) end)
        cell:SetScript("PostClick", function() ns.GuildBank.EndDeposit() end)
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

local function railInventory(bag)
    if bag and bag > 0 then return ContainerIDToInventoryID(bag) end
end

local function railPut(bag)
    if bag == 0 then return PutItemInBackpack() end
    if bag == KEYRING_CONTAINER then
        if not CursorHasItem() then return false end
        PutKeyInKeyRing()
        return true
    end
    local inv = railInventory(bag)
    return inv and PutItemInBag(inv)
end

local function railPickup(self)
    local inv = railInventory(self.bagId)
    if inv then PickupBagFromSlot(inv) end
end

local function railBag(bag)
    local texture = BAG_ICONS[bag]
    if texture then return texture end
    local inv = railInventory(bag)
    texture = inv and GetInventoryItemTexture("player", inv)
    if texture then return texture, GetInventoryItemLink("player", inv) end
end

local function hiddenBags(f)
    local hidden = trueSet(ns.Get(f.id, "hiddenBags"))
    if not hidden then return {} end
    for bag in pairs(hidden) do
        if not railBag(bag) then hidden[bag] = nil end
    end
    return hidden
end

local function railClick(self)
    local f = F[self.frameId]
    local bag = self.bagId
    if not f or not bag then return end
    if IsModifiedClick("PICKUPACTION") and railInventory(bag) then
        railPickup(self)
        return
    end
    if railPut(bag) or not railBag(bag) then return end
    local copy = {}
    for key, value in pairs(hiddenBags(f)) do copy[key] = value end
    copy[bag] = not copy[bag] or nil
    ns.Set(f.id, "hiddenBags", copy)
end

local function railCell(f, index)
    local cell = f.rail[index]
    if not cell then
        cell = api:Create("itemSlot", f.railBar.body, { mode = "display" })
        cell.frameId = f.id
        cell.slot = 1
        cell:RegisterForClicks("LeftButtonUp")
        cell:SetScript("OnClick", railClick)
        cell:RegisterForDrag("LeftButton")
        cell:SetScript("OnDragStart", railPickup)
        cell:SetScript("OnReceiveDrag", function(self) railPut(self.bagId) end)
        f.rail[index] = cell
    end
    return cell
end

local function layoutRail(f, bags, hidden, size, spacing, columns)
    local show = ns.Get(f.id, "showBags") and true or false
    local count = #bags
    local width, height = 0, 0
    local bought = f.id == "bank" and GetNumBankSlots() or nil
    if show then
        local perRow = max(1, min(columns, count))
        for i = 1, count do
            local bag = bags[i]
            local cell = railCell(f, i)
            local col = (i - 1) % perRow
            local row = floor((i - 1) / perRow)
            cell.bagId = bag
            cell:ClearAllPoints()
            cell:SetPoint("TOPLEFT", f.railBar.body, "TOPLEFT", col * (size + spacing), -row * (size + spacing))
            if bought and bag - NUM_BAG_SLOTS > bought then
                cell:SetSlotColor(1, 0.1, 0.1)
            else
                cell:SetSlotColor(1, 1, 1)
            end
            local texture, link = railBag(bag)
            if texture then
                local quality = link and select(3, GetItemInfo(link)) or nil
                cell:SetItem(texture, 1, false, quality, link)
            else
                cell:SetEmpty(true)
            end
            cell:SetSearchMatch(not hidden[bag])
            cell:Show()
        end
        width = perRow * size + (perRow - 1) * spacing
        height = (floor((count - 1) / perRow) + 1) * (size + spacing) - spacing
        if f.buy then
            local _, full = GetNumBankSlots()
            if ns.Bags.AtBank() and not full then
                f.buy:ClearAllPoints()
                f.buy:SetPoint("TOPLEFT", f.railBar.body, "TOPLEFT", 0, -(height + spacing))
                f.buy:Show()
                height = height + spacing + f.buy:GetHeight()
                width = max(width, f.buy:GetWidth())
            else
                f.buy:Hide()
            end
        end
    elseif f.buy then
        f.buy:Hide()
    end
    for i = show and count + 1 or 1, #f.rail do
        f.rail[i]:Hide()
    end
    sizeOf(f.railBar, max(1, width), max(1, height))
    setShown(f.railBar, show)
    return width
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

local function slotGroup(bag, slot)
    local itemID = GetContainerItemID(bag, slot)
    if not itemID then return FREE end
    return Toolbelt.Family(itemID)
end

local function groupName(key)
    if key == FREE then return L.EV_FAMILY_FREE end
    return Toolbelt.ClassName(key)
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

local function headingAt(f, index)
    local heading = f.headings[index]
    if not heading then
        heading = api:Create("heading", f.grid.body, {
            width = 1,
            text = function() return groupName(f.headingKeys[index]) end,
        })
        f.headings[index] = heading
    end
    return heading
end

local function placeFamilies(f, count, size, spacing, columns)
    local perRow = max(1, min(columns, count))
    local width = perRow * size + (perRow - 1) * spacing
    local step = size + spacing
    local gap = ns.Gap()
    local y, used = 0, 0
    for g = 1, #GROUPS do
        local key = GROUPS[g]
        local n = 0
        for i = 1, count do
            local cell = f.cells[i]
            if f.groupAt[cell.bag][cell.slot] == key then
                if n == 0 then
                    if used > 0 then y = y + gap end
                    used = used + 1
                    f.headingKeys[used] = key
                    local heading = headingAt(f, used)
                    heading.spec.width = width
                    heading:Refresh()
                    heading:ClearAllPoints()
                    heading:SetPoint("TOPLEFT", f.grid.body, "TOPLEFT", 0, -y)
                    heading:Show()
                    y = y + heading:GetHeight() + gap
                end
                cell:ClearAllPoints()
                cell:SetPoint("TOPLEFT", f.grid.body, "TOPLEFT", (n % perRow) * step, -(y + floor(n / perRow) * step))
                cell:Show()
                n = n + 1
            end
        end
        if n > 0 then y = y + (floor((n - 1) / perRow) + 1) * step - spacing end
    end
    return width, max(1, y), used
end

local function placeCells(f, count, size, spacing, columns, bagBreak)
    local perRow = max(1, min(columns, count))
    local col, row, last = 0, 0, nil
    for i = 1, count do
        local cell = f.cells[i]
        local bag = cell.bag
        if bagBreak and last ~= nil and bag ~= last and col > 0 then
            col = 0
            row = row + 1
        end
        last = bag
        cell:ClearAllPoints()
        cell:SetPoint("TOPLEFT", f.grid.body, "TOPLEFT", col * (size + spacing), -row * (size + spacing))
        cell:Show()
        col = col + 1
        if col >= perRow then
            col = 0
            row = row + 1
        end
    end
    local rows = row + (col > 0 and 1 or 0)
    return perRow * size + (perRow - 1) * spacing, max(1, rows * (size + spacing) - spacing)
end

local function placeGrid(f)
    local count = #f.cells
    local width, height, used = 1, 1, 0
    if count > 0 then
        local size = ns.CellSize()
        local spacing, columns = gridSettings(f.id)
        if f.grouped then
            width, height, used = placeFamilies(f, count, size, spacing, columns)
        else
            width, height = placeCells(f, count, size, spacing, columns, ns.Get(f.id, "bagBreak"))
        end
    end
    for i = used + 1, #f.headings do f.headings[i]:Hide() end
    sizeOf(f.grid, width, height)
    return width
end

local function relayout(f, bags, hidden)
    local size = ns.CellSize()
    local spacing, columns = gridSettings(f.id)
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
                local holder = cell:GetParent()
                if holder and holder:GetParent() ~= f.grid.body then
                    holder:SetParent(f.grid.body)
                    holder:SetAllPoints(f.grid.body)
                end
                count = count + 1
                f.cells[count] = cell
                at[slot] = cell
            end
        end
    end
    local gridWidth = placeGrid(f)
    local railWidth = layoutRail(f, bags, hidden, size, spacing, columns)
    local width = max(gridWidth, railWidth, 5 * size)
    layoutFooter(f, width)
    f.win:Layout()
end

local function signature(f, bags, hidden)
    local n = 0
    local function add(value)
        n = n + 1
        sigParts[n] = tostring(value)
    end
    add(ns.Get(f.id, "columns"))
    add(ns.Get(f.id, "spacing"))
    add(ns.Get(f.id, "reverseSlots"))
    add(ns.Get(f.id, "bagBreak"))
    add(ns.Get(f.id, "showBags"))
    add(f.grouped)
    add(ns.CellSize())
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
    local moved = f.grouped and readGroups(f, bags, hidden)
    local sig = signature(f, bags, hidden)
    if sig ~= f.sig then
        f.sig = sig
        relayout(f, bags, hidden)
    elseif moved or f.buy or ns.Get(f.id, "showBags") then
        local size = ns.CellSize()
        local spacing, columns = gridSettings(f.id)
        local gridWidth = moved and placeGrid(f) or f.grid.spec.width or 1
        local railWidth = layoutRail(f, bags, hidden, size, spacing, columns)
        layoutFooter(f, max(gridWidth, railWidth, 5 * size))
        f.win:Layout()
    end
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
    if readGroups(f, ns.Bags.For(f.id), hiddenBags(f)) then
        placeGrid(f)
        f.win:Layout()
    end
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
    if searchText ~= "" then markBags(f) end
    local free = GetContainerNumFreeSlots(bag)
    if free ~= f.free[bag] then
        f.free[bag] = free or 0
        updateFree(f)
    end
end

local function applySearch(f)
    for i = 1, #f.cells do
        local cell = f.cells[i]
        cell:SetSearchMatch(matches(cell.link))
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

local function applyLook(f)
    f.win:SetAlpha(ns.Get(f.id, "alpha") or 1)
    f.win:SetScale(ns.Get(f.id, "scale") or 1)
end

local function applyLock(f)
    f.win:SetMovable(not ns.Get("global", "locked"))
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
    if moneyWatchers == 0 then api:OnEvent("PLAYER_MONEY", onMoney) end
    moneyWatchers = moneyWatchers + 1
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
    moneyWatchers = max(0, moneyWatchers - 1)
    if moneyWatchers == 0 then api:OffEvent("PLAYER_MONEY", onMoney) end
    if f.id == "bank" and ns.Bags.AtBank() then ns.CloseBank() end
end

local function build(id)
    local f = {
        id = id,
        cells = {},
        cellAt = {},
        pool = {},
        bankPool = {},
        rail = {},
        size = {},
        free = {},
        family = {},
        groupAt = {},
        headings = {},
        headingKeys = {},
        owner = setmetatable({ addonName = "EbonVault:" .. id }, { __index = api }),
    }
    F[id] = f
    local point = ns.Get(id, "point")
    local buttons = {}
    if id == "inventory" then
        buttons[1] = ns.ClientSort("bags", "EV_SORT_BAGS")
    elseif id == "bank" then
        buttons[1] = ns.ClientSort("bank", "EV_SORT_BANK")
    end
    if id == "inventory" then
        buttons[#buttons + 1] = {
            icon = "INV_Misc_Key_03",
            text = function() return rawget(_G, "KEYRING") end,
            tip = function() return nil end,
            onClick = function() Frame.ToggleKeyring() end,
        }
    end
    buttons[#buttons + 1] = ns.SettingsButton()
    buttons[#buttons + 1] = ns.BagsButton(id)
    local win = api:Window(id, {
        text = function() return L[TITLES[id]] end,
        shown = false,
        groundAlpha = function() return ns.Get("global", "groundAlpha") end,
        point = { point, UIParent, point, ns.Get(id, "x"), ns.Get(id, "y") },
        buttons = buttons,
        search = {
            hint = function() return L.EV_SEARCH end,
            get = function() return searchText end,
            onInput = function(_, text) setSearch(text, f) end,
        },
    })
    f.win = win
    if win.close then
        win.close.onClick = function() win:Close() end
    end
    f.railBar = win:Add("bar", { layout = "NONE", width = 1, height = 1 })
    f.railBar:Hide()
    f.grid = win:Add("bar", { layout = "NONE", width = 1, height = 1 })
    ns.AddFoot(f, win)
    ns.Marks.AltMoney(f.moneyText)
    if id == "bank" then
        f.buy = f.railBar:Add("button", {
            text = function() return L.EV_BUY_SLOT end,
            onClick = function()
                api:Confirm(format(L.EV_BUY_SLOT_CONFIRM, GetCoinTextureString(GetBankSlotCost(GetNumBankSlots()))), function() PurchaseSlot() end)
            end,
        })
        f.buy:Hide()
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
    elseif key == "showMoney" then
        if f.open then
            layoutFooter(f, f.footer.spec.width or 1)
            f.win:Layout()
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

ns.Vault.Register("inventory", {
    open = function() Frame.Open("inventory") end,
    close = function() Frame.Close("inventory") end,
    window = window("inventory"),
    available = function() return true end,
    remote = function() return false end,
    label = function() return L.EV_TAB_BAGS end,
    icon = function() return BAG_ICONS[0] end,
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
    label = function() return L.EV_TAB_BANK end,
    icon = function() return BAG_ICONS[-1] end,
    tip = function() return L.EV_TAB_BANK_TIP end,
})
