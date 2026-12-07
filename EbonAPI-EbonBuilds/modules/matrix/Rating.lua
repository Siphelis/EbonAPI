local _, ns = ...

local Rating = {}
ns.Rating = Rating

local TOP = 5
local BAN_ZERO = 0.5
local PARTNERS = 3
local PARTNER_BUILDS = 3
local PARTNER_GAIN = 0.15
local EPSILON = 1e-9

local Key = EbonBuilds.Matrix.Key
local floor = math.floor

Rating.TOP = TOP

local function Playable(data, class)
    local mask = data.classMask or 0
    if mask == 0 then return true end
    local E = EbonAPI and EbonAPI.EchoCatalog
    local bitVal = E and E.ClassBit(class)
    return not bitVal or bit.band(mask, bitVal) ~= 0
end

local function CountBelow(list, value, inclusive)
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
    local below = CountBelow(sorted, value, false)
    local upTo = CountBelow(sorted, value, true)
    local stars = floor((below + (upTo - below) / 2) / n * TOP) + 1
    if stars > TOP then stars = TOP end
    return stars
end

local spreads = {}

local function Spread(class, owned)
    local version = ns.Matrix.Version()
    local db = EbonAPI.EchoCatalog.Database()
    local slot = spreads[class]
    if slot and slot.version == version and slot.owned == owned and slot.db == db then return slot.list end
    local list, seen = {}, {}
    for id, data in pairs(db or {}) do
        if Playable(data, class) then
            local k = Key(id)
            if not seen[k] then
                seen[k] = true
                local raw = ns.Matrix.RawRate(id, class)
                if raw and raw > 0 then
                    local note = ns.Matrix.CombinedScore(id, class)
                    if note then list[#list + 1] = note end
                end
            end
        end
    end
    table.sort(list)
    spreads[class] = { version = version, owned = owned, db = db, list = list }
    return list
end

function Rating.Stars(spellId, class)
    local playerClass = ns.Build.PlayerClassToken()
    class = class or playerClass
    local E = EbonAPI and EbonAPI.EchoCatalog
    local data = class and spellId and E and E.Entry(spellId)
    if not data or not Playable(data, class) then return nil end

    local ban = ns.Matrix.BanVoteRate(spellId, class) or 0
    if ban >= BAN_ZERO then return 0 end
    if class == playerClass then
        local build = ns.Build.GetActive()
        local spec = (build and build.spec) or ns.Build.PlayerTopTalentTab()
        if ns.Weights.IsOwnSpec(data, class, spec) then return TOP end
        if data.classMask == E.ClassBit(class) and data.families then
            local info = EbonAPI.ClientData.Spec(class, spec)
            local role = info and info.role
            if role then
                for i = 1, #data.families do
                    if data.families[i] == role then return TOP end
                end
            end
        end
    end

    local note = ns.Matrix.CombinedScore(spellId, class)
    if note == nil then return nil end
    local owned = class == playerClass and ns.Protocol.GetOwnedEchoes() or nil
    return Rating.Grade(Spread(class, owned), note)
end

local function ByGain(a, b)
    if a.gain ~= b.gain then return a.gain > b.gain end
    return a.k < b.k
end

local function ByGain(a, b)
    if a.gain ~= b.gain then return a.gain > b.gain end
    return a.k < b.k
end

function Rating.Partners(spellId)
    local class = ns.Build.PlayerClassToken()
    if not class or not spellId then return nil end
    local corpus = ns.Matrix.Corpus(class)
    local key = Key(spellId)
    local cached = corpus.partners[key]
    if cached ~= nil then return cached or nil end

    local together, count, weight, builds = {}, {}, 0, 0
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
        local presence = ns.Matrix.ClassPresence(class)
        local picks = {}
        for k, w in pairs(together) do
            if k ~= key and count[k] >= PARTNER_BUILDS then
                local gain = w / weight - (presence[k] or 0)
                if gain >= PARTNER_GAIN then picks[#picks + 1] = { k = k, gain = gain } end
            end
        end
        if #picks > 0 then
            table.sort(picks, ByGain)
            out = {}
            for i = 1, math.min(PARTNERS, #picks) do
                local E = EbonAPI and EbonAPI.EchoCatalog
                out[i] = (E and E.GroupSpell(picks[i].k, class)) or picks[i].k
            end
        end
    end
    corpus.partners[key] = out
    return out or nil
end
