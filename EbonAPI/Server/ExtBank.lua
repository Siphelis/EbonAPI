local EbonAPI = EbonAPI

local ExtBank = {}
EbonAPI.ExtBank = ExtBank

local ICON_EXTENDED = "Interface\\Icons\\INV_Enchant_VoidSphere"
local ICON_WARBAND = "Interface\\Icons\\INV_Misc_Bag_10_Blue"

local AREA_BAGSLOTS = 19
local AREA_GOLD_DEPOSIT = 241
local AREA_GOLD_WITHDRAW = 242
local AREA_TO_PLAYER = 254
local AREA_FIRST_FREE = 255
local SLOT_COSTS = { 50, 125, 250, 500, 1250, 2500, 5000, 10000 }
local COPPER_PER_GOLD = 10000
local MAX_SLOTS = 200
local WARBAND_OPEN_GOLD = 1000
local MAX_COPPER = 2147483647
local CLICK_GAP = 0.3
local MOVE_WAIT = 3
local SORT_BUTTON = "ExtBankSortButton"
local SORT_TICK = "EbonAPI.ExtBank.sort"
local SORT_POLL = 0.5
local LAND_TICK, LAND_WAIT = "EbonAPI.ExtBank.land:", 1
local UNKNOWN_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

local subs = EbonAPI.Listeners.new()
local hooked = false
local waiting = false
local lastStore
local watching = false
local shown
local requested
local models = {}
local lastGold = 0
local lastWarband = false
local active = false
local yielding = false
local sorting
local held, carried, veil
local moving = {}
local inputHooked = {}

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

local function reader(hex)
  local pos, last = 1, #hex
  local r = {}
  local function need(size)
    if pos + size * 2 - 1 > last then error("short packet", 0) end
  end
  function r.u(size)
    need(size)
    local value, mul = 0, 1
    for _ = 1, size do
      local byte = tonumber(hex:sub(pos, pos + 1), 16)
      if not byte then error("bad packet", 0) end
      value = value + byte * mul
      mul = mul * 256
      pos = pos + 2
    end
    return value
  end
  function r.skip(size)
    need(size)
    pos = pos + size * 2
  end
  function r.left()
    return math.floor((last - pos + 1) / 2)
  end
  return r
end

local function decode(hex)
  local r = reader(hex)
  local kind, unlocked, nBags = r.u(1), r.u(1), r.u(1)
  local bags
  if kind == 0 then
    bags = {}
    for _ = 1, nBags do
      local index, item = r.u(1), r.u(4)
      r.skip(4)
      local size = r.u(1)
      if item ~= 0 then bags[index] = { item = item, size = size } end
    end
  end
  local list = {}
  for i = 1, r.u(2) do
    local bag, slot, item, count = r.u(1), r.u(1), r.u(4), r.u(4)
    r.skip(4)
    local enchant = r.u(4)
    local suffix = r.u(4)
    if suffix >= 2147483648 then suffix = suffix - 4294967296 end
    r.skip(1)
    list[i] = { bag - 20, slot, item, count, enchant, suffix }
  end
  local store, gold, warband = 0, nil, nil
  if r.left() >= 1 then store = storeOf(r.u(1)) end
  if r.left() >= 8 then gold = r.u(8) end
  if r.left() >= 1 then warband = r.u(1) == 1 end
  return kind, unlocked, bags, list, store, gold, warband
end

local function apply(kind, unlocked, bags, list, store)
  local snap = models[store]
  if kind == 0 then
    snap = { unlocked = unlocked, bags = bags, cells = {} }
  elseif not snap then
    return false
  end
  for _, c in ipairs(list) do
    local bag, slot, item, count = c[1], c[2], c[3], c[4]
    local row = snap.cells[bag]
    if item ~= 0 then
      if not row then
        row = {}
        snap.cells[bag] = row
      end
      row[slot] = { item = item, count = count, enchant = c[5], suffix = c[6] }
    elseif row then
      row[slot] = nil
    end
  end
  models[store] = snap
  shown = store
  return true
end

local function entryAt(store, bag, slot)
  local snap = models[store]
  local row = snap and snap.cells[bag]
  return row and row[slot]
end

local function bagCount(store)
  local n = 0
  local snap = models[store]
  for _ in pairs(snap and snap.bags or {}) do n = n + 1 end
  return n
end

local function follow(key, item, moved)
  if item then moving[key] = { item = item, store = requested, at = GetTime(), moved = moved } end
  return key, moving[key]
