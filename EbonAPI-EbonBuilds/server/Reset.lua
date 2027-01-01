local _, ns = ...

local api = ns.api
local EbonAPI = EbonAPI
local L = ns.L

local Reset = {}
ns.Reset = Reset

local GetSpellInfo, GetTime = GetSpellInfo, GetTime
local tostring, sort, tremove = tostring, table.sort, table.remove

local FASTEST, GAIN, DECAY = 0.2, 0.7, 0.93
local ANSWER_TIMEOUT = 8
local NEXT, ANSWER = "Reset.next", "Reset.answer"

ns.Domain("reset")

local search
local loop = false

local function unwanted(place)
    local spellId = search.cells[place]
    return spellId and not ns.Hunt.Kept(spellId)
end

function Reset.Ahead()
    local ahead = {}
    for i = search.at + 1, #search.list do ahead[search.list[i]] = true end
    return ahead
end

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

    local running, looping = Reset.Running(), Reset.Looping()
    if running then
        wipe(forget)
        local ahead = Reset.Ahead()
        for place = 1, #search.cells do
            if ahead[place] or looping and unwanted(place) then forget[#forget + 1] = search.cells[place] end
        end
    end
    return {
        forget = forget,
        keep = keep,
        cost = running and looping and #search.list or #forget,
        least = looping and 1 or #forget,
        looping = looping,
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

local missing, missingAt

function Reset.Missing()
    if missingAt ~= GetTime() then
        local first = Reset.Wished()[1]
        missing, missingAt = first ~= nil and not first.obstacle, GetTime()
    end
    return missing
end

function Reset.Looping()
    return loop and Reset.Missing()
end

function Reset.SetLoop(on)
    loop = on
    ns.Changed("reset")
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

local function finish(reason)
    search.finished, loop = reason, false
    api:CancelAfter(NEXT)
    api:CancelAfter(ANSWER)
    ns.Changed("reset")
end

local function lost()
    api:Notify(L.RESET_LOST, { error = true })
    search.at = search.at - search.sent + search.done
    finish("SEARCH_STOPPED")
end

local function owned(spellId)
    local perks = (EbonAPI.State.GetOwned() or {}).perks or {}
    for i = 1, #perks do
        if perks[i].spellId == spellId then return true end
    end
    return false
end

local function nextTour()
    search.list, search.at, search.tour = {}, 0, search.tour + 1
    for place = 1, #search.cells do
        if unwanted(place) then search.list[#search.list + 1] = place end
    end
end

local function forgetNext()
    if not Reset.Running() then return end
    local owed, cells = search.sent - search.done, search.cells
    if owed > (search.orbs == 1 and search.picking and not search.found and 1 or 0) then return end
    while search.tour == 1 and search.at < #search.list and not owned(cells[search.list[search.at + 1]]) do
        cells[tremove(search.list, search.at + 1)] = false
    end
    if loop and owed == 0 and not search.stopping then
        if search.found and not owned(search.found) then return api:After(ANSWER, ANSWER_TIMEOUT, lost) end
        if not Reset.Missing() then return finish("SEARCH_DONE") end
        if search.at == #search.list then nextTour() end
    end
    local ended = search.stopping and "SEARCH_STOPPED" or search.at == #search.list and "SEARCH_DONE"
        or EbonAPI.State.GetOrbs().charges < search.orbs and "SEARCH_SHORT"
    if ended then return owed == 0 and finish(ended) end
    if search.orbs > 1 and #EbonAPI.State.GetTable() > 0 then return end
    search.at, search.sent, search.last = search.at + 1, search.sent + 1, GetTime()
    local place = search.list[search.at]
    local result = EbonAPI.Actions.SpendOrbs({ cells[place] }, search.orbs)
    cells[place] = false
    if not (result and result.sent) then return lost() end
    api:After(ANSWER, ANSWER_TIMEOUT, lost)
    ns.Changed("reset")
end

local function resume()
    if Reset.Running() then api:After(NEXT, ns.K.FRAME, forgetNext) end
end

local function onOffer()
    api:CancelAfter(ANSWER)
end

local function onGesture(_, gesture)
    if not Reset.Running() then return end
    if gesture.gesture ~= "pick" then
        search.last = GetTime()
        return
    end
    search.picking = gesture.orb == true
    if not search.picking then return end
    local place = search.list[search.at]
    search.cells[place] = gesture.spellId
    search.trail[#search.trail + 1] = place
    search.found = loop and ns.Hunt.Kept(gesture.spellId) and gesture.spellId
    forgetNext()
end

local function onPickResult(_, result)
    if not Reset.Running() then return end
    if result.ok and search.picking then search.done = search.done + 1 end
    search.picking = nil
    if not result.ok then return end
    resume()
    ns.Changed("reset")
end

function Reset.Running()
    return search ~= nil and not search.finished
end

function Reset.Search()
    return search
end

function Reset.Left()
    return Reset.Running() and not search.stopping and #search.list - search.at + (loop and 1 or 0) or 0
end

function Reset.Progress()
    return #search.cells - #search.list + search.at, #search.cells
end

function Reset.Step(spellId)
    if Reset.Running() and search.cells[search.list[search.at]] == spellId then return Reset.Progress() end
end

function Reset.Slowness()
    return DECAY ^ (search.sent - 1)
end

function Reset.Wait()
    return search.last + FASTEST + GAIN * Reset.Slowness() - GetTime()
end

function Reset.Close()
    if search and search.finished then search = nil end
end

function Reset.Stop()
    if not Reset.Running() then return end
    search.stopping = true
    forgetNext()
    ns.Changed("reset")
end

function Reset.Run(orbs)
    local plan = Reset.Plan()
    if Reset.Running() or not plan or plan.cost == 0 or plan.orbs < plan.least * orbs then return false end
    if ns.Hunt.State().active then return false, L.RESET_HUNT_FIRST end
    if #EbonAPI.State.GetTable() > 0 or EbonAPI.Ebonhold.IsOfferPending() then return false, L.RESET_CHOICE_FIRST end
    loop = plan.looping
    search = { cells = plan.forget, trail = {}, orbs = orbs, sent = 0, done = 0, tour = 0, reserve = plan.orbs }
    nextTour()
    forgetNext()
    return true
end

ns.Start("Reset", function()
    api:On("SERVER_OFFER", onOffer)
    api:On("CLIENT_ECHO_GESTURE", onGesture)
    api:On("SERVER_PICK_RESULT", onPickResult)
    api:On("SERVER_PERKS", resume)
end)
