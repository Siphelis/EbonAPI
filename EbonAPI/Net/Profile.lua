EbonAPI = EbonAPI or {}
EbonAPI.Profile = {}

local Profile = EbonAPI.Profile
local Hash = EbonAPI.Hash
local Bus = EbonAPI.Bus
local DB = EbonAPI.DB
local Bridge = EbonAPI.Bridge
local Channel = EbonAPI.Channel
local State = EbonAPI.State
local Session = EbonAPI.Session
local CS = EbonAPI.CS
local Handle = EbonAPI.Handle

local type, tonumber, pairs, ipairs, next, error = type, tonumber, pairs, ipairs, next, error
local match, gmatch, gsub, find, byte, char, sub, len, concat, sort, format = string.match, string.gmatch, string.gsub, string.find, string.byte, string.char, string.sub, string.len, table.concat, table.sort, string.format
local floor = math.floor

local LETTER = "EbonAPI"
local ECHO_BASE = 200000
local ID_LETTERS = 4
local BUILD_LETTERS = ID_LETTERS + 1
local ECHO_SPAN = 64 ^ ID_LETTERS
local STACK_MAX = 63
local CLASS_MAX = 10
local SLOT_MAX = 20
local BUILD_ECHOES_MAX = 150
local BUILD_STACKS = 85
local BUILD_LOCKED = 6
local BAN_LISTS_MAX = 20
local LIST_ECHOES_MAX = 150
local BANS_LETTERS_MAX = 3600
local REQUEST_DELAY = 10
local REQUEST_INTERVAL = 30
local RETIRED_RANGES = {
  0, 0, 2, 3, 37, 40, 429, 429, 438, 439, 446, 451, 453, 454, 468, 471, 480, 480, 492, 492, 494, 495,
  509, 512, 521, 521, 541, 582, 675, 675, 677, 681, 763, 765, 767, 769, 1298, 1298,
}

Profile.ECHO_BASE = ECHO_BASE
Profile.REQUEST_DELAY = REQUEST_DELAY
Profile.BUILD_STACKS = BUILD_STACKS
Profile.BUILD_LOCKED = BUILD_LOCKED
Profile.ERA = 2

local ALPHABET = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
local SPANS = { 64, 64 ^ 2, 64 ^ 3, 64 ^ 4, 64 ^ 5 }
local codes = {}
local decode = {}

for i = 0, 63 do
  local code = byte(ALPHABET, i + 1)

  codes[i] = code
  decode[code] = i
end

local retired = {}

for i = 1, #RETIRED_RANGES, 2 do
  for id = RETIRED_RANGES[i], RETIRED_RANGES[i + 1] do
    retired[id] = true
  end
end

local function digits(value, count)
  local span = SPANS[count]

  if not span or type(value) ~= "number" or value < 0 or value >= span or value ~= floor(value) then return nil end

  local e = value % 64
  value = (value - e) / 64
  local d = value % 64
  value = (value - d) / 64
  local c = value % 64
  value = (value - c) / 64
  local b = value % 64

  return sub(char(codes[(value - b) / 64], codes[b], codes[c], codes[d], codes[e]), 6 - count)
end

local function readDigits(text, at, count)
  local a, b, c, d, e = byte(text, at, at + count - 1)

  a, b, c, d, e = decode[a], decode[b], decode[c], decode[d], decode[e]

  if not a then return nil end
  if count == 1 then return a end
  if not b then return nil end

  a = a * 64 + b

  if count == 2 then return a end
  if not c then return nil end

  a = a * 64 + c

  if count == 3 then return a end
  if not d then return nil end

  a = a * 64 + d

  if count == 4 then return a end
  if count ~= 5 or not e then return nil end

  return a * 64 + e
end

Profile.Digits = digits
Profile.ReadDigits = readDigits

local CLASS_TOKENS = {
  "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST",
  "DEATHKNIGHT", "SHAMAN", "MAGE", "WARLOCK", "DRUID",
}

