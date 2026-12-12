EbonBuilds.Matrix = {}

local POINTS = { pick = 3, ban = -5 }

local MIN_BUILDS     = 3
local MIN_PEOPLE     = 1
local MIN_BAN_PEOPLE = 3

local WIDE_FROM = 204096
EbonBuilds.Matrix.WIDE_FROM = WIDE_FROM

local function Key(spellId)
    local E = EbonAPI and EbonAPI.EchoCatalog
    if not E then return spellId end
    return E.GroupKey(spellId) or spellId
end
EbonBuilds.Matrix.Key = Key

local version = 0

local globalVersion, classVersion = 0, {}

local function ClassKey(class)
    if type(class) == "number" or class == nil then return class end
    return EbonAPI.Profile.ClassIndex(class) or class
end

function EbonBuilds.Matrix.Touch(...)
    version = version + 1
    local n = select("#", ...)
    if n == 0 then globalVersion = globalVersion + 1; return end
    for i = 1, n do
        local c = ClassKey((select(i, ...)))
        if c ~= nil then classVersion[c] = (classVersion[c] or 0) + 1 end
    end
end

function EbonBuilds.Matrix.Version() return version end

function EbonBuilds.Matrix.GlobalVersion() return globalVersion end

local function ClassStamp(class)
    return globalVersion + (classVersion[ClassKey(class)] or 0)
end

local function PlayerClass()
    return EbonBuilds.Build and EbonBuilds.Build.PlayerClassToken()
end

local checked = nil

local function Store()
    local m = EbonAPIEbonBuildsDB.echoMatrix
    if m and m == checked then return m end
    EbonAPIEbonBuildsDB.echoMatrix = m or {}
    m = EbonAPIEbonBuildsDB.echoMatrix

    m.peers = nil

    m.builds = m.builds or {}
    local own = m.builds.own
    if type(own) ~= "table" or type(own.slots) ~= "table" then
        if own ~= nil then
            EbonBuilds.api:Repaired("MATRIX.REPAIRED", { field = "own", lost = true }, own)
        end
        m.builds.own = { class = nil, slots = {} }
    end
    m.builds.shareOff = nil
    local imported = m.builds.imported
    if type(imported) ~= "table" or imported.counts then
        if imported ~= nil then
            EbonBuilds.api:Repaired("MATRIX.REPAIRED", { field = "imported", lost = true }, imported)
        end
        m.builds.imported = {}
    end

    m.forgets          = nil
    m.builds.counts    = nil
    m.builds.totals    = nil
    m.builds.community = nil
    m.builds.seen      = nil
    m.own              = nil
    m.community        = nil

    checked = m
    return m
end

local function NewPerson()
    return { total = 0, hit = {} }
end

local function AddBuild(person, ids)
    person.total = person.total + 1
    local seenHere = {}
    for i = 1, #ids do
        local id = ids[i] and Key(ids[i])
        if id and not seenHere[id] then
            seenHere[id] = true
            person.hit[id] = (person.hit[id] or 0) + 1
        end
    end
end

local function FoldPeople(persons)
    local rate, builds, people = {}, 0, 0
    for _, p in ipairs(persons) do
        if p.total > 0 then
            people = people + 1
            builds = builds + p.total
            for id, n in pairs(p.hit) do
                rate[id] = (rate[id] or 0) + n / p.total
            end
        end
    end
    if people > 0 then
        for id, v in pairs(rate) do rate[id] = v / people end
    end
    return { rate = rate, people = people, builds = builds }
end

local inclCache = {}

local function InvalidateInclusion()
    inclCache = {}
    version = version + 1
    globalVersion = globalVersion + 1
end

EbonBuilds.Matrix.InvalidateInclusion = InvalidateInclusion

local EMPTY_OWN = { sum = {}, people = 0, builds = 0 }

