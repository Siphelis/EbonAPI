local EbonAPI = EbonAPI
local Kit = EbonAPI.Kit
local Bricks = EbonAPI.Bricks
local Lib = EbonAPI.Lib

local GetCursorPosition = GetCursorPosition
local sin, cos, rad, deg, atan2, sqrt = math.sin, math.cos, math.rad, math.deg, math.atan2, math.sqrt
local abs, min, max, floor = math.abs, math.min, math.max, math.floor
local type, error, unpack = type, error, unpack

local STROKE = "Interface\\AddOns\\EbonAPI\\Media\\BuildMark\\Barre"
local STROKE_WIDTH, STROKE_LENGTH = 0.25, 0.75
local GROUND, SIZE = 176, 158
local FROM, SPAN = 225, 270
local INNER, SHORT, LONG = 58, 67, 72
local MARK_FROM, MARK_TO, MARK_WIDTH = 71, 78, 3
local CROWN, THIN, WIDE = 190, 2.4, 8
local DISC, REACH, EDGE = 90, 50, 84
local TITLE, SHADE, OFF = 34, 0.55, 0.45
local WHOLE = { 0, 1, 0, 1 }

local function stroke(self, texture, index, from, to, width)
  local unit = self.unit
  local angle = rad(FROM - (index - 1) * SPAN / max(1, self.count - 1))
  local c, s = cos(angle), sin(angle)
  local length, middle = (to - from) * unit, (from + to) / 2 * unit
  local half = (max(abs(c), abs(s)) * length + min(abs(c), abs(s)) * width * unit) / 2 + 1
  local across, along = STROKE_WIDTH / (width * unit), STROKE_LENGTH / length

  local function corner(x, y)
    return 0.5 + (x * s - y * c) * half * across, 0.5 - (x * c + y * s) * half * along
  end

  local ulx, uly = corner(-1, 1)
  local llx, lly = corner(-1, -1)
  local urx, ury = corner(1, 1)
  local lrx, lry = corner(1, -1)

  texture:SetWidth(2 * half)
  texture:SetHeight(2 * half)
  texture:SetPoint("CENTER", self, "CENTER", c * middle, s * middle)
  texture:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
end

local function newStroke(self, layer)
  local texture = self:CreateTexture(nil, layer)

  texture:SetTexture(STROKE)

  return texture
end

local function aim(self)
  local scale = self:GetEffectiveScale()
  local x, y = GetCursorPosition()
  local left, top = self:GetCenter()

  x, y = (x / scale - left) / self.unit, (y / scale - top) / self.unit

  local turn = (FROM - deg(atan2(y, x))) % 360

  if turn > (SPAN + 360) / 2 then turn = 0 end

  return floor(min(turn, SPAN) / SPAN * (self.count - 1) + 1.5), sqrt(x * x + y * y)
end

local function point(self, index)
  if index ~= self.at then
    self.at = index
    EbonAPI.Tip.refresh(self)
  end
end

local function pick(self, index)
  if index ~= self.picked then
    self.picked = index
    Lib.safeCall(self.spec.onPick, index, self)
  end
end

local function follow(self)
  local index, reach = aim(self)

  point(self, (self.held or reach >= REACH and reach <= EDGE) and index or nil)

  if self.held then
    pick(self, index)
  end
end

local function rest(self)
  self.held, self.picked = nil, nil
end

