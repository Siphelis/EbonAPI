local _, ns = ...

local Auto = {}
ns.Auto = Auto

local EMPTY = {}
local REFERENCE_OFFER_SIZE = 3
local SPEC_NOTE_BONUS = 3
local QUALITY_BONUS = { [0] = 0, [1] = 0.5, [2] = 1.0, [3] = 1.5 }
local LockedSlots = ns.Owned.LockedSlots
local band = bit.band
local floor, random = math.floor, math.random
local GetSpellInfo = GetSpellInfo

local scored = {}
local pool = {}
local count = 0
local listed = 0
local unknownIds, unknownWhy = {}, {}

local settings, matrixMode, peak, runData, pendingFreezes

local cachedPeak, peakBuilds, peakActive, peakRun, peakMatrix

local function currentPeak()
    local gen, matrix = ns.gen, ns.Matrix.Version()
    if cachedPeak and peakBuilds == gen.builds and peakActive == gen.active
        and peakRun == gen.run and peakMatrix == matrix then
        return cachedPeak
    end
    local build = ns.Builds.GetActive()
    if not build then return 1 end
    local _, score = ns.Scoring.ComputePeak(build.class, build.settings or ns.Builds.DefaultSettings(),
        build.echoWeights or EMPTY, build.spec)
    cachedPeak = (score and score > 0) and score or 1
    peakBuilds, peakActive, peakRun, peakMatrix = gen.builds, gen.active, gen.run, matrix
    return cachedPeak
end

local function isProtected(data, whitelist)
    if next(whitelist) == nil then return false end
    local families = data.families
    local n = families and #families or 0
    if n == 0 then
        return whitelist["No family"] or false
    end
    for i = 1, n do
        local fam = families[i]
        if whitelist[ns.NormFamily(fam) or fam] then return true end
    end
    return false
end

function Auto.Score(build, choices, run, pending, frozen)
    local buildSettings = build.settings or ns.Builds.DefaultSettings()
    local weights = build.echoWeights or EMPTY
    local classToken = build.class or ns.Class()
    local spec = build.spec or ns.Spec()
    local catalog = EbonAPI.EchoCatalog
    local Scoring = ns.Scoring
    local Weights = ns.Weights
    local Matrix = ns.Matrix
    local class = ns.Class()
    local offered = #choices
    local unknowns = 0
    count = 0

    for i = 1, offered do
        local choice = choices[i]
        local spellId = choice.spellId
        local name = GetSpellInfo(spellId)
        local data = name and catalog.Entry(spellId)
        if data then
            count = count + 1
            local s = pool[count]
            if not s then
                s = { entry = {} }
                pool[count] = s
            end
            local e = s.entry
            e.spellId, e.name, e.quality = spellId, name, choice.quality
            e.families, e.classMask = data.families, data.classMask
            local weight = Scoring.WeightOf(weights, catalog.NameKey(spellId) or name, e, classToken, spec)
            s.index = i
            s.spellId = spellId
            s.name = name
            s.quality = choice.quality
            s.score = Scoring.ScorePerQuality(e, weight, buildSettings, e.quality)
            s.matrixScore = Matrix.CombinedScore(spellId, class)
            s.ownSpec = Weights.IsOwnSpec(e, classToken, spec)
            s.weight = weight
            s.data = data
            s.frozen = choice.frozen
            s.carried = choice.carried
            s.memory = choice.memory
        else
            unknowns = unknowns + 1
            unknownIds[unknowns] = spellId
            unknownWhy[unknowns] = name and "not in the Echo catalog" or "no spell name"
        end
    end

    for i = count + 1, listed do scored[i] = nil end
    for i = listed + 1, count do scored[i] = pool[i] end
    listed = count

    local api = ns.api
    if count == 0 then
        api:Report(api:Problem("AUTOMATION.OFFER_UNKNOWN", { offered = offered }))
        return false
    end
    for i = 1, unknowns do
        api:Report(api:Problem("AUTOMATION.CHOICE_UNKNOWN", { spellId = unknownIds[i], detail = unknownWhy[i] }))
    end

    settings = buildSettings
    runData = run
    pendingFreezes = pending

    matrixMode = buildSettings.scoreSource ~= "weights"
    if matrixMode then
        matrixMode = false
        for i = 1, count do
            if scored[i].matrixScore then matrixMode = true; break end
        end
    end

    peak = currentPeak()

    if matrixMode then
        local factor = buildSettings.matrixWeightFactor or 1
        for i = 1, count do
            local s = scored[i]
            local share = s.score / peak
            if share > 1 then share = 1 elseif share < -1 then share = -1 end
            s.score = (s.matrixScore or 0) + (QUALITY_BONUS[s.quality] or 0) + share * factor
                + (s.ownSpec and SPEC_NOTE_BONUS or 0)
        end
    end

    local banList = buildSettings.echoBanList or EMPTY
    local whitelist = buildSettings.banishFamilyWhitelist or EMPTY
    local lockedList = build.lockedEchoes or EMPTY
    local classBit = class and catalog.ClassBit(class)
    local target = ns.Target
    local hasTarget = target.Get()
    local lockedSlots = LockedSlots()
    for i = 1, count do
        local s = scored[i]
        local spellId = s.spellId
        s.isBanned = banList[spellId] and true or false
        local mask = s.data.classMask or 0
        local off = false
        if mask ~= 0 and classBit and band(mask, classBit) == 0 then
            off = true
        elseif matrixMode and (s.weight or 0) <= 0 then
            off = Matrix.RawRate(spellId, class) == 0
        end
        s.isOffClass = off
        s.isProtected = isProtected(s.data, whitelist)
        s.isSecured = (s.frozen or s.carried or s.memory or frozen[s.index]) and true or false
        s.isLocked = false
        s.isWanted = false
        s.isAvoided = false
        if hasTarget then
            s.isAvoided = target.Avoids(spellId) and true or false
            s.isWanted = not s.isAvoided and target.Wants(spellId) and true or false
        end
        for j = 1, lockedSlots do
            if lockedList[j] and lockedList[j] == spellId then
                s.isLocked = true
                break
            end
        end
    end
    return true
