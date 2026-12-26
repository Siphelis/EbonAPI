local _, ns = ...

local View = {}
ns.AffixesView = View

local L = ns.L
local K = ns.K
local api = ns.api
local Affix = ns.Affix
local put = ns.Widgets.Put

local format, lower, find, concat, sort = string.format, string.lower, string.find, table.concat, table.sort
local floor, max, min = math.floor, math.max, math.min
local band, lshift = bit.band, bit.lshift
local wipe = wipe
local GameTooltip = GameTooltip

local CATEGORY_KEYS = Affix.CATEGORY_KEYS
local CATEGORY_TEXT = Affix.CATEGORY_TEXT
local CATEGORY_ICONS = Affix.CATEGORY_ICONS
local CATEGORY_COLORS = Affix.CATEGORY_COLORS
local SLOTS = Affix.SLOTS
local SLOT_INDEX = Affix.SLOT_INDEX

local GRID_COLUMNS = 10
local GRID_WIDTH = 560
local COLUMN_STEP = GRID_WIDTH / GRID_COLUMNS
local ROW_STEP = 78
local NAME_MARGIN = 8
local NAME_LINES = 2
local NAME_LINE_HEIGHT = 11
local HEADING_HEIGHT = 26
local GROUP_GAP = 12
local GRID_Y = 28
local PANEL_WIDTH = 340
local PANEL_GAP = 20
local EDGE = 12
local ZONE_GAP = 8
local ROWS_TOP = 39
local PANEL_HEIGHT = 15 * 26
local WORN_GAP = 4
local WORN_ICON_MAX = 44
local WORN_ROWS = 8
local WORN_MARGIN = 12
local LEGEND_HEIGHT = 14
local LEGEND_GAP = 4
local PIECE_PAD = 6
local PIECE_GAP = 2
local PIECE_BLANK = 6
local PIECE_PAIR_GAP = 8
local PIECE_ICONS = 10
local PIECE_STEP = 0.05
local PIECE_STEPS = 10
local PIECE_SHADE = 0.92
local EQUIPPED_LAST = 19
local ENGRAVED_TIP_NAME = "EbonBuildsEngravedTooltip"
local ENGRAVED_LINE = ENGRAVED_TIP_NAME .. "TextLeft1"

local EMPTY = {}
local WHITE = { 1, 1, 1 }

local WORN = {
    { slot = 1, name = "HeadSlot", column = 1, row = 1 },
    { slot = 2, name = "NeckSlot", column = 1, row = 2 },
    { slot = 3, name = "ShoulderSlot", column = 1, row = 3 },
    { slot = 15, name = "BackSlot", column = 1, row = 4 },
    { slot = 5, name = "ChestSlot", column = 1, row = 5 },
    { slot = 4, name = "ShirtSlot", column = 1, row = 6 },
    { slot = 19, name = "TabardSlot", column = 1, row = 7 },
    { slot = 9, name = "WristSlot", column = 1, row = 8 },
    { slot = 10, name = "HandsSlot", column = 2, row = 1 },
    { slot = 6, name = "WaistSlot", column = 2, row = 2 },
    { slot = 7, name = "LegsSlot", column = 2, row = 3 },
    { slot = 8, name = "FeetSlot", column = 2, row = 4 },
    { slot = 11, name = "Finger0Slot", column = 2, row = 5 },
    { slot = 12, name = "Finger1Slot", column = 2, row = 6 },
    { slot = 13, name = "Trinket0Slot", column = 2, row = 7 },
    { slot = 14, name = "Trinket1Slot", column = 2, row = 8 },
    { slot = 16, name = "MainHandSlot", column = 3, row = 9, place = 1 },
    { slot = 17, name = "SecondaryHandSlot", column = 3, row = 9, place = 2 },
    { slot = 18, name = "RangedSlot", column = 3, row = 9, place = 3 },
}

local WORN_INDEX = {}
for index = 1, #WORN do
    WORN_INDEX[WORN[index].slot] = index
end

local CLASSES = {
    { token = "WARRIOR", id = 1, key = "AFF_CLASS_WARRIOR" },
    { token = "PALADIN", id = 2, key = "AFF_CLASS_PALADIN" },
    { token = "HUNTER", id = 3, key = "AFF_CLASS_HUNTER" },
    { token = "ROGUE", id = 4, key = "AFF_CLASS_ROGUE" },
    { token = "PRIEST", id = 5, key = "AFF_CLASS_PRIEST" },
    { token = "DEATHKNIGHT", id = 6, key = "AFF_CLASS_DEATHKNIGHT" },
    { token = "SHAMAN", id = 7, key = "AFF_CLASS_SHAMAN" },
    { token = "MAGE", id = 8, key = "AFF_CLASS_MAGE" },
    { token = "WARLOCK", id = 9, key = "AFF_CLASS_WARLOCK" },
    { token = "DRUID", id = 11, key = "AFF_CLASS_DRUID" },
}

local CLASS_BY_TOKEN = {}
for index = 1, #CLASSES do
    local class = CLASSES[index]
    class.bit = lshift(1, class.id - 1)
    CLASS_BY_TOKEN[class.token] = class
end

local view = { tiles = {}, headings = {}, scrollY = 0, total = 0 }
local filters = { search = "", myClass = false, categories = {} }
local bag = { Height = 0 }

