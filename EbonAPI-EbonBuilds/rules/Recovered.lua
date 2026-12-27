local _, ns = ...

local EbonAPI = EbonAPI
local debugprofilestop, floor, sort, wipe, concat = debugprofilestop, math.floor, table.sort, wipe, table.concat
local setmetatable, rawget, rawset, UnitName = setmetatable, rawget, rawset, UnitName

local Recovered = {}
ns.Recovered = Recovered

local api = ns.api

local SLICE_MS = 4
local STEP_EVERY = 0.01
local TICK_ID = "Recovered.scan"
local EMPTY = {}

local scanned, scannedVersion

local scanning, scanVersion, scanMe, scanNames, scanCount, scanIndex
local found, foundN
local profile

local parts, scratch, qualities = {}, {}, {}
local workKeys = {}
local seen, bucket = {}, {}

local function quality(spellId)
    local data = EbonAPI.EchoCatalog.Entry(spellId)
    return data and data.quality or 0
end

local function lightIndex(entry, field)
    if field ~= "echoes" then return nil end
    local keys, lockSet = rawget(entry, "keys"), rawget(entry, "lockSet")
    local echoes = {}
    for i = 1, #keys do
        local id = floor(keys[i] / 64)
        echoes[i] = { spellId = id, quality = quality(id), stacks = keys[i] - id * 64, locked = lockSet[id] }
    end
    rawset(entry, "echoes", echoes)
    return echoes
end

local lightMeta = { __index = lightIndex }

local function onSlot(name, class, _, hash, text, locked)
    if not hash or not text or text == "" then return end
    if not ns.Profiles.IsComplete(text, locked) then return end
    local token = profile.ClassToken(class)
    local ids, stacks, n = profile.DecodeBuild(text)
    if not token or not ids then return end

    wipe(workKeys)
    local ascending = true
    for i = 1, n do
        local k = ids[i] * 64 + (stacks[i] or 1)
        workKeys[i] = k
        if i > 1 and k < workKeys[i - 1] then ascending = false end
    end
    if not ascending then sort(workKeys) end
    parts[1] = token
    for i = 1, n do
        local k = workKeys[i]
        local part = scratch[k]
        if not part then
            local id = floor(k / 64)
            local q = qualities[id]
            if not q then
                q = quality(id)
                qualities[id] = q
            end
            part = id .. "." .. q .. "." .. (k - id * 64)
            scratch[k] = part
        end
        parts[i + 1] = part
    end
    local sig = concat(parts, "|", 1, n + 1)
    if seen[sig] then return end
    seen[sig] = true

    local keys = {}
    for i = 1, n do keys[i] = workKeys[i] end
    local lockedIds = profile.DecodeLocked(locked)
    local lockSet, lockN = {}, 0
    for i = 1, #lockedIds do lockSet[lockedIds[i]] = true end
    for i = 1, n do
        if lockSet[ids[i]] then lockN = lockN + 1 end
    end
    bucket[#bucket + 1] = setmetatable({
        name    = name,
        class   = token,
        sig     = sig,
        keys    = keys,
        lockSet = lockSet,
        lockN   = lockN,
    }, lightMeta)
end

local function bySig(a, b)
    return a.sig < b.sig
end

local function scanPlayer(name)
    if name == scanMe then return end
    wipe(bucket)
    ns.Profiles.EachSlotOf(name, onSlot)
    local n = #bucket
    if n > 1 then sort(bucket, bySig) end
    for i = 1, n do
        foundN = foundN + 1
        found[foundN] = bucket[i]
    end
end

local function clearScan()
    scanning, found, scanNames = false, nil, nil
    wipe(seen)
    wipe(scratch)
    wipe(qualities)
    wipe(bucket)
    api:Untick(TICK_ID)
end

local function finishScan()
    scanned, scannedVersion = found, scanVersion
    clearScan()
    ns.Changed("recovered")
end

local function step()
    local deadline = debugprofilestop() + SLICE_MS
    local index = scanIndex
    while index < scanCount do
        index = index + 1
        scanPlayer(scanNames[index])
        if debugprofilestop() >= deadline then break end
    end
    scanIndex = index
    if index >= scanCount then finishScan() end
end

local function startScan(version)
    profile = EbonAPI.Profile
    scanning, scanVersion, scanMe = true, version, UnitName("player")
    scanNames = ns.Profiles.PlayerNames()
    sort(scanNames)
    scanCount, scanIndex = #scanNames, 0
    found, foundN = {}, 0
    api:Tick(TICK_ID, STEP_EVERY, step)
    ns.Changed("recovered")
end

function Recovered.List()
    if not scanning then
        local version = ns.Matrix.Version()
        if scanned == nil or scannedVersion ~= version then startScan(version) end
    end
    return scanned or EMPTY
end

function Recovered.IsScanning()
    return scanning == true
end
