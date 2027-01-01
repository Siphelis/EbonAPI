local _, ns = ...
local api = ns.api

local Vault = {}
ns.Vault = Vault

local Row = ns.VaultRow
local rowState = Row.New()

local ORDER = { "inventory", "bank", "extbank", "warband", "guildbank" }
local BASE = ORDER[1]
local EXT = { extbank = 0, warband = 1 }
local DEPOSITS = { "extbank", "warband", "bank", "guildbank" }
local EXT_LABEL = { extbank = "EV_TAB_EXTBANK", warband = "EV_TAB_WARBAND" }
Vault.EXT = EXT
Vault.EXT_LABEL = EXT_LABEL

local pages = {}
local placeLeft, placeTop
local loaded = false
local support, strip, tools
local sized = {}
local subscribed = false
local extSubscribed = false
local lastAnchor
local restore
local layout

local function windowOf(id)
  local page = pages[id]
  if not page or not page.window then return nil end
  return page.window()
end

local function globalStore()
  local account = ns.Store().account
  return account and account.global
end

local function loadPlace()
  if loaded then return end
  local g = globalStore()
  if not g then return end
  loaded = true
  if placeLeft == nil and type(g.vaultLeft) == "number" and type(g.vaultTop) == "number" then
    placeLeft, placeTop = g.vaultLeft, g.vaultTop
  end
end

local function notePlace(window)
  if not window then return end
  local left, top = window:GetLeft(), window:GetTop()
  if not left or not top then return end
  local scale = window:GetEffectiveScale() or 1
  placeLeft, placeTop = left * scale, top * scale
  local g = globalStore()
  if g then
    g.vaultLeft, g.vaultTop = placeLeft, placeTop
  end
end

local function applyPlace(window)
  loadPlace()
  if not window or placeLeft == nil or placeTop == nil then return end
  local scale = window:GetEffectiveScale() or 1
  if scale == 0 then return end
  window:ClearAllPoints()
  window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", placeLeft / scale, placeTop / scale)
end

local function pageShown(id)
  local window = windowOf(id)
  return window and window:IsShown() and true or false
end

local function ext()
  return EbonAPI and EbonAPI.ExtBank or nil
end

local function extAvailable()
  local e = ext()
  return e ~= nil and e.Available() and true or false
end

local function atBank()
  return ns.Bags.AtBank() and true or false
end

Vault.Ext = ext
Vault.ExtAvailable = extAvailable
Vault.AtBank = atBank

local format, floor, max = string.format, math.floor, math.max
local SELL_ICON = "Interface\\Icons\\INV_Misc_Coin_01"
local REPAIR_ICON = "Interface\\Icons\\Trade_BlackSmithing"
local JUNK_ICON = "Interface\\Icons\\INV_Misc_Bag_10_Green"
local STATE_EVERY, BUSY_FOR, COUNT_DELAY = 10, 5, 0.3
local vendor, busy = {}, {}
local asked, atMerchant

local function toggleMerchant()
  if atMerchant then
    CloseMerchant()
  else
    EbonAPI.Actions.OpenToolbeltMerchant()
  end
end

local function readVendor()
  local tb = EbonAPI.Toolbelt
  vendor.count, vendor.copper = tb.SellPreview()
  vendor.junk, vendor.junkCopper = tb.EbonholdSellPreview()
  vendor.pct = tb.Durability()
  vendor.cost = tb.RepairCost()
end

local function askState(force)
  local now = GetTime()
  if not force and asked and now - asked < STATE_EVERY then return end
  asked = now
  EbonAPI.Actions.RequestToolbeltState()
end

local function percent(key)
  return vendor.pct and format(ns.L[key], floor(vendor.pct + 0.5)) or nil
end

local function needsRepair()
  return (vendor.cost or 0) > 0 or (vendor.pct ~= nil and vendor.pct < 100)
end

local function visibleCount()
  local n = ns.OwnsTool("vendor") and 3 or 0
  for i = 1, #ORDER do
    local id = ORDER[i]
    if EXT[id] then
      if extAvailable() then n = n + 1 end
    elseif pages[id] and ns.Get(id, "enabled") then
      n = n + 1
    end
  end
  return n
end

local function onClick(id)
  local page = pages[id]
  if not page then return end
  if page.available() or Row.Has(rowState, id) then
    Vault.Toggle(id)
  elseif page.remote() and page.request then
    page.request()
  end
end

