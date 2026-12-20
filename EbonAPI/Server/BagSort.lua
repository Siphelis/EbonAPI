local EbonAPI = EbonAPI

local BagSort = {}
EbonAPI.BagSort = BagSort

local CLIENT_MODULE = "bagsort"
local BROOM = "Interface\\AddOns\\ProjectEbonhold\\DragonUI\\Textures\\UI\\BagSortBroom"
local SORTERS = { bags = "SortPlayerBags", bank = "SortBankBags", guild = "SortGuildBankTab" }

local function report(err)
  local handler = geterrorhandler and geterrorhandler()
  if handler then handler(err) end
end

BagSort.Report = report

function BagSort.Guard(fn, ...)
  local ok, err = pcall(fn, ...)
  if not ok then report(err) end
  return ok
end

local function sorter(kind)
  local name = SORTERS[kind]
  local dragon = rawget(_G, "DragonUI")
  if not name or type(dragon) ~= "table" or type(dragon.IsModuleEnabled) ~= "function" then return nil end
  local ok, on = pcall(dragon.IsModuleEnabled, dragon, CLIENT_MODULE)
  local fn = ok and on and dragon[name]
  return type(fn) == "function" and fn or nil
end

function BagSort.Icon()
  return BROOM
end

function BagSort.Available(kind)
  return sorter(kind) ~= nil
end

function BagSort.Run(kind)
  local fn = sorter(kind)
  if not fn then return false end
  return BagSort.Guard(fn)
end
