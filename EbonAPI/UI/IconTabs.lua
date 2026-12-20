local Kit = EbonAPI.Kit
local Bricks = EbonAPI.Bricks
local Palette = EbonAPI.Palette
local S = EbonAPI.Skins.value

local pairs, ipairs, type, tonumber = pairs, ipairs, type, tonumber
local floor = math.floor

local TIP = Bricks.tipOf(function(cell) return cell.tip ~= "" and cell.tip or nil end)

local instances = setmetatable({}, { __mode = "k" })

local tabs = {}

Kit.tabs = tabs

function tabs.state(self, cell)
  if cell.disabled or self.allDisabled then
    return "disabled"
  end

  if self.selectedId ~= nil and cell.id == self.selectedId then
    return "selected"
  end

  if self.hotCell == cell then
    return "hover"
  end

  return "rest"
end

function tabs.install(self, spec, def)
  local core = {}

  self.passive = spec.passive and true or false
  self.cells = {}
  self.used = 0
  self.wasDown = false
  self:EnableMouse(false)

  function core.setHot(cell)
    local old = self.hotCell

    if old == cell then
      return
    end

    self.hotCell = cell

    if old then
      def.paintCell(self, old)

      if def.leave then
        def.leave()
      end
    end

    if cell then
      def.paintCell(self, cell)

      if def.enter then
        def.enter(cell)
      end
    end

    local onHot = self.spec.onHot

    if onHot then
      onHot(self, cell and cell.id or nil)
    end
  end

  local function choose(cell)
    if cell.disabled or self.allDisabled then
      return
    end

    self:Select(cell.id)

    local onSelect = self.spec.onSelect

    if onSelect then
      onSelect(self, cell.id)
    end
  end

  local function poll()
    local over
    local focus = GetMouseFocus()

    if focus == WorldFrame or not (focus and focus.IsMouseEnabled and focus:IsMouseEnabled()) then
      local gap = S(def.gap)

      for index = 1, self.used do
        local cell = self.cells[index]

        if MouseIsOver(cell, def.bounds(index, self.used, cell, gap)) then
          over = cell
          break
        end
      end
    end

    local previous = self.hotCell
    local down = IsMouseButtonDown("LeftButton") and true or false

    if over ~= previous then
      core.setHot(over)
    end

    if down and not self.wasDown and over and over == previous then
      choose(over)
    end

    self.wasDown = down
  end

  function core.bind(cell)
    if self.passive then
      cell:EnableMouse(false)
      return
    end

    cell:RegisterForClicks("LeftButtonUp")
    cell:SetScript("OnEnter", function(button)
      if not def.guardEnter or (not button.disabled and not self.allDisabled) then
        core.setHot(button)
      end
    end)
    cell:SetScript("OnLeave", function(button)
      if self.hotCell == button then
        core.setHot(nil)
      end
    end)
    cell:SetScript("OnClick", function(button, mouse)
      if mouse == "LeftButton" then
        choose(button)
      end
    end)
  end

  function self:Select(id)
    self.selectedId = id
    def.paintAll(self)

    return self
  end

  function self:Selected()
    return self.selectedId
  end

  function self:Hot()
    local cell = self.hotCell

    return cell and cell.id or nil
  end

  self:SetScript("OnHide", function()
    if self.hotCell then
      core.setHot(nil)
    end
  end)

  if self.passive then
    self:SetScript("OnShow", function()
      self.wasDown = IsMouseButtonDown("LeftButton") and true or false
    end)
    self:SetScript("OnUpdate", poll)
  end

  return core
end

local state = tabs.state

local function paintCell(self, cell)
  local mode = state(self, cell)
  local glow = cell.glow

  if mode == "disabled" then
    local tint = tonumber(S("iconTabs.disabled.tint")) or 1

    cell.icon:SetDesaturated(true)
    cell.icon:SetVertexColor(tint, tint, tint)
    glow:Hide()
    return
  end

  cell.icon:SetDesaturated(false)
  cell.icon:SetVertexColor(1, 1, 1)

  if mode == "rest" then
    glow:Hide()
    return
  end

  glow:SetTexture(S("iconTabs.mark." .. mode .. ".texture"))
  glow:SetBlendMode(S("iconTabs.mark.blend"))
  Palette.paint(glow, "SetVertexColor", S("iconTabs.mark." .. mode .. ".color"))
  Palette.alpha(glow, tonumber(S(mode == "selected" and "nav.tab.glow.selected" or "nav.tab.glow.hover")) or 1)
  glow:Show()
end

local function paintAll(self)
  for _, cell in ipairs(self.cells) do
    paintCell(self, cell)
  end
end

local function key(self, name)
  return self.prefix .. name
end

local function place(self)
  local size = S(key(self, "cell.size"))
  local gap = S(key(self, "cell.gap"))
  local icon = S(key(self, "icon.size"))
  local count = self.used
  local room = self.room

  if room and count > 0 and count * size + (count - 1) * gap > room then
    local fit = (room - (count - 1) * gap) / count

    icon = floor(icon * fit / size)
    size = floor(fit)
  end

  for index, cell in ipairs(self.cells) do
    cell:SetWidth(size)
    cell:SetHeight(size)
    cell:ClearAllPoints()
    cell:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -(index - 1) * (size + gap))
    cell.icon:SetWidth(icon)
    cell.icon:SetHeight(icon)
    Kit.trim(cell.icon)
  end

  self:SetWidth(size)
  self:SetHeight(count > 0 and count * size + (count - 1) * gap or size)
end

local function newCell(self, core)
  local cell = CreateFrame(self.passive and "Frame" or "Button", nil, self)

  cell.glow = cell:CreateTexture(nil, "BACKGROUND")
  cell.glow:SetAllPoints(cell)
  cell.glow:Hide()
  cell.icon = cell:CreateTexture(nil, "ARTWORK")
  cell.icon:SetPoint("CENTER", cell, "CENTER", 0, 0)
  core.bind(cell)

  return cell
end

local function newIconTabs(owner, parent, spec)
  local self = CreateFrame("Frame", nil, parent)

  instances[self] = true
  self.prefix = spec.size == "small" and "iconTabs.small." or "iconTabs."

  local core = tabs.install(self, spec, {
    gap = key(self, "cell.gap"),
    paintCell = paintCell,
    paintAll = paintAll,
    bounds = function(index, used, cell, gap)
      return 0, index < used and -gap or 0, 0, 0
    end,
    leave = function()
      Bricks.hideTip()
    end,
    enter = function(cell)
      EbonAPI.Tip.show(cell, TIP)
    end,
  })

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
      cell.disabled = entry.disabled and true or false
      cell.icon:SetTexture(entry.icon)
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
    paintAll(self)

    return self
  end

  function self:SetRoom(height)
    self.room = height
    place(self)

    return self
  end

  function self:kitRefresh()
    place(self)
    paintAll(self)
  end

  place(self)

  return self
end

Kit.addKind("iconTabs", newIconTabs)

if type(hooksecurefunc) == "function" then
  hooksecurefunc(EbonAPI.Bricks, "apply", function()
    for element in pairs(instances) do
      place(element)
      paintAll(element)
    end
  end)
end
