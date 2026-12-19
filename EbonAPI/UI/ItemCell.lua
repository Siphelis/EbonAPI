local Kit = EbonAPI.Kit
local Bricks = EbonAPI.Bricks
local Palette = EbonAPI.Palette
local S = EbonAPI.Skins.value

local type, pairs, ipairs = type, pairs, ipairs

local instances = setmetatable({}, { __mode = "k" })

local function edge()
  return { edgeFile = Bricks.media("solid"), edgeSize = S("itemCell.border.size") }
end

local function paintBorders(self)
  Palette.paint(self, "SetBackdropBorderColor", self.hovered and "heading" or "borderDim")
  Palette.paint(self.well, "SetBackdropBorderColor", "borderDim")
end

local function shade(self)
  local icon = self.icon

  if self.dimmed then
    Palette.paint(icon, "SetVertexColor", S("itemCell.dimmed.color"))
  else
    Palette.unpaint(icon, "SetVertexColor")
    icon:SetVertexColor(1, 1, 1)
  end
end

local function nameColor(self)
  local color = self.nameColor

  if color then
    self.name:SetTextColor(color[1] or 1, color[2] or 1, color[3] or 1)
  else
    Palette.paint(self.name, "SetTextColor", "heading")
  end
end

local function newCost(self)
  local cost = {}

  cost.edge = self.texts:CreateTexture(nil, "BORDER")
  cost.edge:SetTexture(Bricks.media("solid"))
  Palette.paint(cost.edge, "SetVertexColor", "borderDim")
  cost.icon = self.texts:CreateTexture(nil, "ARTWORK")
  cost.count = Bricks.text(self.texts, "normal", "text")
  cost.hit = CreateFrame("Button", nil, self.texts)
  cost.hit:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  cost.hit:RegisterForDrag("LeftButton")
  cost.hit:SetScript("OnClick", function(_, mouse)
    if self.callbacks.onClick then self.callbacks.onClick(self, mouse) end
  end)
  cost.hit:SetScript("OnDragStart", function()
    if self.callbacks.onDrag then self.callbacks.onDrag(self) end
  end)
  cost.hit:SetScript("OnEnter", function(hit)
    self.hovered = true
    paintBorders(self)

    if self.callbacks.onCostEnter then self.callbacks.onCostEnter(self, hit, hit.info) end
  end)
  cost.hit:SetScript("OnLeave", function(hit)
    self.hovered = false
    paintBorders(self)

    if self.callbacks.onCostLeave then self.callbacks.onCostLeave(self, hit, hit.info) end
  end)

  return cost
end

local function placeCosts(self)
  local size = S("itemCell.cost.size")
  local gap = S("itemCell.cost.gap")
  local coin = S("itemCell.cost.coin")
  local edgeLine = S("itemCell.border.size")
  local list = self.costList
  local right = 0

  for index = #list, 1, -1 do
    local cost = self.costs[index] or newCost(self)

    local plain = list[index].plain
    local width = plain and coin or size
    local line = plain and 0 or edgeLine

    self.costs[index] = cost
    cost.icon:SetTexture(list[index].texture)
    cost.count:SetText(list[index].amount)
    cost.edge:ClearAllPoints()
    cost.edge:SetPoint("BOTTOMRIGHT", self.texts, "BOTTOMRIGHT", -right, (size - width) / 2)
    cost.edge:SetWidth(width)
    cost.edge:SetHeight(width)
    Palette.alpha(cost.edge, plain and 0 or 1)
    cost.icon:ClearAllPoints()
    cost.icon:SetPoint("TOPLEFT", cost.edge, "TOPLEFT", line, -line)
    cost.icon:SetPoint("BOTTOMRIGHT", cost.edge, "BOTTOMRIGHT", -line, line)

    if plain then
      cost.icon:SetTexCoord(0, 1, 0, 1)
    else
      Kit.trim(cost.icon)
    end

    cost.count:ClearAllPoints()
    cost.count:SetPoint("RIGHT", cost.edge, "LEFT", -gap, 0)

    local room = width + gap + cost.count:GetStringWidth()

    cost.hit.info = list[index]
    cost.hit:EnableMouse(not plain and self.callbacks.onCostEnter ~= nil)
    cost.hit:ClearAllPoints()
    cost.hit:SetPoint("BOTTOMRIGHT", self.texts, "BOTTOMRIGHT", -right, 0)
    cost.hit:SetWidth(room)
    cost.hit:SetHeight(size)
    right = right + room + S("itemCell.cost.spacing")
  end

  for index, cost in ipairs(self.costs) do
    local shown = index <= #list

    for _, part in pairs(cost) do
      if shown then
        part:Show()
      else
        part:Hide()
      end
    end
  end

end