local function ensureStrip()
  if strip then return true end
  if not api or not api.Create then return false end
  support = CreateFrame("Frame", nil, UIParent)
  support:SetWidth(1)
  support:SetHeight(1)
  strip = api:Create("bar", support, {})
  strip:SetPoint("TOPLEFT", support, "TOPLEFT", 0, 0)
  tools = api:Create("bar", support, {})
  for i = 1, #ORDER do
    local id = ORDER[i]
    api:Create("icon", strip, {
      icon = function()
        local page = pages[id]
        return page and page.icon and page.icon() or nil
      end,
      text = function()
        local page = pages[id]
        return page and page.label() or id
      end,
      hidden = function()
        if EXT[id] then return not extAvailable() end
        return not pages[id] or not ns.Get(id, "enabled")
      end,
      checked = function()
        return Row.Has(rowState, id)
      end,
      disabled = function()
        local page = pages[id]
        if not page or Row.Has(rowState, id) then return false end
        return not (page.available() or page.remote())
      end,
      tip = function(lines)
        local page = pages[id]
        if not page or page.available() then return end
        if page.remote() then
          lines:Add(ns.L.EV_TAB_REMOTE_TIP, "text", true)
          return
        end
        local text = page.tip and page.tip()
        if text then lines:Add(text, "text", true) end
      end,
      onClick = function() onClick(id) end,
    })
  end
  local function act(kind, fn)
    busy[kind] = true
    Vault.Refresh()
    api:After("ev_busy_" .. kind, BUSY_FOR, function()
      busy[kind] = nil
      Vault.Refresh()
    end)
    fn()
  end
  local function vendorIcon(kind, fn, right, hint, spec)
    local tip = spec.tip
    spec.tip = function(lines)
      tip(lines)
      lines:Add(hint(), "muted", true)
    end
    spec.onClick = function(_, mouse)
      if mouse ~= "RightButton" then act(kind, fn) end
    end
    api:Create("icon", tools, spec):HookScript("OnClick", function(_, mouse)
      if mouse == "RightButton" then right() end
    end)
  end
  local function settings() EbonAPI.Toolbelt.Toggle("vendor") end
  local function settingsHint() return ns.L.EV_VENDOR_SETTINGS_HINT end
  vendorIcon("sell", EbonAPI.Toolbelt.Sell, settings, settingsHint, {
    icon = SELL_ICON,
    text = function() return ns.L.EV_SELL end,
    count = function() return vendor.count end,
    hidden = function() return not ns.OwnsTool("vendor") or vendor.count == nil end,
    disabled = function() return busy.sell or vendor.count == 0 end,
    tip = function(lines)
      lines:Add((vendor.count or 0) > 0 and format(ns.L.EV_SELL_GAIN, GetCoinTextureString(vendor.copper)) or ns.L.EV_SELL_NONE, "text", true)
    end,
  })
  vendorIcon("repair", EbonAPI.Actions.RepairToolbelt, settings, settingsHint, {
    icon = REPAIR_ICON,
    text = function() return ns.L.EV_REPAIR end,
    count = function() return percent("EV_DURABILITY_PCT") end,
    hidden = function() return not ns.OwnsTool("vendor") end,
    disabled = function() return busy.repair or not needsRepair() end,
    tip = function(lines)
      local cost = vendor.cost
      local text = not needsRepair() and ns.L.EV_REPAIR_NONE
        or ((cost or 0) > 0 and format(ns.L.EV_REPAIR_COST, GetCoinTextureString(cost)) or ns.L.EV_EXT_WAITING)
      lines:Add(text, "text", true)
      local state = percent("EV_DURABILITY")
      if state then lines:Add(state, "text", true) end
    end,
  })
  vendorIcon("junk", EbonAPI.Toolbelt.EbonholdSell, toggleMerchant, function()
    return atMerchant and ns.L.EV_MERCHANT_CLOSE_HINT or ns.L.EV_MERCHANT_OPEN_HINT
  end, {
    icon = JUNK_ICON,
    text = function() return ns.L.EV_JUNK end,
    count = function() return vendor.junk end,
    hidden = function() return not ns.OwnsTool("vendor") or vendor.junk == nil end,
    disabled = function() return busy.junk or vendor.junk == 0 end,
    tip = function(lines)
      lines:Add((vendor.junk or 0) > 0 and format(ns.L.EV_SELL_GAIN, GetCoinTextureString(vendor.junkCopper)) or ns.L.EV_JUNK_NONE, "text", true)
      lines:Add(ns.L.EV_JUNK_RULES, "text", true)
    end,
  })
  return true
end

local function placeTools()
  local gap = ns.Gap()
  local high, low = strip:GetHeight() or 1, tools:GetHeight() or 1
  local wrap = (strip:GetWidth() or 0) + gap + (tools:GetWidth() or 0) > (support:GetWidth() or 0)
  tools:ClearAllPoints()
  tools:SetPoint("TOPRIGHT", support, "TOPRIGHT", 0, wrap and -(high + gap) or 0)
  support:SetHeight(wrap and high + gap + low or max(high, low))
