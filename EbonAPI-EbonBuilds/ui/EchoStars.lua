local _, ns = ...

local L = ns.L
local EbonAPI = EbonAPI
local GameTooltip = GameTooltip
local format, match, concat, tonumber = string.format, string.match, table.concat, tonumber
local abs, ceil = math.abs, math.ceil

local TIP_SIZE, TIP_GAP = 12, 1
local CARD_SIZE, CARD_GAP, CARD_DROP = 14, 2, -12
local SPACER = "|TInterface\\AddOns\\ProjectEbonhold\\modules\\collections\\Interface\\Common\\spacer:%d:%d|t"

local ITEM_TIPS = { GameTooltip, ItemRefTooltip }

local rowWidth, spacerWidth, interest
local tipRows = {}
local annotated = false
local cards, cardCount = {}, -1
local cardRows = {}

local companions = setmetatable({}, {
    __mode = "k",
    __index = function(known, partners)
        local names = {}
        for rank, spellId in ipairs(partners) do
            names[rank] = GetSpellInfo(spellId) or tostring(spellId)
        end
        known[partners] = format(L.GOES_WITH, concat(names, ", "))
        return known[partners]
    end,
})

local function forget(tooltip)
    if tipRows[tooltip] then ns.Stars.Set(tipRows[tooltip], nil) end
    if tooltip == GameTooltip then annotated = false end
end

local function reserve(right)
    local got = right:GetStringWidth()
    if got > 0 and abs(got - rowWidth) > 1 then
        spacerWidth = ceil(spacerWidth * rowWidth / got)
        right:SetText(format(SPACER, TIP_SIZE, spacerWidth))
    end
end

local function writeInterest(tooltip, stars)
    local Stars = ns.Stars
    local row = tipRows[tooltip] or Stars.Create(tooltip, TIP_SIZE, TIP_GAP, "ARTWORK")
    tipRows[tooltip] = row
    if row.count then return end
    interest = interest or format(L.INTEREST_FOR, ns.ClassName(ns.Class()))
    tooltip:AddDoubleLine(interest, format(SPACER, TIP_SIZE, spacerWidth), 1, 0.82, 0.1, 1, 1, 1)
    local right = _G[tooltip:GetName() .. "TextRight" .. tooltip:NumLines()]
    reserve(right)
    Stars.Place(row, "CENTER", right, "RIGHT", -rowWidth / 2, 0)
    Stars.Set(row, stars)
end

local function rateTome(tooltip)
    local _, link = tooltip:GetItem()
    local item = link and tonumber(match(link, "item:(%d+)"))
    local spellId = item and EbonAPI.EchoCatalog.TomeEcho(item, ns.Class())
    local stars = spellId and ns.Rating.Stars(spellId)
    if not stars then return end
    writeInterest(tooltip, stars)
    tooltip:Show()
end

local function onItem(tooltip)
    ns.api:Guard("echo_stars", rateTome, tooltip)
end

local function annotate(button)
    local Marks, Rating = ns.JournalMarks, ns.Rating
    local spellId = Marks.Spell(button)
    if annotated or not spellId or not GameTooltip:IsOwned(button) then return end
    local hint, tome, stars = Marks.Hint(button), Marks.Tome(button), Rating.Stars(spellId)
    local upgrade = ns.EchoUpgrade.Line(Marks.Held(button))
    annotated = (hint or tome or stars or upgrade) ~= nil
    if tome then GameTooltip:AddLine(L.LOOT_ON_MAP, 0.4, 0.4, 0.4) end
    if hint then GameTooltip:AddLine(hint, 0.4, 0.4, 0.4) end
    if stars then
        writeInterest(GameTooltip, stars)
        local partners = Rating.Partners(spellId)
        if partners then GameTooltip:AddLine(companions[partners], 0.5, 0.75, 1, true) end
    end
    if upgrade then GameTooltip:AddLine(upgrade, 1, 1, 1, true) end
    if annotated then GameTooltip:Show() end
end

local function onJournal(_, kind, button)
    if kind == "enter" or kind == "click" then
        ns.api:Guard("echo_stars", annotate, button)
    end
end

local function newCardRow(icon)
    local host = CreateFrame("Frame", nil, icon)
    host:SetAllPoints(icon)
    host:SetFrameLevel(icon:GetFrameLevel() + 6)
    local row = ns.Stars.Create(host, CARD_SIZE, CARD_GAP)
    ns.Stars.Place(row, "TOP", host, "BOTTOM", 0, CARD_DROP)
    return row
end

local function rateCard(card)
    local spellId, icon = ns.JournalMarks.CardSpell(card)
    if spellId and not cardRows[card] then cardRows[card] = newCardRow(icon) end
    if cardRows[card] then
        ns.Stars.Set(cardRows[card], spellId and ns.Rating.Stars(spellId))
    end
end

local function rateCards()
    local offer = EbonAPI.Ebonhold.PerkFrame()
    if not (offer and offer:IsShown()) then return end
    local count = offer:GetNumChildren()
    if count ~= cardCount then cards, cardCount = { offer:GetChildren() }, count end
    for i = 1, #cards do rateCard(cards[i]) end
end

local function init()
    EbonAPI.EchoCatalog.SetRating({ Stars = ns.Rating.Stars, Row = ns.Stars })
    rowWidth = ns.Stars.Width(TIP_SIZE, TIP_GAP)
    spacerWidth = rowWidth
    hooksecurefunc(GameTooltip, "SetOwner", forget)
    for i = 1, #ITEM_TIPS do
        ITEM_TIPS[i]:HookScript("OnTooltipCleared", forget)
        ITEM_TIPS[i]:HookScript("OnTooltipSetItem", onItem)
    end
    ns.Watch("journal", onJournal)
    ns.Draw.After("Show", rateCards)
    ns.Draw.After("UpdateSinglePerk", rateCards)
end

ns.Start("EchoStars", init)
