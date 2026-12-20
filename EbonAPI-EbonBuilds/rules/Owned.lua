local _, ns = ...

local Owned = {}
ns.Owned = Owned

local EbonAPI = EbonAPI
local pairs = pairs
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

local function stacks(spellId)
    local echo = (Owned.GetOwnedEchoes() or NONE)[spellId]
    return echo and echo.stacks or 0
end

local function members(spellId)
    local catalog = EbonAPI.EchoCatalog
    return catalog.GroupMembers(catalog.GroupKey(spellId) or spellId) or NONE
end

local function missing(echo)
    return (echo.stacks or 1) - stacks(echo.spellId)
end

local function groupShort(spellId, wished)
    local group = members(spellId)
    local short = 0
    for i = 1, #wished do short = short + (wished[i].stacks or 1) end
    for i = 1, #group do short = short - stacks(group[i]) end
    return short > 0
end

function Owned.TargetWants(spellId)
    local exact, wished = ns.Target.Aimed(spellId)
    if exact then return not exact.avoid and missing(exact) > 0 and "exact" or nil end
    return wished and groupShort(spellId, wished) and "other" or nil
end

function Owned.TargetKeeps(spellId)
    local exact, wished = ns.Target.Aimed(spellId)
    if exact then return not exact.avoid end
    for i = 1, #(wished or NONE) do
        if missing(wished[i]) > 0 then return true end
    end
    return false
end

function Owned.TargetMissing()
    local out = {}
    for spellId, echo in pairs(ns.Target.Index()) do
        local count = not echo.avoid and missing(echo) or 0
        if count > 0 then out[#out + 1] = { spellId = spellId, count = count } end
    end
    return out
end

function Owned.HuntWants(spellId)
    if not ns.Wishes.Has(spellId) then return false end
    local floor, group = ns.Wishes.Floor(spellId), members(spellId)
    for i = 1, #group do
        if stacks(group[i]) > 0 and (EbonAPI.EchoCatalog.Entry(group[i]).quality or 0) >= floor then return false end
    end
    return true
end
