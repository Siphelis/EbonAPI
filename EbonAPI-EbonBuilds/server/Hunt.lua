local _, ns = ...

local api = ns.api
local L = ns.L
local K = ns.K
local EbonAPI = EbonAPI
local GetTime, GetSpellInfo = GetTime, GetSpellInfo
local floor, min, max = math.floor, math.min, math.max
local format = string.format
local wipe = wipe

local CONSUME_DELAY = 0.4
local PICK_TIMEOUT = 8.0
local TICK = 0.1
local SETTLE_WINDOW = 1.0
local CHARGE_PROBE_INTERVAL = 3.0
local HUNT_CYCLE = 0.5
local MAX_ORBS_PER_DRAW = 100
local SS_OFFER, SS_GRANTED, SS_ORBS = 16, 18, 1220

local STATE_TIMER = "Hunt.state"
local PROBE_TIMER = "Hunt.probe"
local CYCLE_TIMER = "Hunt.cycle"
local SETTLE_TICK = "Hunt.settle"

api:DB({ account = { settings = { huntOrbsPerDraw = 1 } } })

local Hunt = {}
ns.Hunt = Hunt

local state = {
    armed = false,
    active = false,
    budget = 0,
    spent = 0,
    nextAt = 0,
    directInFlight = false,
    phase = "idle",
    relevant = false,
    impossible = false,
}

local FLOW = {
    ["REROLL.BUSY"] = "BUSY",
    ["REROLL.NO_CHOICE"] = "NO_CHOICE",
    ["REROLL.PICK_IN_FLIGHT"] = "PICK_IN_FLIGHT",
    ["HUNT.RUNNING_ALREADY"] = "HUNT_RUNNING_ALREADY",
    ["HUNT.PICK_FIRST"] = "HUNT_PICK_FIRST",
    ["HUNT.RESET_RUNNING"] = "HUNT_RESET_RUNNING",
}

local snapSource, snapValue = {}, {}
local lockedSet, ownedMap = {}, {}
local cards, rows, cardCount = {}, {}, 0
local lastJudged, deadFor
local cycleInFlight = false
local probing = false
local settleUntil = 0
local lastHunting = false
local refreshing = false

local refresh, huntStop

local function number(n)
    return EbonAPI.Format.number(n)
end

local function plural(n)
    return n == 1 and "" or L.PLURAL
end

local function offerPending()
    return EbonAPI.Ebonhold.IsOfferPending() == true
end

local function snapshot(key, op, read)
    local source = api:ServerState(op)
    if source == nil then
        snapSource[key], snapValue[key] = nil, nil
    elseif source ~= snapSource[key] then
        snapSource[key], snapValue[key] = source, read()
    end
    return snapValue[key]
end

local function readOffer()
    local offer = api:State().GetOffer()
    return offer and offer.choices
end

local function readLocked()
    wipe(lockedSet)
    local value = api:State().GetLocked()
    local perks = value and value.perks
    if perks then
        for i = 1, #perks do
            local id = perks[i].spellId
            if id then lockedSet[id] = true end
        end
    end
    return lockedSet
end

local function readOwned()
    wipe(ownedMap)
    local value = api:State().GetOwned()
    local perks = value and value.perks
    if perks then
        for i = 1, #perks do
            local perk = perks[i]
            if perk.spellId then ownedMap[perk.spellId] = perk end
        end
    end
    return ownedMap
end

local function readOrbs()
    local orbs = api:State().GetOrbs()
    return orbs and (orbs.charges or 0) or nil
end

local function choices()
    return snapshot("offer", SS_OFFER, readOffer)
end

local function charges()
    return snapshot("orbs", SS_ORBS, readOrbs) or 0
end

local function chargesKnown()
    return snapshot("orbs", SS_ORBS, readOrbs) ~= nil
end

local function multiplier()
    local n = ns.db.account.settings.huntOrbsPerDraw
    if type(n) ~= "number" or n < 1 then return 1 end
    return min(floor(n), MAX_ORBS_PER_DRAW)
end

local function budgetWanted()
    return ns.db.account.settings.huntBudget
end

local function wantedCount()
    return ns.Wishes.Count()
end

local function wanted(spellId)
    return ns.Wishes.Has(spellId) and true or false
end

local function isPermanent(spellId)
    local set = snapshot("locked", SS_GRANTED, readLocked)
    return set ~= nil and set[spellId] == true
end

