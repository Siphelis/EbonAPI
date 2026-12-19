EbonAPI = EbonAPI or {}
EbonAPI.ModuleLoader = {}

local Modules = EbonAPI.ModuleLoader
local Lib, Log, DB, Problems, Migration = EbonAPI.Lib, EbonAPI.Log, EbonAPI.DB, EbonAPI.Problems, EbonAPI.Migration

local type, pairs, ipairs, sort = type, pairs, ipairs, table.sort

Problems.declare("EbonAPI", "EBONAPI", {
  ["MODULE.LOAD_FAILED"] = { class = "panne", key = "module" },
  ["MODULE.LEGACY_ADDON"] = { class = "panne", key = "module" },
})

local FIELD = "X-EbonAPI-Module"
local KEY_FIELD = "X-EbonAPI-Name"
local RAISABLE = { "MODULE.LOAD_FAILED", "MODULE.LEGACY_ADDON" }

local list = nil
local byName, applied, outcome = {}, {}, {}

local metadata = Migration.metadata

local function byModuleName(a, b)
  return a.name < b.name
end

local function discover()
  if list then return list end

  list = {}

  for index = 1, GetNumAddOns() do
    local name, title, notes = GetAddOnInfo(index)

    if name and metadata(name, FIELD) == "1" then
      local module = { name = name, key = metadata(name, KEY_FIELD) or name, title = title or name,
        notes = notes ~= "" and notes or nil, version = EbonAPI.version }

      list[#list + 1] = module
      byName[name] = module
    end
  end

  sort(list, byModuleName)

  return list
end

local function carryChoices()
  if not DB.isAttached() then return end

  local account = DB.shared().account
  local saved = account.modules

  if type(saved) ~= "table" then return end

  for name, enabled in pairs(saved) do
    if enabled == false and byName[name] then DisableAddOn(name) end
  end

  account.modules = nil
end

function Modules.list()
  return discover()
end

function Modules.isModule(name)
  discover()

  return byName[name] ~= nil
end

function Modules.owns(name)
  discover()

  if byName[name] then return true end

  for _, module in ipairs(list) do
    if module.key == name then return true end
  end

  return false
end

function Modules.versionOf(name)
  if Modules.owns(name) then return EbonAPI.version end

  return metadata(name, "Version")
end

function Modules.isEnabled(name)
  if not Modules.isModule(name) then return false end

  local _, _, _, active = GetAddOnInfo(name)

  return active and true or false
end

function Modules.setEnabled(name, enabled)
  if not Modules.isModule(name) then return false, "unknown_module" end

  enabled = enabled and true or false

  local changed = Modules.isEnabled(name) ~= enabled

  if changed then
    if enabled then
      EnableAddOn(name)
    else
      DisableAddOn(name)
    end

    Log.trace("module", name, enabled and "enabled" or "disabled", "applies at reload")
  end

  return changed
end

function Modules.pending()
  for _, module in ipairs(discover()) do
    local wanted = applied[module.name]

    if wanted ~= nil and wanted ~= Modules.isEnabled(module.name) then return true end
  end

  return false
end

function Modules.anyDisabled()
  for _, module in ipairs(discover()) do
    if not Modules.isEnabled(module.name) then return true end
  end

  return false
end

local function load(module)
  local name = module.name

  Migration.adopt(module)

  local loaded, reason = LoadAddOn(name)

  if loaded then Migration.settle(module) end

  outcome[name] = loaded and true or reason or "failed"
end

local function loadOne(module)
  local name = module.name
  local former = Migration.former(module)

  if former then
    outcome[name] = "legacy"
    Problems.degrade(Problems.new("EbonAPI", "MODULE.LEGACY_ADDON", { module = name, addon = former }))

    return "MODULE.LEGACY_ADDON"
  end

  if not IsAddOnLoaded(name) and not Lib.safeCall(load, module) then
    outcome[name] = "error"
  end

  if outcome[name] == true or IsAddOnLoaded(name) then
    outcome[name] = true
    Log.trace("module", name, "loaded")

    return nil
  end

  Problems.degrade(Problems.new("EbonAPI", "MODULE.LOAD_FAILED", { module = name, failure = outcome[name] }))

  return "MODULE.LOAD_FAILED"
end

local function parentOff(name)
  for _, dependency in ipairs({ GetAddOnDependencies(name) }) do
    if byName[dependency] and not Modules.isEnabled(dependency) then return true end
  end

  return false
end

function Modules.load()
  local raised = {}

  discover()
  carryChoices()

  for _, module in ipairs(list) do
    local name = module.name
    local wanted = Modules.isEnabled(name)

    applied[name] = wanted

    if wanted and parentOff(name) then
      outcome[name] = "DEP_DISABLED"
    elseif wanted then
      local code = loadOne(module)

      raised[code or true] = true
    else
      outcome[name] = "off"
    end
  end

  for _, code in ipairs(RAISABLE) do
    if not raised[code] then Problems.restore("EbonAPI", code) end
  end
end

function Modules.state(name)
  local module = byName[name]
  local loaded, result = IsAddOnLoaded(name) and true or false, outcome[name]

  return {
    name = name,
    title = module.title,
    version = module.version,
    enabled = Modules.isEnabled(name),
    loaded = loaded,
    reason = not loaded and (type(result) == "string" and result or "not_loaded") or nil,
  }
end

function EbonAPI:Modules()
  local out = {}

  for index, module in ipairs(discover()) do
    out[index] = Modules.state(module.name)
  end

  return out
end

function EbonAPI:IsModuleEnabled(name)
  return Modules.isEnabled(name)
end

function EbonAPI:SetModuleEnabled(name, enabled)
  return Modules.setEnabled(name, enabled)
end
