local _, ns = ...

local Auto = {}
ns.Auto = Auto

local EMPTY = {}
local REFERENCE_OFFER_SIZE = 3
local SPEC_NOTE_BONUS = 3
local GOOD_STARS, POOR_STARS, BAD_STARS, UNRATED_STARS = 4, 2, 1, 3
local SUITED_MAX = 1
local WISH_FIRST, WISH_HUNTED, WISH_BUILD = 5, 3, 1
local LockedSlots = ns.Owned.LockedSlots
local floor, random = math.floor, math.random
local GetSpellInfo = GetSpellInfo

local scored = {}
local pool = {}
local count = 0
local listed = 0
local unknownIds, unknownWhy = {}, {}

local settings, matrixMode, peak, runData, pendingFreezes, draw, playedSpec

local cachedPeak, peakBuilds, peakActive, peakRun, peakMatrix

local function currentPeak(build, class, spec)
    local gen, matrix = ns.gen, ns.Matrix.Version()
    if cachedPeak and peakBuilds == gen.builds and peakActive == gen.active
        and peakRun == gen.run and peakMatrix == matrix then
        return cachedPeak
    end
    local _, score = ns.Scoring.ComputePeak(class, build.settings or ns.Builds.DefaultSettings(),
        build.echoWeights or EMPTY, spec)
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

local function wishOf(spellId)
    local target = ns.Target
    if target.Avoids(spellId) then return 0 end
    local wants = ns.Owned.TargetWants(spellId)
    local exact = wants == "exact" and 1 or 0
    if wants and target.IsFirst(spellId) then return WISH_FIRST + exact end
    if ns.Owned.HuntWants(spellId) then return WISH_HUNTED + exact end
    return wants and WISH_BUILD + exact or 0
end

local function hasRole(data, role)
    local families = role and data.families or EMPTY
    for i = 1, #families do
        if families[i] == role then return true end
    end
    return false
end

function Auto.Score(build, choices, run, pending, frozen, drawn)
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
    draw = drawn or EMPTY
    playedSpec = Weights.PlayedSpec()

    matrixMode = buildSettings.scoreSource ~= "weights"
    if matrixMode then
        matrixMode = false
        for i = 1, count do
            if scored[i].matrixScore then matrixMode = true; break end
        end
    end

    peak = currentPeak(build, classToken, spec)

    if matrixMode then
        local factor = buildSettings.matrixWeightFactor or 1
        for i = 1, count do
            local s = scored[i]
            local share = s.score / peak
            local bonus = s.ownSpec and SPEC_NOTE_BONUS or nil
            if share > 1 then share = 1 elseif share < -1 then share = -1 end
            s.score = (s.matrixScore or 0) + share * factor + (bonus or 0)
            s.stars = ns.Rating.Stars(s.spellId, class, bonus) or UNRATED_STARS
        end
    end

    local banList = buildSettings.echoBanList or EMPTY
    local whitelist = buildSettings.banishFamilyWhitelist or EMPTY
    local lockedList = build.lockedEchoes or EMPTY
    local lockedSlots = LockedSlots()
    local card = playedSpec and EbonAPI.ClientData.Spec(class, playedSpec)
    local role = card and card.role
    for i = 1, count do
        local s = scored[i]
        local spellId = s.spellId
        s.isBanned = banList[spellId] and true or false
        local off = not ns.Rating.Playable(s.data, class)
            or (matrixMode and (s.weight or 0) <= 0 and Matrix.RawRate(spellId, class) == 0)
        s.isOffClass = off
        if off then s.stars = 0 end
        s.spec = Weights.EchoSpec(spellId)
        s.hasRole = hasRole(s.data, role)
        s.isProtected = isProtected(s.data, whitelist)
        s.isFrozen = (s.frozen or frozen[s.index]) and true or false
        s.isSecured = (s.isFrozen or s.carried or s.memory) and true or false
        s.isLocked = false
        s.isAvoided = ns.Target.Avoids(spellId)
        s.wish = wishOf(spellId)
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

local function left(total, used)
    return runData and (runData[total] or 0) - (runData[used] or 0) or 0
end

local function lockedCard()
    for i = 1, count do
        if scored[i].isLocked then return scored[i] end
    end
    return nil
end

local function before(a, b)
    if a.wish ~= b.wish then return a.wish > b.wish end
    local qa, qb = a.quality or 0, b.quality or 0
    if a.wish > 0 and qa ~= qb then return qa > qb end
    if a.score ~= b.score then return a.score > b.score end
    return a.index < b.index
end

local function wantedCard(exact)
    local best
    for i = 1, count do
        local s = scored[i]
        if s.wish > 0 and not (exact and s.wish % 2 == 1) and (not best or before(s, best)) then best = s end
    end
    return best
end

local function worthFreezing(s)
    if s.wish > 0 then return true end
    if s.isAvoided or s.isBanned or s.isOffClass then return false end
    if not matrixMode then return s.score > floor(peak * settings.autoFreezePct / 100) end
    local above = settings.matrixFreezeAbove
    if above then return s.score > above end
    return s.stars >= GOOD_STARS
