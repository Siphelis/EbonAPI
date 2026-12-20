EbonAPI = EbonAPI or {}
EbonAPI.Counter = {}

local Counter = EbonAPI.Counter
local Bricks = EbonAPI.Bricks
local Kit = EbonAPI.Kit

local format, lower, ceil = string.format, string.lower, math.ceil
local ipairs, type, tostring = ipairs, type, tostring
local S = Bricks.value
local Palette = EbonAPI.Palette

local DOT_TEXTURE = "Interface\\Minimap\\UI-Minimap-Background"
local TOKENS = { "gold", "silver", "copper", "ash", "shard", "essence", "artisan" }
local KNOWN = {}

for _, name in ipairs(TOKENS) do
  KNOWN[name] = true
end

Bricks.CONTRACT.counter = { "SetValue", "SetToken", "Value", "PreferredWidth", "SetCaption", "SetGain", "SetCompact", "SetSmall", "Pulse" }

Counter.tokens = TOKENS

local function pad()
  return ceil(S("widgets.counter.height") / 4)
end

local FUNCTIONS = {}

local function iconSize()
  return S("widgets.counter.height") - 2 * S("widgets.counter.inset")
end

local function markSize(self)
  return self.icon and iconSize() or S("widgets.counter.dot")
end

local LOOKS = { medal = true }

local function medal(key)
  return S("widgets.counter.medal." .. key)
end

local function medalSize(self)
  return medal(self.small and "smallSize" or "size")
end

local function medalHold(self)
  if not self.pulseClock then
    self.pulseClock = EbonAPI.LivingPage.kit.clock(self, function(dt)
      self.pulseAge = self.pulseAge + dt

      local left = 1 - self.pulseAge / medal("pulse")

      if left <= 0 then
        self.glow:Hide()
        self.pulseClock:Hide()
      else
        self.glow:SetAlpha(medal("glowAlpha") * left)
      end
    end, 0, "counter-medal")
    self.pulseClock:Hide()
  end

  return self.pulseClock
end

function FUNCTIONS:EnableMedal()
  self.look = "medal"
  Bricks.unframe(self)
  self.dot:Hide()
  self.disc = self:CreateTexture(nil, "BACKGROUND")
  self.mark = self:CreateTexture(nil, "ARTWORK")
  self.ring = self:CreateTexture(nil, "OVERLAY")
  self.glow = self:CreateTexture(nil, "OVERLAY")
  self.glow:SetBlendMode("ADD")
  self.glow:Hide()
  self.caption = Bricks.text(self, medal("caption.font"), medal("caption.color"))
  self.caption:SetJustifyH("LEFT")
  self.gainText = Bricks.text(self, medal("gain.font"), medal("gain.color"))
  self.gainText:SetJustifyH("LEFT")
  self.captionValue, self.gainValue = "", ""
  Bricks.font(self.text, medal("amount.font"))
  Bricks.paint(self.text, "SetTextColor", medal("amount.color"))
end

function FUNCTIONS:PaintMedal()
  local art = EbonAPI.DressTree.artPath("living")
  local column = medal("column." .. self.token)
  local cell = medal("cell")

  self.carved = art ~= nil and column ~= nil
  Bricks.unpaint(self.disc)
  Bricks.unpaint(self.glow)

  if self.carved then
    for texture, at in pairs({ [self.ring] = { column, 0 }, [self.glow] = { column, 0 }, [self.disc] = { medal("disc.column"), medal("disc.row") } }) do
      texture:SetTexture(art .. "TreeNodes")
      texture:SetTexCoord(at[1] * cell, (at[1] + 1) * cell, at[2] * cell, (at[2] + 1) * cell)
      texture:SetVertexColor(1, 1, 1, 1)
    end
    self.ring:Show()
  else
    for _, texture in ipairs({ self.disc, self.glow }) do
      texture:SetTexture(Bricks.media("circle"))
      texture:SetTexCoord(0, 1, 0, 1)
      Bricks.paint(texture, "SetVertexColor", S("widgets.counter.token." .. self.token))
    end
    self.ring:Hide()
  end
end