local function build(_, parent, spec)
  local dial = CreateFrame("Button", nil, parent)
  local size = spec.size or SIZE

  dial.unit, dial.count, dial.strokes = size / GROUND, 0, {}
  dial:SetWidth(size)
  dial:SetHeight(size)

  dial.disc = dial:CreateTexture(nil, "BORDER")
  dial.disc:SetWidth(DISC * dial.unit)
  dial.disc:SetHeight(DISC * dial.unit)
  dial.disc:SetPoint("CENTER", dial, "CENTER", 0, 0)

  if spec.title then dial.disc:SetVertexColor(SHADE, SHADE, SHADE) end

  dial.ring = dial:CreateTexture(nil, "ARTWORK")
  Bricks.gameRing(dial.ring, dial.disc, DISC * dial.unit)

  dial.mark = newStroke(dial, "OVERLAY")
  dial.title = Bricks.text(dial, "large", "text")
  dial.title:SetFont(dial.title:GetFont(), TITLE * size / SIZE, "OUTLINE")
  dial.caption = Bricks.text(dial, "normal", "text")
  dial.caption:SetPoint("TOP", dial.title, "BOTTOM", 0, 0)

  dial:SetScript("OnEnter", function(self) self:SetScript("OnUpdate", follow) end)
  dial:SetScript("OnLeave", function(self)
    if not self.held then self:SetScript("OnUpdate", nil) end

    point(self, nil)
  end)
  dial:SetScript("OnMouseDown", function(self, mouse)
    local index, reach = aim(self)

    if mouse ~= "LeftButton" or not self.spec.onPick or reach < REACH then return end

    self.held = true
    pick(self, index)
  end)
  dial:SetScript("OnMouseUp", function(self)
    rest(self)

    if not self:IsMouseOver() then self:SetScript("OnUpdate", nil) end
  end)
  dial:SetScript("OnHide", function(self)
    rest(self)
    self:SetScript("OnUpdate", nil)
  end)

  if spec.onWheel then
    dial:EnableMouseWheel(true)
    dial:SetScript("OnMouseWheel", function(self, delta) Lib.safeCall(self.spec.onWheel, delta, self) end)
  end

  function dial:SetDisabledState(disabled)
    self:EnableMouse(not disabled)
    self:EnableMouseWheel(not disabled and self.spec.onWheel ~= nil)
    self:SetAlpha(disabled and OFF or 1)
  end

  function dial:SetMark(index)
    if index then
      stroke(self, self.mark, index, MARK_FROM, MARK_TO, MARK_WIDTH)
      self.mark:Show()
    else
      self.mark:Hide()
    end
  end

  function dial:kitRefresh()
    local own = self.spec
    local count = Kit.evaluate(self, own.count) or 0
    local icon, coords = Kit.evaluate(self, own.icon), Kit.evaluate(self, own.coords)
    local title, caption = Kit.evaluate(self, own.title), Kit.evaluate(self, own.caption)
    local moved = count ~= self.count
    local width = min(WIDE, max(THIN, CROWN / max(1, count)))

    self.count = count

    for index = 1, max(count, #self.strokes) do
      local texture = self.strokes[index]

      if index > count then
        texture:Hide()
      else
        local r, g, b, long = own.tick(self, index)

        if not texture then
          texture = newStroke(self, "ARTWORK")
          self.strokes[index] = texture
        end

        if moved or texture.long ~= long then
          texture.long = long
          stroke(self, texture, index, INNER, long and LONG or SHORT, width)
        end

        texture:SetVertexColor(r, g, b)
        texture:Show()
      end
    end

    if icon ~= self.icon or coords ~= self.coords then
      self.icon, self.coords = icon, coords

      if coords then
        self.disc:SetTexture(Lib.icon(icon))
      elseif icon then
        SetPortraitToTexture(self.disc, Lib.icon(icon))
      else
        self.disc:SetTexture(nil)
      end

      self.disc:SetTexCoord(unpack(coords or WHOLE))
    end

    self.title:SetText(title or "")
    self.title:SetPoint("CENTER", self, "CENTER", 0, caption and 7 * self.unit or 0)
    self.caption:SetText(caption or "")
    self:SetMark(Kit.evaluate(self, own.mark))
  end

  return dial
end

Kit.addKind("dial", build, function(owner, spec, level)
  if type(spec.tick) ~= "function" then
    error("EbonAPI: " .. owner .. ": dial expects tick, a function that returns the color of a tick", level + 1)
  end
end)
