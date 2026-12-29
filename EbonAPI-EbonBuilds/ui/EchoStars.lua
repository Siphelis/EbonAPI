local _, ns = ...

local L = ns.L
local EbonAPI = EbonAPI
local GameTooltip = GameTooltip
local format, concat = string.format, table.concat

local TIP_SIZE, TIP_GAP = 12, 1
local CARD_SIZE, CARD_GAP, CARD_DROP = 14, 2, -12
local SPACER = "|TInterface\\AddOns\\ProjectEbonhold\\modules\\collections\\Interface\\Common\\spacer:%d:%d|t"

local tipRow, spacer, interest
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

local function forget()
    if annotated and tipRow then ns.Stars.Set(tipRow, nil) end
    annotated = false
end

local function writeInterest(stars)
    local Stars = ns.Stars
    interest = interest or format(L.INTEREST_FOR, ns.ClassName(ns.Class()))
    tipRow = tipRow or Stars.Create(GameTooltip, TIP_SIZE, TIP_GAP, "ARTWORK")
    GameTooltip:AddDoubleLine(interest, spacer, 1, 0.82, 0.1, 1, 1, 1)
    local rightText = _G["GameTooltipTextRight" .. GameTooltip:NumLines()]
    Stars.Place(tipRow, "CENTER", rightText, "CENTER", 0, 0)
    Stars.Set(tipRow, stars)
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
        writeInterest(stars)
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
    spacer = format(SPACER, TIP_SIZE, ns.Stars.Width(TIP_SIZE, TIP_GAP))
    hooksecurefunc(GameTooltip, "SetOwner", forget)
    ns.Watch("journal", onJournal)
    ns.Draw.After("Show", rateCards)
    ns.Draw.After("UpdateSinglePerk", rateCards)
end

ns.Start("EchoStars", init)
