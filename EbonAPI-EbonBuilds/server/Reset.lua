local _, ns = ...

local api = ns.api
local EbonAPI = EbonAPI

local Reset = {}
ns.Reset = Reset

local GetSpellInfo = GetSpellInfo
local tostring, sort = tostring, table.sort

local waiting = false

local function onOrbs()
    if not waiting then return end
    waiting = false
    api:Off("SERVER_ORBS", onOrbs)
    api:After("Reset.granted", 1, EbonAPI.Actions.RequestGrantedEchoes)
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

    local held = orbs.charges or 0
    return {
        forget = forget,
        kept = #keep,
        keep = keep,
        cost = #forget,
        orbs = held,
        enough = held >= #forget,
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

function Reset.Run()
    local plan = Reset.Plan()
    if not plan then return false, "UNKNOWN" end
    if plan.cost == 0 then return false, "EMPTY" end
    if not plan.enough then return false, "SHORT_ORBS" end
    local result = EbonAPI.Actions.SpendOrbs(plan.forget)
    local sent = result and result.sent == true
    if sent then
        waiting = false
        api:On("SERVER_ORBS", onOrbs)
        waiting = true
    end
    EbonAPI.Actions.RequestOrbCharges()
    if sent then return true, plan end
    return false, "NOT_SENT"
end