local function layout(self)
  local pad = S("itemCell.pad")
  local size = S("itemCell.icon.size")
  local line = S("itemCell.border.size")
  local nameHeight = S("fonts.normal.size")

  self:SetHeight(S("itemCell.height"))
  self:SetBackdrop(edge())

  self.fill:ClearAllPoints()
  self.fill:SetPoint("TOPLEFT", self, "TOPLEFT", line, -line)
  self.fill:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -line, line)
  Palette.alpha(self.fill, S("itemCell.fill.alpha"))

  self.well:ClearAllPoints()
  self.well:SetPoint("LEFT", self, "LEFT", pad, 0)
  self.well:SetWidth(size)
  self.well:SetHeight(size)
  self.well:SetBackdrop({ bgFile = Bricks.media("solid"), edgeFile = Bricks.media("solid"), edgeSize = S("itemCell.border.size") })
  self.well:SetBackdropColor(0, 0, 0, 1)

  self.icon:ClearAllPoints()
  self.icon:SetPoint("TOPLEFT", self.well, "TOPLEFT", line, -line)
  self.icon:SetPoint("BOTTOMRIGHT", self.well, "BOTTOMRIGHT", -line, line)
  Kit.trim(self.icon)

  self.countText:ClearAllPoints()
  self.countText:SetPoint("BOTTOMRIGHT", self.well, "BOTTOMRIGHT", -S("itemCell.count.inset"), S("itemCell.count.inset"))
  self.stockText:ClearAllPoints()
  self.stockText:SetPoint("TOPLEFT", self.well, "TOPLEFT", S("itemCell.stock.inset"), -S("itemCell.stock.inset"))

  self.texts:ClearAllPoints()
  self.texts:SetPoint("LEFT", self.well, "RIGHT", S("itemCell.icon.gap"), 0)
  self.texts:SetPoint("RIGHT", self, "RIGHT", -pad, 0)
  self.texts:SetHeight(size)

  self.name:ClearAllPoints()
  self.name:SetPoint("TOPLEFT", self.texts, "TOPLEFT", 0, 0)
  self.name:SetPoint("TOPRIGHT", self.texts, "TOPRIGHT", 0, 0)
  self.name:SetHeight(nameHeight)
  placeCosts(self)
  paintBorders(self)
end

local function newItemCell(owner, parent, spec)
  local cell = CreateFrame("Button", nil, parent)

  cell:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  cell:RegisterForDrag("LeftButton")

  cell.fill = cell:CreateTexture(nil, "BACKGROUND")
  cell.fill:SetTexture(Bricks.media("solid"))
  Palette.paint(cell.fill, "SetVertexColor", "card")

  cell.well = CreateFrame("Frame", nil, cell)
  cell.icon = cell.well:CreateTexture(nil, "ARTWORK")

  cell.countText = Bricks.text(cell.well, "small", "text")
  cell.stockText = Bricks.text(cell.well, "small", "text")
  cell.countText:SetDrawLayer("OVERLAY", 2)
  cell.stockText:SetDrawLayer("OVERLAY", 2)
  cell.countText:Hide()
  cell.stockText:Hide()

  cell.texts = CreateFrame("Frame", nil, cell)

  cell.name = cell.texts:CreateFontString(nil, "OVERLAY")
  Bricks.font(cell.name, "normal")
  cell.name:SetJustifyH("LEFT")
  cell.name:SetWordWrap(false)

  cell.costs, cell.costList, cell.callbacks = {}, {}, spec

  cell.icon:Hide()

  instances[cell] = true

  cell:SetScript("OnClick", function(self, mouse)
    if spec.onClick then spec.onClick(self, mouse) end
  end)
  cell:SetScript("OnDragStart", function(self)
    if spec.onDrag then spec.onDrag(self) end
  end)
  cell:SetScript("OnEnter", function(self)
    self.hovered = true
    paintBorders(self)

    if spec.onEnter then spec.onEnter(self) end
  end)
  cell:SetScript("OnLeave", function(self)
    self.hovered = false
    paintBorders(self)

    if spec.onLeave then spec.onLeave(self) end
  end)

  function cell:SetItem(info)
    info = info or {}

    self.nameColor = info.color
    self.dimmed = info.dimmed and true or false

    if info.texture then
      self.icon:SetTexture(info.texture)
      self.icon:Show()
    else
      self.icon:Hide()
    end

    self.name:SetText(info.name or "")
    self.costList = info.costs or {}
    placeCosts(self)

    if type(info.count) == "number" and info.count > 1 then
      self.countText:SetText(info.count)
      self.countText:Show()
    else
      self.countText:Hide()
    end

    if info.stock ~= nil then
      self.stockText:SetText(info.stock)
      self.stockText:Show()
    else
      self.stockText:Hide()
    end

    nameColor(self)
    shade(self)

    return self
  end

  function cell:Clear()
    return self:SetItem(nil)
  end

  function cell:kitRefresh()
    Bricks.font(self.name, "normal")
    layout(self)
    shade(self)
    nameColor(self)
  end

  layout(cell)
  nameColor(cell)

  return cell
end

Kit.addKind("itemCell", newItemCell)

if type(hooksecurefunc) == "function" then
  hooksecurefunc(EbonAPI.Bricks, "apply", function()
    for cell in pairs(instances) do
      Bricks.font(cell.name, "normal")
      Bricks.font(cell.countText, "small")
      Bricks.font(cell.stockText, "small")

      for _, cost in ipairs(cell.costs) do
        Bricks.font(cost.count, "normal")
      end

      layout(cell)
      shade(cell)
      nameColor(cell)
    end
  end)
end
