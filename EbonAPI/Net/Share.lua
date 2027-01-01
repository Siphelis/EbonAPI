EbonAPI = EbonAPI or {}
EbonAPI.Share = {}

local Share = EbonAPI.Share
local Lib = EbonAPI.Lib
local Log = EbonAPI.Log
local Bus = EbonAPI.Bus
local DB = EbonAPI.DB
local Hash = EbonAPI.Hash
local Keys = EbonAPI.Keys
local Queue = EbonAPI.Queue
local Channel = EbonAPI.Channel
local Whisper = EbonAPI.Whisper
local Handle = EbonAPI.Handle
local type, pairs, next, error, tonumber, pcall = type, pairs, next, error, tonumber, pcall
local match, gmatch, len, sub, format, concat, sort = string.match, string.gmatch, string.len, string.sub, string.format, table.concat, table.sort
local random, floor, ceil = math.random, math.floor, math.ceil
local NAME = "EbonAPI"
local PREFIX = "EbonAPI"
local TEXT_MAX = 32768
local DIRECT_BUDGET = 48
local DIRECT_WINDOW = 60
local ANNOUNCE_HOLD = 60
local ROUND_INTERVAL = 120
local FETCH_TIMEOUT = EbonAPI.Pace and EbonAPI.Pace.LIMIT_MIN or 30
local ACK_MAX = 120
local FETCH_WINDOW = 8
local FETCH_PER_PEER = 4
local COHORT_MAX = 4
local SERVE_WINDOW = 30
local REQUEST_COOLDOWN = 10
local LATE_TTL = 600
local MUTE_BASE = 300
local SLOW_TTL = 900
local SLOW_MAX = EbonAPI.Pace and EbonAPI.Pace.LIMIT_MAX or 180
local MUTE_MAX = 1800
local LEVEL = 5
local OPS = { beacon = "F", line = "M", reply = "m", packets = "T", fine = "t", refs = "r", names = "a", list = "L" }
local SUFFIX = ";" .. LEVEL
local PACKETS = Keys.PACKETS
local WORTH = {
  EbonBuilds = EbonAPI.Profile.isWorthSharing,
  EbonAPI = function(name) return sub(name, 1, 2) ~= "q_" end,
}
Share.PREFIX = PREFIX
Share.TEXT_MAX = TEXT_MAX
Share.JOIN_DELAY = 2
Share.CHANGE_DELAY = 15
Share.DIRECT_DELAY = 5
Share.DIRECT_BUDGET = DIRECT_BUDGET
Share.DIRECT_WINDOW = DIRECT_WINDOW
Share.ANNOUNCE_HOLD = ANNOUNCE_HOLD
Share.MANUAL_COOLDOWN = 30
Share.REPLY_MAX = 16
Share.ROUND_INTERVAL = ROUND_INTERVAL
Share.FETCH_TIMEOUT = FETCH_TIMEOUT
Share.ACK_MAX = ACK_MAX
Share.FETCH_WINDOW = FETCH_WINDOW
Share.FETCH_PER_PEER = FETCH_PER_PEER
Share.SERVE_MAX = 2
Share.REQUEST_COOLDOWN = REQUEST_COOLDOWN
Share.LATE_TTL = LATE_TTL
Share.MUTE_BASE = MUTE_BASE
Share.SLOW_TTL = SLOW_TTL
Share.SLOW_MAX = SLOW_MAX
Share.MUTE_MAX = MUTE_MAX
Share.LEVEL = LEVEL
Share.OPS = OPS
local store = nil
local enabled = false
local ticking = false
local rounding = false
local serveUntil = nil
local announceAt = nil
local peers = {}
local replies = {}
local fetching = {}
local live = 0
local free = {}
local freeCount = 0
local waiting = {}
local wKey = {}
local holders, delayed, loads = {}, {}, {}
local serving, servedTo = {}, {}
local lists = {}
local cohort = {}
local wFirst, wLast = 1, 0
local recent = {}
local late, lateAt, lateLimit = {}, {}, {}
local answered, mute, muteStep, lost = {}, {}, {}, {}
local slow = {}
local differing = {}
local asked = {}
local digits = {}
local rules, bare = {}, {}
local followed = nil
local near = {}
local partner, partnerAt = nil, nil
local Hooks = {}
local outbox, outOrder, outCount = {}, {}, 0
local outAt = nil
local lastMine, sentFrom = nil, nil
local inbound = false
local winAt, winLines = {}, {}
local winFirst, winLast = 1, 0
Share.sent = { lines = 0, keys = 0, data = 0, direct = 0 }
Share.received = 0
Share.refused = 0
local Problems = EbonAPI.Problems

Problems.declare("EbonAPI", "EBONAPI", {
  ["SHARE.REFUSED"] = { class = "rejet" },
  ["SHARE.FETCH_EXPIRED"] = { class = "echec", key = "peer", quiet = true },
  ["SHARE.LATE_ANSWER"] = { class = "rejet" },
})

local function refuse(sender, key, reason)
  Share.refused = Share.refused + 1
  Problems.reject("EbonAPI", "SHARE.REFUSED", { sender = sender, key = key, reason = reason })
end

local function now()
  return (GetTime and GetTime()) or 0
end

local function texts()
  if not store then
    store = DB.store("EbonAPI", { account = { shared = {} } })
  end
  local held = store.account.shared
  if type(held) ~= "table" then
    held = {}
    store.account.shared = held
  end
  return held
end

local function dropPacked(addon, name)
  local kept = store.account.packed
  local box = kept and kept[addon]
  if box and box[name] ~= nil then
    box[name] = nil
    if next(box) == nil then
      kept[addon] = nil
    end
  end
end

function Share.set(addon, name, state, text)
  state = Keys.check(addon, name, state, 3)
  if type(text) ~= "string" then
    error(format('EbonAPI: %s: share "%s": text must be a string, got %s', addon, name, type(text)), 2)
  end
  if len(text) > TEXT_MAX then
    error(format('EbonAPI: %s: share "%s": text is %d bytes long (maximum %d)', addon, name, len(text), TEXT_MAX), 2)
  end
  local held = texts()
  local own = held[addon]
  if Keys.get(addon, name) == state and ((own and own[name]) or "") ~= text then
    error(format('EbonAPI: %s: share "%s": text differs but the state is still %s (raise the state to share a new text)', addon, name, state), 2)
  end
  if not own then
    own = {}
    held[addon] = own
  end
  local changed = own[name] ~= text
  own[name] = text
  dropPacked(addon, name)
  if Keys.put(addon, name, state) then
    changed = true
  end
  return changed
end

function Share.nextState(previous)
  local current, last = time(), tonumber(previous)
  return (last and last >= current) and last + 1 or current
end

function Share.forget(addon, name)
  local held = texts()
  local own = held[addon]
  local had = own ~= nil and own[name] ~= nil
  if had then
    own[name] = nil
    if next(own) == nil then
      held[addon] = nil
    end
  end
  dropPacked(addon, name)
  return had
end

function Share.remove(addon, name)
  Share.forget(addon, name)
  return Keys.remove(addon, name)
end

