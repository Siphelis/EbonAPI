EbonBuilds.Recovered = EbonBuilds.Recovered or {}
local Recovered = EbonBuilds.Recovered

local callbacks = {}
local cache = nil
local byName = nil

local function Emit(kind)
    for i = 1, #callbacks do
        callbacks[i](kind)
    end
end

local function Quality(spellId)
    local data = EbonAPI.EchoCatalog.Entry(spellId)
    return data and data.quality or 0
end

local function SortEchoes(a, b)
    return a.spellId < b.spellId
end

local function Signature(class, echoes)
    local parts = { class or "" }
    for i = 1, #echoes do
        local e = echoes[i]
        parts[#parts + 1] = e.spellId .. "." .. e.quality .. "." .. e.stacks
    end
    return table.concat(parts, "|")
end

local function ByNameThenSignature(a, b)
    if a.name ~= b.name then return a.name < b.name end
    return a.sig < b.sig
end

local function Copy(entry)
    local echoes = {}
    for i = 1, #entry.echoes do
        local e = entry.echoes[i]
        echoes[i] = { spellId = e.spellId, quality = e.quality, stacks = e.stacks, locked = e.locked }
    end
    return {
        name      = entry.name,
        class     = entry.class,
        echoes    = echoes,
        favorite  = entry.favorite,
        recovered = entry.recovered,
    }
end

local function FromFavorite(fav, keys)
    local echoes = {}
    for _, e in ipairs(fav.echoes or {}) do
        echoes[#echoes + 1] = {
            spellId = e.spellId,
            quality = e.quality or 0,
            stacks  = e.stacks or 1,
        }
    end
    table.sort(echoes, SortEchoes)
    local sig = Signature(fav.class, echoes)
    keys[sig] = true
    return {
        name        = fav.name or "",
        class       = fav.class,
        echoes      = echoes,
        favorite    = true,
        recovered   = fav.source == "recovered",
        sig         = sig,
    }
end

local floor = math.floor

local lightMeta = {
    __index = function(entry, field)
        if field ~= "echoes" then return nil end
        local keys, lockSet = rawget(entry, "keys"), rawget(entry, "lockSet")
        local echoes = {}
        for i = 1, #keys do
            local id = floor(keys[i] / 64)
            local flag = nil
            if lockSet then flag = lockSet[id] == true end
            echoes[i] = { spellId = id, quality = Quality(id), stacks = keys[i] - id * 64, locked = flag }
        end
        rawset(entry, "echoes", echoes)
        return echoes
    end,
}

local SLICE_MS = 4
local STEP_EVERY = 0.01
local TICK_ID = "recovered.scan"
local debugprofilestop = debugprofilestop

local scan
local scanned, scannedFor, scannedVersion

local function MatrixVersion()
    local Matrix = EbonBuilds.Matrix
    return Matrix and Matrix.Version and Matrix.Version()
end

function Recovered.OnSlot(name, class, _, hash, text, locked)
    local s = scan
    if name == s.me or not hash or not text or text == "" then return end
    if not EbonBuilds.Profiles.IsComplete(text, locked) then return end
    local Profile = EbonAPI.Profile
    local token = Profile.ClassToken(class)
    local ids, stacks, n = Profile.DecodeBuild(text)
    if not token or not ids then return end
    local lockedIds = locked and Profile.DecodeLocked(locked)
    local lockSet, lockN = nil, n
    if lockedIds then
        lockSet, lockN = {}, 0
        for i = 1, #lockedIds do lockSet[lockedIds[i]] = true end
        for i = 1, n do
            if lockSet[ids[i]] then lockN = lockN + 1 end
        end
    end
    local keys = {}
    local ascending = true
    for i = 1, n do
        local k = ids[i] * 64 + (stacks[i] or 1)
        keys[i] = k
        if i > 1 and k < keys[i - 1] then ascending = false end
    end
    if not ascending then table.sort(keys) end
    local parts, scratch, qualities = s.parts, s.scratch, s.qualities
    parts[1] = token
    for i = 1, n do
        local k = keys[i]
        local part = scratch[k]
        if not part then
            local id = floor(k / 64)
            local q = qualities[id]
            if not q then
                q = Quality(id)
                qualities[id] = q
            end
            part = id .. "." .. q .. "." .. (k - id * 64)
            scratch[k] = part
        end
        parts[i + 1] = part
    end
    for i = n + 2, #parts do parts[i] = nil end
    local sig = table.concat(parts, "|")
    local ck = name .. "\0" .. sig
    local byKey = s.byKey
    if byKey[ck] == nil then
        local order = s.order
        order[#order + 1] = ck
        byKey[ck] = setmetatable({
            name      = name,
            class     = token,
            favorite  = false,
            recovered = true,
            sig       = sig,
            keys      = keys,
            lockSet   = lockSet,
            lockN     = lockN,
        }, lightMeta)
    end
end

local function StopScan()
    scan = nil
    EbonBuilds.api:Untick(TICK_ID)
end

local Rebuild
local RUN = 512
local CHECK_EVERY = 256
local tsort, tmin = table.sort, math.min

function Recovered.FinishScan()
    local order = scan.order
    scan.work = { phase = 1, src = order, dst = {}, n = #order, pos = 1, width = RUN, lo = 1, tmp = {} }
end

local function SortRuns(f, deadline)
    local src, tmp, n = f.src, f.tmp, f.n
    while f.pos <= n do
        local first = f.pos
        local last = tmin(first + RUN - 1, n)
        local size = last - first + 1
        for i = 1, size do tmp[i] = src[first + i - 1] end
        for i = size + 1, #tmp do tmp[i] = nil end
        tsort(tmp)
        for i = 1, size do src[first + i - 1] = tmp[i] end
        f.pos = last + 1
        if debugprofilestop() >= deadline then return false end
    end
    f.phase = 2
    return true
end

local function MergePasses(f, deadline)
    local n = f.n
    local src, dst, width = f.src, f.dst, f.width
    local lo, i, j, iEnd, jEnd, k = f.lo, f.i, f.j, f.iEnd, f.jEnd, f.k
    while width < n do
        if lo > n then
            src, dst = dst, src
            width = width * 2
            lo = 1
            i = nil
        elseif not i then
            i = lo
            iEnd = tmin(lo + width - 1, n)
            j = iEnd + 1
            jEnd = tmin(lo + 2 * width - 1, n)
            k = lo
        else
            local budget = CHECK_EVERY
            while i <= iEnd or j <= jEnd do
                if j > jEnd or (i <= iEnd and src[i] <= src[j]) then
                    dst[k] = src[i]
                    i = i + 1
                else
                    dst[k] = src[j]
                    j = j + 1
                end
                k = k + 1
                budget = budget - 1
                if budget == 0 then
                    budget = CHECK_EVERY
                    if debugprofilestop() >= deadline then
                    f.src, f.dst, f.width = src, dst, width
                    f.lo, f.i, f.j, f.iEnd, f.jEnd, f.k = lo, i, j, iEnd, jEnd, k
                    return false
                    end
                end
            end
            lo = lo + 2 * width
            i = nil
            if debugprofilestop() >= deadline then
                f.src, f.dst, f.width = src, dst, width
                f.lo, f.i = lo, nil
                return false
            end
        end
    end
    f.src, f.dst, f.width = src, dst, width
    f.phase = 3
    f.pos = 1
    f.found = src
    f.uniq, f.seen = {}, {}
    return true
end

local function Dedupe(f, deadline)
    local found, byKey, uniq, seen = f.found, scan.byKey, f.uniq, f.seen
    local n = f.n
    local pos = f.pos
    while pos <= n do
        local c = byKey[found[pos]]
        if not seen[c.sig] then
            seen[c.sig] = true
            uniq[#uniq + 1] = c
        end
        pos = pos + 1
        if pos % CHECK_EVERY == 0 and debugprofilestop() >= deadline then
            f.pos = pos
            return false
        end
    end
    f.phase = 4
    f.seen = nil
    return true
end

local function PrepareFavorites(f)
    local keys, favorites = {}, {}
    local list = EbonBuilds.Favorites.List()
    for i = 1, #list do
        favorites[#favorites + 1] = FromFavorite(list[i], keys)
    end
    table.sort(favorites, ByNameThenSignature)
    local out, names = {}, {}
    for i = 1, #favorites do
        local fav = favorites[i]
        out[i] = fav
        if names[fav.name] == nil then names[fav.name] = fav end
    end
    f.keys, f.out, f.names = keys, out, names
    f.pos = 1
    f.phase = 5
end

local function PublishCandidates(f, deadline)
    local uniq, keys, out, names = f.uniq, f.keys, f.out, f.names
    local n = #uniq
    local pos = f.pos
    while pos <= n do
        local c = uniq[pos]
        if not keys[c.sig] then
            out[#out + 1] = c
            if names[c.name] == nil then names[c.name] = c end
        end
        pos = pos + 1
        if pos % CHECK_EVERY == 0 and debugprofilestop() >= deadline then
            f.pos = pos
            return false
        end
    end
    return true
end

function Recovered.FinishStep()
    local s = scan
    local f = s.work
    local deadline = debugprofilestop() + SLICE_MS
    if f.phase == 1 and not SortRuns(f, deadline) then return end
    if f.phase == 2 and not MergePasses(f, deadline) then return end
    if f.phase == 3 and not Dedupe(f, deadline) then return end
    if f.phase == 4 then PrepareFavorites(f) end
    if not PublishCandidates(f, deadline) then return end
    scanned, scannedFor, scannedVersion = f.found, s.me, s.version
    cache, byName = f.out, f.names
    StopScan()
    Emit("refreshed")
end

function Recovered.ScanStep()
    local s = scan
    if not s then return end
    if s.work then return Recovered.FinishStep() end
    local EachSlotOf = EbonBuilds.Profiles.EachSlotOf
    local names, count = s.names, #s.names
    local index = s.index
    local deadline = debugprofilestop() + SLICE_MS
    repeat
        index = index + 1
        EachSlotOf(names[index], Recovered.OnSlot)
    until index >= count or debugprofilestop() >= deadline
    s.index = index
    if index >= count then Recovered.FinishScan() end
end

local function StartScan(me)
    if scan and scan.me == me then return end
    if not EbonBuilds.Profiles then return end
    scan = {
        me = me,
        version = MatrixVersion(),
        names = EbonBuilds.Profiles.PlayerNames(),
        index = 0,
        order = {}, byKey = {},
        qualities = {}, parts = {}, scratch = {},
    }
    EbonBuilds.api:Tick(TICK_ID, STEP_EVERY, Recovered.ScanStep)
end

local function Candidates(me, keys)
    if scan and scan.me ~= me then StopScan() end
    if scannedFor ~= me then scanned = nil end
    if (scanned == nil or scannedVersion ~= MatrixVersion()) then StartScan(me) end
    if scanned == nil then return {} end
    local found = scanned
    local out, seen = {}, {}
    for i = 1, #found do
        local c = found[i]
        if not seen[c.sig] and not keys[c.sig] then
            seen[c.sig] = true
            out[#out + 1] = c
        end
    end
    return out
end

local function Build()
    local keys, favorites = {}, {}
    local list = EbonBuilds.Favorites.List()
    for i = 1, #list do
        favorites[#favorites + 1] = FromFavorite(list[i], keys)
    end
    table.sort(favorites, ByNameThenSignature)
    local out = {}
    for i = 1, #favorites do
        out[#out + 1] = favorites[i]
    end
    for _, c in ipairs(Candidates(UnitName("player"), keys)) do
        out[#out + 1] = c
    end
    return out
end

Rebuild = function()
    cache = Build()
    byName = {}
    for i = 1, #cache do
        local name = cache[i].name
        if byName[name] == nil then byName[name] = cache[i] end
    end
    return cache
end

local function Ensure()
    if cache == nil then return Rebuild() end
    return cache
end

function Recovered.Entries()
    return Ensure()
end

function Recovered.Peek(name)
    Ensure()
    return byName[name]
end

function Recovered.List()
    return Ensure()
end

function Recovered.Get(name)
    local entries = Ensure()
    for i = 1, #entries do
        if entries[i].name == name then return Copy(entries[i]) end
    end
    return nil
end

function Recovered.Counts()
    local entries = Ensure()
    local favorites, auto = 0, 0
    for i = 1, #entries do
        if entries[i].favorite then
            favorites = favorites + 1
        else
            auto = auto + 1
        end
    end
    return favorites, auto
end

function Recovered.Refresh()
    scannedVersion = nil
    if scan then StopScan() end
    Rebuild()
    Emit("refreshed")
end

function Recovered.IsScanning()
    return scan ~= nil
end

function Recovered.OnChanged(fn)
    if type(fn) == "function" then callbacks[#callbacks + 1] = fn end
end

EbonBuilds.Favorites.OnChanged(function()
    local work = scan and scan.work
    if work and work.phase > 4 then work.phase = 4 end
    cache = nil
    byName = nil
    Emit("refreshed")
end)

local api = EbonBuilds.api
if api then
    api:TimeFunction("Recovered.ScanStep", Recovered, "ScanStep")
    api:TimeFunction("Recovered.OnSlot", Recovered, "OnSlot")
    api:TimeFunction("Recovered.FinishScan", Recovered, "FinishScan")
    api:TimeFunction("Recovered.FinishStep", Recovered, "FinishStep")
end
