EbonAPI = EbonAPI or {}
EbonAPI.Tip = {}

local Tip = EbonAPI.Tip
local Bricks, Bus, EchoCatalog = EbonAPI.Bricks, EbonAPI.Bus, EbonAPI.EchoCatalog
local THEME = EbonAPI.Palette.THEME
local S = Bricks.value

local CLOCK = "EbonAPI.Tip"
local PERIOD = TOOLTIP_UPDATE_TIME or 0.2
local ITEM_TIPS = {
  "GameTooltip",
  "ItemRefTooltip",
  "ShoppingTooltip1",
  "ShoppingTooltip2",
  "ShoppingTooltip3",
  "ItemRefShoppingTooltip1",
  "ItemRefShoppingTooltip2",
}

local current
local clocked = false
local pulse

function Tip.skin()
  if not S("widgets.tooltip.skinned") or not GameTooltip or not GameTooltip.SetBackdropColor then return end

  local bg, border = THEME.bg, THEME.border

  GameTooltip:SetBackdropColor(bg[1], bg[2], bg[3], 1)
  GameTooltip:SetBackdropBorderColor(border[1], border[2], border[3], border[4])
end

local function place(owner, def)
  local anchor = def.anchor

  if type(anchor) == "function" then
    anchor = anchor(owner)
  end

  if def.gap and (anchor == "ANCHOR_LEFT" or anchor == "ANCHOR_RIGHT") then
    GameTooltip:SetOwner(owner, "ANCHOR_NONE")
    GameTooltip:ClearAllPoints()

    if anchor == "ANCHOR_LEFT" then
      GameTooltip:SetPoint("RIGHT", owner, "LEFT", -def.gap, 0)
    else
      GameTooltip:SetPoint("LEFT", owner, "RIGHT", def.gap, 0)
    end
  else
    GameTooltip:SetOwner(owner, anchor or S("widgets.tooltip.anchor"))
  end
end

local function clock()
  local cur = current
  local want = cur and (cur.def.card or cur.empty or cur.idle or cur.poll) and true or false

  if want == clocked then return end

  clocked = want

  if want then
    Bus.tick(CLOCK, PERIOD, function() Tip.step() end)
  else
    Bus.untick(CLOCK)
  end
end

local function close(cur)
  local card = cur.def.card

  if card then
    card:Hide()
  elseif GameTooltip and GameTooltip:GetOwner() == cur.element then
    GameTooltip:Hide()
  end
end

local function render(cur)
  local def, element = cur.def, cur.element

  if def.card then
    local data = def.fill(element)

    if data then
      def.card:Show(element, data)
    else
      def.card:Hide()
    end

    return
  end

  place(element, def)
  Tip.skin()

  if def.fill(element, GameTooltip) == false then
    GameTooltip:Hide()
    cur.idle = false

    return
  end

  GameTooltip:Show()
  cur.idle = not GameTooltip:IsShown()
end

local function check(cur, force)
  local def = cur.def
  local key = true

  if def.key then
    key = def.key(cur.element)
  end

  if key == nil or key == false or key == "" then
    if not cur.empty then
      cur.empty, cur.key, cur.idle = true, nil, false
      close(cur)
    end
  elseif force or cur.empty or key ~= cur.key then
    cur.empty, cur.key = false, key
    render(cur)
  end

  clock()
end

function Tip.step()
  local cur = current

  if not cur then
    return clock()
  end

  if not cur.element:IsVisible() then
    return Tip.hide(cur.element)
  end

  if cur.def.card and not cur.empty and not cur.def.card:IsShown() then
    current = nil

    return clock()
  end

  check(cur)
end

function pulse(owner)
  if current and current.element == owner then
    Tip.step()
  end
end

function Tip.show(element, def)
  def = def or element.tipDef

  if not def or not (def.card or GameTooltip) then return end

  local cur = { element = element, def = def, empty = true }

  current = cur

  if not def.card then
    if element.UpdateTooltip == nil or element.UpdateTooltip == pulse then
      element.UpdateTooltip = pulse
    else
      cur.poll = true
    end
  end

  check(cur, true)
end

function Tip.hide(element)
  local cur = current

  if element and not (cur and cur.element == element) then
    if GameTooltip and GameTooltip:GetOwner() == element then
      GameTooltip:Hide()
    end

    return
  end

  if cur then
    current = nil
    clock()

    if cur.def.card then
      cur.def.card:Hide()

      return
    end
  end

  if GameTooltip then
    GameTooltip:Hide()
  end
end

function Tip.refresh(element)
  if current and current.element == element then
    check(current)
  end
end

function Tip.bind(element, def)
  element.tipDef = def

  if not element.tipHooked then
    element.tipHooked = true
    element:HookScript("OnEnter", function(self) Tip.show(self) end)
    element:HookScript("OnLeave", function(self) Tip.hide(self) end)
  end

  return element
end

local function flattenHidden(tooltip)
  local name = tooltip:GetName()
  local changed = false

  for i = 2, tooltip:NumLines() do
    local left, right = _G[name .. "TextLeft" .. i], _G[name .. "TextRight" .. i]

    if not left:IsShown() and not right:IsShown() and (left:GetText() or "") == "" then
      left:Show()
      changed = true
    end
  end

  if changed then
    tooltip:Show()
  end
end

local function describeOwnEcho(tooltip)
  local _, link = tooltip:GetItem()
  local item = link and tonumber(link:match("item:(%d+)"))
  local shown = item and EchoCatalog.TomeEcho(item)
  local own = shown and EchoCatalog.TomeEcho(item, select(2, UnitClass("player")))

  if own == shown then return end

  local before, after = EchoCatalog.Description(shown), EchoCatalog.Description(own)

  if not before or not after then return end

  local name = tooltip:GetName()

  for i = 2, tooltip:NumLines() do
    local left = _G[name .. "TextLeft" .. i]

    if left:GetText() == before then
      left:SetText(after)
      tooltip:Show()

      return
    end
  end
end

function Tip.install()
  for _, name in ipairs(ITEM_TIPS) do
    local tooltip = _G[name]

    if tooltip then
      tooltip:HookScript("OnTooltipSetItem", flattenHidden)
      tooltip:HookScript("OnTooltipSetItem", describeOwnEcho)
    end
  end
end
