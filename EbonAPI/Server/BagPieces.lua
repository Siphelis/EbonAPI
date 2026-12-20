local EbonAPI = EbonAPI

local BagPieces = {}
EbonAPI.BagPieces = BagPieces

local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local guard = EbonAPI.BagSort.Guard

local DISC, GAP = 30, 6
local PITCH = DISC + GAP
local LEAST = 8
local VEILED, GLOW = 0.45, 0.55
local FACE, RIM, RING = 56, 64, 72
local SHIFT = 2.5 * RING / 61
local SCRIPTS = { "OnEnter", "OnLeave", "OnShow", "OnClick", "OnDragStart", "OnReceiveDrag", "OnEvent" }

BagPieces.PITCH, BagPieces.VEILED = PITCH, VEILED

local atBank, bridged = false, false
local faces = 0

EbonAPI.Bus.onCore("BANKFRAME_OPENED", function() atBank = true end)
EbonAPI.Bus.onCore("BANKFRAME_CLOSED", function() atBank = false end)

local function client()
  local dragon = rawget(_G, "DragonUI")
  local pieces = type(dragon) == "table" and rawget(dragon, "BagsterModule")
  if type(pieces) ~= "table" or type(pieces.Bag) ~= "table" or type(pieces.Frame) ~= "table" then return nil end
  return pieces
end

local function bridgeBank(pieces)
  if bridged then return end
  bridged = true
  local events = pieces:GetModule("InventoryEvents")
  local native = events and events.AtBank
  if type(native) ~= "function" then return end
  events.AtBank = function(self) return atBank or native(self) end
end

function BagPieces.Available()
  return client() ~= nil
end

local function dress(self, icon, count, lit, alpha, r, g, b)
  SetItemButtonTexture(self, icon)
  SetItemButtonTextureVertexColor(self, r or 1, g or 1, b or 1)
  self.count:SetText(count or "")
  if count then self.count:Show() else self.count:Hide() end
  if lit then self.checkedTex:Show() else self.checkedTex:Hide() end
  self.rest = alpha or 1
  self:SetAlpha(self.rest)
end

local function press(self, down)
  local edge = down and 0.14 or 0.08
  self.icon:SetTexCoord(edge, 1 - edge, edge, 1 - edge)
end

function BagPieces.Medal(parent)
  local pieces = client()
  if not pieces then return nil end
  local medal = pieces.Bag:New()
  for i = 1, #SCRIPTS do medal:SetScript(SCRIPTS[i], nil) end
  medal:SetParent(parent)
  medal.icon, medal.count = _G[medal:GetName() .. "IconTexture"], _G[medal:GetName() .. "Count"]
  medal.Dress, medal.Press = dress, press
  return medal
end

function BagPieces.Portrait(parent)
  local pieces = client()
  if not pieces then return nil end
  faces = faces + 1
  local name = "EbonAPI_BagPortrait" .. faces
  local host = CreateFrame("Frame", name, parent)
  host:SetWidth(FACE)
  host:SetHeight(FACE)
  host:CreateTexture(name .. "Icon", "BACKGROUND")
  local button = CreateFrame("Button", name .. "IconButton", host)
  if not (guard(pieces.SetupIconButton, button, host) and guard(pieces.BagsterSkinFrame, host)) then
    host:Hide()
    return nil
  end
  for _, part in pairs(host._BagSkin_NineSlice) do part:Hide() end
  local ring = button:CreateTexture(nil, "OVERLAY")
  ring:SetTexture(pieces.CT.bagslot)
  ring:SetTexCoord(295 / 512, 356 / 512, 1 / 128, 62 / 128)
  ring:SetWidth(RING)
  ring:SetHeight(RING)
  ring:SetPoint("CENTER", button, "CENTER", SHIFT, -SHIFT)
  button:Hide()
  button:Show()

  function host:SetSpot(corner, x, y, size)
    local scale = size / RIM
    self:SetScale(scale)
    self:ClearAllPoints()
    self:SetPoint("CENTER", self:GetParent(), corner, x / scale + 3, y / scale - 6)
  end

  return host
end

local Column = {}

local function shine(medal)
  local light = medal:GetParent().light
  medal.checkedTex:SetAlpha(light and 1 or GLOW)
  if not light then return end
  if light(medal.bagId) then medal.checkedTex:Show() else medal.checkedTex:Hide() end
end