local FREE_DELAY = 10
local FREE_TIMER = "EbonAPI:lzwfree"
local lastUse, freeArmed
local function freeNow()
  if freeArmed then
    freeArmed = false
    Bus.untick(FREE_TIMER)
  end
  Lib.lzwFree()
end

do
local function freeTick()
  local rest = FREE_DELAY - (now() - lastUse)
  if rest > 0 then
    Bus.after(FREE_TIMER, rest, freeTick)
    return
  end
  freeArmed = false
  Lib.lzwFree()
end

local function freeLater()
  lastUse = now()
  if not freeArmed then
    freeArmed = true
    Bus.after(FREE_TIMER, FREE_DELAY, freeTick)
  end
end

function Share.get(addon, name)
  local own = texts()[addon]
  local value = own and own[name]
  if value == nil then
    local kept = store.account.packed
    local box = kept and kept[addon]
    local data = box and box[name]
    if data then
      value = Lib.lzwUnpack(data)
      freeLater()
    end
  end
  return value, Keys.get(addon, name)
end
end

function Share.unpack(addon)
  if not DB.isAttached() then
    return 0
  end
  local held = texts()
  local kept = store.account.packed
  local box = kept and kept[addon]
  if not box then
    return 0
  end
  local own = held[addon]
  local count = 0
  if not own then
    own = {}
    held[addon] = own
  end
  for name, data in pairs(box) do
    local text = Lib.lzwUnpack(data)
    if text and own[name] == nil then
      own[name] = text
      count = count + 1
    end
    box[name] = nil
  end
  kept[addon] = nil
  if next(own) == nil then
    held[addon] = nil
  end
  freeNow()
  return count
end

do
local PACK_MIN = 128

function Share.pack()
  if not DB.isAttached() then
    return 0
  end
  local held = texts()
  local count = 0
  for addon, own in pairs(held) do
    if not EbonAPI._addons[addon] then
      for name, text in pairs(own) do
        if type(text) == "string" and len(text) >= PACK_MIN then
          local data = Lib.lzwPack(text)
          local good, back
          if data then
            good, back = pcall(Lib.lzwUnpack, data)
          end
          if data and not (good and back == text) then
            Problems.bug("EbonAPI", "Share.pack " .. tostring(addon) .. "." .. tostring(name),
              "LZW gap: " .. tostring(addon) .. "." .. tostring(name) .. " kept raw (len=" .. len(text) .. ")", "")
            data = nil
          end
          if data then
            local kept = store.account.packed
            if type(kept) ~= "table" then
              kept = {}
              store.account.packed = kept
            end
            local box = kept[addon]
            if not box then
              box = {}
              kept[addon] = box
            end
            box[name] = data
            own[name] = nil
            count = count + 1
          end
        end
      end
      if next(own) == nil then
        held[addon] = nil
      end
    end
  end
  freeNow()
  return count
end
end

local function followedItem()
  return followed and followed .. "=" .. (Keys.part(followed) or "-") or ""
end

