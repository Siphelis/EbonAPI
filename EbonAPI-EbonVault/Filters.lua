local _, ns = ...

local L = ns.L
local Toolbelt = EbonAPI.Toolbelt

local floor = math.floor
local next, pairs, tonumber, match = next, pairs, tonumber, string.match
local GetItemInfo, GetItemQualityColor, IsModifierKeyDown = GetItemInfo, GetItemQualityColor, IsModifierKeyDown

local FAMILY_ICONS = {
    [2] = "INV_Sword_04",
    [4] = "INV_Chest_Chain_04",
    [0] = "INV_Potion_93",
    [7] = "INV_Fabric_Silk_02",
    [3] = "INV_Misc_Gem_01",
    [9] = "INV_Scroll_03",
    [100] = "INV_Misc_Book_09",
    [12] = "INV_Misc_Note_01",
    [15] = "INV_Misc_Rune_01",
}
local QUALITIES = { 0, 1, 2, 3, 4, 5, 7 }
local COMMON, LEGENDARY, ARTIFACT = 1, 5, 6
local GEMS = "Interface\\AddOns\\ProjectEbonhold\\DragonUI\\Textures\\UI\\RarityGemAtlas"
local GEM_CELLS = { [0] = 11, [1] = 8, [2] = 4, [3] = 5, [4] = 6, [5] = 7, [7] = 9 }
local GEM_SOCKET, GEM_SPARK = 0, 3
local SIZE, GAP, GEM_WIDTH = 22, 3, 19
local GEM_ROW = #QUALITIES * GEM_WIDTH
local FADED = 0.4

local Filters = {}
ns.Filters = Filters

function Filters.Active(f)
    return next(f.families.on) ~= nil or next(f.qualities.on) ~= nil
end

function Filters.Matches(f, link)
    if not Filters.Active(f) then return true end
    if not link then return false end
    local families, qualities = f.families.on, f.qualities.on
    if next(qualities) then
        local _, _, quality = GetItemInfo(link)
        if quality == ARTIFACT then quality = LEGENDARY end
        if not qualities[quality or COMMON] then return false end
    end
    return next(families) == nil or families[Toolbelt.Family(tonumber(match(link, "item:(%d+)")))] == true
end

local function paint(group)
    local any = next(group.on) ~= nil
    for i = 1, #group do
        local cell = group[i]
        local on = group.on[cell.filterKey]
        cell:SetCheckedState(on)
        cell[on and "LockHighlight" or "UnlockHighlight"](cell)
        cell:SetAlpha(any and not on and FADED or 1)
    end
end

local function clear(set)
    for key in pairs(set) do set[key] = nil end
end

local function pick(set, key)
    local on = set[key]
    if not IsModifierKeyDown() then
        on = on and next(set, (next(set))) == nil
        clear(set)
    end
    set[key] = not on or nil
end

local function add(f, group, key, icon, text)
    local cell = f.filterBar:Add("icon", {
        size = SIZE,
        icon = icon,
        glow = group == f.families,
        text = text,
        tip = function(lines) lines:Add(L.EV_FILTER_TIP, "muted", true) end,
        onClick = function()
            pick(group.on, key)
            paint(group)
            f.refilter()
        end,
    })
    cell.filterKey = key
    group[#group + 1] = cell
    return cell
end

local function cut(cell, texture, index)
    local x, y = index % 4 * 32, floor(index / 4) * 32
    texture:SetTexture(GEMS)
    texture:SetTexCoord((x + 4) / 128, (x + 28) / 128, (y + 2) / 128, (y + 30) / 128)
    texture:ClearAllPoints()
    texture:SetAllPoints(cell)
end

local function addGem(f, quality)
    local r, g, b, ink = GetItemQualityColor(quality)
    local cell = add(f, f.qualities, quality, GEMS, function()
        return ink .. EbonAPI.L["ITEM_QUALITY_" .. quality] .. "|r"
    end)
    EbonAPI.Bricks.unframe(cell)
    cell:SetWidth(GEM_WIDTH)
    cut(cell, cell.icon, GEM_CELLS[quality])
    cut(cell, cell:CreateTexture(nil, "BACKGROUND"), GEM_SOCKET)
    cell:SetHighlightTexture(GEMS)
    local spark = cell:GetHighlightTexture()
    cut(cell, spark, GEM_SPARK)
    spark:SetBlendMode("ADD")
    spark:SetVertexColor(r, g, b)
end

function Filters.Attach(f, win, root)
    f.families, f.qualities = { on = {}, width = SIZE, gap = GAP }, { on = {}, width = GEM_WIDTH, gap = 0 }
    local spec = { layout = "NONE", width = 1, height = 1 }
    f.filterBar = root and ns.api:Create("bar", root, spec) or win:Add("bar", spec)
    f.filterBar:Hide()
end

local function fill(f)
    local families = Toolbelt.Families()
    for i = 1, #families do
        local family = families[i]
        add(f, f.families, family, FAMILY_ICONS[family], function() return EbonAPI.L["ITEM_CLASS_" .. family] end)
    end
    for i = 1, #QUALITIES do addGem(f, QUALITIES[i]) end
end

local function row(f, group, x, y, width)
    for i = 1, #group do
        if x > 0 and x + group.width > width then x, y = 0, y + SIZE + GAP end
        group[i]:ClearAllPoints()
        group[i]:SetPoint("TOPLEFT", f.filterBar.body, "TOPLEFT", x, -y)
        x = x + group.width + group.gap
    end
    return x, y + SIZE
end

function Filters.Height()
    return SIZE
end

function Filters.Width()
    return #Toolbelt.Families() * (SIZE + GAP) + SIZE + GEM_ROW
end

function Filters.Layout(f, width)
    if not ns.Get(f.id, "showFilters") then
        f.filterBar:Hide()
        clear(f.families.on)
        clear(f.qualities.on)
        return
    end
    if #f.qualities == 0 then fill(f) end
    local x, bottom = row(f, f.families, 0, 0, width)
    if bottom == SIZE and x + GAP + GEM_ROW <= width then
        row(f, f.qualities, width - GEM_ROW, 0, width)
    else
        x, bottom = row(f, f.qualities, 0, bottom + GAP, width)
    end
    ns.SizeOf(f.filterBar, width, bottom)
    f.filterBar:Show()
    paint(f.families)
    paint(f.qualities)
end
