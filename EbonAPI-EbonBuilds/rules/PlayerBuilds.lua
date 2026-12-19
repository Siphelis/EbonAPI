local _, ns = ...

local EbonAPI = EbonAPI
local floor, format, pairs, rawget, setmetatable = math.floor, string.format, pairs, rawget, setmetatable
local sort, wipe, type, tonumber, tostring, pcall = table.sort, wipe, type, tonumber, tostring, pcall

local PlayerBuilds = {}
ns.PlayerBuilds = PlayerBuilds

local L = ns.L
local gen = ns.gen

local WEAK = { __mode = "k" }
local EMPTY = {}
local ANY = "*"
local NO_FAMILY = "No family"

local roleSet
local spellRoles = {}
local entryRoles = setmetatable({}, WEAK)
local counts = {}

local scores = setmetatable({}, WEAK)
local spreads = {}
local spreadRev = 0

local countsCache = setmetatable({}, WEAK)
local filterCache = setmetatable({}, WEAK)
local wraps = setmetatable({}, WEAK)

local sortScores, sortOrder, sortOut = {}, {}, {}

local cMine, cFav, cRecv
local cStamp, cOwned, cBase
local listedRev = 0
local slotsGen = 0

local function idsOf(entry)
    local keys = rawget(entry, "keys")
    if keys and rawget(entry, "echoes") == nil then return keys, true end
    return entry.echoes or EMPTY, false
end

local function rolesOf(spellId)
    if spellId == nil then return EMPTY end
    local roles = spellRoles[spellId]
    if roles then return roles end
    if not roleSet then
        roleSet = {}
        local families = EbonAPI.ClientData.Families()
        for i = 1, #families do
            local key = families[i].key
            if key and key ~= NO_FAMILY then roleSet[key] = true end
        end
    end
    roles = {}
    local info = EbonAPI.EchoCatalog.Entry(spellId)
    local families = info and info.families
    if type(families) == "table" then
        for i = 1, #families do
            local key = ns.NormFamily(families[i])
            if key and roleSet[key] then roles[key] = true end
        end
    end
    spellRoles[spellId] = roles
    return roles
end

local function computeRole(entry)
    local list, light = idsOf(entry)
    wipe(counts)
    for i = 1, #list do
        local id
        if light then id = floor(list[i] / 64) else id = list[i].spellId end
        for key in pairs(rolesOf(id)) do
            counts[key] = (counts[key] or 0) + 1
        end
    end
    local best, ties, winner = 0, 0, nil
    for key, n in pairs(counts) do
        if n > best then
            best, ties, winner = n, 1, key
        elseif n == best then
            ties = ties + 1
        end
    end
    if best == 0 then return nil end
    if ties == 1 then return winner end
    local families = EbonAPI.ClientData.Families()
    for i = 1, #families do
        local key = families[i].key
        if counts[key] == best then return key end
    end
    return nil
end

local function roleOf(entry)
    local role = entryRoles[entry]
    if role == nil then
        role = computeRole(entry) or false
        entryRoles[entry] = role
    end
    return role or nil
end

function PlayerBuilds.Roles(entry)
    if type(entry) ~= "table" then return nil end
    return roleOf(entry)
end

local function ownedFor(class)
    if class and class == ns.Class() then return ns.Owned.GetOwnedEchoes() end
    return nil
end

local function score(entry)
    local version = ns.Matrix.Version()
    local owned = ownedFor(entry.class)
    local slot = scores[entry]
    if slot then
        if slot.version == version and slot.owned == owned then return slot.score end
    else
        slot = {}
        scores[entry] = slot
    end
    local list, light = idsOf(entry)
    local combined, class = ns.Matrix.CombinedScore, entry.class
    local sum, count = 0, 0
    for i = 1, #list do
        local id
        if light then id = floor(list[i] / 64) else id = list[i].spellId end
        local value = combined(id, class)
        if value ~= nil then
            sum = sum + value
            count = count + 1
        end
    end
    local result
    if count > 0 then result = sum / count end
    slot.version, slot.owned, slot.score = version, owned, result
    return result
end

local function addScores(entries, class, out, n)
    for i = 1, #entries do
        local entry = entries[i]
        if entry.class == class then
            local value = score(entry)
            if value ~= nil then
                n = n + 1
                out[n] = value
            end
        end
    end
    return n
end

local function spread(class)
    if not class or not cMine then return nil end
    local version = ns.Matrix.Version()
    local owned = ownedFor(class)
    local slot = spreads[class]
    if slot then
        if slot.version == version and slot.owned == owned and slot.listed == listedRev then return slot end
    else
        slot = { list = {} }
        spreads[class] = slot
    end
    local out = slot.list
    wipe(out)
    local n = addScores(cMine, class, out, 0)
    n = addScores(cFav, class, out, n)
    addScores(cRecv, class, out, n)
    sort(out)
    spreadRev = spreadRev + 1
    slot.version, slot.owned, slot.listed, slot.rev = version, owned, listedRev, spreadRev
    return slot
