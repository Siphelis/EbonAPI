local _, ns = ...

local Editor = {}
ns.Editor = Editor

local EditMode = EbonAPI.EditMode
local Bars, Buttons, L = ns.Bars, ns.Buttons, ns.L

local FADED_ALPHA = 0.4
local STAGGER_START = 120

local movers = {}
local addButton
local addCounter
local section
local sectionGeometry
local reported = false
local inSet = false

local findBar = Bars.Find

local function fade(id)
  local bar = findBar(id)

  if movers[id] and bar then
    movers[id]:SetAlpha((bar.hidden or bar.visible == false) and FADED_ALPHA or 1)
  end
end

local function setLayout(id, key, value)
  Bars.SetLayout(id, { [key] = value })
  Buttons.Refresh(id)
  EditMode.Fit(Buttons.FrameName(id))
  fade(id)
end

local function setting(kind, key, labelKey, fields)
  fields.type = kind
  fields.key = key
  fields.label = function() return L[labelKey] end

  return fields
end

local function slider(id, key, labelKey, min, max, step, format)
  return EditMode.Slider(setting("slider", key, labelKey, {
    min = min,
    max = max,
    step = step,
    format = format,
    get = function()
      local bar = findBar(id)
      return bar and bar[key] or min
    end,
    set = function(value) setLayout(id, key, value) end,
  }))
end

local function check(id, key, labelKey)
  return setting("checkbox", key, labelKey, {
    get = function()
      local bar = findBar(id)
      return bar and bar[key] and true or false
    end,
    set = function(value)
      setLayout(id, key, value and true or false)
      if key == "visible" and value then
        Bars.Show(id)
      end
    end,
  })
end

local function register(id)
  local frame = Buttons.Build(id)

  if not frame then
    return
  end

  movers[id] = EditMode.Add(Buttons.FrameName(id), {
    frame = frame,
    title = function() return string.format(L["Action bar %d"], id) end,
    place = function(mover)
      local _, position = findBar(id)

      mover:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, STAGGER_START + (position - 1) * mover:GetHeight())
    end,
    settings = {
      slider(id, "scale", "Scale", 0.5, 2.0, 0.01, "%.2f"),
      slider(id, "spacing", "Spacing", 0, 20, 1, "%d"),
      slider(id, "columns", "Columns", 1, 12, 1, "%d"),
      slider(id, "shown", "Shown buttons", 1, 12, 1, "%d"),
      setting("dropdown", "order", "Button order", {
        items = {
          { value = "normal", text = L["Normal order"] },
          { value = "reversed", text = L["Reversed order"] },
        },
        get = function()
          local bar = findBar(id)
          return bar and bar.order and bar.order[1] == Bars.SLOT_COUNT and "reversed" or "normal"
        end,
        set = function(value) setLayout(id, "order", Bars.OrderList(value == "reversed")) end,
      }),
      check(id, "showKeybind", "Show keybind text"),
      check(id, "visible", "Visible"),
      setting("button", "remove", "Remove bar", {
        onClick = function()
          Bars.Remove(id)
          Editor.Sync()
        end,
      }),
    },
  })

  fade(id)
end

function Editor.UpdateAddButton()
  if not addButton then
    return
  end

  local count = Bars.Count()

  addCounter:SetText(string.format(L["%d / %d"], count, Bars.MAX_BARS))

  if count >= Bars.MAX_BARS then
    addButton:Disable()
  else
    addButton:Enable()
  end
end

function Editor.Sync()
  local present, changed = {}, false

  for _, bar in ipairs(Bars.GetData().bars) do
    local id = bar.id

    present[id] = true

    if movers[id] then
      fade(id)
    else
      register(id)
      changed = movers[id] ~= nil or changed
    end
  end

  for id in pairs(movers) do
    if not present[id] then
      movers[id] = nil
      EditMode.Remove(Buttons.FrameName(id))
      changed = true
    end
  end

  Editor.UpdateAddButton()

  if changed then
    EditMode.Sync()
  end
end

local function reportMissing(what)
  if not reported then
    reported = true
    EbonAPI.Problems.foreign(Bars.OWNER, "Edit Mode panel of ProjectEbonhold: missing " .. what .. ", the action bars section is not created")
  end
