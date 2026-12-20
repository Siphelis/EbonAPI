local _, ns = ...
local api = ns.api

local GetContainerNumSlots = GetContainerNumSlots
local GetContainerItemInfo = GetContainerItemInfo
local GetContainerItemLink = GetContainerItemLink
local GetItemInfo = GetItemInfo
local pairs, ipairs, type = pairs, ipairs, type

local KEYRING = KEYRING_CONTAINER or -2
local BANK = BANK_CONTAINER or -1

local Bags = {}
ns.Bags = Bags

local BASE = {
  inventory = { 0, 1, 2, 3, 4 },
  bank = { BANK, 5, 6, 7, 8, 9, 10, 11 },
}
local listed = {}
local FRAME_IDS = { "inventory", "bank" }

local SLOT_EVENTS = {
  "BAG_UPDATE", "BAG_CLOSED", "ITEM_LOCK_CHANGED", "BAG_UPDATE_COOLDOWN",
  "PLAYERBANKSLOTS_CHANGED", "PLAYERBANKBAGSLOTS_CHANGED", "QUEST_ACCEPTED", "UNIT_QUEST_LOG_CHANGED",
}

local watchers = { inventory = {}, bank = {} }
local watchCount = 0
local atBank = false
local active = false

local cacheLink, cacheCount, cacheLocked, cacheSize = {}, {}, {}, {}
local dirtyBag = {}
local dirtyAll = false
local forceAll = false
local resetAll = false
local pending = false
local driver

local function keyringShown()
  return ns.Get("inventory", "showKeyring") == true
end

function Bags.For(frameId)
  local base = BASE[frameId]
  if not base then return nil end
  local list = listed[frameId]
  if not list then
    list = {}
    listed[frameId] = list
  end
  local n = #base
  for i = 1, n do list[i] = base[i] end
  if frameId == "inventory" and keyringShown() then
    n = n + 1
    list[n] = KEYRING
  end
  for i = n + 1, #list do list[i] = nil end
  return list
end

function Bags.AtBank()
  return atBank
end

function Bags.Info(bag, slot)
  local texture, count, locked, quality = GetContainerItemInfo(bag, slot)
  if not texture then return nil, 0, false, nil, nil end
  local link = GetContainerItemLink(bag, slot)
  if link and (not quality or quality < 0) then
    local _, _, found = GetItemInfo(link)
    quality = found or quality
  end
  return texture, count or 1, locked and true or false, quality, link
end

local function notify(frameId, bag, slot, extra)
  local list = watchers[frameId]
  for i = 1, #list do
    list[i](bag, slot, extra)
  end
end

function Bags.Lists(frameId, bag)
  local bags = Bags.For(frameId)
  for j = 1, #bags do
    if bags[j] == bag then return true end
  end
  return false
end
local listsBag = Bags.Lists

local function notifyAll(bag, slot, extra)
  for i = 1, #FRAME_IDS do
    local frameId = FRAME_IDS[i]
    if #watchers[frameId] > 0 and listsBag(frameId, bag) then
      notify(frameId, bag, slot, extra)
    end
  end
end

local function notifyReset()
  for i = 1, #FRAME_IDS do
    local frameId = FRAME_IDS[i]
    if #watchers[frameId] > 0 then notify(frameId, nil) end
  end
end

local flushReset = false

local function clearSlots(links, counts, locks)
  for slot in pairs(links) do links[slot] = nil end
  for slot in pairs(counts) do counts[slot] = nil end
  for slot in pairs(locks) do locks[slot] = nil end
end

local function scanBag(bag, force)
  local size = GetContainerNumSlots(bag) or 0
  local resized = cacheSize[bag] ~= nil and cacheSize[bag] ~= size
  cacheSize[bag] = size
  local links = cacheLink[bag]
  if not links then
    links, cacheCount[bag], cacheLocked[bag] = {}, {}, {}
    cacheLink[bag] = links
  end
  local counts, locks = cacheCount[bag], cacheLocked[bag]
  if resized then clearSlots(links, counts, locks) end
  for slot = 1, size do
    local texture, count, locked = GetContainerItemInfo(bag, slot)
    local link = texture and GetContainerItemLink(bag, slot) or false
    count = texture and (count or 1) or 0
    locked = locked and true or false
    if resized then
      links[slot], counts[slot], locks[slot] = link, count, locked
    elseif force then
      if texture then notifyAll(bag, slot, force) end
    elseif links[slot] ~= link or counts[slot] ~= count or locks[slot] ~= locked then
      links[slot], counts[slot], locks[slot] = link, count, locked
      notifyAll(bag, slot)
    end
  end
  return resized
end

