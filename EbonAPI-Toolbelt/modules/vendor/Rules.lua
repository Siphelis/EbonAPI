local _, ns = ...

local R = {}

local TOMES = 100
local DIVERS = 15

R.ClassIds = { 2, 4, 0, 7, 3, 9, TOMES, DIVERS }

local inClassIds = {}
for _, id in ipairs(R.ClassIds) do
    inClassIds[id] = true
end

function R.Bucket(classID)
    if classID ~= nil and inClassIds[classID] then
        return classID
    end
    return DIVERS
end

function R.Family(itemID, classID)
    return R.Bucket(EbonAPI.Toolbelt.Family(itemID, classID))
end

function R.Bit(quality)
    return 2 ^ quality
end

function R.Has(mask, quality)
    mask = mask or 0
    return math.floor(mask / R.Bit(quality)) % 2 == 1
end

function R.SetBit(mask, quality, on)
    mask = mask or 0
    local has = R.Has(mask, quality)
    if on and not has then
        return mask + R.Bit(quality)
    end
    if not on and has then
        return mask - R.Bit(quality)
    end
    return mask
end

R.Slots = { "head", "neck", "shoulder", "back", "chest", "wrist", "hands", "waist", "legs", "feet", "finger", "trinket", "mainhand", "offhand", "ranged" }

local SLOT_OF = {
    INVTYPE_HEAD = "head",
    INVTYPE_NECK = "neck",
    INVTYPE_SHOULDER = "shoulder",
    INVTYPE_CLOAK = "back",
    INVTYPE_CHEST = "chest",
    INVTYPE_ROBE = "chest",
    INVTYPE_WRIST = "wrist",
    INVTYPE_HAND = "hands",
    INVTYPE_WAIST = "waist",
    INVTYPE_LEGS = "legs",
    INVTYPE_FEET = "feet",
    INVTYPE_FINGER = "finger",
    INVTYPE_TRINKET = "trinket",
    INVTYPE_WEAPON = "mainhand",
    INVTYPE_2HWEAPON = "mainhand",
    INVTYPE_WEAPONMAINHAND = "mainhand",
    INVTYPE_WEAPONOFFHAND = "offhand",
    INVTYPE_SHIELD = "offhand",
    INVTYPE_HOLDABLE = "offhand",
    INVTYPE_RANGED = "ranged",
    INVTYPE_RANGEDRIGHT = "ranged",
    INVTYPE_THROWN = "ranged",
    INVTYPE_RELIC = "ranged",
}

function R.ItemChosen(entry, settings)
    local items = (settings or {}).items or {}
    return items[entry.itemID] == true
end

function R.LevelChosen(entry, settings)
    local levels = (settings or {}).levels or {}
    local slot = SLOT_OF[entry.equipLoc]
    local level = entry.level
    if not slot or not level or level <= 0 then
        return false
    end
    local all = levels.all or 0
    local own = levels[slot] or 0
    return level < all or level < own
end

function R.Chosen(entry, settings)
    settings = settings or {}
    local matrix = settings.matrix or {}
    if R.Has(matrix[R.Family(entry.itemID, entry.classID)] or 0, entry.quality) then
        return true
    end
    return R.ItemChosen(entry, settings) or R.LevelChosen(entry, settings)
end

function R.Compute(bag, settings)
    local seen = {}
    local ids = {}
    local count = 0
    local copper = 0
    for _, entry in ipairs(bag or {}) do
        if R.Chosen(entry, settings) then
            if not seen[entry.itemID] then
                seen[entry.itemID] = true
                table.insert(ids, entry.itemID)
            end
            count = count + (entry.count or 0)
            copper = copper + (entry.price or 0) * (entry.count or 0)
        end
    end
    table.sort(ids)
    return ids, count, copper
end

ns.VendorRules = R
