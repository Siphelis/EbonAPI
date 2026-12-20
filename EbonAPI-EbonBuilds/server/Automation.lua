local _, ns = ...

local Automation = {}
ns.Automation = Automation

local api = ns.api
local L = ns.L
local wipe = wipe
local UnitLevel = UnitLevel
local FRAME = ns.K.FRAME
local MAX_LEVEL = 80

local EVAL_STEP = "Automation.eval"
local MISSING = "AUTOMATION.PERK_UI_MISSING"

local offer
local held, picking = false, false
local frozen = {}
local unconfirmed = 0
local evaluating = false
local maxLevel = 0
local missing = false
local defaultBuild
local drawn = {}

local function hasPerkApi()
    return (EbonAPI.Ebonhold.IsPresent() and EbonAPI.EchoCatalog.Database()) and true or false
end

local function automatedBuild()
    if ns.Hunt.HoldsDraw() or not ns.Settings.AutomationOn() then return nil end
    local build = ns.Builds.GetActive()
    if not build then
        if not defaultBuild then
            defaultBuild = { settings = ns.Builds.DefaultSettings(), echoWeights = {}, lockedEchoes = {} }
        end
        return defaultBuild
    end
    return build
end

local function shouldAutomate()
    return hasPerkApi() and automatedBuild() ~= nil
end

local function track(level)
    if level == 1 and maxLevel > 1 then
        maxLevel = 1
        ns.Changed("run")
    elseif level > maxLevel then
        maxLevel = level
    end
end

local function send(action, index, spellId)
    local actions = EbonAPI.Actions
    if action == "Freeze" then
        return actions.FreezeEcho(index - 1).sent
    elseif action == "Banish" then
        return actions.BanishEcho(index - 1).sent
    elseif action == "Reroll" then
        return actions.RerollEchoes().sent
    elseif action == "Memory declined" then
        local r = actions.DrawMemory()
        return r and r.sent
    end
    return actions.SelectEcho(spellId).sent
end

local startEval

local function conceal()
    local choices = offer
    ns.Draw.HideNative()
    offer, held = choices, true
end

local function reveal()
    held = false
    ns.Draw.ShowNative(offer)
end

local function acted(action, index)
    if action == "Freeze" then
        frozen[index] = true
        unconfirmed = unconfirmed + 1
    end
    track(UnitLevel("player"))
    ns.Changed("auto", action, index)
    if action == "Freeze" then startEval() end
end

local function drawsLeft()
    local rolls = EbonAPI.Ebonhold.ServiceFunction("PerkService", "GetPendingRollsCount")
    local orbs = EbonAPI.State.GetOrbs()
    return UnitLevel("player") < MAX_LEVEL or (rolls and rolls() or 0) > 1 or (orbs and orbs.pendingOffers or 0) > 1
end

local function describe(dealt)
    drawn.orb = EbonAPI.Ebonhold.IsOfferPending() == true
    drawn.last = not drawsLeft()
    drawn.opening = dealt.specDraw ~= nil and dealt.specDraw.chosen == 0
    return drawn
end

local function decide()
    local build = automatedBuild()
    if not build then return false end
    local dealt = EbonAPI.State.GetOffer()
    local choices = dealt and dealt.choices
    if not choices or #choices == 0 then return false end
    local Auto = ns.Auto
    if not Auto.Score(build, choices, EbonAPI.State.GetRun(), unconfirmed, frozen, describe(dealt)) then return false end
    local skip = 0
    while true do
        local action, index, spellId = Auto.Decide(skip)
        if not action then
            if drawn.opening and skip == 0 then api:Notify(L.AUTO_CHOOSE_SPEC) end
            return false
        end
        if action == "Select" then wipe(frozen) end
        if send(action, index, spellId) then
            picking = action:find("Select", 1, true) == 1
            if offer and not held and not picking then conceal() end
            acted(action, index)
            return true
        end
        skip = skip + 1
    end
end

local function evaluate()
    if evaluating or not hasPerkApi() then return false end
    evaluating = true
    local result = api:Guard("Automation.Decide", decide)
    evaluating = false
    return result or false
end

local function onEval()
    if not evaluate() and held then reveal() end
end

startEval = function()
    local delay = ns.db.account.settings.evalDelay or 2
    if delay < FRAME then delay = FRAME end
    api:After(EVAL_STEP, delay, onEval)
end

function Automation.ManagesSouvenirs()
    if not shouldAutomate() then return nil end
    local build = automatedBuild()
    local settings = build and build.settings
    return not (settings and settings.manageSouvenirs == false)
end

function Automation.Scored()
    return ns.Auto.Cards()
end

local function mayAct()
    if not shouldAutomate() then return false end
    return Automation.ManagesSouvenirs() or not EbonAPI.Ebonhold.HasMemoryCard()
end

local function take(choices)
    wipe(frozen)
    offer, picking = choices, false
    held = mayAct()
    if held then startEval() end
    return held
end

local function resume()
    if mayAct() then startEval() end
end

local function settled()
    offer, held, picking = nil, false, false
end

local function refused()
    if not picking then return end
    picking = false
    if held then reveal() end
end

local function engage()
    if not offer or held or picking or not mayAct() then return end
    for i = 1, #offer do
        if offer[i].justFrozen then frozen[i] = true end
    end
    startEval()
end

local function release()
    api:CancelAfter(EVAL_STEP)
    if held and not picking then reveal() end
end

local function onSetting(_, key)
    if key ~= "automation" then return end
    if ns.Settings.AutomationOn() then engage() else release() end
end

local function onHunt(_, kind)
    if kind ~= "guard" then return end
    if ns.Hunt.HoldsDraw() then release() else engage() end
end

local function wire()
    if not ns.Draw.Install() then return false end
    ns.Draw.Take(take)
    ns.Draw.After("UpdateSinglePerk", resume)
    ns.Draw.After("ResetSelection", refused)
    ns.Draw.After("Hide", settled)
    return true
end

local function runData()
    unconfirmed = 0
end

local function entering()
    track(UnitLevel("player"))
    if missing and wire() then
        missing = false
        api:Restore(MISSING)
    end
end

local function unitLevel(unit)
    if unit == "player" then track(UnitLevel("player")) end
end

ns.Start("Automation", function()
    api:On("SERVER_RUN_DATA", runData)
    ns.Watch("settings", onSetting)
    ns.Watch("hunt", onHunt)
    api:OnEvent("PLAYER_ENTERING_WORLD", entering)
    api:OnEvent("UNIT_LEVEL", unitLevel)
    api:OnEvent("PLAYER_LEVEL_UP", track)
    track(UnitLevel("player"))
    if not wire() then
        missing = true
        api:Degrade(api:Problem(MISSING))
    end
end)