function FUNCTIONS:LayoutMedal()
  local size, gap = medalSize(self), medal("gap")
  local ring = self.carved and size * medal("ringScale") or size
  local disc = self.carved and size * medal("disc.scale") or size
  local x = size + gap

  self:SetHeight(size)

  for texture, side in pairs({ [self.ring] = ring, [self.glow] = ring, [self.disc] = disc, [self.mark] = size * medal("icon") }) do
    texture:SetSize(side, side)
    texture:ClearAllPoints()
    texture:SetPoint("CENTER", self, "LEFT", size / 2, 0)
  end

  self.text:ClearAllPoints()
  self.caption:ClearAllPoints()
  self.gainText:ClearAllPoints()

  if self.compact or self.captionValue == "" then
    self.text:SetPoint("LEFT", self, "LEFT", x, 0)
    self.caption:Hide()
  else
    self.text:SetPoint("BOTTOMLEFT", self, "LEFT", x, medal("rise"))
    self.caption:SetPoint("TOPLEFT", self, "LEFT", x, medal("rise") - medal("lineGap"))
    self.caption:Show()
  end

  self.gainText:SetPoint("BOTTOMLEFT", self.text, "BOTTOMRIGHT", medal("gainGap"), medal("gainLift"))
  self:SetWidth(self:PreferredWidth())
end

function FUNCTIONS:SetCaption(text)
  self.captionValue = text ~= nil and tostring(text) or ""

  if self.caption then
    self.caption:SetText(self.captionValue)
    self:Layout()
  end
end

function FUNCTIONS:SetGain(text)
  self.gainValue = text ~= nil and tostring(text) or ""

  if self.gainText then
    self.gainText:SetText(self.gainValue)
    self:Layout()
  end
end

function FUNCTIONS:SetCompact(compact)
  self.compact = compact and true or false
  self:Layout()
end

function FUNCTIONS:SetSmall(small)
  self.small = small and true or false
  self:Layout()
end

function FUNCTIONS:Pulse()
  if self.look ~= "medal" or not EbonAPI.Parameters.animating() then return end

  self.pulseAge = 0
  self.glow:SetAlpha(medal("glowAlpha"))
  self.glow:Show()
  medalHold(self):Show()
end

function FUNCTIONS:Layout()
  if self.look == "medal" then
    return self:LayoutMedal()
  end

  self:SetHeight(S("widgets.counter.height"))
  local mark = markSize(self)

  self.dot:SetSize(mark, mark)
  self.dot:ClearAllPoints()
  self.dot:SetPoint("LEFT", self, "LEFT", pad(), 0)
  self.text:ClearAllPoints()
  self.text:SetPoint("LEFT", self.dot, "RIGHT", pad(), 0)
  self:SetWidth(self:PreferredWidth())
end

function FUNCTIONS:SetToken(name)
  if not KNOWN[name] then
    error(format("EbonAPI: counter SetToken expects one of %s, got %s", table.concat(TOKENS, ", "), tostring(name)), 2)
  end

  local key = S("widgets.counter.token." .. name)

  self.token = name

  if self.look == "medal" then
    return self:PaintMedal()
  end

  if not self.icon then
    Bricks.paint(self.dot, "SetVertexColor", key)
  end

  Bricks.paint(self, "SetBackdropBorderColor", key)
end

function FUNCTIONS:SetIcon(texture)
  if texture ~= nil and type(texture) ~= "string" then
    error(format("EbonAPI: counter SetIcon expects a texture path or nil, got %s", tostring(texture)), 2)
  end

  if self.look == "medal" then
    if texture and texture ~= self.icon then SetPortraitToTexture(self.mark, texture) end

    self.icon = texture

    return self.mark[texture and "Show" or "Hide"](self.mark)
  end

  self.icon = texture

  if texture then
    self.dot:SetTexture(texture)
    local trim = S("widgets.counter.trim")
    local tr, tg, tb = Palette.unpackColor(S("widgets.counter.tint"))

    self.dot:SetTexCoord(trim, 1 - trim, trim, 1 - trim)
    self.dot:SetVertexColor(tr, tg, tb, 1)
  else
    self.dot:SetTexture(DOT_TEXTURE)
    self.dot:SetTexCoord(0, 1, 0, 1)
    self:SetToken(self.token)
  end

  self:Layout()
end