end

local function fitWidth(window)
  if support and support:GetParent() == window then
    support:SetWidth(window:GetWidth())
    placeTools()
  end
end

local function attach()
  local anchor = Row.Anchor(rowState)
  local window = anchor and windowOf(anchor)
  if not window or not ensureStrip() then
    if support then support:Hide() end
    return
  end
  support:SetParent(window)
  local page = pages[anchor]
  local foot = page and page.foot and page.foot()
  if foot and foot:IsShown() then
    ns.HangUnder(support, window, foot, ns.Gap())
  else
    ns.HangUnder(support, window)
  end
  if not sized[window] then
    sized[window] = true
    window:HookScript("OnSizeChanged", fitWidth)
  end
  fitWidth(window)
  support:Show()
  askState()
  Vault.Refresh()
end

function Vault.Register(id, page)
  pages[id] = page
end

function Vault.IsShown(id)
  return Row.Has(rowState, id) and true or false
end

local function placeBeside(frame, prev, dir, gap, y)
  frame:ClearAllPoints()
  if dir == 1 then
    frame:SetPoint("LEFT", prev, "RIGHT", gap, y)
  else
    frame:SetPoint("RIGHT", prev, "LEFT", -gap, y)
  end
end

local function screenWidth()
  return UIParent:GetWidth() * UIParent:GetEffectiveScale()
end

local function directionOf(window)
  return Row.Direction((window:GetCenter() or 0) * (window:GetEffectiveScale() or 1), screenWidth())
end

function Vault.Room(id)
  local list = Row.List(rowState)
  local room = screenWidth()
  local base = windowOf(list[1])
  if base and list[1] ~= id then
    local scale = base:GetEffectiveScale()
    room = directionOf(base) == -1 and base:GetLeft() * scale or room - base:GetRight() * scale
  end
  for i = 2, #list do
    local window = windowOf(list[i])
    if window then
      local scale = window:GetEffectiveScale()
      room = room - ns.Gap() * scale - (list[i] ~= id and window:GetWidth() * scale or 0)
    end
  end
  return room
end

local function placeRow(list)
  local first = windowOf(list[1])
  if not first then return end
  first:SetClampedToScreen(true)
  local scale = first:GetEffectiveScale() or 1
  local _, cy = first:GetCenter()
  local dir = directionOf(first)
  local gap = ns.Gap()
  local base = cy and cy * scale
  local screen = UIParent:GetHeight() * UIParent:GetEffectiveScale()
  local lifted = 0
  for i = 2, #list do
    local page = pages[list[i]]
    local window, prev = windowOf(list[i]), windowOf(list[i - 1])
    if window and prev then
      local own = window:GetEffectiveScale() or 1
      local foot = page.foot and page.foot()
      local half = (window:GetHeight() or 0) * own / 2
      local lift = (page.rise and page.rise() or 0) * own / 2
      if base then
        local below = foot and foot:IsShown() and (foot:GetHeight() or 0) * foot:GetEffectiveScale() or 0
        lift = Row.Lift(base, lift + half, half * 2 + below, screen) - half
      end
      window:SetClampedToScreen(false)
      placeBeside(window, prev, dir, gap, (lift - lifted) / own)
      lifted = lift
      if foot then ns.HangUnder(foot, window, nil, nil, dir == -1) end
    end
  end
end

function Vault.Place()
  placeRow(Row.List(rowState))
end

function layout()
  local list = Row.List(rowState)
  local anchor = list[1]
  local first = anchor and windowOf(anchor)
  if not first then
    lastAnchor = nil
    attach()
    return
  end
  if lastAnchor ~= anchor then
    loadPlace()
    if placeLeft == nil then
      notePlace(first)
    else
      applyPlace(first)
    end
    lastAnchor = anchor
  end
  placeRow(list)
  attach()
end

local function toolsShown()
  return support and support:IsShown() and ns.OwnsTool("vendor")
end

local function countsSoon()
  if toolsShown() then api:After("ev_vendor_counts", COUNT_DELAY, Vault.Refresh) end
end

local function onResult(result)
  local kind = result and result.kind
  if kind ~= "SELL" and kind ~= "REPAIR" and kind ~= "FAIL" then return end
  for key in pairs(busy) do
    busy[key] = nil
    api:CancelAfter("ev_busy_" .. key)
  end
  if kind == "REPAIR" then askState(true) end
  Vault.Refresh()
end

local function onMerchant(open)
  atMerchant = open
  Vault.Refresh()
end

