local _, ns = ...

local Rating = {}
ns.Rating = Rating

local Matrix = ns.Matrix
local Key = Matrix.Key

local floor, min, sort, wipe, pairs = math.floor, math.min, table.sort, wipe, pairs
local band = bit.band

local TOP = 5
local BAN_ZERO = 0.5
local PARTNERS = 3
local PARTNER_BUILDS = 3
local PARTNER_GAIN = 0.15
local EPSILON = 1e-9

Rating.TOP = TOP

local spreads = {}
local seen = {}
local together, count = {}, {}
local pickK, pickG, pickUsed = {}, {}, {}

local function playable(data, class)
    local mask = data.classMask
    local own = mask and mask ~= 0 and EbonAPI.EchoCatalog.ClassBit(class)
    return not own or band(mask, own) ~= 0
end

local function countBelow(list, value, inclusive)
    local lo, hi = 1, #list + 1
    while lo < hi do
        local mid = floor((lo + hi) / 2)
        local item = list[mid]
        if item < value - EPSILON or (inclusive and item <= value + EPSILON) then lo = mid + 1 else hi = mid end
    end
    return lo - 1
end

function Rating.Grade(sorted, value)
    local n = #sorted
    if n == 0 or value == nil then return nil end
    local below = countBelow(sorted, value, false)
    local upTo = countBelow(sorted, value, true)
    local stars = floor((below + (upTo - below) / 2) / n * TOP) + 1
    if stars > TOP then stars = TOP end
    return stars
end

local function spread(class, owned)
    local version = Matrix.Version()
    local db = EbonAPI.EchoCatalog.Database()
    local slot = spreads[class]
    if slot then
        if slot.version == version and slot.owned == owned and slot.db == db then return slot.list end
    else
        slot = { list = {} }
        spreads[class] = slot
    end
    local list = slot.list
    wipe(list)
    wipe(seen)
    local n = 0
    if db then
        for id, data in pairs(db) do
            if playable(data, class) then
                local k = Key(id)
                if not seen[k] then
                    seen[k] = true
                    local raw = Matrix.RawRate(id, class)
                    if raw and raw > 0 then
                        local note = Matrix.CombinedScore(id, class)
                        if note then
                            n = n + 1
                            list[n] = note
                        end
                    end
                end
            end
        end
    end
    sort(list)
    slot.version, slot.owned, slot.db = version, owned, db
    return list
end

function Rating.Stars(spellId, class)
    local playerClass = ns.Class()
    class = class or playerClass
    local catalog = EbonAPI.EchoCatalog
    local data = class and spellId and catalog.Entry(spellId)
    if not data or not playable(data, class) then return nil end

    local ban = Matrix.BanVoteRate(spellId, class) or 0
    if ban >= BAN_ZERO then return 0 end
    if class == playerClass then
        local build = ns.Builds.GetActive()
        local spec = (build and build.spec) or ns.Spec()
        if ns.Weights.IsOwnSpec(data, class, spec) then return TOP end
        if data.classMask == catalog.ClassBit(class) and data.families then
            local info = EbonAPI.ClientData.Spec(class, spec)
            local role = info and info.role
            if role then
                local families = data.families
                for i = 1, #families do
                    if families[i] == role then return TOP end
                end
            end
        end
    end

    local note = Matrix.CombinedScore(spellId, class)
    if note == nil then return nil end
    local owned = class == playerClass and ns.Owned.GetOwnedEchoes() or nil
    return Rating.Grade(spread(class, owned), note)
end

function Rating.Partners(spellId)
    local class = ns.Class()
    if not class or not spellId then return nil end
    local corpus = Matrix.Corpus(class)
    local key = Key(spellId)
    local cached = corpus.partners[key]
    if cached ~= nil then return cached or nil end

    wipe(together)
    wipe(count)
    local weight, builds = 0, 0
    local people = corpus.people
    for p = 1, #people do
        local person = people[p]
        local share = 1 / #person
        for b = 1, #person do
            local keys = person[b]
            local has = false
            for i = 1, #keys do
                if keys[i] == key then
                    has = true
                    break
                end
            end
            if has then
                builds = builds + 1
                weight = weight + share
                for i = 1, #keys do
                    local k = keys[i]
                    together[k] = (together[k] or 0) + share
                    count[k] = (count[k] or 0) + 1
                end
            end
        end
    end

    local out = false
    if builds >= PARTNER_BUILDS then
        local presence = Matrix.ClassPresence(class)
        local n = 0
        for k, w in pairs(together) do
            if k ~= key and count[k] >= PARTNER_BUILDS then
                local gain = w / weight - (presence[k] or 0)
                if gain >= PARTNER_GAIN then
                    n = n + 1
                    pickK[n], pickG[n], pickUsed[n] = k, gain, false
                end
            end
        end
        if n > 0 then
            out = {}
            local catalog = EbonAPI.EchoCatalog
            for i = 1, min(PARTNERS, n) do
                local best
                for j = 1, n do
                    if not pickUsed[j] and (not best or pickG[j] > pickG[best]
                        or (pickG[j] == pickG[best] and pickK[j] < pickK[best])) then
                        best = j
                    end
                end
                pickUsed[best] = true
                out[i] = catalog.GroupSpell(pickK[best], class) or pickK[best]
            end
        end
    end
    corpus.partners[key] = out
    return out or nil
end