local CLASS_INDEX = {}

for i, token in ipairs(CLASS_TOKENS) do
  CLASS_INDEX[token] = i
end

Profile.sent = { P = 0, E = 0, Y = 0 }
Profile.received = 0
Profile.rejected = 0

local sent = Profile.sent

local store = nil
local enabled = false
local pendingBuilds = false
local pendingBans = false
local bansText, bansHash = nil, nil
local inflight = {}
local packed = {}
local chars = {}
local lockedIds = {}

function Profile.ClassIndex(token)
  return CLASS_INDEX[token]
end

function Profile.ClassToken(index)
  return CLASS_TOKENS[index]
end

function Profile.PlayerClass()
  if not UnitClass then return nil end

  local _, token = UnitClass("player")

  return CLASS_INDEX[token]
end

function Profile.Signature(text)
  return Hash.digest(text)
end

function Profile.EncodeEchoes(raw)
  local count = 0

  if type(raw) == "string" then
    for id, stacks in gmatch(raw, "(%d+)%.(%d+)") do
      id = tonumber(id) - ECHO_BASE
      stacks = tonumber(stacks)

      if id >= 0 and id < ECHO_SPAN and count < BUILD_ECHOES_MAX then
        if stacks > STACK_MAX then
          stacks = STACK_MAX
        end

        count = count + 1
        packed[count] = id * 64 + stacks
      end
    end
  end

  for i = #packed, count + 1, -1 do
    packed[i] = nil
  end

  sort(packed)

  for i = 1, count do
    chars[i] = digits(packed[i], BUILD_LETTERS)
  end

  return concat(chars, "", 1, count), count
end

local function readBuild(text, ids, stacks)
  if type(text) ~= "string" or len(text) % BUILD_LETTERS ~= 0 then return nil end

  local count, total, old = 0, 0, false

  for i = 1, len(text), BUILD_LETTERS do
    local value = readDigits(text, i, BUILD_LETTERS)

    if not value then return nil end

    local id = floor(value / 64)

    count = count + 1
    total = total + value % 64
    old = old or retired[id] == true

    if ids then
      ids[count] = ECHO_BASE + id
      stacks[count] = value % 64
    end
  end

  return count, total, old
end

function Profile.DecodeBuild(text)
  local ids, stacks = {}, {}
  local count = readBuild(text, ids, stacks)

  if not count then return nil end

  return ids, stacks, count
end

function Profile.IsBuild(text)
  return readBuild(text) ~= nil
end

function Profile.IsRetired(text)
  local _, _, old = readBuild(text)

  return old == true
end

local function encodeIds(list, limit)
  local values = {}
  local count = 0

  for i = 1, #list do
    local id = tonumber(list[i])

    if id then
      id = id - ECHO_BASE

      if id >= 0 and id < ECHO_SPAN and id == floor(id) and count < limit then
        count = count + 1
        values[count] = id
      end
    end
  end

  sort(values)

  for i = 1, count do
    values[i] = digits(values[i], ID_LETTERS)
  end

  return concat(values, "", 1, count), count
end

local function readIds(text, ids)
  if len(text) % ID_LETTERS ~= 0 then return nil end

  local count = 0

  for i = 1, len(text), ID_LETTERS do
    local id = readDigits(text, i, ID_LETTERS)

    if not id then return nil end

    count = count + 1

    if ids then
      ids[count] = ECHO_BASE + id
    end
  end

  return count
end

local function decodeIds(text)
  local ids = {}
  local count = readIds(text, ids)

  if not count then return nil end

  return ids, count
end

function Profile.EncodeLocked(ids)
  return encodeIds(ids, BUILD_ECHOES_MAX)
end

function Profile.DecodeLocked(text)
  if type(text) ~= "string" then return nil end

  return decodeIds(text)
end

function Profile.IsLocked(text)
  return type(text) == "string" and readIds(text) ~= nil
