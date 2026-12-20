local _, ns = ...

local Matrix = {}
ns.Matrix = Matrix

local api = ns.api
local gen = ns.gen
local Profiles = ns.Profiles
local Codec = EbonAPI.Profile

local wipe, pairs, ipairs, type = wipe, pairs, ipairs, type
local UnitName = UnitName

local PICK, BAN = 3, -5
local MIN_BUILDS = 3
local MIN_PEOPLE = 1
local MIN_BAN_PEOPLE = 3
local WIDE_FROM = 204096
local SPEC_PEOPLE = 5
local SPECS = ns.K.SPECS
local PRIOR = 3
local RARITY = { [0] = 1.0, [1] = 1.5, [2] = 2.0, [3] = 2.5, [4] = 3.0 }
local RUN_HALF = 5

local NOBODY = { sum = {}, people = 0, builds = 0 }

api:DB({
    account = {
        echoMatrix = { builds = { own = { slots = {} }, imported = {} } },
    },
})

local ownGen, specGen = 0, 0
local lastSpec, catalog
local lastBuilds, lastClass
local noRunReported

local ownCache, wideCache, wideKnown = {}, {}, {}
local corpora, known, statsCache, banCache = {}, {}, {}, {}

local crowds = { [0] = {}, {}, {}, {} }
local nameA, nameB = {}, {}
local mark, pass = {}, 0
local before, now

local function Key(spellId)
    return EbonAPI.EchoCatalog.GroupKey(spellId) or spellId
end
Matrix.Key = Key

local function store()
    return ns.db.account.echoMatrix.builds
end

local function repair()
    local m = ns.db.account.echoMatrix
    local builds = m.builds
    if type(builds) ~= "table" then
        builds = {}
        m.builds = builds
    end
    local own = builds.own
    if type(own) ~= "table" or type(own.slots) ~= "table" then
        if own ~= nil then
            api:Repaired("MATRIX.REPAIRED", { field = "own", lost = true }, own)
        end
        builds.own = { slots = {} }
    end
    local imported = builds.imported
    if type(imported) ~= "table" or imported.counts then
        if imported ~= nil then
            api:Repaired("MATRIX.REPAIRED", { field = "imported", lost = true }, imported)
        end
        builds.imported = {}
    end
end

local function tally(crowd, name, ids)
    local person = crowd[name]
    if not person then
        person = { builds = 0, hits = {} }
        crowd[name] = person
    end
    person.builds = person.builds + 1
    pass = pass + 1
    local hits = person.hits
    for i = 1, #ids do
        local key = ids[i] and Key(ids[i])
        if key and mark[key] ~= pass then
            mark[key] = pass
            hits[key] = (hits[key] or 0) + 1
        end
    end
end

local function count(name, ids, spec)
    tally(crowds[0], name, ids)
    if spec and spec > 0 then tally(crowds[spec], name, ids) end
end

local function total(crowd)
    local sum, people, builds = {}, 0, 0
    for _, person in pairs(crowd) do
        people = people + 1
        builds = builds + person.builds
        for key, hits in pairs(person.hits) do
            sum[key] = (sum[key] or 0) + hits / person.builds
        end
    end
    wipe(crowd)
    return { sum = sum, people = people, builds = builds }
end

local function poll(walk, class, visit)
    for spec = 0, SPECS do wipe(crowds[spec]) end
    walk(class, visit)
    local out = {}
    for spec = 0, SPECS do out[spec] = total(crowds[spec]) end
    return out
end

local function forgetCatalog()
    local database = EbonAPI.EchoCatalog.Database()
    if database == catalog then return end
    catalog = database
    wipe(ownCache)
    wipe(wideCache)
    wipe(wideKnown)
    wipe(corpora)
    wipe(known)
    wipe(statsCache)
    wipe(banCache)
end

local function decoded(source)
    if type(source) ~= "string" then return source, nil, #source end
    return Codec.DecodeBuild(source)
