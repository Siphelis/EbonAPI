EbonAPI = EbonAPI or {}
EbonAPI.PrestigeAlert = {}

local PrestigeAlert, DB = EbonAPI.PrestigeAlert, EbonAPI.DB
local FRAME = "EbonholdPrestigeAlert"
local store, hookedFrame

local function held()
  if not DB.isAttached() then return nil end

  store = store or DB.store("EbonAPI", { account = { prestigeAlert = { hidden = false } } })

  return store.account.prestigeAlert
end

function PrestigeAlert.isHidden()
  local values = held()

  return values ~= nil and values.hidden == true
end

local function frame()
  local found = _G[FRAME]

  return type(found) == "table" and found.HookScript and found or nil
end

local function enforce()
  local alert = frame()

  if alert and PrestigeAlert.isHidden() and alert:IsShown() then alert:Hide() end
end

local function hook()
  local alert = frame()

  if not alert or hookedFrame == alert then return end

  hookedFrame = alert
  alert:HookScript("OnShow", enforce)
  if type(hooksecurefunc) == "function" then hooksecurefunc(alert, "Show", enforce) end

  enforce()
end

function PrestigeAlert.setHidden(value)
  local values = held()

  if not values then return false end

  values.hidden = value and true or false
  hook()
  enforce()

  return true
end

if type(hooksecurefunc) == "function" then
  hooksecurefunc("CreateFrame", function(_, name)
    if name == FRAME and hookedFrame ~= frame() then hook() end
  end)
end

hook()
EbonAPI:On("READY", hook)