end

function PlayerBuilds.Stars(entry)
    if type(entry) ~= "table" then return nil end
    local value = score(entry)
    if value == nil then return nil end
    local slot = spread(entry.class)
    if not slot then return nil end
    local mine = scores[entry]
    if mine.starsRev ~= slot.rev then
        mine.stars = ns.Rating.Grade(slot.list, value)
        mine.starsRev = slot.rev
    end
    return mine.stars
end

local function byScore(a, b)
    local sa, sb = sortScores[a], sortScores[b]
    if sa == sb then return a < b end
    if sa == nil then return false end
    if sb == nil then return true end
    return sa > sb
end

local function sortByScore(list)
    local size = #list
    wipe(sortScores)
    wipe(sortOrder)
    wipe(sortOut)
    for i = 1, size do
        sortOrder[i] = i
        sortScores[i] = score(list[i])
    end
    sort(sortOrder, byScore)
    for i = 1, size do sortOut[i] = list[sortOrder[i]] end
    for i = 1, size do list[i] = sortOut[i] end
    return list
end

local function accepts(entry)
    local lockN = rawget(entry, "lockN")
    if lockN ~= nil then return lockN == ns.K.LOCKED_SLOTS end
    local echoes = entry.echoes or EMPTY
    local locked = 0
    for i = 1, #echoes do
        if echoes[i].locked ~= false then locked = locked + 1 end
    end
    return locked == ns.K.LOCKED_SLOTS
end

