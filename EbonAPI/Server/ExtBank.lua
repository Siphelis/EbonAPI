local EbonAPI = EbonAPI

local ExtBank = {}
EbonAPI.ExtBank = ExtBank

local ICON_EXTENDED = "Interface\\Icons\\INV_Enchant_VoidSphere"
local ICON_WARBAND = "Interface\\Icons\\INV_Misc_Bag_10_Blue"

local subs = EbonAPI.Listeners.new()
local hooked = false
local waiting = false
local lastStore

local guard = EbonAPI.BagSort.Guard

local function storeOf(store)
  return store == 1 and 1 or 0
end

local function notify(kind)
  guard(subs.fire, subs, kind, lastStore)
end

local function onOpen(store)
  lastStore = storeOf(store)
  notify("open")
end

local function onClose()
  notify("close")
end

local function install()
  if hooked then return true end
  if type(rawget(_G, "ExtBank_Open")) ~= "function" or type(rawget(_G, "ExtBank_Close")) ~= "function" then
    return false
  end
  hooked = true
  hooksecurefunc("ExtBank_Open", onOpen)
  hooksecurefunc("ExtBank_Close", onClose)
  return true
end

local function onAddonLoaded(name)
  if name ~= "ProjectEbonhold" then return end
  EbonAPI.Bus.offCore("ADDON_LOADED", onAddonLoaded)
  waiting = false
  install()
  notify("ready")
end

local function arm()
  if install() or waiting then return end
  waiting = true
  EbonAPI.Bus.onCore("ADDON_LOADED", onAddonLoaded)
end

function ExtBank.Available()
  install()
  return type(rawget(_G, "ExtBank_Open")) == "function"
end

function ExtBank.Open(store)
  local open = rawget(_G, "ExtBank_Open")
  if type(open) ~= "function" then return false end
  install()
  return guard(open, storeOf(store))
end

function ExtBank.Close()
  local close = rawget(_G, "ExtBank_Close")
  if type(close) ~= "function" then return false end
  return guard(close)
end

function ExtBank.Frame()
  local frame = rawget(_G, "ExtBankFrame")
  if type(frame) ~= "table" then return nil end
  return frame
end

function ExtBank.Shown()
  local frame = ExtBank.Frame()
  return frame ~= nil and frame:IsShown() and true or false
end

function ExtBank.Store()
  return lastStore
end

function ExtBank.Icon(store)
  return store == 1 and ICON_WARBAND or ICON_EXTENDED
end

function ExtBank.Subscribe(fn)
  if type(fn) ~= "function" then
    error("EbonAPI.ExtBank.Subscribe expects a function", 2)
  end
  arm()
  return subs:add(fn)
end

function ExtBank.Unsubscribe(fn)
  return subs:remove(fn)
end

arm()
