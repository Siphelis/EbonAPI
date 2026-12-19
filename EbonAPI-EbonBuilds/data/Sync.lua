local _, ns = ...

local Sync = {}
ns.Sync = Sync

local api = ns.api
local Codec = EbonAPI.Profile
local Hash = EbonAPI.Hash
local State = EbonAPI.State

local sub, match, gmatch, format = string.sub, string.match, string.gmatch, string.format
local floor, concat = math.floor, table.concat
local wipe = wipe

local FORMAT = "3"
local PREFIX = "p_"
local NONE = "-"
local USAGE_LENGTH = 9
local SLOT_MAX = 20
local SAVED_SLOTS = ns.K.SAVED_SLOTS
local CLASS_MAX = 10

api:DB({ account = { seen = {} } })

local ownKey
local ownBuilds, ownName, ownClass, ownText
local accepted = {}
local lockedIds, parts = {}, {}
local parsed, rows = {}, {}

local function hex(value)
    return format("%04x%04x", floor(value / 65536), value % 65536)
end

function Sync.KeyFor(name)
    local hi, lo = Hash.fnv64(name)
    return PREFIX .. hex(hi) .. hex(lo)
end

local function ownKeyOf()
    if not ownKey then
        local name = UnitName("player")
        if name and name ~= "" and name ~= UNKNOWNOBJECT then ownKey = Sync.KeyFor(name) end
    end
    return ownKey
end

local function lockedText(build)
    wipe(lockedIds)
    local echoes = State.BuildEchoes(build)
    if echoes then
        for i = 1, #echoes do
            if echoes[i].locked then lockedIds[#lockedIds + 1] = echoes[i].spellId end
        end
    end
    return (Codec.EncodeLocked(lockedIds))
end

local function ownTextOf()
    local name = UnitName("player")
    local class = Codec.PlayerClass()
    local builds = State.GetBuilds()
    if not name or not class or not builds or type(builds.slots) ~= "table" then return nil end
    if builds == ownBuilds and name == ownName and class == ownClass then return ownText end
    local limit = math.min(tonumber(builds.maxSlots) or SAVED_SLOTS, SAVED_SLOTS)
    local sorted = State.sortedBuilds()
    wipe(parts)
    for i = 1, #sorted do
        local build = sorted[i]
        local slot = tonumber(build.slot)
        local echoes = Codec.EncodeEchoes(build.echoes)
        if slot and slot >= 1 and slot <= limit and echoes ~= "" then
            local locked = lockedText(build)
            if ns.CompleteBuild(echoes, locked) then
                parts[#parts + 1] = slot .. "," .. NONE .. ",," .. locked .. "," .. echoes
            end
        end
    end
    ownBuilds, ownName, ownClass = builds, name, class
    ownText = FORMAT .. "|" .. name .. "|" .. class .. "|" .. concat(parts, ";")
    return ownText
end

local function stampAfter(previous)
    local now, last = time(), tonumber(previous)
    if last and last >= now then return last + 1 end
    return now
end

local function publish()
    local key = ownKeyOf()
    local text = key and ownTextOf()
    if not text then return false end
    local shared, stamp = api:GetShared(key)
    return shared ~= text and api:Guard("sync.publish", api.Share, api, key, stampAfter(stamp), text)
end

local function parse(text)
    local version, name, class, body = match(text, "^(%d+)|([^|]+)|(%d+)|(.*)$")
    class = tonumber(class)
    if version ~= FORMAT then return nil, "format" end
    if not class or class < 1 or class > CLASS_MAX then return nil, "format" end
    wipe(parsed)
    for chunk in gmatch(body, "[^;]+") do
        local slot, category, usage, locked, echoes = match(chunk, "^(%d+),([%a%-]),(%d*),([%w%-_]*),([%w%-_]*)$")
        slot = tonumber(slot)
        if not slot or slot < 1 or slot > SLOT_MAX then return nil, "slot", slot end
        if #usage ~= 0 and #usage ~= USAGE_LENGTH then return nil, "usage", slot end
        if not Codec.IsLocked(locked) then return nil, "locked", slot end
        if not Codec.IsBuild(echoes) then return nil, "echoes", slot end
        if slot <= SAVED_SLOTS then
            local row = rows[slot]
            if not row then
                row = {}
                rows[slot] = row
            end
            row.echoes = echoes
            row.category = category ~= NONE and category or nil
            row.usage = usage ~= "" and usage or nil
            row.locked = locked
            parsed[slot] = row
        end
    end
    return name, class, parsed
end

local function adopt(key)
    if key == ownKeyOf() or sub(key, 1, #PREFIX) ~= PREFIX then return false end
    local text, state = api:GetShared(key)
    local seen = ns.db.account.seen
    if not text or seen[key] == state then return false end
    seen[key] = state
    local Profiles = ns.Profiles
    if accepted[key] == text then
        local head = match(text, "^%d+|([^|]+)|")
        if head and Profiles.Merged(head, text) then return false end
    end
    local name, class, builds = parse(text)
    if not name then
        api:Reject("SYNC.PROFILE_REJECTED", { reason = class, slot = builds or 0, sample = text:sub(1, 60) })
        return false
    end
    if Sync.KeyFor(name) ~= key then
        api:Reject("SYNC.PROFILE_REJECTED", { reason = "key", slot = 0, sample = text:sub(1, 60) })
        return false
    end
    accepted[key] = text
    return Profiles.Merge(name, class, builds, text)
end

local function onReceived(_, addon, key)
    if addon ~= ns.NAME then return end
    adopt(key)
end

ns.Start("Sync", function()
    api:On("SHARE_RECEIVED", onReceived)
    api:On("SERVER_BUILDS", publish)

    local names = api:SharedNames()
    for i = 1, #names do adopt(names[i]) end

    publish()
end)