end

local function followCell(bag, slot)
  local entry = entryAt(requested, bag, slot)
  if not entry then return end
  local item, count = entry.item, entry.count
  return follow(bag .. ":" .. slot, item, function(store)
    local now = entryAt(store, bag, slot)
    return not now or now.item ~= item or now.count ~= count
  end)
end

local function followBag(item)
  local before = bagCount(requested)
  follow("bags", item, function(store) return bagCount(store) ~= before end)
end

local function playMoved(store)
  for key, move in pairs(moving) do
    if GetTime() - move.at >= MOVE_WAIT then
      moving[key] = nil
    elseif move.store == store and move.moved(store) then
      moving[key] = nil
      EbonAPI.ItemSounds.PutDown(move.item)
    end
  end
end

local function onPacket(hex)
  if not watching or type(hex) ~= "string" or #hex < 8 then return end
  local ok, kind, unlocked, bags, list, store, gold, warband = pcall(decode, hex)
  if not ok then return end
  if apply(kind, unlocked, bags, list, store) then
    if gold then lastGold = gold end
    if warband ~= nil then lastWarband = warband end
    playMoved(store)
    if carried then
      local entry = entryAt(store, carried.bag, carried.slot)
      if store ~= requested or not entry or entry.item ~= carried.item then ExtBank.Release() end
    end
    guard(subs.fire, subs, "changed", store)
  end
end

local function install()
  if hooked then return true end
  if type(rawget(_G, "ExtBank_Open")) ~= "function" or type(rawget(_G, "ExtBank_Close")) ~= "function" then
    return false
  end
  hooked = true
  hooksecurefunc("ExtBank_Open", onOpen)
  hooksecurefunc("ExtBank_Close", onClose)
  if type(rawget(_G, "ExtBank_OnPacket")) == "function" then
    hooksecurefunc("ExtBank_OnPacket", function(hex) guard(onPacket, hex) end)
  end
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

local function isIndex(n)
  return type(n) == "number" and n >= 0 and n == math.floor(n)
end

local function isBag(n)
  return isIndex(n) and n <= 4
end

local function isFn(value)
  return type(value) == "function"
end

local function cursorHas()
  local fn = rawget(_G, "CursorHasItem")
  return isFn(fn) and fn() and true or false
end

local function send(a, b, c, d, e)
  local move = rawget(_G, "ExtBankMove")
  if not isFn(move) then return false end
  guard(move, a, b, c, d, e or 0)
  return true
end

local lastClick

local function repeated(kind, bag, slot)
  local clock = rawget(_G, "GetTime")
  if not isFn(clock) then return false end
  local now = clock()
  if type(now) ~= "number" then return false end
  local last = lastClick
  if last and last.kind == kind and last.bag == bag and last.slot == slot and now - last.at >= 0 and now - last.at < CLICK_GAP then
    return true
  end
  lastClick = { kind = kind, bag = bag, slot = slot, at = now }
  return false
end

local function isBagItem(bag, slot)
  local link, info = rawget(_G, "GetContainerItemLink"), rawget(_G, "GetItemInfo")
  if not (isFn(link) and isFn(info)) then return false end
  local item = link(bag, slot)
  if not item then return false end
  local kind = select(9, info(item))
  return kind == "INVTYPE_BAG" or kind == "INVTYPE_QUIVER"
end

local function validAmount(copper)
  return type(copper) == "number" and copper == math.floor(copper) and copper >= 1 and copper <= MAX_COPPER
end

local function onPickup(bag, slot)
  if isBag(bag) and isIndex(slot) and cursorHas() then
    held = { bag = bag, slot = slot }
  else
    held = nil
  end
end

local function modifierDown(name)
  local fn = rawget(_G, name)
  return isFn(fn) and fn() and true or false
end

local function putInBag(bag, slot)
  if not (isBag(bag) and isIndex(slot)) or cursorHas() or GetContainerItemID(bag, slot) then return end
  local from = carried
  ExtBank.Release()
  ExtBank.Withdraw(from.bag, from.slot, bag, slot)
end