end

function Auto.Cards()
    return scored
end

local skip, seen = 0, 0
local pickedAction, pickedCard
local passToken = 0

local function pick(action, card)
    seen = seen + 1
    if seen <= skip then return false end
    pickedAction, pickedCard = action, card
    return true
end

local function takeLocked()
    for i = 1, count do
        if scored[i].isLocked then
            return pick("Select (Locked)", scored[i])
        end
    end
    return false
end

local function wantedBefore(a, b)
    local qa, qb = a.quality or 0, b.quality or 0
    if qa ~= qb then return qa > qb end
    if a.score ~= b.score then return a.score > b.score end
    return a.index < b.index
end

local function takeWanted()
    local best, wanted
    wanted = 0
    for i = 1, count do
        local s = scored[i]
        if s.isWanted then
            wanted = wanted + 1
            if not best or wantedBefore(s, best) then best = s end
        end
    end
    if not best then return false end
    if wanted >= 2 and runData
        and (runData.totalFreezes or 0) - (runData.usedFreezes or 0) - pendingFreezes > 0 then
        local worst
        for i = 1, count do
            local s = scored[i]
            if s.isWanted and s ~= best and not s.isSecured and (not worst or wantedBefore(worst, s)) then
                worst = s
            end
        end
        if worst and pick("Freeze", worst) then return true end
    end
    return pick("Select (Target)", best)
end

local function qualifies(s, pass, banList, threshold)
    if pass == 1 then return s.isAvoided end
    if pass == 2 then return banList[s.spellId] end
    if pass == 3 then return s.isOffClass end
    return s.score < threshold
end

local function tryBanish()
    if not runData or (runData.remainingBanishes or 0) <= 0 then return false end
    local banList = settings.echoBanList or EMPTY
    for pass = 1, 4 do
        local threshold
        if pass == 4 then
            if matrixMode then
                threshold = settings.matrixBanishBelow or -1
            else
                threshold = floor(peak * settings.autoBanishPct / 100)
            end
        end
        passToken = passToken + 1
        while true do
            local lowest
            for i = 1, count do
                local s = scored[i]
                if s.tried ~= passToken and not s.isSecured and not s.isProtected
                    and qualifies(s, pass, banList, threshold) and (not lowest or s.score < lowest.score) then
                    lowest = s
                end
            end
            if not lowest then break end
            lowest.tried = passToken
            if not lowest.isWanted and pick("Banish", lowest) then return true end
        end
    end
    return false
end

