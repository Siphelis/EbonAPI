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

local function sizeOf(frame, width, height)
  if width then
    frame.spec.width = width
    frame:SetWidth(width)
  end
  if height then
    frame.spec.height = height
    frame:SetHeight(height)
  end
end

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

local function refuse(text)
  UIErrorsFrame:AddMessage(text, 1, 0.1, 0.1, 1)
end

local function matches(link)
  return searchText == "" or ns.Search.Matches(link, searchText)
end

local function hits(f)
  local n = 0
  for _, cell in pairs(f.cells) do
    if cell:IsShown() and cell.vKey and matches(cell.link) then n = n + 1 end
  end
  return n
end

local function bagHit(f, index)
  if searchText == "" then return false end
  local e = service()
  local snap = e and e.Snapshot(f.store)
  local inside = snap and snap.cells and snap.cells[index]
  if not inside then return false end
  for _, entry in pairs(inside) do
    if entry.item and matches(format("item:%d:%d:0:0:0:0:%d", entry.item, entry.enchant or 0, entry.suffix or 0)) then return true end
  end
  return false
end

local function showFree(f)
  local text = f.freeStr or ""
  if text ~= "" and searchText ~= "" then text = text .. "  " .. format(L.EV_EXT_FOUND, hits(f)) end
  f.freeText.text:SetText(text)
end

local function updateCell(cell, entry)
  local item = entry and entry.item
  cell.vCount = item and entry.count or nil
  if item then
    local key = item .. ":" .. (entry.count or 0) .. ":" .. (entry.enchant or 0) .. ":" .. (entry.suffix or 0)
    if cell.vKey ~= key then
      local link = format("item:%d:%d:0:0:0:0:%d", item, entry.enchant or 0, entry.suffix or 0)
      cell:SetItem(GetItemIcon(item), entry.count, false, (select(3, GetItemInfo(item))), link)
      cell.vKey = key
    end
    cell:SetSearchMatch(matches(cell.link))
  else
    if cell.vKey ~= false then
      cell:SetEmpty(ns.Get("global", "emptyTexture"))
      cell.vKey = false
    end
    cell:SetSearchMatch(true)
  end
end

local taken

local function mark(cell, flag)
  cell:SetMoving(flag)
end

local function release()
  if taken then
    mark(taken.cell, false)
    taken = nil
  end
end

local function isFull(cell)
  return cell.vAt ~= nil and cell.vKey ~= nil and cell.vKey ~= false
end

local function gridOf(snap, cols)
  cols = cols or 10
  local at = {}
  local row = 0
  for index = 0, snap.unlocked - 1 do
    local bag = snap.bags and snap.bags[index]
    if bag then
      for slot = 0, bag.size - 1 do
        at[(row + floor(slot / cols)) * cols + slot % cols + 1] = { bag = index, slot = slot }
      end
      row = row + math.ceil(bag.size / cols)
    end
  end
  return { cols = cols, rows = row, at = at }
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
  if taken then
    local from = taken.cell
    release()
    if from == cell then
      EbonAPI.ItemSounds.PutDown(cell.vItem)
    else
      e.Move(from.vAt.bag, from.vAt.slot, at.bag, at.slot)
    end
    return
  end
  if not full then return end
  if not drag and (button == "RightButton" or IsShiftKeyDown()) then
    e.Withdraw(at.bag, at.slot)
    return
  end
  taken = { cell = cell, f = f }
  mark(cell, true)
  EbonAPI.ItemSounds.PickUp(cell.vItem)
end

local function wireCell(f, cell)
  cell:RegisterForClicks("AnyUp")
  cell:RegisterForDrag("LeftButton")
  cell:SetScript("OnClick", function(self, button) cellClick(f, self, button, false) end)
  cell:SetScript("OnDragStart", function(self) cellClick(f, self, "LeftButton", true) end)
  cell:SetScript("OnReceiveDrag", function(self) cellClick(f, self, "LeftButton", false) end)
  cell:HookScript("OnEnter", function(self)
    if self.vCount and self.vCount > 1 and GameTooltip:IsShown() and GameTooltip:GetOwner() == self then
      GameTooltip:AddLine(format(L.EV_EXT_COPIES, self.vCount), 1, 1, 1)
      GameTooltip:Show()
    end
  end)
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
    refuse(L.EV_EXT_NO_GOLD)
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
  local show = ns.Get("bank", "showMoney") and true or false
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

local function slotClick(f, cell, button)
  local e = service()
  if not e or busy(f) then return end
  local held = e.Held()
  if held then
    if e.IsBagItem(held.bag, held.slot) then
      e.PlaceBag(held.bag, held.slot, cell.vIndex)
      ClearCursor()
    else
      refuse(L.EV_EXT_NOT_A_BAG)
    end
    return
  end
  if button ~= "RightButton" or not cell.vItem then return end
  local snap = e.Snapshot(f.store)
  local inside = snap and snap.cells and snap.cells[cell.vIndex]
  if inside and next(inside) ~= nil then
    refuse(L.EV_EXT_BAG_NOT_EMPTY)
  else
    e.TakeBag(cell.vIndex)
  end
