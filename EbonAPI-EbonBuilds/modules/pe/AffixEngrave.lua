EbonBuilds = EbonBuilds or {}
EbonBuilds.Pe = EbonBuilds.Pe or {}
EbonBuilds.Pe.AffixEngrave = EbonBuilds.Pe.AffixEngrave or {}

local Engrave = EbonBuilds.Pe.AffixEngrave

local format = string.format
local select, tonumber, type, ipairs = select, tonumber, type, ipairs
local max, floor, ceil = math.max, math.floor, math.ceil

local WIDTH = 420
local MARGIN = 14
local GROUND = 0.92
local PANE_GAP = 12
local PANE_PAD = 10
local PANE_WIDTH = (WIDTH - 2 * MARGIN - PANE_GAP) / 2
local TEXT_WIDTH = PANE_WIDTH - 2 * PANE_PAD
local ICON_SIZE = 46 * 0.8
local ICON_BLOCK = ceil(ICON_SIZE) + 4
local LABEL_HEIGHT = 14
local ROW_GAP = 6
local BLOCK_GAP = 12
local EFFECT_MIN = 36
local BUTTON_WIDTH = 140
local PANES = { "before", "after" }
local BAG = 255
local REPLY_DELAY = 5
local MIN_QUALITY = 3
local ROMAN = { "I", "II", "III", "IV", "V" }
local CATEGORY_KEYS = { "offensive", "defensive", "resource", "utility", "mobility" }

local SLOT_LOC = {
    [1] = "INVTYPE_HEAD", [2] = "INVTYPE_NECK", [3] = "INVTYPE_SHOULDER", [5] = "INVTYPE_CHEST",
    [6] = "INVTYPE_WAIST", [7] = "INVTYPE_LEGS", [8] = "INVTYPE_FEET", [9] = "INVTYPE_WRIST",
    [10] = "INVTYPE_HAND", [11] = "INVTYPE_FINGER", [12] = "INVTYPE_FINGER", [13] = "INVTYPE_TRINKET",
    [14] = "INVTYPE_TRINKET", [15] = "INVTYPE_CLOAK", [16] = "INVTYPE_WEAPON",
    [17] = "INVTYPE_WEAPONOFFHAND", [18] = "INVTYPE_RANGED",
}

local state = {}

local function T(key)
    local L = EbonBuilds.L
    local value = L and L[key]
    if type(value) ~= "string" then
        return key
    end
    return value
end

local createKit = EbonBuilds.MakeKit

local function linkRandomProperty(link)
    if not link then
        return 0
    end
    local index, value = 0, nil
    for part in (link .. ":"):gmatch("([^:]*):") do
        index = index + 1
        if index == 8 then
            value = part
            break
        end
    end
    return value and tonumber(value) or 0
end

local function hasForeignRandomProperty(link)
    local property = linkRandomProperty(link)
    if property == 0 then
        return false
    end
    if property < 0 then
        return true
    end
    return EbonAPI.Affixes.GetByEnchant(property) == nil
end

local function itemQuality(link)
    local quality = select(3, GetItemInfo(link))
    return quality or 0
end

local function equipLocation(link, slot)
    return select(9, GetItemInfo(link)) or SLOT_LOC[slot]
end

local function wornSlot()
    if state.slot then
        return state.slot
    end
    local view = EbonBuilds.Pe.AffixesView
    if view and view.GetWornSlot then
        return view.GetWornSlot()
    end
    return nil
end

local function familyName(family, rank)
    local name = EbonAPI.Affixes.GetFamilyName(family) or ""
    if rank then
        name = format(T("AFF_TIP_TITLE"), name, ROMAN[rank] or tostring(rank))
    end
    return name
end

local function effectText(family, rank)
    local entry = family.ranks and family.ranks[rank or 1]
    if not entry then
        return ""
    end
    return EbonAPI.Affixes.RenderText(entry) or ""
end

local function isLearned(familyId, rank)
    local learned = EbonAPI.Affixes.GetLearned()
    for _, entry in ipairs(learned or {}) do
        if entry.familyId == familyId and entry.rank == rank then
            return true
        end
    end
    return false
end

local function heightOf(field)
    return ceil(field:GetStringHeight() or 0)
end

