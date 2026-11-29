EbonBuilds = EbonBuilds or {}
EbonBuilds.Pe = EbonBuilds.Pe or {}
EbonBuilds.Pe.AffixBag = EbonBuilds.Pe.AffixBag or {}

local AffixBag = EbonBuilds.Pe.AffixBag

local format, floor, max = string.format, math.floor, math.max
local type, ipairs, sort = type, ipairs, table.sort

local ICON_SIZE = 44
local ICON_GAP = 4
local REPLY_DELAY = 5

local EN = {
    AFF_BAG_CLICK = "Click: extract the affix (the item is destroyed)",
    AFF_BAG_CONFIRM = "Destroy %s and learn %s?",
    AFF_BAG_COST = "Cost: %s",
    AFF_BAG_EXTRACT = "Extract",
    AFF_ENGRAVE_NO_REPLY = "No reply from the server.",
}

local state = { icons = {}, entries = {} }

local function T(key)
    local L = EbonBuilds.L
    local value = L and L[key]
    if type(value) ~= "string" or value == key then
        value = EN[key]
    end
    return value or key
end

local function createKit(kind, parent, spec)
    return EbonAPI.Kit.create("EbonBuilds", kind, parent, spec)
end

local function setMessage(text)
    local message = state.message
    if not message then
        return
    end
    text = text or ""
    if message.spec.text ~= text then
        message.spec.text = text
        message:Refresh()
    end
    if text == "" then
        message:Hide()
    else
        message:Show()
    end
end

local function finish(text)
    state.pending = nil
    if state.timer then
        EbonBuilds.Timer.Cancel(state.timer)
    end
    setMessage(text)
end

local function onTimeout()
    if state.pending then
        finish(T("AFF_ENGRAVE_NO_REPLY"))
    end
end

local function arm()
    state.timer = state.timer or EbonBuilds.Timer.New("AffixBag")
    EbonBuilds.Timer.Arm(state.timer, REPLY_DELAY, onTimeout)
end

local function accept()
    local target = state.target
    state.target = nil
    if not target then
        return
    end
    if GetContainerItemLink(target.bag, target.slot) ~= target.itemLink then
        AffixBag.Refresh()
        return
    end
    local bag, slot = EbonAPI.Affixes.ServerPosition(target.bag, target.slot)
    local sent = EbonAPI.Actions.ExtractAffix(bag, slot)
    if not (sent and sent.sent) then
        setMessage(T("AFF_ENGRAVE_NO_REPLY"))
        return
    end
    state.pending = "result"
    arm()
end

local function onInfo(payload)
    if state.pending ~= "cost" then
        return
    end
    local target = state.target
    finish(nil)
    if not (target and type(payload) == "table") then
        return
    end
    local info = EbonAPI.Affixes.GetFromLink(target.itemLink)
    local name = ITEM_QUALITY_COLORS[2].hex .. ((info and info.name) or "") .. "|r"
    local text = format(T("AFF_BAG_CONFIRM"), target.itemLink, name)
        .. "\n" .. format(T("AFF_BAG_COST"), GetCoinTextureString(payload.cost or 0, 12))
    EbonAPI.Kit.openDialog({
        owner = "EbonBuilds",
        text = text,
        accept = T("AFF_BAG_EXTRACT"),
        cancel = CANCEL,
        onAccept = accept,
        onCancel = function() state.target = nil end,
    })
end

local function onResult(payload)
    if state.pending ~= "result" then
        return
    end
    if type(payload) == "table" and payload.ok then
        finish(nil)
    else
        finish(type(payload) == "table" and payload.reason or T("AFF_ENGRAVE_NO_REPLY"))
    end
end

local function onClick(icon)
    if state.pending then
        return
    end
    local entry = icon.entry
    if not entry then
        return
    end
    setMessage(nil)
    state.target = { bag = entry.bag, slot = entry.slot, itemLink = entry.itemLink, enchantId = entry.enchantId }
    local bag, slot = EbonAPI.Affixes.ServerPosition(entry.bag, entry.slot)
    local sent = EbonAPI.Actions.QueryExtractionCost(bag, slot)
    if not (sent and sent.sent) then
        state.target = nil
        setMessage(T("AFF_ENGRAVE_NO_REPLY"))
        return
    end
    state.pending = "cost"
    arm()
