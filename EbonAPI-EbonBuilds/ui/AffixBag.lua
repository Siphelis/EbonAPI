local _, ns = ...

local AffixBag = {}
ns.AffixBag = AffixBag

local L = ns.L
local K = ns.K
local format, floor, max, min, ceil = string.format, math.floor, math.max, math.min, math.ceil
local type, sort, concat, select = type, table.sort, table.concat, select
local GetItemInfo, GetContainerItemInfo, GetContainerItemLink = GetItemInfo, GetContainerItemInfo, GetContainerItemLink
local GetItemQualityColor = GetItemQualityColor

local ICON_SIZE = 44
local ICON_GAP = 4
local STEP = ICON_SIZE + ICON_GAP
local PAD = 5
local MODE_SIZE = 30
local MODE_TOP = 2
local TOP = MODE_TOP + MODE_SIZE + 6
local COST = "AffixBag.cost"
local RESULT = "AffixBag.result"

AffixBag.WIDTH = 2 * ICON_SIZE + ICON_GAP + 2 * PAD

local state = {}
local icons = {}

local function setMessage(text)
    local message = state.message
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
    if state.mode.select then target = ns.AffixesView.GetPiece() end
    local SelectMark = EbonAPI.SelectMark
    for i = 1, #icons do
        local icon = icons[i]
        local entry = icon.entry
        if entry and target and entry.bag == target.bag and entry.slot == target.slot then
            SelectMark.set(icon, true, GetItemQualityColor(select(3, GetItemInfo(entry.itemLink)) or 1))
        else
            SelectMark.set(icon, false)
        end
    end
end

local function unmark()
    state.marked = nil
    markTarget()
end

local function isPending()
    local Request = ns.Request
    return Request.Pending(COST) or Request.Pending(RESULT)
end

local function onResultDone(ok, payload)
    if ok and type(payload) == "table" then
        if payload.ok then
            setMessage(nil)
        else
            setMessage(payload.reason or L.AFF_ENGRAVE_NO_REPLY)
        end
    else
        setMessage(L.AFF_ENGRAVE_NO_REPLY)
    end
    unmark()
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
        setMessage(L.AFF_ENGRAVE_NO_REPLY)
        return
    end
    ns.Request.Open(RESULT, onResultDone, K.REPLY_DELAY)
end

local function decline()
    state.target = nil
    unmark()
end

local function onCostDone(ok, payload)
    local target = state.target
    if not ok then
        setMessage(L.AFF_ENGRAVE_NO_REPLY)
        unmark()
        return
    end
    setMessage(nil)
    if not (target and type(payload) == "table") then
        unmark()
        return
    end
    local info = EbonAPI.Affixes.GetFromLink(target.itemLink)
    local name = ITEM_QUALITY_COLORS[2].hex .. ((info and info.name) or "") .. K.R
    local text = format(L.AFF_BAG_CONFIRM, target.itemLink, name)
        .. "\n" .. format(L.AFF_BAG_COST, GetCoinTextureString(payload.cost or 0, 12))
    ns.api:Dialog({
        text = text,
        accept = L.AFF_BAG_EXTRACT,
        cancel = CANCEL,
        onAccept = accept,
        onCancel = decline,
    })
end

local function onInfo(payload)
    ns.Request.Close(COST, true, payload)
end

local function onResult(payload)
    ns.Request.Close(RESULT, true, payload)
end

local function extract(entry)
    if isPending() then return end
    setMessage(nil)
    local target = { bag = entry.bag, slot = entry.slot, itemLink = entry.itemLink, enchantId = entry.enchantId }
    state.target = target
    state.marked = target
    markTarget()
    local bag, slot = EbonAPI.Affixes.ServerPosition(entry.bag, entry.slot)
    local sent = EbonAPI.Actions.QueryExtractionCost(bag, slot)
    if not (sent and sent.sent) then
        state.target = nil
        unmark()
        setMessage(L.AFF_ENGRAVE_NO_REPLY)
        return
    end
    ns.Request.Open(COST, onCostDone, K.REPLY_DELAY)
end

local function extractable()
    local Affixes = EbonAPI.Affixes
    local pieces = Affixes.GetBagged()
    for i = 1, #pieces do
        pieces[i].unknown = not Affixes.IsLearned(pieces[i].enchantId)
    end
    return pieces
end

local MODES = {
    {
        icon = "Interface\\Icons\\INV_Enchant_Disenchant",
        title = "AFF_BAG_EXTRACT", tip = "AFF_BAG_TIP", hint = "AFF_BAG_CLICK",
        list = extractable,
        pick = extract,
    },
    {
        icon = "Interface\\Icons\\Trade_Engraving",
        title = "AFF_ENGRAVE_BUTTON", tip = "AFF_BAG_ENGRAVE_TIP", hint = "AFF_BAG_ENGRAVE_CLICK",
        list = EbonAPI.Affixes.GetEngravable,
        pick = function(entry) ns.AffixesView.PickBag(entry) end,
        select = true,
    },
}
state.mode = MODES[1]

local function onClick(icon)
    if icon.entry then state.mode.pick(icon.entry) end
end

local function cancel()
    if state.target and not isPending() then
        EbonAPI.Kit.closeDialog(false)
    end
    state.target = nil
end

