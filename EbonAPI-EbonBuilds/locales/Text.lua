local _, ns = ...

local L = ns.L
local lower = string.lower

local FAMILY_CANON = {
    tank = "Tank", healer = "Healer", melee = "Melee", ranged = "Ranged",
    caster = "Caster", survival = "Survivability", survivability = "Survivability",
    Tank = "Tank", Healer = "Healer", Melee = "Melee", Ranged = "Ranged",
    Caster = "Caster", Survivability = "Survivability",
}

local FAMILY_GLOBAL = { Tank = "TANK", Healer = "HEALER", Melee = "MELEE", Ranged = "RANGED" }

local FAMILY_TEXT = {
    Caster = "FAMILY_CASTER",
    Survivability = "FAMILY_SURVIVABILITY",
    ["No family"] = "FAMILY_NO_FAMILY",
}

local ACTION_TEXT = {
    Select = "ACTION_SELECT",
    ["Select (Locked)"] = "ACTION_SELECT__LOCKED_",
    ["Select (Memory)"] = "ACTION_SELECT__MEMORY_",
    ["Select (Spec)"] = "ACTION_SELECT__SPEC_",
    ["Select (Target)"] = "ACTION_SELECT__TARGET_",
    ["Memory declined"] = "ACTION_MEMORY_DECLINED",
    Banish = "ACTION_BANISH",
    Reroll = "ACTION_REROLL",
    Freeze = "ACTION_FREEZE",
}

function ns.FamilyName(key)
    if key == nil or key == "None" then return L.FAMILY_NO_FAMILY end
    local canon = key
    if type(key) == "string" then
        canon = FAMILY_CANON[key] or FAMILY_CANON[lower(key)] or key
    end
    local globalName = FAMILY_GLOBAL[canon]
    if globalName then
        local value = _G[globalName]
        if type(value) == "string" and value ~= "" then return value end
    end
    local textKey = FAMILY_TEXT[canon]
    return textKey and L[textKey] or key
end

function ns.ClassName(token)
    local card = token and EbonAPI.ClientData.Class(token)
    return card and card.name or token or L.UNKNOWN
end

function ns.ActionName(action)
    local textKey = ACTION_TEXT[action]
    return textKey and L[textKey] or action
end
