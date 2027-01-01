EbonAPI = EbonAPI or {}
EbonAPI.Legacy = {}

local Legacy = EbonAPI.Legacy
local Channel, Version, Share, Whisper = EbonAPI.Channel, EbonAPI.Version, EbonAPI.Share, EbonAPI.Whisper
local Bus, Lib = EbonAPI.Bus, EbonAPI.Lib

local match, max = string.match, math.max

local NAME = "EbonAPI"
local OLD_BEACON, OLD_VERSIONS = "B", "V"

local enabled = false

local RELAY_EVERY = 600
local MARKS = 4
local RELAY_MARK = string.rep("~", MARKS) .. ","

local RELAY_DELAY_MAX = 20
local RELAY_TIMER = "EbonAPI.Legacy.relay"

local relayedAt = nil
local pending = false

local function settle(at)
  Bus.untick(RELAY_TIMER)
  pending = false
  relayedAt = at
end

local function send()
  pending = false

  local versions = Version.line()

  if not enabled or not versions or not Channel.sayLegacy(NAME, OLD_VERSIONS, RELAY_MARK .. versions) then return false end

  settle(GetTime())

  return true
end

local function schedule(rest, span)
  pending = true
  Bus.after(RELAY_TIMER, rest + 1 + Lib.backoff(span), send)
end

local function relay()
  if pending then return false end

  schedule(relayedAt and max(0, relayedAt + RELAY_EVERY - GetTime()) or 0, RELAY_DELAY_MAX)

  return true
end

local function onJoined()
  settle(nil)
  schedule(0, RELAY_EVERY)
end

local function onOldBeacon(sender, body)
  local versions = match(body, "^([^;]*);")

  if versions then Version.onBeacon(sender, versions, true) end

  Share.ignore(sender)
  relay()
end

local function onOldStream(sender)
  Share.ignore(sender)
end

local function onOldLine(sender)
  Share.ignore(sender)
  relay()
end

local function onOldVersions(sender, body)
  local marks = #match(body, "^~*")

  if marks == MARKS then
    settle(GetTime())

    return
  end

  local news = marks == 0 or marks > MARKS

  if news then Version.onBeacon(sender, body, true) end

  Share.ignore(sender)

  if news or marks == 1 then relay() end
end

local function onOld(sender, addon, op, body)
  if addon == NAME and op == OLD_BEACON then
    onOldBeacon(sender, body)
  elseif addon == NAME and op == OLD_VERSIONS then
    onOldVersions(sender, body)
  else
    onOldLine(sender)
  end
end

Legacy.BEACONS = { "A", "C" }
Legacy.onBeacon = onOldBeacon
Legacy.onLine = onOldLine
Legacy.onVersions = onOldVersions
Legacy.RELAY_EVERY = RELAY_EVERY

local STREAMS = { "F", "f", "B", "J", "j", "P", "K", "Q" }

function Legacy.enable()
  if enabled then return false end

  enabled = true

  EbonAPI:On("CHANNEL_JOINED", onJoined)

  Channel.onLegacy(onOld)

  for i = 1, #Legacy.BEACONS do Channel.on(NAME, Legacy.BEACONS[i], onOldBeacon) end
  for i = 1, #STREAMS do Whisper.onStream(NAME, STREAMS[i], onOldStream) end

  return true
end

function Legacy.disable()
  if not enabled then return false end

  enabled = false

  EbonAPI:Off("CHANNEL_JOINED", onJoined)
  settle(nil)

  Channel.offLegacy()

  for i = 1, #Legacy.BEACONS do Channel.off(NAME, Legacy.BEACONS[i], onOldBeacon) end
  for i = 1, #STREAMS do Whisper.offStream(NAME, STREAMS[i], onOldStream) end

  return true
end
