local Kit = EbonAPI.Kit
local Bricks = EbonAPI.Bricks
local Palette = EbonAPI.Palette
local S = EbonAPI.Skins.value

local pairs, ipairs, type, unpack, min = pairs, ipairs, type, unpack, math.min

local instances = setmetatable({}, { __mode = "k" })

local function tint(texture, value)
  if type(value) == "number" then
    local r, g, b = Palette.unpackColor(value)

    texture:SetVertexColor(r, g, b, 1)
    return
  end

  Palette.paint(texture, "SetVertexColor", value)
end

local function wash(tone, share)
  local r, g, b = unpack(Palette.THEME[tone])

  return Palette.packColor(unpack(Palette.blend({ r, g, b, S("tabRow.tone." .. share) }, Palette.THEME.card)))
end

local tabs = Kit.tabs
local state = tabs.state

local function paintCell(self, cell)
  local mode, tone = state(self, cell), cell.tone
  local edge, text
  local fill = tone and wash(tone, "rest")

  if mode == "selected" then
    edge, text, fill = tone or S("tabRow.frame.mark"), "text", tone and wash(tone, "mark") or "card"
  elseif mode == "hover" then
    edge, text = tone or "buttonBorder", "text"
  elseif mode == "disabled" then
    edge, text = S("tabRow.frame.rest"), "buttonDisabledText"
  else
    edge, text = tone and wash(tone, "edge") or S("tabRow.frame.rest"), "heading"
  end

  tint(cell.top, edge)
  tint(cell.left, edge)
  tint(cell.right, edge)
  Palette.paint(cell.label, "SetTextColor", text)

  if fill then
    tint(cell.fill, fill)
    cell.fill:Show()
  else
    cell.fill:Hide()
  end

  cell:ClearAllPoints()
  cell:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", cell.x, mode == "selected" and -S("tabRow.mark.drop") or 0)
end

local function paintAll(self)
  Palette.paint(self.rule, "SetVertexColor", "borderDim")

  for index = 1, self.used do
    paintCell(self, self.cells[index])
  end
end

local function widest(widths, count, room)
  local cap, left, free = room / count, count, room
  local settled = {}
  local changed = true

  while changed do
    changed = false

    for index = 1, count do
      if not settled[index] and widths[index] <= cap then
        settled[index] = true
        left, free, changed = left - 1, free - widths[index], true
      end
    end

    if left == 0 then
      return nil
    end

    cap = free / left
  end

  return cap
end

local function place(self)
  local height = S("tabRow.height")
  local gap = S("tabRow.gap")
  local pad = S("tabRow.pad")
  local line = S("tabRow.edge")
  local x = S("tabRow.first.inset")

  if self:GetNumPoints() == 0 then
    self:SetWidth(self:GetParent():GetWidth())
  end

  self:SetHeight(height)
  self.rule:SetHeight(line)

  local widths, room = {}, self:GetWidth() - x - (self.used - 1) * gap

  for index = 1, self.used do
    local label = self.cells[index].label

    Bricks.font(label, "button")
    label:SetWidth(0)
    widths[index] = label:GetStringWidth() + 2 * pad
  end

  local cap = self.used > 0 and room > self.used * 2 * pad and widest(widths, self.used, room) or nil

  for index = 1, self.used do
    local cell = self.cells[index]
    local width = cap and min(widths[index], cap) or widths[index]

    cell.clipped = width < widths[index]

    if cell.clipped then
      cell.label:SetWidth(width - 2 * pad)
    end

    cell.x = x
    cell:SetWidth(width)
    cell:SetHeight(height)
    cell.top:SetHeight(line)
    cell.left:SetWidth(line)
    cell.right:SetWidth(line)
    x = x + width + gap
  end

  if self.used > 0 and self:GetNumPoints() < 2 and self:GetWidth() == 0 then
    self:SetWidth(x - gap)
  end

  local catcher = self.catcher

  if catcher then
    catcher:ClearAllPoints()
    catcher:SetPoint("TOPLEFT", self, "TOPLEFT", self.used > 0 and x - gap or 0, 0)
    catcher:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, 0)
  end
