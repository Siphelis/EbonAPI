local _, ns = ...

local Profiles = {}
ns.Profiles = Profiles

local api = ns.api
local Codec = EbonAPI.Profile
local SAVED_SLOTS = ns.K.SAVED_SLOTS

local find, sub, match, gmatch, concat, byte = string.find, string.sub, string.match, string.gmatch, table.concat, string.byte
local sort, wipe, unpack = table.sort, wipe, unpack
local pairs, next, type, tonumber, tostring, select = pairs, next, type, tonumber, tostring, select
local UnitName = UnitName

local FORMAT = "B"
local KNOWN = { c = true, h = true, e = true, l = true, k = true, u = true, x = true, xh = true, t = true }
local LISTS = { "l", "k", "u" }
local EMPTY_L = "~"
local TEXTL = "[|;]%d+,[^,|;]*,([^,|;]*),([^,|;]*)"
local SLOT = "[|;](%d+),([^,|;]*),([^,|;]*),([^,|;]*)"
local SPECS = ns.K.SPECS

api:DB({ account = { players = {} } })

local globalStamp, banStamp = 0, 0
local classStamps = {}
local folds = {}
local catalog
local verdicts = {}
local merged = {}

local encSlots, encList, encParts = {}, {}, {}
local hits, totals = { [0] = {}, {}, {}, {} }, {}
local seen, keep, tally = {}, {}, {}
local kept, hashes, mergeList, mergeParts = {}, {}, {}, {}

local function key(spellId)
    return EbonAPI.EchoCatalog.GroupKey(spellId) or spellId
end

local function isInt(n)
    return type(n) == "number" and n >= 0 and n % 1 == 0
end

local function classKey(class)
    if type(class) == "number" or class == nil then return class end
    return Codec.ClassIndex(class) or class
end

local function index(class)
    if type(class) == "number" then return class end
    return Codec.ClassIndex(class)
end

local function bump(a, b)
    if a == nil and b == nil then
        globalStamp = globalStamp + 1
        wipe(verdicts)
        wipe(folds)
        return
    end
    a, b = classKey(a), classKey(b)
    if a ~= nil then classStamps[a] = (classStamps[a] or 0) + 1 end
    if b ~= nil and b ~= a then classStamps[b] = (classStamps[b] or 0) + 1 end
end

local function newFold()
    return { sum = {}, people = 0, builds = 0 }
end

local EMPTY_FOLD = newFold()

local function foldsNow()
    local database = EbonAPI.EchoCatalog.Database()
    if database ~= catalog then
        catalog = database
        globalStamp = globalStamp + 1
        wipe(folds)
    end
    return database and folds or nil
end

function Profiles.Judge(ids, stacks, n)
    local database = EbonAPI.EchoCatalog.Database()
    if not database then return nil end
    for spec = 1, SPECS do tally[spec] = 0 end
    local echoSpec = ns.Weights.EchoSpec
    for i = 1, n do
        local data = database[ids[i]]
        if not data or data.disabled then return nil end
        local spec = echoSpec(ids[i])
        if spec then tally[spec] = tally[spec] + (stacks and stacks[i] or 1) end
    end
    local best, most = 0, 0
    for spec = 1, SPECS do
        if tally[spec] > most then best, most = spec, tally[spec] end
    end
    return best
end

function Profiles.Stamp(class)
    foldsNow()
    return globalStamp + (classStamps[classKey(class)] or 0)
end

function Profiles.BanStamp()
    return banStamp
end

local function entries(t, slots, name)
    if t == nil then return true end
    if type(t) ~= "table" then return nil, "bad_type" end
    for slot, v in pairs(t) do
        if slots[slot] == nil then return nil, "orphan_" .. name end
        if type(v) ~= "string" then return nil, "bad_type" end
    end
    return true
end