local function onBagClick(button, btn, modified)
  if not active or yielding or btn ~= "RightButton" and (modified or not carried) then return end
  if modifierDown("IsControlKeyDown") then return end
  local shift = modifierDown("IsShiftKeyDown")
  if shift and not modified then return end
  if type(button) ~= "table" or type(button.GetParent) ~= "function" or type(button.GetID) ~= "function" then
    return
  end
  local parent = button:GetParent()
  if type(parent) ~= "table" or type(parent.GetID) ~= "function" then return end
  local bag, slot = parent:GetID(), button:GetID()
  if btn ~= "RightButton" then return putInBag(bag, slot) end
  if shift then
    if not (isBag(bag) and isIndex(slot) and isBagItem(bag, slot)) then return end
    if repeated("bag", bag, slot) then return end
    ExtBank.PlaceBag(bag, slot)
    return
  end
  if repeated("item", bag, slot) then return end
  ExtBank.Deposit(bag, slot)
end

local function hookInput()
  local list = {
    { "PickupContainerItem", onPickup },
    { "ContainerFrameItemButton_OnClick", onBagClick },
    { "ContainerFrameItemButton_OnModifiedClick", function(button, btn) onBagClick(button, btn, true) end },
  }
  for _, entry in ipairs(list) do
    local name, fn = entry[1], entry[2]
    if not inputHooked[name] and type(rawget(_G, name)) == "function" then
      inputHooked[name] = true
      hooksecurefunc(name, function(...) guard(fn, ...) end)
    end
  end
end

function ExtBank.Watch()
  watching = true
  hookInput()
  arm()
  return true
end

local function call(name, ...)
  local fn = rawget(_G, name)
  return isFn(fn) and guard(fn, ...)
end

local function sortButton()
  local button = rawget(_G, SORT_BUTTON)
  return type(button) == "table" and button or nil
end

local function buildSortButton(store)
  call("ExtBank_Open", store)
  call("ExtBank_Close")
  call("ExtBankSetActive", 1)
  return sortButton()
end

local function sortRuns()
  call("ExtBank_Redraw")
  local button = sortButton()
  local enabled = button and button:IsEnabled()
  return button ~= nil and enabled ~= 1 and enabled ~= true
end

local function endSort(complete)
  local store = sorting
  if not store then return end
  sorting = nil
  EbonAPI.Bus.untick(SORT_TICK)
  guard(subs.fire, subs, "sorted", store, complete)
end

local function pollSort()
  if not sortRuns() then endSort(true) end
end

local function haltSort()
  if not sorting then return end
  call("ExtBank_Close")
  endSort(false)
end

function ExtBank.Sorting()
  return sorting
end

function ExtBank.Sort(store)
  store = storeOf(store)
  if sorting or not active or shown ~= store or (store == 1 and not lastWarband) then return false end
  local button = sortButton() or buildSortButton(store)
  local click = button and button:GetScript("OnClick")
  if not isFn(click) or not guard(click, button) then return false end
  sorting = store
  ExtBank.Release()
  if sortRuns() then
    EbonAPI.Bus.tick(SORT_TICK, SORT_POLL, pollSort, "EbonAPI.ExtBank")
    guard(subs.fire, subs, "sorting", store)
  else
    endSort(true)
  end
  return true
end

function ExtBank.Begin(store)
  store = storeOf(store)
  if not isFn(rawget(_G, "ExtBankMove")) then return false end
  if active then
    if requested ~= store then
      haltSort()
      ExtBank.Release()
      requested = store
      shown = nil
      send(240, store, 0, 0)
      call("ExtBankSetActive", 1)
    end
    return true
  end
  requested = store
  shown = nil
  send(240, store, 0, 0)
  call("ExtBankOpen")
  call("ExtBankSetActive", 1)
  active = true
  return true
end

function ExtBank.End()
  haltSort()
  ExtBank.Release()
  call("ExtBankSetActive", 0)
  active = false
  shown = nil
  requested = nil
end

function ExtBank.Active()
  return active
end

function ExtBank.Yield(on)
  yielding = on
  if active then call("ExtBankSetActive", on and 0 or 1) end
end

function ExtBank.Gold()
  return lastGold
end

function ExtBank.WarbandOpen()
  return lastWarband
end

function ExtBank.Held()
  if held and not cursorHas() then held = nil end
  if not held then return nil end
  return { bag = held.bag, slot = held.slot }
end

local function showCarried()
  if GetCursorInfo() then ExtBank.Release() else SetCursor(carried.icon) end
end

local function raiseVeil()
  if not veil then
    veil = CreateFrame("Frame", nil, UIParent)
    veil:SetFrameStrata("BACKGROUND")
    veil:SetFrameLevel(0)
    veil:SetAllPoints(UIParent)
    veil:EnableMouse(true)
    veil:SetScript("OnUpdate", showCarried)
    veil:SetScript("OnMouseDown", function() ExtBank.PutBack() end)
  end
  veil:Show()
