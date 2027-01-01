EbonAPI = EbonAPI or {}
EbonAPI.QuestSpots = {}

local QuestSpots = EbonAPI.QuestSpots
local Bus, DB, Share, Decoders, SS = EbonAPI.Bus, EbonAPI.DB, EbonAPI.Share, EbonAPI.Decoders, EbonAPI.SS
local PerfData, Problems, Ebonhold, ClientData = EbonAPI.PerfData, EbonAPI.Problems, EbonAPI.Ebonhold, EbonAPI.ClientData
local Data = EbonAPI.QuestTargetData

local type, pairs, tonumber, wipe = type, pairs, tonumber, wipe
local find, match, gmatch, gsub, sub, len, lower = string.find, string.match, string.gmatch, string.gsub, string.sub, string.len, string.lower
local floor, sqrt, max, random = math.floor, math.sqrt, math.max, math.random
local remove, band = table.remove, bit.band

local ADDON, OWNER, PREFIX, FORMAT = "EbonAPI", "EbonAPI.QuestSpots", "p_", "1"
local KINDS = { m = "monster", o = "object", i = "item" }
local FRAME, PLACE, ENTRY = 5, 3, 5
local OUTDOOR_SCALE, OVERVIEW = 10, 1
local NEAR, OTHER_FLOOR, REACH, STEP = 50, 1000, 600, 10
local ENTRIES_MAX, WITNESS_MAX = 200, 16777215
local MINE, GROUP = 1, 7
local ENTER_DELAY, CHANGE_DELAY, PUBLISH_DELAY, TRAIL_DELAY = 1, 0.3, 900, 1
local DEATHS = { UNIT_DIED = true, PARTY_KILL = true }
local RESET = type(INSTANCE_RESET_SUCCESS) == "string" and gsub(gsub(INSTANCE_RESET_SUCCESS, "[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0"), "%%%d?%%?%$?s", ".+")
local NONE = {}

local targets, cards, contacts, trail, fallen = {}, {}, {}, {}, {}
local store, here, pending, started, tracked

local function saved()
  store = store or DB.store(ADDON, {
    account = { questSpots = { maps = {} } },
    character = { questRun = { dead = {}, bosses = 0 } },
  })

  return store.account.questSpots, store.char.questRun
end