end

local function tryFreeze(chosen)
    if draw.last or left("totalFreezes", "usedFreezes") - pendingFreezes <= 0 then return false end
    local second
    for i = 1, count do
        local s = scored[i]
        if s.isFrozen then return false end
        if s ~= chosen and not s.isSecured and worthFreezing(s) and (not second or before(s, second)) then
            second = s
        end
    end
    return second ~= nil and pick("Freeze", second)
end

local function bestStars()
    local best = 0
    for i = 1, count do
        if scored[i].stars > best then best = scored[i].stars end
    end
    return best
end

local function banishLowest(test, value)
    if not runData or (runData.remainingBanishes or 0) <= 0 then return false end
    passToken = passToken + 1
    while true do
        local lowest
        for i = 1, count do
            local s = scored[i]
            if s.tried ~= passToken and not s.isSecured and not s.isProtected
                and test(s, value) and (not lowest or s.score < lowest.score) then
                lowest = s
            end
        end
        if not lowest then return false end
        lowest.tried = passToken
        if lowest.wish == 0 and pick("Banish", lowest) then return true end
    end
end

local function unwanted(s, pass)
    if pass == 1 then return s.isAvoided end
    if pass == 2 then return s.isBanned end
    return s.isOffClass
end

local function below(s, threshold)
    return s.score < threshold
end

local function starless(s)
    return s.stars <= BAD_STARS
end

local function tryBanishUnwanted()
    for pass = 1, 3 do
        if banishLowest(unwanted, pass) then return true end
    end
    return false
end

local function tryBanishPoor()
    if not matrixMode then return banishLowest(below, floor(peak * settings.autoBanishPct / 100)) end
    if settings.matrixBanishBelow then return banishLowest(below, settings.matrixBanishBelow) end
    return bestStars() <= POOR_STARS and banishLowest(starless)
end

local function guarded()
    local guard
    if matrixMode then
        guard = settings.matrixRerollGuard
    else
        guard = floor(peak * (settings.rerollGuardPct or 90) / 100)
    end
    if not guard then return false end
    for i = 1, count do
        if scored[i].score >= guard then return true end
    end
    return false
end

local function poorDraw()
    if not matrixMode then
        local sum = 0
        for i = 1, count do sum = sum + scored[i].score end
        return sum * REFERENCE_OFFER_SIZE / count < peak * settings.autoRerollPct / 100
    end
    if settings.matrixRerollBelow then
        for i = 1, count do
            if scored[i].score >= settings.matrixRerollBelow then return false end
        end
        return true
    end
    local suited = 0
    for i = 1, count do
        if scored[i].hasRole then suited = suited + 1 end
    end
    return suited <= SUITED_MAX and bestStars() <= POOR_STARS
end

local function tryReroll()
    if draw.orb or left("totalRerolls", "usedRerolls") <= 0 then return false end
    for i = 1, count do
        if scored[i].isSecured or scored[i].wish > 0 then return false end
    end
    return not guarded() and poorDraw() and pick("Reroll", nil)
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

local function choose()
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
        return nil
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
    return chosen
end

local function memoryCard()
    if not ns.Settings.SouvenirsOn() then return nil end
    for i = 1, count do
        if scored[i].memory then return scored[i] end
    end
    return nil
end

local function memoryGood(s)
    if s.isBanned then return false end
    if s.wish > 0 then return true end
    if not matrixMode then return s.score * REFERENCE_OFFER_SIZE >= peak * settings.autoRerollPct / 100 end
    if settings.matrixRerollBelow then return s.score >= settings.matrixRerollBelow end
    return s.stars > POOR_STARS
end

local function specCard()
    local best
    for i = 1, count do
        local s = scored[i]
        if s.spec ~= nil and s.spec == playedSpec and not s.isOffClass and (not best or before(s, best)) then best = s end
    end
    return best
end

local function decideWish()
    local wanted = wantedCard(true)
    return wanted ~= nil and pick("Select (Target)", wanted)
end

local function decideOpening()
    local wanted = wantedCard()
    if wanted then return pick("Select (Target)", wanted) end
    local card = specCard()
    return card ~= nil and pick("Select (Spec)", card)
end

local function decideDraw()
    local chosen, action = lockedCard(), "Select (Locked)"
    if not chosen then chosen, action = wantedCard(), "Select (Target)" end
    if chosen then return tryFreeze(chosen) or pick(action, chosen) end
    if tryBanishUnwanted() or tryReroll() or tryBanishPoor() then return true end
    chosen = choose()
    return chosen ~= nil and (tryFreeze(chosen) or pick("Select", chosen))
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
    elseif draw.wishes then
        decideWish()
    elseif draw.opening then
        decideOpening()
    else
        decideDraw()
    end
    if not pickedAction then return nil end
    if pickedCard then return pickedAction, pickedCard.index, pickedCard.spellId end
    return pickedAction, 0, nil
end