local function encode(p)
    for field in pairs(p) do
        if not KNOWN[field] then return nil, "unknown_field" end
    end
    if not isInt(p.c) then return nil, "bad_class" end
    if type(p.h) ~= "table" or type(p.e) ~= "table" then return nil, "bad_type" end

    wipe(encSlots)
    wipe(encList)
    wipe(encParts)
    local n = 0
    for slot, hash in pairs(p.h) do
        if not isInt(slot) or type(hash) ~= "string" or type(p.e[slot]) ~= "string" then return nil, "bad_slot" end
        encSlots[slot] = true
        n = n + 1
        encList[n] = slot
    end
    for slot in pairs(p.e) do
        if not encSlots[slot] then return nil, "bad_slot" end
    end
    for i = 1, 3 do
        local ok, why = entries(p[LISTS[i]], encSlots, LISTS[i])
        if not ok then return nil, why end
    end
    if (p.x == nil) ~= (p.xh == nil) then return nil, "x_xh_unpaired" end
    if p.x ~= nil and (type(p.x) ~= "string" or type(p.xh) ~= "string") then return nil, "bad_type" end
    sort(encList)

    local k, u, l = p.k, p.u, p.l
    for i = 1, n do
        local slot = encList[i]
        local hash, text = p.h[slot], p.e[slot]
        local lf = l and l[slot]
        local kf, uf = k and k[slot], u and u[slot]
        if find(hash, "[|,;]") or find(text, "[|,;]") then return nil, "separator" end
        if lf then
            if find(lf, "[|,;]") then return nil, "separator" end
            if lf == EMPTY_L then return nil, "reserved" end
            if lf == "" then lf = EMPTY_L end
        end
        local entry = slot .. "," .. hash .. "," .. text .. "," .. (lf or "")
        if kf or uf then
            if kf == "" or uf == "" then return nil, "empty_value" end
            if (kf and find(kf, "[|,;]")) or (uf and find(uf, "[|,;]")) then return nil, "separator" end
            entry = entry .. "," .. (kf or "") .. "," .. (uf or "")
        end
        encParts[i] = entry
    end

    local head = tostring(p.c)
    if l and next(l) == nil then head = head .. "L" end
    if k and next(k) == nil then head = head .. "K" end
    if u and next(u) == nil then head = head .. "U" end
    local out = head .. "|" .. concat(encParts, ";")
    if p.x ~= nil then
        if find(p.x, "[|,]") or find(p.xh, "[|,;]") then return nil, "separator" end
        out = out .. "|" .. p.x .. "|" .. p.xh
    end
    return out
end

local function decode(value)
    if type(value) ~= "string" then return value end
    local bar = find(value, "|", 1, true)
    local head = sub(value, 1, bar - 1)
    local rest = sub(value, bar + 1)
    local slotsPart, x, xh = rest, nil, nil
    local bar2 = find(rest, "|", 1, true)
    if bar2 then
        slotsPart = sub(rest, 1, bar2 - 1)
        local tail = sub(rest, bar2 + 1)
        local bar3 = find(tail, "|", 1, true)
        x, xh = sub(tail, 1, bar3 - 1), sub(tail, bar3 + 1)
    end
    local p = { c = tonumber(match(head, "^%d+")), h = {}, e = {}, x = x, xh = xh }
    if find(head, "L", 1, true) then p.l = {} end
    if find(head, "K", 1, true) then p.k = {} end
    if find(head, "U", 1, true) then p.u = {} end
    for entry in gmatch(slotsPart, "[^;]+") do
        local f, n = {}, 0
        for field in gmatch(entry .. ",", "([^,]*),") do
            n = n + 1
            f[n] = field
        end
        local slot = tonumber(f[1])
        p.h[slot], p.e[slot] = f[2], f[3]
        local lf = f[4]
        if lf and lf ~= "" then
            p.l = p.l or {}
            p.l[slot] = lf == EMPTY_L and "" or lf
        end
        if f[5] and f[5] ~= "" then p.k = p.k or {}; p.k[slot] = f[5] end
        if f[6] and f[6] ~= "" then p.u = p.u or {}; p.u[slot] = f[6] end
    end
    return p
