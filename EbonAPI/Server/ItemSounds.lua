local EbonAPI = EbonAPI

local ItemSounds = {}
EbonAPI.ItemSounds = ItemSounds

local data = EbonAPI.ItemSoundData
local byte, floor = string.byte, math.floor

local VARIANT, CHUNK = 1000000, 10000
local FIRST, SKIPPED, SIGNS = 35, 92, 91
local VALUES = #data.putDown + 1
local SHORT = 4
local LONG = VALUES * SHORT
local RADIX = SIGNS - LONG

local function groupOf(itemID)
  if type(itemID) ~= "number" or itemID < 1 then return 0 end
  local base = itemID % VARIANT
  local runs = data[floor(base / CHUNK)]
  if not runs then return 0 end
  local left, long, value = base % CHUNK, 0, 0
  for i = 1, #runs do
    local sign = byte(runs, i)
    sign = sign - (sign > SKIPPED and FIRST + 1 or FIRST)
    if sign >= LONG then
      long = long * RADIX + sign - LONG
    else
      value = sign % VALUES
      left = left - long * SHORT - floor(sign / VALUES) - 1
      if left < 0 then return value end
      long = 0
    end
  end
  return value
end

local function play(names, itemID)
  local name = names[groupOf(itemID)]
  if name then PlaySound(name) end
end

function ItemSounds.PickUp(itemID)
  play(data.pickUp, itemID)
end

function ItemSounds.PutDown(itemID)
  play(data.putDown, itemID)
end