end

local function newCell(self, core)
  local cell = CreateFrame(self.passive and "Frame" or "Button", nil, self)
  local solid = Bricks.media("solid")

  cell.fill = cell:CreateTexture(nil, "BACKGROUND")
  cell.fill:SetTexture(solid)
  cell.fill:SetAllPoints(cell)
  cell.fill:Hide()
  cell.top = cell:CreateTexture(nil, "BORDER")
  cell.top:SetTexture(solid)
  cell.top:SetPoint("TOPLEFT", cell, "TOPLEFT", 0, 0)
  cell.top:SetPoint("TOPRIGHT", cell, "TOPRIGHT", 0, 0)
  cell.left = cell:CreateTexture(nil, "BORDER")
  cell.left:SetTexture(solid)
  cell.left:SetPoint("TOPLEFT", cell, "TOPLEFT", 0, 0)
  cell.left:SetPoint("BOTTOMLEFT", cell, "BOTTOMLEFT", 0, 0)
  cell.right = cell:CreateTexture(nil, "BORDER")
  cell.right:SetTexture(solid)
  cell.right:SetPoint("TOPRIGHT", cell, "TOPRIGHT", 0, 0)
  cell.right:SetPoint("BOTTOMRIGHT", cell, "BOTTOMRIGHT", 0, 0)
  cell.label = cell:CreateFontString(nil, "OVERLAY")
  Bricks.font(cell.label, "button")
  cell.label:SetPoint("CENTER", cell, "CENTER", 0, 0)
  cell.label:SetWordWrap(false)

  core.bind(cell)

  return cell
end

local function newTabRow(owner, parent, spec)
  local self = CreateFrame("Frame", nil, parent)

  self.spec = spec or {}
  instances[self] = true

  local core = tabs.install(self, self.spec, {
    gap = "tabRow.gap",
    guardEnter = true,
    leave = function()
      Bricks.hideTip()
    end,
    enter = function(cell)
      local tip = cell.tip or cell.label:GetText()

      if cell.clipped or cell.tip and cell.tip ~= cell.label:GetText() then
        Bricks.tip(cell, tip)
      end
    end,
    paintCell = paintCell,
    paintAll = paintAll,
    bounds = function(index, used, cell, gap)
      return 0, 0, index == 1 and -cell.x or 0, index < used and gap or 0
    end,
  })

  if self.passive then
    self.catcher = CreateFrame("Frame", nil, self)
    self.catcher:EnableMouse(true)
  end

  self.rule = self:CreateTexture(nil, "ARTWORK")
  self.rule:SetTexture(Bricks.media("solid"))
  self.rule:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", 0, 0)
  self.rule:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, 0)

  function self:SetTabs(list)
    local cells = self.cells

    list = list or {}

    if self.hotCell then
      core.setHot(nil)
    end

    self.used = #list

    for index, entry in ipairs(list) do
      local cell = cells[index]

      if not cell then
        cell = newCell(self, core)
        cells[index] = cell
      end

      cell.id = entry.id
      cell.tip = entry.tip
      cell.tone = entry.tone
      cell.disabled = entry.disabled and true or false
      cell.label:SetText(entry.text or "")
      cell:Show()
    end

    for index = #list + 1, #cells do
      cells[index]:Hide()
      cells[index].id = nil
    end

    place(self)
    paintAll(self)

    return self
  end

  function self:SetDisabled(disabled)
    self.allDisabled = disabled and true or false

    if self.allDisabled and self.hotCell then
      core.setHot(nil)
    end

    paintAll(self)

    return self
  end

  function self:kitRefresh()
    place(self)
    paintAll(self)
  end

  place(self)
  paintAll(self)

  return self
end

Kit.addKind("tabRow", newTabRow)

if type(hooksecurefunc) == "function" then
  hooksecurefunc(EbonAPI.Bricks, "apply", function()
    for element in pairs(instances) do
      place(element)
      paintAll(element)
    end
  end)
end
