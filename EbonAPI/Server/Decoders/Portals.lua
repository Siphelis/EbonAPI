local Decoders, Bus = EbonAPI.Decoders, EbonAPI.Bus

local type, tonumber, pairs, ipairs = type, tonumber, pairs, ipairs
local find, match, gmatch = string.find, string.match, string.gmatch
local sort = table.sort

local Portals = {}
EbonAPI.Portals = Portals

local mapId, openSet, closedUntil = nil, nil, {}
local cache, cacheData, cacheUntil = nil, nil, nil
local index, indexData = nil, nil
local isOpen = {}

local REACH, REACH_AFTER = 100, 40
local SETTLE = 5
local LONGEST, LONGEST_AFTER = 300, 30
local CLICK = 1
local ANSWER = 1
local OWNER = "EbonAPI.Portals"
local SETTLED, WATCH, OVER, PASSED = "EbonAPI:portal.settled", "EbonAPI:portal.watch", "EbonAPI:portal.over", "EbonAPI:portal.passed"
local inside, fought, lastLeft
local endsAt, hovered, listening
local pressedAt, quiet, purse

local function portalData()
  local pe = _G.ProjectEbonhold

  if type(pe) == "table" and type(pe.PortalData) == "table" then return pe.PortalData end

  return nil
end

local function indexOf(data)
  if index and indexData == data then return index end

  index, indexData = {}, data

  for area, zone in pairs(data) do
    if type(zone) == "table" and type(zone.portals) == "table" then
      for _, portal in ipairs(zone.portals) do
        index[portal.id] = { id = portal.id, map = zone.map, area = area, x = portal.x, y = portal.y }
      end
    end
  end

  return index
end

local function byId(a, b)
  return a.id < b.id
end