local function ownedStacks(spellId)
    local map = snapshot("owned", SS_GRANTED, readOwned)
    local perk = map and map[spellId]
    if not perk then return 0, nil end
    return perk.stack or 0, perk.maxStack
end

local function plainName(spellId)
    return GetSpellInfo(spellId) or L.THAT_ECHO
end

local function coloredName(spellId, quality)
    local name = GetSpellInfo(spellId) or ("Echo " .. tostring(spellId))
    local hex = ns.QualityHex(quality or 0)
    return (hex and ("|cff" .. hex) or "|cffFFFFFF") .. name .. "|r"
end

local function blocked(code, a, b)
    local facts
    if code == "REROLL.NOT_ENOUGH_ORBS" then
        facts = { cost = a, charges = b }
    elseif code == "HUNT.BUDGET_TOO_LOW" then
        facts = { cost = a, budget = b }
    end
    return api:Problem(code, facts)
end

local function why(code, a, b)
    local key = FLOW[code]
    if key then return L[key] end
    return api:ProblemText(blocked(code, a, b))
end

local function refuse(code, a, b)
    if not FLOW[code] then api:Report(blocked(code, a, b)) end
end

local function notifyHunt()
    local now = (state.armed or state.active) and true or false
    if now == lastHunting then return end
    lastHunting = now
    ns.Changed("hunt", "hunting")
end

local function canSacrifice(spellId)
    if type(spellId) ~= "number" then return false end
    local owned, maxStack = ownedStacks(spellId)
    return owned > 0 and maxStack ~= 1 and not isPermanent(spellId)
end

local function sacrificable(spellId)
    if not spellId or wanted(spellId) or isPermanent(spellId) then return false end
    local owned, maxStack = ownedStacks(spellId)
    return not (maxStack and owned >= maxStack)
end

local function chooseSacrifice(offer)
    if not offer then return nil end
    local best, bestScore
    for i = 1, #offer do
        local c = offer[i]
        if sacrificable(c.spellId) then
            local score = c.quality or 0
            if c.memory then score = score + 1000 end
            if c.frozen then score = score + 500 end
            if c.carried then score = score + 250 end
            if not bestScore or score < bestScore then
                best, bestScore = c, score
            end
        end
    end
    return best
end

local function canReroll()
    if state.phase ~= "idle" then return nil, "REROLL.BUSY" end
    local offer = choices()
    if not offer or #offer == 0 then return nil, "REROLL.NO_CHOICE" end
    if api:State().GetPendingPick() then return nil, "REROLL.PICK_IN_FLIGHT" end
    local pick = chooseSacrifice(offer)
    if not pick then return nil, "REROLL.NONE_FORGETTABLE", true end
    if not chargesKnown() then return nil, "REROLL.CHARGES_UNKNOWN" end
    local cost = multiplier()
    if charges() < cost then
        return nil, "REROLL.NOT_ENOUGH_ORBS", false, cost, charges()
    end
    return pick
end