local function updateToggle(self)
  client().Bag.UpdateToggle(self)
  self.rest = self:IsShowing() and 1 or VEILED
  shine(self)
end

function Column:IsShowingBag(bag)
  return not self.spec.hidden(bag)
end

function Column:ToggleBagFilter(bag)
  self.spec.onToggle(bag)
  for i = 1, #self.medals do
    local medal = self.medals[i]
    if GameTooltip:IsOwned(medal) then
      if self.spec.dress then EbonAPI.Tip.refresh(medal) else medal:OnEnter() end
    end
  end
end

function Column:Refresh()
  for i = 1, #self.medals do
    local medal = self.medals[i]
    if self.spec.dress then
      self.spec.dress(medal, medal.bagId)
      shine(medal)
    else
      medal:Update()
    end
  end
end

function Column:SetLight(light)
  self.light = light
  self:Refresh()
end

function Column:Take(id)
  local spec, medal = self.spec, nil
  if spec.dress then
    medal = table.remove(self.spare)
    if not medal then
      medal = BagPieces.Medal(self)
      spec.wire(medal)
    end
    medal.bagId = id
  else
    medal = client().Bag:Get()
    medal.bagId, medal.UpdateToggle = id, updateToggle
    medal:Set(self, id)
  end
  medal:Show()
  return medal
end

function Column:Drop(medal)
  if self.spec.dress then
    medal:Hide()
    self.spare[#self.spare + 1] = medal
  else
    medal.checkedTex:SetAlpha(GLOW)
    medal:Release()
    medal.bagId, medal.UpdateToggle, medal.rest = nil, nil, nil
  end
end

function Column:Fill(ids)
  local medals = self.medals
  local same = #ids == #medals
  for i = 1, #ids do same = same and medals[i].bagId == ids[i] end
  if not same then
    for i = #medals, 1, -1 do
      self:Drop(medals[i])
      medals[i], self.bagButtons[i] = nil, nil
    end
    for i = 1, #ids do
      medals[i], self.bagButtons[i] = self:Take(ids[i]), self:Fader(i)
    end
  end
  self:Refresh()
end

function Column:Fader(index)
  local fader = self.faders[index]
  if not fader then
    local medals = self.medals
    fader = { SetAlpha = function(_, alpha) medals[index]:SetAlpha(alpha * (medals[index].rest or 1)) end }
    self.faders[index] = fader
  end
  return fader
end

function Column:Span(height)
  local tall = max(LEAST, floor((height + GAP) / PITCH))
  return ceil(#self.medals / tall) * PITCH, tall
end

function Column:Place(height)
  local count = #self.medals
  local wide, tall = self:Span(height)
  for i = 1, count do
    local medal = self.medals[i]
    medal:ClearAllPoints()
    medal:SetPoint("TOPRIGHT", self, "TOPRIGHT", -floor((i - 1) / tall) * PITCH - GAP / 2, -((i - 1) % tall) * PITCH - GAP / 2)
  end
  local high = min(count, tall) * PITCH
  self:SetWidth(max(1, wide))
  self:SetHeight(max(1, high))
  return wide, high
end

function Column:Closing()
  return self._bagsClosing == true
end

function Column:Slide(open)
  self._bagsClosing = not open or nil
  if EbonAPI.Parameters.animating() and self:IsVisible() and #self.medals > 0 and guard(client().Frame.AnimateBags, self, open) then return end
  if not open then self:UpdateBagFrame() end
end

function Column:UpdateBagFrame()
  self:Hide()
  self.spec.onClosed()
end

local function settle(self)
  if self._bagAnimDriver then self._bagAnimDriver:SetScript("OnUpdate", nil) end
  self._bagsClosing = nil
  for i = 1, #self.bagButtons do self.bagButtons[i]:SetAlpha(1) end
end

function BagPieces.Column(parent, spec)
  local pieces = client()
  if not pieces then return nil end
  bridgeBank(pieces)
  local column = CreateFrame("Frame", nil, parent)
  for name, method in pairs(Column) do column[name] = method end
  column.spec, column.medals, column.spare, column.faders, column.bagButtons = spec, {}, {}, {}, {}
  column.itemFrame = { HighlightBag = function(_, bag) spec.onHover(bag) end }
  column:SetWidth(PITCH)
  column:SetHeight(PITCH)
  column:SetScript("OnHide", settle)
  column:Hide()
  return column
end