function FUNCTIONS:SetValue(value)
  value = value ~= nil and tostring(value) or ""
  self.current = value
  self.text:SetText(value)
  self:SetWidth(self:PreferredWidth())
end

function FUNCTIONS:Value()
  return self.current
end

function FUNCTIONS:PreferredWidth()
  if self.look == "medal" then
    local text = ceil(self.text:GetStringWidth() or 0)
    local gain = self.gainValue ~= "" and medal("gainGap") + ceil(self.gainText:GetStringWidth() or 0) or 0
    local caption = (self.compact or self.captionValue == "") and 0 or ceil(self.caption:GetStringWidth() or 0)

    return medalSize(self) + medal("gap") + math.max(text + gain, caption)
  end

  return 3 * pad() + markSize(self) + ceil(self.text:GetStringWidth() or 0)
end

function FUNCTIONS:SetTip(title, body)
  self.tipTitle, self.tipBody = title, body
end

function FUNCTIONS:kitRefresh()
  local spec = self.spec or {}
  local value = spec.value

  if type(value) == "function" then
    value = value(self)
  end

  if spec.look == "medal" and self.look ~= "medal" then
    self:EnableMedal()
  end

  if spec.token ~= nil then
    self:SetToken(spec.token)
  end

  if self.look == "medal" then
    self:SetIcon(spec.icon)

    for key, apply in pairs({ caption = self.SetCaption, gain = self.SetGain }) do
      local item = spec[key]

      apply(self, type(item) == "function" and item(self) or item)
    end
  elseif spec.icon ~= nil or self.icon ~= nil then
    self:SetIcon(spec.icon)
  end

  self:SetTip(spec.label, spec.tip)

  if value ~= nil then
    self:SetValue(value)
  end

  self:Layout()
end

function Counter.build(parent)
  local box = CreateFrame("Frame", nil, parent)

  for name, fn in pairs(FUNCTIONS) do
    box[name] = fn
  end

  Bricks.frame(box, lower(S("widgets.counter.frame")), S("widgets.counter.fill"), S("widgets.counter.token.gold"))
  box.dot = box:CreateTexture(nil, "ARTWORK")
  box.dot:SetTexture(DOT_TEXTURE)
  box.text = Bricks.text(box, S("widgets.counter.font"), S("widgets.counter.text"))
  box.text:SetJustifyH("LEFT")
  box.current = ""
  box:SetToken("gold")
  box:Layout()
  box:EnableMouse(true)
  box:SetScript("OnEnter", function(self)
    Bricks.enterTip(self)
  end)
  box:SetScript("OnLeave", function()
    Bricks.hideTip()
  end)
  box.kitOwnTip = true

  return box
end

Bricks.register("counter", "default", Counter.build)

local function checkCounter(owner, spec, level)
  if spec.token ~= nil and not KNOWN[spec.token] then
    error(format("EbonAPI: %s: counter token expects one of %s, got %s", owner, table.concat(TOKENS, ", "),
      tostring(spec.token)), level + 1)
  end

  for _, name in ipairs({ "label", "tip", "icon" }) do
    local item = spec[name]

    if item ~= nil and type(item) ~= "string" then
      error(format("EbonAPI: %s: counter %s expects a string, got %s", owner, name, tostring(item)), level + 1)
    end
  end

  if spec.look ~= nil and not LOOKS[spec.look] then
    error(format("EbonAPI: %s: counter look expects medal, got %s", owner, tostring(spec.look)), level + 1)
  end

  for _, name in ipairs({ "caption", "gain" }) do
    local item = spec[name]

    if item ~= nil and type(item) ~= "string" and type(item) ~= "function" then
      error(format("EbonAPI: %s: counter %s expects a string or a function, got %s", owner, name, tostring(item)), level + 1)
    end
  end

  local value = spec.value

  if value ~= nil and type(value) ~= "string" and type(value) ~= "number" and type(value) ~= "function" then
    error(format("EbonAPI: %s: counter value expects a string, a number or a function, got %s", owner,
      tostring(value)), level + 1)
  end
end

local function newCounter(owner, parent, spec)
  local box = Bricks.create("counter", parent)

  box.owner, box.spec = owner, spec

  return box
end

Kit.addKind("counter", newCounter, checkCounter)
