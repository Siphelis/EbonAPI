EbonAPI = EbonAPI or {}
EbonAPI.GroundMap = {}

local GroundMap = EbonAPI.GroundMap
local Bus, DB, Ebonhold = EbonAPI.Bus, EbonAPI.DB, EbonAPI.Ebonhold

local type, pairs, tonumber = type, pairs, tonumber
local floor, sort, concat = math.floor, table.sort, table.concat

local ADDON, OWNER = "EbonAPI", "EbonAPI.GroundMap"
local CELL, OFFSET, STRIDE, EVERY = 16, 2048, 4096, 0.5
local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

local ENCODE, DECODE = {}, {}
local store, sets, lastMap, lastKey
local revision = 0

GroundMap.CELL, GroundMap.STRIDE = CELL, STRIDE

for i = 1, 64 do
  local ch = ALPHABET:sub(i, i)
  ENCODE[i - 1] = ch
  DECODE[ch:byte()] = i - 1
end

local function encode(set)
  local keys, n = {}, 0

  for key in pairs(set) do
    n = n + 1
    keys[n] = key
  end

  sort(keys)

  local parts, count, previous = {}, 0, 0

  for i = 1, n do
    local value = keys[i] - previous
    previous = keys[i]

    while value >= 32 do
      count = count + 1
      parts[count] = ENCODE[value % 32 + 32]
      value = floor(value / 32)
    end

    count = count + 1
    parts[count] = ENCODE[value]
  end

  return concat(parts)
end

local function decode(text)
  local set = {}
  local key, value, shift = 0, 0, 1

  for i = 1, #text do
    local digit = DECODE[text:byte(i)]

    if not digit then return set end

    if digit >= 32 then
      value = value + (digit - 32) * shift
      shift = shift * 32
    else
      key = key + value + digit * shift
      set[key] = true
      value, shift = 0, 1
    end
  end

  return set
end

local function loaded()
  if sets then return sets end
  if not DB.isAttached() then return nil end

  store = DB.store(ADDON, { account = { groundMap = {} } })
  sets = {}

  local saved = store.account.groundMap

  if saved.size == CELL and type(saved.maps) == "table" then
    for map, text in pairs(saved.maps) do
      if type(text) == "string" then sets[map] = decode(text) end
    end
  end

  return sets
end

function GroundMap.Cell(x, y)
  return floor(x / CELL), floor(y / CELL)
end

function GroundMap.Key(cx, cy)
  return (cx + OFFSET) * STRIDE + (cy + OFFSET)
end

function GroundMap.Split(key)
  return floor(key / STRIDE) - OFFSET, key % STRIDE - OFFSET
end

function GroundMap.Cells(continent)
  local all = loaded()

  return all and all[continent]
end

function GroundMap.Revision()
  return revision
end

local function mark()
  if IsInInstance() or IsFlying() or UnitOnTaxi("player") or UnitIsDeadOrGhost("player") then return end

  local position = Ebonhold.PlayerPosition()
  local map = position and tonumber(position.serverMap)
  local all = map and loaded()

  if not all then return end

  local key = GroundMap.Key(GroundMap.Cell(position.west, position.north))

  if map == lastMap and key == lastKey then return end

  lastMap, lastKey = map, key

  local cells = all[map]

  if not cells then
    cells = {}
    all[map] = cells
  end

  if not cells[key] then
    cells[key] = true
    revision = revision + 1
  end
end

local function save()
  if not sets then return end

  local maps = {}

  for map, set in pairs(sets) do
    maps[map] = encode(set)
  end

  store.account.groundMap = { size = CELL, maps = maps }
end

Bus.tick("EbonAPI:groundmap", EVERY, mark, OWNER)
Bus.on("PLAYER_LOGOUT", save, OWNER)
