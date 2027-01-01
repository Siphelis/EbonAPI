local _, ns = ...
local api = ns.api

local Vault = ns.Vault
local EXT, EXT_LABEL = Vault.EXT, Vault.EXT_LABEL
local ext, extAvailable, atBank = Vault.Ext, Vault.ExtAvailable, Vault.AtBank

local L = ns.L
local floor, max = math.floor, math.max
local format = string.format
local ExtVault = {}
ns.ExtVault = ExtVault

local TITLES = { extbank = "EV_TAB_EXTBANK", warband = "EV_TAB_WARBAND" }
local OTHER = { extbank = "warband", warband = "extbank" }
local W = {}
local searchText = ""
local changeSubscribed = false
local moneyWatched = false

local sizeOf = ns.SizeOf
local Grid, Column = ns.Grid, ns.Column
local BUY, EMPTY_BAG, VEILED = "buy", "Interface\\PaperDoll\\UI-PaperDoll-Slot-Bag", EbonAPI.BagPieces.VEILED

local KEYS = {
  columns = true, spacing = true, scale = true, alpha = true, reverseSlots = true,
  bagBreak = true, byFamily = true, hiddenBags = true, showMoney = true, showFilters = true,
}

local function setShown(frame, show)
  if show then frame:Show() else frame:Hide() end
end

local function service()
  return EbonAPI and EbonAPI.ExtBank or nil
end

local function isOpen(id)
  local f = W[id]
  return f ~= nil and f.win:IsShown() and true or false
end

local function matches(f, link)
  return (searchText == "" or ns.Search.Matches(link, searchText)) and ns.Filters.Matches(f, link)
end

local function filtering(f)
  return searchText ~= "" or ns.Filters.Active(f)
end

local function hits(f)
  local n = 0
  for _, cell in pairs(f.cells) do
    if cell:IsShown() and cell.vKey and matches(f, cell.link) then n = n + 1 end
  end
  return n
end

local function snapshotOf(f)
  local e = service()
  return e and e.Snapshot(f.store) or nil
end

local function bagHasMatch(f, index)
  local snap = snapshotOf(f)
  for _, entry in pairs(snap and snap.cells and snap.cells[index] or {}) do
    if entry.item and matches(f, format("item:%d:%d:0:0:0:0:%d", entry.item, entry.enchant or 0, entry.suffix or 0)) then return true end
  end
  return false
end

local function markBags(f)
  Column.Light(f, filtering(f) and f.bagHasMatch or nil)
end

local function showFree(f)
  local text = f.freeStr or ""
  if text ~= "" and filtering(f) then text = text .. "  " .. format(L.EV_EXT_FOUND, hits(f)) end
  f.freeText.text:SetText(text)
end

local function updateCell(f, cell, entry)
  local item = entry and entry.item
  cell.vCount = item and entry.count or nil
  if item then
    local key = item .. ":" .. (entry.count or 0) .. ":" .. (entry.enchant or 0) .. ":" .. (entry.suffix or 0)
    if cell.vKey ~= key then
      local link = format("item:%d:%d:0:0:0:0:%d", item, entry.enchant or 0, entry.suffix or 0)
      cell:SetItem(GetItemIcon(item), entry.count, false, (select(3, GetItemInfo(item))), link)
      cell.vKey = key
    end
    cell:SetSearchMatch(matches(f, cell.link))
  else
    if cell.vKey ~= false then
      cell:SetEmpty(ns.Get("global", "emptyTexture"))
      cell.vKey = false
    end
    cell:SetSearchMatch(not ns.Filters.Active(f))
  end
end

local function mark(cell)
  local carried, at = service().Carried(), cell.vAt
  cell:SetMoving(carried ~= nil and at ~= nil and carried.bag == at.bag and carried.slot == at.slot)
end

local function isFull(cell)
  return cell.vAt ~= nil and cell.vKey ~= nil and cell.vKey ~= false
end

local function freeIn(snap, index)
  local bag = snap.bags and snap.bags[index]
  if not bag then return 0, 0 end
  local free = bag.size
  for _, entry in pairs(snap.cells and snap.cells[index] or {}) do
    if entry.item then free = free - 1 end
  end
  return free, bag.size
end

