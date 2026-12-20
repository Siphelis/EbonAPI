local folder, ns = ...

local EbonAPI = EbonAPI
local api = EbonAPI:NewAddon("EbonBuilds", 2, 1, { icon = "Spell_Shadow_SoulGem" })

EbonBuilds = ns

ns.NAME = "EbonBuilds"
ns.FOLDER = folder
ns.api = api
ns.db = api:DB({
    account = {
        settings = { evalDelay = 2, toastDuration = 3, huntBudget = 10 },
    },
    character = { automation = true },
})

local L = api:Locale({ enUS = {} })
ns.L = L

local FRAME = 0.01

ns.K = {
    SAVED_SLOTS = 10,
    LOCKED_SLOTS = 6,
    SPECS = 3,
    TOTAL_STACKS = 85,
    REPLY_DELAY = 5,
    FRAME = FRAME,
    UNKNOWN_ICON = "Interface\\Icons\\INV_Misc_QuestionMark",
    EMPTY_SLOT = "Interface\\Buttons\\UI-EmptySlot",
    SOLID = "Interface\\Buttons\\WHITE8X8",
    ROMAN = { "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X" },
    GOLD = "|cffFFD100",
    RED = "|cffff5555",
    GREEN = "|cff19ff19",
    GREY = "|cff888888",
    R = "|r",
}

local gen = {}
local events = {}
ns.gen = gen

local function domain(name)
    if gen[name] == nil then
        gen[name] = 0
        events[name] = "EBONBUILDS_" .. string.upper(name)
    end
end
ns.Domain = domain

domain("builds")
domain("active")
domain("settings")
domain("wishes")
domain("favorites")
domain("target")
domain("players")
domain("recovered")
domain("filter")
domain("run")
domain("hunt")
domain("auto")

function ns.Changed(name, a, b)
    gen[name] = gen[name] + 1
    api:Emit(events[name], a, b)
end

function ns.Watch(name, fn)
    local event = events[name]
    if not event then
        error("EbonBuilds: unknown domain '" .. tostring(name) .. "'", 2)
    end
    return api:On(event, fn)
end

function ns.Painter(id, shown, paint)
    local queued = false
    local function run()
        queued = false
        if shown() then paint() end
    end
    return function()
        if queued or not shown() then return end
        queued = true
        api:After(id, FRAME, run)
    end
end

function ns.Text(key)
    local text = L[key]
    if text == nil then return key end
    return text
end

local classToken

function ns.Class()
    if not classToken then
        local _, token = UnitClass("player")
        classToken = token
    end
    return classToken
end

local specTab

function ns.TalentSpec()
    if specTab then return specTab end
    local bestPoints = 0
    for i = 1, ns.K.SPECS do
        local _, _, points = GetTalentTabInfo(i)
        points = points or 0
        if points > bestPoints then
            specTab, bestPoints = i, points
        end
    end
    return specTab
end

function ns.Spec()
    return ns.TalentSpec() or 1
end

local function specChanged()
    specTab = nil
end

api:OnEvent("PLAYER_TALENT_UPDATE", specChanged)
api:OnEvent("CHARACTER_POINTS_CHANGED", specChanged)
api:OnEvent("ACTIVE_TALENT_GROUP_CHANGED", specChanged)

function ns.QualityHex(quality)
    local card = EbonAPI.ClientData.Quality(quality)
    return card and card.hex
end

local families

function ns.NormFamily(family)
    if family == nil then return nil end
    local data = EbonAPI.ClientData
    if not families then
        families = {}
        local cards = data.Families()
        for i = 1, #cards do families[cards[i].key] = true end
    end
    local key = data.Family(family)
    if families[key] then return key end
    return nil
end

function ns.CompleteBuild(echoesText, lockedText)
    local profile = EbonAPI.Profile
    if not profile then return false end
    local ids, stacks, count = profile.DecodeBuild(echoesText)
    if not ids then return false end
    local total = 0
    for i = 1, count do total = total + stacks[i] end
    if total ~= ns.K.TOTAL_STACKS then return false end
    local locked, lockedCount = profile.DecodeLocked(lockedText)
    return locked ~= nil and lockedCount == ns.K.LOCKED_SLOTS
end

local starters, steps = {}, {}

function ns.Start(name, fn)
    local n = #starters + 1
    starters[n] = fn
    steps[n] = "Start." .. name
end

function ns.Boot()
    api:Off("READY", ns.Boot)
    if not EbonAPI.Ebonhold.IsPresent() then return end
    for i = 1, #starters do
        api:Guard(steps[i], starters[i])
    end
end
