local EbonAPI = EbonAPI

local BagWindows = {}
EbonAPI.BagWindows = BagWindows

local claimed
local flagged = false
local ready = false
local waitingLoad = false
local waitingCombat = false
local queue = {}
local onRegen

local guard = EbonAPI.BagSort.Guard

local function bagsterApplied(dragon)
  local holder = rawget(dragon, "BagsterModule")
  if type(holder) ~= "table" then return false end
  local inner = holder.BagsterModule
  return type(inner) == "table" and inner.applied and true or false
end

local function flag()
  if flagged then return true end
  local dragon = rawget(_G, "DragonUI")
  if type(dragon) ~= "table" then return false end
  flagged = true
  if rawget(dragon, "bagAddon") == nil then
    dragon.bagAddon = claimed
  end
  return true
end

local function settle()
  ready = true
  local list = queue
  queue = {}
  for i = 1, #list do
    guard(list[i])
  end
end

local function withdraw()
  local dragon = rawget(_G, "DragonUI")
  local restore = type(dragon) == "table" and bagsterApplied(dragon) and rawget(dragon, "RestoreBagsterSystem")
  if type(restore) == "function" then
    if InCombatLockdown() then
      if not waitingCombat then
        waitingCombat = true
        EbonAPI.Bus.onCore("PLAYER_REGEN_ENABLED", onRegen)
      end
      return
    end
    guard(restore)
  end
  settle()
end

onRegen = function()
  EbonAPI.Bus.offCore("PLAYER_REGEN_ENABLED", onRegen)
  waitingCombat = false
  withdraw()
end

local function onAddonLoaded(name)
  if name ~= "ProjectEbonhold" then return end
  EbonAPI.Bus.offCore("ADDON_LOADED", onAddonLoaded)
  waitingLoad = false
  flag()
end

function BagWindows.Claim(name)
  if type(name) ~= "string" or name == "" then return false end
  if claimed then return claimed == name end
  claimed = name
  if not flag() and not waitingLoad then
    waitingLoad = true
    EbonAPI.Bus.onCore("ADDON_LOADED", onAddonLoaded)
  end
  withdraw()
  return true
end

function BagWindows.WhenReady(fn)
  if type(fn) ~= "function" then return false end
  if ready then
    fn()
  else
    queue[#queue + 1] = fn
  end
  return true
end
