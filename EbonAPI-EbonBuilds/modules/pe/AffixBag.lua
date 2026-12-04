EbonBuilds = EbonBuilds or {}
EbonBuilds.Pe = EbonBuilds.Pe or {}
EbonBuilds.Pe.AffixBag = EbonBuilds.Pe.AffixBag or {}

local AffixBag = EbonBuilds.Pe.AffixBag

local format, floor, max = string.format, math.floor, math.max
local type, ipairs, sort = type, ipairs, table.sort

local ICON_SIZE = 44
local ICON_GAP = 4
local REPLY_DELAY = 5
local TITLE_Y = 9
local ROMAN = { "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X" }

AffixBag.WIDTH = 2 * ICON_SIZE + ICON_GAP + 2 * EbonBuilds.Pe.FilterColumn.PAD

local EN = {
    AFF_BAG_CLICK = "Click: extract the affix (the item is destroyed)",
    AFF_BAG_CONFIRM = "Destroy %s and learn %s?",
    AFF_BAG_COST = "Cost: %s",
    AFF_BAG_EXTRACT = "Extract",
    AFF_BAG_TITLE = "Extraction",
    AFF_BAG_TIP = "Bag pieces whose affix you can extract.",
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

local createKit = EbonBuilds.MakeKit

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

local function markTarget()
    local target = state.marked
    for _, icon in ipairs(state.icons) do
        local entry = icon.entry
        local chosen = entry ~= nil and target ~= nil and entry.bag == target.bag and entry.slot == target.slot
        if chosen then
            EbonAPI.SelectMark.set(icon, true, GetItemQualityColor(select(3, GetItemInfo(entry.itemLink)) or 1))
        else
            EbonAPI.SelectMark.set(icon, false)
        end
    end
end

local function unmark()
    state.marked = nil
    markTarget()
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
        unmark()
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
        unmark()
        return
    end
    if GetContainerItemLink(target.bag, target.slot) ~= target.itemLink then
        unmark()
        AffixBag.Refresh()
        return
    end
    local bag, slot = EbonAPI.Affixes.ServerPosition(target.bag, target.slot)
    local sent = EbonAPI.Actions.ExtractAffix(bag, slot)
    if not (sent and sent.sent) then
        unmark()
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
        unmark()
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
        onCancel = function()
            state.target = nil
            unmark()
        end,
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
    unmark()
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
    state.marked = state.target
    markTarget()
    local bag, slot = EbonAPI.Affixes.ServerPosition(entry.bag, entry.slot)
    local sent = EbonAPI.Actions.QueryExtractionCost(bag, slot)
    if not (sent and sent.sent) then
        state.target = nil
        unmark()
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

local function onTitleEnter(title)
    GameTooltip:SetOwner(title, "ANCHOR_LEFT")
    GameTooltip:SetText(T("AFF_BAG_TIP"), 1, 1, 1, 1, true)
    GameTooltip:Show()
end

local function onWheel(scroll, delta)
    local value = scroll:GetVerticalScroll() - delta * (ICON_SIZE + ICON_GAP)
    scroll:SetVerticalScroll(max(0, math.min(scroll:GetVerticalScrollRange(), value)))
end

local function getIcon(index)
    local icon = state.icons[index]
    if icon then
        return icon
    end
    icon = createKit("icon", state.content, { size = ICON_SIZE, onClick = onClick })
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
    local pad = EbonBuilds.Pe.FilterColumn.PAD
    local inner = AffixBag.WIDTH - 2 * pad

    local scroll = CreateFrame("ScrollFrame", nil, column.Frame)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetWidth(AffixBag.WIDTH)
    scroll:SetScrollChild(content)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", onWheel)
    state.scroll, state.content = scroll, content

    local title = createKit("heading", column.Frame, { text = T("AFF_BAG_TITLE"), width = inner })
    title:ClearAllPoints()
    title:SetPoint("TOPLEFT", column.Frame, "TOPLEFT", pad, -TITLE_Y)
    title:EnableMouse(true)
    title:HookScript("OnEnter", onTitleEnter)
    title:HookScript("OnLeave", onLeave)
    state.title = title

    local message = createKit("text", content, { text = "", width = inner })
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
    local width = column.Width or AffixBag.WIDTH
    local inner = width - 2 * pad
    local top = column.Bottom or 0
    local visible = max(1, (column.Height or 0) - top - pad)
    local step = ICON_SIZE + ICON_GAP

    state.scroll:ClearAllPoints()
    state.scroll:SetPoint("TOPLEFT", column.Frame, "TOPLEFT", 0, -top)
    state.scroll:SetSize(width, visible)
    state.content:SetWidth(width)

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

    local columns = max(1, floor((inner + ICON_GAP) / step))
    local used = #entries
    local rows = math.ceil(used / columns)
    state.title.spec.text = format("%s (%d)", T("AFF_BAG_TITLE"), used)
    state.title.spec.width = inner
    state.title:Refresh()
    local margin = floor((inner - (columns * ICON_SIZE + (columns - 1) * ICON_GAP)) / 2)

    for index = 1, used do
        local entry = entries[index]
        local icon = getIcon(index)
        local row, col = floor((index - 1) / columns), (index - 1) % columns
        icon.entry = entry
        icon.spec.icon = (select(10, GetItemInfo(entry.itemLink))) or (GetContainerItemInfo(entry.bag, entry.slot))
        local info = Affixes.GetFromLink(entry.itemLink)
        icon.spec.count = info and info.rank and (ROMAN[info.rank] or info.rank) or nil
        icon:Refresh()
        icon:SetQuality((select(3, GetItemInfo(entry.itemLink))))
        icon:ClearAllPoints()
        icon:SetPoint("TOPLEFT", state.content, "TOPLEFT", pad + margin + col * step, -(row * step))
        icon:Show()
    end
    for index = used + 1, #state.icons do
        state.icons[index].entry = nil
        state.icons[index]:Hide()
    end
    markTarget()

    local message = state.message
    if message then
        message:SetWidth(inner)
        message:ClearAllPoints()
        message:SetPoint("TOPLEFT", state.content, "TOPLEFT", pad, -(rows * step))
    end
    local messageHeight = message and message:IsShown() and message:GetHeight() or 0
    state.content:SetHeight(max(visible, rows * step + messageHeight + pad))
    state.scroll:SetVerticalScroll(math.min(state.scroll:GetVerticalScrollRange(), state.scroll:GetVerticalScroll()))
end

function AffixBag.Hide()
    GameTooltip:Hide()
    if state.target and not state.pending then
        EbonAPI.Kit.closeDialog(false)
    end
    state.target = nil
    markTarget()
end
