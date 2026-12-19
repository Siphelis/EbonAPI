local _, ns = ...
local api = ns.api

local BACKPACK = BACKPACK_CONTAINER or 0

local AUTO_KEYS = ns.AUTO_KEYS
local OPEN_EVENTS = {
  BANKFRAME_OPENED = "bank",
  AUCTION_HOUSE_SHOW = "ah",
  MERCHANT_SHOW = "vendor",
  MAIL_SHOW = "mail",
  GUILDBANKFRAME_OPENED = "guildbank",
  TRADE_SHOW = "trade",
  TRADE_SKILL_SHOW = "craft",
  CRAFT_SHOW = "craft",
}
local CLOSE_EVENTS = {
  BANKFRAME_CLOSED = "bank",
  AUCTION_HOUSE_CLOSED = "ah",
  MERCHANT_CLOSED = "vendor",
  MAIL_CLOSED = "mail",
  GUILDBANKFRAME_CLOSED = "guildbank",
  TRADE_CLOSED = "trade",
  TRADE_SKILL_CLOSE = "craft",
  CRAFT_CLOSE = "craft",
}

local autoOpened = {}

local function enabled(frameId)
  return ns.Get(frameId, "enabled") ~= false
end

local function controls(frameId, bag)
  if not enabled(frameId) then return false end
  if ns.Get("global", "blizzard") then return ns.Bags.Lists(frameId, bag) end
  return true
end

local function isBankBag(bag)
  return type(bag) == "number" and bag >= 5 and bag <= 11
end

local function autoHide()
  if enabled("inventory") then ns.Vault.Hide("inventory") end
end

local function hookOpening()
  local oOpenBackpack = OpenBackpack
  OpenBackpack = function(...)
    if controls("inventory", BACKPACK) then
      ns.Vault.Show("inventory")
    else
      return oOpenBackpack(...)
    end
  end

  local oToggleBackpack = ToggleBackpack
  ToggleBackpack = function(...)
    if controls("inventory", BACKPACK) then
      ns.Vault.Toggle("inventory")
    else
      return oToggleBackpack(...)
    end
  end

  local oToggleBag = ToggleBag
  ToggleBag = function(bag, ...)
    local frameId = isBankBag(bag) and "bank" or "inventory"
    if controls(frameId, bag) then
      ns.Vault.Toggle(frameId)
    else
      return oToggleBag(bag, ...)
    end
  end

  local oToggleKeyRing = ToggleKeyRing
  ToggleKeyRing = function(...)
    if enabled("inventory") then
      ns.Frame.ToggleKeyring()
    else
      return oToggleKeyRing(...)
    end
  end

  local oOpenAllBags = OpenAllBags
  OpenAllBags = function(force, ...)
    if controls("inventory", BACKPACK) then
      if force then
        ns.Vault.Show("inventory")
      else
        ns.Vault.Toggle("inventory")
      end
    else
      return oOpenAllBags(force, ...)
    end
  end

  hooksecurefunc("CloseBackpack", autoHide)
  hooksecurefunc("CloseAllBags", autoHide)
end

local function autoOpenKind(kind)
  if kind and ns.Get("global", AUTO_KEYS[kind]) and enabled("inventory") then
    local wasShown = ns.Vault.IsShown("inventory")
    if ns.Vault.Show("inventory") and not wasShown then
      autoOpened[kind] = true
    end
  end
end

local function autoOpen(event)
  autoOpenKind(OPEN_EVENTS[event])
end

local function autoClose(event)
  local kind = CLOSE_EVENTS[event]
  if kind and autoOpened[kind] then
    autoOpened[kind] = nil
    autoHide()
  end
end

local function hookBank()
  local function sync()
    if not BankFrame then return end
    if enabled("bank") then
      BankFrame:UnregisterEvent("BANKFRAME_OPENED")
      BankFrame:UnregisterEvent("BANKFRAME_CLOSED")
    else
      BankFrame:RegisterEvent("BANKFRAME_OPENED")
      BankFrame:RegisterEvent("BANKFRAME_CLOSED")
    end
  end
  sync()
  ns.OnChange(function(frameId, key)
    if frameId == "bank" and key == "enabled" then sync() end
  end)
  local function hideExt()
    for id in pairs(ns.Vault.EXT) do ns.Vault.Hide(id) end
  end
  api:OnEvent("BANKFRAME_OPENED", function()
    if enabled("bank") then ns.Vault.Show("bank") end
    hideExt()
  end)
  api:OnEvent("BANKFRAME_CLOSED", function()
    hideExt()
    if enabled("bank") then ns.Vault.Hide("bank") end
  end)
end

local function hookPlayer()
  if not CharacterFrame then return end
  CharacterFrame:HookScript("OnShow", function() autoOpenKind("player") end)
  CharacterFrame:HookScript("OnHide", function()
    if autoOpened.player then
      autoOpened.player = nil
      autoHide()
    end
  end)
end

function ns.CloseBank()
  if CloseBankFrame then CloseBankFrame() end
end

EbonAPI.BagWindows.WhenReady(function()
  hookOpening()
  hookBank()
end)
hookPlayer()
for event in pairs(OPEN_EVENTS) do
  api:OnEvent(event, function() autoOpen(event) end)
end
for event in pairs(CLOSE_EVENTS) do
  api:OnEvent(event, function() autoClose(event) end)
end