local function targetsOf(id)
  local list = targets[id]

  if list ~= nil then return list end

  local text, name, stop = Data.quests, tostring(id), 0

  list = false

  repeat
    local from, to = find(text, name, stop + 1, true)

    stop = to

    if from and find(sub(text, from - 1, from - 1), "[!/]") and find(sub(text, to + 1, to + 1), "[/:]") then
      list = {}

      for goal in gmatch(match(text, "^[%d/]*:([^!]*)", from) .. ";", "([^;]*);") do
        local npcs = {}

        for npc in gmatch(goal, "%d+") do npcs[#npcs + 1] = tonumber(npc) end

        list[#list + 1] = { kind = KINDS[sub(goal, 1, 1)], npcs = npcs }
      end
    end
  until list or not stop

  targets[id] = list

  return list
end

local function goalOf(list, kind, rank, total)
  if #list == 1 and total == 1 then return list[1].npcs end

  for i = 1, #list do
    if list[i].kind == kind then
      rank = rank - 1

      if rank == 0 then return list[i].npcs end
    end
  end
end

function QuestSpots.Goals(index, id)
  local list, ranks, goals = targetsOf(id) or NONE, {}, {}
  local total = GetNumQuestLeaderBoards(index)

  for i = 1, total do
    local text, kind, finished = GetQuestLogLeaderBoard(i, index)

    ranks[kind] = (ranks[kind] or 0) + 1
    goals[i] = { text = text, finished = finished, npcs = goalOf(list, kind, ranks[kind], total) or NONE }
  end

  return goals
end

local function cardOf(key)
  local card = cards[key]

  if card == nil then
    local text = Data.maps[key]

    card = text and { key = key, text = text, overview = Data.overview[key], floors = {}, base = {}, npcs = {} } or false
    cards[key] = card

    if card and type(key) == "string" then
      local v = PerfData.decodeInts(match(text, "^[^!]*"), nil, false)

      for i = 1, #v, FRAME do card.floors[v[i]] = { v[i + 1], v[i + 2], v[i + 3], v[i + 4] } end
    end
  end

  return card
end

local function inside(card, level, north, west)
  local frame = card.floors[level]

  if not frame then return nil end

  local x, y = (west - frame[1]) / (frame[2] - frame[1]), (north - frame[3]) / (frame[4] - frame[3])

  if x >= 0 and x <= 1 and y >= 0 and y <= 1 then return x, y end
end

local function gapTo(place, north, west)
  return sqrt((place.north - north) ^ 2 + (place.west - west) ^ 2)
end

local function newPlace(card, npc, level, north, west)
  return { floor = level, other = card.overview and OVERVIEW, north = north, west = west, key = npc .. ":" .. level .. ":" .. floor(north) .. ":" .. floor(west) }
end

local function bossPlace(card, npc, encounter, level)
  local journal = Ebonhold.Service("Journal")

  for _, instance in pairs(journal and journal.INSTANCES or NONE) do
    if instance.file == card.key then
      for _, boss in pairs(instance.bosses) do
        local pin = boss.enc == encounter and boss.pin
        local frame = pin and card.floors[pin[1]]

        if frame then
          return newPlace(card, npc, level or pin[1], frame[3] + pin[3] * (frame[4] - frame[3]), frame[1] + pin[2] * (frame[2] - frame[1]))
        end
      end
    end
  end
end

local function isBoss(card, npc)
  return find(Data.bosses[card.key] or "", ":" .. npc .. "!", 1, true) ~= nil
end

local function basePlaces(card, npc)
  local list = card.base[npc]

  if list then return list end

  list = {}
  card.base[npc] = list

  local _, stop = find(card.text, "!" .. npc .. ":", 1, true)
  local body = stop and match(card.text, "^[^!]*", stop + 1)

  if not body then return list end

  local encounter, on = match(body, "^@(%d+)/?(%d*)")

  if encounter then
    list[1] = bossPlace(card, npc, tonumber(encounter), tonumber(on))

    return list
  end

  local scale = type(card.key) == "number" and OUTDOOR_SCALE or 1
  local v = PerfData.decodeInts(body, nil, false)
  local level, north, west = 0, 0, 0

  for i = 1, #v, PLACE do
    level, north, west = level + v[i], north + v[i + 1], west + v[i + 2]
    list[#list + 1] = newPlace(card, npc, level, north * scale, west * scale)
  end

  return list
end

local function shownOn(place, level)
  return level == place.floor or level == place.other
end

local function closest(list, level, north, west, taken)
  local best, least

  for i = 1, #list do
    local place = list[i]
    local gap = gapTo(place, north, west) + (level and not shownOn(place, level) and OTHER_FLOOR or 0)

    if (not least or gap < least) and not (taken and taken[place.key]) then best, least = i, gap end
  end

  return best, least
end

local function news(card, npc, level, north, west)
  local _, gap = closest(basePlaces(card, npc), level, north, west)

  return gap ~= nil and gap > NEAR and inside(card, level, north, west) ~= nil
end

local function read(text, file)
  local entries, card = {}, cardOf(file)

  if not card then return entries, "the map is unknown" end
  if not text or text == "" then return entries end
  if sub(text, 1, 1) ~= FORMAT or find(text, "[^%w%-_]") then return entries, "the text is not in quest spot format " .. FORMAT end

  local v = PerfData.decodeInts(sub(text, 2), nil, false)

  if #v % ENTRY ~= 0 or #v > ENTRIES_MAX * ENTRY then return entries, "the text does not hold whole entries" end

  for i = 1, #v, ENTRY do
    local npc, level, north, west, who = v[i], v[i + 1], v[i + 2], v[i + 3], v[i + 4]

    if who < 0 or who > WITNESS_MAX or not basePlaces(card, npc)[1] or not inside(card, level, north, west) then
      return {}, "entry " .. floor(i / ENTRY) + 1 .. " is not valid"
    end

    if news(card, npc, level, north, west) then entries[#entries + 1] = { npc, level, north, west, who } end
  end

  return entries
end

local function write(entries)
  local v = {}

  for i = 1, #entries do
    for part = 1, ENTRY do v[#v + 1] = entries[i][part] end
  end

  return FORMAT .. PerfData.encodeInts(v, #v, false)
end

local function correct(card, list, entries, npc, moved)
  local boss = isBoss(card, npc)

  for i = 1, #entries do
    local e = entries[i]

    if e[1] == npc and not (boss and next(moved)) and (e[5] or 0) == 0 and news(card, npc, e[2], e[3], e[4]) then
      local _, gap = closest(list, e[2], e[3], e[4])

      if gap > NEAR then
        local place = newPlace(card, npc, e[2], e[3], e[4])

        moved[place.key] = true
        list[closest(list, e[2], e[3], e[4], moved) or #list + 1] = place
      end
    end
  end
end

local function placesOf(card, npc)
  local list = card.npcs[npc]

  if not list then
    local base, moved = basePlaces(card, npc), {}

    list = {}
    card.npcs[npc] = list

    for i = 1, #base do list[i] = base[i] end

    if list[1] and type(card.key) == "string" then
      correct(card, list, (saved()).maps[card.key] or NONE, npc, moved)
      correct(card, list, (read(Share.get(ADDON, PREFIX .. card.key), card.key)), npc, moved)
    end
  end

  return list
end

local function changed()
  Bus.after("EbonAPI:questspots-changed", CHANGE_DELAY, function() EbonAPI:Emit("QUEST_SPOTS_CHANGED") end)
end

function QuestSpots.Floor()
  local level, terrain = GetCurrentMapDungeonLevel() or 0, DungeonUsesTerrainMap()

  return max(terrain and terrain ~= 0 and level - 1 or level, 0)
end

function QuestSpots.Has(file, npcs)
  local card = cardOf(file)

  for i = 1, card and #npcs or 0 do
    if placesOf(card, npcs[i])[1] then return true end
  end

  return false
end

function QuestSpots.Alive(file, npcs)
  local card, _, run = cardOf(file), saved()
  local dead, alive = run.file == file and run.dead or NONE, {}

  for i = 1, #npcs do
    local list = placesOf(card, npcs[i])

    for j = 1, #list do
      if not dead[list[j].key] then alive[#alive + 1] = list[j] end
    end
  end

  return alive
end

function QuestSpots.Bosses(file)
  local text, list = tracked and IsInInstance() and Data.bosses[file], {}

  for i = 1, text and #tracked.bosses or 0 do
    local boss = tracked.bosses[i]
    local _, stop = find(text, "!" .. lower(match(boss.name, "^%s*(.-)%s*$")) .. ":", 1, true)

    if stop and not boss.dead then
      local npc = match(text, "^%d+", stop + 1)

      list[#list + 1] = { npc = npc, name = boss.name, places = placesOf(cardOf(file), tonumber(npc)) }
    end
  end

  return list, tracked and tracked.name
end

function QuestSpots.Point(file, place, level)
  if shownOn(place, level) then return inside(cardOf(file), level, place.north, place.west) end
end

function QuestSpots.Nearest(id, world, north, west, aimNorth, aimWest)
  local card, index = cardOf(world), nil

  for i = 1, card and targetsOf(id) and GetNumQuestLogEntries() or 0 do
    if select(9, GetQuestLogTitle(i)) == id then index = i end
  end

  if not index then return nil end

  local goals, gap, best, least = QuestSpots.Goals(index, id), nil, nil, nil

  for i = 1, #goals do
    for j = 1, goals[i].finished and 0 or #goals[i].npcs do
      local list = placesOf(card, goals[i].npcs[j])

      for k = 1, #list do
        local place = list[k]
        local far = gapTo(place, north, west)

        if not gap or far < gap then gap = far end
        if gapTo(place, aimNorth, aimWest) <= REACH and (not least or far < least) then best, least = place, far end
      end
    end
  end

  if best then return gap, best.north, best.west end
end

local function publish()
  local mine = saved()

  pending = false

  for file, list in pairs(mine.maps) do
    local key = PREFIX .. file
    local text, stamp = Share.get(ADDON, key)
    local entries, card, fresh = read(text, file), cardOf(file), false

    for i = 1, card and #list or 0 do
      local own, twin = list[i], nil

      for j = 1, #entries do
        local e = entries[j]

        if e[1] == own[1] and e[2] == own[2] and sqrt((e[3] - own[3]) ^ 2 + (e[4] - own[4]) ^ 2) <= NEAR then twin = e end
      end

      if twin and twin[5] ~= 0 and twin[5] ~= mine.id then
        twin[5], fresh = 0, true
      elseif not twin and #entries < ENTRIES_MAX and news(card, own[1], own[2], own[3], own[4]) then
        entries[#entries + 1], fresh = { own[1], own[2], own[3], own[4], mine.id }, true
      end
    end

    if fresh then Share.set(ADDON, key, Share.nextState(stamp), write(entries)) end
  end
end

local function publishLater()
  if pending then return end

  pending = true
  Bus.after("EbonAPI:questspots-publish", PUBLISH_DELAY + random(PUBLISH_DELAY), publish)
end

local function learn(npc, at)
  local mine = saved()
  local list = mine.maps[here.key] or {}

  if #list >= ENTRIES_MAX then return end

  mine.id = mine.id or random(WITNESS_MAX)
  mine.maps[here.key] = list
  list[#list + 1] = { npc, at.floor, floor(at.north + 0.5), floor(at.west + 0.5) }
  here.npcs[npc] = nil
  publishLater()
end

local function unlearn(npc)
  local list = (saved()).maps[here.key]

  for i = list and #list or 0, 1, -1 do
    if list[i][1] == npc then remove(list, i) end
  end

  here.npcs[npc] = nil
end

local function spot(at)
  local north, west = Ebonhold.PlayerSpot()

  if not north then return nil end

  at.north, at.west, at.floor = north, west, nil

  if not WorldMapFrame:IsShown() then
    SetMapToCurrentZone()
    at.floor = QuestSpots.Floor()
  end

  return at
end

local function follow()
  local north, west = Ebonhold.PlayerSpot()
  local last = trail[#trail]

  if north and not (last and gapTo(last, north, west) < STEP) then trail[#trail + 1] = { north = north, west = west } end
end

local function reached(place)
  for i = 1, #trail do
    if gapTo(place, trail[i].north, trail[i].west) <= NEAR then return true end
  end

  return false
end

local function fall(at, guid)
  if at.boss then at.mine = at.mine and not UnitIsDeadOrGhost("player") and spot(at) end

  local list, free, _, run = placesOf(here, at.npc), {}, saved()
  local _, gap = closest(list, at.floor, at.north, at.west)

  if gap > NEAR and at.mine and at.floor then
    if at.boss then unlearn(at.npc) end
    if news(here, at.npc, at.floor, at.north, at.west) then learn(at.npc, at) end

    list = placesOf(here, at.npc)
  end

  for i = 1, #list do
    if not run.dead[list[i].key] and (at.boss or reached(list[i])) then free[#free + 1] = list[i] end
  end

  local best = closest(free, at.floor, at.north, at.west)

  if best then run.dead[free[best].key] = guid end

  fallen[guid] = true

  changed()
end

local function forget()
  local _, run = saved()

  wipe(run.dead)
  run.bosses = 0
  changed()
end

local function diedBefore(guid)
  local _, run = saved()

  for _, dead in pairs(run.dead) do
    if dead == guid then return not fallen[guid] end
  end

  return false
end

local function touch(guid, flags)
  local at, mine = contacts[guid], band(flags, MINE) ~= 0

  if at and at.boss then at.mine = at.mine or mine end
  if at ~= nil then return end
  if diedBefore(guid) then forget() end

  follow()

  local npc = ClientData.CreatureOf(guid)

  contacts[guid] = npc and placesOf(here, npc)[1] and spot({ npc = npc, boss = isBoss(here, npc), mine = mine }) or false
end

local function onCombat(_, event, source, _, flags, guid, _, other)
  if flags and band(flags, GROUP) ~= 0 then
    touch(guid, flags)
  elseif other and band(other, GROUP) ~= 0 then
    touch(source, other)
  end

  local at = DEATHS[event] and contacts[guid]

  if at then
    contacts[guid] = false
    fall(at, guid)
  end
end

local function rest()
  Bus.untick("EbonAPI:questspots-trail")
  wipe(contacts)
  wipe(trail)
end

local function enter()
  local file

  here = nil
  rest()
  wipe(fallen)

  if IsInInstance() then
    if WorldMapFrame:IsShown() then return Bus.after("EbonAPI:questspots-enter", ENTER_DELAY, enter) end

    SetMapToCurrentZone()
    file = GetMapInfo()
    here = file and cardOf(file) or nil
  end

  Bus[here and "on" or "off"]("COMBAT_LOG_EVENT_UNFILTERED", onCombat, OWNER)

  if not here then return end

  local _, run = saved()
  local mode = GetInstanceDifficulty()

  if run.file ~= file or run.mode ~= mode then
    run.file, run.mode = file, mode
    forget()
  end
end

local function onTracker(tracker)
  tracked = not tracker.hidden and tracker or nil
  changed()

  if not tracked then return end

  local _, run = saved()
  local dead = 0

  for i = 1, #tracker.bosses do
    if tracker.bosses[i].dead then dead = dead + 1 end
  end

  if dead < run.bosses then forget() end

  run.bosses = dead
end

local function onReceived(_, addon, key, _, sender)
  if addon ~= ADDON or sub(key, 1, len(PREFIX)) ~= PREFIX then return end

  local file = sub(key, len(PREFIX) + 1)
  local _, reason = read((Share.get(ADDON, key)), file)

  if reason then Problems.reject(ADDON, "SHARE.REFUSED", { sender = sender, key = key, reason = reason }) end
  if cards[file] then cards[file].npcs = {} end
  if (saved()).maps[file] then publishLater() end

  changed()
end

function QuestSpots.Start()
  if started then return end

  started = true
  Bus.on("PLAYER_ENTERING_WORLD", function() Bus.after("EbonAPI:questspots-enter", ENTER_DELAY, enter) end, OWNER)
  Bus.on("PLAYER_REGEN_DISABLED", function()
    if here then Bus.tick("EbonAPI:questspots-trail", TRAIL_DELAY, follow, OWNER) end
  end, OWNER)
  Bus.on("PLAYER_REGEN_ENABLED", rest, OWNER)
  Bus.on("CHAT_MSG_SYSTEM", function(text)
    if RESET and find(text, RESET) then forget() end
  end, OWNER)
  Decoders.subscribe(SS.SEND_INSTANCE_TRACKER, onTracker)
  EbonAPI:On("SHARE_RECEIVED", onReceived)
  Bus.after("EbonAPI:questspots-enter", ENTER_DELAY, enter)

  if next((saved()).maps) then publishLater() end
end
