EbonAPI = EbonAPI or {}
EbonAPI.Migration = {}

local Migration = EbonAPI.Migration
local Lib, DB, Log = EbonAPI.Lib, EbonAPI.DB, EbonAPI.Log

local type, ipairs, next = type, ipairs, next
local gmatch, match = string.gmatch, string.match

local LEGACY_FIELD, CARRIER_FIELD = "X-EbonAPI-Legacy", "X-EbonAPI-Carrier"

local TAKEN, DONE, RECORDS = "taken", "done", "adoptions"

local SCOPES = {
  { field = "X-EbonAPI-Legacy-Variables", holder = function(store) return store.account end },
  { field = "X-EbonAPI-Legacy-CharacterVariables", holder = function(store) return store.char end },
}

local loadedCarriers = {}

function Migration.metadata(name, field)
  local value = GetAddOnMetadata(name, field)

  return type(value) == "string" and value ~= "" and value or nil
end

local metadata = Migration.metadata

local function carrierFolder(module)
  return metadata(module.name, LEGACY_FIELD)
end

local function variables(module, scope)
  local out = {}

  for entry in gmatch(metadata(module.name, scope.field) or "", "[^,]+") do
    local former, current = match(entry, "^%s*([%w_]+)%s*=%s*([%w_]+)%s*$")

    if former then out[#out + 1] = { former = former, current = current } end
  end

  return out
end

local function eachVariable(module, visit)
  for _, scope in ipairs(SCOPES) do
    for _, pair in ipairs(variables(module, scope)) do
      local found = visit(scope, pair)

      if found then return found end
    end
  end

  return nil
end

local function records(scope, create)
  if not DB.isAttached() then return nil end

  local holder = scope.holder(DB.shared())

  if not holder then return nil end

  if type(holder[RECORDS]) ~= "table" then
    if not create then return nil end

    holder[RECORDS] = {}
  end

  return holder[RECORDS]
end

local function recorded(scope, current)
  local list = records(scope)

  return list and list[current]
end

function Migration.former(module)
  local folder = carrierFolder(module)

  if not folder then return nil end

  local name, _, _, enabled = GetAddOnInfo(folder)

  if name and enabled and not metadata(folder, CARRIER_FIELD) then return folder end

  return nil
end

local function loadCarrier(module)
  local folder = carrierFolder(module)

  if not folder or Migration.former(module) then return false end

  if loadedCarriers[folder] ~= nil then return loadedCarriers[folder] end

  local name, _, _, enabled = GetAddOnInfo(folder)
  local ready = false

  if name and metadata(folder, CARRIER_FIELD) then
    if not enabled then EnableAddOn(folder) end

    ready = IsAddOnLoaded(folder) and true or false

    if not ready then
      Lib.safeCall(LoadAddOn, folder)
      ready = IsAddOnLoaded(folder) and true or false
    end
  end

  loadedCarriers[folder] = ready

  return ready
end

local function pending(module)
  return eachVariable(module, function(scope, pair)
    return recorded(scope, pair.current) ~= DONE
  end) or false
end

function Migration.hasData(module)
  if not DB.isAttached() then return false end

  if eachVariable(module, function(scope, pair) return recorded(scope, pair.current) end) then return true end

  if not Migration.former(module) and (not pending(module) or not loadCarrier(module)) then return false end

  return eachVariable(module, function(_, pair) return _G[pair.former] ~= nil end) or false
end

function Migration.adopt(module)
  if not DB.isAttached() or not pending(module) or not loadCarrier(module) then return end

  eachVariable(module, function(scope, pair)
    if recorded(scope, pair.current) ~= DONE and _G[pair.current] == nil and type(_G[pair.former]) == "table" then
      _G[pair.current] = _G[pair.former]
    end
  end)
end

function Migration.settle(module)
  local folder = carrierFolder(module)

  if not DB.isAttached() or not folder or not loadedCarriers[folder] then return end

  eachVariable(module, function(scope, pair)
    local state = recorded(scope, pair.current)
    local former, current = _G[pair.former], _G[pair.current]
    local list = state ~= DONE and type(former) == "table" and type(current) == "table" and records(scope, true)

    if not list then return end

    if current == former then
      if state ~= TAKEN then
        list[pair.current] = TAKEN
        Log.trace("migration", module.name, pair.current, "taken over")
      end
    elseif state == TAKEN and next(current) ~= nil then
      _G[pair.former] = nil
      list[pair.current] = DONE
      Log.trace("migration", module.name, pair.current, "carrier released")
    end
  end)
end
