local _, ns = ...

local UpgradeZone = {}
ns.UpgradeZone = UpgradeZone

local L = ns.L
local api = ns.api
local format, floor, max, min, tonumber = string.format, math.floor, math.max, math.min, tonumber
local concat, wipe = table.concat, wipe
local GetItemInfo, GetItemIcon, GetItemCount = GetItemInfo, GetItemIcon, GetItemCount
local GetInventoryItemLink, GetInventoryItemTexture = GetInventoryItemLink, GetInventoryItemTexture

local WIDTH = 180
local HEIGHT = 330
local REAGENT = 36
local TILE_SIZE = 44
local TILE_GAP = 8
local NAME_WIDTH = WIDTH - TILE_SIZE - TILE_GAP
local GAP = 6
local BUTTON_PAD = 8
local NAME_LINES = 2
local MAX_TIER = 4
local NAME_DELAY = 0.5
local NAME_TRIES = 20
local MILLION = 1000000
local ELLIPSIS = "..."
local QUOTE = "UpgradeZone.quote"
local UPGRADE = "UpgradeZone.upgrade"
local NAMES = "UpgradeZone.names"
local NONE = { none = true }
local CONFIRM = "Upgrade this item to %s?\n\nIt will consume %s. Enchantments, gems and its affix are kept."

UpgradeZone.WIDTH = WIDTH
UpgradeZone.HEIGHT = HEIGHT

local state = { quotes = {} }
local el = { marks = {} }
local words, parts, texts, tierItemSets = {}, {}, {}, {}
local zone, dirty, stale, shownName, shownPrefix, shownCurrent, shownFull, y, scan
local nameTries = 0
local green, red, segmentGap, markWidth
local confirmSlot, confirmTarget

local function tierOf(link)
    if not link then return 0 end
    local id = tonumber(link:match("item:(%d+)"))
    return id and floor(id / MILLION) or 0
end

local function pieceLink()
    return state.slot and GetInventoryItemLink("player", state.slot) or nil
end

function ns.ItemName(id)
    local name = GetItemInfo(id)
    if not name then
        if not scan then
            scan = CreateFrame("GameTooltip", "EbonBuildsUpgradeScan", UIParent, "GameTooltipTemplate")
        end
        scan:SetOwner(UIParent, "ANCHOR_NONE")
        scan:SetHyperlink("item:" .. id)
        scan:Hide()
    end
    return name
end

local function itemName(id)
    local name = ns.ItemName(id)
    if not name then state.missing = true end
    return name
end

local function tokenLabel(id)
    local name = itemName(id) or L.AFF_UPG_MARKS
    local icon = GetItemIcon(id)
    if icon then return "|T" .. icon .. ":16:16:0:0|t " .. name end
    return name
end

local function painted(text, prefix)
    if prefix == "" then return text end
    return prefix .. text .. "|r"
end

