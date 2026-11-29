local _, ns = ...

local R = {}

R.ClassIds = { 2, 4, 0, 7, 5, 3, 9, 15 }

local DIVERS = 15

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

function R.Chosen(entry, settings)
    settings = settings or {}
    if settings.mode == "item" then
        local items = settings.items or {}
        return items[entry.itemID] == true
    end
    local matrix = settings.matrix or {}
    return R.Has(matrix[R.Bucket(entry.classID)] or 0, entry.quality)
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
