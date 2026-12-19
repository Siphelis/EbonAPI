local _, ns = ...

local AffixBag = {}
ns.AffixBag = AffixBag

local L = ns.L
local K = ns.K
local format, floor, max, min, ceil = string.format, math.floor, math.max, math.min, math.ceil
local type, sort, wipe, select = type, table.sort, wipe, select
local GetItemInfo, GetContainerItemInfo, GetContainerItemLink = GetItemInfo, GetContainerItemInfo, GetContainerItemLink
local GetItemQualityColor, GameTooltip = GetItemQualityColor, GameTooltip

local ICON_SIZE = 44
local ICON_GAP = 4
local STEP = ICON_SIZE + ICON_GAP
local PAD = 5
local TITLE_Y = 9
local COST = "AffixBag.cost"
local RESULT = "AffixBag.result"

AffixBag.WIDTH = 2 * ICON_SIZE + ICON_GAP + 2 * PAD

local state = { icons = {}, entries = {} }
local entries = state.entries
local icons = state.icons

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

local function onClick(icon)
    if isPending() then return end
    local entry = icon.entry
    if not entry then return end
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

local function onEnter(icon)
    local entry = icon.entry
    if not entry then return end
    GameTooltip:SetOwner(icon, "ANCHOR_LEFT")
    GameTooltip:SetBagItem(entry.bag, entry.slot)
    GameTooltip:AddLine(L.AFF_BAG_CLICK, HIGHLIGHT_FONT_COLOR.r, HIGHLIGHT_FONT_COLOR.g, HIGHLIGHT_FONT_COLOR.b)
    GameTooltip:Show()
end

local function onLeave()
    GameTooltip:Hide()
end

local function onTitleEnter(title)
    GameTooltip:SetOwner(title, "ANCHOR_LEFT")
    GameTooltip:SetText(L.AFF_BAG_TIP, 1, 1, 1, 1, true)
    GameTooltip:Show()
end

local function onWheel(scroll, delta)
    local value = scroll:GetVerticalScroll() - delta * STEP
    scroll:SetVerticalScroll(max(0, min(scroll:GetVerticalScrollRange(), value)))
end

local function getIcon(index)
    local icon = icons[index]
    if icon then return icon end
    icon = ns.Widgets.Kit("icon", state.content, { size = ICON_SIZE, onClick = onClick })
    icon:HookScript("OnEnter", onEnter)
    icon:HookScript("OnLeave", onLeave)
    icons[index] = icon
    return icon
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

    local title = ns.Widgets.Kit("heading", column.Frame, { text = L.AFF_BAG_TITLE, width = inner })
    title:ClearAllPoints()
    title:SetPoint("TOPLEFT", column.Frame, "TOPLEFT", PAD, -TITLE_Y)
    title:EnableMouse(true)
    title:HookScript("OnEnter", onTitleEnter)
    title:HookScript("OnLeave", onLeave)
    state.title = title

    local message = ns.Widgets.Kit("text", content, { text = "", width = inner })
    message:Hide()
    state.message = message

    EbonAPI.Decoders.subscribe(510, onResult)
    EbonAPI.Decoders.subscribe(511, onInfo)
    AffixBag.Refresh()
end

function AffixBag.Refresh()
    local column = state.column
    if not column or not column.Frame then return end
    local width = column.Width or AffixBag.WIDTH
    local inner = width - 2 * PAD
    local top = column.Bottom or 0
    local visible = max(1, (column.Height or 0) - top - PAD)
    local scroll, content = state.scroll, state.content

    scroll:ClearAllPoints()
    scroll:SetPoint("TOPLEFT", column.Frame, "TOPLEFT", 0, -top)
    scroll:SetSize(width, visible)
    content:SetWidth(width)

    local Affixes = EbonAPI.Affixes
    local roman = K.ROMAN
    wipe(entries)
    local bagged = Affixes.GetBagged()
    if bagged then
        for i = 1, #bagged do
            local piece = bagged[i]
            piece.unknown = not Affixes.IsLearned(piece.enchantId)
            entries[i] = piece
        end
    end
    sort(entries, sorter)

    local columns = max(1, floor((inner + ICON_GAP) / STEP))
    local used = #entries
    local rows = ceil(used / columns)
    local title = state.title
    title.spec.text = format("%s (%d)", L.AFF_BAG_TITLE, used)
    title.spec.width = inner
    title:Refresh()
    local margin = floor((inner - (columns * ICON_SIZE + (columns - 1) * ICON_GAP)) / 2)

    for index = 1, used do
        local entry = entries[index]
        local icon = getIcon(index)
        local row, col = floor((index - 1) / columns), (index - 1) % columns
        local _, _, quality, _, _, _, _, _, _, texture = GetItemInfo(entry.itemLink)
        icon.entry = entry
        icon.spec.icon = texture or (GetContainerItemInfo(entry.bag, entry.slot))
        local info = Affixes.GetFromLink(entry.itemLink)
        icon.spec.count = info and info.rank and (roman[info.rank] or info.rank) or nil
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
end

function AffixBag.Hide()
    GameTooltip:Hide()
    if state.target and not isPending() then
        EbonAPI.Kit.closeDialog(false)
    end
    state.target = nil
    markTarget()
end
