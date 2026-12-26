local _, ns = ...

local Affix = {}
ns.Affix = Affix

local L = ns.L
local K = ns.K
local format, match = string.format, string.match

local ITEM_FIELD = "item:%d+"

Affix.ICON_SIZE = 46 * 0.8

Affix.CATEGORY_KEYS = { "offensive", "defensive", "resource", "utility", "mobility" }
Affix.CATEGORY_TEXT = {
    "AFF_CATEGORY_OFFENSIVE", "AFF_CATEGORY_DEFENSIVE", "AFF_CATEGORY_RESOURCE",
    "AFF_CATEGORY_UTILITY", "AFF_CATEGORY_MOBILITY",
}
Affix.CATEGORY_ICONS = {
    "Interface\\Icons\\Ability_Warrior_OffensiveStance",
    "Interface\\Icons\\Ability_Warrior_DefensiveStance",
    "Interface\\Icons\\INV_Elemental_Mote_Mana",
    "Interface\\Icons\\INV_Misc_Gear_01",
    "Interface\\Icons\\Ability_Rogue_Sprint",
}
Affix.CATEGORY_COLORS = {
    { 0xE0 / 255, 0x5A / 255, 0x4E / 255 },
    { 0x4A / 255, 0x9B / 255, 0xE0 / 255 },
    { 0x4C / 255, 0xC2 / 255, 0x6A / 255 },
    { 0xF0 / 255, 0x8A / 255, 0x28 / 255 },
    { 0xB0 / 255, 0x6A / 255, 0xE0 / 255 },
}

Affix.UPGRADE_GREEN = "|cff20ff20"
Affix.UPGRADE_RED = "|cffff2020"
Affix.TIP_GREEN = "|cff1eff00"
Affix.TIP_RED = "|cffff4040"
Affix.TIP_GREY = "|cff9d9d9d"

local SLOTS = {
    { key = "AFF_SLOT_HEAD", slot = 1, loc = "INVTYPE_HEAD" },
    { key = "AFF_SLOT_NECK", slot = 2, loc = "INVTYPE_NECK" },
    { key = "AFF_SLOT_SHOULDERS", slot = 3, loc = "INVTYPE_SHOULDER" },
    { key = "AFF_SLOT_BACK", slot = 15, loc = "INVTYPE_CLOAK" },
    { key = "AFF_SLOT_CHEST", slot = 5, loc = "INVTYPE_CHEST" },
    { key = "AFF_SLOT_WRISTS", slot = 9, loc = "INVTYPE_WRIST" },
    { key = "AFF_SLOT_HANDS", slot = 10, loc = "INVTYPE_HAND" },
    { key = "AFF_SLOT_WAIST", slot = 6, loc = "INVTYPE_WAIST" },
    { key = "AFF_SLOT_LEGS", slot = 7, loc = "INVTYPE_LEGS" },
    { key = "AFF_SLOT_FEET", slot = 8, loc = "INVTYPE_FEET" },
    { key = "AFF_SLOT_RING1", slot = 11, loc = "INVTYPE_FINGER" },
    { key = "AFF_SLOT_RING2", slot = 12, loc = "INVTYPE_FINGER" },
    { key = "AFF_SLOT_TRINKET1", slot = 13, loc = "INVTYPE_TRINKET" },
    { key = "AFF_SLOT_TRINKET2", slot = 14, loc = "INVTYPE_TRINKET" },
    { key = "AFF_SLOT_WEAPON", slot = 16, loc = "INVTYPE_WEAPON" },
    { key = "AFF_SLOT_WEAPON", slot = 17, loc = "INVTYPE_WEAPONOFFHAND" },
    { key = "AFF_SLOT_RANGED", slot = 18, loc = "INVTYPE_RANGED", global = "INVTYPE_RANGED" },
}
Affix.SLOTS = SLOTS

local SLOT_INDEX = {}
for index = 1, #SLOTS do
    SLOT_INDEX[SLOTS[index].slot] = index
end
Affix.SLOT_INDEX = SLOT_INDEX

function Affix.PieceLink(piece)
    if not piece.bag then return GetInventoryItemLink("player", piece.slot) end
    local link = GetContainerItemLink(piece.bag, piece.slot)
    return link and match(link, ITEM_FIELD) == match(piece.itemLink, ITEM_FIELD) and link or nil
end

function Affix.SlotName(def)
    if def.global then return _G[def.global] end
    return L[def.key]
end

function Affix.Title(name, rank)
    if not rank then return name end
    return format(L.AFF_TIP_TITLE, name, K.ROMAN[rank] or tostring(rank))
end