local function setMode(mode)
    if state.mode == mode then return end
    cancel()
    setMessage(nil)
    state.mode = mode
    state.scroll:SetVerticalScroll(0)
    ns.AffixesView.PickBag(nil)
    AffixBag.Refresh()
end

local ICON_TIP = {
    anchor = "ANCHOR_LEFT",
    key = function(icon)
        local entry = icon.entry
        return entry and concat({ state.mode.hint, entry.bag, entry.slot, entry.itemLink }, ":")
    end,
    fill = function(icon, tip)
        local entry = icon.entry
        tip:SetBagItem(entry.bag, entry.slot)
        tip:AddLine(L[state.mode.hint], HIGHLIGHT_FONT_COLOR.r, HIGHLIGHT_FONT_COLOR.g, HIGHLIGHT_FONT_COLOR.b)
    end,
}

local function onWheel(scroll, delta)
    local value = scroll:GetVerticalScroll() - delta * STEP
    scroll:SetVerticalScroll(max(0, min(scroll:GetVerticalScrollRange(), value)))
end

local function getIcon(index)
    local icon = icons[index]
    if icon then return icon end
    icon = ns.Widgets.Kit("icon", state.content, { size = ICON_SIZE, onClick = onClick })
    EbonAPI.Tip.bind(icon, ICON_TIP)
    icons[index] = icon
    return icon
end

local function newButton(parent, mode)
    local button = ns.Widgets.Kit("icon", parent, {
        size = MODE_SIZE, icon = mode.icon, onClick = function() setMode(mode) end,
    })
    ns.Widgets.Tip(button, function(add)
        add(L[mode.title], "title")
        add(L[mode.tip], "text", true)
    end, "ANCHOR_LEFT")
    return button
end

local function sorter(a, b)
    if a.unknown ~= b.unknown then return a.unknown end
    if a.bag ~= b.bag then return a.bag < b.bag end
    return a.slot < b.slot
end

function AffixBag.Create(column)
    state.column = column
    local inner = AffixBag.WIDTH - 2 * PAD

    local scroll = CreateFrame("ScrollFrame", nil, column.Frame)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetWidth(AffixBag.WIDTH)
    scroll:SetScrollChild(content)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", onWheel)
    state.scroll, state.content = scroll, content

    for i = 1, #MODES do
        MODES[i].button = newButton(column.Frame, MODES[i])
    end

    local message = ns.Widgets.Kit("text", content, { text = "", width = inner })
    message:Hide()
    state.message = message

    EbonAPI.Decoders.subscribe(510, onResult)
    EbonAPI.Decoders.subscribe(511, onInfo)
    AffixBag.Refresh()
end

AffixBag.Refresh = ns.Lowered(function()
    local column = state.column
    if not column or not column.Frame then return end
    local width = column.Width or AffixBag.WIDTH
    local inner = width - 2 * PAD
    local visible = max(1, (column.Height or 0) - TOP - PAD)
    local scroll, content = state.scroll, state.content

    scroll:ClearAllPoints()
    scroll:SetPoint("TOPLEFT", column.Frame, "TOPLEFT", 0, -TOP)
    scroll:SetSize(width, visible)
    content:SetWidth(width)

    local entries
    local left = PAD + floor((inner - STEP - MODE_SIZE) / 2)
    for i = 1, #MODES do
        local mode = MODES[i]
        local pieces, button = mode.list(), mode.button
        if mode == state.mode then entries = pieces end
        button.spec.count = #pieces
        button:Refresh()
        ns.FilterColumn.Mark(button, mode == state.mode)
        ns.Widgets.Put(button, column.Frame, left + (i - 1) * STEP, MODE_TOP)
    end
    sort(entries, sorter)

    local columns = max(1, floor((inner + ICON_GAP) / STEP))
    local used = #entries
    local rows = ceil(used / columns)
    local margin = floor((inner - (columns * ICON_SIZE + (columns - 1) * ICON_GAP)) / 2)

    for index = 1, used do
        local entry = entries[index]
        local icon = getIcon(index)
        local row, col = floor((index - 1) / columns), (index - 1) % columns
        local _, _, quality, _, _, _, _, _, _, texture = GetItemInfo(entry.itemLink)
        icon.entry = entry
        icon.spec.icon = texture or (GetContainerItemInfo(entry.bag, entry.slot))
        icon.spec.count = entry.rank and (K.ROMAN[entry.rank] or entry.rank) or nil
        icon:Refresh()
        icon:SetQuality(quality)
        icon:ClearAllPoints()
        icon:SetPoint("TOPLEFT", content, "TOPLEFT", PAD + margin + col * STEP, -(row * STEP))
        icon:Show()
    end
    for index = used + 1, #icons do
        icons[index].entry = nil
        icons[index]:Hide()
    end
    markTarget()

    local message = state.message
    message:SetWidth(inner)
    message:ClearAllPoints()
    message:SetPoint("TOPLEFT", content, "TOPLEFT", PAD, -(rows * STEP))
    local messageHeight = message:IsShown() and message:GetHeight() or 0
    content:SetHeight(max(visible, rows * STEP + messageHeight + PAD))
    scroll:SetVerticalScroll(min(scroll:GetVerticalScrollRange(), scroll:GetVerticalScroll()))
end)

function AffixBag.Hide()
    EbonAPI.Tip.hide()
    cancel()
    markTarget()
end