local function canHunt()
    if state.active then return nil, "HUNT.RUNNING_ALREADY" end
    if ns.Reset.Running() then return nil, "HUNT.RESET_RUNNING" end
    if wantedCount() == 0 then return nil, "HUNT.NOTHING_ARMED" end
    local offer = choices()
    local offered = (offer and #offer > 0) or offerPending()
    if not offered and not canSacrifice(state.pickId) then return nil, "HUNT.PICK_FIRST" end
    if api:State().GetAutoAcceptLoadoutEchoes() then return nil, "HUNT.AUTO_ACCEPT_ON" end
    if not chargesKnown() then return nil, "REROLL.CHARGES_UNKNOWN" end
    local cost = multiplier()
    if charges() < cost then
        return nil, "REROLL.NOT_ENOUGH_ORBS", cost, charges()
    end
    local room = min(budgetWanted(), charges())
    if room < cost then
        return nil, "HUNT.BUDGET_TOO_LOW", cost, room
    end
    return true
end

local function findWanted(offer)
    if wantedCount() > 0 then
        for i = 1, #offer do
            local spellId = offer[i].spellId
            if spellId and wanted(spellId) then return offer[i] end
        end
    end
    return nil
end

local probeCharges

local function onProbeExpired()
    probing = false
    if chargesKnown() then
        refresh()
    else
        probeCharges()
    end
end

function probeCharges()
    if chargesKnown() then
        api:CancelAfter(PROBE_TIMER)
        probing = false
        return
    end
    if probing then return end
    EbonAPI.Actions.RequestOrbCharges()
    probing = true
    api:After(PROBE_TIMER, CHARGE_PROBE_INTERVAL, onProbeExpired)
end

local function settleTick()
    if GetTime() >= settleUntil then
        api:Untick(SETTLE_TICK)
        return
    end
    refresh()
end

local function armSettle()
    settleUntil = GetTime() + SETTLE_WINDOW
    api:Tick(SETTLE_TICK, TICK, settleTick)
end

local function failCycle(key, arg)
    if not cycleInFlight then return end
    cycleInFlight = false
    huntStop(key, arg, false)
end

local function fail(problem, key, arg)
    if problem then api:Report(problem) end
    failCycle(key, arg)
end

local function abort(problem)
    state.phase = "idle"
    state.pickSpell = nil
    api:CancelAfter(STATE_TIMER)
    fail(problem, "HUNT_INTERRUPTED")
    refresh()
end

local function onPickTimeout()
    abort(api:Problem("REROLL.PICK_TIMED_OUT", { echo = plainName(state.pickSpell), seconds = PICK_TIMEOUT }))
end

local function trySpend(spellId)
    if isPermanent(spellId) then
        api:Report(api:Problem("REROLL.WENT_PERMANENT", { echo = plainName(spellId) }))
        return nil, "HUNT_WENT_PERMANENT"
    end
    local cost = multiplier()
    if charges() < cost then
        api:Report(api:Problem("REROLL.SPEND_SHORT_ORBS", { echo = plainName(spellId), cost = cost, charges = charges() }))
        return nil, "HUNT_NO_ORBS", number(cost)
    end
    if not EbonAPI.Ebonhold.ConfirmSpend(spellId, cost) then
        return nil, "HUNT_SPEND_FAILED"
    end
    return cost
end

local function spend()
    local spellId = state.pickSpell
    state.phase = "idle"
    state.pickSpell = nil
    if not spellId then
        fail(api:Problem("REROLL.NO_PICK_TO_SPEND"), "HUNT_BEFORE_SPEND")
        return
    end
    local cost, key, arg = trySpend(spellId)
    if not cost then
        failCycle(key, arg)
        return
    end
    if cycleInFlight then
        cycleInFlight = false
        state.spent = state.spent + cost
        state.sacrificeId = spellId
        ns.Changed("hunt", "state")
    end
end

local function spendOrb()
    spend()
    refresh()
end

local function reroll()
    local pick, code, _, a, b = canReroll()
    if not pick then
        refuse(code, a, b)
        return false
    end
    state.pickSpell = pick.spellId
    state.phase = "picking"
    api:After(STATE_TIMER, PICK_TIMEOUT, onPickTimeout)
    local outcome = EbonAPI.Actions.SelectEcho(pick.spellId)
    if not outcome.sent then
        abort(nil)
        return false
    end
    refresh()
    return true
end

function huntStop(key, arg, foundId)
    if not state.active then return end
    state.endReason = key
    state.endArg = arg
    state.lastSpent = state.spent
    state.active = false
    if foundId then state.pickId = nil end
    notifyHunt()
    state.budget = 0
    cycleInFlight = false
    state.directInFlight = false
    lastJudged = nil
    local spent = state.spent
    state.spent = 0
    api:CancelAfter(CYCLE_TIMER)
    if foundId and ns.Wishes.Has(foundId) then ns.Wishes.Remove(foundId) end
    if key then
        local reason = arg and format(L[key], arg) or L[key]
        api:Notify(reason .. format(L.HUNT_SPENT, number(spent), plural(spent)))
    end
    ns.Changed("hunt", "state")
    refresh()
    if not foundId and offerPending() then
        ns.Changed("hunt", "unfold")
    end
end

local function huntBegin()
    state.active = true
    notifyHunt()
    state.budget = min(budgetWanted(), charges())
    state.spent = 0
    state.nextAt = 0
    state.endReason, state.endArg = nil, nil
    state.drawCards, state.sacrificeId, state.foundId = nil, nil, nil
    lastJudged = nil
    cycleInFlight = false
    state.directInFlight = false
    ns.Changed("hunt", "open")
    refresh()
end

local function setSacrifice(spellId)
    if state.active then return false end
    if spellId ~= nil and not canSacrifice(spellId) then return false end
    state.pickId = spellId
    ns.Changed("hunt", "sacrifice")
    refresh()
    return true
end

local function directSpend(spellId)
    if not state.active then
        if not setSacrifice(spellId) then return false end
        ns.Changed("hunt", "open")
        return true
    end
    if state.drawCards or offerPending() then return false end
    if state.directInFlight then return true end
    local step = multiplier()
    if not isPermanent(spellId) and charges() >= step and state.spent + step > state.budget then
        huntStop("HUNT_BUDGET_DONE", nil, false)
        return true
    end
    local cost, key, arg = trySpend(spellId)
    if not cost then
        state.directInFlight = false
        huntStop(key, arg, false)
        return true
    end
    state.spent = state.spent + cost
    state.sacrificeId = spellId
    state.directInFlight = true
    if state.pickId == spellId then state.pickId = nil end
    ns.Changed("hunt", "state")
    return true
end

local function huntStart()
    local ok, code, a, b = canHunt()
    if not ok then
        refuse(code, a, b)
        return
    end
    huntBegin()
    if state.pickId then directSpend(state.pickId) end
end

local function huntTick(offer)
    if not state.active then return end
    if state.phase ~= "idle" then return end
    if not offer or #offer == 0 then return end
    if offer == lastJudged then return end

    local now = GetTime()
    if now < state.nextAt then
        api:After(CYCLE_TIMER, state.nextAt - now, refresh)
        return
    end

    lastJudged = offer
    api:Untick(SETTLE_TICK)
    local count = #offer
    for i = 1, count do
        local row = rows[i]
        if not row then
            row = {}
            rows[i] = row
        end
        row.spellId = offer[i].spellId
        row.quality = offer[i].quality
        cards[i] = row
    end
    for i = count + 1, cardCount do cards[i] = nil end
    cardCount = count
    state.drawCards = cards
    state.directInFlight = false
    state.sacrificeId = nil

    local found = findWanted(offer)
    state.foundId = found and found.spellId or nil
    state.foundOffer = found and offer or nil
    ns.Changed("hunt", "state")
    if found then
        huntStop("HUNT_FOUND", coloredName(found.spellId, found.quality), found.spellId)
        ns.Changed("hunt", "unfold")
        return
    end

    local cost = multiplier()
    if state.spent + cost > state.budget then
        huntStop("HUNT_BUDGET_DONE", nil, false)
        return
    end
    if charges() < cost then
        api:Report(api:Problem("HUNT.NO_ORBS_LEFT", { cost = cost, charges = charges(), spent = state.spent }))
        huntStop("HUNT_NO_ORBS", number(cost), false)
        return
    end

    local pick, code, _, a, b = canReroll()
    if not pick then
        deadFor = offer
        refuse(code, a, b)
        huntStop("HUNT_STOPPED", nil, false)
        return
    end

    state.nextAt = GetTime() + HUNT_CYCLE
    cycleInFlight = true
    reroll()
end

local function evaluate()
    state.relevant = false
    state.impossible = false
    local parent = EbonAPI.Ebonhold.PerkFrame()
    state.parent = parent
    if not parent then return end

    local offer = choices()
    local pending = offerPending()
    if pending then
        if not state.active then api:Untick(SETTLE_TICK) end
        probeCharges()
        huntTick(offer)
    end

    if not (parent:IsShown() and not parent.perksHidden and offer and #offer > 0 and pending) then return end
    state.relevant = true

    local _, code, impossible = canReroll()
    if impossible then
        state.impossible = true
        if deadFor ~= offer then
            deadFor = offer
            refuse(code)
        end
    end
end

function refresh()
    notifyHunt()
    if refreshing then return end
    refreshing = true
    api:Guard("REROLL.REFRESH", evaluate)
    refreshing = false
    ns.Changed("hunt", "refresh")
end

local function disarm()
    if not state.armed then return end
    state.armed = false
    ns.Wishes.SetShown(false)
    notifyHunt()
    refresh()
end

local function toggleGuard()
    if state.armed then
        disarm()
        ns.Changed("hunt", "close")
        ns.Changed("hunt", "guard")
        return
    end
    state.armed = true
    ns.Wishes.SetShown(true)
    if not state.active then
        state.endReason, state.endArg = nil, nil
        if wantedCount() > 0 then ns.Changed("hunt", "open") end
    end
    notifyHunt()
    refresh()
    ns.Changed("hunt", "guard")
end

local function onDrawShow()
    armSettle()
    refresh()
end

local function onPickResult(_, result)
    if result.ok then
        if state.phase == "picking" then
            state.phase = "consuming"
            api:After(STATE_TIMER, CONSUME_DELAY, spendOrb)
        elseif state.active then
            huntStop("HUNT_STOPPED_CLICK", nil, false)
        end
    elseif state.phase == "picking" then
        abort(nil)
        return
    end
    refresh()
end

local function onServerData()
    if state.active then refresh() end
    ns.Changed("hunt", "state")
end

local function onWishes()
    local count = wantedCount()
    local more = count > (state.wantedSeen or 0)
    state.wantedSeen = count
    if more then
        ns.Wishes.SetShown(true)
        ns.Changed("hunt", "open")
    else
        ns.Changed("hunt", "state")
    end
    refresh()
end

function Hunt.State()
    return state
end

function Hunt.IsHunting()
    return (state.armed or state.active) and true or false
end

function Hunt.HoldsDraw()
    if state.active or (state.armed and wantedCount() > 0) then return true end
    return state.foundOffer ~= nil and state.foundOffer == choices()
end

function Hunt.Kept(spellId)
    if wanted(spellId) then return true end
    return ns.Owned.TargetKeeps(spellId)
end

function Hunt.RoleOf(spellId)
    if not spellId then return nil end
    if ns.Wishes.Shown(spellId) then return "want" end
    if state.sacrificeId == spellId or state.pickId == spellId then return "drop" end
    return nil
end

Hunt.CanSacrifice = canSacrifice
Hunt.IsPermanent = isPermanent
Hunt.OwnedStacks = ownedStacks
Hunt.SetSacrifice = setSacrifice
Hunt.Refresh = refresh
Hunt.Reroll = reroll
Hunt.CanReroll = canReroll
Hunt.CanHunt = canHunt
Hunt.Why = why
Hunt.Disarm = disarm
Hunt.Cost = multiplier
Hunt.Reserve = charges
Hunt.ChargesKnown = chargesKnown
Hunt.Wanted = wantedCount
Hunt.Budget = budgetWanted
Hunt.ColoredName = coloredName

function Hunt.ToggleHunt()
    if state.active then
        huntStop("HUNT_STOPPED", nil, false)
    else
        huntStart()
    end
end

function Hunt.SetBudget(n)
    local top = chargesKnown() and max(1, charges()) or math.huge
    local value = max(1, min(floor(n), top))
    if state.active then
        state.budget = state.spent + value
    else
        ns.db.account.settings.huntBudget = value
    end
    ns.Changed("hunt", "state")
    refresh()
end

function Hunt.SetCost(n)
    if state.active or type(n) ~= "number" then return end
    ns.db.account.settings.huntOrbsPerDraw = max(1, min(floor(n), MAX_ORBS_PER_DRAW))
    ns.Changed("hunt", "state")
    refresh()
end

function Hunt.QualityName(q)
    local card = EbonAPI.ClientData.Quality(q)
    local hex = ns.QualityHex(q)
    return (hex and ("|cff" .. hex) or "") .. (card and card.name or tostring(q)) .. K.R
end

function Hunt.QualityRGB(q)
    local card = EbonAPI.ClientData.Quality(q)
    if card then return card.r, card.g, card.b end
    return 1, 1, 1
end

function Hunt.Remaining()
    if state.active then return state.budget - state.spent end
    return min(budgetWanted(), charges())
end

function Hunt.Spent()
    if state.active then return state.spent end
    return state.lastSpent or 0
end

function Hunt.DrawsPlanned()
    return floor(Hunt.Remaining() / multiplier())
end

function Hunt.Waiting()
    return state.active and not state.drawCards and not offerPending()
end

function Hunt.Blocked()
    if state.active then return nil end
    local ok, code, a, b = canHunt()
    if ok then return nil end
    return why(code, a, b)
end

function Hunt.GetArmed()
    return state.armed and true or false
end

function Hunt.SetArmed(on)
    if (on and true or false) ~= (state.armed and true or false) then
        toggleGuard()
    end
end

local function start()
    ns.Wishes.Load()
    state.wantedSeen = wantedCount()
    if not ns.Draw.Install() then
        api:Degrade(api:Problem("HUNT.NO_PERK_SYSTEM"))
        return
    end
    ns.Draw.After("Show", onDrawShow)
    ns.Draw.After("Hide", refresh)
    ns.Draw.After("UpdateSinglePerk", refresh)
    api:On("SERVER_PICK_RESULT", onPickResult)
    api:On("SERVER_OFFER", onServerData)
    api:On("SERVER_ORBS", onServerData)
    if EbonAPI.Ebonhold.OnSpendRequest(directSpend) == false then
        api:Degrade(api:Problem("HUNT.NO_PERK_SYSTEM"))
    end
    ns.Watch("wishes", onWishes)
end

ns.Start("Hunt", start)
