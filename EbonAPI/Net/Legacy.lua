EbonAPI = EbonAPI or {}
EbonAPI.Legacy = {}

local Legacy = EbonAPI.Legacy
local Channel, Version, Share, Whisper = EbonAPI.Channel, EbonAPI.Version, EbonAPI.Share, EbonAPI.Whisper
local Bus, Lib = EbonAPI.Bus, EbonAPI.Lib

local match, sub, max = string.match, string.sub, math.max

local NAME = "EbonAPI"
local OLD_BEACON, OLD_VERSIONS = "B", "V"

local enabled = false

local RELAY_EVERY = 600
local RELAY_MARK = "~~~,"
local SHARED_RELAY_MARK = "~~,"
local OLD_RELAY_MARK = "~,"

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
  if sub(body, 1, #RELAY_MARK) == RELAY_MARK then
    settle(GetTime())

    return
  end

  if sub(body, 1, #SHARED_RELAY_MARK) == SHARED_RELAY_MARK then
    Share.ignore(sender)

    return
  end

  if sub(body, 1, #OLD_RELAY_MARK) == OLD_RELAY_MARK then
    Share.ignore(sender)
    relay()

    return
  end

  Version.onBeacon(sender, body, true)
  Share.ignore(sender)
  relay()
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

Legacy.BEACON = "A"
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
  Channel.on(NAME, Legacy.BEACON, onOldBeacon)

  for i = 1, #STREAMS do Whisper.onStream(NAME, STREAMS[i], onOldStream) end

  return true
end

function Legacy.disable()
  if not enabled then return false end

  enabled = false

  EbonAPI:Off("CHANNEL_JOINED", onJoined)
  settle(nil)

  Channel.offLegacy()
  Channel.off(NAME, Legacy.BEACON, onOldBeacon)

  for i = 1, #STREAMS do Whisper.offStream(NAME, STREAMS[i], onOldStream) end

  return true
end