local function tryReroll()
    if not runData or (runData.totalRerolls or 0) - (runData.usedRerolls or 0) <= 0 then return false end
    for i = 1, count do
        if scored[i].isWanted then return false end
    end
    local guardThreshold
    if matrixMode then
        guardThreshold = settings.matrixRerollGuard or 1.5
    else
        guardThreshold = floor(peak * (settings.rerollGuardPct or 90) / 100)
    end
    for i = 1, count do
        if scored[i].score >= guardThreshold then return false end
    end
    local trigger
    if matrixMode then
        local best = scored[1].score
        for i = 2, count do
            if scored[i].score > best then best = scored[i].score end
        end
        trigger = not (best >= (settings.matrixRerollBelow or 0.5))
    else
        local sum = 0
        for i = 1, count do sum = sum + scored[i].score end
        trigger = sum * REFERENCE_OFFER_SIZE / count < peak * settings.autoRerollPct / 100
    end
    if not trigger then return false end
    return pick("Reroll", nil)
end

local function tryFreeze()
    if not runData or (runData.totalFreezes or 0) - (runData.usedFreezes or 0) - pendingFreezes <= 0 then
        return false
    end
    local threshold
    if matrixMode then
        threshold = settings.matrixFreezeAbove or 1.5
    else
        threshold = floor(peak * settings.autoFreezePct / 100)
    end
    local above, lowest = 0, nil
    for i = 1, count do
        local s = scored[i]
        if not s.isSecured and s.score > threshold then
            above = above + 1
            if not lowest or s.score < lowest.score then lowest = s end
        end
    end
    if above < 2 then return false end
    return pick("Freeze", lowest)
end

local function eligible(s, level, banList, hasUnavoided)
    if hasUnavoided and s.isAvoided then return false end
    if level == 3 then return true end
    if banList[s.spellId] then return false end
    return level == 2 or not s.isOffClass
end

local function outranks(card, other)
    local lead = card.score - other.score
    if lead ~= 0 then return lead > 0 end
    if card.isSecured == other.isSecured then return card.index < other.index end
    return other.isSecured
end

local function trySelect()
    local banList = settings.echoBanList or EMPTY
    local hasUnavoided = false
    for i = 1, count do
        if not scored[i].isAvoided then hasUnavoided = true; break end
    end
    local fit, nonBanned, all = 0, 0, 0
    for i = 1, count do
        local s = scored[i]
        if not (hasUnavoided and s.isAvoided) then
            all = all + 1
            if not banList[s.spellId] then
                nonBanned = nonBanned + 1
                if not s.isOffClass then fit = fit + 1 end
            end
        end
    end
    local level, total
    if fit > 0 then
        level, total = 1, fit
    elseif nonBanned > 0 then
        level, total = 2, nonBanned
    elseif all > 0 then
        level, total = 3, all
    else
        return false
    end
    local chosen
    if nonBanned == 0 and settings.echoBanAllMode == "random" then
        local nth = random(1, total)
        for i = 1, count do
            local s = scored[i]
            if eligible(s, level, banList, hasUnavoided) then
                nth = nth - 1
                if nth == 0 then chosen = s; break end
            end
        end
    else
        for i = 1, count do
            local s = scored[i]
            if eligible(s, level, banList, hasUnavoided) and (not chosen or outranks(s, chosen)) then
                chosen = s
            end
        end
    end
    return pick("Select", chosen)
end

local function memoryCard()
    if settings.manageSouvenirs == false then return nil end
    for i = 1, count do
        if scored[i].memory then return scored[i] end
    end
    return nil
end

local function memoryGood(s)
    if s.isBanned then return false end
    if matrixMode then
        return s.score >= (settings.matrixRerollBelow or 0.5)
    end
    return s.score * REFERENCE_OFFER_SIZE >= peak * settings.autoRerollPct / 100
end

function Auto.Decide(skipped)
    skip, seen = skipped, 0
    pickedAction, pickedCard = nil, nil
    local card = memoryCard()
    if card then
        if memoryGood(card) then
            pick("Select (Memory)", card)
        else
            pick("Memory declined", nil)
        end
    else
        local _ = takeLocked() or takeWanted() or tryBanish() or tryReroll() or tryFreeze() or trySelect()
    end
    if not pickedAction then return nil end
    if pickedCard then return pickedAction, pickedCard.index, pickedCard.spellId end
    return pickedAction, 0, nil
end