api:OnEvent("MERCHANT_SHOW", function() onMerchant(true) end)
api:OnEvent("MERCHANT_CLOSED", function() onMerchant(false) end)

function Vault.Refresh()
  if not strip then return end
  if ns.OwnsTool("vendor") then readVendor() end
  strip:Refresh()
  tools:Refresh()
  if support then
    placeTools()
    if Row.Anchor(rowState) and visibleCount() >= 2 then
      support:Show()
      strip:Show()
    else
      support:Hide()
    end
  end
  if not subscribed then
    local decoders = EbonAPI and EbonAPI.Decoders
    if decoders and decoders.subscribe then
      subscribed = true
      decoders.subscribe(1270, Vault.Refresh)
      decoders.subscribe(1271, onResult)
      api:OnEvent("BAG_UPDATE", countsSoon)
      api:OnEvent("UPDATE_INVENTORY_DURABILITY", function()
        countsSoon()
        if toolsShown() then askState() end
      end)
    end
  end
  local e = ext()
  if not extSubscribed and e and e.Subscribe then
    extSubscribed = true
    e.Subscribe(function(kind) if kind ~= "changed" or not e.Sorting() then Vault.Refresh() end end)
  end
end

local function usable(id)
  local page = pages[id]
  return page ~= nil and (EXT[id] ~= nil or ns.Get(id, "enabled")) and page.available() and true or false
end

function Vault.Show(id)
  if not usable(id) then return false end
  if id ~= BASE and usable(BASE) then Vault.Show(BASE) end
  if Row.Has(rowState, id) and pageShown(id) then return true end
  local ok, err = pcall(pages[id].open)
  if not ok then
    geterrorhandler()(err)
    return false
  end
  if pageShown(id) then Row.Add(rowState, id) end
  layout()
  return Row.Has(rowState, id)
end

function Vault.Hide(id)
  if id == nil then
    local list = Row.List(rowState)
    for i = #list, 1, -1 do Vault.Hide(list[i]) end
    return
  end
  local page = pages[id]
  if not page then return end
  if pageShown(id) then page.close() end
  if Row.Has(rowState, id) then Vault.Hidden(id) end
end

function Vault.Toggle(id)
  if Row.Has(rowState, id) and pageShown(id) then
    Vault.Hide(id)
  else
    Vault.Show(id)
  end
end

function Vault.Shown(id)
  if id ~= BASE and not Row.Has(rowState, BASE) and not Vault.Show(BASE) then
    pages[id].close()
    return
  end
  Row.Add(rowState, id)
  layout()
end

local function displayed(id)
  return pageShown(id) or id == "bank" and BankFrame ~= nil and BankFrame:IsShown()
end

local function fitter(id, size, need)
  local family = GetItemFamily(id) or 0
  return function(read, from)
    local holds, room = false, 0
    read(from, function(item, count, locked, only)
      if not item then
        if (only or 0) == 0 or bit.band(family, only) > 0 then room = room + size end
      elseif item == id then
        holds = true
        if not locked then room = room + max(size - (count or size), 0) end
      end
    end)
    return holds and room >= need
  end
end

function Vault.EndDeposit()
  if restore then restore() end
  restore = nil
end

function Vault.AimDeposit(cell, mouse)
  Vault.EndDeposit()
  if mouse ~= "RightButton" or IsModifiedClick() or CursorHasItem() then return end
  if MerchantFrame and MerchantFrame:IsShown() then return end
  local bag, slot = cell:GetParent():GetID(), cell:GetID()
  local _, count, locked = GetContainerItemInfo(bag, slot)
  local id = GetContainerItemID(bag, slot)
  local size = id and select(8, GetItemInfo(id))
  if locked or not size then return end
  local fits = fitter(id, size, count or 1)
  for i = 1, #DEPOSITS do
    local page = pages[DEPOSITS[i]]
    if page and page.available() and displayed(DEPOSITS[i]) then
      local found, undo = page.aim(fits)
      if found then
        restore = undo
        return
      end
    end
  end
end

local function closeDependents()
  local list = Row.List(rowState)
  for i = #list, 1, -1 do
    if list[i] ~= BASE then Vault.Hide(list[i]) end
  end
end

local function endSession(id)
  if id ~= "bank" and not (EXT[id] and ns.Get("bank", "enabled")) then return end
  if not atBank() or pageShown("bank") then return end
  for other in pairs(EXT) do
    if pageShown(other) then return end
  end
  ns.CloseBank()
end

function Vault.Hidden(id)
  if id == BASE and not pageShown(BASE) then closeDependents() end
  if Row.Anchor(rowState) == id then notePlace(windowOf(id)) end
  Row.Remove(rowState, id)
  layout()
  endSession(id)
end
