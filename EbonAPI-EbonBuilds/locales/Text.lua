local _, ns = ...

local L = ns.L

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

ns.FamilyName = EbonAPI.ClientData.FamilyName

function ns.ClassName(token)
    local card = token and EbonAPI.ClientData.Class(token)
    return card and card.name or token or L.UNKNOWN
end

function ns.ActionName(action)
    local textKey = ACTION_TEXT[action]
    return textKey and L[textKey] or action
end
