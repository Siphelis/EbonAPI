local EbonAPI = EbonAPI

local BagMarks = {}
EbonAPI.BagMarks = BagMarks

local CLIENT_MODULE = "bagsort"
local CLIENT_LEVEL = "itemlevel"
local CLIENT_SLOT = 37
local CLIENT_LEVEL_SIZE = 12
local LOCK_TEXTURE = "Interface\\AddOns\\ProjectEbonhold\\DragonUI\\Textures\\UI\\BagSortLock"
local DEFAULT_COLOR = { 0.15, 0.80, 1.00, 0.95 }
local DEFAULT_HOTKEY = "ALT_LEFT"
local CHAT_PREFIX = "|cff00cc66Sort:|r "
local TICK_ID = "EbonAPI.BagMarks.watch"
local REPAINT_ID = "EbonAPI.BagMarks.repaint"
local OWNER = "EbonAPI"
local TICK_EVERY = 0.25
local REPAINT_DELAY = 0.05
local CLICK_DEBOUNCE = 0.15
local HOTKEYS = {
  ALT_LEFT = { "ALT", "LeftButton" },
  CTRL_LEFT = { "CTRL", "LeftButton" },
  SHIFT_LEFT = { "SHIFT", "LeftButton" },
  ALT_RIGHT = { "ALT", "RightButton" },
  CTRL_RIGHT = { "CTRL", "RightButton" },
  SHIFT_RIGHT = { "SHIFT", "RightButton" },
  ALT_MIDDLE = { "ALT", "MiddleButton" },
  CTRL_MIDDLE = { "CTRL", "MiddleButton" },
  SHIFT_MIDDLE = { "SHIFT", "MiddleButton" },
}

local floor, abs = math.floor, math.abs

local buttons = setmetatable({}, { __mode = "k" })
local open = {}
local listeners = {}
local registered = setmetatable({}, { __mode = "k" })
local painting = false
local pending = false
local ticking = false
local proxy = { size = 1 }
local hideProxy = { size = 0 }

function proxy.GetName(self) return self.name end
function hideProxy.GetName() return "EbonAPIBagMarksHide" end
function hideProxy.GetID(self) return self.id end

local function guard(fn, ...)
  local sort = EbonAPI.BagSort
  if sort and sort.Guard then return sort.Guard(fn, ...) end
  return (pcall(fn, ...))
end

local function client()
  local dragon = rawget(_G, "DragonUI")
  if type(dragon) ~= "table" then return nil end
  return dragon
end

local function lockConfig()
  local dragon = client()
  if not dragon or type(dragon.IsModuleEnabled) ~= "function" or type(dragon.GetModuleConfig) ~= "function" then return nil end
  local ok, on = pcall(dragon.IsModuleEnabled, dragon, CLIENT_MODULE)
  if not ok or not on then return nil end
  local got, cfg = pcall(dragon.GetModuleConfig, dragon, CLIENT_MODULE)
  if not got or type(cfg) ~= "table" then return nil end
  return cfg, dragon
end

local function eligible(button)
  local bag, slot = button.bag, button.slot
  return button.mode ~= "guild" and type(bag) == "number" and type(slot) == "number"
end

local function slotKey(button)
  if button._markBag ~= button.bag or button._markSlot ~= button.slot then
    button._markBag, button._markSlot = button.bag, button.slot
    button._markKey = tostring(button.bag) .. ":" .. tostring(button.slot)
  end
  return button._markKey
end

local function lockColor(cfg, dragon)
  local c = cfg.lock_color
  if type(c) ~= "table" or type(c[1]) ~= "number" or type(c[2]) ~= "number" or type(c[3]) ~= "number" then
    c = dragon.BagSortDefaultLockColor
  end
  if type(c) ~= "table" or type(c[1]) ~= "number" or type(c[2]) ~= "number" or type(c[3]) ~= "number" then
    c = DEFAULT_COLOR
  end
  return c[1], c[2], c[3], type(c[4]) == "number" and c[4] or 1
end

local function paintLock(button, cfg, dragon)
  if type(button.SetLock) ~= "function" then return end
  local locks = cfg and cfg.lockedSlots
  local on = type(locks) == "table" and eligible(button) and locks[slotKey(button)] == true
  if on then
    button:SetLock(LOCK_TEXTURE, lockColor(cfg, dragon))
  else
    button:SetLock(nil)
  end
  button._lockOn = on
end

