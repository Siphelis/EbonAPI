EbonAPI = EbonAPI or {}
EbonAPI.Toolbelt = {}

local Toolbelt = EbonAPI.Toolbelt
local Lib = EbonAPI.Lib

local type, tonumber, tostring, pairs = type, tonumber, tostring, pairs
local GetContainerNumSlots, GetContainerItemInfo = GetContainerNumSlots, GetContainerItemInfo
local GetContainerItemID, GetContainerItemLink, GetItemInfo = GetContainerItemID, GetContainerItemLink, GetItemInfo
local GetAuctionItemClasses = GetAuctionItemClasses

local QUEST, TOMES, MISC = 12, 100, 15
local CLASS_IDS = { 2, 4, 1, 0, 16, 7, 6, 11, 9, 3, MISC, QUEST }
local FAMILIES = { 2, 4, 0, 7, 3, 9, TOMES, QUEST, MISC }
local FAMILY_ICONS = {
  [2] = "INV_Sword_04",
  [4] = "INV_Chest_Chain_04",
  [0] = "INV_Potion_93",
  [7] = "INV_Fabric_Silk_02",
  [3] = "INV_Misc_Gem_01",
  [9] = "INV_Scroll_03",
  [TOMES] = "INV_Misc_Book_09",
  [QUEST] = "INV_Misc_Note_01",
  [MISC] = "INV_Misc_Rune_01",
}
local classByName
local isFamily = {}
for _, classID in pairs(FAMILIES) do isFamily[classID] = true end

local function peLoaded()
  return EbonAPI.Ebonhold.Service("ToolbeltService") ~= nil
end

local function state()
  local known = EbonAPI.Decoders.get(1270)
  return type(known) == "table" and known or nil
end

local function classTable()
  if classByName then return classByName end
  classByName = {}
  if type(GetAuctionItemClasses) ~= "function" then return classByName end
  local names = { GetAuctionItemClasses() }
  for index, classID in pairs(CLASS_IDS) do
    if names[index] then classByName[names[index]] = classID end
  end
  return classByName
end

local function classOf(itemType)
  return classTable()[itemType] or MISC
end

function Toolbelt.ItemClass(item)
  if item == nil then return nil end
  local _, _, _, _, _, itemType = GetItemInfo(item)
  if not itemType then return nil end
  return classOf(itemType)
end

function Toolbelt.Families()
  return FAMILIES
end

function Toolbelt.Family(itemID, classID)
  if EbonAPI.EchoCatalog.TomeEcho(itemID) then return TOMES end
  if classID == nil then classID = Toolbelt.ItemClass(itemID) end
  return isFamily[classID] and classID or MISC
end

function Toolbelt.FamilyIcon(family)
  return FAMILY_ICONS[family]
end

function Toolbelt.ClassName(classID)
  return EbonAPI.L["ITEM_CLASS_" .. classID] or tostring(classID)
end

function Toolbelt.Owned(tool)
  if (tool ~= "vendor" and tool ~= "loot" and tool ~= "anvil") or not peLoaded() then return nil end
  local known = state()
  if not known or type(known.owned) ~= "table" then return nil end
  return known.owned[tool] and true or false
end

function Toolbelt.Durability()
  local fn = EbonAPI.Ebonhold.ServiceFunction("ToolbeltService", "GetDurabilityPct")
  if not fn then return nil end
  return tonumber(Lib.safeGet(fn))
end

function Toolbelt.RepairCost()
  if not peLoaded() then return nil end
  local known = state()
  return known and tonumber(known.repairCost) or nil
end

local seller

function Toolbelt.IsKept(link)
  return EbonAPI.Affixes.IsUnlearned(link) and not (seller and seller.keeps and not seller.keeps())
end

