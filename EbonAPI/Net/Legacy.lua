EbonAPI = EbonAPI or {}
EbonAPI.Legacy = {}

local Legacy = EbonAPI.Legacy
local Channel, Version, Share, Whisper = EbonAPI.Channel, EbonAPI.Version, EbonAPI.Share, EbonAPI.Whisper

local match, sub = string.match, string.sub

local NAME = "EbonAPI"
local OLD_BEACON, OLD_VERSIONS = "B", "V"

local enabled = false

local RELAY_EVERY = 600
local RELAY_PEERS_MAX = 64
local RELAY_MARK = "~~,"
local OLD_RELAY_MARK = "~,"

local RELAY_DELAY_MAX = 20
local RELAY_TIMER = "EbonAPI.Legacy.relay"

local seen = {}
local seenCount = 0
local fresh = false
local relayedAt = nil
local pending = false

local function forgetSeen()
  for name in pairs(seen) do seen[name] = nil end

  seenCount = 0
end

local function forgetPeers()
  if pending then
    EbonAPI.Bus.untick(RELAY_TIMER)
    pending = false
  end

  forgetSeen()

  fresh = false
  relayedAt = nil
end

local function windowOpen()
  return not relayedAt or GetTime() - relayedAt >= RELAY_EVERY
end

local function send()
  pending = false

  if not enabled or not fresh or not windowOpen() then return false end

  local versions = Version.line()

  if not versions or not Channel.sayLegacy(NAME, OLD_VERSIONS, RELAY_MARK .. versions) then return false end

  forgetSeen()

  fresh = false
  relayedAt = GetTime()

  return true
end

local function relay(sender)
  if not seen[sender] and seenCount < RELAY_PEERS_MAX then
    seen[sender] = true
    seenCount = seenCount + 1
    fresh = true
  end

  if not fresh or pending or not windowOpen() then return false end

  pending = true
  EbonAPI.Bus.after(RELAY_TIMER, math.random(RELAY_DELAY_MAX), send)

  return true
end

local function onOldBeacon(sender, body)
  local versions = match(body, "^([^;]*);")

  if versions then Version.onBeacon(sender, versions) end

  Share.ignore(sender)
  relay(sender)
end

local function onOldStream(sender)
  Share.ignore(sender)
end

local function onOldLine(sender)
  Share.ignore(sender)
  relay(sender)
end

local function onOldVersions(sender, body)
  if sub(body, 1, #RELAY_MARK) == RELAY_MARK then
    relayedAt = GetTime()
    fresh = false

    return
  end

  if sub(body, 1, #OLD_RELAY_MARK) == OLD_RELAY_MARK then
    Share.ignore(sender)
    relay(sender)

    return
  end

  Version.onBeacon(sender, body)
  Share.ignore(sender)
  relay(sender)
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

Legacy.onBeacon = onOldBeacon
Legacy.onLine = onOldLine
Legacy.onVersions = onOldVersions
Legacy.RELAY_EVERY = RELAY_EVERY
Legacy.RELAY_PEERS_MAX = RELAY_PEERS_MAX

local STREAMS = { "F", "f", "B" }

function Legacy.enable()
  if enabled then return false end

  enabled = true

  forgetPeers()
  EbonAPI:On("CHANNEL_JOINED", forgetPeers)

  Channel.onLegacy(onOld)

  for i = 1, 3 do Whisper.onStream(NAME, STREAMS[i], onOldStream) end

  return true
end

function Legacy.disable()
  if not enabled then return false end

  enabled = false

  EbonAPI:Off("CHANNEL_JOINED", forgetPeers)
  forgetPeers()

  Channel.offLegacy()

  for i = 1, 3 do Whisper.offStream(NAME, STREAMS[i], onOldStream) end

  return true
end
