local _, ns = ...

local Engrave = {}
ns.AffixEngrave = Engrave

local L = ns.L
local K = ns.K
local Affix = ns.Affix
local api = ns.api
local tonumber, type, match = tonumber, type, string.match
local max, floor, ceil = math.max, math.floor, math.ceil
local GetItemInfo, GetInventoryItemLink, GetMoney = GetItemInfo, GetInventoryItemLink, GetMoney
local GetCoinTextureString = GetCoinTextureString

local WIDTH = 420
local MARGIN = 14
local GROUND = 0.92
local PANE_GAP = 12
local PANE_PAD = 10
local PANE_WIDTH = (WIDTH - 2 * MARGIN - PANE_GAP) / 2
local TEXT_WIDTH = PANE_WIDTH - 2 * PANE_PAD
local ICON_SIZE = Affix.ICON_SIZE
local ICON_BLOCK = ceil(ICON_SIZE) + 4
local LABEL_HEIGHT = 14
local ROW_GAP = 6
local BLOCK_GAP = 12
local EFFECT_MIN = 36
local BUTTON_WIDTH = 140
local MIN_QUALITY = 3
local REQUEST = "AffixEngrave"
local PROPERTY_PATTERN = "^[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:([^:]*)"

local state = {}
local dirty

local function hasForeignRandomProperty(link)
    local property = tonumber(match(link, PROPERTY_PATTERN)) or 0
    if property == 0 then return false end
    if property < 0 then return true end
    return EbonAPI.Affixes.GetByEnchant(property) == nil
end

local function wornSlot()
    return state.slot or ns.AffixesView.GetWornSlot()
end

local function familyName(family, rank)
    return Affix.Title(EbonAPI.Affixes.GetFamilyName(family) or "", rank)
end

local function effectText(family, rank)
    local entry = family.ranks and family.ranks[rank or 1]
    if not entry then return "" end
    return EbonAPI.Affixes.RenderText(entry) or ""
end

local function isLearned(familyId, rank)
    local learned = EbonAPI.Affixes.GetLearned()
    if not learned then return false end
    for i = 1, #learned do
        local entry = learned[i]
        if entry.familyId == familyId and entry.rank == rank then return true end
    end
    return false
end

local function heightOf(field)
    return ceil(field:GetStringHeight() or 0)
end

local function setTile(tile, family, rank, equipped, learned)
    local spec = tile.spec
    spec.category = family and Affix.CATEGORY_KEYS[family.category] or nil
    spec.icon = family and family.icon or nil
    spec.state = nil
    spec.equipped = equipped == true
    spec.bagged = false
    spec.rank = family and learned and rank or nil
    spec.text = ""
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

    window.beforePane:SetHeight(paneHeight)
    window.beforePane:ClearAllPoints()
    window.beforePane:SetPoint("TOPLEFT", window, "TOPLEFT", inset + MARGIN, -y)
    window.beforeEffect:ClearAllPoints()
    window.beforeEffect:SetPoint("TOP", window.beforePane, "TOP", 0, -effectTop)
    window.afterPane:SetHeight(paneHeight)
    window.afterPane:ClearAllPoints()
    window.afterPane:SetPoint("TOPLEFT", window, "TOPLEFT", inset + MARGIN + PANE_WIDTH + PANE_GAP, -y)
    window.afterEffect:ClearAllPoints()
    window.afterEffect:SetPoint("TOP", window.afterPane, "TOP", 0, -effectTop)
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
    else
        local _, _, quality, _, _, _, _, _, location = GetItemInfo(link)
        if (quality or 0) < MIN_QUALITY then
            reason = "AFF_ENGRAVE_NOT_RARE"
        elseif hasForeignRandomProperty(link) then
            reason = "AFF_ENGRAVE_RANDOM"
        elseif not isLearned(familyId, rank) then
            reason = "AFF_ENGRAVE_NOT_LEARNED"
        else
            local allowed = EbonAPI.Affixes.AllowedCategories(location or Affix.SLOT_LOC[slot])
            local worn = EbonAPI.Affixes.GetEquipped()[slot]
            if not (allowed and family and allowed[family.category]) then
                reason = "AFF_ENGRAVE_NOT_ALLOWED"
            elseif worn and worn.familyId == familyId and worn.rank == rank then
                reason = "AFF_ENGRAVE_ALREADY"
            elseif GetMoney() < cost then
                reason = "AFF_ENGRAVE_NO_GOLD"
            end
        end
    end
    return reason, cost
end

