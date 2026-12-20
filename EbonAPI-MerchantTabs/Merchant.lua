local _, ns = ...

local Merchant = {}
ns.Merchant = Merchant

local MAX_COST = MAX_ITEM_COST or 3

local function qualityColor(link)
    if type(link) == "string" then
        local hex = link:match("|c%x%x(%x%x%x%x%x%x)")
        if hex then
            return {
                tonumber(hex:sub(1, 2), 16) / 255,
                tonumber(hex:sub(3, 4), 16) / 255,
                tonumber(hex:sub(5, 6), 16) / 255,
            }
        end
    end
    return { 1, 1, 1 }
end

local function honorTexture()
    local faction = UnitFactionGroup("player")
    if faction then
        return "Interface\\PVPFrame\\PVP-Currency-" .. faction
    end
    return "Interface\\PVPFrame\\PVP-ArenaPoints-Icon"
end

local COIN_TEXTURE = "Interface\\MoneyFrame\\"
local COPPER_PER_SILVER = COPPER_PER_SILVER or 100
local COPPER_PER_GOLD = COPPER_PER_SILVER * (SILVER_PER_GOLD or 100)
local ARENA_TEXTURE = "Interface\\PVPFrame\\PVP-ArenaPoints-Icon"

local function honorOwned()
    return GetHonorCurrency and GetHonorCurrency() or 0
end

local function arenaOwned()
    return GetArenaCurrency and GetArenaCurrency() or 0
end

local function itemOwned(cost)
    return cost.link and GetItemCount(cost.link) or 0
end

