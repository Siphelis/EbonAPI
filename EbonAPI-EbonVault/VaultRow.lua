local _, ns = ...

local Row = {}
ns.VaultRow = Row

local function indexOf(row, id)
    for i = 1, #row do
        if row[i] == id then
            return i
        end
    end
    return nil
end

function Row.New()
    return {}
end

function Row.Add(row, id)
    if indexOf(row, id) then
        return false
    end
    row[#row + 1] = id
    return true
end

function Row.Remove(row, id)
    local at = indexOf(row, id)
    if not at then
        return false
    end
    table.remove(row, at)
    return true
end

function Row.Has(row, id)
    return indexOf(row, id) ~= nil
end

function Row.Anchor(row)
    return row[1]
end

function Row.List(row)
    local out = {}
    for i = 1, #row do
        out[i] = row[i]
    end
    return out
end

function Row.Direction(centreX, largeurEcran)
    if centreX < largeurEcran / 2 then
        return 1
    end
    return -1
end

function Row.Lift(baseTop, wanted, height, screenTop)
    local top = math.min(baseTop + wanted, screenTop)
    if top - height < 0 then
        top = math.min(height, screenTop)
    end
    return top - baseTop
end
