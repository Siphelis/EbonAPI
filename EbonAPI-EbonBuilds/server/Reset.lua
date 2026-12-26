local _, ns = ...

local api = ns.api
local EbonAPI = EbonAPI
local L = ns.L

local Reset = {}
ns.Reset = Reset

local GetSpellInfo = GetSpellInfo
local tostring, sort, tremove = tostring, table.sort, table.remove

local PICK_DELAY = 0.4
local ANSWER_TIMEOUT = 8
local NEXT, ANSWER = "Reset.next", "Reset.answer"

ns.Domain("reset")

local search

function Reset.Plan()
    local state = EbonAPI.State
    local owned = state.GetOwned()
    local orbs = state.GetOrbs()
    if owned == nil or orbs == nil then return nil end

    local locked = {}
    local lockedState = state.GetLocked()
    local lockedPerks = lockedState and lockedState.perks
    if lockedPerks then
        for i = 1, #lockedPerks do locked[lockedPerks[i].spellId] = true end
    end

    local forget, seen, keep = {}, {}, {}
    local perks = owned.perks
    if perks then
        for i = 1, #perks do
            local id = perks[i].spellId
            if id and not locked[id] and not seen[id] then
                seen[id] = true
                if ns.Hunt.Kept(id) then
                    keep[#keep + 1] = id
                else
                    forget[#forget + 1] = id
                end
            end
        end
    end

    if Reset.Running() then
        wipe(forget)
        for i = search.sent + 1, #search.list do forget[#forget + 1] = search.list[i] end
    end
    return {
        forget = forget,
        keep = keep,
        cost = #forget,
        orbs = orbs.charges or 0,
    }
end

local function obstacle(spellId)
    local data = EbonAPI.EchoCatalog.Entry(spellId)
    if not data or data.disabled then return "GONE" end
    if not data.isTome then return nil end
    if ns.Discovery.State(spellId) == "notFound" then return "TOME" end
    local disabled = EbonAPI.Ebonhold.ServiceFunction("PerkService", "IsTomeEchoDisabled")
    return disabled and disabled(spellId) == true and "TOME_OFF" or nil
end

local function wishedBefore(a, b)
    if (a.obstacle == nil) ~= (b.obstacle == nil) then return a.obstacle == nil end
    if a.quality ~= b.quality then return a.quality > b.quality end
    if a.name ~= b.name then return a.name < b.name end
    return a.spellId < b.spellId
end

local function addWish(list, seen, spellId, count)
    local catalog = EbonAPI.EchoCatalog
    local data = catalog.Entry(spellId)
    seen[catalog.GroupKey(spellId) or spellId] = true
    list[#list + 1] = {
        spellId = spellId,
        count = count,
        quality = data and data.quality or 0,
        name = GetSpellInfo(spellId) or tostring(spellId),
        obstacle = obstacle(spellId),
    }
end

local function huntedSpell(row)
    local catalog, class = EbonAPI.EchoCatalog, ns.Class()
    local members = catalog.GroupMembers(row.key)
    local best, bestQuality
    for i = 1, #members do
        local data = catalog.Entry(members[i])
        local quality = data.quality or 0
        if quality >= row.floor and ns.Rating.Playable(data, class) and (not best or quality < bestQuality) then
            best, bestQuality = members[i], quality
        end
    end
    return best
end

function Reset.Wished()
    ns.Discovery.Refresh()
    local list, seen = {}, {}
    local missing = ns.Owned.TargetMissing()
    for i = 1, #missing do addWish(list, seen, missing[i].spellId, missing[i].count) end
    local hunted = ns.Wishes.Armed()
    for i = 1, #hunted do
        local spellId = not seen[hunted[i].key] and huntedSpell(hunted[i])
        if spellId and ns.Owned.HuntWants(spellId) then addWish(list, seen, spellId, 1) end
    end
    sort(list, wishedBefore)
    return list
end

function Reset.IsFirst(spellId)
    return ns.Target.IsFirst(spellId) or ns.Wishes.Has(spellId)
end

function Reset.ToggleFirst(spellId)
    local on = not Reset.IsFirst(spellId)
    if not on then ns.Wishes.Remove(spellId) end
    ns.Target.SetFirst(spellId, on)
    return on
end

local function finish()
    search.finished = true
    api:CancelAfter(NEXT)
    api:CancelAfter(ANSWER)
    ns.Changed("reset")
end

local function lost()
    api:Notify(L.RESET_LOST, { error = true })
    finish()
end

local function owned(spellId)
    local perks = (EbonAPI.State.GetOwned() or {}).perks or {}
    for i = 1, #perks do
        if perks[i].spellId == spellId then return true end
    end
    return false
end

local function forgetNext()
    if not Reset.Running() then return end
    local list, owed = search.list, search.sent - search.done
    if owed > (search.orbs == 1 and search.picking and 1 or 0) then return end
    while list[search.sent + 1] and not owned(list[search.sent + 1]) do tremove(list, search.sent + 1) end
    if search.stopping or search.sent >= #list then
        if owed == 0 then finish() end
        return
    end
    if search.orbs > 1 and #EbonAPI.State.GetTable() > 0 then return end
    search.sent = search.sent + 1
    local result = EbonAPI.Actions.SpendOrbs({ list[search.sent] }, search.orbs)
    if not (result and result.sent) then
        search.sent = search.sent - 1
        lost()
        return
    end
    api:After(ANSWER, ANSWER_TIMEOUT, lost)
    ns.Changed("reset")
end

local function onOffer()
    api:CancelAfter(ANSWER)
end

local function onGesture(_, gesture)
    if gesture.gesture ~= "pick" or not Reset.Running() then return end
    search.picking = gesture.orb == true
    if search.orbs == 1 and search.picking then forgetNext() end
end

local function onPickResult(_, result)
    if not Reset.Running() then return end
    if result.ok and search.picking then search.done = search.done + 1 end
    search.picking = nil
    if not result.ok then return end
    if search.orbs == 1 then forgetNext() else api:After(NEXT, PICK_DELAY, forgetNext) end
    ns.Changed("reset")
end

function Reset.Running()
    return search ~= nil and not search.finished
end

function Reset.Search()
    return search
end

function Reset.Left()
    return Reset.Running() and not search.stopping and #search.list - search.sent or 0
end

function Reset.Step(spellId)
    if Reset.Running() and search.list[search.sent] == spellId then return search.sent, #search.list end
end

function Reset.Close()
    if search and search.finished then search = nil end
end

function Reset.Stop()
    if not Reset.Running() then return end
    search.stopping = true
    if search.sent == search.done then finish() else ns.Changed("reset") end
end

function Reset.Run(orbs)
    local plan = Reset.Plan()
    if Reset.Running() or not plan or plan.cost == 0 or plan.orbs < plan.cost * orbs then return false end
    if ns.Hunt.State().active then return false, L.RESET_HUNT_FIRST end
    if #EbonAPI.State.GetTable() > 0 or EbonAPI.Ebonhold.IsOfferPending() then return false, L.RESET_CHOICE_FIRST end
    search = { list = plan.forget, orbs = orbs, sent = 0, done = 0, reserve = plan.orbs }
    forgetNext()
    return true
end

ns.Start("Reset", function()
    api:On("SERVER_OFFER", onOffer)
    api:On("CLIENT_ECHO_GESTURE", onGesture)
    api:On("SERVER_PICK_RESULT", onPickResult)
end)