end

local function onEnter(icon)
    local entry = icon.entry
    if not entry then
        return
    end
    GameTooltip:SetOwner(icon, "ANCHOR_LEFT")
    GameTooltip:SetBagItem(entry.bag, entry.slot)
    GameTooltip:AddLine(T("AFF_BAG_CLICK"), HIGHLIGHT_FONT_COLOR.r, HIGHLIGHT_FONT_COLOR.g, HIGHLIGHT_FONT_COLOR.b)
    GameTooltip:Show()
end

local function onLeave()
    GameTooltip:Hide()
end

local function getIcon(index)
    local icon = state.icons[index]
    if icon then
        return icon
    end
    icon = createKit("icon", state.column.Frame, { size = ICON_SIZE, onClick = onClick })
    icon:HookScript("OnEnter", onEnter)
    icon:HookScript("OnLeave", onLeave)
    state.icons[index] = icon
    return icon
end

local function sorter(a, b)
    if a.unknown ~= b.unknown then
        return a.unknown
    end
    if a.bag ~= b.bag then
        return a.bag < b.bag
    end
    return a.slot < b.slot
end

function AffixBag.Create(column)
    state.column = column
    local message = createKit("text", column.Frame, { text = "", width = EbonBuilds.Pe.FilterColumn.WIDTH - 2 * EbonBuilds.Pe.FilterColumn.PAD })
    message:Hide()
    state.message = message
    if not state.subscribed then
        state.subscribed = true
        EbonAPI.Decoders.subscribe(510, onResult)
        EbonAPI.Decoders.subscribe(511, onInfo)
    end
    AffixBag.Refresh()
end

function AffixBag.Refresh()
    local column = state.column
    if not column or not column.Frame then
        return
    end
    local FilterColumn = EbonBuilds.Pe.FilterColumn
    local pad = FilterColumn.PAD
    local inner = FilterColumn.WIDTH - 2 * pad
    local top = column.Bottom or 0
    local available = (column.Height or 0) - top - pad

    local Affixes = EbonAPI.Affixes
    local entries = state.entries
    for i = #entries, 1, -1 do
        entries[i] = nil
    end
    for _, piece in ipairs(Affixes.GetBagged() or {}) do
        piece.unknown = not Affixes.IsLearned(piece.enchantId)
        entries[#entries + 1] = piece
    end
    sort(entries, sorter)

    local columns = max(1, floor((inner + ICON_GAP) / (ICON_SIZE + ICON_GAP)))
    local rows = max(0, floor((available + ICON_GAP) / (ICON_SIZE + ICON_GAP)))
    local capacity = columns * rows
    local used = math.min(#entries, capacity)
    local margin = floor((inner - (columns * ICON_SIZE + (columns - 1) * ICON_GAP)) / 2)

    for index = 1, used do
        local entry = entries[index]
        local icon = getIcon(index)
        local row, col = floor((index - 1) / columns), (index - 1) % columns
        icon.entry = entry
        icon.spec.icon = (select(10, GetItemInfo(entry.itemLink))) or (GetContainerItemInfo(entry.bag, entry.slot))
        icon:Refresh()
        icon:SetQuality((select(3, GetItemInfo(entry.itemLink))))
        icon:ClearAllPoints()
        icon:SetPoint("TOPLEFT", column.Frame, "TOPLEFT", pad + margin + col * (ICON_SIZE + ICON_GAP), -(top + row * (ICON_SIZE + ICON_GAP)))
        icon:Show()
    end
    for index = used + 1, #state.icons do
        state.icons[index].entry = nil
        state.icons[index]:Hide()
    end

    local message = state.message
    if message then
        local usedRows = math.ceil(used / columns)
        message:SetWidth(inner)
        message:ClearAllPoints()
        message:SetPoint("TOPLEFT", column.Frame, "TOPLEFT", pad, -(top + usedRows * (ICON_SIZE + ICON_GAP)))
    end
end

function AffixBag.Hide()
    GameTooltip:Hide()
    if state.target and not state.pending then
        EbonAPI.Kit.closeDialog(false)
    end
    state.target = nil
end
