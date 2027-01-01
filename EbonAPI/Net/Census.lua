EbonAPI = EbonAPI or {}
EbonAPI.Census = {}

local Census = EbonAPI.Census
local Bus = EbonAPI.Bus
local Queue = EbonAPI.Queue
local Channel = EbonAPI.Channel
local Whisper = EbonAPI.Whisper
local Version = EbonAPI.Version
local Share = EbonAPI.Share
local Modules = EbonAPI.ModuleLoader

local type, pairs, next, tonumber = type, pairs, next, tonumber
local match, gmatch, gsub, len, lower, concat, sort = string.match, string.gmatch, string.gsub, string.len, string.lower, table.concat, table.sort
local random, ceil = math.random, math.ceil

local NAME = "EbonAPI"
local OP = "V"
local CLOCK = "EbonAPI:census"
local COOLDOWN = 120
local DELAY_MIN, DELAY_MAX = 1, 12

Census.OP = OP
Census.COOLDOWN = COOLDOWN
Census.DELAY_MAX = DELAY_MAX

local known = {}
local members = {}
local due = {}
local answeredAt = {}
local askedAt = nil
local enabled = false
local selected = nil

local function now()
  return (GetTime and GetTime()) or 0
end

local function ownModules()
  local out = {}

  for _, module in pairs(Modules.list()) do
    out[#out + 1] = { name = (gsub(module.key, "[^%w_%-]", "")), active = IsAddOnLoaded(module.name) and true or false }
  end

  sort(out, function(a, b) return a.name < b.name end)

  return out
end

local function answer()
  local _, class = UnitClass("player")
  local head = OP .. ":" .. EbonAPI.version .. ";" .. (class or "") .. ";" .. (UnitLevel("player") or 0) .. ";"
  local room = Channel.LINE_MAX - len(Share.PREFIX) - 1 - len(head)
  local parts = {}

  for _, module in pairs(ownModules()) do
    local part = (module.active and "+" or "-") .. module.name

    if len(part) + 1 <= room then
      parts[#parts + 1] = part
      room = room - len(part) - 1
    end
  end

  return head .. concat(parts, ",")
end

local function tick()
  local current = now()

  for name, at in pairs(due) do
    if current >= at then
      due[name] = nil
      Channel.whisper(Share.PREFIX, name, answer(), nil, NAME)
    end
  end

  if next(due) == nil then Bus.untick(CLOCK) end
end

local function changed()
  EbonAPI:Emit("PLAYERS_CHANGED")
end

local function onAsked(sender)
  local current = now()
  local last = answeredAt[sender]

  if last and current - last < COOLDOWN then return end

  answeredAt[sender] = current
  due[sender] = current + DELAY_MIN + random() * (DELAY_MAX - DELAY_MIN)
  Bus.tick(CLOCK, 1, tick)
end

local function onBeacon(sender, body)
  local version = match(body, "EbonAPI=([^,;]+)")

  if not version or not Version.parse(version) then return end

  local info = known[sender]

  if not info then
    info = {}
    known[sender] = info
  end

  info.version = version
  changed()
end

local function onAnswer(sender, text)
  local version, class, level, list = match(text, "^V:([^;]+);(%u*);(%d+);(.*)$")

  if not version or not Version.parse(version) then return end

  local modules = {}

  for sign, name in gmatch(list, "([%+%-])([%w_%-]+)") do
    modules[#modules + 1] = { name = name, active = sign == "+" }
  end

  known[sender] = { version = version, class = class ~= "" and class or nil, level = tonumber(level), modules = modules }
  changed()
end

local function onOffline(_, name)
  known[name], members[name], due[name] = nil, nil, nil
end

local function displayIndex()
  for index = 1, GetNumDisplayChannels() do
    local name, header = GetChannelDisplayInfo(index)

    if name and not header and lower(name) == Channel.NAME then return index end
  end

  return nil
end

local function onRoster(id, count)
  if id ~= displayIndex() then return end

  local own = UnitName("player")

  for name in pairs(members) do members[name] = nil end

  for index = 1, count or 0 do
    local name = Queue.baseName(GetChannelRosterInfo(id, index))

    if name and name ~= own then members[name] = true end
  end

  if selected then
    local back = selected

    selected = nil
    SetSelectedDisplayChannel(back)
  end

  changed()
end

function Census.ask()
  local current = now()

  if not enabled or not Channel.isJoined() then return false, "not_joined" end

  local index = displayIndex()

  if index then
    local before = GetSelectedDisplayChannel()

    selected = before and before > 0 and before ~= index and before or nil
    SetSelectedDisplayChannel(index)
  end

  if askedAt and current - askedAt < COOLDOWN then
    return false, "cooldown", ceil(COOLDOWN - (current - askedAt))
  end

  local ok, why = Channel.say(NAME, OP, "")

  if not ok then return false, why end

  askedAt = current

  return true
end

function Census.info(name)
  if type(name) ~= "string" then return nil end

  if name == UnitName("player") then
    local _, class = UnitClass("player")

    return { version = EbonAPI.version, class = class, level = UnitLevel("player"), modules = ownModules() }
  end

  local info = known[name]

  if info then
    return { version = info.version, class = info.class, level = info.level, modules = info.modules }
  end

  if members[name] or Share.peerLevel(name) then return {} end

  return nil
end

function Census.members()
  local out = {}

  for name in pairs(members) do out[#out + 1] = name end

  sort(out)

  return out
end

function Census.enable()
  if enabled then return false end

  enabled = true

  Channel.on(NAME, Share.OPS.beacon, onBeacon)
  for _, op in ipairs(EbonAPI.Legacy.BEACONS) do Channel.on(NAME, op, onBeacon) end
  Channel.on(NAME, OP, onAsked)
  Whisper.on(Share.PREFIX, onAnswer)
  Bus.onCore("CHANNEL_ROSTER_UPDATE", onRoster)
  EbonAPI:On("PEER_OFFLINE", onOffline)

  return true
end

function EbonAPI:AskPlayers()
  return Census.ask()
end

function EbonAPI:PlayerInfo(name)
  return Census.info(name)
end

function EbonAPI:ChannelPlayers()
  return Census.members()
end
