local EbonAPI = EbonAPI
local Bricks = EbonAPI.Bricks
local Kit = EbonAPI.Kit
local Lib = EbonAPI.Lib

local unpack = unpack

local GLOW, SHADE = 0.35, 0.55
local WHOLE = { 0, 1, 0, 1 }
local WHITE = { 1, 1, 1 }

local function paint(self)
  local on = self.lit and not self.disabledState
  local light = on and 1 or SHADE
  local red, green, blue = unpack(self.tint)

  self.picture:SetDesaturated(not on)
  self.picture:SetVertexColor(red * light, green * light, blue * light)
  self.glow:SetDesaturated(not on)
  self.glow:SetVertexColor(red, green, blue)
  self.glow:SetAlpha(self.disabledState and 0 or GLOW)

  if self.glyph then
    Bricks.paint(self.glyph, "SetTextColor", on and "title" or "muted")
    self.flash:SetAlpha(self.disabledState and 0 or 1)
  end
end

local function letter(button, layer, key)
  local text = Bricks.text(button, "large", key)

  text:SetPoint("CENTER", button, "CENTER", 0, 0)
  text:SetDrawLayer(layer)

  return text
end

local function show(self, texture)
  if self.path and self.spec.round then
    SetPortraitToTexture(texture, self.path)
  else
    texture:SetTexture(self.path)
    texture:SetTexCoord(unpack(self.coords or WHOLE, 1, 4))
  end
end

local function build(_, parent, spec)
  local button = CreateFrame("Button", nil, parent)
  local size = spec.size or Bricks.value("kit.icon.size")

  button.picture, button.glow = button:CreateTexture(nil, "ARTWORK"), button:CreateTexture(nil, "HIGHLIGHT")
  button.tint = spec.tint or WHITE
  button.picture:SetAllPoints(button)
  button.glow:SetAllPoints(button)
  button.glow:SetBlendMode("ADD")

  if spec.glyph then
    button.glyph, button.flash = letter(button, "ARTWORK", "title"), letter(button, "HIGHLIGHT", "text")
  end

  button:SetWidth(size)
  button:SetHeight(size)
  button:RegisterForClicks("LeftButtonUp")
  button:SetScript("OnClick", Kit.click)

  function button:SetDisabledState(disabled)
    self.disabledState = disabled and true or false
    paint(self)
  end

  function button:kitRefresh()
    local own = self.spec
    local path, coords = Lib.icon(Kit.evaluate(self, own.icon)), Kit.evaluate(self, own.coords)

    if path ~= self.path or coords ~= self.coords then
      self.path, self.coords = path, coords
      show(self, self.picture)
      show(self, self.glow)
    end

    if self.glyph then
      local text = Kit.evaluate(self, own.glyph)

      self.glyph:SetText(text)
      self.flash:SetText(text)
    end

    self.lit = own.lit == nil or Kit.evaluate(self, own.lit) == true
    paint(self)
  end

  return button
end

Kit.addKind("picture", build)