local function refresh()
    local window = state.window
    if not window or not state.familyId then return end

    local Affixes = EbonAPI.Affixes
    local families = Affixes.GetFamilies()
    local family = families and families[state.familyId]
    local slot = wornSlot()
    local link = slot and GetInventoryItemLink("player", slot) or nil
    local worn = slot and Affixes.GetEquipped()[slot] or nil
    local wornFamily = worn and worn.familyId and families and families[worn.familyId] or nil
    local paint = EbonAPI.Bricks.paint

    if wornFamily then
        setTile(window.beforeTile, wornFamily, worn.rank, true, true)
        window.beforeName:SetText(familyName(wornFamily, worn.rank))
        window.beforeEffect:SetText(effectText(wornFamily, worn.rank))
    else
        setTile(window.beforeTile, nil)
        window.beforeName:SetText(link and L.AFF_ENGRAVE_NONE or L.AFF_ENGRAVE_NO_PIECE)
        window.beforeEffect:SetText("")
    end
    paint(window.beforeName, "SetTextColor", wornFamily and "heading" or "muted")

    setTile(window.afterTile, family, state.rank, false, family and isLearned(state.familyId, state.rank))
    window.afterName:SetText(family and familyName(family, state.rank) or "")
    window.afterEffect:SetText(family and effectText(family, state.rank) or "")

    local reason, cost = evaluate(families, slot, link)
    local message = state.result or (reason and L[reason]) or ""
    window.costValue:SetText(GetCoinTextureString(cost, 12))
    paint(window.costValue, "SetTextColor", reason == "AFF_ENGRAVE_NO_GOLD" and "danger" or "text")
    window.message:SetText(message)
    paint(window.message, "SetTextColor", state.result and state.success and "success" or "danger")
    window.hasMessage = message ~= ""

    state.canEngrave = reason == nil
    window.button.spec.disabled = reason ~= nil or ns.Request.Pending(REQUEST)
    window.button:Refresh()
    layout(window)
end

local function onDone(ok, payload)
    local result, success = L.AFF_ENGRAVE_NO_REPLY, false
    if ok and type(payload) == "table" then
        if payload.ok then
            result, success = L.AFF_ENGRAVE_DONE, true
        elseif payload.pattern == "anvilTooFar" then
            result = L.AFF_ENGRAVE_TOO_FAR
        else
            result = payload.reason or result
        end
    end
    state.result, state.success = result, success
    refresh()
end

local function onReply(payload)
    ns.Request.Close(REQUEST, true, payload)
end

local function engrave()
    local Request = ns.Request
    if Request.Pending(REQUEST) or not state.canEngrave or not state.window:IsShown() then return end
    local slot = wornSlot()
    local families = EbonAPI.Affixes.GetFamilies()
    local family = families and families[state.familyId]
    local entry = family and family.ranks and family.ranks[state.rank]
    if not (slot and entry and entry.spellId) then return end
    local sent = EbonAPI.Actions.ApplyAffix(entry.spellId, Affix.BAG, slot - 1)
    if not (sent and sent.sent) then
        state.result, state.success = L.AFF_ENGRAVE_NO_REPLY, false
        refresh()
        return
    end
    Request.Open(REQUEST, onDone, K.REPLY_DELAY)
    state.result = nil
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

    local tile = ns.Widgets.Kit("affixTile", frame, { category = "offensive", equipped = false, bagged = false, text = "", iconSize = ICON_SIZE })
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

local function isShown()
    return state.window:IsShown()
end

local function onClose()
    Engrave.Close()
end

local function build()
    local Bricks = EbonAPI.Bricks
    local Kit = ns.Widgets.Kit
    local window = CreateFrame("Frame", nil, UIParent)
    window:SetFrameStrata("DIALOG")
    window:EnableMouse(true)
    window.spec = {}
    Bricks.frame(window, "large", "bg", "border")
    Bricks.ground(window, GROUND)
    window.shadow = Bricks.shadow(window)
    window.inset = Bricks.insetOf(window)
    window:SetWidth(WIDTH + 2 * window.inset)
    window:Hide()
    window:SetClampedToScreen(true)
    Bricks.drag(window)

    local value = EbonAPI.Skins.value
    local close = Bricks.create("close", window)
    close:SetWidth(value("page.close.width"))
    close:SetHeight(value("page.close.size"))
    close:SetPoint("TOPRIGHT", window, "TOPRIGHT", -MARGIN / 2 - window.inset, -MARGIN / 2 - window.inset)
    close:SetLabel(value("page.close.glyph"))
    close.onClick = onClose
    window.close = close

    local reserve = MARGIN + close:GetWidth() + ROW_GAP
    window.title = Kit("heading", window, { text = L.AFF_ENGRAVE_TITLE, width = WIDTH - 2 * reserve })

    pane(window, "before", L.AFF_ENGRAVE_BEFORE)
    pane(window, "after", L.AFF_ENGRAVE_AFTER)

    window.costLabel = Bricks.text(window, "normal", "muted")
    window.costLabel:SetText(L.AFF_ENGRAVE_COST)
    window.costValue = Bricks.text(window, "normal", "text")
    window.costValue:SetPoint("LEFT", window.costLabel, "RIGHT", ROW_GAP, 0)
    window.message = centered(window, "small", "danger", WIDTH - 2 * MARGIN)
    window.button = Kit("button", window, { text = L.AFF_ENGRAVE_BUTTON, disabled = true, minWidth = BUTTON_WIDTH, onClick = engrave })

    state.window = window
    dirty = ns.Painter("AffixEngrave", isShown, refresh)
    api:OnEvent("PLAYER_MONEY", dirty)
    api:On("AFFIXES_CHANGED", dirty)
    EbonAPI.Decoders.subscribe(512, onReply)
    return window
end

function Engrave.Open(familyId, rank, anchorTile, slot)
    if not (familyId and rank) then return end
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
    if state.window then state.window:Hide() end
    state.familyId, state.rank, state.slot = nil, nil, nil
end

function Engrave.IsOpen()
    return state.window ~= nil and state.window:IsShown() and state.familyId ~= nil
end

function Engrave.GetFamily()
    if Engrave.IsOpen() then return state.familyId, state.rank end
    return nil
end

function Engrave.onWornSlotChanged()
    if not Engrave.IsOpen() then return end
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
