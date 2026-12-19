local _, ns = ...

local Scoring = {}
ns.Scoring = Scoring

local EMPTY = {}
local NormFamily = ns.NormFamily
local band = bit.band

local function modify(score, base, value, multiplicative)
    if multiplicative then
        if value == 0 then return score end
        return score + base * (value - 1)
    end
    return score + value
end

local function withFamilies(score, base, entry, bonus, mode, whitelist)
    local restricted = next(whitelist) ~= nil
    local families = entry.families
    local count = families and #families or 0
    if count > 0 then
        for i = 1, count do
            local key = NormFamily(families[i])
            if key and (not restricted or whitelist[key]) then
                score = modify(score, base, bonus[key] or 0, mode[key])
            end
        end
    elseif not restricted or whitelist["No family"] then
        score = modify(score, base, bonus["No family"] or 0, mode["No family"])
    end
    return score
end

function Scoring.ScorePerQuality(entry, weight, settings, quality)
    local qualityMode = settings.qualityBonusMode or EMPTY
    local base = weight or 0
    local score = modify(base, base, (settings.qualityBonus or EMPTY)[quality] or 0, qualityMode[quality])
    return withFamilies(score, base, entry, settings.familyBonus or EMPTY,
        settings.familyBonusMode or EMPTY, settings.banishFamilyWhitelist or EMPTY)
end

function Scoring.WeightOf(weights, name, entry, classToken, spec)
    local w = weights and weights[name]
    if type(w) == "number" then return w end
    if entry then return ns.Weights.Default(entry, classToken, spec) end
    return 0
end

function Scoring.ComputePeak(classToken, settings, weights, spec)
    if not settings then return nil, 0 end
    local catalog = EbonAPI.EchoCatalog
    local list = catalog.NameList() or EMPTY
    local bitVal = classToken and catalog.ClassBit(classToken)
    local bestName, bestScore
    for i = 1, #list do
        local e = list[i]
        local mask = e.classMask
        if not bitVal or not mask or mask == 0 or band(mask, bitVal) ~= 0 then
            local score = Scoring.ScorePerQuality(e, Scoring.WeightOf(weights, e.name, e, classToken, spec), settings, e.quality)
            if bestScore == nil or score > bestScore then
                bestScore, bestName = score, e.name
            end
        end
    end
    return bestName, bestScore or 0
end