end

local function pointOffsets(frame)
  local _, _, _, x, y = frame:GetPoint(1)

  return x or 0, y or 0
end

local function firstFontString(frame)
  local regions = { frame:GetRegions() }

  for index = 1, #regions do
    if regions[index]:GetObjectType() == "FontString" then
      return regions[index]
    end
  end

  return nil
end

local function readGeometry(panel)
  local geometry = {}
  local reference = panel.wholeUI
  local title = reference and reference.new and firstFontString(reference)

  if title then
    geometry.titleX, geometry.titleY = pointOffsets(title)
    geometry.rowY = select(2, pointOffsets(reference.new))
    geometry.checkHeight = reference.new:GetHeight()
    geometry.height = reference:GetHeight()
  else
    geometry.checkHeight = panel.showGrid:GetHeight()
    geometry.titleX = pointOffsets(panel.showGrid)
    geometry.rowY = -geometry.checkHeight
    geometry.titleY = geometry.rowY / 4
    geometry.height = -geometry.rowY + geometry.checkHeight - geometry.titleY
  end

  geometry.leftX, geometry.resetY = pointOffsets(panel.resetAll)
  geometry.resetHeight = panel.resetAll:GetHeight()
  geometry.counterGap = -select(1, pointOffsets(panel.revert))

  return geometry
end

local function placeSection(panel, height)
  if inSet then
    return
  end

  inSet = true

  local bottom = sectionGeometry.resetY + sectionGeometry.resetHeight + sectionGeometry.resetY

  section:ClearAllPoints()
  section:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 0, bottom)
  section:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, bottom)
  panel:SetHeight(height + sectionGeometry.height + sectionGeometry.resetY)
  inSet = false
end

local function buildSection()
  local panel = EditMode.Panel()

  if section or not panel then
    return
  end

  local required = { "delete", "showGrid", "resetAll", "save", "revert" }

  for index = 1, #required do
    if not panel[required[index]] then
      return reportMissing("panel." .. required[index])
    end
  end

  local labelText = _G[panel.showGrid:GetName() .. "Text"]
  local deleteText = panel.delete:GetFontString()

  if not labelText or not deleteText then
    return reportMissing("button or label text")
  end

  sectionGeometry = readGeometry(panel)

  local geometry = sectionGeometry
  local frame = CreateFrame("Frame", nil, panel)

  section = frame
  frame:SetHeight(geometry.height)

  local title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  title:SetPoint("TOPLEFT", geometry.titleX, geometry.titleY)
  title:SetText(L["Action bars"])

  local buttonHeight = panel.delete:GetHeight()
  local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")

  button:SetNormalFontObject(panel.delete:GetNormalFontObject())
  button:SetDisabledFontObject(panel.delete:GetDisabledFontObject())
  button:SetHighlightFontObject(panel.delete:GetHighlightFontObject())
  button:SetText(L["Add bar"])

  local margin = panel.delete:GetWidth() - deleteText:GetStringWidth()
  local width = math.max(panel.delete:GetWidth(), button:GetFontString():GetStringWidth() + margin)

  button:SetSize(width, buttonHeight)
  button:SetPoint("TOPLEFT", frame, "TOPLEFT", geometry.leftX, geometry.rowY - (geometry.checkHeight - buttonHeight) / 2)
  button:SetScript("OnClick", function()
    PlaySound("igMainMenuOptionCheckBoxOn")
    Bars.Create()
    Editor.Sync()
  end)

  local counter = frame:CreateFontString(nil, "OVERLAY")

  counter:SetFontObject(labelText:GetFontObject())
  counter:SetPoint("LEFT", button, "RIGHT", geometry.counterGap, 0)

  addButton = button
  addCounter = counter

  frame:SetScript("OnShow", Editor.UpdateAddButton)
  hooksecurefunc(panel, "SetHeight", placeSection)
  placeSection(panel, panel:GetHeight())
  Editor.UpdateAddButton()
end

function Editor.Init()
  ns.api:On("EDIT_MODE", function()
    buildSection()
    Buttons.RefreshGrid()
  end)
  buildSection()
  Editor.Sync()
end