local families, equipped, bagged = nil, EMPTY, EMPTY
local waiting = false
local equippedSet, baggedSet, highest = {}, {}, {}
local slotsOf, classesOf = {}, {}
local names, seen = {}, {}
local groups, groupCount = {}, 0
local lines, lineCount = {}, 0
local needle, hasCategories, allowed = "", false, nil
local messageText
local readStale, groupStale, dataStale = true, true, true
local placesSign = 0
local panelLeft
local dirty

local pieceLines, pieceCount = {}, 0
local pieceIcons = {}
local leftNames, rightNames, textureNames = {}, {}, {}

local function named(cache, prefix, index)
    local name = cache[index]
    if not name then
        name = prefix .. index
        cache[index] = name
    end
    return _G[name]
end

local function label(parent, text, width, font, justify)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontNormalSmall")
    if width then fs:SetWidth(width) end
    fs:SetJustifyH(justify or "LEFT")
    fs:SetText(text or "")
    return fs
end

local function familyName(family)
    return EbonAPI.Affixes.GetFamilyName(family) or ""
end

function View.GetPiece()
    return filters.piece
end

local function heldAffix()
    local piece = filters.piece
    if not piece then return nil end
    if not piece.bag then return equipped[piece.slot] end
    for index = 1, #bagged do
        local entry = bagged[index]
        if entry.bag == piece.bag and entry.slot == piece.slot then return entry end
    end
end