function PlayerBuilds.ClassCounts(list)
    local hit = countsCache[list]
    if hit and hit.size == #list then return hit.counts end
    local out = {}
    for i = 1, #list do
        local build = list[i]
        local token = build.class
        if token then
            local slot = out[token]
            if not slot then
                slot = { total = 0, roles = {} }
                out[token] = slot
            end
            slot.total = slot.total + 1
            local role = roleOf(build)
            if role then slot.roles[role] = (slot.roles[role] or 0) + 1 end
        end
    end
    countsCache[list] = { size = #list, counts = out }
    return out
end

function PlayerBuilds.Filter(list, classToken, roleKey)
    local version = ns.Matrix.Version()
    local owned = ns.Owned.GetOwnedEchoes()
    local slot = filterCache[list]
    if not slot or slot.version ~= version or slot.owned ~= owned or slot.size ~= #list then
        slot = { version = version, owned = owned, size = #list, results = {} }
        filterCache[list] = slot
    end
    local byClass = slot.results[classToken or ANY]
    if not byClass then
        byClass = {}
        slot.results[classToken or ANY] = byClass
    end
    local hit = byClass[roleKey or ANY]
    if hit then return hit end
    local out = {}
    for i = 1, #list do
        local build = list[i]
        if (classToken == nil or build.class == classToken)
            and (roleKey == nil or roleOf(build) == roleKey) then
            out[#out + 1] = build
        end
    end
    sortByScore(out)
    byClass[roleKey or ANY] = out
    return out
end

function PlayerBuilds.ExportSource(entry)
    if entry.kind == "player" and entry.source == "slot" then return entry end
    if entry.kind == "player" then return entry.id end
    if entry.kind == "favorite" then
        return ns.Favorites.Get(entry.id) or entry
    end
    return entry
end

local function copyEchoes(echoes)
    local out = {}
    for i = 1, #(echoes or EMPTY) do
        local copy = {}
        for k, v in pairs(echoes[i]) do
            if k ~= "locked" then copy[k] = v end
        end
        out[i] = copy
    end
    return out
end

local function catalogQuality(spellId)
    local data = EbonAPI.EchoCatalog.Entry(spellId)
    return data and data.quality or 0
end

local function withQuality(echoes)
    if type(echoes) ~= "table" then return echoes end
    local missing = false
    for i = 1, #echoes do
        local q = echoes[i].quality
        if not q or (q == 0 and catalogQuality(echoes[i].spellId) ~= 0) then
            missing = true
            break
        end
    end
    if not missing then return echoes end
    local out = {}
    for i = 1, #echoes do
        local copy = {}
        for k, v in pairs(echoes[i]) do copy[k] = v end
        if not copy.quality or copy.quality == 0 then
            copy.quality = catalogQuality(copy.spellId)
        end
        out[i] = copy
    end
    return out
end

local function qualified(list)
    for i = 1, #list do
        local entry = list[i]
        if entry.echoes then entry.echoes = withQuality(entry.echoes) end
    end
    return list
end

local function copyWithKind(list, kind)
    local out = {}
    for i = 1, #list do
        local copy = {}
        for k, v in pairs(list[i]) do copy[k] = v end
        copy.kind = kind
        out[i] = copy
    end
    return out
end

function PlayerBuilds.Preview(text)
    if type(text) ~= "string" or not text:find("%S") then return nil, nil, nil end
    local parsed, code, problem = ns.Codec.ParseEBH1(text)
    if not parsed then return nil, problem, code end
    return {
        kind = "imported",
        class = parsed.class,
        name = parsed.name or "",
        echoes = copyEchoes(parsed.echoes),
        raw = parsed,
    }
end

function PlayerBuilds.Save(text)
    if type(text) ~= "string" or not text:find("%S") then return nil, nil, nil end
    local id, a, b = ns.Codec.ImportEBH1(text)
    if id then return id, a end
    return nil, b, a
end

function PlayerBuilds.ProblemText(problem, code)
    local api = ns.api
    if not problem and code then
        local ok, made = pcall(api.Problem, api, "IMPORT." .. tostring(code), {})
        problem = ok and made or nil
    end
    if problem then
        return api:ProblemText(problem)
    end
    return L.SHARE_IMPORT_FAILED
end

local function ownSlots(playerClass, mine)
    local State = EbonAPI.State
    local slots = State.sortedBuilds()
    for i = 1, #slots do
        local slot = slots[i]
        if slot.kind == "live" then
            local echoes = {}
            local list = State.BuildEchoes(slot) or EMPTY
            for j = 1, #list do
                if not list[j].avoid then
                    local copy = {}
                    for k, v in pairs(list[j]) do copy[k] = v end
                    echoes[#echoes + 1] = copy
                end
            end
            if #echoes > 0 then
                local name = tostring(slot.name or "")
                if name == "" then
                    name = format(L.SHARE_SLOT_NAME, tonumber(slot.slot) or 0)
                end
                mine[#mine + 1] = {
                    kind = "player",
                    source = "slot",
                    id = slot.slot,
                    name = name,
                    class = playerClass,
                    echoes = echoes,
                }
            end
        end
    end
end

local function ownBuilds(playerClass, mine)
    local Builds = ns.Builds
    local created = {}
    local builds = Builds.List()
    for i = 1, #builds do
        local build = builds[i]
        local class = build.class
        if not class or class == "" then class = playerClass end
        created[i] = {
            kind = "player",
            source = "ebonbuilds",
            id = build.id,
            name = build.title or "",
            class = class,
            echoes = Builds.Echoes(build),
        }
    end
    sortByScore(created)
    for i = 1, #created do mine[#mine + 1] = created[i] end
end

local function receivedFrom(recovered)
    local received = {}
    for i = 1, #recovered do
        local source = recovered[i]
        if source.favorite == false then
            local wrapped = wraps[source]
            if wrapped == nil then
                wrapped = false
                if accepts(source) then
                    wrapped = {}
                    for k, v in pairs(source) do wrapped[k] = v end
                    wrapped.kind = "recovered"
                    setmetatable(wrapped, getmetatable(source))
                    local materialized = rawget(wrapped, "echoes")
                    if materialized then wrapped.echoes = withQuality(materialized) end
                end
                wraps[source] = wrapped
            end
            if wrapped then received[#received + 1] = wrapped end
        end
    end
    return received
end

function PlayerBuilds.Lists()
    local recovered = ns.Recovered.List()
    local owned = ns.Owned.GetOwnedEchoes()
    local stamp = ns.Matrix.Version() + gen.favorites + gen.recovered + gen.active + slotsGen
    local base = EbonAPI.EchoCatalog.Database()
    if cMine and stamp == cStamp and owned == cOwned and base == cBase then
        return cMine, cFav, cRecv
    end
    if base ~= cBase then wraps = setmetatable({}, WEAK) end

    local playerClass = ns.Class()
    local mine = {}
    ownSlots(playerClass, mine)
    ownBuilds(playerClass, mine)
    local favorites = sortByScore(copyWithKind(ns.Favorites.List(), "favorite"))
    local received = receivedFrom(recovered)

    cMine, cFav, cRecv = qualified(mine), qualified(favorites), received
    cStamp, cOwned, cBase = stamp, owned, base
    listedRev = listedRev + 1
    return cMine, cFav, cRecv
end

local function onServerBuilds()
    slotsGen = slotsGen + 1
end

ns.Start("PlayerBuilds", function()
    ns.api:On("SERVER_BUILDS", onServerBuilds)
end)