end

local function slotTip(cell)
  GameTooltip:SetOwner(cell, "ANCHOR_RIGHT")
  if cell.vItem then
    GameTooltip:SetHyperlink("item:" .. cell.vItem)
    GameTooltip:AddLine(L.EV_EXT_BAG_TAKE_TIP, 1, 1, 1, true)
  else
    GameTooltip:AddLine(L.EV_EXT_BAG_EMPTY_TIP, 1, 1, 1, true)
  end
  GameTooltip:Show()
end

local function slotCell(f, index)
  local cell = f.rail[index]
  if not cell then
    cell = api:Create("itemSlot", f.railBar.body, { mode = "display" })
    cell:RegisterForClicks("AnyUp")
    cell:SetScript("OnClick", function(self, button) slotClick(f, self, button) end)
    cell:SetScript("OnReceiveDrag", function(self) slotClick(f, self, "LeftButton") end)
    cell:HookScript("OnEnter", slotTip)
    f.rail[index] = cell
  end
  return cell
end

local function waiting(f)
  return f.waitUntil ~= nil and GetTime() < f.waitUntil
end

local function endWait(f)
  f.waitUntil = nil
  api:CancelAfter("ev_wait_" .. f.id)
  f.buy:Refresh()
  f.open:Refresh()
end

local function beginWait(f)
  f.waitUntil = GetTime() + 3
  api:After("ev_wait_" .. f.id, 3, function() endWait(f) end)
end

local function layoutRail(f, snap, width, size, spacing)
  local e = service()
  local locked = f.id == "warband" and not (e and e.WarbandOpen())
  local show = snap ~= nil and not locked and (ns.Get("bank", "showBags") or f.total == 0) and true or false
  local unlocked = snap and snap.unlocked or 0
  local perRow = max(1, floor((width + spacing) / (size + spacing)))
  local used, height = 0, 1
  if show then
    for i = 1, unlocked do
      local index = i - 1
      local cell = slotCell(f, i)
      local bag = snap.bags and snap.bags[index]
      local item = bag and bag.item or nil
      cell.vIndex = index
      cell.vItem = item
      cell:ClearAllPoints()
      cell:SetPoint("TOPLEFT", f.railBar.body, "TOPLEFT", (index % perRow) * (size + spacing), -floor(index / perRow) * (size + spacing))
      if item then
        cell:SetItem(GetItemIcon(item), 1, false, select(3, GetItemInfo(item)), "item:" .. item)
      else
        cell:SetEmpty(true)
      end
      cell:Show()
      ns.SearchMark(cell, bagHit(f, index))
      used = i
    end
    if used > 0 then height = (floor((used - 1) / perRow) + 1) * (size + spacing) - spacing end
    local cost = e and e.NextCost(f.store)
    f.buyCost = cost
    if cost then
      f.buy:ClearAllPoints()
      f.buy:SetPoint("TOPLEFT", f.railBar.body, "TOPLEFT", 0, used > 0 and -(height + spacing) or 0)
      f.buy:Show()
      height = (used > 0 and height + spacing or 0) + f.buy:GetHeight()
    else
      f.buy:Hide()
    end
  else
    f.buy:Hide()
  end
  for i = used + 1, #f.rail do
    f.rail[i]:Hide()
  end
  sizeOf(f.railBar, max(1, width), height)
  setShown(f.railBar, show)
  f.buy:Refresh()
end