function Toolbelt.BagItems()
  local items = {}
  if type(GetContainerNumSlots) ~= "function" then return items end
  local byId = {}

  for bag = 0, 4 do
    for slot = 1, (GetContainerNumSlots(bag) or 0) do
      local itemID = GetContainerItemID(bag, slot)
      if itemID then
        local kept = Toolbelt.IsKept(GetContainerItemLink(bag, slot))
        local key = kept and -itemID or itemID
        local entry = byId[key]
        local _, count = GetContainerItemInfo(bag, slot)
        if entry then
          entry.count = entry.count + (count or 1)
        else
          local _, _, quality, level, _, itemType, _, _, equipLoc, _, price = GetItemInfo(itemID)
          if quality and quality < 5 and price and price > 0 then
            local classID = classOf(itemType)
            entry = {
              itemID = itemID, count = count or 1, quality = quality,
              classID = classID, price = price,
              quest = classID == QUEST,
              level = level, equipLoc = equipLoc,
              kept = kept,
            }
            byId[key] = entry
            items[#items + 1] = entry
          end
        end
      end
    end
  end

  return items
end

function Toolbelt.GetAutomation()
  if not peLoaded() then return nil end
  local options = Lib.safeGet(EbonAPI.Ebonhold.OptionsService)
  if type(options) ~= "table" or type(options.GetSetting) ~= "function" then return nil end
  return {
    sell = Lib.safeGet(options.GetSetting, options, "vendorAutoSell") and true or false,
    repair = Lib.safeGet(options.GetSetting, options, "vendorAutoRepair") and true or false,
  }
end

local PANELS = {
  vendor = "ProjectEbonholdPeddlerPanel",
  loot = "ProjectEbonholdScavengersEyePanel",
}

local openers, hooked = {}, {}

local function attach(tool)
  local frame = _G[PANELS[tool]]
  if type(frame) ~= "table" or hooked[frame] or type(frame.HookScript) ~= "function" then return end
  hooked[frame] = true
  frame:HookScript("OnShow", function(self)
    local opener = openers[tool]
    if not opener then return end
    self:Hide()
    pcall(opener)
  end)
end

local ANVIL, anvilWrapped = "anvil", false

local function attachAnvil()
  local ui = rawget(_G, "ExtractionUI")

  if anvilWrapped or type(ui) ~= "table" or type(ui.Toggle) ~= "function" then return end
  anvilWrapped = true
  local original = ui.Toggle

  ui.Toggle = function(...)
    local opener = openers[ANVIL]
    local button = type(GetMouseButtonClicked) == "function" and GetMouseButtonClicked() or nil

    if opener and button ~= "RightButton" then
      local ok, opened = pcall(opener)
      if ok and opened ~= false then return end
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
  if tool ~= ANVIL and not PANELS[tool] then return end
  openers[tool] = type(fn) == "function" and fn or nil
  if tool == ANVIL then attachAnvil() else attach(tool) end
end

function Toolbelt.Toggle(tool)
  if not PANELS[tool] then return false end
  local opener = openers[tool]
  if opener then return (pcall(opener)) end
  local panel = _G[PANELS[tool]]
  if type(panel) ~= "table" or type(panel.IsShown) ~= "function" then return false end
  if panel:IsShown() then panel:Hide() else panel:Show() end
  return true
end

function Toolbelt.SetSeller(spec)
  if spec ~= nil and (type(spec) ~= "table" or type(spec.preview) ~= "function" or type(spec.sell) ~= "function") then
    error("EbonAPI.Toolbelt.SetSeller expects { preview = function, sell = function } or nil", 2)
  end
  seller = spec
end

function Toolbelt.EbonholdSellPreview()
  local fn = EbonAPI.Ebonhold.ServiceFunction("ToolbeltService", "GetSellPreview")
  if not fn then return nil end
  local count, copper = fn()
  return tonumber(count) or 0, tonumber(copper) or 0
end

function Toolbelt.EbonholdSell()
  return EbonAPI.Actions.SellToolbeltItems()
end

function Toolbelt.SellPreview()
  if seller then return seller.preview() end
  return Toolbelt.EbonholdSellPreview()
end

function Toolbelt.Sell()
  if seller then return seller.sell() end
  return Toolbelt.EbonholdSell()
end

if type(CreateFrame) == "function" then
  local watcher = CreateFrame("Frame")
  watcher:RegisterEvent("ADDON_LOADED")
  watcher:RegisterEvent("PLAYER_LOGIN")
  watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
  watcher:SetScript("OnEvent", attachAll)
end

local MERCHANT_WAIT, pendingSale = 5, nil

local function merchantOpen()
  return MerchantFrame ~= nil and MerchantFrame:IsShown() and true or false
end

local function sellNow(wanted)
  for bag = 0, 4 do
    for slot = 1, (GetContainerNumSlots(bag) or 0) do
      local itemID = GetContainerItemID(bag, slot)
      if itemID and wanted[itemID] and not Toolbelt.IsKept(GetContainerItemLink(bag, slot)) then
        local _, _, locked = GetContainerItemInfo(bag, slot)
        local price = select(11, GetItemInfo(itemID))
        if not locked and price and price > 0 and merchantOpen() then UseContainerItem(bag, slot) end
      end
    end
  end
end

local function onMerchantShow()
  local request = pendingSale
  pendingSale = nil
  if not request or GetTime() > request.expires then return end
  sellNow(request.wanted)
  CloseMerchant()
end

function Toolbelt.SellAtMerchant(itemIDs)
  if type(itemIDs) ~= "table" or #itemIDs == 0 then return false end

  local wanted, count = {}, 0

  for i = 1, #itemIDs do
    local id = tonumber(itemIDs[i])
    if id and id > 0 then
      wanted[id] = true
      count = count + 1
    end
  end

  if count == 0 then return false end
  if merchantOpen() then
    sellNow(wanted)
    return true
  end
  pendingSale = { wanted = wanted, expires = GetTime() + MERCHANT_WAIT }
  EbonAPI.Actions.OpenToolbeltMerchant()
  return true
end

EbonAPI.Bus.on("MERCHANT_SHOW", onMerchantShow, "EbonAPI.Toolbelt")

local STATE_TICK, STATE_EVERY, STATE_TRIES = "EbonAPI.Toolbelt.state", 5, 6
local tries = 0

local function askUntilKnown()
  if state() or tries >= STATE_TRIES then
    EbonAPI.Bus.untick(STATE_TICK)
    return
  end
  tries = tries + 1
  EbonAPI.Actions.RequestToolbeltState()
end

EbonAPI.Bus.on("PLAYER_ENTERING_WORLD", function()
  if state() or not peLoaded() then return end
  tries = 0
  EbonAPI.Bus.tick(STATE_TICK, STATE_EVERY, askUntilKnown, "EbonAPI.Toolbelt")
end, "EbonAPI.Toolbelt")