local function paintUnusable(button, dragon)
  if type(button.SetUnusable) ~= "function" then return end
  local flag = false
  local link = button.link
  if link and eligible(button) and type(dragon.IsUnusableItemTintEnabled) == "function"
    and type(dragon.IsItemUnusableForTint) == "function" and dragon:IsUnusableItemTintEnabled() then
    local bag, slot = button.bag, button.slot
    local texture, _, locked = GetContainerItemInfo(bag, slot)
    local _, duration, enable = GetContainerItemCooldown(bag, slot)
    local cooling = duration and duration > 0 and enable == 0
    if texture and not locked and not cooling and dragon:IsItemUnusableForTint(link, bag, slot) then
      flag = true
    end
  end
  if flag or button.unusable then
    button:SetUnusable(flag)
  end
end

local function fitGlow(button)
  local glow = button._duiNewGlow
  if not glow then return end
  local width, height = button:GetWidth(), button:GetHeight()
  for _, name in ipairs({ "ring", "flash", "star" }) do
    local region = glow[name]
    if region then
      region:ClearAllPoints()
      region:SetPoint("CENTER", button, "CENTER", 0, 0)
      region:SetWidth(width)
      region:SetHeight(height)
    end
  end
end

local function paintNew(button, dragon)
  local items = dragon.NewItems
  if type(items) ~= "table" or type(items.UpdateContainer) ~= "function" or not button.bag then return end
  local name = button:GetName()
  if not name then return end
  proxy.name = name
  painting = true
  local ok, err = pcall(items.UpdateContainer, items, proxy)
  painting = false
  if not ok then return EbonAPI.BagSort.Report(err) end
  fitGlow(button)
end

local function paint(button)
  local dragon = client()
  if not dragon then return end
  local cfg = lockConfig()
  if cfg or button._lockOn then paintLock(button, cfg, dragon) end
  paintUnusable(button, dragon)
  paintNew(button, dragon)
end

local function repaintAll()
  pending = false
  for button in pairs(buttons) do
    if button:IsVisible() then guard(paint, button) end
  end
end

local function scheduleRepaint()
  if pending then return end
  pending = true
  EbonAPI.Bus.after(REPAINT_ID, REPAINT_DELAY, repaintAll, OWNER)
end

local function notify()
  for index = 1, #listeners do guard(listeners[index]) end
end

local function follow(dragon, name, fn)
  if type(dragon[name]) == "function" then hooksecurefunc(dragon, name, fn) end
end

local function hotkeyFor(cfg)
  local value = type(cfg.lock_hotkey) == "string" and string.upper(cfg.lock_hotkey) or DEFAULT_HOTKEY
  return HOTKEYS[value] or HOTKEYS[DEFAULT_HOTKEY]
end

local function hotkeyPressed(cfg, mouseButton)
  local bind = hotkeyFor(cfg)
  if mouseButton ~= bind[2] then return false end
  local alt = IsAltKeyDown() and true or false
  local ctrl = IsControlKeyDown() and true or false
  local shift = IsShiftKeyDown() and true or false
  if bind[1] == "ALT" then return alt and not ctrl and not shift end
  if bind[1] == "CTRL" then return ctrl and not alt and not shift end
  return shift and not alt and not ctrl
end

local function say(dragon, text, bag, slot)
  local l = dragon.L
  local template = type(l) == "table" and l[text] or text
  DEFAULT_CHAT_FRAME:AddMessage(string.format(CHAT_PREFIX .. template, bag, slot), 0.4, 1, 0.4)
end

local function toggleLock(button, mouseButton)
  if button.mode ~= "container" or not eligible(button) then return end
  local cfg, dragon = lockConfig()
  if not cfg or not hotkeyPressed(cfg, mouseButton) then return end
  local now = GetTime()
  if button._markClick and now > 0 and now - button._markClick < CLICK_DEBOUNCE then return end
  button._markClick = now
  if type(cfg.lockedSlots) ~= "table" then cfg.lockedSlots = {} end
  local bag, slot = button.bag, button.slot
  local key = slotKey(button)
  local state = not (cfg.lockedSlots[key] == true)
  if state then
    cfg.lockedSlots[key] = true
    say(dragon, "Slot locked (bag %d, slot %d).", bag, slot)
  else
    cfg.lockedSlots[key] = nil
    say(dragon, "Slot unlocked (bag %d, slot %d).", bag, slot)
  end
  if type(dragon.RefreshBagSortLockMarkers) == "function" then guard(dragon.RefreshBagSortLockMarkers, dragon) end
  paintLock(button, cfg, dragon)
  if CursorHasItem() then
    PickupContainerItem(bag, slot)
    if CursorHasItem() then ClearCursor() end
  end
