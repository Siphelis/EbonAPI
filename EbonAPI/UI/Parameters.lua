EbonAPI = EbonAPI or {}
EbonAPI.Parameters = {}

local Parameters, Catalog, Skins, DB, Handle = EbonAPI.Parameters, EbonAPI.Catalog, EbonAPI.Skins, EbonAPI.DB, EbonAPI.Handle

local pairs, ipairs, tostring, error, type = pairs, ipairs, tostring, error, type
local format, concat = string.format, table.concat
local Problems = EbonAPI.Problems

Problems.declare("EbonAPI", "EBONAPI", {
  ["PARAMETER.DROPPED"] = { class = "reparation", key = "parameter" },
})

local BY_NAME, NAMES = {}, {}

for index, entry in ipairs(Catalog.PLAYER) do
  BY_NAME[entry.key] = entry
  NAMES[index] = entry.key
end

Parameters.NAMES = NAMES

local own, store, checked = {}

local function problem(name, value)
  local entry = BY_NAME[name]

  if not entry then return format('unknown parameter "%s" (known: %s)', tostring(name), concat(NAMES, ", ")) end

  if value == nil then return nil, entry end

  return Catalog.problem(entry, value), entry
end

Parameters.problem = problem

local function held()
  if not DB.isAttached() then return nil end

  store = store or DB.store("EbonAPI", { account = { parameters = {}, statusLine = { showSpeed = false, showFps = false } } })

  local values = store.account.parameters

  if type(values) ~= "table" then
    values = {}
    store.account.parameters = values
  end

  if values ~= checked then
    checked = values

    for name, value in pairs(values) do
      local reason = problem(name, value)

      if reason then
        values[name] = nil
        Problems.repaired("EbonAPI", "PARAMETER.DROPPED", { parameter = name, value = value, reason = reason }, value)
      end
    end
  end

  return values
end

function Parameters.entry(name)
  return BY_NAME[name]
end

function Parameters.default(name)
  return BY_NAME[name] and Skins.value(name)
end

function Parameters.player(name)
  local values = held()

  return values and values[name]
end

function Parameters.value(addon, name)
  local chosen = Parameters.player(name)

  if chosen ~= nil then return chosen end

  if addon then
    local mine = own[addon]

    if mine and mine[name] ~= nil then return mine[name] end
  end

  return Parameters.default(name)
end

function Parameters.all(addon)
  local out = {}

  for _, name in ipairs(NAMES) do
    out[name] = Parameters.value(addon, name)
  end

  return out
end

function Parameters.setPlayer(name, value)
  local reason = problem(name, value)

  if reason then error("EbonAPI: " .. reason, 2) end

  local values = held()

  if not values or values[name] == value then return false end

  values[name] = value
  EbonAPI:Emit("PARAMETER_CHANGED", name, Parameters.value(nil, name))

  return true
end

function Parameters.resetPlayer()
  local values = held()
  local changed = 0

  if not values then return changed end

  for _, name in ipairs(NAMES) do
    if values[name] ~= nil then
      values[name] = nil
      changed = changed + 1
      EbonAPI:Emit("PARAMETER_CHANGED", name, Parameters.default(name))
    end
  end

  return changed
end

local STATUS_NAMES = { showSpeed = true, showFps = true }

local function statusLine()
  if not held() then return nil end

  local line = store.account.statusLine

  return type(line) == "table" and line or nil
end

function Parameters.statusShown(name)
  local line = statusLine()

  return line ~= nil and line[name] == true
end

function Parameters.setStatusShown(name, value)
  if not STATUS_NAMES[name] then
    error(format('EbonAPI: unknown status display "%s"', tostring(name)), 2)
  end

  local line = statusLine()
  local shown = value and true or false

  if not line or line[name] == shown then return false end

  line[name] = shown
  EbonAPI:Emit("PARAMETER_CHANGED", name, shown)

  return true
end

local function toggle(key, title, off)
  local setter, getter = "set" .. title, "Get" .. title

  Parameters[key] = function()
    if not held() then return not off end

    if off then return store.account[key] == true end

    return store.account[key] ~= false
  end

  Parameters[setter] = function(value)
    if not held() then return false end

    local shown = value and true or false

    if Parameters[key]() == shown then return false end

    store.account[key] = shown
    EbonAPI:Emit("PARAMETER_CHANGED", key, shown)

    return true
  end

  local function get(_) return Parameters[key]() end

  EbonAPI[getter], Handle[getter] = get, get
end

local QUALITIES = { off = 0, low = 0.5, normal = 1, high = 1 }

function Parameters.animationQuality()
  if not held() then return "normal" end

  local value = store.account.animationQuality

  return QUALITIES[value] and value or "normal"
end

function Parameters.setAnimationQuality(value)
  if not held() or not QUALITIES[value] then return false end

  if Parameters.animationQuality() == value then return false end

  store.account.animationQuality = value
  EbonAPI:Emit("PARAMETER_CHANGED", "animationQuality", value)

  return true
end

function Parameters.animating()
  return Parameters.animationQuality() ~= "off"
end

function Parameters.animationDensity()
  return QUALITIES[Parameters.animationQuality()]
end

local function getQuality(_) return Parameters.animationQuality() end

EbonAPI.GetAnimationQuality, Handle.GetAnimationQuality = getQuality, getQuality

function Parameters.setOwn(addon, name, value)
  own[addon] = own[addon] or {}
  own[addon][name] = value
end

function EbonAPI:GetParameter(name)
  if not BY_NAME[name] then
    error("EbonAPI: " .. problem(name), 2)
  end

  return Parameters.value(nil, name)
end

function Handle:GetParameter(name)
  if not BY_NAME[name] then
    error("EbonAPI: " .. self.addonName .. ": " .. problem(name), 2)
  end

  return Parameters.value(self.addonName, name)
end

function Handle:GetParameters()
  return Parameters.all(self.addonName)
end

function Handle:SetParameter(name, value)
  local reason = problem(name, value)

  if reason then
    error("EbonAPI: " .. self.addonName .. ": " .. reason, 2)
  end

  Parameters.setOwn(self.addonName, name, value)

  return Parameters.value(self.addonName, name)
end