local function askBuy(f, cost, text, still, send)
  if GetMoney() < cost then
    refuse(L.EV_EXT_NO_GOLD)
    return
  end
  api:Confirm(text, function()
    local e = service()
    if not e or not ExtVault.IsOpen(f.id) or not still(e) then return end
    if send(e) then
      beginWait(f)
      f.buy:Refresh()
      f.open:Refresh()
    end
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

local function refresh(f)
  local e = service()
  if not e or not f.win:IsShown() then return end
  local store = f.store
  local snap = e.Snapshot(store)
  local size = ns.CellSize()
  local spacing = ns.Get("bank", "spacing") or 2
  local columns = ns.Get("bank", "columns") or 8
  local message = stateText(f, snap)
  local grid = not message and gridOf(snap, columns) or nil
  local total, free = 0, 0
  local gridWidth, gridHeight = 1, 1
  local used = {}
  if grid then
    for pos = 1, grid.cols * grid.rows do
      local at = grid.at[pos]
      if at then
        local cell = f.cells[pos]
        if not cell then
          cell = api:Create("itemSlot", f.grid.body, { mode = "display", size = size })
          cell:SetBorderAlpha(ns.Get("global", "borderAlpha") or 0.5)
          f.cells[pos] = cell
          wireCell(f, cell)
        end
        cell.vAt = at
        local row = snap.cells[at.bag]
        local entry = row and row[at.slot]
        cell:ClearAllPoints()
        cell:SetPoint("TOPLEFT", f.grid.body, "TOPLEFT", ((pos - 1) % grid.cols) * (size + spacing), -floor((pos - 1) / grid.cols) * (size + spacing))
        cell:Show()
        updateCell(cell, entry)
        cell.vItem = entry and entry.item or nil
        if taken and taken.cell == cell and not cell.vItem then release() end
        used[pos] = true
        total = total + 1
        if not (entry and entry.item) then free = free + 1 end
      end
    end
    if total == 0 then
      message = L.EV_EXT_NO_BAG
    else
      gridWidth = grid.cols * size + (grid.cols - 1) * spacing
      gridHeight = max(1, grid.rows * (size + spacing) - spacing)
    end
  elseif not message then
    message = L.EV_EXT_NO_BAG
  end
  for pos, cell in pairs(f.cells) do
    if not used[pos] then
      cell.vAt = nil
      cell.vItem = nil
      if taken and taken.cell == cell then release() end
      cell:Hide()
    end
  end
  f.message = message
  f.messageText.text:SetText(message or "")
  setShown(f.messageText, message ~= nil)
  local locked = f.id == "warband" and not e.WarbandOpen()
  f.total = total
  if message then
    gridWidth, gridHeight = 5 * size, (locked and 3 or 2) * size
    f.freeStr = ""
  else
    f.freeStr = format(L.EV_FREE_SLOTS, free, total)
  end
  showFree(f)
  sizeOf(f.grid, gridWidth, gridHeight)
  sizeOf(f.messageText, gridWidth)
  f.messageText.text:SetWidth(gridWidth)
  setShown(f.open, locked)
  f.open:Refresh()
  layoutRail(f, snap, max(gridWidth, 5 * size), size, spacing)
  layoutFooter(f, max(gridWidth, 5 * size))
  layoutGold(f, max(gridWidth, 5 * size), f.id == "warband" and not locked)
  f.win:Layout()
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
      local show = ns.Get("bank", "showMoney") and true or false
      if show then
        f.moneyStr = money()
        f.moneyText.text:SetText(f.moneyStr)
      end
    end
  end
end

local function setSearch(text, origin)
  searchText = text or ""
  for _, f in pairs(W) do
    if f.win:IsShown() then
      if f ~= origin and f.win.search then f.win.search:SetValue(searchText) end
      for _, cell in pairs(f.cells) do
        if cell:IsShown() and cell.vKey then cell:SetSearchMatch(matches(cell.link)) end
      end
      showFree(f)
      for _, cell in pairs(f.rail) do
        if cell:IsShown() then ns.SearchMark(cell, bagHit(f, cell.vIndex)) end
      end
    end
  end
end

local function build(id)
  local f = { id = id, store = id == "warband" and 1 or 0, cells = {}, rail = {}, total = 0 }
  W[id] = f
  f.win = api:Window(id, {
    text = function() return L[TITLES[id]] end,
    shown = false,
    groundAlpha = function() return ns.Get("global", "groundAlpha") end,
    point = { "CENTER", UIParent, "CENTER", 0, 0 },
    buttons = {
      {
        icon = "INV_Misc_Bag_10",
        text = function() return busy(f) and L.EV_SORT_RUNNING or L.EV_SORT_BANK end,
        tip = function() return nil end,
        checked = function() return busy(f) end,
        onClick = function() sortClick(f) end,
      },
      ns.SettingsButton(),
      ns.BagsButton("bank"),
    },
    search = {
      hint = function() return L.EV_SEARCH end,
      get = function() return searchText end,
      onInput = function(_, text) setSearch(text, f) end,
    },
  })
  local win = f.win
  if win.close then
    win.close.onClick = function() win:Close() end
  end
  f.railBar = win:Add("bar", { layout = "NONE", width = 1, height = 1 })
  f.railBar:Hide()
  f.buy = f.railBar:Add("button", {
    text = function() return L.EV_BUY_SLOT end,
    tip = function(lines)
      lines:Add(format(L.EV_EXT_BUY_TIP, GetCoinTextureString(f.buyCost or 0)), "text", true)
    end,
    disabled = function() return waiting(f) end,
    onClick = function() buyClick(f) end,
  })
  f.buy:Hide()
  f.grid = win:Add("bar", { layout = "NONE", width = 1, height = 1 })
  f.messageText = f.grid:Add("text", { text = function() return f.message or "" end, width = 80 })
  f.messageText:SetPoint("CENTER", f.grid, "CENTER", 0, 0)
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
    if taken and taken.f == f then release() end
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

local function refreshShown()
  for _, f in pairs(W) do
    if f.win:IsShown() then refresh(f) end
  end
end

ns.OnChange(function(frameId, key)
  if frameId == "bank" and key == "showBags" then refreshShown() end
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