function Merchant.Coins(amount)
    local gold = math.floor(amount / COPPER_PER_GOLD)
    local silver = math.floor(amount % COPPER_PER_GOLD / COPPER_PER_SILVER)
    local copper = amount % COPPER_PER_SILVER
    local list = {}
    if gold > 0 then list[#list + 1] = { texture = COIN_TEXTURE .. "UI-GoldIcon", amount = gold, plain = true } end
    if amount >= COPPER_PER_SILVER then list[#list + 1] = { texture = COIN_TEXTURE .. "UI-SilverIcon", amount = silver, plain = true } end
    list[#list + 1] = { texture = COIN_TEXTURE .. "UI-CopperIcon", amount = copper, plain = true }
    return list
end

local function costsOf(index, price, extendedCost)
    local list = price and price > 0 and Merchant.Coins(price) or {}
    if not extendedCost then return list end
    local honor, arena, count = GetMerchantItemCostInfo(index)
    if honor and honor > 0 then
        list[#list + 1] = { texture = honorTexture(), amount = honor, name = HONOR_POINTS, owned = honorOwned }
    end
    if arena and arena > 0 then
        list[#list + 1] = { texture = ARENA_TEXTURE, amount = arena, name = ARENA_POINTS, owned = arenaOwned }
    end
    for i = 1, math.min(count or 0, MAX_COST) do
        local texture, amount, link = GetMerchantItemCostItem(index, i)
        if texture then
            list[#list + 1] = { texture = texture, amount = amount or 0, link = link, owned = itemOwned }
        end
    end
    return list
end

function Merchant.Count()
    return GetMerchantNumItems() or 0
end

function Merchant.Item(index)
    local name, texture, price, quantity, stock, usable, extendedCost = GetMerchantItemInfo(index)
    local link = GetMerchantItemLink(index)
    return {
        index = index,
        name = name,
        texture = texture,
        price = price,
        quantity = quantity,
        stock = stock,
        usable = usable,
        extendedCost = extendedCost,
        link = link,
        color = qualityColor(link),
        costs = costsOf(index, price, extendedCost),
    }
end

function Merchant.List()
    local list = {}
    for index = 1, Merchant.Count() do
        list[index] = Merchant.Item(index)
    end
    return list
end

local SLOTS = {
    "INVTYPE_HEAD", "INVTYPE_NECK", "INVTYPE_SHOULDER", "INVTYPE_CLOAK", "INVTYPE_CHEST", "INVTYPE_BODY",
    "INVTYPE_TABARD", "INVTYPE_WRIST", "INVTYPE_HAND", "INVTYPE_WAIST", "INVTYPE_LEGS", "INVTYPE_FEET",
    "INVTYPE_FINGER", "INVTYPE_TRINKET", "INVTYPE_SHIELD", "INVTYPE_HOLDABLE", "INVTYPE_RELIC",
}
local SLOT_RANK = {}
for rank, slot in ipairs(SLOTS) do SLOT_RANK[slot] = rank end
local LAST = 1000

local weaponClass, gemClass
local weaponRank = {}
local armorRank = {}
local SUB_STEP = 0.01

local function readWeapons()
    if weaponClass then return end
    weaponClass = GetAuctionItemClasses()
    gemClass = select(10, GetAuctionItemClasses())
    for rank, name in ipairs({ GetAuctionItemSubClasses(1) }) do weaponRank[name] = rank end
    for rank, name in ipairs({ GetAuctionItemSubClasses(2) }) do armorRank[name] = rank end
end

local function kindOf(link)
    if not link then return nil end
    local name, _, _, _, _, class, subclass, _, slot = GetItemInfo(link)
    if not name then return nil end
    readWeapons()
    if class == weaponClass then
        return subclass, weaponRank[subclass] or LAST
    end
    if class == gemClass then return class, LAST end
    if slot == "INVTYPE_ROBE" then slot = "INVTYPE_CHEST" end
    if slot == "INVTYPE_SHIELD" then return subclass, SLOT_RANK[slot] end
    if slot == "INVTYPE_RELIC" then return subclass, SLOT_RANK[slot] + (armorRank[subclass] or 0) * SUB_STEP end
    if slot and slot ~= "" and _G[slot] then
        return _G[slot], SLOT_RANK[slot] or LAST
    end
    return subclass ~= "" and subclass or class, LAST
end

function Merchant.Groups(list)
    local groups, byTitle, complete = {}, {}, true
    for i = 1, #list do
        local title, rank = kindOf(list[i].link)
        if not title then
            complete = false
            title, rank = MISCELLANEOUS, LAST + 1
        end
        local known = byTitle[title]
        if not known then
            known = { title = title, rank = rank, first = i, items = {}, icon = list[i].texture }
            byTitle[title] = known
            groups[#groups + 1] = known
        end
        known.items[#known.items + 1] = list[i]
    end
    if #groups < 2 or #groups == #list then
        return { { items = list } }, complete
    end
    table.sort(groups, function(a, b)
        if a.rank ~= b.rank then return a.rank < b.rank end
        return a.first < b.first
    end)
    return groups, complete
end

function Merchant.Currencies()
    local list, seen = {}, {}
    for index = 1, Merchant.Count() do
        local _, _, _, _, _, _, extendedCost = GetMerchantItemInfo(index)
        if extendedCost then
            local honor, arena, count = GetMerchantItemCostInfo(index)
            if honor and honor > 0 and not seen.honor then
                seen.honor = true
                list[#list + 1] = { texture = honorTexture(), name = HONOR_POINTS or "", owned = honorOwned() }
            end
            if arena and arena > 0 and not seen.arena then
                seen.arena = true
                list[#list + 1] = { texture = ARENA_TEXTURE, name = ARENA_POINTS or "", owned = arenaOwned() }
            end
            for i = 1, math.min(count or 0, MAX_COST) do
                local texture, _, link = GetMerchantItemCostItem(index, i)
                if texture and not seen[texture] then
                    seen[texture] = true
                    local owned
                    if link then
                        owned = GetItemCount(link)
                    end
                    local itemName = type(link) == "string" and link:match("%[(.-)%]") or ""
                    list[#list + 1] = { texture = texture, name = itemName, owned = owned or 0, link = link }
                end
            end
        end
    end
    return list
end

function Merchant.UsesMoney()
    for index = 1, Merchant.Count() do
        local _, _, price = GetMerchantItemInfo(index)
        if price and price > 0 then
            return true
        end
    end
    return false
end

function Merchant.Bind(button, index)
    local _, texture, price, quantity, _, _, extendedCost = GetMerchantItemInfo(index)
    button:SetID(index)
    if extendedCost and price and price <= 0 then
        button.price = nil
    else
        button.price = price
    end
    button.extendedCost = extendedCost and true or nil
    button.link = GetMerchantItemLink(index)
    button.texture = texture
    button.count = quantity
    button.hasItem = true
    button.SplitStack = function(self, split)
        if self.extendedCost then
            MerchantFrame_ConfirmExtendedItemCost(self, split)
        elseif split > 0 then
            BuyMerchantItem(self:GetID(), split)
        end
    end
    button.UpdateTooltip = MerchantItemButton_OnEnter
end

function Merchant.Click(button, mouseButton)
    if IsModifiedClick() then
        MerchantItemButton_OnModifiedClick(button, mouseButton)
    else
        MerchantItemButton_OnClick(button, mouseButton)
    end
end

function Merchant.Drag(button)
    MerchantItemButton_OnClick(button, "LeftButton")
end

function Merchant.Preview(button, link)
    if not link then return end
    EbonAPI.Tip.show(button, {
        anchor = "ANCHOR_RIGHT",
        key = function(owner) return owner.shownLink end,
        fill = function(owner, tip) tip:SetHyperlink(owner.shownLink) end,
    })
end

function Merchant.Enter(button)
    MerchantItemButton_OnEnter(button)
end

function Merchant.Leave(button)
    EbonAPI.Tip.hide()
    ResetCursor()
    MerchantFrame.itemHover = nil
end