local function listOf(snap, hidden, reverse)
  local list, free, total = {}, 0, 0
  for index = 0, (snap.unlocked or 0) - 1 do
    local open, size = freeIn(snap, index)
    free, total = free + open, total + size
    for slot = 0, hidden[index] and -1 or size - 1 do
      list[#list + 1] = { bag = index, slot = slot }
    end
  end
  if reverse then
    local n = #list
    for i = 1, floor(n / 2) do
      list[i], list[n + 1 - i] = list[n + 1 - i], list[i]
    end
  end
  return list, free, total
end

local function readStore(snap, visit)
  for index, bag in pairs(snap and snap.bags or {}) do
    local row, family = snap.cells[index] or {}, GetItemFamily(bag.item)
    for slot = 0, bag.size - 1 do
      local entry = row[slot]
      visit(entry and entry.item, entry and entry.count, false, family)
    end
  end
end

local function adopt(cell, host)
  cell:SetParent(host)
end

local function busy(f)
  local e = service()
  return e ~= nil and e.Sorting() == f.store
end

local function cellClick(f, cell, button, drag)
  local e = service()
  if not e or not cell.vAt then return end
  if busy(f) then return end
  local at = cell.vAt
  local held = e.Held()
  if held then
    e.Deposit(held.bag, held.slot, at.bag, at.slot)
    ClearCursor()
    return
  end
  local full = isFull(cell)
  if full and not drag and IsModifiedClick("CHATLINK") then
    local link = select(2, GetItemInfo(cell.vItem))
    if link then HandleModifiedItemClick(link) end
    return
  end
  local carried = e.Carried()
  if carried then
    if carried.bag == at.bag and carried.slot == at.slot then
      e.PutBack()
    else
      e.Release()
      e.Move(carried.bag, carried.slot, at.bag, at.slot)
    end
    return
  end
  if not full then return end
  if not drag and (button == "RightButton" or IsShiftKeyDown()) then
    e.Withdraw(at.bag, at.slot)
    return
  end
  e.Carry(at.bag, at.slot)
end

local function cellKey(self)
  if not self.link then return nil end
  return self.link .. "|" .. (self.vCount or 0)
end

local function cellFill(self, tooltip)
  tooltip:SetHyperlink(self.link)
  if self.vCount and self.vCount > 1 then
    tooltip:AddLine(format(L.EV_EXT_COPIES, self.vCount), 1, 1, 1)
  end
end

local CELL_TIP = { key = cellKey, fill = cellFill, anchor = "ANCHOR_RIGHT" }

local function wireCell(f, cell)
  cell:RegisterForClicks("AnyUp")
  cell:RegisterForDrag("LeftButton")
  cell:SetScript("OnClick", function(self, button) cellClick(f, self, button, false) end)
  cell:SetScript("OnDragStart", function(self) cellClick(f, self, "LeftButton", true) end)
  cell:SetScript("OnReceiveDrag", function(self) cellClick(f, self, "LeftButton", false) end)
  EbonAPI.Tip.bind(cell, CELL_TIP)
end

local function money()
  return GetCoinTextureString(GetMoney())
end

local DEPOSIT_POPUP, WITHDRAW_POPUP = "EBONVAULT_WARBAND_DEPOSIT", "EBONVAULT_WARBAND_WITHDRAW"

local function hideGold()
  StaticPopup_Hide(DEPOSIT_POPUP)
  StaticPopup_Hide(WITHDRAW_POPUP)
end

local function submitGold(withdraw, copper)
  local e = service()
  if not e or not copper or copper <= 0 then return end
  if withdraw then
    if copper > e.Gold() then
      api:Notify(L.EV_EXT_GOLD_TOO_MUCH)
    else
      e.WithdrawGold(copper)
    end
  elseif copper > GetMoney() then
    EbonAPI.Lib.errorLine(L.EV_EXT_NO_GOLD)
  else
    e.DepositGold(copper)
  end
end

local function goldDialog(ask, withdraw)
  return {
    text = ask,
    button1 = ACCEPT,
    button2 = CANCEL,
    hasMoneyInputFrame = 1,
    timeout = 0,
    hideOnEscape = 1,
    OnAccept = function(self)
      submitGold(withdraw, MoneyInputFrame_GetCopper(self.moneyInputFrame))
    end,
    OnHide = function(self)
      MoneyInputFrame_ResetMoney(self.moneyInputFrame)
    end,
    EditBoxOnEnterPressed = function(self)
      local parent = self:GetParent():GetParent()
      submitGold(withdraw, MoneyInputFrame_GetCopper(parent.moneyInputFrame))
      parent:Hide()
    end,
  }
end

StaticPopupDialogs[DEPOSIT_POPUP] = goldDialog(L.EV_EXT_GOLD_DEPOSIT_ASK, false)
StaticPopupDialogs[WITHDRAW_POPUP] = goldDialog(L.EV_EXT_GOLD_WITHDRAW_ASK, true)

local function askGold(withdraw)
  hideGold()
  StaticPopup_Show(withdraw and WITHDRAW_POPUP or DEPOSIT_POPUP)
end

local function layoutGold(f, width, show)
  local e = service()
  f.goldStr = show and GetCoinTextureString(e and e.Gold() or 0) or ""
  setShown(f.goldBar, show)
  if not show then
    sizeOf(f.goldBar, max(1, width), 1)
    return
  end
  f.deposit:Refresh()
  f.withdraw:Refresh()
  local gap = 4
  local room = max(1, width - f.deposit:GetWidth() - f.withdraw:GetWidth() - gap * 2)
  local height = max(f.deposit:GetHeight(), f.withdraw:GetHeight(), 12)
  f.goldText.text:SetWidth(room)
  f.goldText.text:SetHeight(12)
  sizeOf(f.goldText, room)
  f.goldText.text:SetText(f.goldStr)
  sizeOf(f.goldBar, max(1, width), height)
end

local function layoutFooter(f, width)
  local show = ns.Get(f.id, "showMoney") and true or false
  local half = max(1, floor(width / 2))
  local freeWidth = show and half or max(1, width)
  f.freeText.text:SetWidth(freeWidth)
  sizeOf(f.freeText, freeWidth)
  f.moneyText.text:SetWidth(half)
  sizeOf(f.moneyText, half)
  setShown(f.moneyText, show)
  f.moneyStr = show and money() or ""
  f.moneyText.text:SetText(f.moneyStr)
  sizeOf(f.footer, max(1, width), max(f.freeText:GetHeight(), 12))
end

local function stateText(f, snap)
  local e = service()
  if f.id == "warband" and not (e and e.WarbandOpen()) then return L.EV_EXT_WARBAND_LOCKED end
  if not snap then return L.EV_EXT_WAITING end
  if (snap.unlocked or 0) == 0 then return L.EV_EXT_NO_SLOT end
  return nil
end

local function waiting(f)
  return f.waitUntil ~= nil and GetTime() < f.waitUntil
end

local function endWait(f)
  f.waitUntil = nil
  api:CancelAfter("ev_wait_" .. f.id)
  markBags(f)
  f.open:Refresh()
end

local function beginWait(f)
  f.waitUntil = GetTime() + 3
  api:After("ev_wait_" .. f.id, 3, function() endWait(f) end)
  markBags(f)
  f.open:Refresh()
end

local function askBuy(f, cost, text, still, send)
  if GetMoney() < cost then
    EbonAPI.Lib.errorLine(L.EV_EXT_NO_GOLD)
    return
  end
  api:Confirm(text, function()
    local e = service()
    if not e or not ExtVault.IsOpen(f.id) or not still(e) then return end
    if send(e) then beginWait(f) end
  end)
end

local function buyClick(f)
  local e = service()
  local cost = e and e.NextCost(f.store)
  local snap = e and e.Snapshot(f.store)
  if not cost or not snap then return end
  local unlocked = snap.unlocked or 0
  askBuy(f, cost, format(L.EV_EXT_BUY_CONFIRM, unlocked + 1, GetCoinTextureString(cost)), function(s)
    local now = s.Snapshot(f.store)
    return now ~= nil and (now.unlocked or 0) == unlocked
  end, function(s) return s.Unlock(f.store) end)
end

local function openClick(f)
  local e = service()
  local cost = e and e.OpenCost()
  if not cost then return end
  askBuy(f, cost, format(L.EV_EXT_WARBAND_OPEN_CONFIRM, GetCoinTextureString(cost)), function(s)
    return not s.WarbandOpen()
  end, function(s) return s.Unlock(1) end)
end

local function slotClick(f, medal, button)
  local e = service()
  if not e or busy(f) then return end
  local index = medal.bagId
  local held = e.Held()
  if index == BUY then
    if not held and not waiting(f) then buyClick(f) end
  elseif held then
    if e.IsBagItem(held.bag, held.slot) then
      e.PlaceBag(held.bag, held.slot, index)
      ClearCursor()
    else
      EbonAPI.Lib.errorLine(L.EV_EXT_NOT_A_BAG)
    end
  elseif not medal.item then
    return
  elseif button ~= "RightButton" then
    f.column:ToggleBagFilter(index)
  elseif next(snapshotOf(f).cells[index] or {}) ~= nil then
    EbonAPI.Lib.errorLine(L.EV_EXT_BAG_NOT_EMPTY)
  else
    e.TakeBag(index)
  end
end

local function slotKey(medal)
  if medal.bagId == BUY then return BUY .. medal.cost end
  return (medal.item or 0) .. "|" .. medal.rest
end

local function slotFill(medal, tooltip)
  if medal.bagId == BUY then
    tooltip:SetText(L.EV_BUY_SLOT, 1, 1, 1)
    tooltip:AddLine(format(L.EV_EXT_BUY_TIP, GetCoinTextureString(medal.cost)))
  elseif medal.item then
    tooltip:SetHyperlink("item:" .. medal.item)
    tooltip:AddLine(L[medal.rest < 1 and "EV_BAG_SHOW" or "EV_BAG_HIDE"])
    tooltip:AddLine(L.EV_EXT_BAG_TAKE_TIP, 1, 1, 1, true)
  else
    tooltip:AddLine(L.EV_EXT_BAG_EMPTY_TIP, 1, 1, 1, true)
  end
end

local SLOT_TIP = { key = slotKey, fill = slotFill, anchor = "ANCHOR_LEFT" }

local function dressSlot(f, medal, id)
  local snap = snapshotOf(f)
  if id == BUY then
    medal.cost = service().NextCost(f.store) or 0
    medal:Dress(EMPTY_BAG, nil, false, waiting(f) and VEILED or 1, 1, 0.1, 0.1)
    return
  end
  local bag = snap and snap.bags and snap.bags[id]
  local hidden = f.hidden()[id]
  medal.item = bag and bag.item or nil
  medal:Dress(medal.item and GetItemIcon(medal.item) or EMPTY_BAG, medal.item and freeIn(snap, id) or nil, medal.item and not hidden, hidden and VEILED or 1)
end

local function wireSlot(f, medal)
  medal:SetScript("OnClick", function(self, button) slotClick(f, self, button) end)
  medal:SetScript("OnReceiveDrag", function(self) slotClick(f, self, "LeftButton") end)
  EbonAPI.Tip.bind(medal, SLOT_TIP)
  medal:HookScript("OnEnter", function(self) f.column.spec.onHover(self.bagId) end)
  medal:HookScript("OnLeave", function() f.column.spec.onHover(nil) end)
end

local function slotsOf(f, snap)
  local ids = {}
  for index = 0, (snap.unlocked or 0) - 1 do ids[#ids + 1] = index end
  if service().NextCost(f.store) then ids[#ids + 1] = BUY end
  return ids
end

local function hiddenBags(f, snap)
  local hidden = ns.Get(f.id, "hiddenBags")
  for index in pairs(snap and snap.bags and hidden or {}) do
    if not snap.bags[index] then hidden[index] = nil end
  end
  return hidden
end

local function layoutBands(f, width)
  local own = max(1, width - f.columnWidth)
  sizeOf(f.messageText, own)
  f.messageText.text:SetWidth(own)
  f.messageText:SetPoint("CENTER", f.grid, "CENTER", -f.columnWidth / 2, 0)
  ns.Filters.Layout(f, width)
  layoutFooter(f, width)
  layoutGold(f, width, f.id == "warband" and not f.locked)
end

local function refresh(f)
  local e = service()
  if not e or not f.win:IsShown() then return end
  local snap = snapshotOf(f)
  local size = ns.CellSize()
  Grid.Look(f)
  f.locked = f.id == "warband" and not e.WarbandOpen()
  local message = stateText(f, snap)
  local ready = not message
  local list, free, total = {}, 0, 0
  if ready then list, free, total = listOf(snap, hiddenBags(f, snap), ns.Get(f.id, "reverseSlots")) end
  local shown = #list
  f.grouped = ns.Get(f.id, "byFamily") == true
  f.groupAt = {}
  for i = 1, shown do
    local at = list[i]
    local cell = f.cells[i]
    if not cell then
      cell = api:Create("itemSlot", f.host, { mode = "display", size = size })
      cell:SetBorderAlpha(ns.Get("global", "borderAlpha") or 0.5)
      f.cells[i] = cell
      wireCell(f, cell)
    end
    cell.bag, cell.slot, cell.vAt = at.bag, at.slot, at
    local row = snap.cells[at.bag]
    local entry = row and row[at.slot]
    if f.grouped then
      f.groupAt[at.bag] = f.groupAt[at.bag] or {}
      f.groupAt[at.bag][at.slot] = Grid.GroupOf(entry and entry.item)
    end
    updateCell(f, cell, entry)
    cell.vItem = entry and entry.item or nil
    mark(cell)
  end
  if ready and total == 0 then message = L.EV_EXT_NO_BAG end
  for i = shown + 1, #f.cells do
    local cell = f.cells[i]
    cell.vAt = nil
    cell.vItem = nil
    cell:Hide()
  end
  f.message = message
  f.messageText.text:SetText(message or "")
  setShown(f.messageText, message ~= nil)
  setShown(f.open, f.locked)
  f.open:Refresh()
  f.freeStr = message and "" or format(L.EV_FREE_SLOTS, free, total)
  showFree(f)
  f.needsColumn = snap ~= nil and not f.locked and total == 0
  Column.Fill(f, snap and not f.locked and slotsOf(f, snap) or {})
  Grid.Place(f, shown)
  if message then f.contentW, f.contentH = 5 * size, (f.locked and 3 or 2) * size end
  Grid.Arrange(f)
  markBags(f)
  f.win:Refresh()
end

local function refreshOpen(store)
  for _, f in pairs(W) do
    if f.store == store and f.waitUntil then endWait(f) end
    if f.store == store and f.win:IsShown() then refresh(f) end
  end
end

local pending = {}
local delayed = false

local function sortingStore(store)
  local e = service()
  return e ~= nil and e.Sorting() == store
end

local function flushPending()
  delayed = false
  local stores = pending
  pending = {}
  for store in pairs(stores) do refreshOpen(store) end
end

local function sortClick(f)
  if busy(f) then return end
  local e = service()
  if e and e.Sort(f.store) == false then
    api:Notify(stateText(f, e.Snapshot(f.store)) or L.EV_EXT_WAITING)
  end
end

local function onMoney()
  for _, f in pairs(W) do
    if f.win:IsShown() then
      local show = ns.Get(f.id, "showMoney") and true or false
      if show then
        f.moneyStr = money()
        f.moneyText.text:SetText(f.moneyStr)
      end
    end
  end
end

local function applySearch(f)
  for _, cell in pairs(f.cells) do
    if cell:IsShown() then cell:SetSearchMatch(cell.vKey and matches(f, cell.link) or not cell.vKey and not ns.Filters.Active(f)) end
  end
  showFree(f)
  markBags(f)
end

local function setSearch(text, origin)
  searchText = text or ""
  for _, f in pairs(W) do
    if f.win:IsShown() then
      if f ~= origin and f.win.search then f.win.search:SetValue(searchText) end
      applySearch(f)
    end
  end
end

local function build(id)
  local f = { id = id, store = id == "warband" and 1 or 0, adopt = adopt }
  W[id] = f
  f.bands = function(width) layoutBands(f, width) end
  f.arrange = function() Grid.Arrange(f) end
  f.hidden = function() return hiddenBags(f, snapshotOf(f)) end
  f.bagHasMatch = function(index) return bagHasMatch(f, index) end
  f.refilter = function() applySearch(f) end
  local win = Grid.Window(f, {
    text = function() return L[TITLES[id]] end,
    point = { "CENTER", UIParent, "CENTER", 0, 0 },
    buttons = {
      ns.BagsButton(id),
      {
        icon = EbonAPI.BagSort.Icon(),
        text = function() return busy(f) and L.EV_SORT_RUNNING or L.EV_SORT_BANK end,
        tip = function() return nil end,
        checked = function() return busy(f) end,
        onClick = function() sortClick(f) end,
      },
      ns.SettingsButton(),
    },
    search = {
      hint = function() return L.EV_SEARCH end,
      get = function() return searchText end,
      onInput = function(_, text) setSearch(text, f) end,
    },
  })
  Column.Attach(f, {
    dress = function(medal, slot) dressSlot(f, medal, slot) end,
    wire = function(medal) wireSlot(f, medal) end,
  })
  f.messageText = f.grid:Add("text", { text = function() return f.message or "" end, width = 80 })
  f.messageText.text:SetJustifyH("CENTER")
  f.open = f.grid:Add("button", {
    text = function() return L.EV_EXT_WARBAND_OPEN end,
    disabled = function() return waiting(f) end,
    onClick = function() openClick(f) end,
  })
  f.open:SetPoint("BOTTOM", f.grid, "BOTTOM", 0, 0)
  f.open:Hide()
  ns.AddFoot(f, win)
  f.goldBar = win:Add("bar", { layout = "NONE", width = 1, height = 1 })
  f.goldText = f.goldBar:Add("text", { text = function() return f.goldStr or "" end, width = 80 })
  f.goldText:SetPoint("TOPLEFT", f.goldBar, "TOPLEFT", 0, 0)
  f.withdraw = f.goldBar:Add("button", {
    text = function() return L.EV_WITHDRAW end,
    disabled = function()
      local e = service()
      return not e or e.Gold() <= 0
    end,
    onClick = function() askGold(true) end,
  })
  f.withdraw:SetPoint("TOPRIGHT", f.goldBar, "TOPRIGHT", 0, 0)
  f.deposit = f.goldBar:Add("button", {
    text = function() return L.EV_DEPOSIT end,
    onClick = function() askGold(false) end,
  })
  f.deposit:SetPoint("TOPRIGHT", f.withdraw, "TOPLEFT", -4, 0)
  f.goldBar:Hide()
  win:HookScript("OnShow", function()
    if not moneyWatched then
      moneyWatched = true
      api:OnEvent("PLAYER_MONEY", onMoney)
    end
    win.search:SetValue(searchText)
    refresh(f)
  end)
  win:HookScript("OnShow", function() Vault.Shown(id) end)
  win:HookScript("OnHide", function()
    if f.waitUntil then endWait(f) end
    hideGold()
    ExtVault.Close(id)
    Vault.Hidden(id)
  end)
  return f
end

function ExtVault.Window(id)
  local f = W[id]
  return f and f.win or nil
end

function ExtVault.IsOpen(id)
  return isOpen(id)
end

ns.OnChange(function(frameId, key)
  local f = W[frameId]
  if not f or not f.win:IsShown() then return end
  if KEYS[key] then
    refresh(f)
  elseif key == "showBags" then
    f.win:Refresh()
    Column.Toggle(f)
  end
end)

function ExtVault.Open(id)
  if not TITLES[id] then return end
  local e = service()
  if not e then return end
  if not changeSubscribed and e.Subscribe then
    changeSubscribed = true
    e.Subscribe(function(kind, store, complete)
      if kind == "changed" then
        if not sortingStore(store) then
          refreshOpen(store)
        else
          pending[store] = true
          if not delayed then
            delayed = true
            api:After("ev_sort_refresh", 0.1, flushPending)
          end
        end
      elseif kind == "carry" then
        for _, f in pairs(W) do
          for _, cell in pairs(f.cells) do mark(cell) end
        end
      elseif kind == "sorting" or kind == "sorted" then
        refreshOpen(store)
        if kind == "sorted" and complete == true then api:Notify(L.EV_SORT_DONE) end
      end
    end)
  end
  local f = W[id] or build(id)
  e.Begin(f.store)
  if f.win:IsShown() then
    refresh(f)
  else
    f.win:Open()
  end
  local other = OTHER[id]
  if isOpen(other) then W[other].win:Close() end
end

function ExtVault.Close(id)
  local f = W[id]
  if not f then return end
  if f.win:IsShown() then f.win:Close() end
  if isOpen("extbank") or isOpen("warband") then return end
  local e = service()
  if e and e.Active() then e.End() end
end

for id, store in pairs(EXT) do
  Vault.Register(id, {
    open = function() ExtVault.Open(id) end,
    close = function() ExtVault.Close(id) end,
    window = function() return ExtVault.Window(id) end,
    available = function() return extAvailable() and atBank() end,
    aim = function(fits) return fits(readStore, snapshotOf(W[id])) end,
    remote = function() return false end,
    label = function() return L[EXT_LABEL[id]] end,
    icon = function()
      local e = ext()
      return e and e.Icon(store) or nil
    end,
    tip = function() return L.EV_TAB_BANK_TIP end,
  })
end

local watched = service()
if watched then watched.Watch() end