local function OwnFor(class)
    if not class then return EMPTY_OWN end
    local cached = inclCache[class]
    if cached then return cached end

    local b = Store().builds
    local persons = {}

    if b.own.class == class then
        local me = NewPerson()
        for _, build in pairs(b.own.slots) do
            if build.ids then AddBuild(me, build.ids) end
        end
        persons[#persons + 1] = me
    end

    local imported = NewPerson()
    for _, rec in pairs(b.imported) do
        if rec.class == class and rec.ids then AddBuild(imported, rec.ids) end
    end
    persons[#persons + 1] = imported

    local folded = FoldPeople(persons)
    local sum = {}
    for id, rate in pairs(folded.rate) do sum[id] = rate * folded.people end
    cached = { sum = sum, people = folded.people, builds = folded.builds }
    inclCache[class] = cached
    return cached
end

local wideCache, wideKnown = {}, {}

local function WideIds(source)
    local ids, n = source, type(source) == "table" and #source or 0
    if type(source) == "string" then
        local _
        ids, _, n = EbonAPI.Profile.DecodeBuild(source)
        if not ids then return false end
    end
    for i = 1, n do
        local id = ids[i]
        if type(id) == "number" and id >= WIDE_FROM then return ids end
    end
    return false
end

local function WideFor(class)
    local stamp = ClassStamp(class)
    local cached = wideCache[class]
    if cached and cached.stamp == stamp then return cached end

    local before, now = wideKnown[class] or {}, {}
    local byName = {}
    EbonBuilds.Matrix.EachBuild(class, function(name, source)
        local ids = now[source]
        if ids == nil then ids = before[source] end
        if ids == nil then ids = WideIds(source) end
        now[source] = ids
        if not ids then return end
        local p = byName[name]
        if not p then p = NewPerson(); byName[name] = p end
        AddBuild(p, ids)
    end)

    wideKnown[class] = now

    local persons = {}
    for _, p in pairs(byName) do persons[#persons + 1] = p end
    local folded = FoldPeople(persons)
    local sum = {}
    for id, rate in pairs(folded.rate) do sum[id] = rate * folded.people end
    cached = { sum = sum, people = folded.people, builds = folded.builds, stamp = stamp }
    wideCache[class] = cached
    return cached
end

local function InclusionFor(class)
    local own = OwnFor(class)
    local others = EbonBuilds.Profiles.Fold(class)
    return own, others, own.people + others.people, own.builds + others.builds
end

function EbonBuilds.Matrix.RawRate(spellId, class)
    if not spellId then return nil end
    local key = Key(spellId)
    if spellId >= WIDE_FROM then
        local wide = WideFor(class)
        if wide.people < MIN_PEOPLE or wide.builds < MIN_BUILDS then return nil end
        return (wide.sum[key] or 0) / wide.people, wide.people, wide.builds
    end
    local own, others, people, builds = InclusionFor(class)
    if people < MIN_PEOPLE or builds < MIN_BUILDS then return nil end
    return ((own.sum[key] or 0) + (others.sum[key] or 0)) / people, people, builds
end

local PRIOR = 3
local BASE = { [0] = 1.0, [1] = 1.5, [2] = 2.0, [3] = 2.5, [4] = 3.0 }
local RUN_HALF = 5

local corpora, corporaStamps, known = {}, {}, {}
local mark, pass = {}, 0

local function KeysOf(source, name)
    local ids, n = source, #source
    if type(source) == "string" then
        local _
        ids, _, n = EbonAPI.Profile.DecodeBuild(source)
        if not ids then
            EbonBuilds.api:Reject("PROFILE.REJECTED", { sender = name, reason = "undecodable_build", sample = source:sub(1, 60) })
            return { wide = false }
        end
    end
    pass = pass + 1
    local keys = { wide = false }
    for i = 1, n do
        if ids[i] >= WIDE_FROM then keys.wide = true end
        local k = Key(ids[i])
        if mark[k] ~= pass then
            mark[k] = pass
            keys[#keys + 1] = k
        end
    end
    return keys
end

local function Corpus(class)
    local stamp = ClassStamp(class)
    if corporaStamps[class] ~= stamp then
        corporaStamps[class] = stamp
        corpora[class] = nil
    end
    local corpus = corpora[class]
    if corpus then return corpus end

    local before, now = known[class] or {}, {}
    local people, byName = {}, {}
    local widePeople, wideByName = {}, {}
    EbonBuilds.Matrix.EachBuild(class, function(name, source)
        local keys = now[source] or before[source] or KeysOf(source, name)
        now[source] = keys
        if #keys == 0 then return end
        local person = byName[name]
        if not person then
            person = {}
            byName[name] = person
            people[#people + 1] = person
        end
        person[#person + 1] = keys
        if keys.wide then
            local wp = wideByName[name]
            if not wp then
                wp = {}
                wideByName[name] = wp
                widePeople[#widePeople + 1] = wp
            end
            wp[#wp + 1] = keys
        end
    end)
    known[class] = now

    corpus = { people = people, partners = {}, wide = { people = widePeople } }
    corpora[class] = corpus
    return corpus
end

EbonBuilds.Matrix.Corpus = Corpus

local function Weight(common, size)
    if size <= 0 then return 1 end
    local s = common / size
    local c = size / (size + RUN_HALF)
    return (1 - c) + c * s * s
end

local function Presence(corpus, run, size)
    local num, total = {}, 0
    local keepNum, keepCut, total1
    if size > 0 then keepNum, keepCut, total1 = {}, {}, 0 end

    local people = corpus.people
    for p = 1, #people do
        local person = people[p]
        local share = 1 / #person
        for b = 1, #person do
            local keys = person[b]
            local common = 0
            if size > 0 then
                for i = 1, #keys do
                    if run[keys[i]] then common = common + 1 end
                end
            end
            local w = Weight(common, size) * share
            total = total + w
            local w1, w0 = 0, 0
            if size > 0 then
                w1 = Weight(common, size - 1) * share
                if common > 0 then w0 = Weight(common - 1, size - 1) * share end
                total1 = total1 + w1
            end
            for i = 1, #keys do
                local k = keys[i]
                num[k] = (num[k] or 0) + w
                if size > 0 and run[k] then
                    keepNum[k] = (keepNum[k] or 0) + w0
                    keepCut[k] = (keepCut[k] or 0) + (w1 - w0)
                end
            end
        end
    end

    local out = {}
    if total > 0 then
        for k, v in pairs(num) do out[k] = v / total end
    end
    if size > 0 then
        for k in pairs(run) do
            local den = total1 - (keepCut[k] or 0)
            out[k] = den > 0 and (keepNum[k] or 0) / den or 0
        end
    end
    return out
end

function EbonBuilds.Matrix.ClassPresence(class)
    local corpus = Corpus(class)
    local p = corpus.presence
    if not p then
        p = Presence(corpus, nil, 0)
        corpus.presence = p
    end
    return p
end

local statsCache = {}
local noRunReported

local function OwnedFor(class)
    if not class or class ~= PlayerClass() then return nil end
    local owned = EbonBuilds.Protocol.GetOwnedEchoes()
    if not owned then
        if not noRunReported then
            noRunReported = true
            EbonBuilds.api:Report(EbonBuilds.api:Problem("RATING.NO_RUN_DATA"))
        end
        return nil
    end
    noRunReported = nil
    return owned
end

local function Stats(class, wide, owned)
    local slot = statsCache[class]
    local stamp = ClassStamp(class)
    if not slot or slot.stamp ~= stamp or slot.owned ~= owned then
        slot = { stamp = stamp, owned = owned }
        statsCache[class] = slot
    end
    local field = wide and "wide" or "normal"
    local stats = slot[field]
    if stats ~= nil then return stats or nil end
    stats = false

    local people, builds, sums
    if wide then
        local w = WideFor(class)
        people, builds, sums = w.people, w.builds, { w.sum }
    else
        local own, others
        own, others, people, builds = InclusionFor(class)
        sums = { own.sum, others.sum }
    end

    if people >= MIN_PEOPLE and builds >= MIN_BUILDS then
        local raw = {}
        for s = 1, #sums do
            for id, v in pairs(sums[s]) do raw[id] = (raw[id] or 0) + v / people end
        end
        local value = raw
        if owned then
            local run, size = {}, 0
            for spellId in pairs(owned) do
                local k = Key(spellId)
                if not run[k] then
                    run[k] = true
                    size = size + 1
                end
            end
            if size > 0 then
                local corpus = Corpus(class)
                value = Presence(wide and corpus.wide or corpus, run, size)
            end
        end
        local total, n = 0, 0
        for id in pairs(raw) do
            total = total + (value[id] or 0)
            n = n + 1
        end
        stats = { value = value, mean = n > 0 and total / n or 0, people = people, builds = builds }
    end

    slot[field] = stats
    return stats or nil
end

local function RarityFactor(spellId)
    local E = EbonAPI and EbonAPI.EchoCatalog
    local data = E and E.Entry(spellId)
    return (BASE[data and data.quality or 0] or BASE[0]) / 2
end

function EbonBuilds.Matrix.InclusionRate(spellId, class)
    if not spellId or not class then return nil end
    local owned = OwnedFor(class)
    local wide = spellId >= WIDE_FROM
    local stats = Stats(class, wide, owned)
    if stats then
        local v = stats.value[Key(spellId)] or 0
        local prior = stats.mean * RarityFactor(spellId)
        return (PRIOR * prior + stats.people * v) / (PRIOR + stats.people), stats.people, stats.builds
    end
    if wide then
        stats = Stats(class, false, owned)
        if stats then return stats.mean * RarityFactor(spellId), stats.people, stats.builds end
    end
    return nil
end

local banCache = {}

function EbonBuilds.Matrix.InvalidateBanVotes()
    banCache = {}
    version = version + 1
    globalVersion = globalVersion + 1
end

local function BanVotesFor(class)
    if not class then return { rate = {}, people = 0, builds = 0 } end
    local cached = banCache[class]
    if cached then return cached end

    local byAuthor = {}
    local function vote(author, ids)
        if #ids == 0 then return end
        local p = byAuthor[author]
        if not p then p = NewPerson(); byAuthor[author] = p end
        AddBuild(p, ids)
    end
    local function consider(author, buildClass, list)
        if buildClass ~= class or not list or not next(list) then return end
        local ids = {}
        for spellId in pairs(list) do
            local id = tonumber(spellId)
            if id then ids[#ids + 1] = id end
        end
        vote(author, ids)
    end

    EbonBuilds.Profiles.EachBanList(class, vote)
    local me = UnitName("player") or "self"
    for _, lb in pairs(EbonAPIEbonBuildsDB.builds or {}) do
        consider(me, lb.class, lb.settings and lb.settings.echoBanList)
    end

    local persons = {}
    for _, p in pairs(byAuthor) do persons[#persons + 1] = p end
    cached = FoldPeople(persons)
    banCache[class] = cached
    return cached
end

function EbonBuilds.Matrix.BanVoteRate(spellId, class)
    local c = BanVotesFor(class)
    if c.people < MIN_BAN_PEOPLE then return nil end
    return c.rate[Key(spellId)] or 0, c.people, c.builds
end

function EbonBuilds.Matrix.SetOwnBuilds(class, slots)
    if not class or type(slots) ~= "table" then
        EbonBuilds.api:Reject("MATRIX.REJECTED", { reason = "bad_argument", sample = tostring(class) .. " / " .. type(slots) })
        return 0
    end
    local b = Store().builds
    b.own = { class = class, slots = slots }
    InvalidateInclusion()
    local n = 0
    for _ in pairs(slots) do n = n + 1 end
    return n
end

function EbonBuilds.Matrix.EachBuild(class, fn)
    if not class then return end
    local b = Store().builds
    if b.own.class == class then
        for _, build in pairs(b.own.slots) do
            if build.ids then fn("#own", build.ids) end
        end
    end
    for _, rec in pairs(b.imported) do
        if rec.class == class and rec.ids then fn("#imported", rec.ids) end
    end
    EbonBuilds.Profiles.EachBuild(class, fn)
end

function EbonBuilds.Matrix.OwnBuildSlots()
    return Store().builds.own.slots, Store().builds.own.class
end

local function CompositionKey(class, ids)
    local sorted = {}
    for i = 1, #ids do sorted[i] = ids[i] end
    table.sort(sorted)
    return tostring(class) .. ":" .. table.concat(sorted, ",")
end

function EbonBuilds.Matrix.AddImportedComposition(class, ids)
    if not class or type(ids) ~= "table" or #ids == 0 then
        local size = type(ids) == "table" and (#ids .. " echoes") or type(ids)
        EbonBuilds.api:Reject("MATRIX.REJECTED", { reason = "invalid_composition", sample = tostring(class) .. " / " .. size })
        return false
    end
    local b = Store().builds
    local key = CompositionKey(class, ids)
    if b.imported[key] then return false end
    b.imported[key] = { class = class, ids = ids }
    InvalidateInclusion()
    return true
end

function EbonBuilds.Matrix.CombinedScore(spellId, class)
    local incl = EbonBuilds.Matrix.InclusionRate(spellId, class)
    local ban  = EbonBuilds.Matrix.BanVoteRate(spellId, class)
    if not incl and not ban then return nil end
    return (incl or 0) * POINTS.pick + (ban or 0) * POINTS.ban
end

if EbonBuilds.api then
    EbonBuilds.api:TimeFunction("Matrix.CombinedScore", EbonBuilds.Matrix, "CombinedScore")
end

local lastBuilds
local lastClass

function EbonBuilds.Matrix.Init()
    Store()
    InvalidateInclusion()
    EbonBuilds.Matrix.InvalidateBanVotes()

    EbonBuilds.Events.On("EB_BUILDS_CHANGED", EbonBuilds.Matrix.InvalidateBanVotes, "Matrix bans")

    EbonBuilds.api:On("SERVER_BUILDS", function(_, builds)
        if not builds or not builds.slots then
            EbonBuilds.api:Reject("MATRIX.REJECTED", { reason = "no_slots", sample = type(builds) })
            return
        end
        local class = PlayerClass()
        if not class then
            EbonBuilds.api:Reject("MATRIX.REJECTED", { reason = "no_class", sample = "class unknown" })
            return
        end
        if builds == lastBuilds and class == lastClass then
            return
        end
        local slots = {}
        for slot, build in pairs(builds.slots) do
            local echoes = EbonAPI.State.BuildEchoes(build) or {}
            local ids = {}
            for i = 1, #echoes do ids[i] = echoes[i].spellId end
            if #ids > 0 then
                slots[slot] = { name = build.name, ids = ids }
            else
                EbonBuilds.api:Reject("MATRIX.REJECTED", { reason = "empty_slot", sample = "slot " .. tostring(slot) })
            end
        end
        EbonBuilds.Matrix.SetOwnBuilds(class, slots)
        lastBuilds, lastClass = builds, class
    end)
end