local function setTile(tile, family, rank, equipped, learned)
    tile.spec.category = family and CATEGORY_KEYS[family.category] or nil
    tile.spec.icon = family and family.icon or nil
    tile.spec.state = nil
    tile.spec.equipped = equipped == true
    tile.spec.bagged = false
    tile.spec.rank = family and learned and rank or nil
    tile.spec.text = ""
    tile:Refresh()
end

local function layout(window)
    local inset = window.inset
    local title, close = window.title, window.close
    local y = inset + MARGIN / 2 + max(0, floor((close:GetHeight() - title:GetHeight()) / 2))

    title:ClearAllPoints()
    title:SetPoint("TOP", window, "TOP", 0, -y)
    y = y + title:GetHeight() + BLOCK_GAP

    local nameHeight = max(heightOf(window.beforeName), heightOf(window.afterName))
    local effectHeight = max(EFFECT_MIN, heightOf(window.beforeEffect), heightOf(window.afterEffect))
    local effectTop = PANE_PAD + LABEL_HEIGHT + ROW_GAP + ICON_BLOCK + ROW_GAP + nameHeight + ROW_GAP
    local paneHeight = effectTop + effectHeight + PANE_PAD

    for index, prefix in ipairs(PANES) do
        local pane = window[prefix .. "Pane"]
        local effect = window[prefix .. "Effect"]
        pane:SetHeight(paneHeight)
        pane:ClearAllPoints()
        pane:SetPoint("TOPLEFT", window, "TOPLEFT", inset + MARGIN + (index - 1) * (PANE_WIDTH + PANE_GAP), -y)
        effect:ClearAllPoints()
        effect:SetPoint("TOP", pane, "TOP", 0, -effectTop)
    end
    y = y + paneHeight + BLOCK_GAP

    local costWidth = window.costLabel:GetStringWidth() + ROW_GAP + window.costValue:GetStringWidth()
    window.costLabel:ClearAllPoints()
    window.costLabel:SetPoint("TOPLEFT", window, "TOPLEFT", floor((window:GetWidth() - costWidth) / 2), -y)
    y = y + heightOf(window.costLabel) + ROW_GAP

    if window.hasMessage then
        window.message:ClearAllPoints()
        window.message:SetPoint("TOP", window, "TOP", 0, -y)
        window.message:Show()
        y = y + heightOf(window.message) + ROW_GAP
    else
        window.message:Hide()
    end
    y = y + BLOCK_GAP - ROW_GAP

    window.button:ClearAllPoints()
    window.button:SetPoint("TOP", window, "TOP", 0, -y)
    window:SetHeight(y + window.button:GetHeight() + MARGIN + inset)
end

local function evaluate(families, slot, link)
    local familyId, rank = state.familyId, state.rank
    local family = families and families[familyId]
    local entry = family and family.ranks and family.ranks[rank]
    local cost = entry and entry.applyCost or 0
    local reason

    if not link then
        reason = "AFF_ENGRAVE_NO_PIECE"
    elseif itemQuality(link) < MIN_QUALITY then
        reason = "AFF_ENGRAVE_NOT_RARE"
    elseif hasForeignRandomProperty(link) then
        reason = "AFF_ENGRAVE_RANDOM"
    elseif not isLearned(familyId, rank) then
        reason = "AFF_ENGRAVE_NOT_LEARNED"
    else
        local allowed = EbonAPI.Affixes.AllowedCategories(equipLocation(link, slot))
        local worn = EbonAPI.Affixes.GetEquipped()[slot]
        if not (allowed and family and allowed[family.category]) then
            reason = "AFF_ENGRAVE_NOT_ALLOWED"
        elseif worn and worn.familyId == familyId and worn.rank == rank then
            reason = "AFF_ENGRAVE_ALREADY"
        elseif GetMoney() < cost then
            reason = "AFF_ENGRAVE_NO_GOLD"
        end
    end
    return reason, cost
end