local function build()
  local data = portalData()
  local list = {}
  local nextExpiry = nil

  cacheData = data

  if data then
    local entries = indexOf(data)

    if openSet then
      for id in pairs(openSet) do
        local entry = entries[id]

        if entry then
          list[#list + 1] = entry
        end
      end
    else
      local now = GetTime()

      for id, entry in pairs(entries) do
        local deadline = closedUntil[id]

        if entry.map == mapId then
          if deadline and now < deadline then
            if not nextExpiry or deadline < nextExpiry then nextExpiry = deadline end
          else
            list[#list + 1] = entry
          end
        end
      end
    end

    sort(list, byId)
  end

  isOpen = {}

  for _, entry in ipairs(list) do isOpen[entry.id] = true end

  cache, cacheUntil = list, nextExpiry
end

function Portals.Open()
  if mapId == nil then return nil end

  if not cache or cacheData ~= portalData() or (cacheUntil and GetTime() >= cacheUntil) then
    build()
  end

  return cache, mapId
end

function Portals.Spot(id)
  local data = portalData()

  return data and indexOf(data)[id]
end

local revealed = {
  __index = function(_, id)
    return Portals.Open() and isOpen[id]
  end,
}

function Portals.Reveal(shown)
  local db = _G.ProjectEbonholdDB or {}
  local who = GetRealmName() .. "-" .. UnitName("player")

  _G.ProjectEbonholdDB = db
  db.portalsFound = db.portalsFound or {}
  db.portalsFound[who] = setmetatable(db.portalsFound[who] or {}, shown and revealed or nil)
end

local function touch()
  cache = nil
  EbonAPI:Emit("SERVER_PORTALS")
end

local function away()
  local north, west = EbonAPI.Ebonhold.PlayerSpot()

  if not north then return nil end

  local dn, dw = north - inside.x, west - inside.y
  local reach = endsAt and GetTime() >= endsAt and REACH_AFTER or REACH

  return dn * dn + dw * dw > reach * reach
end

local function forgetClick()
  Bus.untick(PASSED)
end

local function onError(text)
  if text == ERR_USE_TOO_FAR or text == ERR_TOO_FAR_TO_INTERACT then forgetClick() end
end

local function onHover()
  hovered = UnitName("mouseover") or hovered
end

local onCountdown

local function leave()
  local id, survivor = inside.id, fought

  inside, fought, endsAt, hovered, lastLeft = nil, nil, nil, nil, id
  Bus.untick(WATCH)
  Bus.untick(SETTLED)
  Bus.untick(OVER)
  Bus.untick(PASSED)
  Bus.off("PLAYER_DEAD", leave, OWNER)
  Bus.off("LOOT_OPENED", forgetClick, OWNER)
  Bus.off("UI_ERROR_MESSAGE", onError, OWNER)
  Bus.off("UPDATE_MOUSEOVER_UNIT", onHover, OWNER)
  Bus.off("CHAT_MSG_RAID_BOSS_EMOTE", onCountdown, OWNER)
  EbonAPI:Emit("SERVER_PORTAL_LEFT", id, survivor)
end

function onCountdown(text)
  local left = tonumber(match(text, "%d+"))

  if left and left < LONGEST then
    endsAt = GetTime() + left
    Bus.after(OVER, left + LONGEST_AFTER, leave, OWNER)
  end
end

local function watchDistance()
  if away() then leave() end
end

local function settle()
  fought = fought or UnitAffectingCombat("player")

  if fought then
    Bus.tick(WATCH, 1, watchDistance, OWNER)
  else
    leave()
  end
end

local function wealth()
  local orbs = EbonAPI.State.GetOrbs()

  return (EbonAPI.State.RunAshes() or 0) + (orbs and orbs.charges or 0)
end

local function pass()
  if wealth() > purse then return end

  if GossipFrame:IsShown() or UnitCastingInfo("player") or UnitChannelInfo("player") then
    quiet = false
  elseif quiet then
    leave()
    return
  else
    quiet = true
  end

  Bus.after(PASSED, ANSWER, pass, OWNER)
end

local function onDoor()
  if not GameTooltip:IsShown() then return false end

  if UnitExists("mouseover") then
    return not (UnitIsDead("mouseover") or UnitPlayerControlled("mouseover") or UnitCanAttack("player", "mouseover"))
  end

  local title = GameTooltipTextLeft1:GetText()

  return title and not (hovered and find(title, hovered, 1, true))
end

local function isOver()
  if endsAt then return GetTime() >= endsAt end

  return not UnitAffectingCombat("player")
end

local function listen()
  listening = true

  WorldFrame:HookScript("OnMouseDown", function(_, button)
    if button == "RightButton" then pressedAt = inside and onDoor() and GetTime() end
  end)

  WorldFrame:HookScript("OnMouseUp", function(_, button)
    if button ~= "RightButton" or not inside or not pressedAt then return end

    if GetTime() - pressedAt <= CLICK and isOver() then
      quiet, purse = true, wealth()
      Bus.after(PASSED, ANSWER, pass, OWNER)
    end
  end)
end

local function enter(id, mine)
  if inside then
    fought = fought or (mine and id == inside.id)
    return
  end

  local portal = id ~= lastLeft and Portals.Spot(id)

  if not portal then return end

  inside, fought = portal, mine

  if not mine and away() ~= false then
    inside = nil
    return
  end

  Bus.on("PLAYER_DEAD", leave, OWNER)
  Bus.on("LOOT_OPENED", forgetClick, OWNER)
  Bus.on("UI_ERROR_MESSAGE", onError, OWNER)
  Bus.on("UPDATE_MOUSEOVER_UNIT", onHover, OWNER)
  Bus.on("CHAT_MSG_RAID_BOSS_EMOTE", onCountdown, OWNER)
  Bus.after(SETTLED, SETTLE, settle, OWNER)
  Bus.after(OVER, LONGEST, leave, OWNER)

  if not listening then listen() end

  EbonAPI:Emit("SERVER_PORTAL_ENTERED", id)
end

function Portals.Inside()
  return inside and inside.id
end

local function parseEntries(text)
  local out = {}

  for raw in gmatch(text, "[^,]+") do
    local id, secs = match(raw, "^(%d+):(%d+)$")

    if id then
      out[#out + 1] = { tonumber(id), tonumber(secs) }
    end
  end

  return out
end

local function decodeList(body)
  local map, list = match(body or "", "^(%d+)|(.*)$")

  if not map then return nil, "bad_list" end

  local ids = match(list, "^open|(.*)$")

  if ids then
    local open = {}

    for id in gmatch(ids, "%d+") do
      open[tonumber(id)] = true
    end

    return { map = tonumber(map), open = open }
  end

  return { map = tonumber(map), closed = parseEntries(list) }
end

local function decodeState(body)
  local map, list = match(body or "", "^(%d+)|(.*)$")

  if not map then return nil, "bad_state" end

  return { map = tonumber(map), entries = parseEntries(list) }
end

local function decodeId(body)
  local map, id = match(body or "", "^(%d+)|(%d+)$")

  if not id then return nil, "bad_id" end

  return { map = tonumber(map), id = tonumber(id) }
end

local function applyList(value)
  mapId = value.map
  closedUntil = {}
  openSet = value.open
  lastLeft = nil

  if not openSet then
    local now = GetTime()

    for _, pair in ipairs(value.closed) do
      if pair[2] > 0 then closedUntil[pair[1]] = now + pair[2] end
    end
  end

  touch()

  if inside and inside.map ~= mapId then leave() end
end

local function applyState(value)
  if mapId == nil or value.map ~= mapId then return end

  local now = GetTime()

  for _, pair in ipairs(value.entries) do
    local id, secs = pair[1], pair[2]
    local shut = secs > 0
    local waiting = Portals.Open() and isOpen[id]

    closedUntil[id] = shut and (now + secs) or nil

    if openSet then openSet[id] = (not shut) or nil end

    if not shut and id == lastLeft then lastLeft = nil end

    if shut and waiting then enter(id, false) end
  end

  touch()
end

local function applySeen(value)
  if mapId == nil then return end

  closedUntil[value.id] = nil

  if openSet then openSet[value.id] = true end

  touch()
end

local function applyUsed(value)
  local own = mapId ~= nil and value.map == mapId

  if own then
    if openSet then
      openSet[value.id] = nil
    else
      closedUntil[value.id] = math.huge
    end

    cache = nil
  end

  enter(value.id, true)
  EbonAPI:Emit("SERVER_PORTAL_USED", value.id)

  if own then
    EbonAPI:Emit("SERVER_PORTALS")
  end
end

local function register(opcode, name, decode, apply)
  Decoders.register(opcode, { name = name, family = "Portals", mode = "event", decode = decode })
  Decoders.subscribe(opcode, apply)
end

register(1294, "SEND_TORMENT_PORTALS", decodeList, applyList)
register(1295, "SEND_TORMENT_PORTAL_STATE", decodeState, applyState)
register(1296, "SEND_TORMENT_PORTAL_SEEN", decodeId, applySeen)
register(1297, "SEND_TORMENT_PORTAL_USED", decodeId, applyUsed)
