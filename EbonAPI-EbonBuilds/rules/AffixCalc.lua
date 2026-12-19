local _, ns = ...

local AffixCalc = {}
ns.AffixCalc = AffixCalc

local cache = {}
local mesure = {}
local sorts = {}
local ctx = { mesure = mesure, sorts = sorts }

local function isCarried(affixes, enchantId)
    if type(affixes.GetEquipped) ~= "function" then return false end
    local equipped = affixes.GetEquipped()
    if type(equipped) ~= "table" then return false end
    for slot = 1, 19 do
        local piece = equipped[slot]
        if type(piece) == "table" and piece.enchantId == enchantId then
            return true
        end
    end
    return false
end

local function readStats()
    local character = EbonAPI.Character
    if type(character) ~= "table" or type(character.GetStats) ~= "function" then
        return nil
    end
    return character.GetStats()
end

local function readMeasure(effets)
    wipe(mesure)
    wipe(sorts)
    local meter = ns.CombatMeter
    for key, value in pairs(meter.Read()) do
        mesure[key] = value
    end
    mesure.enough = meter.HasEnoughData() and true or false
    if type(effets) ~= "table" then return nil end
    for i = 1, #effets do
        local effet = effets[i]
        if type(effet) == "table" and effet.sort then
            sorts[effet.sort] = (meter.ReadSpell(effet.sort))
        end
    end
    return sorts
end

function AffixCalc.Estimer(enchantId)
    if enchantId == nil then return nil end
    local known = cache[enchantId]
    if known then return known end

    local affixes = EbonAPI.Affixes
    local effets, porte
    if type(affixes) == "table" then
        if type(affixes.GetEffect) == "function" then
            effets = affixes.GetEffect(enchantId)
            if type(effets) ~= "table" then effets = nil end
        end
        porte = isCarried(affixes, enchantId)
    else
        porte = false
    end

    ctx.porte = porte
    ctx.stats = readStats()
    ctx.sorts = readMeasure(effets)
    local result = ns.AffixFormulas.calculer(effets, ctx)
    cache[enchantId] = result
    return result
end

function AffixCalc.Invalidate()
    wipe(cache)
end
