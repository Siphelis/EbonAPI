local _, ns = ...

local api = ns.api
local EbonAPI = EbonAPI

local Reset = {}
ns.Reset = Reset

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