end

local function classOf(value)
    if type(value) == "string" then
        local c, i = byte(value, 1) - 48, 2
        local b = byte(value, i)
        while b and b >= 48 and b <= 57 do c = c * 10 + b - 48; i = i + 1; b = byte(value, i) end
        return c
    end
    return value.c
end

local function bars(value)
    local bar = find(value, "|", 1, true)
    local bar2 = bar and find(value, "|", bar + 1, true)
    local bar3 = bar2 and find(value, "|", bar2 + 1, true)
    return bar, bar2, bar3
end

local function complete(text, locked)
    if type(text) ~= "string" or type(locked) ~= "string" then return false end
    local byLocked = verdicts[text]
    if not byLocked then
        byLocked = {}
        verdicts[text] = byLocked
    end
    local v = byLocked[locked]
    if v == nil then
        v = Codec.IsComplete(text, locked)
        byLocked[locked] = v
    end
    return v
end

Profiles.IsComplete = complete

local function absorb(text, name, sign)
    local ids, stacks, n = Codec.DecodeBuild(text)
    if not ids then
        if sign == 1 then
            api:Reject("PROFILE.REJECTED", { sender = name, reason = "undecodable_build", sample = tostring(text):sub(1, 60) })
        end
        return
    end
    local spec = Profiles.Judge(ids, stacks, n)
    if not spec then return end
    local all, mine = hits[0], spec > 0 and hits[spec] or nil
    totals[0] = totals[0] + 1
    if mine then totals[spec] = totals[spec] + 1 end
    wipe(seen)
    for j = 1, n do
        local id = key(ids[j])
        if not seen[id] then
            seen[id] = true
            all[id] = (all[id] or 0) + 1
            if mine then mine[id] = (mine[id] or 0) + 1 end
        end
    end
end

local function contribute(fold, name, player, sign)
    for spec = 0, SPECS do
        totals[spec] = 0
        wipe(hits[spec])
    end
    if type(player) == "string" then
        for text, locked in gmatch(player, TEXTL) do
            if text ~= "" and complete(text, locked) then absorb(text, name, sign) end
        end
    else
        for slot, text in pairs(player.e) do
            if text ~= "" and complete(text, player.l and player.l[slot]) then absorb(text, name, sign) end
        end
    end
    for spec = 0, SPECS do
        local total = totals[spec]
        if total > 0 then
            local part = fold[spec]
            part.people = part.people + sign
            part.builds = part.builds + sign * total
            local sum = part.sum
            for id, n in pairs(hits[spec]) do
                local value = (sum[id] or 0) + sign * n / total
                if value < 1e-9 and value > -1e-9 then value = nil end
                sum[id] = value
            end
        end
    end
end

local function nextOf(class, name)
    local players, value = ns.db.account.players, nil
    repeat
        name, value = next(players, name)
    until name == nil or class == nil or classOf(value) == class
    return name, value
end

local function buildFold(class)
    local fold = { [0] = newFold(), newFold(), newFold(), newFold() }
    for name, player in nextOf, class do contribute(fold, name, player, 1) end
    folds[class] = fold
    return fold
end

function Profiles.Fold(class, spec)
    class = index(class)
    if not class or not foldsNow() then return EMPTY_FOLD end
    return (folds[class] or buildFold(class))[spec or 0]
end

local function store(name, player)
    merged[name] = nil
    if next(player.h) == nil and (player.x or "") == "" then
        ns.db.account.players[name] = nil
        return
    end
    local text, why = encode(player)
    if text then
        ns.db.account.players[name] = text
    else
        ns.db.account.players[name] = player
        api:Reject("PROFILE.REJECTED", { sender = name, reason = "not_encodable_" .. why, sample = "kept as a readable table" })
    end
end