local function fitName(fs, name, prefix)
    wipe(words)
    for word in name:gmatch("%S+") do
        words[#words + 1] = word
    end
    fs:SetText("Ag")
    local limit = fs:GetStringHeight() * NAME_LINES + 1
    for count = #words, 1, -1 do
        local shown = concat(words, " ", 1, count)
        if count < #words then shown = shown .. ELLIPSIS end
        local text = painted(shown, prefix)
        fs:SetText(text)
        if fs:GetStringHeight() <= limit then return text end
    end
    return painted(ELLIPSIS, prefix)
end

local function spendText(quote)
    local base = quote.tokenId % MILLION
    local left, seen = quote.needed, 0
    wipe(parts)
    for bracket = quote.bracket, MAX_TIER do
        local token = base + MILLION * bracket
        local have = GetItemCount(token, true) or 0
        seen = seen + have
        local take = min(left, have)
        if take > 0 then
            parts[#parts + 1] = take .. " " .. tokenLabel(token)
            left = left - take
        end
    end
    if left > 0 or seen ~= quote.held then
        return format(L.AFF_UPG_SPEND_FALLBACK, quote.needed, tokenLabel(quote.tokenId))
    end
    return concat(parts, ", ")
end

local function tierLabel(tier)
    local quote = state.quotes[tier]
    return quote and quote.label or format(L.AFF_UPG_TIER, tier)
end

local function tierItems(current)
    local items = tierItemSets[current]
    if not items then
        items = {}
        for tier = 1, MAX_TIER do
            items[tier] = { id = tier, text = ns.K.ROMAN[tier], reached = tier <= current }
        end
        tierItemSets[current] = items
    end
    return items
end

local function setText(element, text)
    if element.spec.text ~= text then
        element.spec.text = text
        element:Refresh()
    end
end

local function show(element, flag)
    if flag then element:Show() else element:Hide() end
end

local function missingQuote(link)
    for tier = tierOf(link) + 1, MAX_TIER do
        if state.quotes[tier] == nil then return true end
    end
    return false
end

local function quoteDone(ok)
    if ok then return end
    local link = pieceLink()
    if link and missingQuote(link) then
        state.result = L.AFF_UPG_NO_REPLY
        dirty()
    end
end

local function requestQuotes()
    wipe(state.quotes)
    ns.Request.Drop(QUOTE)
    local link = pieceLink()
    if not link then return end
    local current = tierOf(link)
    for tier = current + 1, MAX_TIER do
        EbonAPI.Actions.QueryLegendaryUpgrade(255, state.slot - 1, tier)
    end
    if current < MAX_TIER then ns.Request.Open(QUOTE, quoteDone) end
end

local function onQuoteReply(payload)
    local link = pieceLink()
    if type(payload) ~= "table" or not link then return end
    if payload.none then
        for tier = tierOf(link) + 1, MAX_TIER do
            if state.quotes[tier] == nil then state.quotes[tier] = NONE end
        end
    else
        local tier = tonumber(payload.bracket)
        local piece = tonumber(link:match("item:(%d+)"))
        if tier and piece and payload.nextEntry % MILLION == piece % MILLION then
            state.quotes[tier] = payload
        end
    end
    if not missingQuote(link) then ns.Request.Close(QUOTE, true) end
    dirty()
end

local function upgradeDone(ok, payload)
    if not ok then
        state.result = L.AFF_UPG_NO_REPLY
    elseif type(payload) == "table" and payload.ok then
        state.result = L.AFF_UPG_DONE
        requestQuotes()
    elseif type(payload) == "table" and payload.pattern == "anvilTooFar" then
        state.result = red .. L.AFF_UPG_TOO_FAR .. "|r"
    else
        state.result = type(payload) == "table" and payload.reason or L.AFF_UPG_FAILED
    end
    dirty()
end

local function sendUpgrade()
    local slot, target = confirmSlot, confirmTarget
    if ns.Request.Pending(UPGRADE) or state.slot ~= slot then return end
    local sent = EbonAPI.Actions.UpgradeLegendary(255, slot - 1, target)
    if not (sent and sent.sent) then
        state.result = L.AFF_UPG_NO_REPLY
        dirty()
        return
    end
    ns.Request.Open(UPGRADE, upgradeDone)
    state.result = nil
    dirty()
end

local function onUpgradeReply(payload)
    ns.Request.Close(UPGRADE, true, payload)
end

local function countText(quote)
    if quote.held >= quote.needed then
        return green .. quote.held .. "/" .. quote.needed .. "|r"
    end
    return (quote.held > 0 and green or red) .. quote.held .. "|r" .. red .. "/" .. quote.needed .. "|r"
end

local function engrave()
    local slot, target = state.slot, state.target
    local quote = target and state.quotes[target]
    if ns.Request.Pending(UPGRADE) or not slot or not quote or quote.none or quote.held < quote.needed then
        return
    end
    confirmSlot, confirmTarget = slot, target
    api:Confirm(format(EbonAPI.Ebonhold.Text(CONFIRM), tierLabel(target), spendText(quote)), sendUpgrade)
end

local function onChoice(id)
    if id > tierOf(pieceLink()) then state.target = id end
    dirty()
end

local function onEquipmentChanged()
    if not zone:IsVisible() then
        stale = true
        return
    end
    if state.slot then requestQuotes() end
    dirty()
end

local function onShow()
    if stale then
        stale = false
        if state.slot then requestQuotes() end
    end
    dirty()
end

local function onAffixesChanged()
    dirty()
end

local function scheduleNames()
    if not state.missing then
        nameTries = 0
        return
    end
    if nameTries >= NAME_TRIES then return end
    nameTries = nameTries + 1
    api:After(NAMES, NAME_DELAY, dirty)
end

local function refusal()
    return red .. L.AFF_UPG_NOT_UPGRADABLE .. "|r"
end

local function blocked(current)
    if current >= MAX_TIER then return false end
    for tier = current + 1, MAX_TIER do
        local quote = state.quotes[tier]
        if not (quote and quote.none) then return false end
    end
    return true
end

local function fillMarks(current)
    for tier = 1, MAX_TIER do
        local quote = state.quotes[tier]
        if tier <= current or (quote and quote.none) then
            texts[tier] = ""
        elseif not quote then
            texts[tier] = "..."
        else
            texts[tier] = countText(quote)
        end
    end
end

local function down(element, gap, x)
    if not element:IsShown() then return end
    element:ClearAllPoints()
    element:SetPoint("TOPLEFT", zone, "TOPLEFT", x or 0, -y)
    y = y + element:GetHeight() + gap
end

local function beside(icon, text, size)
    icon:ClearAllPoints()
    icon:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, -y)
    text:ClearAllPoints()
    text:SetPoint("LEFT", icon, "RIGHT", TILE_GAP, 0)
    y = y + max(size, text:GetHeight()) + GAP
end

local function layout()
    y = 0
    down(el.title, GAP)
    down(el.empty, GAP)

    if el.tile:IsShown() then beside(el.tile, el.name, TILE_SIZE) end

    down(el.choice, GAP)

    local marks = el.marks
    if el.choice:IsShown() then
        fillMarks(tierOf(pieceLink()))
        local each = floor((WIDTH - segmentGap * 3) / 4)
        local visible = false
        for tier = 1, MAX_TIER do
            local mark = marks[tier]
            setText(mark, texts[tier])
            mark:ClearAllPoints()
            mark:SetPoint("TOPLEFT", el.choice, "BOTTOMLEFT", (tier - 1) * (each + segmentGap), -4)
            show(mark, texts[tier] ~= "")
            visible = visible or texts[tier] ~= ""
        end
        if visible then y = y + marks[1]:GetHeight() + GAP end
    else
        for tier = 1, MAX_TIER do
            marks[tier]:Hide()
        end
    end

    down(el.tierName, GAP)
    down(el.max, GAP)
    if el.reagent:IsShown() then beside(el.reagent, el.mark, REAGENT) end

    down(el.button, GAP)
    down(el.state, GAP)
end

local function finish()
    layout()
    scheduleNames()
end

local function hideTail()
    el.tierName:Hide()
    el.reagent:Hide()
    el.mark:Hide()
    el.button:Hide()
end

local function paint()
    state.missing = false
    local link = pieceLink()
    local current = tierOf(link)
    local piece = link ~= nil

    show(el.empty, piece == false)
    show(el.tile, piece)
    show(el.name, piece)
    show(el.choice, piece)

    if not piece then
        state.target = nil
        hideTail()
        el.max:Hide()
        el.state:Hide()
        finish()
        return
    end

    local icon = GetInventoryItemTexture("player", state.slot)
    if el.tile.spec.icon ~= icon then
        el.tile.spec.icon = icon
        el.tile:Refresh()
    end

    local name, quality = GetItemInfo(link)
    if not name then state.missing = true end
    local colour = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality] or ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[1]
    local prefix = colour and colour.hex or ""
    name = name or link
    if name ~= shownName or prefix ~= shownPrefix then
        shownName, shownPrefix = name, prefix
        el.name.spec.text = fitName(el.name.text, name, prefix)
        el.name:Refresh()
    end

    if current ~= shownCurrent then
        shownCurrent = current
        el.choice:SetItems(tierItems(current))
    end

    if current >= MAX_TIER then
        state.target = nil
    elseif not state.target or state.target <= current then
        state.target = current + 1
    end
    el.choice:SetValue(state.target or current)

    local locked = blocked(current)
    if current >= MAX_TIER or locked then
        show(el.choice, not locked)
        hideTail()
        show(el.max, not locked)
        local text = state.result or (locked and refusal()) or ""
        setText(el.state, text)
        show(el.state, text ~= "")
        finish()
        return
    end

    local target = state.target
    local quote = state.quotes[target]
    local label = tierLabel(target)
    local arrived = quote ~= nil and not quote.none
    local payable = arrived and quote.held >= quote.needed

    el.max:Hide()
    el.tierName:Show()
    el.button:Show()
    show(el.reagent, arrived)
    show(el.mark, arrived)
    setText(el.tierName, label)

    local markName
    if arrived then
        markName = itemName(quote.tokenId) or L.AFF_UPG_MARKS
        local count = countText(quote)
        local spec = el.reagent.spec
        local tokenIcon = GetItemIcon(quote.tokenId)
        if spec.icon ~= tokenIcon or spec.count ~= count or el.reagent.tokenId ~= quote.tokenId then
            spec.icon, spec.count = tokenIcon, count
            el.reagent.tokenId = quote.tokenId
            el.reagent:Refresh()
        end
        setText(el.mark, markName)
    end

    local full = format(L.AFF_UPG_BUTTON, label)
    if full ~= shownFull then
        shownFull = full
        setText(el.button, full)
        if el.button:TextWidth() > WIDTH - 2 * BUTTON_PAD then
            setText(el.button, L.AFF_UPG_BUTTON_SHORT)
        end
    end
    local disabled = ns.Request.Pending(UPGRADE) or not payable
    if el.button.spec.disabled ~= disabled then
        el.button.spec.disabled = disabled
        el.button:Refresh()
    end

    local text = ""
    if state.result then
        text = state.result
    elseif quote and quote.none then
        text = refusal()
    elseif not arrived then
        text = L.AFF_UPG_LOADING
    elseif not payable then
        text = red .. format(L.AFF_UPG_MISSING, quote.needed - quote.held, markName) .. "|r"
    elseif EbonAPI.Toolbelt.Owned("anvil") ~= true then
        text = L.AFF_UPG_AVAILABLE
    end
    setText(el.state, text)
    show(el.state, text ~= "")
    finish()
