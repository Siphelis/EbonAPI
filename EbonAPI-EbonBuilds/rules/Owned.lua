local _, ns = ...

local Owned = {}
ns.Owned = Owned

local api = ns.api

local GRANTED = 18
local NONE = {}

local source, owned

function Owned.GetOwnedEchoes()
    local state = api:ServerState(GRANTED)
    if not state then
        if EbonAPI.Ebonhold.HasNoGrantedPerk() == true then return NONE end
        return nil
    end
    if state ~= source then
        local perks = state.perks
        local list = {}
        for i = 1, #perks do
            local p = perks[i]
            list[p.spellId] = {
                stacks = p.stack,
                maxStack = p.maxStack,
                quality = p.quality,
                locked = p.locked,
            }
        end
        source, owned = state, list
    end
    return owned
end

local lockedSlots = ns.K.LOCKED_SLOTS

function Owned.LockedSlots()
    local state = api:ServerState(GRANTED)
    local max = state and state.maxSlots
    if max and max > 0 then lockedSlots = max end
    return lockedSlots
end