local function refresh()
    local window = state.window
    if not window or not state.familyId then
        return
    end

    local Affixes = EbonAPI.Affixes
    local families = Affixes.GetFamilies()
    local family = families and families[state.familyId]
    local slot = wornSlot()
    local link = slot and GetInventoryItemLink("player", slot) or nil
    local worn = slot and Affixes.GetEquipped()[slot] or nil
    local wornFamily = worn and worn.familyId and families and families[worn.familyId] or nil
    local learned = family and isLearned(state.familyId, state.rank)

    local paint = EbonAPI.Bricks.paint

    if wornFamily then
        setTile(window.beforeTile, wornFamily, worn.rank, true, true)
        window.beforeName:SetText(familyName(wornFamily, worn.rank))
        window.beforeEffect:SetText(effectText(wornFamily, worn.rank))
    else
        setTile(window.beforeTile, nil)
        window.beforeName:SetText(link and T("AFF_ENGRAVE_NONE") or T("AFF_ENGRAVE_NO_PIECE"))
        window.beforeEffect:SetText("")
    end
    paint(window.beforeName, "SetTextColor", wornFamily and "heading" or "muted")

    setTile(window.afterTile, family, state.rank, false, learned)
    window.afterName:SetText(family and familyName(family, state.rank) or "")
    window.afterEffect:SetText(family and effectText(family, state.rank) or "")

    local reason, cost = evaluate(families, slot, link)
    local message = state.result or (reason and T(reason)) or ""
    window.costValue:SetText(GetCoinTextureString(cost, 12))
    paint(window.costValue, "SetTextColor", reason == "AFF_ENGRAVE_NO_GOLD" and "danger" or "text")
    window.message:SetText(message)
    paint(window.message, "SetTextColor", state.result and state.success and "success" or "danger")
    window.hasMessage = message ~= ""

    state.canEngrave = reason == nil
    window.button.spec.disabled = (reason ~= nil) or state.pending == true
    window.button:Refresh()
    layout(window)
end

local function finish(result, success)
    state.pending = false
    state.result, state.success = result, success == true
    if state.timer then
        EbonBuilds.Timer.Cancel(state.timer)
    end
    refresh()
end

local function onReply(payload)
    if not state.pending then
        return
    end
    if type(payload) == "table" and payload.ok then
        finish(T("AFF_ENGRAVE_DONE"), true)
    elseif type(payload) == "table" and payload.pattern == "anvilTooFar" then
        finish(T("AFF_ENGRAVE_TOO_FAR"))
    else
        finish(type(payload) == "table" and payload.reason or T("AFF_ENGRAVE_NO_REPLY"))
    end
end

local function onTimeout()
    if state.pending then
        finish(T("AFF_ENGRAVE_NO_REPLY"))
    end
end

local function engrave()
    if state.pending or not state.canEngrave or not state.window or not state.window:IsShown() then
        return
    end
    local slot = wornSlot()
    local families = EbonAPI.Affixes.GetFamilies()
    local family = families and families[state.familyId]
    local entry = family and family.ranks and family.ranks[state.rank]
    if not (slot and entry and entry.spellId) then
        return
    end
    local sent = EbonAPI.Actions.ApplyAffix(entry.spellId, BAG, slot - 1)
    if not (sent and sent.sent) then
        state.result, state.success = T("AFF_ENGRAVE_NO_REPLY"), false
        refresh()
        return
    end
    state.pending = true
    state.result = nil
    state.timer = state.timer or EbonBuilds.Timer.New("AffixEngrave")
    EbonBuilds.Timer.Arm(state.timer, REPLY_DELAY, onTimeout)
    refresh()
end

local function centered(parent, role, color, width)
    local field = EbonAPI.Bricks.text(parent, role, color)
    field:SetWidth(width)
    field:SetJustifyH("CENTER")
    field:SetJustifyV("TOP")
    return field
end

local function pane(window, prefix, label)
    local Bricks = EbonAPI.Bricks
    local frame = CreateFrame("Frame", nil, window)
    frame:SetWidth(PANE_WIDTH)
    Bricks.frame(frame, "small", "card", "borderDim")

    local tile = createKit("affixTile", frame, { category = "offensive", equipped = false, bagged = false, text = "", iconSize = ICON_SIZE })
    tile:ClearAllPoints()
    tile:SetPoint("TOP", frame, "TOP", 0, -(PANE_PAD + LABEL_HEIGHT + ROW_GAP))

    local front = CreateFrame("Frame", nil, frame)
    front:SetAllPoints(frame)
    front:SetFrameLevel(tile:GetFrameLevel() + 1)

    local title = centered(front, "small", "muted", TEXT_WIDTH)
    title:SetPoint("TOP", frame, "TOP", 0, -PANE_PAD)
    title:SetText(label)

    local name = centered(front, "normal", "heading", TEXT_WIDTH)
    name:SetPoint("TOP", frame, "TOP", 0, -(PANE_PAD + LABEL_HEIGHT + ROW_GAP + ICON_BLOCK + ROW_GAP))

    window[prefix .. "Pane"], window[prefix .. "Tile"] = frame, tile
    window[prefix .. "Name"], window[prefix .. "Effect"] = name, centered(front, "small", "text", TEXT_WIDTH)