end

local function isShown()
    return zone ~= nil and zone:IsVisible()
end

dirty = ns.Painter("UpgradeZone", isShown, paint)

local function showTokenTip(self)
    if self.tokenId then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetHyperlink("item:" .. self.tokenId)
        GameTooltip:Show()
    end
end

local function showPieceTip(self)
    if state.slot and GetInventoryItemLink("player", state.slot) then
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetInventoryItem("player", state.slot)
        GameTooltip:Show()
    end
end

local function hideTip()
    GameTooltip:Hide()
end

local function place(key, kind, spec)
    local element = ns.Widgets.Kit(kind, zone, spec)
    element:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, 0)
    el[key] = element
    return element
end

function UpgradeZone.Create(parent)
    if zone then return zone end

    local Affix = ns.Affix
    green, red = Affix.UPGRADE_GREEN, Affix.UPGRADE_RED
    segmentGap = EbonAPI.Bricks.value("widgets.choice.segment.gap")
    markWidth = floor((WIDTH - segmentGap * 3) / 4)

    zone = CreateFrame("Frame", nil, parent)
    zone:SetWidth(WIDTH)
    zone:SetHeight(HEIGHT)

    place("title", "heading", { text = L.AFF_UPG_TITLE, width = WIDTH })
    place("empty", "text", { text = L.AFF_UPG_EMPTY, width = WIDTH })
    place("tile", "icon", { size = TILE_SIZE, icon = ns.K.UNKNOWN_ICON })
    place("name", "text", { text = "", width = NAME_WIDTH }):SetPoint("TOPLEFT", zone, "TOPLEFT", TILE_SIZE + TILE_GAP, 0)
    place("choice", "choice", { shape = "segment", items = tierItems(0), onChange = onChoice }):SetWidth(WIDTH)
    for tier = 1, MAX_TIER do
        local mark = ns.Widgets.Kit("text", zone, { text = "", width = markWidth })
        mark.text:SetJustifyH("CENTER")
        mark:SetPoint("TOPLEFT", el.choice, "BOTTOMLEFT", (tier - 1) * (markWidth + segmentGap), -4)
        el.marks[tier] = mark
    end
    place("tierName", "text", { text = "", width = WIDTH, color = "heading" })
    place("reagent", "icon", { size = REAGENT, icon = ns.K.UNKNOWN_ICON, count = "" })
    place("mark", "text", { text = "", width = WIDTH - REAGENT - TILE_GAP })
    place("button", "button", { text = "", width = WIDTH, disabled = true, onClick = engrave })
    place("max", "text", { text = L.AFF_UPG_MAX, width = WIDTH })
    place("state", "text", { text = "", width = WIDTH })

    el.tierName.text:SetJustifyH("CENTER")
    el.max.text:SetJustifyH("CENTER")
    el.state.text:SetJustifyH("CENTER")

    el.reagent:HookScript("OnEnter", showTokenTip)
    el.reagent:HookScript("OnLeave", hideTip)
    el.tile:EnableMouse(true)
    el.tile:HookScript("OnEnter", showPieceTip)
    el.tile:HookScript("OnLeave", hideTip)

    zone:SetScript("OnShow", onShow)
    api:OnEvent("PLAYER_EQUIPMENT_CHANGED", onEquipmentChanged)
    api:On("AFFIXES_CHANGED", onAffixesChanged)
    EbonAPI.Decoders.subscribe(516, onQuoteReply)
    EbonAPI.Decoders.subscribe(517, onUpgradeReply)

    dirty()
    return zone
end

function UpgradeZone.SetSlot(slot)
    state.slot = slot
    state.target = nil
    state.result = nil
    requestQuotes()
    dirty()
end

function UpgradeZone.Refresh()
    dirty()
end