local function playerOf(name, class)
    local value = ns.db.account.players[name]
    return value and decode(value) or { c = class, h = {}, e = {} }
end

local function detach(name, player)
    local fold = foldsNow() and folds[player.c]
    if fold then contribute(fold, name, player, -1) end
end

local function attach(name, player, oldClass)
    store(name, player)
    local fold = foldsNow() and folds[player.c]
    if fold then contribute(fold, name, player, 1) end
    bump(oldClass, player.c)
    ns.Changed("players", oldClass, player.c)
end

local function clean(sender, ...)
    for i = 1, select("#", ...) do
        local v = select(i, ...)
        local bad = type(v) == "number" and v % 1 ~= 0 and "bad_value"
            or type(v) == "string" and find(v, "[|,;]") and "separator"
            or type(v) ~= "number" and type(v) ~= "string" and v ~= nil and "bad_value"
        if bad then
            api:Reject("PROFILE.REJECTED", { sender = sender, reason = bad, sample = tostring(v):sub(1, 60) })
            return false
        end
    end
    return true
end

local function dropSlot(p, slot)
    p.h[slot], p.e[slot] = nil, nil
    if p.l then p.l[slot] = nil end
    if p.k then p.k[slot] = nil end
    if p.u then p.u[slot] = nil end
end

local function holds(value, entry)
    local from = 1
    while true do
        local at = find(value, entry, from, true)
        if not at then return false end
        if at > 1 then
            local b = byte(value, at - 1)
            if b == 124 or b == 59 then return true end
        end
        from = at + 1
    end
end

local function onSlots(_, sender, class, slots)
    if not clean(sender, class, unpack(slots)) then return end
    if not isInt(class) then
        api:Reject("PROFILE.REJECTED", { sender = sender, reason = "bad_value", sample = tostring(class):sub(1, 60) })
        return
    end
    wipe(keep)
    for i = 1, #slots do keep[slots[i]] = true end

    local value = ns.db.account.players[sender]
    if type(value) == "string" and classOf(value) == class then
        local stale = false
        for slot in gmatch(value, "[|;](%d+),") do
            if not keep[tonumber(slot)] then stale = true; break end
        end
        if not stale then return end
    end

    local player = playerOf(sender, class)
    local stale = false
    for slot in pairs(player.h) do
        if not keep[slot] then stale = true; break end
    end
    if not stale and player.c == class then return end

    local oldClass = player.c
    detach(sender, player)
    for slot in pairs(player.h) do
        if not keep[slot] then dropSlot(player, slot) end
    end
    player.c = class
    attach(sender, player, oldClass)
end

local function onBuild(_, sender, class, slot, hash, text, locked)
    if slot > SAVED_SLOTS then
        api:Reject("PROFILE.REJECTED", { sender = sender, reason = "slot_limit", sample = "slot " .. tostring(slot) })
        return
    end
    if not clean(sender, class, slot, hash, text, locked) then return end
    local value = ns.db.account.players[sender]
    if type(value) == "string" and type(hash) == "string" and classOf(value) == class
        and holds(value, slot .. "," .. hash .. ",") then
        return
    end
    if not Codec.IsComplete(text, locked) then return end
    if locked == EMPTY_L then
        api:Reject("PROFILE.REJECTED", { sender = sender, reason = "reserved", sample = locked })
        return
    end
    local player = playerOf(sender, class)
    if player.h[slot] == hash and player.c == class then return end

    local oldClass = player.c
    detach(sender, player)
    if player.h[slot] ~= hash and player.u then player.u[slot] = nil end
    player.h[slot] = hash
    player.e[slot] = text
    if locked then
        player.l = player.l or {}
        player.l[slot] = locked
    elseif player.l then
        player.l[slot] = nil
    end
    player.c = class
    attach(sender, player, oldClass)
end