end

function ExtBank.Carry(bag, slot)
  local entry = active and entryAt(requested, bag, slot)
  if not entry or GetCursorInfo() then return false end
  local icon = GetItemIcon(entry.item)
  carried = { bag = bag, slot = slot, item = entry.item, icon = icon and SetCursor(icon) and icon or UNKNOWN_ICON }
  EbonAPI.ItemSounds.PickUp(entry.item)
  raiseVeil()
  notify("carry")
  return true
end

function ExtBank.Carried()
  return carried
end

function ExtBank.Release()
  if not carried then return end
  carried = nil
  veil:Hide()
  ResetCursor()
  notify("carry")
end

function ExtBank.PutBack()
  EbonAPI.ItemSounds.PutDown(carried.item)
  ExtBank.Release()
end

function ExtBank.Deposit(bag, slot, toBag, toSlot)
  if not (isBag(bag) and isIndex(slot)) then return false end
  if toBag == nil and toSlot == nil then
    return send(bag, slot, 255, 0)
  end
  if not (isIndex(toBag) and isIndex(toSlot)) then return false end
  return send(bag, slot, 20 + toBag, toSlot)
end

function ExtBank.Withdraw(bag, slot, toBag, toSlot)
  if not (isIndex(bag) and isIndex(slot)) then return false end
  local key, move = followCell(bag, slot)
  if not (isBag(toBag) and isIndex(toSlot)) then return send(20 + bag, slot, AREA_TO_PLAYER, 0) end
  EbonAPI.Bus.after(LAND_TICK .. bag .. ":" .. slot, LAND_WAIT, function()
    if active and move and moving[key] == move then send(20 + bag, slot, AREA_TO_PLAYER, 0) end
  end, "EbonAPI.ExtBank")
  return send(20 + bag, slot, toBag, toSlot)
end

function ExtBank.PlaceBag(bag, slot, index)
  if not (isBag(bag) and isIndex(slot)) then return false end
  if index == nil then
    followBag(GetContainerItemID(bag, slot))
    return send(bag, slot, AREA_BAGSLOTS, AREA_FIRST_FREE)
  end
  if not isIndex(index) then return false end
  return send(bag, slot, AREA_BAGSLOTS, index)
end

function ExtBank.IsBagItem(bag, slot)
  return isBagItem(bag, slot)
end

function ExtBank.TakeBag(index)
  if not isIndex(index) then return false end
  local snap = models[requested]
  local bag = snap and snap.bags and snap.bags[index]
  if bag then followBag(bag.item) end
  return send(AREA_BAGSLOTS, index, AREA_TO_PLAYER, 0)
end

function ExtBank.Unlock(store)
  if not active or shown ~= storeOf(store) then return false end
  local unlock = rawget(_G, "ExtBankUnlock")
  if not isFn(unlock) then return false end
  guard(unlock)
  return true
end

function ExtBank.NextCost(store)
  local snap = models[storeOf(store)]
  if not snap or type(snap.unlocked) ~= "number" or snap.unlocked >= MAX_SLOTS then return nil end
  return SLOT_COSTS[math.min(snap.unlocked + 1, #SLOT_COSTS)] * COPPER_PER_GOLD
end

function ExtBank.OpenCost()
  return WARBAND_OPEN_GOLD * COPPER_PER_GOLD
end

local function moveGold(area, copper)
  if not (active and shown == 1 and lastWarband and validAmount(copper)) then return false end
  return send(area, 0, 0, 0, copper)
end

function ExtBank.DepositGold(copper)
  return moveGold(AREA_GOLD_DEPOSIT, copper)
end

function ExtBank.WithdrawGold(copper)
  return moveGold(AREA_GOLD_WITHDRAW, copper)
end

function ExtBank.Snapshot(store)
  return models[storeOf(store)]
end

function ExtBank.Showing()
  return shown
end

function ExtBank.Move(fromBag, fromSlot, toBag, toSlot)
  local move = rawget(_G, "ExtBankMove")
  if type(move) ~= "function" then return false end
  if not (isIndex(fromBag) and isIndex(fromSlot) and isIndex(toBag) and isIndex(toSlot)) then
    return false
  end
  followCell(fromBag, fromSlot)
  guard(move, 20 + fromBag, fromSlot, 20 + toBag, toSlot, 0)
  return true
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
