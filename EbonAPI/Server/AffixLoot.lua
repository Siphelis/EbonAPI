EbonAPI = EbonAPI or {}
EbonAPI.AffixLoot = {}

local AffixLoot = EbonAPI.AffixLoot
local Bus, DB, Hash, Keys, Share, Bridge = EbonAPI.Bus, EbonAPI.DB, EbonAPI.Hash, EbonAPI.Keys, EbonAPI.Share, EbonAPI.Bridge
local Affixes, Ebonhold, CS, SS = EbonAPI.Affixes, EbonAPI.Ebonhold, EbonAPI.CS, EbonAPI.SS
local PerfData, Problems, ClientData = EbonAPI.PerfData, EbonAPI.Problems, EbonAPI.ClientData

local type, pairs, tonumber, time, wipe = type, pairs, tonumber, time, wipe
local sub, len, lower, upper, find, match, gmatch, gsub, format = string.sub, string.len, string.lower, string.upper, string.find, string.match, string.gmatch, string.gsub, string.format
local concat, sort = table.concat, table.sort
local floor, min = math.floor, math.min
local band = bit.band

local ADDON, PREFIX, FORMAT, OWN, OWNER = "EbonAPI", "l_", "4", "*", "EbonAPI.AffixLoot"
local SEP, LIST, ID_SIZE, BASE_MAX, NPC_MAX = "!", ",", 16, 2147483647, 16777215
local CREATURE_SHARE, CREATURE_MIN = 0.4, 5
local COUNT_MAX, LABEL_MAX, SCALE, CENTER, COARSE = 1000, 40, 1000, 500, 10
local SPAN = SCALE / COARSE
local PUBLISH_DELAY, CHANGE_DELAY, START_DELAY, BATCH, BATCH_DELAY, NEXT = 900, 2, 10, 20, 0.1, 0.01
local HOLD, ANVIL_WAIT, KILL_AGE, KILLS_MAX, GROUP = 3, 10, 120, 40, 7
local RARE, QUALITY_MAX, PARTY_MAX, RAID_MAX, SPOT = 3, 7, 4, 40, 100
local MESSAGES = { "LOOT_ITEM", "LOOT_ITEM_MULTIPLE", "LOOT_ITEM_PUSHED", "LOOT_ITEM_PUSHED_MULTIPLE" }
local WINDOWS = {
  { "BANKFRAME_OPENED", "BANKFRAME_CLOSED" },
  { "GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED" },
  { "MAIL_SHOW", "MAIL_CLOSED" },
  { "MERCHANT_SHOW", "MERCHANT_CLOSED" },
  { "TRADE_SHOW", "TRADE_CLOSED" },
  { "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED" },
  { "QUEST_COMPLETE", "QUEST_FINISHED" },
}
local ANVIL_SENT = { "REQUEST_AFFIX_EXTRACTION", "REQUEST_AFFIX_APPLY", "REQUEST_LEGENDARY_UPGRADE" }
local ANVIL_DONE = { "SEND_AFFIX_EXTRACTION_RESULT", "SEND_AFFIX_APPLY_RESULT", "SEND_LEGENDARY_UPGRADE_RESULT" }

local store, ownKey, ownId, loaded, started, primed, pending
local agg, labels, counted, parsed, results, bases = {}, {}, {}, {}, {}, {}
local reports, applied, changed = {}, {}, {}
local list, listStale = {}, true
local queue, queued = {}, 0
local patterns, rares = {}, {}
local partyUnits, raidUnits = {}, {}
local creatures, leads, mains = {}, {}, {}
local order, totals, sums, nums, parts = {}, {}, {}, {}, {}
local zoneIds, zoneList, npcIds, npcList, nameList = {}, {}, {}, {}, {}
local fields, zoneAt, nameAt = {}, {}, {}
local held, fresh, spots, marks = {}, {}, {}, {}
local open, busyUntil = {}, 0
local kills, killNames, killCount, lastKill = {}, {}, 0, nil

