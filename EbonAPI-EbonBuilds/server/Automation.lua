local _, ns = ...

local Automation = {}
ns.Automation = Automation

local api = ns.api
local wipe = wipe
local UnitLevel = UnitLevel
local FRAME = ns.K.FRAME

local EVAL_STEP = "Automation.eval"
local MISSING = "AUTOMATION.PERK_UI_MISSING"

local pendingChoices
local frozen = {}
local unconfirmed = 0
local evaluating = false
local maxLevel = 0
local missing = false
local defaultBuild

local function hasPerkApi()
    return (EbonAPI.Ebonhold.IsPresent() and EbonAPI.EchoCatalog.Database()) and true or false
end

local function automatedBuild()
    if ns.Hunt.IsHunting() then return nil end
    local build = ns.Builds.GetActive()
    if not build then
        if not defaultBuild then
            defaultBuild = { settings = ns.Builds.DefaultSettings(), echoWeights = {}, lockedEchoes = {} }
        end
        return defaultBuild
    end
    return build.automationEnabled and build or nil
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

local function acted(action, index)
    if action == "Freeze" then
        frozen[index] = true
        unconfirmed = unconfirmed + 1
    end
    track(UnitLevel("player"))
    ns.Changed("auto", action, index)
    if action == "Freeze" then startEval() end
end

local function decide()
    local build = automatedBuild()
    if not build then return false end
    local offer = EbonAPI.State.GetOffer()
    local choices = offer and offer.choices
    if not choices or #choices == 0 then return false end
    local Auto = ns.Auto
    if not Auto.Score(build, choices, EbonAPI.State.GetRun(), unconfirmed, frozen) then return false end
    local skip = 0
    while true do
        local action, index, spellId = Auto.Decide(skip)
        if not action then return false end
        if action == "Select" then wipe(frozen) end
        if send(action, index, spellId) then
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
    if evaluate() then
        pendingChoices = nil
        return
    end
    if pendingChoices then ns.Draw.ShowNative(pendingChoices) end
    pendingChoices = nil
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

local function take(choices)
    wipe(frozen)
    if not shouldAutomate() then return false end
    if Automation.ManagesSouvenirs() == false and EbonAPI.Ebonhold.HasMemoryCard() then
        return false
    end
    pendingChoices = choices
    startEval()
    return true
end

local function resume()
    if shouldAutomate() then startEval() end
end

local function wire()
    if not ns.Draw.Install() then return false end
    ns.Draw.Take(take)
    ns.Draw.After("UpdateSinglePerk", resume)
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
    api:OnEvent("PLAYER_ENTERING_WORLD", entering)
    api:OnEvent("UNIT_LEVEL", unitLevel)
    api:OnEvent("PLAYER_LEVEL_UP", track)
    track(UnitLevel("player"))
    if not wire() then
        missing = true
        api:Degrade(api:Problem(MISSING))
    end
end)
