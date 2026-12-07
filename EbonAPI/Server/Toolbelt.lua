EbonAPI = EbonAPI or {}
EbonAPI.Toolbelt = {}

local Toolbelt = EbonAPI.Toolbelt
local Lib = EbonAPI.Lib

local type, tonumber, pairs = type, tonumber, pairs
local GetContainerNumSlots, GetContainerItemInfo = GetContainerNumSlots, GetContainerItemInfo
local GetContainerItemID, GetItemInfo = GetContainerItemID, GetItemInfo
local GetAuctionItemClasses = GetAuctionItemClasses

local CLASS_IDS = { 2, 4, 1, 0, 16, 7, 6, 11, 9, 3, 15 }
local classByName, questName

local function peLoaded()
  return EbonAPI.Ebonhold.Service("ToolbeltService") ~= nil
end

local function state()
  local known = EbonAPI.Decoders.get(1270)

  return type(known) == "table" and known or nil
end

local function classTable()
  if classByName then
    return classByName
  end

  classByName = {}

  if type(GetAuctionItemClasses) ~= "function" then
    return classByName
  end

  local names = { GetAuctionItemClasses() }

  for index, classID in pairs(CLASS_IDS) do
    if names[index] then
      classByName[names[index]] = classID
    end
  end

  questName = names[12]

  return classByName
end

function Toolbelt.Owned(tool)
  if (tool ~= "vendor" and tool ~= "loot" and tool ~= "anvil") or not peLoaded() then
    return nil
  end

  local known = state()

  if not known or type(known.owned) ~= "table" then
    return nil
  end

  return known.owned[tool] and true or false
end

function Toolbelt.Durability()
  local fn = EbonAPI.Ebonhold.ServiceFunction("ToolbeltService", "GetDurabilityPct")

  if not fn then
    return nil
  end

  return tonumber(Lib.safeGet(fn))
end

function Toolbelt.RepairCost()
  if not peLoaded() then
    return nil
  end

  local known = state()

  return known and tonumber(known.repairCost) or nil
end

function Toolbelt.BagItems()
  local items = {}

  if type(GetContainerNumSlots) ~= "function" then
    return items
  end

  local classes = classTable()
  local byId = {}

  for bag = 0, 4 do
    for slot = 1, (GetContainerNumSlots(bag) or 0) do
      local itemID = GetContainerItemID(bag, slot)

      if itemID then
        local entry = byId[itemID]
        local _, count = GetContainerItemInfo(bag, slot)

        if entry then
          entry.count = entry.count + (count or 1)
        else
          local _, _, quality, level, _, itemType, _, _, equipLoc, _, price = GetItemInfo(itemID)

          if quality and quality < 5 and price and price > 0 then
            entry = {
              itemID = itemID, count = count or 1, quality = quality,
              classID = classes[itemType] or 15, price = price,
              quest = itemType == questName,
              level = level, equipLoc = equipLoc,
            }
            byId[itemID] = entry
            items[#items + 1] = entry
          end
        end
      end
    end
  end

  return items
end

function Toolbelt.GetAutomation()
  if not peLoaded() then
    return nil
  end

  local options = Lib.safeGet(EbonAPI.Ebonhold.OptionsService)

  if type(options) ~= "table" or type(options.GetSetting) ~= "function" then
    return nil
  end

  return {
    sell = Lib.safeGet(options.GetSetting, options, "vendorAutoSell") and true or false,
    repair = Lib.safeGet(options.GetSetting, options, "vendorAutoRepair") and true or false,
  }
end

local PANELS = {
  vendor = "ProjectEbonholdPeddlerPanel",
  loot = "ProjectEbonholdScavengersEyePanel",
}

local openers = {}
local hooked = {}

local function attach(tool)
  local frame = _G[PANELS[tool]]

  if type(frame) ~= "table" or hooked[frame] or type(frame.HookScript) ~= "function" then
    return
  end

  hooked[frame] = true

  frame:HookScript("OnShow", function(self)
    local opener = openers[tool]

    if not opener then
      return
    end

    self:Hide()
    pcall(opener)
  end)
end

local ANVIL = "anvil"
local anvilWrapped = false

local function attachAnvil()
  local ui = rawget(_G, "ExtractionUI")

  if anvilWrapped or type(ui) ~= "table" or type(ui.Toggle) ~= "function" then
    return
  end

  anvilWrapped = true

  local original = ui.Toggle

  ui.Toggle = function(...)
    local opener = openers[ANVIL]
    local button = type(GetMouseButtonClicked) == "function" and GetMouseButtonClicked() or nil

    if opener and button ~= "RightButton" then
      local ok, opened = pcall(opener)

      if ok and opened ~= false then
        return
      end
    end

    return original(...)
  end
end

local function attachAll()
  for tool in pairs(PANELS) do
    attach(tool)
  end

  attachAnvil()
end

function Toolbelt.SetOpener(tool, fn)
  if tool == ANVIL then
    openers[tool] = type(fn) == "function" and fn or nil
    attachAnvil()

    return
  end

  if not PANELS[tool] then
    return
  end

  openers[tool] = type(fn) == "function" and fn or nil
  attach(tool)
end

if type(CreateFrame) == "function" then
  local watcher = CreateFrame("Frame")

  watcher:RegisterEvent("ADDON_LOADED")
  watcher:RegisterEvent("PLAYER_LOGIN")
  watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
  watcher:SetScript("OnEvent", attachAll)
end

local MERCHANT_WAIT = 5
local pendingSale = nil

local function merchantOpen()
  return MerchantFrame ~= nil and MerchantFrame:IsShown() and true or false
end

local function sellNow(wanted)
  for bag = 0, 4 do
    for slot = 1, (GetContainerNumSlots(bag) or 0) do
      local itemID = GetContainerItemID(bag, slot)

      if itemID and wanted[itemID] then
        local _, _, locked = GetContainerItemInfo(bag, slot)
        local price = select(11, GetItemInfo(itemID))

        if not locked and price and price > 0 and merchantOpen() then
          UseContainerItem(bag, slot)
        end
      end
    end
  end
end

local function onMerchantShow()
  local request = pendingSale

  pendingSale = nil

  if not request or GetTime() > request.expires then
    return
  end

  sellNow(request.wanted)
  CloseMerchant()
end

function Toolbelt.SellAtMerchant(itemIDs)
  if type(itemIDs) ~= "table" or #itemIDs == 0 then
    return false
  end

  local wanted, count = {}, 0

  for i = 1, #itemIDs do
    local id = tonumber(itemIDs[i])

    if id and id > 0 then
      wanted[id] = true
      count = count + 1
    end
  end

  if count == 0 then
    return false
  end

  if merchantOpen() then
    sellNow(wanted)
    return true
  end

  pendingSale = { wanted = wanted, expires = GetTime() + MERCHANT_WAIT }
  EbonAPI.Actions.OpenToolbeltMerchant()

  return true
end

EbonAPI.Bus.on("MERCHANT_SHOW", onMerchantShow, "EbonAPI.Toolbelt")
