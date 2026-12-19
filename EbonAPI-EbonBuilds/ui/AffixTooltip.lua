local _, ns = ...

local AffixTooltip = {}
ns.AffixTooltip = AffixTooltip

local L = ns.L
local K = ns.K
local api = ns.api
local floor, abs, format = math.floor, math.abs, string.format
local match, reverse, gsub, tonumber, tostring = string.match, string.reverse, string.gsub, tonumber, tostring
local wipe = wipe

local PROPERTY_PATTERN = "^[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:([^:]*)"
local TOOLTIPS = {
    "GameTooltip",
    "ItemRefTooltip",
    "ShoppingTooltip1",
    "ShoppingTooltip2",
    "ShoppingTooltip3",
    "ItemRefShoppingTooltip1",
    "ItemRefShoppingTooltip2",
}

local memory = {}
local knownMemory = {}
local names = {}
local green, red, grey, bullet, note, mention

local function groupDigits(n)
    local out = reverse(gsub(reverse(tostring(n)), "(%d%d%d)", "%1 "))
    return (gsub(out, "^ ", ""))
end

local function perSecond(perMinute)
    if type(perMinute) ~= "number" then return nil end
    local n = floor(abs(perMinute) / 60 + 0.5)
    if n == 0 then return nil end
    if perMinute < 0 then n = -n end
    return n
end

local function signed(n)
    if n < 0 then return "-" .. groupDigits(-n) end
    return "+" .. groupDigits(n)
end

local function compute(link)
    local enchantId = tonumber(match(link, PROPERTY_PATTERN))
    if not enchantId or enchantId < 10000 then return false end
    local res = ns.AffixCalc.Estimer(enchantId)
    if type(res) ~= "table" or not res.calculable then return false end
    local dealt = perSecond(res.inflige)
    local taken = perSecond(res.subis)
    if not dealt and not taken then return false end
    local hit = {}
    if dealt then
        hit.dealt = bullet .. (dealt > 0 and green or red) .. format(L.RG_DEALT_LINE, signed(dealt)) .. "|r"
    end
    if taken then
        hit.taken = bullet .. (taken > 0 and red or green) .. format(L.RG_TAKEN_LINE, signed(taken)) .. "|r"
    end
    return hit
end

local function recall(link)
    local entry = knownMemory[link]
    if entry then return entry end
    local affixes = EbonAPI.Affixes
    local enchantId = tonumber(match(link, PROPERTY_PATTERN))
    local known = false
    if enchantId and enchantId >= 10000 and affixes and affixes.IsLearned then
        known = affixes.IsLearned(enchantId) and true or false
    end
    entry = { known = known, enchantId = enchantId }
    if known or (affixes and affixes.IsLearnedReceived and affixes.IsLearnedReceived()) then
        knownMemory[link] = entry
    end
    return entry
end

local function showKnown(tooltip, link)
    if tooltip.ebKnownLink == link then return end
    local entry = recall(link)
    if not entry.known then return end
    tooltip.ebKnownLink = link

    if not mention then
        mention = (RED_FONT_COLOR_CODE or "") .. L.AFF_ALREADY_KNOWN .. "|r"
    end
    local affixes = EbonAPI.Affixes
    local line, current, index
    if affixes and affixes.FindTooltipLine then
        line, current, index = affixes.FindTooltipLine(tooltip, entry.enchantId, entry.index, names[tooltip])
    end
    if line then
        entry.index = index
        line:SetText(current .. "\n" .. mention)
    else
        tooltip:AddLine(mention)
    end
    tooltip:Show()
end

local function restoreFont(tooltip)
    local shrunk = tooltip.ebShrunk
    if not shrunk then return end
    tooltip.ebShrunk = nil
    shrunk.line:SetFont(shrunk.font, shrunk.size, shrunk.flags)
end

local function shrinkFont(tooltip, line)
    restoreFont(tooltip)
    local font, size, flags = line:GetFont()
    if not font or not size then return end
    line:SetFont(font, size - 2, flags)
    tooltip.ebShrunk = { line = line, font = font, size = size, flags = flags }
end

local function onTooltipSetItem(tooltip)
    local _, link = tooltip:GetItem()
    if type(link) ~= "string" then return end
    showKnown(tooltip, link)
    if tooltip.ebAffixLink == link then return end
    local hit = memory[link]
    if hit == nil then
        hit = compute(link)
        memory[link] = hit
    end
    if not hit then return end

    tooltip.ebAffixLink = link
    tooltip:AddLine(" ")
    if hit.dealt then tooltip:AddLine(hit.dealt) end
    if hit.taken then tooltip:AddLine(hit.taken) end
    if not note then note = grey .. L.RG_SOURCE_NOTE .. "|r" end
    tooltip:AddLine(note)

    local name = names[tooltip]
    if name then
        local line = _G[name .. "TextLeft" .. tooltip:NumLines()]
        if line then shrinkFont(tooltip, line) end
    end
    tooltip:Show()
end

local function onTooltipCleared(tooltip)
    restoreFont(tooltip)
    tooltip.ebAffixLink = nil
    tooltip.ebKnownLink = nil
end

function AffixTooltip.Invalidate()
    wipe(memory)
    wipe(knownMemory)
    ns.AffixCalc.Invalidate()
end

local function onStats(unit)
    if unit == "player" then AffixTooltip.Invalidate() end
end

local function install()
    local Affix = ns.Affix
    green, red, grey = Affix.TIP_GREEN, Affix.TIP_RED, Affix.TIP_GREY
    bullet = K.GOLD .. "\226\128\162" .. K.R .. " "

    for i = 1, #TOOLTIPS do
        local name = TOOLTIPS[i]
        local tooltip = _G[name]
        if tooltip and tooltip.HookScript then
            names[tooltip] = name
            tooltip:HookScript("OnTooltipSetItem", onTooltipSetItem)
            tooltip:HookScript("OnTooltipCleared", onTooltipCleared)
        end
    end

    api:OnEvent("PLAYER_REGEN_ENABLED", AffixTooltip.Invalidate)
    api:OnEvent("PLAYER_EQUIPMENT_CHANGED", AffixTooltip.Invalidate)
    api:OnEvent("COMBAT_RATING_UPDATE", AffixTooltip.Invalidate)
    api:OnEvent("UNIT_STATS", onStats)
    api:On("AFFIXES_CHANGED", AffixTooltip.Invalidate)
end

ns.Start("AffixTooltip", install)
