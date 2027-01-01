local FOLDER, ns = ...

ns.Pace = {}

local Pace = ns.Pace
local Bus, DB = EbonAPI.Bus, EbonAPI.DB

local EVERY, WEIGHT = 1, 0.2
local BASE = { foot = 7, swim = 4.7222 }
local LEAST = { foot = 6.5, mount = 10, swim = 4.5 }

local store = DB.store(FOLDER, { character = { pace = {} } })

local function learn()
  local speed = GetUnitSpeed("player")

  if speed == 0 or not store.char or IsFlying() or IsFalling() or UnitOnTaxi("player") or UnitInVehicle("player") or UnitIsDeadOrGhost("player") then return end

  local way = IsSwimming() and "swim" or IsMounted() and "mount" or "foot"

  if speed < LEAST[way] then return end

  local known = store.char.pace

  known[way] = known[way] and known[way] + (speed - known[way]) * WEIGHT or speed
end

function Pace.Get()
  local known = store.char and store.char.pace or BASE

  return known.mount or known.foot or BASE.foot, known.swim or BASE.swim
end

Bus.tick(FOLDER .. ":pace", EVERY, learn, FOLDER)
