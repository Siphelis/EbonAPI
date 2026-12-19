local _, ns = ...

local Card = {}
ns.PrioritiesCard = Card

local EbonAPI = EbonAPI

function Card.Lookup(spellId)
    local catalog = EbonAPI.EchoCatalog
    local names = catalog and catalog.Names()
    local data = names and catalog.Entry(spellId)
    local entry = data and names[catalog.NameKey(spellId) or ""]
    if entry and (entry.spellId == spellId or entry.spellIds[data.quality] == spellId) then return entry end
    return nil
end

function Card.WantedFloor(entry)
    local key = EbonAPI.EchoCatalog.GroupKey(entry.spellId) or entry.spellId
    local rows = ns.Wishes.Armed()
    for i = 1, #rows do
        if rows[i].key == key then return rows[i].floor end
    end
    return entry.quality or 0
end