end

local function countValid(name, ids)
    local spec = Profiles.Judge(ids, nil, #ids)
    if spec then count(name, ids, spec) end
end

local function visitSaved(saved, name, visit, class)
    for _, build in pairs(saved) do
        if build.ids and (not class or build.class == class) then visit(name, build.ids) end
    end
end

local function eachLocal(class, visit)
    local builds = store()
    if builds.own.class == class then visitSaved(builds.own.slots, "#own", visit) end
    visitSaved(builds.imported, "#imported", visit, class)
end

local function eachSource(class, visit)
    eachLocal(class, visit)
    Profiles.EachBuild(class, visit)
end

local function ownFor(class)
    local cached = ownCache[class]
    if not cached or cached.og ~= ownGen then
        cached = poll(eachLocal, class, countValid)
        cached.og = ownGen
        ownCache[class] = cached
    end
    return cached
end

local function wideBuild(source)
    local ids, stacks, n = decoded(source)
    if not ids then return false end
    for i = 1, n do
        local id = ids[i]
        if type(id) == "number" and id >= WIDE_FROM then
            local spec = Profiles.Judge(ids, stacks, n)
            return spec and { ids = ids, spec = spec } or false
        end
    end
    return false
end

local function countWide(name, source)
    local build = now[source]
    if build == nil then build = before[source] end
    if build == nil then build = wideBuild(source) end
    now[source] = build
    if build then count(name, build.ids, build.spec) end
end

local function wideFor(class)
    local ps = Profiles.Stamp(class)
    local cached = wideCache[class]
    if cached and cached.ps == ps and cached.og == ownGen then return cached end
    before, now = wideKnown[class] or {}, {}
    cached = poll(eachSource, class, countWide)
    wideKnown[class] = now
    before, now = nil, nil
    cached.ps, cached.og = ps, ownGen
    wideCache[class] = cached
    return cached
end

local function scopeOf(class)
    if class ~= ns.Class() then return 0, false end
    local spec = ns.Weights.PlayedSpec()
    if spec and ownFor(class)[spec].people + Profiles.Fold(class, spec).people >= SPEC_PEOPLE then
        return spec, false
    end
    return 0, true
end

local function sample(class, wide, spec)
    local first, second
    if wide then
        first, second = wideFor(class)[spec], NOBODY
    else
        first, second = ownFor(class)[spec], Profiles.Fold(class, spec)
    end
    local people, builds = first.people + second.people, first.builds + second.builds
    if people < MIN_PEOPLE or builds < MIN_BUILDS then return nil end
    return people, builds, first.sum, second.sum
end

local function scopeFor(spellId, class)
    if not spellId or not class then return nil end
    forgetCatalog()
    local spec, mixed = scopeOf(class)
    if mixed and ns.Weights.EchoSpec(spellId) then return nil end
    return spec
end

function Matrix.RawRate(spellId, class)
    local spec = scopeFor(spellId, class)
    if not spec then return nil end
    local people, builds, mine, theirs = sample(class, spellId >= WIDE_FROM, spec)
    if not people then return nil end
    local key = Key(spellId)
    return ((mine[key] or 0) + (theirs[key] or 0)) / people, people, builds
end

local function keysOf(source, name)
    local ids, stacks, n = decoded(source)
    if not ids then
        api:Reject("PROFILE.REJECTED", { sender = name, reason = "undecodable_build", sample = source:sub(1, 60) })
        return false
    end
    local spec = Profiles.Judge(ids, stacks, n)
    if not spec then return false end
    pass = pass + 1
    local keys = { wide = false, spec = spec }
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

local corpusPeople, widePeople, corpusSpec

local function collectCorpus(name, source)
    local keys = now[source]
    if keys == nil then keys = before[source] end
    if keys == nil then keys = keysOf(source, name) end
    now[source] = keys
    if not keys or #keys == 0 or (corpusSpec > 0 and keys.spec ~= corpusSpec) then return end
    local person = nameA[name]
    if not person then
        person = {}
        nameA[name] = person
        corpusPeople[#corpusPeople + 1] = person
    end
    person[#person + 1] = keys
    if keys.wide then
        local wp = nameB[name]
        if not wp then
            wp = {}
            nameB[name] = wp
            widePeople[#widePeople + 1] = wp
        end
        wp[#wp + 1] = keys
    end
end

local function Corpus(class)
    forgetCatalog()
    local ps, spec = Profiles.Stamp(class), scopeOf(class)
    local corpus = corpora[class]
    if corpus and corpus.ps == ps and corpus.og == ownGen and corpus.spec == spec then return corpus end
    before, now = known[class] or {}, {}
    corpusSpec = spec
    corpusPeople, widePeople = {}, {}
    wipe(nameA)
    wipe(nameB)
    eachSource(class, collectCorpus)
    known[class] = now
    corpus = { people = corpusPeople, partners = {}, wide = { people = widePeople }, ps = ps, og = ownGen, spec = spec }
    corpora[class] = corpus
    before, now, corpusPeople, widePeople = nil, nil, nil, nil
    return corpus
end
Matrix.Corpus = Corpus

local function basePresence(people)
    local rate = {}
    for _, person in ipairs(people) do
        local share = 1 / (#person * #people)
        for _, keys in ipairs(person) do
            for i = 1, #keys do
                local key = keys[i]
                rate[key] = (rate[key] or 0) + share
            end
        end
    end
    return rate
end

local function likeness(size)
    if size == 0 then return { [0] = 1 } end
    local trust, curve = size / (size + RUN_HALF), {}
    for common = 0, size do
        curve[common] = 1 - trust + trust * (common / size) ^ 2
    end
    return curve
end

local function overlap(keys, run)
    local common = 0
    for i = 1, #keys do
        if run[keys[i]] then common = common + 1 end
    end
    return common
end

local function runPresence(people, run, size)
    local whole, without = likeness(size), likeness(size - 1)
    local mass, spare = 0, 0
    local rate, spared, kept = {}, {}, {}
    for key in pairs(run) do spared[key], kept[key] = 0, 0 end
    for _, person in ipairs(people) do
        local share = 1 / #person
        for _, keys in ipairs(person) do
            local common = overlap(keys, run)
            local near = share * whole[common]
            local idle = share * (without[common] or 0)
            local held = share * (without[common - 1] or 0)
            mass, spare = mass + near, spare + idle
            for i = 1, #keys do
                local key = keys[i]
                if run[key] then
                    spared[key] = spared[key] + idle
                    kept[key] = kept[key] + held
                else
                    rate[key] = (rate[key] or 0) + near
                end
            end
        end
    end
    for key, value in pairs(rate) do rate[key] = value / mass end
    for key, has in pairs(kept) do
        rate[key] = has > 0 and has / (spare - spared[key] + has) or 0
    end
    return rate
end

function Matrix.ClassPresence(class)
    local corpus = Corpus(class)
    local p = corpus.presence
    if not p then
        p = basePresence(corpus.people)
        corpus.presence = p
    end
    return p
end

local function ownedFor(class)
    if not class or class ~= ns.Class() then return nil end
    local owned = ns.Owned.GetOwnedEchoes()
    if not owned then
        if not noRunReported then
            noRunReported = true
            api:Report(api:Problem("RATING.NO_RUN_DATA"))
        end
        return nil
    end
    noRunReported = nil
    return owned
end

local function stats(class, wide, owned, spec)
    local slot = statsCache[class]
    local ps = Profiles.Stamp(class)
    if not slot or slot.ps ~= ps or slot.og ~= ownGen or slot.owned ~= owned or slot.spec ~= spec then
        slot = { ps = ps, og = ownGen, owned = owned, spec = spec }
        statsCache[class] = slot
    end
    local field = wide and "wide" or "normal"
    local cached = slot[field]
    if cached ~= nil then return cached or nil end
    cached = false

    local people, _, mine, theirs = sample(class, wide, spec)
    if people then
        local raw = {}
        for id, v in pairs(mine) do raw[id] = v / people end
        for id, v in pairs(theirs) do raw[id] = (raw[id] or 0) + v / people end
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
                value = runPresence((wide and corpus.wide or corpus).people, run, size)
            end
        end
        local total, n = 0, 0
        for id in pairs(raw) do
            total = total + (value[id] or 0)
            n = n + 1
        end
        cached = { value = value, mean = n > 0 and total / n or 0, people = people }
    end

    slot[field] = cached
    return cached or nil
end

local function inclusionRate(spellId, class, spec)
    local owned = ownedFor(class)
    local wide = spellId >= WIDE_FROM
    local s = stats(class, wide, owned, spec)
    if s then return (PRIOR * s.mean + s.people * (s.value[Key(spellId)] or 0)) / (PRIOR + s.people) end
    s = wide and stats(class, false, owned, spec)
    return s and s.mean or nil
end

local function eachBanList(class, visit)
    Profiles.EachBanList(class, visit)
    local me = UnitName("player") or "self"
    for _, ids in ipairs(ns.Builds.BanLists(class)) do visit(me, ids) end
end

local function votesFor(class)
    if not class then return NOBODY end
    forgetCatalog()
    local ps, bs, bg = Profiles.Stamp(class), Profiles.BanStamp(), gen.builds
    local votes = banCache[class]
    if not votes or votes.ps ~= ps or votes.bs ~= bs or votes.bg ~= bg then
        votes = poll(eachBanList, class, count)[0]
        votes.ps, votes.bs, votes.bg = ps, bs, bg
        banCache[class] = votes
    end
    return votes
end

function Matrix.BanVoteRate(spellId, class)
    local votes = votesFor(class)
    local people = votes.people
    if people < MIN_BAN_PEOPLE then return nil end
    return (votes.sum[Key(spellId)] or 0) / people, people, votes.builds
end

function Matrix.CombinedScore(spellId, class)
    local spec = scopeFor(spellId, class)
    if not spec then return nil end
    local picked, banned = inclusionRate(spellId, class, spec), Matrix.BanVoteRate(spellId, class)
    if not picked and not banned then return nil end
    local data = EbonAPI.EchoCatalog.Entry(spellId)
    local rarity = RARITY[data and data.quality or 0] or RARITY[0]
    return PICK * (picked or 0) * rarity + BAN * (banned or 0)
end

function Matrix.Version()
    local spec = ns.Weights.PlayedSpec()
    if spec ~= lastSpec then
        lastSpec = spec
        specGen = specGen + 1
    end
    return ownGen + specGen + gen.builds + gen.players + Profiles.BanStamp()
end

local function onServerBuilds(_, builds)
    if not builds or not builds.slots then
        api:Reject("MATRIX.REJECTED", { reason = "no_slots", sample = type(builds) })
        return
    end
    local class = ns.Class()
    if not class then
        api:Reject("MATRIX.REJECTED", { reason = "no_class", sample = "class unknown" })
        return
    end
    if builds == lastBuilds and class == lastClass then return end
    local slots = {}
    for slot, build in pairs(builds.slots) do
        local echoes = EbonAPI.State.BuildEchoes(build)
        local n = echoes and #echoes or 0
        if n > 0 then
            local ids = {}
            for i = 1, n do ids[i] = echoes[i].spellId end
            slots[slot] = { name = build.name, ids = ids }
        else
            api:Reject("MATRIX.REJECTED", { reason = "empty_slot", sample = "slot " .. tostring(slot) })
        end
    end
    store().own = { class = class, slots = slots }
    ownGen = ownGen + 1
    lastBuilds, lastClass = builds, class
end

ns.Start("Matrix", function()
    repair()
    api:On("SERVER_BUILDS", onServerBuilds)
end)