local function classesText(mask)
    local text = classesOf[mask]
    if text then return text end
    wipe(names)
    for index = 1, #CLASSES do
        local class = CLASSES[index]
        if band(mask, class.bit) ~= 0 then names[#names + 1] = L[class.key] end
    end
    text = concat(names, ", ")
    classesOf[mask] = text
    return text
end

local function slotsText(category)
    local text = slotsOf[category]
    if text then return text end
    wipe(names)
    wipe(seen)
    local Affixes = EbonAPI.Affixes
    for index = 1, #SLOTS do
        local def = SLOTS[index]
        local list = Affixes.AllowedCategories(def.loc)
        if list and list[category] and not seen[def.key] then
            seen[def.key] = true
            names[#names + 1] = Affix.SlotName(def)
        end
    end
    text = concat(names, ", ")
    if category then slotsOf[category] = text end
    return text
end

local function addPlaces(tip, title, list, last, familyId)
    local started = false
    for index = 1, last do
        local entry = list[index]
        if entry and entry.familyId == familyId then
            if not started then
                started = true
                tip:AddLine(title, 1, 0.82, 0)
            end
            tip:AddLine(format(L.AFF_TIP_ITEM, entry.itemLink, K.ROMAN[entry.rank] or tostring(entry.rank)), 1, 1, 1)
        end
    end
end

local function lootStats(best)
    if best.total == 1 then return L.AFF_LOOT_SINGLE end
    local players = best.players == 1 and L.AFF_LOOT_PLAYER or format(L.AFF_LOOT_PLAYERS, best.players)
    return format(L.AFF_LOOT_STATS, best.percent, best.total, players)
end

local function addSource(tip, title, name, zone, stats)
    tip:AddLine(title, 1, 0.82, 0)
    tip:AddLine(name and zone and format(L.AFF_LOOT_PLACE, name, zone) or name or zone or L.UNKNOWN, 1, 1, 1, true)
    if stats then tip:AddLine(stats, 0.7, 0.7, 0.7, true) end
end

local function addLoot(tip, familyId)
    local Loot = EbonAPI.AffixLoot
    local best = Loot and Loot.Best(familyId)
    if not best then return end
    local name = best.npc and (best.name or L.UNKNOWN)
    addSource(tip, name and L.AFF_LOOT_ON or L.AFF_LOOT_IN, name, Loot.ZoneName(best.file), lootStats(best))
end

local function addTomePlace(tip, loot, pointed)
    local Loot = EbonAPI.AffixLoot
    local name, right, enemy = Loot.TomePlace(loot), loot.odds, nil
    if loot.vendor then
        enemy, right = L["TOME_VENDOR_" .. loot.vendor], loot.cost .. " |T" .. GetItemIcon(loot.item) .. ":14|t"
    elseif loot == pointed or (loot.boss and not loot.places.odds) then
        enemy = Loot.TomeEnemy(loot)
    end
    if enemy then name = format(L.AFF_LOOT_PLACE, enemy, name) end
    tip:AddDoubleLine(name, right or " ", 1, 1, 1, 1, 1, 1)
end

local function fillTomeTip(tip, loot)
    if ns.ItemName(loot.tome) then
        tip:SetHyperlink("item:" .. loot.tome)
    else
        tip:SetText(GetSpellInfo(loot.echo) or L.UNKNOWN)
    end
    local tome = loot.places
    tip:AddLine(" ")
    if tome.hint then tip:AddLine(tome.hint, 1, 1, 1, true) end
    if tome.odds then tip:AddLine(format(L.TOME_ODDS, tome.odds), 0.7, 0.7, 0.7, true) end
    local title
    for i = 1, #tome do
        local heading = tome[i].vendor and L.TOME_SOLD or L.TOME_WHERE
        if heading ~= title then
            title = heading
            tip:AddLine(heading, 1, 0.82, 0)
        end
        addTomePlace(tip, tome[i], loot)
    end
    tip:Show()
    return true
end

local function fillAffixTip(tip, familyId, rank, header)
    local family = familyId and families and families[familyId]
    if not family then return false end

    local color = CATEGORY_COLORS[family.category] or WHITE
    local name = Affix.Title(familyName(family), rank)

    if header then
        tip:SetText(header, 0.7, 0.7, 0.7)
        local line = _G[ENGRAVED_LINE]
        if line and GameTooltipTextSmall then
            line:SetFontObject(GameTooltipTextSmall)
        end
        tip:AddLine(name, color[1], color[2], color[3])
    else
        tip:SetText(name, color[1], color[2], color[3])
    end

    local entry = family.ranks and family.ranks[rank or 1]
    if entry then
        local text = EbonAPI.Affixes.RenderText(entry)
        if text then tip:AddLine(text, 1, 0.5, 0, true) end
    end

    local category = L[CATEGORY_TEXT[family.category] or "AFF_FILTER_CATEGORY"]
    local detail = family.spec
    if not detail or detail == "" then
        detail = family.classMask and family.classMask ~= 0 and classesText(family.classMask) or nil
    else
        detail = EbonAPI.Ebonhold.Text(detail)
    end
    tip:AddLine(" ")
    if not header then addLoot(tip, familyId) end
    tip:AddLine(detail and format(L.AFF_TIP_CATEGORY, category, detail) or category, color[1], color[2], color[3])

    local slots = slotsText(family.category)
    if slots ~= "" then
        tip:AddLine(format(L.AFF_TIP_SLOTS, slots), 0.7, 0.7, 0.7, true)
    end

    addPlaces(tip, L.AFF_TIP_EQUIPPED, equipped, EQUIPPED_LAST, familyId)
    addPlaces(tip, L.AFF_TIP_BAGS, bagged, #bagged, familyId)

    local learned = highest[familyId]
    if learned then
        tip:AddLine(format(L.AFF_TIP_LEARNED, K.ROMAN[learned] or tostring(learned)), 0.3, 0.9, 0.3)
    else
        tip:AddLine(L.AFF_TIP_UNLEARNED, 0.6, 0.6, 0.6, true)
    end
    tip:Show()
    return true
end

local function hideEngravedTip()
    if view.engravedTip then view.engravedTip:Hide() end
end

local function showEngravedTip()
    local held = heldAffix()
    if not held then
        hideEngravedTip()
        return
    end
    local tip = view.engravedTip
    if not tip then
        tip = CreateFrame("GameTooltip", ENGRAVED_TIP_NAME, UIParent, "GameTooltipTemplate")
        view.engravedTip = tip
        GameTooltip:HookScript("OnHide", hideEngravedTip)
    end
    tip:SetOwner(GameTooltip, "ANCHOR_NONE")
    if not fillAffixTip(tip, held.familyId, held.rank, L.AFF_TIP_ENGRAVED_NOW) then
        tip:Hide()
        return
    end
    tip:ClearAllPoints()
    local left = GameTooltip:GetLeft()
    if left and left - tip:GetWidth() < 0 then
        tip:SetPoint("TOPLEFT", GameTooltip, "TOPRIGHT", 0, 0)
    else
        tip:SetPoint("TOPRIGHT", GameTooltip, "TOPLEFT", 0, 0)
    end
end

local function mapped(familyId)
    if filters.piece then return nil end
    local best = EbonAPI.AffixLoot.Best(familyId)
    return best and best.zone and best or nil
end

local function lootSign(best)
    if not best then return "0" end
    return (best.percent or 0) .. "/" .. (best.total or 0) .. "/" .. (best.players or 0)
end

local function affixTipKey(tile)
    local familyId = tile.familyId
    if not (familyId and families and families[familyId]) then return nil end
    local held = heldAffix()
    return table.concat({
        familyId,
        highest[familyId] or 0,
        held and held.familyId or "",
        held and held.rank or 0,
        mapped(familyId) and 1 or 0,
        placesSign,
        lootSign(EbonAPI.AffixLoot.Best(familyId)),
    }, ":")
end

local function fillAffixTile(tile, tip)
    local familyId = tile.familyId
    fillAffixTip(tip, familyId, highest[familyId])
    if mapped(familyId) then
        tip:AddLine(L.LOOT_ON_MAP, 0.4, 0.4, 0.4)
        tip:Show()
    end
    showEngravedTip()
end

local AFFIX_TIP = { key = affixTipKey, fill = fillAffixTile, anchor = "ANCHOR_RIGHT" }

local function onTileClick(tile, button)
    if button and button ~= "LeftButton" then return end
    if not tile.familyId then return end
    if not filters.piece then
        local loot = mapped(tile.familyId)
        if loot then ns.AffixMap.Show(loot) end
        return
    end
    local Engrave = ns.AffixEngrave
    local rank = highest[tile.familyId] or 1
    if Engrave.IsOpen() then
        local openFamily, openRank = Engrave.GetFamily()
        if openFamily == tile.familyId and openRank == rank then
            Engrave.Close()
            return
        end
    end
    Engrave.Open(tile.familyId, rank, tile)
end

local function acquireTile(index)
    local tile = view.tiles[index]
    if not tile then
        tile = api:Create("affixTile", view.child, { category = "offensive", equipped = false, bagged = false, text = "", iconSize = Affix.ICON_SIZE })
        tile:EnableMouse(true)
        tile.name:SetWidth(COLUMN_STEP - NAME_MARGIN)
        tile.name:SetHeight(NAME_LINES * NAME_LINE_HEIGHT)
        tile.name:SetWordWrap(true)
        tile.name:SetJustifyH("CENTER")
        tile.name:SetJustifyV("TOP")
        EbonAPI.Tip.bind(tile, AFFIX_TIP)
        tile:HookScript("OnMouseUp", onTileClick)
        view.tiles[index] = tile
    end
    return tile
end

local function acquireHeading(index)
    local heading = view.headings[index]
    if not heading then
        heading = api:Create("heading", view.child, { text = "", width = view.gridW })
        view.headings[index] = heading
    end
    return heading
end

local paintVisible = ns.Lowered(function()
    local top = view.scrollY
    local bottom = top + view.gridH
    local child, tiles, headings = view.child, view.tiles, view.headings
    local tilesUsed, headsUsed = 0, 0

    for index = 1, lineCount do
        local line = lines[index]
        if line.y + line.h >= top and line.y <= bottom then
            if line.label then
                headsUsed = headsUsed + 1
                local heading = acquireHeading(headsUsed)
                if heading.kitText ~= line.label then
                    heading.kitText = line.label
                    heading.spec.text = line.label
                    heading:Refresh()
                end
                put(heading, child, 0, line.y)
                heading:Show()
            else
                local ids, first = line.group.ids, line.first
                for column = 1, line.count do
                    local familyId = ids[first + column - 1]
                    local family = families[familyId]
                    tilesUsed = tilesUsed + 1
                    local tile = acquireTile(tilesUsed)
                    tile.familyId = familyId
                    local rank = highest[familyId]
                    local isEquipped = equippedSet[familyId] == true
                    local isBagged = baggedSet[familyId] == true
                    local icon = family.icon
                    if tile.sId ~= familyId or tile.sRank ~= rank or tile.sEquipped ~= isEquipped
                        or tile.sBagged ~= isBagged or tile.sIcon ~= icon then
                        tile.sId, tile.sRank, tile.sEquipped, tile.sBagged, tile.sIcon = familyId, rank, isEquipped, isBagged, icon
                        local spec = tile.spec
                        spec.category = CATEGORY_KEYS[family.category]
                        spec.icon = icon
                        spec.state = nil
                        spec.equipped = isEquipped
                        spec.bagged = isBagged
                        spec.rank = rank
                        spec.text = familyName(family)
                        tile:Refresh()
                    end
                    put(tile, child, (column - 1) * COLUMN_STEP, line.y)
                    tile:Show()
                end
            end
        end
    end

    for index = tilesUsed + 1, #tiles do
        tiles[index]:Hide()
    end
    for index = headsUsed + 1, #headings do
        headings[index]:Hide()
    end
end)

local function nextLine(y, h, text, group, first, count)
    lineCount = lineCount + 1
    local line = lines[lineCount]
    if not line then
        line = {}
        lines[lineCount] = line
    end
    line.y, line.h, line.label, line.group, line.first, line.count = y, h, text, group, first, count
end

local function layoutLines()
    local y, columns = 0, view.columns
    lineCount = 0
    for index = 1, groupCount do
        local group = groups[index]
        nextLine(y, HEADING_HEIGHT, group.label)
        y = y + HEADING_HEIGHT
        local total = #group.ids
        local first = 1
        while first <= total do
            nextLine(y, ROW_STEP, nil, group, first, min(columns, total - first + 1))
            y = y + ROW_STEP
            first = first + columns
        end
        y = y + GROUP_GAP
    end
    view.total = y
end

local function setScroll(value)
    local limit = max(0, view.total - view.gridH)
    view.scrollY = max(0, min(limit, value))
    view.scroll:SetVerticalScroll(view.scrollY)
end

local function matches(family)
    if needle ~= "" then
        if not find(lower(family.name or ""), needle, 1, true)
            and not find(lower(familyName(family)), needle, 1, true) then
            return false
        end
    end
    if hasCategories and not filters.categories[family.category] then return false end
    if allowed and not allowed[family.category] then return false end
    return true
end

local function nextGroup(text)
    groupCount = groupCount + 1
    local group = groups[groupCount]
    if not group then
        group = { ids = {} }
        groups[groupCount] = group
    end
    group.label = text
    wipe(group.ids)
    return group
end

local function fillGroup(group, classBit)
    local ids, count = group.ids, 0
    for familyId, family in pairs(families) do
        local mask = family.classMask or 0
        local inGroup
        if classBit then
            inGroup = band(mask, classBit) ~= 0
        else
            inGroup = mask == 0
        end
        if inGroup and matches(family) then
            count = count + 1
            ids[count] = familyId
        end
    end
    sort(ids)
    return count > 0
end

local function addClassGroup(class)
    local group = nextGroup(L[class.key])
    if fillGroup(group, class.bit) then return true end
    groupCount = groupCount - 1
    return false
end

local function allowedOn(piece)
    if not piece then return nil end
    local Affixes = EbonAPI.Affixes
    if piece.bag then return (Affixes.EngraveRules(piece.itemLink)) end
    return Affixes.AllowedCategories(SLOTS[SLOT_INDEX[piece.slot]].loc)
end

local function regroup()
    groupCount = 0
    messageText = nil
    allowed = allowedOn(filters.piece)
    needle = lower(filters.search)
    hasCategories = next(filters.categories) ~= nil

    if type(families) ~= "table" then
        messageText = L.AFF_NO_DATA
    elseif next(families) ~= nil then
        local player = CLASS_BY_TOKEN[ns.Class()]
        local chosen
        if filters.myClass then
            chosen = player
        elseif filters.class then
            chosen = CLASS_BY_TOKEN[filters.class]
        end
        local any
        if chosen then
            any = addClassGroup(chosen)
        else
            any = fillGroup(nextGroup(L.AFF_GROUP_ALL))
            if player and addClassGroup(player) then any = true end
        end
        if not any then messageText = L.AFF_NO_RESULT end
    end

    layoutLines()
end

local function readData()
    local Affixes = EbonAPI.Affixes
    families = Affixes.GetFamilies()
    equipped = Affixes.GetEquipped() or EMPTY
    bagged = Affixes.GetBagged() or EMPTY
    dataStale = false
    local learned = Affixes.GetLearned()
    waiting = learned == nil

    wipe(equippedSet)
    wipe(baggedSet)
    wipe(highest)
    wipe(slotsOf)
    placesSign = 0
    for slot = 1, EQUIPPED_LAST do
        local entry = equipped[slot]
        if entry and entry.familyId then
            equippedSet[entry.familyId] = true
            placesSign = placesSign + (entry.familyId * 31 + (entry.rank or 0)) * slot
        end
    end
    for index = 1, #bagged do
        local entry = bagged[index]
        if entry and entry.familyId then
            baggedSet[entry.familyId] = true
            placesSign = placesSign + (entry.familyId * 17 + (entry.rank or 0)) * (index + EQUIPPED_LAST)
        end
    end
    if type(learned) == "table" then
        for index = 1, #learned do
            local item = learned[index]
            local id, rank = item.familyId, item.rank
            if id and rank and (not highest[id] or rank > highest[id]) then
                highest[id] = rank
            end
        end
    end
end

function View.TipSign(familyId)
    if dataStale or not families then readData() end
    local Loot = EbonAPI.AffixLoot
    return placesSign .. ":" .. (highest[familyId] or 0) .. ":" .. lootSign(Loot and Loot.Best(familyId))
end

function View.FillLootTip(tip, loot)
    if loot.tome then return fillTomeTip(tip, loot) end
    if dataStale or not families then readData() end
    return fillAffixTip(tip, loot.familyId, highest[loot.familyId])
end

local function markButton(button)
    EbonAPI.SelectMark.set(button, true, GetItemQualityColor(button.quality or 1))
end

local refreshWorn = ns.Lowered(function(withModel)
    if view.pieceBox then view.pieceBox:Hide() end
    local rows = view.slotRows
    for index = 1, #rows do
        local button = rows[index]
        local texture = GetInventoryItemTexture("player", button.inventorySlot)
        button.spec.icon = texture or button.emptyTexture
        button:Refresh()
        button:SetQuality(texture and GetInventoryItemQuality("player", button.inventorySlot) or nil)
        if button == view.markedButton then markButton(button) end
    end
    if withModel and view.model:IsShown() then
        view.model:SetUnit("player")
    end
end)

local function layoutWorn(height)
    local size = max(8, min(WORN_ICON_MAX, floor((height - WORN_ROWS * WORN_GAP) / (WORN_ROWS + 1))))
    local step = size + WORN_GAP
    local modelHeight = max(1, height - size - WORN_GAP)
    for index = 1, #WORN do
        local def = WORN[index]
        local button = view.slotRows[index]
        button:SetWidth(size)
        button:SetHeight(size)
        local x, y
        if def.column == 1 then
            x = WORN_MARGIN
        elseif def.column == 2 then
            x = PANEL_WIDTH - size
        else
            x = floor((WORN_MARGIN + PANEL_WIDTH - (3 * size + 2 * WORN_GAP)) / 2) + (def.place - 1) * step
        end
        if def.column == 1 or def.column == 2 then
            y = floor((def.row - 1) * (modelHeight - size) / (WORN_ROWS - 1) + 0.5)
        else
            y = height - size
        end
        put(button, view.panel, x, y)
    end
    local model = view.model
    model:ClearAllPoints()
    model:SetPoint("TOPLEFT", view.panel, "TOPLEFT", WORN_MARGIN + step, 0)
    model:SetWidth(max(1, PANEL_WIDTH - WORN_MARGIN - 2 * step))
    model:SetHeight(modelHeight)
end

local function layout()
    local frame = view.frame
    local width, height = frame:GetWidth(), frame:GetHeight()
    if not width or width <= 0 or not height or height <= 0 then
        local parent = frame:GetParent()
        width = parent and parent:GetWidth() or 0
        height = parent and parent:GetHeight() or 0
    end
    if not width or width <= 0 or not height or height <= 0 then return false end
    width, height = floor(width + 0.5), floor(height + 0.5)
    if view.width == width and view.height == height then return false end
    view.width, view.height = width, height
    groupStale = true

    view.panelH = max(1, height - ROWS_TOP)
    view.panel:SetHeight(view.panelH)
    layoutWorn(view.panelH)

    local AffixBag = ns.AffixBag
    local gridX = panelLeft + PANEL_WIDTH + PANEL_GAP
    local available = width - EDGE - AffixBag.WIDTH - PANEL_GAP - gridX
    view.columns = max(1, floor(available / COLUMN_STEP))
    view.gridW = view.columns * COLUMN_STEP
    local bagX = gridX + view.gridW + PANEL_GAP
    put(bag.Frame, frame, bagX, 0)
    bag.Frame:SetSize(width - EDGE - bagX, height)
    bag.Width = width - EDGE - bagX
    bag.Height = height

    local legendY = height - LEGEND_HEIGHT
    view.gridH = max(1, legendY - LEGEND_GAP - GRID_Y)

    put(view.gridTitle, frame, gridX, 9)
    put(view.scroll, frame, gridX, GRID_Y)
    view.scroll:SetWidth(view.gridW)
    view.scroll:SetHeight(view.gridH)
    view.child:SetWidth(view.gridW)
    view.child:SetHeight(max(view.total, view.gridH))
    local headings = view.headings
    for index = 1, #headings do
        headings[index]:SetWidth(view.gridW)
    end
    view.message:SetWidth(view.gridW)
    put(view.message, frame, gridX, GRID_Y + 60)

    put(view.status, frame, gridX, legendY)
    view.status:SetWidth(max(60, bagX - PANEL_GAP - gridX))

    AffixBag.Refresh()
    return true
end

local function updateSelection()
    local piece = filters.piece
    if piece and piece.bag and not Affix.PieceLink(piece) then
        piece, filters.piece, groupStale = nil, nil, true
    end
    if view.selectedPiece == piece then return end
    view.selectedPiece = piece
    hideEngravedTip()
    ns.AffixEngrave.Close()
    local previous = view.markedButton
    if previous then
        EbonAPI.SelectMark.set(previous, false)
        view.markedButton = nil
    end
    if piece and not piece.bag then
        local button = view.slotRows[WORN_INDEX[piece.slot]]
        view.markedButton = button
        markButton(button)
    end
end

local update = ns.Lowered(function(resetScroll)
    if not EbonAPI.Affixes then return end
    layout()
    if not view.gridH then return end

    if readStale then
        readStale = false
        groupStale = true
        readData()
        refreshWorn(false)
        view.status:SetText(families and waiting and L.AFF_WAITING_SERVER or "")
    end
    updateSelection()

    if groupStale then
        groupStale = false
        regroup()
        view.child:SetHeight(max(view.total, view.gridH))
        if messageText then
            view.message:SetText(messageText)
            view.message:Show()
        else
            view.message:Hide()
        end
    end

    setScroll(resetScroll and 0 or view.scrollY)
    paintVisible()
    ns.AffixBag.Refresh()
end)

local function onFilter()
    ns.AffixEngrave.onFilterChanged()
    groupStale = true
    update(true)
end

local function pick(piece)
    filters.piece = piece
    ns.UpgradeZone.SetSlot(piece and not piece.bag and piece.slot or nil)
    onFilter()
end

local function pickSlot(button, mouse)
    local slot = button.inventorySlot
    if mouse ~= "LeftButton" or not SLOT_INDEX[slot] then return end
    local piece = WORN[WORN_INDEX[slot]]
    pick(filters.piece ~= piece and piece or nil)
end

function View.PickBag(entry)
    local piece = filters.piece
    local held = piece and piece.bag
    if entry and held == entry.bag and piece.slot == entry.slot then entry = nil end
    if entry or held then pick(entry) end
end

local function hideTooltip()
    if view.pieceBox then view.pieceBox:Hide() end
end

local function pieceShown()
    return view.pieceBox and view.pieceBox:IsShown() and true or false
end

local pieceBox = ns.Lowered(function()
    local box = view.pieceBox
    if box then return box end
    box = CreateFrame("Frame", nil, view.panel)
    box:EnableMouse(false)
    box:SetFrameLevel(view.model:GetFrameLevel() + 5)
    EbonAPI.Bricks.frame(box, "small")
    local inset = EbonAPI.Bricks.insetOf(box)
    local shade = box:CreateTexture(nil, "BACKGROUND")
    shade:SetPoint("TOPLEFT", box, "TOPLEFT", inset, -inset)
    shade:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -inset, inset)
    shade:SetTexture(0, 0, 0, PIECE_SHADE)
    box.body = CreateFrame("Frame", nil, box)
    box.rows = {}
    box:Hide()
    view.pieceBox = box
    return box
end)

local function pieceRow(box, index)
    local row = box.rows[index]
    if not row then
        local font = index == 1 and "GameTooltipHeaderText" or "GameTooltipText"
        row = { left = label(box.body, "", nil, font), right = label(box.body, "", nil, font, "RIGHT") }
        row.left:SetJustifyV("TOP")
        row.left:SetWordWrap(true)
        row.left:SetNonSpaceWrap(true)
        box.rows[index] = row
    end
    return row
end

local function readPiece(slot)
    GameTooltip:SetOwner(view.panel, "ANCHOR_NONE")
    GameTooltip:SetInventoryItem("player", slot)
    wipe(pieceIcons)
    for index = 1, PIECE_ICONS do
        local texture = named(textureNames, "GameTooltipTexture", index)
        local path = texture and texture:IsShown() and texture:GetTexture()
        if path then
            local _, anchor = texture:GetPoint()
            if anchor then
                pieceIcons[anchor] = "|T" .. path .. ":0|t "
            end
        end
    end
    pieceCount = 0
    for index = 1, GameTooltip:NumLines() do
        local left = named(leftNames, "GameTooltipTextLeft", index)
        local right = named(rightNames, "GameTooltipTextRight", index)
        local text = left:IsShown() and left:GetText() or ""
        local other = right and right:IsShown() and right:GetText() or ""
        if text ~= "" or other ~= "" then
            pieceCount = pieceCount + 1
            local line = pieceLines[pieceCount]
            if not line then
                line = {}
                pieceLines[pieceCount] = line
            end
            local icon = pieceIcons[left]
            line.text = icon and (icon .. text) or text
            line.other = other
            line.blank = other == "" and not find(text, "%S")
            line.r, line.g, line.b = left:GetTextColor()
            if other ~= "" then
                line.r2, line.g2, line.b2 = right:GetTextColor()
            else
                line.r2 = nil
            end
        end
    end
    GameTooltip:Hide()
end

local function fillPiece(box)
    for index = 1, pieceCount do
        local line = pieceLines[index]
        local row = pieceRow(box, index)
        row.left:SetText(line.text)
        row.left:SetTextColor(line.r, line.g, line.b)
        row.left:Show()
        row.right:SetText(line.other)
        if line.r2 then
            row.right:SetTextColor(line.r2, line.g2, line.b2)
        end
        row.right:Show()
    end
    for index = pieceCount + 1, #box.rows do
        box.rows[index].left:Hide()
        box.rows[index].right:Hide()
    end
end

local function stackPiece(box, width)
    local used = 0
    for index = 1, pieceCount do
        local line = pieceLines[index]
        local row = box.rows[index]
        local height = PIECE_BLANK
        if not line.blank then
            local room = width
            row.right:ClearAllPoints()
            if line.other ~= "" then
                row.right:SetPoint("TOPRIGHT", box.body, "TOPRIGHT", 0, -used)
                room = max(1, width - row.right:GetStringWidth() - PIECE_PAIR_GAP)
            end
            row.left:SetWidth(room)
            row.left:ClearAllPoints()
            row.left:SetPoint("TOPLEFT", box.body, "TOPLEFT", 0, -used)
            height = max(row.left:GetStringHeight(), row.right:GetStringHeight())
        end
        used = used + height + PIECE_GAP
    end
    return max(1, used - PIECE_GAP)
end

local function slotKey(self)
    return GetInventoryItemLink("player", self.inventorySlot)
end

local function slotRead(self)
    readPiece(self.inventorySlot)
    if pieceCount == 0 then return nil end
    return true
end

local function slotShow()
    local model = view.model
    local box = pieceBox()
    local width = max(1, model:GetWidth() - 2 * PIECE_PAD)
    local room = max(1, model:GetHeight() - 2 * PIECE_PAD)

    box:ClearAllPoints()
    box:SetPoint("TOPLEFT", model, "TOPLEFT", 0, 0)
    box:SetPoint("TOPRIGHT", model, "TOPRIGHT", 0, 0)
    fillPiece(box)

    local scale, height
    for step = 0, PIECE_STEPS do
        scale = 1 - step * PIECE_STEP
        box.body:SetScale(scale)
        box.body:SetWidth(width / scale)
        height = stackPiece(box, width / scale)
        if height * scale <= room then break end
    end
    box.body:SetHeight(height)
    box.body:ClearAllPoints()
    box.body:SetPoint("TOPLEFT", box, "TOPLEFT", PIECE_PAD / scale, -PIECE_PAD / scale)

    box:SetHeight(min(height * scale + 2 * PIECE_PAD, model:GetHeight()))
    box:Show()
end

local SLOT_TIP = { key = slotKey, fill = slotRead, card = { Show = slotShow, Hide = hideTooltip, IsShown = pieceShown } }

local function bindUnit(self)
    if self:GetWidth() > 0 and self:GetHeight() > 0 then
        self:SetUnit("player")
    end
end

local function buildPanel(frame)
    local title = label(frame, L.AFF_TITLE_PORTES, nil, "GameFontNormalLarge")
    put(title, frame, panelLeft + WORN_MARGIN, 9)

    local panel = CreateFrame("Frame", nil, frame)
    panel:SetWidth(PANEL_WIDTH)
    panel:SetHeight(PANEL_HEIGHT)
    put(panel, frame, panelLeft, ROWS_TOP)
    view.panel, view.panelH = panel, PANEL_HEIGHT

    local model = CreateFrame("PlayerModel", nil, panel)
    model:SetScript("OnShow", bindUnit)
    model:SetScript("OnSizeChanged", bindUnit)
    view.model = model

    view.slotRows = {}
    for index = 1, #WORN do
        local def = WORN[index]
        local _, emptyTexture = GetInventorySlotInfo(def.name)
        local button
        button = api:Create("icon", panel, {
            size = WORN_ICON_MAX,
            icon = emptyTexture,
            onClick = function(_, mouse) pickSlot(button, mouse) end,
        })
        button.inventorySlot = def.slot
        button.emptyTexture = emptyTexture
        EbonAPI.Tip.bind(button, SLOT_TIP)
        view.slotRows[index] = button
    end
end

local function onWheel(_, delta)
    ns.AffixEngrave.Close()
    setScroll(view.scrollY - delta * ROW_STEP)
    paintVisible()
end

local function buildGrid(frame)
    view.gridTitle = label(frame, L.AFF_TITLE_AFFIXES, nil, "GameFontNormalLarge")
    view.status = label(frame, "", 100, "GameFontDisableSmall")
    view.status:SetHeight(12)

    local scroll = CreateFrame("ScrollFrame", nil, frame)
    local child = CreateFrame("Frame", nil, scroll)
    scroll:SetScrollChild(child)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", onWheel)
    view.scroll, view.child = scroll, child

    view.message = label(frame, "", 100, "GameFontDisable", "CENTER")
    view.message:Hide()
end

local function readSearch()
    return filters.search
end

local function writeSearch(text)
    filters.search = text or ""
end

local function readClass()
    return filters.class
end

local function writeClass(token)
    filters.class = token
end

local function readMine()
    return filters.myClass
end

local function writeMine(checked)
    filters.myClass = checked and true or false
end

local function resetFilters()
    filters.search = ""
    filters.class = nil
    filters.myClass = false
    wipe(filters.categories)
    filters.piece = nil
    ns.UpgradeZone.SetSlot(nil)
end

local function filterGroups()
    local classItems = {}
    for index = 1, #CLASSES do
        local class = CLASSES[index]
        classItems[index] = { token = class.token, name = L[class.key] }
    end

    local categoryItems = {}
    for category = 1, 5 do
        categoryItems[category] = {
            key = category,
            icon = CATEGORY_ICONS[category],
            border = CATEGORY_COLORS[category],
            name = L[CATEGORY_TEXT[category]],
            read = function() return filters.categories[category] == true end,
            write = function(checked) filters.categories[category] = checked and true or nil end,
        }
    end

    return {
        { kind = "search", title = L.AFF_SEARCH_LABEL, hint = L.AFF_SEARCH_HINT, read = readSearch, write = writeSearch },
        {
            kind = "classes",
            title = L.AFF_FILTER_CLASS,
            items = classItems,
            read = readClass,
            write = writeClass,
            mine = { text = L.AFF_MY_CLASS_ONLY, read = readMine, write = writeMine },
        },
        { kind = "icons", title = L.AFF_FILTER_CATEGORY, items = categoryItems },
        { kind = "reset", text = L.AFF_RESET_FILTERS, onClick = resetFilters },
    }
end

local function buildFilters(frame)
    local column = ns.FilterColumn.Create(frame, filterGroups(), onFilter, "left")
    column.Frame:ClearAllPoints()
    column.Frame:SetPoint("TOPLEFT", frame, "TOPLEFT", EDGE, 0)
    column.Frame:SetHeight(column.Bottom)
    local zone = ns.UpgradeZone.Create(column.Frame)
    zone:SetPoint("TOPLEFT", column.Frame, "TOPLEFT", 0, -(column.Bottom + ZONE_GAP))
    bag.Frame = CreateFrame("Frame", nil, frame)
    ns.AffixBag.Create(bag)
end

local function visible()
    return view.frame:IsVisible()
end

local function repaint()
    update(false)
end

local function onSize()
    if layout() and families then update(false) end
end

local function onShow()
    refreshWorn(true)
end

local function onHide()
    hideEngravedTip()
    ns.AffixEngrave.Close()
end

local function onAffixes()
    readStale, dataStale = true, true
    dirty()
end

local function onEquip()
    if view.frame:IsVisible() then refreshWorn(true) end
end

local function build(parent)
    local frame = CreateFrame("Frame", nil, parent)
    view.frame = frame
    panelLeft = EDGE + ns.FilterColumn.WIDTH + ns.FilterColumn.GAP

    buildPanel(frame)
    buildGrid(frame)
    buildFilters(frame)

    frame:SetScript("OnSizeChanged", onSize)
    frame:HookScript("OnShow", onShow)
    frame:HookScript("OnHide", onHide)
    layout()

    dirty = ns.Painter("AffixesView", visible, repaint)
    api:On("AFFIXES_CHANGED", onAffixes)
    api:OnEvent("PLAYER_EQUIPMENT_CHANGED", onEquip)
    return frame
end

local function refresh()
    readStale, dataStale = true, true
    update(false)
end

local function hide()
    hideTooltip()
    ns.AffixBag.Hide()
end

local function contentWidth()
    return 2 * EDGE + PANEL_WIDTH + PANEL_GAP + GRID_WIDTH + ns.FilterColumn.WIDTH
end

ns.Shell.Register("affixes", {
    tab = "SHELL_TAB_AFFIXES",
    full = true,
    contentWidth = contentWidth,
    build = build,
    refresh = refresh,
    hide = hide,
})