end

local function refreshIfShown()
    if state.window and state.window:IsShown() then
        refresh()
    end
end

local function build()
    local window = CreateFrame("Frame", nil, UIParent)
    window:SetFrameStrata("DIALOG")
    window:EnableMouse(true)
    window.spec = {}
    EbonAPI.Bricks.frame(window, "large", "bg", "border")
    EbonAPI.Bricks.ground(window, GROUND)
    window.shadow = EbonAPI.Bricks.shadow(window)
    window.inset = EbonAPI.Bricks.insetOf(window)
    window:SetWidth(WIDTH + 2 * window.inset)
    window:Hide()
    window:SetClampedToScreen(true)
    EbonAPI.Bricks.drag(window)

    local value = EbonAPI.Skins.value
    local close = EbonAPI.Bricks.create("close", window)
    close:SetWidth(value("page.close.width"))
    close:SetHeight(value("page.close.size"))
    close:SetPoint("TOPRIGHT", window, "TOPRIGHT", -MARGIN / 2 - window.inset, -MARGIN / 2 - window.inset)
    close:SetLabel(value("page.close.glyph"))
    close.onClick = function()
        Engrave.Close()
    end
    window.close = close

    local reserve = MARGIN + close:GetWidth() + ROW_GAP
    window.title = createKit("heading", window, { text = T("AFF_ENGRAVE_TITLE"), width = WIDTH - 2 * reserve })

    pane(window, "before", T("AFF_ENGRAVE_BEFORE"))
    pane(window, "after", T("AFF_ENGRAVE_AFTER"))

    window.costLabel = EbonAPI.Bricks.text(window, "normal", "muted")
    window.costLabel:SetText(T("AFF_ENGRAVE_COST"))
    window.costValue = EbonAPI.Bricks.text(window, "normal", "text")
    window.costValue:SetPoint("LEFT", window.costLabel, "RIGHT", ROW_GAP, 0)
    window.message = centered(window, "small", "danger", WIDTH - 2 * MARGIN)
    window.button = createKit("button", window, { text = T("AFF_ENGRAVE_BUTTON"), disabled = true, minWidth = BUTTON_WIDTH, onClick = engrave })

    window:RegisterEvent("PLAYER_MONEY")
    window:SetScript("OnEvent", refreshIfShown)

    EbonAPI.Decoders.subscribe(512, onReply)
    EbonAPI:On("AFFIXES_CHANGED", refreshIfShown)

    state.window = window
    return window
end

function Engrave.Open(familyId, rank, anchorTile, slot)
    if not (familyId and rank) then
        return
    end
    local window = state.window or build()
    state.familyId, state.rank, state.result = familyId, rank, nil
    state.slot = slot
    window:ClearAllPoints()
    if anchorTile then
        window:SetPoint("TOPLEFT", anchorTile, "TOPRIGHT", 8, 0)
    else
        window:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
    window:Show()
    refresh()
end

function Engrave.Close()
    if state.window then
        state.window:Hide()
    end
    state.familyId, state.rank, state.slot = nil, nil, nil
end

function Engrave.IsOpen()
    return state.window ~= nil and state.window:IsShown() and state.familyId ~= nil
end

function Engrave.GetFamily()
    if Engrave.IsOpen() then
        return state.familyId, state.rank
    end
    return nil
end

function Engrave.onWornSlotChanged()
    if not Engrave.IsOpen() then
        return
    end
    state.slot = nil
    if wornSlot() then
        state.result = nil
        refresh()
    else
        Engrave.Close()
    end
end

function Engrave.onFilterChanged()
    Engrave.Close()
end