for i = 1, #MESSAGES do
  local text = _G[MESSAGES[i]]
  if type(text) == "string" then
    patterns[#patterns + 1] = "^" .. gsub(gsub(gsub(text, "[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0"), "%%s", "(.+)"), "%%d", "%%d+") .. "$"
  end
end

for quality = RARE, QUALITY_MAX do
  local color = type(ITEM_QUALITY_COLORS) == "table" and ITEM_QUALITY_COLORS[quality]
  local code = color and type(color.hex) == "string" and match(color.hex, "|c(%x+)")
  if code then rares[lower(code)] = true end
end

for i = 1, PARTY_MAX do partyUnits[i] = "party" .. i end
for i = 1, RAID_MAX do raidUnits[i] = "raid" .. i end

local function hex(value)
  return format("%04x%04x", floor(value / 65536), value % 65536)
end

local function idOf(name)
  local hi, lo = Hash.fnv64(name)
  return hex(hi) .. hex(lo)
end

local function keyFor(name)
  return PREFIX .. idOf(name)
end

local function mine()
  if not DB.isAttached() then return nil end
  store = store or DB.store(ADDON, { account = { affixLoot = {} } })
  return store.account.affixLoot
end

local function own()
  if not ownKey and mine() then
    local name = UnitName("player")
    if name and name ~= "" and name ~= UNKNOWNOBJECT then
      ownId = idOf(name)
      store.account.affixLootName = store.account.affixLootName or name
      ownKey = keyFor(store.account.affixLootName)
    end
  end
  return ownKey
end

local function baseOf(familyId)
  local families = Affixes.GetFamilies()
  local family = familyId and families and families[familyId]
  local first = family and family.ranks and family.ranks[1]
  return first and first.enchantId
end

local function familyOf(base)
  local known = bases[base]
  if known == nil then
    if not Affixes.GetFamilies() then return false end
    local info = Affixes.GetByEnchant(base)
    known = info and info.rank == 1 and info.familyId or false
    bases[base] = known
  end
  return known
end

local function clean(label)
  label = gsub(label, "[,;|!]", "")
  if len(label) > LABEL_MAX then label = gsub(sub(label, 1, LABEL_MAX), "[\192-\255][\128-\191]*$", "") end
  return label
end

local function place()
  if IsInInstance() then
    local lfg = ClientData.DungeonHere()
    return lfg and "#" .. lfg or "", CENTER, CENTER
  end
  if not (WorldMapFrame and WorldMapFrame:IsShown()) then SetMapToCurrentZone() end
  local x, y = GetPlayerMapPosition("player")
  local file = GetMapInfo()
  if not file or not x or (x == 0 and y == 0) or GetCurrentMapZone() == 0 then return "", CENTER, CENTER end
  local level = GetCurrentMapDungeonLevel()
  if level and level > 0 then file = file .. level end
  return file, floor(x * SCALE + 0.5), floor(y * SCALE + 0.5)
end

local function top(sources)
  wipe(creatures)
  wipe(leads)
  wipe(mains)
  local total, zone, zoneCount = 0, nil, 0
  for src, e in pairs(sources) do
    local npc, file = match(src, "^(%d+),(.*)$")
    npc = tonumber(npc)
    if npc == 0 then
      total = total + e[1]
      if file ~= "" and (e[1] > zoneCount or (e[1] == zoneCount and file < zone)) then zone, zoneCount = file, e[1] end
    elseif npc then
      creatures[npc] = (creatures[npc] or 0) + e[1]
      leads[npc] = (leads[npc] or 0) + e[4]
      if not mains[npc] or sources[mains[npc]][1] < e[1] then mains[npc] = src end
    end
  end
  local best, count, lead = nil, 0, 0
  for npc, n in pairs(creatures) do
    local l = leads[npc]
    if n > count or (n == count and (l > lead or (l == lead and npc < best))) then best, count, lead = npc, n, l end
  end
  return total, zone, zoneCount, best, count, lead, best and mains[best]
end

local function byBase(a, b)
  return a[1] < b[1]
end

local function byWeight(a, b)
  if (a == ownId) ~= (b == ownId) then return a == ownId end
  if totals[a] ~= totals[b] then return totals[a] > totals[b] end
  return a < b
end

local function summarize(families)
  local recs, total = {}, 0
  for base, sources in pairs(families) do
    local sum, zone, zoneCount, npc, count, lead, main = top(sources)
    if sum > 0 then
      sum = min(sum, COUNT_MAX)
      local r = { base, sum, zone or "", min(zoneCount, sum) }
      if npc then
        local e = sources[main]
        count = min(count, sum)
        r[5], r[6], r[7], r[8], r[9], r[10], r[11] = npc, count, min(lead, count), match(main, ",(.*)$"), e[2], e[3], clean(e[5] or "")
      end
      recs[#recs + 1] = r
      total = total + sum
    end
  end
  sort(recs, byBase)
  return recs, total
end

local function note(file)
  if file ~= "" and not zoneIds[file] then
    zoneIds[file] = true
    zoneList[#zoneList + 1] = file
  end
end

local function zoneIndex(file)
  return file == "" and 0 or zoneIds[file]
end

local function build(name, count)
  wipe(zoneIds)
  wipe(zoneList)
  wipe(npcIds)
  wipe(npcList)
  wipe(nameList)
  for i = 1, count do
    local recs = sums[order[i]]
    for j = 1, #recs do
      local r = recs[j]
      note(r[3])
      local npc = r[5]
      if npc then
        note(r[8])
        if not npcIds[npc] then
          npcIds[npc] = r[11]
          npcList[#npcList + 1] = npc
        end
      end
    end
  end
  sort(zoneList)
  sort(npcList)
  for i = 1, #zoneList do zoneIds[zoneList[i]] = i end
  for i = 1, #npcList do
    local npc = npcList[i]
    nameList[i] = npcIds[npc]
    npcIds[npc] = i
  end
  parts[1], parts[2], parts[3] = FORMAT, name, concat(zoneList, LIST)
  parts[4], parts[5] = PerfData.encodeInts(npcList, #npcList), concat(nameList, LIST)
  for i = 1, count do
    local recs = sums[order[i]]
    local n, prev = 0, 0
    for j = 1, #recs do
      local r = recs[j]
      nums[n + 1], nums[n + 2], nums[n + 3], nums[n + 4] = r[1] - prev, r[2], zoneIndex(r[3]), r[4]
      nums[n + 5] = r[5] and npcIds[r[5]] or 0
      n = n + 5
      if r[5] then
        nums[n + 1], nums[n + 2], nums[n + 3] = r[6], r[7], zoneIndex(r[8])
        nums[n + 4], nums[n + 5] = floor(r[9] / COARSE + 0.5), floor(r[10] / COARSE + 0.5)
        n = n + 5
      end
      prev = r[1]
    end
    parts[5 + i] = order[i] .. PerfData.encodeInts(nums, n, false)
  end
  local text = concat(parts, SEP, 1, 5 + count)
  wipe(parts)
  wipe(nums)
  return text
end

local function ownText()
  local data = mine()
  if not data or not own() then return nil end
  wipe(order)
  wipe(totals)
  wipe(sums)
  for looter, families in pairs(data) do
    local recs, total = summarize(families)
    if total > 0 then
      order[#order + 1] = looter
      sums[looter], totals[looter] = recs, total
    end
  end
  local count, name = #order, store.account.affixLootName
  sort(order, byWeight)
  local text = count > 0 and build(name, count) or nil
  if text and len(text) > Share.TEXT_MAX then
    local low, high = 0, count - 1
    while low < high do
      local mid = floor((low + high + 1) / 2)
      if len(build(name, mid)) <= Share.TEXT_MAX then low = mid else high = mid - 1 end
    end
    text = low > 0 and build(name, low) or nil
  end
  wipe(order)
  wipe(totals)
  wipe(sums)
  return text
end

local function fits(ints)
  return ints == "" or (not find(ints, "[^%w%-_]") and find(ints, "[0-9A-V]$") ~= nil)
end

local function split(text, out)
  wipe(out)
  if text ~= "" then
    for item in gmatch(text .. LIST, "([^,]*),") do out[#out + 1] = item end
  end
  return out
end

local function section(body, zones, npcs, names)
  local looter, ints = sub(body, 1, ID_SIZE), sub(body, ID_SIZE + 1)
  if len(looter) ~= ID_SIZE or find(looter, "[^0-9a-f]") or not fits(ints) then return nil end
  local v = PerfData.decodeInts(ints, nil, false)
  local recs, total, i, base, size = {}, 0, 1, 0, #v
  while i <= size do
    if i + 4 > size then return nil end
    local step, sum, zone, zoneCount, npc = v[i], v[i + 1], v[i + 2], v[i + 3], v[i + 4]
    base, i = base + step, i + 5
    if step < 1 or base > BASE_MAX or sum < 1 or sum > COUNT_MAX or zone < 0 or zone > #zones or zoneCount < 0
      or zoneCount > sum or (zone == 0) ~= (zoneCount == 0) or npc < 0 or npc > #npcs then return nil end
    local r = { base, sum, zones[zone] or "", zoneCount }
    if npc > 0 then
      if i + 4 > size then return nil end
      local count, lead, at, x, y = v[i], v[i + 1], v[i + 2], v[i + 3], v[i + 4]
      i = i + 5
      if count < 1 or count > sum or lead < 0 or lead > count or at < 0 or at > #zones
        or x < 0 or x > SPAN or y < 0 or y > SPAN then return nil end
      r[5], r[6], r[7], r[8], r[9], r[10], r[11] = npcs[npc], count, lead, zones[at] or "", x * COARSE, y * COARSE, names[npc]
    end
    recs[#recs + 1] = r
    total = total + sum
  end
  return looter, { total, recs }
end

local function read(text, key)
  wipe(fields)
  for field in gmatch(text .. SEP, "([^!]*)!") do fields[#fields + 1] = field end
  if fields[1] ~= FORMAT or #fields < 5 then return nil, "the text is not in affix loot format " .. FORMAT end
  local name = fields[2]
  if name == "" or (key ~= OWN and keyFor(name) ~= key) then return nil, "the player name does not match the key" end
  local zones = split(fields[3], zoneAt)
  for i = 1, #zones do
    if not find(zones[i], "^[#%w_]+$") then return nil, "zone " .. i .. " is not a map name", name end
  end
  if not fits(fields[4]) then return nil, "the creature numbers are not encoded integers", name end
  local npcs, names = PerfData.decodeInts(fields[4]), split(fields[5], nameAt)
  if #npcs ~= #names then return nil, "the creature names do not match the creature numbers", name end
  for i = 1, #npcs do
    if npcs[i] <= (npcs[i - 1] or 0) or npcs[i] > NPC_MAX or find(names[i], "|", 1, true) or len(names[i]) > LABEL_MAX then
      return nil, "creature " .. i .. " is not valid", name
    end
  end
  local reps = {}
  for f = 6, #fields do
    local looter, rep = section(fields[f], zones, npcs, names)
    if not looter or reps[looter] then return nil, "section " .. (f - 5) .. " is malformed", name end
    reps[looter] = rep
  end
  return reps, nil, name
end

local function gather(src, id, n, x, y, lead)
  local e = src[id]
  if not e then
    e = { 0, 0, 0, 0 }
    src[id] = e
  end
  e[1] = e[1] + n
  e[2] = e[2] + n * x
  e[3] = e[3] + n * y
  e[4] = e[4] + lead
  if e[1] <= 0 then src[id] = nil end
end

local function apply(recs, key, sign)
  for i = 1, #recs do
    local r = recs[i]
    local base = r[1]
    if familyOf(base) then
      local a = agg[base]
      if not a then
        a = { total = 0, players = 0, src = {} }
        agg[base] = a
      end
      a.total = a.total + sign * r[2]
      a.players = a.players + sign
      if r[4] > 0 then gather(a.src, "0," .. r[3], sign * r[4], CENTER, CENTER, 0) end
      local npc = r[5]
      if npc then
        gather(a.src, npc .. "," .. r[8], sign * r[6], r[9], r[10], sign * r[7])
        if sign > 0 and r[11] ~= "" and (key == OWN or not labels[npc]) then labels[npc] = r[11] end
      end
      if a.players <= 0 then agg[base] = nil end
      results[base] = nil
    end
  end
  listStale = true
end

local function elect(looter)
  local witnesses, best, most = reports[looter], nil, -1
  if witnesses then
    for key, rep in pairs(witnesses) do
      if rep[1] > most or (rep[1] == most and (key == OWN or (best ~= OWN and key < best))) then best, most = key, rep[1] end
    end
    if not best then reports[looter] = nil end
  end
  local rep, old = best and witnesses[best], applied[looter]
  if rep == old then return end
  if old then apply(old[2], nil, -1) end
  if rep then apply(rep[2], best, 1) end
  applied[looter] = rep
end

local function emitChanged()
  EbonAPI:Emit("AFFIX_LOOT_CHANGED")
end

local function refuse(key, sender, reason)
  Problems.reject(ADDON, "SHARE.REFUSED", { sender = sender or key, key = key, reason = reason })
end

local function swap(key, text)
  if counted[key] == text then return end
  counted[key] = text
  wipe(changed)
  local old = parsed[key]
  if old then
    for looter in pairs(old) do
      local witnesses = reports[looter]
      if witnesses then witnesses[key] = nil end
      changed[looter] = true
    end
  end
  local reps, reason, sender
  if text and text ~= "" then
    reps, reason, sender = read(text, key)
    if not reps then refuse(key, sender, reason) end
  end
  parsed[key] = reps
  if reps then
    for looter, rep in pairs(reps) do
      local witnesses = reports[looter]
      if not witnesses then
        witnesses = {}
        reports[looter] = witnesses
      end
      witnesses[key] = rep
      changed[looter] = true
    end
  end
  for looter in pairs(changed) do elect(looter) end
  Bus.after("EbonAPI:affixloot-changed", CHANGE_DELAY, emitChanged)
end

local function update(key)
  swap(key, (Share.get(ADDON, key)))
end

local function publish()
  local key, text = own(), counted[OWN]
  if not key or not text or not parsed[OWN] then return end
  local shared, stamp = Share.get(ADDON, key)
  if shared == text then return end
  local now, last = time(), tonumber(stamp)
  Share.set(ADDON, key, (last and last >= now) and last + 1 or now, text)
end

local function flush()
  pending = false
  publish()
end

local function step()
  local done = 0
  while queued > 0 and done < BATCH do
    local key = queue[queued]
    queue[queued] = nil
    queued = queued - 1
    update(key)
    done = done + 1
  end
  if queued > 0 then
    Bus.after("EbonAPI:affixloot-step", BATCH_DELAY, step)
  else
    Bus.after("EbonAPI:affixloot-changed", NEXT, emitChanged)
  end
end

local function add(sources, src, x, y, lead, label)
  local e = sources[src]
  if not e then
    e = { 0, x, y, 0 }
    sources[src] = e
  end
  local n = e[1]
  e[1] = n + 1
  e[2] = floor((e[2] * n + x) / (n + 1) + 0.5)
  e[3] = floor((e[3] * n + y) / (n + 1) + 0.5)
  e[4] = e[4] + lead
  if label then e[5] = clean(label) end
end

local function record(looter, base)
  local data = mine()
  if not data then return end
  local families = data[looter]
  if not families then
    families = {}
    data[looter] = families
  end
  local sources = families[base]
  if not sources then
    sources = {}
    families[base] = sources
  end
  local file, x, y = place()
  local now = GetTime()
  add(sources, "0," .. file, x, y, 0)
  for npc, at in pairs(kills) do
    if now - at <= KILL_AGE then add(sources, npc .. "," .. file, x, y, npc == lastKill and 1 or 0, killNames[npc]) end
  end
  swap(OWN, ownText())
  if not pending then
    pending = true
    Bus.after("EbonAPI:affixloot-publish", PUBLISH_DELAY, flush)
  end
end

local function hold(seconds)
  local limit = GetTime() + seconds
  if limit > busyUntil then busyUntil = limit end
end

local function busy()
  if GetTime() < busyUntil then return true end
  for i = 1, #WINDOWS do
    if open[i] then return true end
  end
  return false
end

local function keyOf(link)
  local item, suffix, unique = match(link, "item:(%d+):[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:([^:]*):([^:]*)")
  return item and item .. ":" .. suffix .. ":" .. unique
end

local function rare(text)
  local code = match(text, "|c(%x+)|H")
  return code and rares[lower(code)]
end

local function scan(live)
  if not Affixes.GetFamilies() then return end
  local bagged = Affixes.GetBagged()
  wipe(fresh)
  wipe(marks)
  for i = 1, #bagged do
    local e = bagged[i]
    local key = keyOf(e.itemLink)
    if key then
      fresh[key] = (fresh[key] or 0) + 1
      marks[e.bag * SPOT + e.slot] = key
    end
  end
  for _, e in pairs(Affixes.GetEquipped()) do
    local key = keyOf(e.itemLink)
    if key then fresh[key] = (fresh[key] or 0) + 1 end
  end
  if live and primed and not busy() then
    for i = 1, #bagged do
      local e = bagged[i]
      local spot = e.bag * SPOT + e.slot
      local key = marks[spot]
      if key and spots[spot] ~= key and fresh[key] > (held[key] or 0) and rare(e.itemLink) then
        held[key] = (held[key] or 0) + 1
        local base = baseOf(e.familyId)
        if base then record(ownId, base) end
      end
    end
  end
  held, fresh = fresh, held
  spots, marks = marks, spots
  primed = true
end

local function fetch()
  if loaded or not mine() or not own() then return loaded end
  loaded = true
  Share.unpack(ADDON)
  swap(OWN, ownText())
  local names = Keys.names(ADDON)
  for i = 1, #names do
    local key = names[i]
    if sub(key, 1, #PREFIX) == PREFIX and key ~= ownKey then
      queued = queued + 1
      queue[queued] = key
    end
  end
  step()
  return true
end

local function start()
  if started or not fetch() then return end
  started = true
  scan(false)
  publish()
  ClientData.ZoneName("")
end

local function visible(name)
  local count, units = GetNumRaidMembers(), raidUnits
  if count == 0 then count, units = GetNumPartyMembers(), partyUnits end
  for i = 1, count do
    if UnitName(units[i]) == name then return UnitIsVisible(units[i]) end
  end
end

local function looterOf(msg)
  for i = 1, #patterns do
    local a, b = match(msg, patterns[i])
    if a then return find(a, "|H", 1, true) and b or a end
  end
end

local function onChat(msg)
  if not started or type(msg) ~= "string" then return end
  local item = match(msg, "|H(item:[-%d:]+)")
  if not item or not rare(msg) then return end
  local name = looterOf(msg)
  if not name or not visible(name) then return end
  local info = Affixes.GetFromLink(item)
  local base = info and baseOf(info.familyId)
  if base then record(idOf(name), base) end
end

local function npcOf(guid)
  local high = type(guid) == "string" and upper(sub(guid, 3, 5))
  if high == "F13" or high == "F15" then return tonumber(sub(guid, 7, 12), 16) end
end

local function prune(now)
  killCount = 0
  for npc, at in pairs(kills) do
    if now - at > KILL_AGE then
      kills[npc], killNames[npc] = nil, nil
    else
      killCount = killCount + 1
    end
  end
end

local function onCombat(_, event, _, _, flags, guid, name)
  if event ~= "PARTY_KILL" or not flags or band(flags, GROUP) == 0 then return end
  local npc = npcOf(guid)
  if not npc then return end
  local now = GetTime()
  if not kills[npc] then
    if killCount >= KILLS_MAX then prune(now) end
    killCount = killCount + 1
  end
  kills[npc], killNames[npc], lastKill = now, name, npc
end

local function onAffixes()
  scan(started)
end

local function anvilSent()
  hold(ANVIL_WAIT)
end

local function anvilDone()
  hold(HOLD)
end

local function where(file, x, y)
  local lfg = tonumber(match(file, "^#(%d+)$"))
  if lfg then
    local card = ClientData.Dungeon(lfg)
    local door = card and card.doors[1]
    if door then return door.file, door.x, door.y end
    return nil
  end
  if file ~= "" then return file, x, y end
end

local function sourceAt(a, count, file, npc, e)
  local r = { total = a.total, players = a.players, count = count, file = file, npc = npc, name = npc and labels[npc] }
  r.x, r.y = CENTER / SCALE, CENTER / SCALE
  if e then r.x, r.y = e[2] / e[1] / SCALE, e[3] / e[1] / SCALE end
  r.percent = min(100, floor(count * 100 / a.total + 0.5))
  r.zone, r.zx, r.zy = where(file, r.x, r.y)
  return r
end

local function compute(a)
  if not a or a.total <= 0 then return false end
  local _, file, count, best, bestCount, _, main = top(a.src)
  if best and bestCount >= CREATURE_MIN and bestCount >= CREATURE_SHARE * a.total then
    return sourceAt(a, bestCount, match(main, ",(.*)$"), best, a.src[main])
  end
  return file and sourceAt(a, count, file) or false
end

do
  local found, tied = {}, false
  local north, west, world

  local function equals(a, r)
    wipe(found)
    for src, e in pairs(a.src) do
      local npc, file = match(src, "^(%d+),(.*)$")
      npc = tonumber(npc)
      local same
      if r.npc then
        same = npc ~= 0 and creatures[npc] == r.count and e[1] == a.src[mains[npc]][1]
      else
        same = npc == 0 and e[1] == r.count
      end
      if same and file ~= "" and file ~= r.file then
        local other = found[file]
        if not other or leads[npc] > leads[other] or (leads[npc] == leads[other] and npc < other) then found[file] = npc end
      end
    end
    local rivals = { r.zone and r or nil }
    local alone = #rivals
    for file, npc in pairs(found) do
      local o = sourceAt(a, r.count, file, npc ~= 0 and npc or nil, npc ~= 0 and a.src[npc .. "," .. file])
      o.familyId = r.familyId
      if o.zone then rivals[#rivals + 1] = o end
    end
    return #rivals > alone and rivals or nil
  end

  local function resultOf(base)
    local r = results[base]
    if r == nil then
      r = compute(agg[base])
      if r then
        r.familyId = familyOf(base)
        r.rivals = equals(agg[base], r)
      end
      results[base] = r
    end
    return r
  end

  local function locate()
    local n, w, map
    if IsInInstance() then
      local lfg = ClientData.DungeonHere()
      if lfg then n, w, map = Ebonhold.WorldPoint(where("#" .. lfg)) end
    else
      local spot = Ebonhold.PlayerPosition()
      if spot then n, w, map = spot.north, spot.west, spot.serverMap end
    end
    if map then north, west, world = n, w, map end
  end

  local function nearest(rivals)
    local best, least = rivals[1], nil
    for i = 1, #rivals do
      local r = rivals[i]
      local n, w, map = Ebonhold.WorldPoint(r.zone, r.zx, r.zy)
      if map and map == world then
        local gap = (n - north) ^ 2 + (w - west) ^ 2
        if not least or gap < least then best, least = r, gap end
      end
    end
    return best
  end

  function AffixLoot.Best(familyId)
    fetch()
    local base = baseOf(familyId)
    local r = base and resultOf(base) or nil
    if not (r and r.rivals) then return r end
    locate()
    return nearest(r.rivals)
  end

  function AffixLoot.All()
    fetch()
    if listStale or tied then
      wipe(list)
      tied = false
      for base in pairs(agg) do
        local r = resultOf(base)
        if r and r.rivals then
          if not tied then locate() end
          tied, r = true, nearest(r.rivals)
        end
        if r and r.zone then list[#list + 1] = r end
      end
      listStale = false
    end
    return list
  end
end

function AffixLoot.ZoneName(file)
  if type(file) ~= "string" or file == "" then return nil end
  local lfg = tonumber(match(file, "^#(%d+)$"))
  if lfg then
    local card = ClientData.Dungeon(lfg)
    return card and card.name or nil
  end
  return ClientData.ZoneName(file) or ClientData.ZoneName(match(file, "^(.-)%d+$")) or file
end

function AffixLoot.Point(r, shown, continent)
  if r.zone == shown then return r.zx, r.zy end
  if not continent then return nil end
  local north, west, world = Ebonhold.WorldPoint(r.zone, r.zx, r.zy)
  local all = world and Ebonhold.Service("WorldMapBounds")
  local outer = all and all[shown]
  if not outer or world ~= outer[5] then return nil end
  local x = (west - outer[1]) / (outer[2] - outer[1])
  local y = (north - outer[3]) / (outer[4] - outer[3])
  if x < 0 or x > 1 or y < 0 or y > 1 then return nil end
  return x, y
end

do
  local EchoCatalog, max = EbonAPI.EchoCatalog, math.max
  local TOMES, TOME_KEY, TOME_TEXT, BOSS_CHANCE = "EbonTomeHunter", "^T(%d+)$", "T%d", 5
  local JOURNAL, LFG_OF_MAP = { "raids", "dungeons" }, { [531] = 161, [534] = 195 }
  local echoes, tomes, tomeList, tomeQueue, tomeStale, venues, bosses = nil, {}, {}, {}, false, {}, {}

  local function chanceOf(drop)
    if type(drop) ~= "table" then return type(drop) == "string" and 100 or drop or 0 end
    local best = 0
    for i = 1, #drop do best = max(best, chanceOf(drop[i])) end
    return best
  end

  local function readJournal()
    local data = Ebonhold.Service("JournalData")
    for i = 1, #JOURNAL do
      local instances = data and data[JOURNAL[i]] or {}
      for j = 1, #instances do
        local instance = instances[j]
        local lfg = LFG_OF_MAP[instance.map] or ClientData.DungeonNamed(instance.name)
        local venue = { file = lfg and "#" .. lfg or instance.file, name = Ebonhold.Text(instance.name) }
        venues[instance.file], venues[venue.file] = venue, venue
        for k = 1, #instance.bosses do
          local boss = instance.bosses[k]
          for l = 1, #(boss.loot or {}) do
            local drop = boss.loot[l]
            local chance = echoes[drop[1]] and chanceOf(drop[2]) or 0
            if chance >= BOSS_CHANCE then
              local known = bosses[drop[1]] or {}
              bosses[drop[1]] = known
              known[#known + 1] = { name = boss.name, file = venue.file, chance = chance }
            end
          end
        end
      end
    end
  end

  local function credit(a, npc, file, n, x, y, lead, label, spoken)
    gather(a.src, npc .. "," .. file, n, x, y, lead)
    local names = a.names[npc] or {}
    a.names[npc] = names
    label = clean(label)
    local known = names[label] or { 0, spoken }
    names[label] = known
    known[1] = known[1] + n
  end

  local function tally(item)
    local a = { total = 0, src = {}, names = {}, spots = {} }
    for row in gmatch((Share.get(TOMES, format(TOME_TEXT, item)) or "") .. ";", "([^;]*);") do
      wipe(fields)
      for field in gmatch(row .. "^", "([^%^]*)%^") do fields[#fields + 1] = field end
      local x, y, n = tonumber(fields[3]), tonumber(fields[4]), tonumber(fields[10])
      if x and y and n and x >= 0 and x <= SCALE and y >= 0 and y <= SCALE and n >= 1 then
        local file, npc, spoken = gsub(fields[2], "[^%w_]", ""), tonumber(fields[5]), fields[7]
        local venue = venues[file]
        if venue then file, x, y = venue.file, CENTER, CENTER end
        n = min(floor(n), COUNT_MAX)
        a.total = a.total + n
        gather(a.src, "0," .. file, n, CENTER, CENTER, 0)
        local spot = a.spots[file]
        if not spot or n > spot[1] then a.spots[file] = { n, x / SCALE, y / SCALE } end
        if npc then
          credit(a, npc, file, n, x, y, n, fields[6], spoken)
        else
          for id, label in gmatch(fields[11] or "", "(%d+):([^,]*)") do
            credit(a, tonumber(id), file, n, x, y, 0, label, spoken)
          end
        end
      end
    end
    return a
  end

  local function bossOf(item, src)
    local known = bosses[item]
    local best, most
    for i = 1, known and #known or 0 do
      local boss = known[i]
      local seen = src["0," .. boss.file]
      local n = seen and seen[1] or 0
      if not best or boss.chance > best.chance or (boss.chance == best.chance and n > most) then best, most = boss, n end
    end
    return best
  end

  local function readTome(item)
    local a = tally(item)
    local boss = bossOf(item, a.src)
    local r
    if boss then
      r = { total = a.total, boss = Ebonhold.Text(boss.name), file = boss.file }
      r.zone, r.zx, r.zy = where(boss.file, CENTER / SCALE, CENTER / SCALE)
    else
      r = compute(a)
      local spot = r and not r.npc and a.spots[r.file]
      if spot then r.zone, r.zx, r.zy = where(r.file, spot[2], spot[3]) end
      if r then r.names = r.npc and a.names[r.npc] end
    end
    if r then r.tome, r.echo = item, echoes[item] end
    tomes[item], tomeStale = r or nil, true
    return r
  end

  local function stepTomes()
    for _ = 1, min(BATCH, #tomeQueue) do
      readTome(tomeQueue[#tomeQueue])
      tomeQueue[#tomeQueue] = nil
    end
    if #tomeQueue > 0 then
      Bus.after("EbonAPI:affixloot-tomes", BATCH_DELAY, stepTomes)
    else
      Bus.after("EbonAPI:affixloot-changed", NEXT, emitChanged)
    end
  end

  local function fetchTomes()
    local database = not echoes and DB.isAttached() and EchoCatalog.Database()
    if not database then return end
    local mask = EchoCatalog.ClassBit(select(2, UnitClass("player"))) or 0
    echoes = {}
    for echo, entry in pairs(database) do
      local item = entry.isTome and entry.requiredSpell
      if item and not entry.disabled and band(entry.classMask or 0, mask) ~= 0 then
        if not echoes[item] then tomeQueue[#tomeQueue + 1] = item end
        echoes[item] = min(echoes[item] or echo, echo)
      end
    end
    readJournal()
    stepTomes()
  end

  function AffixLoot.Tomes()
    fetchTomes()
    if tomeStale and #tomeQueue == 0 then
      wipe(tomeList)
      for _, r in pairs(tomes) do
        if r.zone then tomeList[#tomeList + 1] = r end
      end
      tomeStale = false
    end
    return tomeList
  end

  function AffixLoot.Tome(spellId)
    fetchTomes()
    local entry = EchoCatalog.Entry(spellId)
    local item = entry and entry.isTome and entry.requiredSpell
    if not item or not echoes or not echoes[item] then return nil end
    local r = tomes[item] or readTome(item)
    return r and r.zone and r or nil
  end

  function AffixLoot.TomeSource(r)
    local venue, zone = venues[r.file], AffixLoot.ZoneName(r.file)
    local place = venue and venue.name or zone
    if r.boss then return r.boss, place end
    local entry, sources, groups = EchoCatalog.Entry(r.echo), Ebonhold.PerkDropSources(), Ebonhold.PerkDropSourceByGroup()
    local hint = sources and sources[r.echo] or (groups and entry and groups[entry.groupId])
    local name, most, native
    for label, known in pairs(r.names or {}) do
      local own = (place and sub(known[2], 1, #place) == place or zone and sub(known[2], 1, #zone) == zone) or false
      if not name or (own and not native) or (own == native and (known[1] > most or (known[1] == most and label < name))) then
        name, most, native = label, known[1], own
      end
    end
    return name and Ebonhold.Text(name), place, hint
  end

  local function onReceived(_, addon, key)
    if addon == TOMES then
      local item = echoes and tonumber(match(key, TOME_KEY))
      if not item or not echoes[item] then return end
      local old = tomes[item]
      local file, npc = old and old.file, old and old.npc
      local r = readTome(item)
      if (r and r.file or nil) ~= file or (r and r.npc or nil) ~= npc then
        Bus.after("EbonAPI:affixloot-changed", CHANGE_DELAY, emitChanged)
      end
      return
    end
    if addon ~= ADDON or not loaded or sub(key, 1, #PREFIX) ~= PREFIX or key == ownKey then return end
    update(key)
  end

  EbonAPI:On("SHARE_RECEIVED", onReceived)
end

local function onEnteringWorld()
  wipe(open)
  Bus.after("EbonAPI:affixloot-start", START_DELAY, start)
end

Bus.on("PLAYER_ENTERING_WORLD", onEnteringWorld, OWNER)
Bus.on("CHAT_MSG_LOOT", onChat, OWNER)
Bus.on("COMBAT_LOG_EVENT_UNFILTERED", onCombat, OWNER)
for i = 1, #WINDOWS do
  Bus.on(WINDOWS[i][1], function() open[i] = true end, OWNER)
  Bus.on(WINDOWS[i][2], function() open[i] = false hold(HOLD) end, OWNER)
end
for i = 1, #ANVIL_SENT do Bridge.onClient(CS[ANVIL_SENT[i]], anvilSent) end
for i = 1, #ANVIL_DONE do Bridge.on(SS[ANVIL_DONE[i]], anvilDone) end
EbonAPI:On("AFFIXES_CHANGED", onAffixes)