end

function Profile.IsComplete(text, locked)
  if type(locked) ~= "string" or readIds(locked) ~= BUILD_LOCKED then return false end

  local _, total, old = readBuild(text)

  return total == BUILD_STACKS and not old
end

function Profile.EncodeBans(lists)
  local texts = {}
  local size = 0

  for _, list in ipairs(lists) do
    local text, count = encodeIds(list, LIST_ECHOES_MAX)
    local cost = len(text) + (#texts > 0 and 1 or 0)

    if count > 0 and #texts < BAN_LISTS_MAX and size + cost <= BANS_LETTERS_MAX then
      texts[#texts + 1] = text
      size = size + cost
    end
  end

  sort(texts)

  return concat(texts, ";"), #texts
end

function Profile.DecodeBans(text)
  if type(text) ~= "string" then return nil end

  local lists = {}

  if text == "" then return lists end

  for chunk in gmatch(text, "[^;]+") do
    local ids = decodeIds(chunk)

    if not ids then return nil end

    lists[#lists + 1] = ids
  end

  return lists
end

EbonAPI.Problems.declare("EbonAPI", "EBONAPI", {
  ["PROFILE.REJECTED"] = { class = "rejet" },
})

local function reject(sender, reason, body)
  Profile.rejected = Profile.rejected + 1

  EbonAPI.Problems.reject("EbonAPI", "PROFILE.REJECTED", {
    sender = sender, reason = reason, sample = sub(body, 1, 60),
  })
end

local function onSlots(sender, body)
  local class, list = match(body, "^(%d+):([%d%.]*)$")

  class = tonumber(class)

  if not class then return reject(sender, "slots: malformed message", body) end

  if class < 1 or class > CLASS_MAX then return reject(sender, "slots: class " .. class .. " is outside 1 to " .. CLASS_MAX, body) end

  local slots = {}

  for slot in gmatch(list, "%d+") do
    slot = tonumber(slot)

    if slot < 1 or slot > SLOT_MAX then return reject(sender, "slots: slot " .. slot .. " is outside 1 to " .. SLOT_MAX, body) end

    slots[#slots + 1] = slot
  end

  Profile.received = Profile.received + 1
  EbonAPI:Emit("PROFILE_SLOTS", sender, class, slots)
end

local function onBuild(sender, body)
  local class, slot, hash, echoes, locked = match(body, "^(%d+):(%d+):([%w%-_]+):([%w%-_]*):([%w%-_]*)$")

  class, slot = tonumber(class), tonumber(slot)

  if not class then return reject(sender, "build: malformed message", body) end

  if class < 1 or class > CLASS_MAX then return reject(sender, "build: class " .. class .. " is outside 1 to " .. CLASS_MAX, body) end

  if slot < 1 or slot > SLOT_MAX then return reject(sender, "build: slot " .. slot .. " is outside 1 to " .. SLOT_MAX, body) end

  if len(echoes) % BUILD_LETTERS ~= 0 or len(echoes) > BUILD_ECHOES_MAX * BUILD_LETTERS then return reject(sender, "build: echo list of " .. len(echoes) .. " characters is not a multiple of " .. BUILD_LETTERS .. " up to " .. BUILD_ECHOES_MAX * BUILD_LETTERS, body) end

  if len(locked) % ID_LETTERS ~= 0 or len(locked) > BUILD_ECHOES_MAX * ID_LETTERS then return reject(sender, "build: locked list of " .. len(locked) .. " characters is not a multiple of " .. ID_LETTERS .. " up to " .. BUILD_ECHOES_MAX * ID_LETTERS, body) end

  if Profile.Signature(class .. ":" .. slot .. ":" .. echoes .. ":" .. locked) ~= hash then return reject(sender, "build: signature does not match", body) end

  Profile.received = Profile.received + 1
  EbonAPI:Emit("PROFILE_BUILD", sender, class, slot, hash, echoes, locked)
end

local function onBans(sender, body)
  local class, hash, lists = match(body, "^(%d+):([%w%-_]+):([%w%-_;]*)$")

  class = tonumber(class)

  if not class then return reject(sender, "bans: malformed message", body) end

  if class < 1 or class > CLASS_MAX then return reject(sender, "bans: class " .. class .. " is outside 1 to " .. CLASS_MAX, body) end

  if len(lists) > BANS_LETTERS_MAX then return reject(sender, "bans: lists of " .. len(lists) .. " characters, the limit is " .. BANS_LETTERS_MAX, body) end

  local count = 0

  for chunk in gmatch(lists, "[^;]+") do
    count = count + 1

    if count > BAN_LISTS_MAX then return reject(sender, "bans: more than " .. BAN_LISTS_MAX .. " lists", body) end

    if len(chunk) % ID_LETTERS ~= 0 or len(chunk) > LIST_ECHOES_MAX * ID_LETTERS then return reject(sender, "bans: list of " .. len(chunk) .. " characters is not a multiple of " .. ID_LETTERS .. " up to " .. LIST_ECHOES_MAX * ID_LETTERS, body) end
  end

  if Profile.Signature(class .. ":" .. lists) ~= hash then return reject(sender, "bans: signature does not match", body) end

  Profile.received = Profile.received + 1
  EbonAPI:Emit("PROFILE_BANS", sender, class, hash, lists)
end

local function reference()
  if not store or not store.char then return nil end

  local ref = store.char.profile

  if type(ref) ~= "table" then
    ref = { slots = {} }
    store.char.profile = ref
  end

  if type(ref.slots) ~= "table" then
    ref.slots = {}
  end

  return ref
end

local function lockedOf(build)
  local list = State.BuildEchoes(build)
  local count = 0

  for i = 1, #list do
    if list[i].locked then
      count = count + 1
      lockedIds[count] = list[i].spellId
    end
  end

  for i = #lockedIds, count + 1, -1 do
    lockedIds[i] = nil
  end

  return lockedIds
end

local SHARED = { p_ = 3, d_ = 1 }

local function current(echoes)
  return Profile.IsRetired(echoes) and "" or nil
end

function Profile.isWorthSharing(name, text)
  local version, body = match(text or "", "^(%d+)|[^|]+|%d+|(.*)$")
  local least = SHARED[sub(name, 1, 2)]

  if not least then return text ~= nil and text ~= "" and not match(name, "^%x+$") end

  return version ~= nil and tonumber(version) >= least and find(gsub(body, "[^;]*,([%w%-_]*)", current), "[^;]") ~= nil
end

local function say(key, op, body, apply)
  if inflight[key] == body then return true end

  local queued = Channel.say(LETTER, op, body, function(ok)
    if inflight[key] == body then
      inflight[key] = nil
    end

    if ok then
      apply()
    end
  end)

  if not queued then return false end

  inflight[key] = body
  sent[op] = sent[op] + 1

  return true
end

local function used()
  return next(EbonAPI._addons) ~= nil
end

local function flush()
  if not enabled or not used() then return false end

  local class = Profile.PlayerClass()
  local ref = reference()

  if not class or not ref then return false end

  if not Channel.isJoined() then return false end

  local complete = true
  local builds = State.GetBuilds()

  if builds and type(builds.slots) == "table" then
    local order = {}
    local hashes = {}
    local texts = {}
    local locks = {}

    for slot, build in pairs(builds.slots) do
      slot = tonumber(slot)

      if slot and slot >= 1 and slot <= SLOT_MAX and type(build) == "table" then
        local text = Profile.EncodeEchoes(build.echoes)
        local locked = Profile.EncodeLocked(lockedOf(build))

        order[#order + 1] = slot
        texts[slot] = text

        if build.kind == "live" and Profile.IsComplete(text, locked) then
          locks[slot] = locked
          hashes[slot] = Profile.Signature(class .. ":" .. slot .. ":" .. text .. ":" .. locked)
        end
      end
    end

    sort(order)

    local layout = class .. ":" .. concat(order, ".")
    local known = ref.slots

    if pendingBuilds or ref.layout ~= layout then
      local queued = say("P", "P", layout, function()
        for slot in pairs(known) do
          if texts[slot] == nil then
            known[slot] = nil
          end
        end

        ref.layout = layout
      end)

      if not queued then
        complete = false
      end
    end

    for i = 1, #order do
      local slot = order[i]
      local hash = hashes[slot]

      if hash and (pendingBuilds or known[slot] ~= hash) then
        local queued = say(slot, "E", class .. ":" .. slot .. ":" .. hash .. ":" .. texts[slot] .. ":" .. locks[slot], function()
          known[slot] = hash
        end)

        if not queued then
          complete = false
        end
      end
    end

    if complete then
      pendingBuilds = false
    end
  else
    complete = false
  end

  if bansText and (pendingBans or ref.bans ~= bansHash) then
    local hash = bansHash

    if say("Y", "Y", class .. ":" .. hash .. ":" .. bansText, function()
      ref.bans = hash
    end) then
      pendingBans = false
    else
      complete = false
    end
  end

  return complete
end

Profile.flush = flush

function Profile.SetBans(addon, lists)
  if type(lists) ~= "table" then
    error(format("EbonAPI: %s: SetProfileBans expects a table of lists, got %s", addon, type(lists)), 2)
  end

  for i = 1, #lists do
    if type(lists[i]) ~= "table" then
      error(format("EbonAPI: %s: SetProfileBans expects a table of lists of echo ids, list %d is a %s", addon, i, type(lists[i])), 2)
    end
  end

  local class = Profile.PlayerClass()

  if not class then return false end

  local text = Profile.EncodeBans(lists)

  bansText = text
  bansHash = Profile.Signature(class .. ":" .. text)

  flush()

  return true
end

local function onBuilds()
  flush()
end

local function onJoined()
  flush()
end

local function requestBuilds()
  Bus.untick("EbonAPI:profile")

  Bridge.request(CS.REFRESH_PERKS, "", REQUEST_INTERVAL)
  Bridge.request(CS.REFRESH_BUILDS, "", REQUEST_INTERVAL)
end

function Profile.enable()
  if enabled then return false end

  enabled = true

  store = DB.store("EbonAPI", { character = { profile = { slots = {} } } })

  pendingBuilds = reference() ~= nil and Session.isNew()
  pendingBans = pendingBuilds

  if pendingBuilds and used() then
    Bus.tick("EbonAPI:profile", REQUEST_DELAY, requestBuilds)
  end

  Channel.on(LETTER, "P", onSlots)
  Channel.on(LETTER, "E", onBuild)
  Channel.on(LETTER, "Y", onBans)

  EbonAPI:On("SERVER_BUILDS", onBuilds)
  EbonAPI:On("CHANNEL_JOINED", onJoined)

  return true
end

function Profile.disable()
  if not enabled then return false end

  enabled = false

  Channel.off(LETTER, "P", onSlots)
  Channel.off(LETTER, "E", onBuild)
  Channel.off(LETTER, "Y", onBans)

  EbonAPI:Off("SERVER_BUILDS", onBuilds)
  EbonAPI:Off("CHANNEL_JOINED", onJoined)

  Bus.untick("EbonAPI:profile")

  return true
end

EbonAPI._consumerHook = function()
  if not enabled then return end

  EbonAPI.Lib.safeCall(flush)

  if pendingBuilds then
    Bus.tick("EbonAPI:profile", REQUEST_DELAY, requestBuilds)
  end
end

function Profile.reference()
  return reference()
end

function Handle:SetProfileBans(lists)
  return Profile.SetBans(self.addonName, lists)
end