local function line(joined)
  local addons = Keys.addons()
  local out = {}
  for i = 1, #addons do
    out[i] = addons[i] .. "=" .. Keys.part(addons[i])
  end
  if joined then
    out[#out + 1] = followedItem()
  end
  return concat(out, ",") .. SUFFIX
end

local function throttled(peer, kind)
  local key = peer .. ":" .. kind
  local current = now()
  local last = recent[key]
  if last and current - last < REQUEST_COOLDOWN then
    return true
  end
  recent[key] = current
  return false
end

local ready = false
local tick
local pump
local enqueue
local function arm()
  if not ticking then
    ticking = true
    Bus.tick("EbonAPI:share", 1, tick)
  end
end

local function busy()
  return live > 0 or wFirst <= wLast or next(delayed) ~= nil
end

local function announce()
  if not Channel.isJoined() then
    announceAt = nil
    return false
  end
  local body = (EbonAPI.Version.line() or "") .. ";" .. Keys.globalDigest() .. ";" .. followedItem() .. SUFFIX
  if not Channel.say(NAME, OPS.beacon, body) then
    return false
  end
  announceAt = nil
  Share.sent.lines = Share.sent.lines + 1
  serveUntil = now() + SERVE_WINDOW
  Log.trace("share", nil, OPS.beacon)
  return true
end

local function advance(old, new)
  if not old or not new or old == new then
    return
  end
  for _, info in pairs(peers) do
    if info.digest == old then
      info.digest = new
    end
  end
end

function Share.follow(addon, rule)
  bare[addon], rules[addon], followed = true, rule, addon
end

function Share.learn(addon, name, state, sender)
  local before = Keys.globalDigest()
  inbound = true
  Keys.put(addon, name, state)
  inbound = false
  advance(before, Keys.globalDigest())
  EbonAPI:Emit("SHARE_RECEIVED", addon, name, state, sender)
end

local function release(slot)
  slot.peer = nil
  freeCount = freeCount + 1
  free[freeCount] = slot
end

local function close(key)
  local slot = fetching[key]
  fetching[key] = nil
  live = live - 1
  slot.key = nil
  local count = (loads[slot.peer] or 1) - 1
  loads[slot.peer] = count > 0 and count or nil
  if not loads[slot.peer] then
    lost[slot.peer] = nil
    ready = true
  end
  if not slot.queued then
    release(slot)
  end
end

local function forget(peer)
  local dropped = 0
  for _, list in pairs(holders) do
    if list[peer] then
      list[peer] = nil
      dropped = dropped + 1
    end
  end
  return dropped
end

local function muted(peer)
  local until_ = mute[peer]
  if not until_ then
    return false
  end
  if now() >= until_ then
    mute[peer] = nil
    return false
  end
  return true
end

local function paceLimit()
  local Pace = EbonAPI.Pace
  local value = Pace and Pace.limit and Pace.limit()
  if type(value) == "number" and value >= FETCH_TIMEOUT then
    return value
  end
  return FETCH_TIMEOUT
end

local function paceFacts(facts)
  local Pace = EbonAPI.Pace
  local state = Pace and Pace.state and Pace.state()
  if state then
    facts.queue, facts.worst, facts.rate, facts.common = state.length, state.worst, state.rate, state.limit
  end
  return facts
end

local function clearLate(key)
  late[key], lateAt[key], lateLimit[key] = nil, nil, nil
end

local function timeoutOf(peer)
  local base = paceLimit()
  local seen = slow[peer]
  if not seen then
    return base
  end
  if now() - seen.at > SLOW_TTL then
    slow[peer] = nil
    return base
  end
  local wait = ceil(seen.seconds * 1.25)
  if wait <= base then
    return base
  end
  return wait < SLOW_MAX and wait or SLOW_MAX
end

local function allowedFor(fetch)
  local sent, current = fetch.limit, timeoutOf(fetch.peer)
  return sent and sent > current and sent or current
end

local function heardAnswer(peer)
  answered[peer] = true
  mute[peer], muteStep[peer] = nil, nil
end

local function addHolder(key, peer, state, far)
  local list = holders[key]
  if not list then
    list = {}
    holders[key] = list
  end
  local held = list[peer]
  if held then
    held.state = state
  else
    list[peer] = { state = state, skip = 0, far = far }
  end
end

local function selfName()
  return (UnitName and UnitName("player")) or ""
end

local function touch(peer)
  local current = now()
  for _, fetch in pairs(fetching) do
    if fetch.peer == peer and not fetch.queued then
      fetch.at = fetch.at > current and fetch.at or current
    end
  end
end

local function understands(peer)
  return (Share.peerLevel(peer) or 0) >= LEVEL
end

local function push(field, peer, op, id, body, addon, done)
  local ok, note = Whisper.stream(PREFIX, peer, op, id, body, addon, true, done)
  if ok and note ~= "waiting" then
    Share.sent[field] = Share.sent[field] + 1
  end
  return ok
end
local function whisperLine(peer, op, joined)
  return push("lines", peer, op, nil, line(joined)) and true or false
end

do
local function escape(text)
  return (string.gsub(text, "[%c|`]", function(char)
    return format("`%02x", string.byte(char))
  end))
end

local function directBody(key, state, text)
  return key .. ":" .. state .. ":" .. escape(text)
end

function Share.fits(addon, name, state, text)
  state = Keys.check(addon, name, state, 3)
  if type(text) ~= "string" then
    error(format('EbonAPI: %s: share "%s": text must be a string, got %s', addon, name, type(text)), 3)
  end
  return Channel.fits(NAME, "U", directBody(addon .. "." .. name, state, text))
end

local function idle()
  return announceAt == nil and outAt == nil and next(replies) == nil and next(fetching) == nil
    and next(delayed) == nil and wFirst > wLast
end

local function windowUsed(current)
  while winFirst <= winLast and current - winAt[winFirst] >= DIRECT_WINDOW do
    winAt[winFirst], winLines[winFirst] = nil, nil
    winFirst = winFirst + 1
  end
  if winFirst > winLast then
    winFirst, winLast = 1, 0
    return 0
  end
  local used = 0
  for index = winFirst, winLast do
    used = used + winLines[index]
  end
  return used
end

local function flushOutbox()
  local current = now()
  local used = windowUsed(current)
  local kept, keptCount = {}, 0
  local blocked = false
  for index = 1, outCount do
    local key = outOrder[index]
    local addon, name = match(key, "^([%w_]+)%.([%w_]+)$")
    local held, state = Share.get(addon, name)
    local keep = state ~= nil
    if keep and not blocked then
      local body = directBody(key, state, held or "")
      local op = "U"
      local lines = Channel.packets(NAME, op, body)
      if not lines then
        op, body, lines = "N", key .. ":" .. state, 1
      end
      if used + lines <= DIRECT_BUDGET and Channel.say(NAME, op, body) then
        keep = false
        outbox[key] = nil
        used = used + lines
        winLast = winLast + 1
        winAt[winLast], winLines[winLast] = current, lines
        Share.sent.direct = Share.sent.direct + lines
        Log.trace("share", nil, op, key)
      else
        blocked = true
      end
    elseif not keep then
      outbox[key] = nil
    end
    if keep then
      keptCount = keptCount + 1
      kept[keptCount] = key
    end
  end
  for index = 1, outCount do
    outOrder[index] = kept[index]
  end
  outCount = keptCount
  if outCount == 0 then
    outAt = nil
    advance(sentFrom, Keys.globalDigest())
    sentFrom = nil
  elseif winFirst <= winLast then
    outAt = winAt[winFirst] + DIRECT_WINDOW
  else
    outAt = current + 1
  end
end

tick = function()
  local current = now()
  if announceAt and current >= announceAt and (not busy() or current - announceAt >= ANNOUNCE_HOLD) then
    announce()
  end
  if outAt and current >= outAt then
    if Channel.isJoined() then
      flushOutbox()
    else
      outAt = nil
    end
  end
  for peer, at in pairs(replies) do
    if current >= at then
      replies[peer] = nil
      whisperLine(peer, OPS.line, near[peer])
      near[peer] = nil
    end
  end
  for key, fetch in pairs(fetching) do
    local allowed = not fetch.queued and allowedFor(fetch)
    if allowed and current - fetch.at > allowed then
      local peer = fetch.peer
      local incident = lost[peer]
      late[key], lateAt[key], lateLimit[key] = peer, current, allowed
      if incident then
        incident.requests = incident.requests + 1
        local entry = Problems.entry(incident.problem)
        if entry.facts then
          entry.facts.requests = incident.requests
        end
      else
        if not answered[peer] and not muted(peer) then
          local step = muteStep[peer] and muteStep[peer] * 2 or MUTE_BASE
          step = step < MUTE_MAX and step or MUTE_MAX
          muteStep[peer] = step
          mute[peer] = current + step
        end
        local problem = Problems.new("EbonAPI", "SHARE.FETCH_EXPIRED", paceFacts(
          { peer = peer, key = key, seconds = floor(current - fetch.at), dropped = forget(peer), requests = 1 }))
        lost[peer] = { requests = 1, problem = problem }
        Problems.report(problem)
      end
      close(key)
      delayed[key] = current
      Log.trace("share", nil, "timeout", key)
    end
  end
  for key, at in pairs(delayed) do
    if current >= at then
      delayed[key] = nil
      enqueue(key)
    end
  end
  pump()
  for key, at in pairs(recent) do
    if current - at > REQUEST_COOLDOWN then
      recent[key] = nil
    end
  end
  for key, at in pairs(lateAt) do
    if current - at > LATE_TTL then
      clearLate(key)
    end
  end
  if idle() then
    ticking = false
    Bus.untick("EbonAPI:share")
  end
end
end

local round
local function armRound()
  if not rounding then
    rounding = true
    Bus.tick("EbonAPI:share-round", ROUND_INTERVAL, round)
  end
end

local function remember(sender, digest, level)
  local info = peers[sender]
  if not info then
    info = {}
    peers[sender] = info
    armRound()
  end
  info.digest = digest
  info.level = level
  info.at = now()
  return info
end

local function lineLevel(body)
  return tonumber(match(body, ";(%d+)$")) or 1
end

do
local REPLY_MIN = 1
local REPLY_MAX = Share.REPLY_MAX
local REPLY_LATER = 8

function Share.hear(sender, digest, level, item)
  if not digest then
    return
  end
  remember(sender, digest, level)
  local addon = item and match(item, "^([%w_]+)=")
  local same = addon ~= nil and addon == followed
  near[sender] = same and item ~= followedItem() or nil
  if near[sender] or digest ~= Keys.globalDigest() and not busy() then
    local later = addon and not same and REPLY_LATER or 0
    replies[sender] = now() + later + REPLY_MIN + Lib.backoff(REPLY_MAX - REPLY_MIN)
    arm()
  end
end
end

Share.lineLevel = lineLevel

do
local IGNORED_NAMES = 24
local ignored = { total = 0, names = {}, named = 0, others = 0 }
Share.ignored = ignored

function Share.ignore(sender)
  ignored.total = ignored.total + 1
  peers[sender] = nil
  replies[sender] = nil
  local held = ignored.names[sender]
  if held then
    ignored.names[sender] = held + 1
  elseif ignored.named < IGNORED_NAMES then
    ignored.names[sender] = 1
    ignored.named = ignored.named + 1
  else
    ignored.others = ignored.others + 1
  end
end

function Share.ignoredStats()
  return ignored.total, ignored.named + ignored.others, ignored.names
end
end

do
local function parseBeacon(body)
  return match(body, "^([^;]*);([%w%-_]+);([%w%-_=]*);(%d+)$")
end

function Hooks.onChannelLine(sender, body)
  local versions, digest, item, level = parseBeacon(body)
  if not digest then
    return
  end
  EbonAPI.Version.onBeacon(sender, versions)
  Share.hear(sender, digest, tonumber(level), item)
end
end

function Hooks.onChannelServed(sender, addon)
  if not near[sender] or addon == followed then
    replies[sender], near[sender] = nil, nil
  end
end

local function pending(addon)
  local prefix = addon .. "."
  for key in pairs(holders) do
    if sub(key, 1, #prefix) == prefix then
      return true
    end
  end
  return false
end

do
local ASK_TTL = 60
local function parseLine(body)
  local parts = {}
  for addon, part in gmatch(body, "([%w_]+)=([%w%-_]+)") do
    if len(part) == Hash.LENGTH then
      parts[addon] = part
    end
  end
  return parts
end

local function compare(theirs, joined)
  local wanted = {}
  for addon, part in pairs(theirs) do
    if Keys.part(addon) ~= part and (not Keys.isApart(addon) or joined and addon == followed) then
      wanted[#wanted + 1] = addon
    end
  end
  sort(wanted, Hash.before)
  return wanted
end

local function digestOf(parts)
  local addons = {}
  for addon in pairs(parts) do
    if not Keys.isApart(addon) then
      addons[#addons + 1] = addon
    end
  end
  sort(addons, Hash.before)
  for i = 1, #addons do
    addons[i] = parts[addons[i]]
  end
  return Hash.digest(concat(addons))
end

local function requestPackets(peer, addons, absent)
  local count = #addons
  if absent then
    count = 0
    for i = 1, #addons do
      if not Keys.part(addons[i]) then
        count = count + 1
        addons[count] = addons[i]
      end
    end
  end
  if count == 0 or throttled(peer, "Q") then
    return false
  end
  for i = 1, count do
    local addon = addons[i]
    push("keys", peer, OPS.packets, addon, concat(Keys.packets(addon)), addon)
  end
  return true
end

local function askedFor(peer, addon, part)
  local list = asked[addon]
  if not list then
    list = {}
    asked[addon] = list
  end
  list[part] = { first = peer, same = {}, at = now() }
end

local function shareList(peer, addon, part)
  local list = asked[addon]
  local entry = list and list[part]
  if not entry then
    return false
  end
  if now() - entry.at > ASK_TTL and not pending(addon) then
    asked[addon] = nil
    return false
  end
  if entry.first ~= peer then
    entry.same[peer] = true
  end
  local prefix = addon .. "."
  for key, held in pairs(holders) do
    if sub(key, 1, #prefix) == prefix and held[entry.first] then
      addHolder(key, peer, held[entry.first].state, true)
    end
  end
  return true
end

local function claim(peer)
  local current = now()
  if partner and partner ~= peer and current - partnerAt < ASK_TTL then
    return false
  end
  partner, partnerAt = peer, current
  return true
end

function Hooks.onLineStream(sender, body, _, op)
  local parts = parseLine(body)
  local joined = followed ~= nil and match("," .. body, "," .. followed .. "=") ~= nil and (op == OPS.reply or claim(sender))
  remember(sender, digestOf(parts), lineLevel(body))
  if op == OPS.line then
    if joined or serveUntil and now() <= serveUntil then
      Channel.say(NAME, "S", joined and followed or "")
    end
    serveUntil = nil
    whisperLine(sender, OPS.reply, joined)
  end
  local addons = compare(parts, joined)
  local count = 0
  for i = 1, #addons do
    local addon = addons[i]
    if addon == followed or not shareList(sender, addon, parts[addon]) then
      count = count + 1
      addons[count] = addon
    end
  end
  for i = #addons, count + 1, -1 do
    addons[i] = nil
  end
  local names = {}
  for i = 1, count do
    names[i] = addons[i]
  end
  if requestPackets(sender, addons, op == OPS.line) then
    for i = 1, count do
      if names[i] ~= followed and not (op == OPS.line and Keys.part(names[i])) then
        askedFor(sender, names[i], parts[names[i]])
      end
    end
  end
end
end

local function cohortLine(peer, addon)
  if not understands(peer) or throttled(peer, "H") then
    return
  end
  local mine = Keys.globalDigest()
  local names, count, seen = {}, 0, 0
  for name, info in pairs(peers) do
    if name ~= peer and info.digest == mine and not Queue.isOffline(name) then
      seen = seen + 1
      if count < COHORT_MAX then
        count = count + 1
        names[count] = name
      elseif random(seen) <= COHORT_MAX then
        names[random(COHORT_MAX)] = name
      end
    end
  end
  if count > 0 then
    Channel.whisper(PREFIX, peer, "H:" .. concat(names, ","), nil, addon)
  end
end

local function streamFits(addon, op, id, body)
  return Queue.fits(addon, Whisper.partCount(PREFIX, op, id, body))
end

local function clearDiffering()
  for number in pairs(differing) do
    differing[number] = nil
  end
end

local sendList
do
local LIST_BYTES = 3500

local function sendSlice(id)
  local list = lists[id]
  local out, size = {}, 0
  while list.items[list.at] do
    size = size + len(list.items[list.at]) + 1
    if size > LIST_BYTES then
      break
    end
    out[#out + 1] = list.items[list.at]
    list.at = list.at + 1
  end
  local body = concat(out, ";")
  if #out == 0 or not streamFits(list.addon, list.op, list.addon, body)
      or not push("keys", list.peer, list.op, list.addon, body, list.addon, list.done) then
    lists[id] = nil
  end
end

sendList = function(peer, addon, op, items)
  if #items == 0 then
    return
  end
  local id = peer .. ":" .. addon .. ":" .. op
  local list = lists[id]
  if list then
    for i = 1, #items do
      list.items[#list.items + 1] = items[i]
    end
    return
  end
  list = { peer = peer, addon = addon, op = op, items = items, at = 1 }
  list.done = function(ok)
    if lists[id] ~= list then
      return
    elseif ok then
      sendSlice(id)
    else
      lists[id] = nil
    end
  end
  lists[id] = list
  if op == OPS.list and not bare[addon] then
    cohortLine(peer, addon)
  end
  sendSlice(id)
end
end

do
local PART = Hash.LENGTH
local REF = Keys.REF
local FINE = Keys.FINE
local FINE_PART = 1 + PACKETS * FINE
local FINE_FROM = 2
local VOID = string.rep("0", FINE)

local function sendNames(peer, addon, names)
  for i = 1, #names do
    names[i] = names[i] .. "=" .. Keys.get(addon, names[i])
  end
  sendList(peer, addon, OPS.list, names)
end

local function group(number, fine)
  return format(fine and "%02x" or "%x", number)
end

local function sendRefs(peer, addon, numbers, fine)
  local names = Keys.namesIn(addon, numbers, fine)
  local held, items, width = {}, {}, 0
  for number in pairs(numbers) do
    held[number] = {}
  end
  if not Keys.isApart(addon) then
    for i = 1, #names do
      width = math.max(width, Hash.width(Keys.get(addon, names[i])))
    end
  end
  for i = 1, #names do
    local list = held[fine and Keys.bucketOf(names[i]) or Keys.packetOf(names[i])]
    list[#list + 1] = Keys.ref(names[i]) .. (width > 0 and Hash.encode(Keys.get(addon, names[i]), width) or "")
  end
  for number, list in pairs(held) do
    items[#items + 1] = group(number, fine) .. width .. ":" .. concat(list)
  end
  sort(items)
  sendList(peer, addon, OPS.refs, items)
end

function Hooks.onPacketsStream(sender, body, addon)
  if not match(addon, "^[%w_]+$") or len(body) ~= PACKETS * PART or pending(addon)
      or throttled(sender, "B" .. addon) then
    return
  end
  local mine = Keys.packets(addon)
  local missing = {}
  local count = 0
  clearDiffering()
  for packet = 0, PACKETS - 1 do
    local at = packet * PART
    local theirs = sub(body, at + 1, at + PART)
    if theirs ~= mine[packet + 1] then
      if theirs == Keys.NOTHING then
        missing[packet] = true
      else
        count = count + 1
        digits[count] = packet
        differing[packet] = true
      end
    end
  end
  if count > 0 and #Keys.namesIn(addon, differing) > count * FINE_FROM then
    for i = 1, count do
      digits[i] = group(digits[i]) .. Keys.fine(addon, digits[i])
    end
    sendList(sender, addon, OPS.fine, { concat(digits, "", 1, count) })
  elseif count > 0 then
    sendRefs(sender, addon, differing)
  end
  sendNames(sender, addon, Keys.namesIn(addon, missing))
end

function Hooks.onFineStream(sender, body, addon)
  if not match(addon, "^[%w_]+$") or len(body) % FINE_PART ~= 0 or throttled(sender, "F" .. addon) then
    return
  end
  local missing = {}
  clearDiffering()
  for from = 1, len(body), FINE_PART do
    local packet = tonumber(sub(body, from, from), 16)
    if not packet then
      return refuse(sender, addon, "fine list does not start with a packet number")
    end
    local mine = Keys.fine(addon, packet)
    for index = 0, PACKETS - 1 do
      local at = index * FINE
      local theirs = sub(body, from + at + 1, from + at + FINE)
      if theirs ~= sub(mine, at + 1, at + FINE) then
        local list = theirs == VOID and missing or differing
        list[packet + index * PACKETS] = true
      end
    end
  end
  sendRefs(sender, addon, differing, true)
  sendNames(sender, addon, Keys.namesIn(addon, missing, true))
end

function Hooks.onRefsStream(sender, body, addon)
  if not match(addon, "^[%w_]+$") then
    return
  end
  local theirs, fine = {}, false
  clearDiffering()
  for number, width, items in gmatch(body, "(%x+)(%d):([%w_%-]*)") do
    fine = len(number) == 2
    differing[tonumber(number, 16)] = true
    local size = REF + width
    for at = 1, len(items) - size + 1, size do
      theirs[sub(items, at, at + REF - 1)] = sub(items, at + REF, at + size - 1)
    end
  end
  local names, news, asks = {}, {}, {}
  for _, name in ipairs(Keys.namesIn(addon, differing, fine)) do
    local ref, mine = Keys.ref(name), Keys.get(addon, name)
    local held = theirs[ref]
    theirs[ref] = nil
    local state = held and held ~= "" and Hash.decode(held)
    if not held or state and tonumber(mine) > state then
      names[#names + 1] = name
    elseif state and tonumber(mine) < state then
      news[#news + 1] = format("%s=%.0f", name, state)
    end
  end
  for ref in pairs(theirs) do
    asks[#asks + 1] = ref
  end
  sort(asks)
  sendNames(sender, addon, names)
  sendList(sender, addon, OPS.names, asks)
  if #news > 0 then
    Hooks.onKeysStream(sender, concat(news, ";"), addon)
  end
end

function Hooks.onNamesStream(sender, body, addon)
  local names = {}
  for ref in gmatch(body, "[%w_%-]+") do
    names[#names + 1] = Keys.named(addon, ref)
  end
  sendNames(sender, addon, names)
end
end

local function wanted(addon, name, theirs, mine)
  if mine == theirs or Keys.isApart(addon) and not bare[addon] or WORTH[addon] and not WORTH[addon](name) then
    return false
  end
  local rule = rules[addon]
  if rule then
    local ok, result = pcall(rule, name, theirs, mine)
    if not ok then
      Lib.report(result, addon)
      return false
    end
    return result and true or false
  end
  return mine == nil or tonumber(theirs) > tonumber(mine)
end

do
local asks = {}

local function mayAsk(peer)
  return (muteStep[peer] or not understands(peer)) and 1 or FETCH_PER_PEER
end

local function take()
  local slot = free[freeCount]
  if slot then
    free[freeCount] = nil
    freeCount = freeCount - 1
    return slot
  end
  slot = {}
  slot.done = function(ok)
    local key = slot.key
    slot.queued = false
    if not key then
      release(slot)
    elseif ok then
      slot.at, slot.limit = now(), paceLimit()
    elseif fetching[key] == slot then
      close(key)
      pump()
    end
  end
  return slot
end

local function start(peer, addon, key)
  local slot = take()
  slot.key, slot.peer, slot.queued, slot.announced, slot.limit = key, peer, true, false, nil
  fetching[key] = slot
  live = live + 1
  loads[peer] = (loads[peer] or 0) + 1
  clearLate(key)
  arm()
  local slots = asks[peer] or { addon = addon }
  asks[peer] = slots
  slots[#slots + 1] = slot
end

local function ask(peer, slots)
  local addon, names = slots.addon, {}
  for i = 1, #slots do
    names[i] = sub(slots[i].key, len(addon) + 2)
  end
  local function done(ok)
    for i = 1, #slots do
      slots[i].done(ok)
    end
  end
  if not Channel.whisper(PREFIX, peer, "G:" .. addon .. "." .. concat(names, ","), done, addon) then
    for i = 1, #slots do
      local key = slots[i].key
      slots[i].queued = false
      close(key)
      holders[key] = nil
    end
  end
end

local function pick(key, addon, name)
  local list = holders[key]
  if not list then
    return nil, false
  end
  local current = now()
  local mine = Keys.get(addon, name)
  local best, bestLoad, ties = nil, nil, 0
  local usable, retry = false, nil
  for peer, held in pairs(list) do
    if Queue.isOffline(peer) or not wanted(addon, name, held.state, mine) then
      list[peer] = nil
    elseif muted(peer) then
      retry = (retry and retry < mute[peer]) and retry or mute[peer]
    else
      usable = true
      if held.skip <= current then
        local load = loads[peer] or 0
        local open = asks[peer] and asks[peer].addon == addon
        if load == 0 or open and load < mayAsk(peer) then
          load = open and 0 or held.far and 1 or 2
          if not bestLoad or load < bestLoad then
            best, bestLoad, ties = peer, load, 1
          elseif load == bestLoad then
            ties = ties + 1
            if random(ties) == 1 then
              best = peer
            end
          end
        end
      end
    end
  end
  return best, usable, retry
end

pump = function()
  if live > 0 and not ready then
    return
  end
  ready = false
  local count = wLast - wFirst + 1
  while count > 0 and live < FETCH_WINDOW do
    count = count - 1
    local index = wFirst
    local key = wKey[index]
    wKey[index] = nil
    wFirst = index + 1
    if key then
      local addon, name = match(key, "^([%w_]+)%.([%w_]+)$")
      local peer, any, retry = pick(key, addon, name)
      if peer then
        waiting[key] = nil
        start(peer, addon, key)
      elseif any then
        wLast = wLast + 1
        wKey[wLast] = key
      elseif retry then
        waiting[key] = nil
        delayed[key] = retry
        arm()
      else
        waiting[key] = nil
        holders[key] = nil
      end
    end
  end
  if wFirst > wLast then
    wFirst, wLast = 1, 0
  end
  for peer, slots in pairs(asks) do
    asks[peer] = nil
    ask(peer, slots)
  end
end
end

enqueue = function(key)
  if fetching[key] or waiting[key] or delayed[key] then
    return
  end
  wLast = wLast + 1
  wKey[wLast] = key
  waiting[key] = true
  ready = true
end

do
local NOTE_DELAY = 10

function Hooks.onAnnounced(sender, body)
  local addon, name, state = match(body, "^([%w_]+)%.([%w_]+):(%d+)$")
  if not addon or sender == selfName() then
    return
  end
  state = Keys.read(name, state)
  if not state or not wanted(addon, name, state, Keys.get(addon, name)) then
    return
  end
  local key = addon .. "." .. name
  addHolder(key, sender, state)
  if not fetching[key] and not waiting[key] and not delayed[key] then
    delayed[key] = now() + random() * NOTE_DELAY
    arm()
  end
end
end

do
local COHORT_TTL = 60

function Hooks.onKeysStream(sender, body, addon)
  if not match(addon, "^[%w_]+$") then
    return refuse(sender, addon, "addon name is not letters, digits or underscores")
  end
  for name, state in gmatch(body, "([%w_]+)=(%d+)") do
    local reason
    state, reason = Keys.read(name, state)
    if reason then
      refuse(sender, addon .. "." .. name, reason)
    else
      local mine = Keys.get(addon, name)
      local new = wanted(addon, name, state, mine)
      if new and bare[addon] then
        Share.learn(addon, name, state, sender)
      elseif new then
        local key = addon .. "." .. name
        addHolder(key, sender, state)
        local entry = asked[addon]
        if entry then
          for _, item in pairs(entry) do
            if item.first == sender then
              for peer in pairs(item.same) do
                addHolder(key, peer, state, true)
              end
            end
          end
        end
        local group = cohort[sender]
        if group and now() - group.at <= COHORT_TTL then
          local list = holders[key]
          for index = 1, #group do
            if not list[group[index]] then
              addHolder(key, group[index], state, true)
            end
          end
        end
        enqueue(key)
      end
    end
  end
  pump()
end
end

do
local SERVED_KEEP = 8
local SERVED_LIST = 3
local RETRY_MIN, RETRY_MAX = 2, 5
local SERVE_MAX = Share.SERVE_MAX
local function unserve(rest)
  local count = (serving[rest] or 1) - 1
  serving[rest] = count > 0 and count or nil
end
local function waitLine(key, seconds)
  return "W:" .. key .. ":" .. seconds
end

local function parseWait(rest)
  local key, seconds = match(rest, "^([%w_]+%.[%w_]+):(%d+)$")
  return key, tonumber(seconds)
end

local function replyDelay()
  local seconds = Queue.peerLength() * Queue.SEND_INTERVAL
  if seconds <= FETCH_TIMEOUT / 2 then
    return nil
  end
  return seconds < ACK_MAX and ceil(seconds) or ACK_MAX
end

local function serve(sender, addon, name)
  local key = addon .. "." .. name
  if throttled(sender, "G" .. key) then
    return
  end
  local held, state = Share.get(addon, name)
  local ok = false
  if state and (serving[key] or 0) >= SERVE_MAX and understands(sender) then
    local sent = servedTo[key]
    local names = {}
    if sent and sent.state == state then
      for index = #sent, 1, -1 do
        if sent[index] ~= sender and #names < SERVED_LIST then
          names[#names + 1] = sent[index]
        end
      end
    end
    recent[sender .. ":G" .. key] = nil
    Channel.whisper(PREFIX, sender, "Y:" .. key .. ":" .. concat(names, ","), nil, addon)
    return
  end
  local body = state and state .. "|" .. (held or "")
  if state and not streamFits(addon, "D", key, body) then
    state = nil
  end
  if state then
    local delay = understands(sender) and replyDelay()
    if delay then
      Channel.whisper(PREFIX, sender, waitLine(key, delay), nil, addon)
    end
    serving[key] = (serving[key] or 0) + 1
    ok = push("data", sender, "D", key, body, addon, function(sentOk)
      unserve(key)
      if sentOk then
        local sent = servedTo[key]
        if not sent or sent.state ~= state then
          sent = { state = state }
          servedTo[key] = sent
        end
        for index = #sent, 1, -1 do
          if sent[index] == sender then
            table.remove(sent, index)
          end
        end
        sent[#sent + 1] = sender
        if #sent > SERVED_KEEP then
          table.remove(sent, 1)
        end
      end
    end)
    if not ok then
      unserve(key)
    end
  end
  if not ok then
    recent[sender .. ":G" .. key] = nil
    Channel.whisper(PREFIX, sender, "X:" .. key, nil, addon)
  end
end

function Hooks.onWhisper(sender, text)
  local op, rest = match(text, "^(%a):(.*)$")
  if op == "G" then
    local addon, names = match(rest, "^([%w_]+)%.([%w_,]+)$")
    for name in gmatch(names or "", "[^,]+") do
      serve(sender, addon, name)
    end
  elseif op == "W" then
    local key, seconds = parseWait(rest)
    if not key then
      return refuse(sender, rest, "wait notice is not a key and a number of seconds")
    end
    local fetch = fetching[key]
    if fetch and fetch.peer == sender and not fetch.queued and not fetch.announced then
      fetch.announced = true
      fetch.at = now() + (seconds < ACK_MAX and seconds or ACK_MAX)
    end
  elseif op == "X" then
    local fetch = fetching[rest]
    if fetch and fetch.peer == sender then
      heardAnswer(sender)
      local list = holders[rest]
      if list then
        list[sender] = nil
      end
      close(rest)
      touch(sender)
      enqueue(rest)
      pump()
    end
  elseif op == "H" then
    local group = { at = now() }
    local me = selfName()
    for name in gmatch(rest, "[^,:|]+") do
      if name ~= me and name ~= sender and #group < COHORT_MAX then
        group[#group + 1] = name
      end
    end
    cohort[sender] = group
    for key, list in pairs(holders) do
      local held = list[sender]
      if held then
        for index = 1, #group do
          if not list[group[index]] then
            addHolder(key, group[index], held.state, true)
          end
        end
      end
    end
  elseif op == "Y" then
    local key, names = match(rest, "^([%w_]+%.[%w_]+):(.*)$")
    local fetch = key and fetching[key]
    if fetch and fetch.peer == sender then
      heardAnswer(sender)
      local list = holders[key]
      local held = list and list[sender]
      if held then
        local me = selfName()
        for name in gmatch(names, "[^,:|]+") do
          if name ~= me and name ~= sender then
            addHolder(key, name, held.state, true)
          end
        end
      end
      close(key)
      touch(sender)
      delayed[key] = now() + RETRY_MIN + random() * (RETRY_MAX - RETRY_MIN)
      arm()
      pump()
    end
  end
end
end

do
function Hooks.onDataPart(sender, id)
  local fetch = fetching[id]
  if fetch and fetch.peer == sender and not fetch.queued then
    heardAnswer(sender)
    touch(sender)
  end
end

local received = { keys = 0, ms = 0 }
local function stopwatch()
  return debugprofilestop and debugprofilestop() or 0
end

local timing = false

function Share.setTiming(on)
  timing = on and true or false
end

function Share.timingOn()
  return timing
end

local function tally(began)
  received.keys = received.keys + 1
  if began and timing then
    received.ms = received.ms + (stopwatch() - began)
  end
end

function Share.receiveStats()
  return { keys = received.keys, ms = received.ms }
end

local function deliver(sender, addon, name, state, text, key)
  local held = texts()
  local own = held[addon]
  if not own then
    own = {}
    held[addon] = own
  end
  own[name] = text
  dropPacked(addon, name)
  local began = timing and stopwatch() or nil
  Share.learn(addon, name, state, sender)
  tally(began)
  Share.received = Share.received + 1
  Log.trace("share", nil, key, len(text))
end

function Hooks.onDataStream(sender, body, id)
  local fetch = fetching[id]
  if fetch and fetch.peer == sender then
    close(id)
  elseif late[id] == sender and now() - lateAt[id] <= LATE_TTL then
    local waited = floor(now() - lateAt[id]) + lateLimit[id]
    slow[sender] = { seconds = waited, at = now() }
    Problems.reject("EbonAPI", "SHARE.LATE_ANSWER", paceFacts({
      reason = sender, peer = sender, key = id, seconds = waited,
    }))
    clearLate(id)
  else
    return
  end
  heardAnswer(sender)
  holders[id], delayed[id] = nil, nil
  touch(sender)
  local addon, name = match(id, "^([%w_]+)%.([%w_]+)$")
  local state, text = match(body, "^([^|]*)|(.*)$")
  local reason
  if not addon then
    reason = "stream id is not addon.key"
  elseif not state then
    reason = "body has no state before the first |"
  else
    state, reason = Keys.read(name, state)
  end
  if not reason and len(text) > TEXT_MAX then
    reason = "text of " .. len(text) .. " characters exceeds " .. TEXT_MAX
  end
  if not reason then
    local mine = Keys.get(addon, name)
    if not wanted(addon, name, state, mine) then
      reason = "the state is not newer than the one already held"
    end
  end
  if reason then
    refuse(sender, id, reason)
    pump()
    return
  end
  deliver(sender, addon, name, state, text, id)
  pump()
end

local function unescape(text)
  local bad = false
  local plain = string.gsub(text, "`(%x?%x?)", function(code)
    if len(code) ~= 2 then
      bad = true
      return ""
    end
    return string.char(tonumber(code, 16))
  end)
  if bad then
    return nil
  end
  return plain
end

function Hooks.onDirectLine(sender, body)
  local addon, name, state, text = match(body, "^([%w_]+)%.([%w_]+):(%d+):(.*)$")
  if addon then
    state = Keys.read(name, state)
    text = unescape(text)
  end
  if not addon or not state or not text or len(text) > TEXT_MAX or not wanted(addon, name, state, Keys.get(addon, name)) then
    Share.refused = Share.refused + 1
    return
  end
  if WORTH[addon] and not Keys.get(addon, name) and not WORTH[addon](name, text) then
    return
  end
  local key = addon .. "." .. name
  if waiting[key] then
    for index = wFirst, wLast do
      if wKey[index] == key then
        wKey[index] = false
      end
    end
    waiting[key] = nil
  end
  holders[key], delayed[key] = nil, nil
  deliver(sender, addon, name, state, text, key)
end
end

do
local DIRECT_DELAY = Share.DIRECT_DELAY

function Hooks.onKeyChanged(_, addon, name, state)
  if not enabled then
    return
  end
  local before = lastMine
  lastMine = Keys.globalDigest()
  if inbound then
    if sentFrom then
      sentFrom = false
    end
    return
  end
  if state == nil or not before then
    sentFrom = false
    return
  end
  if sentFrom == false and outCount == 0 then
    sentFrom = nil
  end
  if sentFrom == nil then
    sentFrom = before
  end
  local key = addon .. "." .. name
  if not outbox[key] then
    outbox[key] = true
    outCount = outCount + 1
    outOrder[outCount] = key
  end
  if not outAt then
    outAt = now() + DIRECT_DELAY
    arm()
  end
end
end

do
local JOIN_DELAY = Share.JOIN_DELAY
local function schedule(delay)
  if not announceAt then
    announceAt = now() + delay
    arm()
  end
end

function Hooks.onJoined()
  schedule(JOIN_DELAY)
  if outCount > 0 and not outAt then
    outAt = now()
    arm()
  end
end
end

function Hooks.onPeerOffline(_, name)
  peers[name] = nil
  replies[name] = nil
  near[name] = nil
  if partner == name then
    partner = nil
  end
  forget(name)
  cohort[name] = nil
  for id, list in pairs(lists) do
    if list.peer == name then
      lists[id] = nil
    end
  end
  for key, fetch in pairs(fetching) do
    if fetch.peer == name then
      close(key)
      enqueue(key)
    end
  end
  pump()
end

do
local PEER_TTL = 600

round = function()
  local current = now()
  local candidates = {}
  local mine = Keys.globalDigest()
  for peer, info in pairs(peers) do
    if current - info.at > PEER_TTL then
      peers[peer] = nil
    elseif info.digest ~= mine then
      candidates[#candidates + 1] = peer
    end
  end
  if next(peers) == nil then
    rounding = false
    Bus.untick("EbonAPI:share-round")
  end
  if #candidates == 0 or busy() then
    return
  end
  sort(candidates)
  whisperLine(candidates[random(#candidates)], OPS.line)
end
end

do
local lastManual = nil
local MANUAL_COOLDOWN = Share.MANUAL_COOLDOWN

function Share.announce()
  local current = now()
  if lastManual and current - lastManual < MANUAL_COOLDOWN then
    return false
  end
  if not announce() then
    return false
  end
  lastManual = current
  return true
end
end

function Share.beacon()
  return announce()
end

function Share.summary()
  local addons = Keys.addons()
  local keys = 0
  for i = 1, #addons do
    keys = keys + Keys.count(addons[i])
  end
  return keys, #addons, Lib.count(peers), Share.received, Share.refused
end

function Share.peerCount()
  return Lib.count(peers)
end

function Share.peerLevel(name)
  local info = peers[name]
  return info and info.level
end

function Share.isFetching(addon, name)
  return fetching[addon .. "." .. name] ~= nil
end

function Share.view()
  local current = now()
  local rows, index, held = {}, {}, {}
  for _, list in pairs(holders) do
    for peer in pairs(list) do
      held[peer] = (held[peer] or 0) + 1
    end
  end
  local function row(peer)
    if index[peer] then
      return
    end
    local info, seen = peers[peer], slow[peer]
    local item = {
      peer = peer, inflight = loads[peer] or 0, keys = held[peer] or 0, answered = answered[peer] and true or false,
      slow = seen and seen.seconds or nil, level = info and info.level or nil,
      heard = info and current - info.at or nil, timeout = timeoutOf(peer),
    }
    if muted(peer) then
      item.muted, item.step = mute[peer] - current, muteStep[peer]
    end
    index[peer] = item
    rows[#rows + 1] = item
  end
  for _, source in ipairs({ peers, loads, mute, slow, held }) do
    for peer in pairs(source) do
      row(peer)
    end
  end
  sort(rows, function(x, y)
    if x.inflight ~= y.inflight then
      return x.inflight > y.inflight
    end
    return x.peer < y.peer
  end)
  local flights = {}
  for key, fetch in pairs(fetching) do
    flights[#flights + 1] = {
      key = key, peer = fetch.peer, queued = fetch.queued and true or false,
      age = not fetch.queued and current - fetch.at or nil, limit = allowedFor(fetch),
    }
  end
  sort(flights, function(x, y)
    return (x.age or -1) > (y.age or -1)
  end)
  return {
    window = FETCH_WINDOW, perPeer = FETCH_PER_PEER, live = live, timeout = paceLimit(),
    waiting = wFirst <= wLast and wLast - wFirst + 1 or 0, delayed = Lib.count(delayed), late = Lib.count(late),
  }, rows, flights
end

function Share.isMuted(peer)
  return muted(peer)
end

function Share.isWaiting(addon, name)
  return waiting[addon .. "." .. name] ~= nil
end

local CHANNEL_HOOKS = {
  { OPS.beacon, Hooks.onChannelLine }, { "S", Hooks.onChannelServed },
  { "U", Hooks.onDirectLine }, { "N", Hooks.onAnnounced },
}
local STREAM_HOOKS = {
  { OPS.line, Hooks.onLineStream }, { OPS.reply, Hooks.onLineStream }, { OPS.packets, Hooks.onPacketsStream },
  { OPS.fine, Hooks.onFineStream }, { OPS.refs, Hooks.onRefsStream }, { OPS.names, Hooks.onNamesStream },
  { OPS.list, Hooks.onKeysStream },
  { "D", Hooks.onDataStream, Hooks.onDataPart },
}
local EVENT_HOOKS = {
  { "SHARE_KEY_CHANGED", Hooks.onKeyChanged }, { "PEER_OFFLINE", Hooks.onPeerOffline },
  { "CHANNEL_JOINED", Hooks.onJoined },
}

local function dropWorthless(byText)
  return function()
    for addon, isWorth in pairs(WORTH) do
      local names = Keys.names(addon)
      for i = 1, #names do
        local name = names[i]
        if not isWorth(name) or byText and not isWorth(name, (Share.get(addon, name)) or "") then
          Share.remove(addon, name)
        end
      end
    end
    freeNow()
    return true
  end
end

function Share.enable()
  if enabled then
    return false
  end
  enabled = true
  texts()
  store:MigrateOnce("shares-worth-keeping-" .. EbonAPI.Profile.ERA, nil, dropWorthless(true))
  store:MigrateOnce("shares-names-" .. LEVEL .. "-places", nil, dropWorthless(false))
  lastMine = Keys.globalDigest()
  for addon in pairs(EbonAPI._addons) do
    Share.unpack(addon)
  end
  for _, item in ipairs(CHANNEL_HOOKS) do
    Channel.on(NAME, item[1], item[2])
  end
  Whisper.on(PREFIX, Hooks.onWhisper)
  for _, item in ipairs(STREAM_HOOKS) do
    Whisper.onStream(PREFIX, item[1], item[2], item[3])
  end
  for _, item in ipairs(EVENT_HOOKS) do
    EbonAPI:On(item[1], item[2])
  end
  EbonAPI.Legacy.enable()
  return true
end

local function wipe(t)
  for key in pairs(t) do t[key] = nil end
end

function Share.disable()
  if not enabled then
    return false
  end
  enabled = false
  for _, item in ipairs(CHANNEL_HOOKS) do
    Channel.off(NAME, item[1], item[2])
  end
  Whisper.off(PREFIX, Hooks.onWhisper)
  for _, item in ipairs(STREAM_HOOKS) do
    Whisper.offStream(PREFIX, item[1], item[2])
  end
  for _, item in ipairs(EVENT_HOOKS) do
    EbonAPI:Off(item[1], item[2])
  end
  EbonAPI.Legacy.disable()
  Bus.untick("EbonAPI:share-round")
  Bus.untick("EbonAPI:share")
  for _, t in ipairs({ peers, replies, near }) do wipe(t) end
  partner = nil
  for key in pairs(fetching) do close(key) end
  for index = wFirst, wLast do wKey[index] = nil end
  for _, t in ipairs({ waiting, holders, asked, delayed, loads, serving, servedTo, cohort, recent, answered, slow, lost, outbox, lists }) do wipe(t) end
  for key in pairs(late) do clearLate(key) end
  for key in pairs(mute) do mute[key], muteStep[key] = nil, nil end
  for index = 1, outCount do outOrder[index] = nil end
  for index = winFirst, winLast do winAt[index], winLines[index] = nil, nil end
  outCount = 0
  outAt = nil
  inbound = false
  winFirst, winLast = 1, 0
  wFirst, wLast = 1, 0
  ticking = false
  rounding = false
  serveUntil = nil
  announceAt = nil
  return true
end

function Handle:Share(name, state, text)
  return Share.set(self.addonName, name, state, text)
end

function Handle:NextShareState(previous)
  return Share.nextState(previous)
end

function Handle:ShareFits(name, state, text)
  return Share.fits(self.addonName, name, state, text)
end

function Handle:Unshare(name)
  return Share.remove(self.addonName, name)
end

function Handle:ForgetShared(name)
  return Share.forget(self.addonName, name)
end

function Handle:GetShared(name, addon)
  return Share.get(addon or self.addonName, name)
end

function Handle:SharedNames(addon)
  return Keys.names(addon or self.addonName)
end

function Handle:ShareRule(fn)
  if fn ~= nil and type(fn) ~= "function" then
    error("EbonAPI: " .. self.addonName .. ": ShareRule expects a function or nil, got " .. type(fn), 2)
  end
  rules[self.addonName] = fn
  return true
end

function Handle:SyncShares()
  return Share.announce()
end

EbonAPI:AddTeardown(function(handle)
  rules[handle.addonName] = nil
end)

EbonAPI:On("ADDON_CONNECTED", function(_, addon)
  Share.unpack(addon)
end)
Bus.onCore("PLAYER_LOGOUT", Share.pack)