local function watchedBag(bag)
  for i = 1, #FRAME_IDS do
    local frameId = FRAME_IDS[i]
    if #watchers[frameId] > 0 and (frameId ~= "bank" or atBank) and listsBag(frameId, bag) then
      return true
    end
  end
  return false
end

local function eachWatchedBag(fn, arg)
  for i = 1, #FRAME_IDS do
    local frameId = FRAME_IDS[i]
    if #watchers[frameId] > 0 and (frameId ~= "bank" or atBank) then
      local bags = Bags.For(frameId)
      for j = 1, #bags do fn(bags[j], arg) end
    end
  end
end

local function scanResize(bag)
  if scanBag(bag) then flushReset = true end
end

local function scanForced(bag, force)
  if (GetContainerNumSlots(bag) or 0) > 0 then scanBag(bag, force) end
end

local function flush()
  pending = false
  if driver then driver:Hide() end
  if watchCount == 0 then
    dirtyAll, forceAll, resetAll = false, false, false
    for bag in pairs(dirtyBag) do dirtyBag[bag] = nil end
    return
  end
  local all, force = dirtyAll, forceAll
  dirtyAll, forceAll = false, false
  flushReset, resetAll = resetAll, false
  if all then
    eachWatchedBag(scanResize, nil)
  else
    for bag in pairs(dirtyBag) do
      if watchedBag(bag) and scanBag(bag) then flushReset = true end
    end
  end
  for bag in pairs(dirtyBag) do dirtyBag[bag] = nil end
  if flushReset then notifyReset() end
  if force then
    eachWatchedBag(scanForced, force)
  end
end

local function schedule()
  if pending then return end
  pending = true
  if not driver then
    driver = CreateFrame("Frame")
    driver:SetScript("OnUpdate", flush)
  end
  driver:Show()
end

local function markBag(bag)
  if type(bag) == "number" then
    dirtyBag[bag] = true
    schedule()
  end
end

local function onBagSlots()
  dirtyAll, resetAll = true, true
  schedule()
end

local function onBankSlots(slot)
  if type(slot) == "number" and slot > (NUM_BANKGENERIC_SLOTS or 28) then return onBagSlots() end
  dirtyBag[BANK] = true
  schedule()
end

local function onForce()
  forceAll = true
  schedule()
end

local EVENT_HANDLERS = {
  BAG_UPDATE = markBag,
  BAG_CLOSED = onBagSlots,
  ITEM_LOCK_CHANGED = markBag,
  BAG_UPDATE_COOLDOWN = onForce,
  PLAYERBANKSLOTS_CHANGED = onBankSlots,
  PLAYERBANKBAGSLOTS_CHANGED = onBagSlots,
  QUEST_ACCEPTED = onForce,
  UNIT_QUEST_LOG_CHANGED = onForce,
}

local function activate()
  if active then return end
  active = true
  for _, event in ipairs(SLOT_EVENTS) do
    api:OnEvent(event, EVENT_HANDLERS[event])
  end
  dirtyAll = true
  schedule()
end

local function deactivate()
  if not active then return end
  active = false
  for _, event in ipairs(SLOT_EVENTS) do
    api:OffEvent(event, EVENT_HANDLERS[event])
  end
  for _, tbl in pairs(cacheLink) do for slot in pairs(tbl) do tbl[slot] = nil end end
  for bag in pairs(cacheSize) do cacheSize[bag] = nil end
end

function Bags.Watch(frameId, fn)
  local list = watchers[frameId]
  if not list or type(fn) ~= "function" then return false end
  for i = 1, #list do
    if list[i] == fn then return true end
  end
  list[#list + 1] = fn
  watchCount = watchCount + 1
  activate()
  return true
end

function Bags.Unwatch(frameId, fn)
  local list = watchers[frameId]
  if not list then return false end
  for i = #list, 1, -1 do
    if list[i] == fn then
      table.remove(list, i)
      watchCount = watchCount - 1
    end
  end
  if watchCount <= 0 then
    watchCount = 0
    deactivate()
  end
  return true
end

local function resetBank()
  for bag in pairs(cacheSize) do
    if bag == BANK or bag >= 5 then
      cacheSize[bag] = nil
      local links = cacheLink[bag]
      if links then clearSlots(links, cacheCount[bag], cacheLocked[bag]) end
    end
  end
  if watchCount > 0 then
    notify("bank", nil)
    dirtyAll = true
    schedule()
  end
end

api:OnEvent("BANKFRAME_OPENED", function()
  atBank = true
  resetBank()
end)

api:OnEvent("BANKFRAME_CLOSED", function()
  atBank = false
  resetBank()
end)