end

local function start()
  local dragon = client()
  if not dragon then return end
  follow(dragon, "RefreshBagSortLockMarkers", scheduleRepaint)
  follow(dragon, "RefreshUnusableItemTints", scheduleRepaint)
  follow(dragon, "RefreshItemLevel", notify)
  local items = dragon.NewItems
  if type(items) ~= "table" then return end
  if type(items.AttachContainers) == "function" then
    items:AttachContainers(function()
      if not painting then scheduleRepaint() end
      return true
    end)
  end
  if type(items.Refresh) == "function" then items:Refresh() end
end

local function onClientLoaded(name)
  if name ~= "ProjectEbonhold" then return end
  EbonAPI.Bus.offCore("ADDON_LOADED", onClientLoaded)
  guard(start)
end

local function doAttach(button)
  if button._markAttached then return end
  button._markAttached = true
  buttons[button] = true
  local name = button:GetName()
  if name then _G[name .. "Item1"] = button end
  button:HookScript("OnClick", function(self, mouseButton)
    if mouseButton ~= "MiddleButton" then guard(toggleLock, self, mouseButton) end
  end)
  button:HookScript("OnMouseUp", function(self, mouseButton)
    if mouseButton == "MiddleButton" and MouseIsOver(self) then guard(toggleLock, self, mouseButton) end
  end)
  button:HookScript("OnEnter", function(self)
    local dragon = client()
    local items = dragon and dragon.NewItems
    if type(items) == "table" and type(items.OnSlotEnter) == "function" then
      guard(items.OnSlotEnter, items, self)
    end
  end)
end

function BagMarks.Attach(button)
  if not button then return end
  guard(doAttach, button)
end

function BagMarks.Paint(button)
  if not button then return end
  guard(paint, button)
end

local function paintLevel(button, dragon, link, context)
  dragon.UpdateItemLevelSlot(button, link, nil, context)
  local text = button.__DragonUI_ILvl
  if not text then return end
  local cfg = dragon:GetModuleConfig(CLIENT_LEVEL)
  local wanted = floor((cfg and cfg.font_size or CLIENT_LEVEL_SIZE) * button:GetWidth() / CLIENT_SLOT + 0.5)
  local path, size, flags = text:GetFont()
  if path and abs(size - wanted) > 0.1 then text:SetFont(path, wanted, flags) end
end

function BagMarks.ItemLevel(button, link, context)
  local dragon = client()
  if not button or not dragon or type(dragon.UpdateItemLevelSlot) ~= "function" then return end
  guard(paintLevel, button, dragon, link, context)
end

function BagMarks.OnRefresh(fn)
  if type(fn) == "function" then listeners[#listeners + 1] = fn end
end

local function tickLocks()
  local cfg, dragon = lockConfig()
  for button in pairs(buttons) do
    if button:IsVisible() and eligible(button) then
      local locks = cfg and cfg.lockedSlots
      local on = type(locks) == "table" and locks[slotKey(button)] == true
      if (button._lockOn or false) ~= on then guard(paintLock, button, cfg, dragon) end
    end
  end
end

function BagMarks.Watch(key, on)
  open[key] = on and true or nil
  local any = next(open) ~= nil
  if any and not ticking then
    ticking = true
    EbonAPI.Bus.tick(TICK_ID, TICK_EVERY, function() guard(tickLocks) end, OWNER)
  elseif not any and ticking then
    ticking = false
    EbonAPI.Bus.untick(TICK_ID)
  end
end

function BagMarks.ClearNew(bag)
  local dragon = client()
  local items = dragon and dragon.NewItems
  if type(items) ~= "table" or type(items.OnContainerHide) ~= "function" then return end
  hideProxy.id = bag
  painting = true
  guard(items.OnContainerHide, items, hideProxy)
  painting = false
  for button in pairs(buttons) do
    if button.bag == bag then guard(paintNew, button, dragon) end
  end
end

function BagMarks.AltMoney(frame)
  local dragon = client()
  if not frame or not dragon or type(dragon.RegisterAltMoneyFrame) ~= "function" or registered[frame] then return end
  registered[frame] = true
  if type(frame.EnableMouse) == "function" then frame:EnableMouse(true) end
  guard(dragon.RegisterAltMoneyFrame, { btnGold = frame })
end

EbonAPI.BagWindows.WhenReady(function()
  if client() then
    guard(start)
  else
    EbonAPI.Bus.onCore("ADDON_LOADED", onClientLoaded)
  end
end)