local function onBans(_, sender, class, hash, text)
    if not clean(sender, class, hash) then return end
    if type(text) == "string" and find(text, "[|,]") then
        api:Reject("PROFILE.REJECTED", { sender = sender, reason = "separator", sample = text:sub(1, 60) })
        return
    end
    local value = ns.db.account.players[sender]
    if not value and text == "" then return end
    if type(value) == "string" and type(hash) == "string" and classOf(value) == class then
        local _, _, bar3 = bars(value)
        if bar3 and #value - bar3 == #hash and find(value, hash, bar3 + 1, true) == bar3 + 1 then return end
    end
    local player = playerOf(sender, class)
    if player.xh == hash and player.c == class then return end

    local oldClass = player.c
    detach(sender, player)
    player.xh = hash
    player.x = text
    player.c = class
    banStamp = banStamp + 1
    attach(sender, player, oldClass)
end

local function field(t, slot)
    return t and t[slot]
end

function Profiles.Merge(name, class, builds, sig)
    if name == UnitName("player") then return false end
    if sig and merged[name] == sig then return false end
    local players = ns.db.account.players
    if not players[name] and next(builds) == nil then return false end
    for slot, b in pairs(builds) do
        if slot <= SAVED_SLOTS then
            if not clean(name, b.echoes, b.locked, b.category, b.usage) then return false end
            if b.locked == EMPTY_L then
                api:Reject("PROFILE.REJECTED", { sender = name, reason = "reserved", sample = b.locked })
                return false
            end
        end
    end
    wipe(kept)
    local accepted, dropped = false, false
    for slot, b in pairs(builds) do
        if slot > SAVED_SLOTS then
            accepted = true
            api:Reject("PROFILE.REJECTED", { sender = name, reason = "slot_limit", sample = "slot " .. tostring(slot) })
        elseif Codec.IsComplete(b.echoes, b.locked) then
            accepted = true
            kept[slot] = b
        else
            dropped = true
        end
    end
    if dropped and not accepted then return false end

    local stored = players[name]
    local lazy = type(stored) == "string"
    local player = not lazy and playerOf(name, class) or nil
    local changed = player and player.c ~= class
    wipe(hashes)
    for slot, b in pairs(kept) do
        local signed = class .. ":" .. slot .. ":" .. b.echoes
        if b.locked then signed = signed .. ":" .. b.locked end
        hashes[slot] = Codec.Signature(signed)
    end
    if lazy then
        wipe(mergeList)
        wipe(mergeParts)
        local n = 0
        for slot in pairs(kept) do
            n = n + 1
            mergeList[n] = slot
        end
        sort(mergeList)
        for i = 1, n do
            local slot = mergeList[i]
            local b = kept[slot]
            local lf = b.locked
            if lf == "" then lf = EMPTY_L end
            local entry = slot .. "," .. hashes[slot] .. "," .. b.echoes .. "," .. (lf or "")
            if b.category or b.usage then entry = entry .. "," .. (b.category or "") .. "," .. (b.usage or "") end
            mergeParts[i] = entry
        end
        local want = tostring(class) .. "|" .. concat(mergeParts, ";")
        if find(stored, want, 1, true) == 1 then
            local nextChar = byte(stored, #want + 1)
            if nextChar == nil or nextChar == 124 then
                merged[name] = sig
                return false
            end
        end
        player = decode(stored)
        changed = player.c ~= class
    end
    for slot, b in pairs(kept) do
        if player.h[slot] ~= hashes[slot] or field(player.k, slot) ~= b.category or field(player.u, slot) ~= b.usage
            or field(player.l, slot) ~= b.locked then
            changed = true
        end
    end
    if not changed then
        for slot in pairs(player.h) do
            if not kept[slot] then
                changed = true
                break
            end
        end
    end
    if not changed then
        merged[name] = sig
        return false
    end

    local oldClass = player.c
    detach(name, player)
    for slot in pairs(player.h) do
        if not kept[slot] then player.h[slot], player.e[slot] = nil, nil end
    end
    player.k, player.u, player.l = nil, nil, nil
    for slot, b in pairs(kept) do
        player.h[slot], player.e[slot] = hashes[slot], b.echoes
        if b.locked then
            player.l = player.l or {}
            player.l[slot] = b.locked
        end
        if b.category then
            player.k = player.k or {}
            player.k[slot] = b.category
        end
        if b.usage then
            player.u = player.u or {}
            player.u[slot] = b.usage
        end
    end
    player.c = class
    attach(name, player, oldClass)
    merged[name] = sig
    return true
end

function Profiles.Merged(name, sig)
    return sig ~= nil and merged[name] == sig
end

local function eachSlotOf(name, value, fn)
    if type(value) == "string" then
        local class = classOf(value)
        for slot, hash, text, lf in gmatch(value, SLOT) do
            if lf == EMPTY_L then lf = "" elseif lf == "" then lf = nil end
            fn(name, class, tonumber(slot), hash, text, lf)
        end
    else
        for slot, text in pairs(value.e) do
            fn(name, value.c, slot, value.h[slot], text, value.l and value.l[slot])
        end
    end
end

function Profiles.EachSlotOf(name, fn)
    local value = ns.db.account.players[name]
    if value ~= nil then eachSlotOf(name, value, fn) end
end

function Profiles.PlayerNames()
    local names, n = {}, 0
    for name in pairs(ns.db.account.players) do
        n = n + 1
        names[n] = name
    end
    return names
end

function Profiles.Get(name)
    local value = ns.db.account.players[name]
    return value and decode(value)
end

function Profiles.EachBuild(class, fn)
    class = index(class)
    if not class then return end
    for name, value in nextOf, class do
        if type(value) == "string" then
            for text, locked in gmatch(value, TEXTL) do
                if text ~= "" and complete(text, locked) then fn(name, text) end
            end
        else
            for slot, text in pairs(value.e) do
                if text ~= "" and complete(text, value.l and value.l[slot]) then fn(name, text) end
            end
        end
    end
end

local function bansOf(value)
    if type(value) ~= "string" then return value.x end
    local _, from, to = bars(value)
    return to and sub(value, from + 1, to - 1)
end

function Profiles.EachBanList(class, fn)
    class = index(class)
    if not class then return end
    for name, value in nextOf, class do
        local text = bansOf(value)
        if text and text ~= "" then
            local lists = Codec.DecodeBans(text)
            if lists then
                for i = 1, #lists do fn(name, lists[i]) end
            else
                api:Reject("PROFILE.REJECTED", { sender = name, reason = "undecodable_bans", sample = text:sub(1, 60) })
            end
        end
    end
end

function Profiles.Count(class)
    local total = 0
    for _ in nextOf, index(class) do total = total + 1 end
    return total
end

local function sendBans()
    local class = ns.Class()
    if not class then return false end
    local sent = api:SetProfileBans(ns.Builds.BanLists(class))
    if not sent then api:Report(api:Problem("PROFILE.SEND_FAILED", { class = class })) end
    return sent
end

local function onBuilds()
    banStamp = banStamp + 1
    sendBans()
end

local function forgetRetired()
    for name, value in pairs(ns.db.account.players) do
        local player = decode(value)
        for slot, text in pairs(player.e) do
            if Codec.IsRetired(text) then dropSlot(player, slot) end
        end
        store(name, player)
    end
    return true
end

ns.Start("Profiles", function()
    local account = ns.db.account
    if account.playersFormat ~= FORMAT then
        if next(account.players) then
            wipe(account.players)
            bump()
        end
        account.playersFormat = FORMAT
    end
    ns.db:MigrateOnce("retired-builds-" .. Codec.ERA, nil, forgetRetired)

    api:On("PROFILE_SLOTS", onSlots)
    api:On("PROFILE_BUILD", onBuild)
    api:On("PROFILE_BANS", onBans)

    ns.Watch("builds", onBuilds)
    sendBans()
end)
