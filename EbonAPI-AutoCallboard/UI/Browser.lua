local Core = AutoCallboardCore
local Skin = AutoCallboardSkin
local RT = AutoCallboardRuntime
local IsUnder = RT.IsUnder

local GROUP_OPEN_WIDTH = 202
local GROUP_BAND_WIDTH = 30
local PANEL_GAP = 4
local PANEL_TOP = 5
local PANEL_HEADER_GAP = 3
local PANEL_BOTTOM = 6
local PANEL_INSET = 6
local SCROLL_INSET = 5
local SCROLL_ROOM = 10
local ROW_GAP = RT.ROW_GAP
local VISIBLE_ROWS = 10
local ANIMATION_SECONDS = 0.3

local DROP_LINE_HEIGHT = 2
local DRAG_SOURCE_ALPHA = 0.4
local DROP_REFUSED_BORDER = { 1, 0.25, 0.25, 1 }

local BAND_LABEL_TOP = 22
local BAND_LABEL_BOTTOM = 22
local BAND_STACK_LINE = 11

local rowHeight, panelHeader, panelHeight, bandLabelSpan

local COLLAPSE_ALL = 0

local instances = {}

local function StackedText(value)
  local chars = {}
  local limit = math.floor(bandLabelSpan / BAND_STACK_LINE)

  for character in string.gmatch(tostring(value or ""), "[\1-\127\194-\244][\128-\191]*") do
    chars[#(chars) + 1] = character

    if #(chars) >= limit then
      break
    end
  end

  return table.concat(chars, "\n")
end

local function ApplyBandLabel(band, name)
  local rotates = type(band.label.SetRotation) == "function"

  band.label:ClearAllPoints()
  band.label:SetWidth(rotates and bandLabelSpan or GROUP_BAND_WIDTH - 6)
  band.label:SetHeight(rotates and 14 or bandLabelSpan)
  band.label:SetJustifyH("CENTER")
  band.label:SetJustifyV("MIDDLE")
  band.label:SetPoint("CENTER", band.labelHolder, "CENTER", 0, 0)
  band.label:SetText(rotates and name or StackedText(name))

  if rotates then
    band.label:SetRotation(math.pi / 2)
  end
end

local function Groups(browser)
  return browser.spec.groups() or {}
end

local function FindGroupIndex(browser, id)
  local groups = Groups(browser)

  for i = 1, #(groups) do
    if groups[i].id == id then
      return i, groups[i]
    end
  end

  return nil
end

local function OpenGroupId(browser)
  local stored = browser.spec.getOpen()

  return stored ~= COLLAPSE_ALL and stored or nil
end

local function ScrollOffset(browser, groupId)
  return browser.scrollOffsets[groupId] or 0
end

local function SetScrollOffset(browser, groupId, value)
  browser.scrollOffsets[groupId] = math.max(0, math.floor((tonumber(value) or 0) + 0.5))
end

local Refresh
local BeginEntryDrag
local EndDrag
local SetOpen

local function RefreshRowVisual(browser, row)
  local entry = row.entry
  if not entry then
    return
  end

  local selected, disabled = browser.spec.rowState(entry)
  local drag = browser.drag

  Skin.PaintRow(row, selected, disabled)

  if drag then
    row:SetAlpha(drag.id == entry.id and DRAG_SOURCE_ALPHA or 1)
  else
    row:SetAlpha(1)
  end
end

local function RefreshRowVisuals(browser)
  for _, row in ipairs(browser.groupPanel.rows) do RefreshRowVisual(browser, row) end
end

local function Measure(panel)
  if panelHeight then
    return
  end

  rowHeight = panel.rows[1]:GetHeight()
  panelHeader = PANEL_TOP + panel.closeButton:GetHeight() + PANEL_HEADER_GAP
  panelHeight = panelHeader + VISIBLE_ROWS * (rowHeight + ROW_GAP) + PANEL_BOTTOM
  bandLabelSpan = panelHeight - BAND_LABEL_TOP - BAND_LABEL_BOTTOM
end

local function RowRight(panel, scrolling)
  return scrolling and -(panel.scrollUp:GetWidth() + SCROLL_ROOM) or -PANEL_INSET
end

local function CreateRow(browser, parent, name)
  local spec = browser.spec
  local row = Skin.Row(parent, spec.names.row .. tostring(name), "LeftButtonUp", "RightButtonUp")
  row:RegisterForDrag("LeftButton")

  row:SetScript("OnDragStart", function(self)
    if self.entry and spec.canDrag and spec.canDrag(self.entry) then
      BeginEntryDrag(browser, self.entry)
    end
    end)
  row:SetScript("OnDragStop", function()
    EndDrag(browser)
    end)

  row:SetScript("OnClick", function(self, mouseButton)
    if self.entry then
      spec.onRowClick(self, self.entry, mouseButton)
    end
    end)

  EbonAPI.Tip.bind(row, {
    key = function(self)
      if browser.drag or not self.entry then
        return nil
      end

      return spec.rowTipKey(self.entry)
    end,
    fill = function(self, tip)
      spec.rowTip(self, self.entry, tip)
    end,
  })

  return row
end

local function CreatePanel(browser, name)
  local spec = browser.spec
  local panel = Skin.Box(browser.window.content, { name = name })

  panel.title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  panel.title:SetJustifyH("LEFT")
  panel.title:SetHeight(14)
  if panel.title.SetWordWrap then
    panel.title:SetWordWrap(false)
  end
  Skin.HeadingText(panel.title)

  panel.closeButton = Skin.MakeButton(panel, {
    text = ">>",
    points = { { "TOPLEFT", panel, "TOPLEFT", PANEL_INSET, -PANEL_TOP } },
    onClick = function()
      SetOpen(browser, COLLAPSE_ALL)
      end,
    tipTitle = "LISTS_CLOSE_GROUP_TITLE",
    tipBody = "LISTS_CLOSE_GROUP_TOOLTIP",
  })
  panel.title:SetPoint("LEFT", panel.closeButton, "RIGHT", 6, 0)

  panel.title:SetPoint("RIGHT", panel, "RIGHT", -6, 0)

  local function Step(delta)
    SetScrollOffset(browser, panel.groupId, ScrollOffset(browser, panel.groupId) + delta)
    Refresh(browser)
  end

  panel.scrollUp = Skin.MakeButton(panel, {
    text = "^",
    onClick = function() Step(-1) end,
  })
  panel.scrollUp:Hide()

  panel.scrollDown = Skin.MakeButton(panel, {
    text = "v",
    points = { { "BOTTOMRIGHT", panel, "BOTTOMRIGHT", -SCROLL_INSET, PANEL_BOTTOM } },
    onClick = function() Step(1) end,
  })
  panel.scrollDown:Hide()

  panel.scrollText = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  panel.scrollText:SetPoint("RIGHT", panel.scrollUp, "RIGHT", 0, 0)
  panel.scrollText:SetPoint("TOP", panel.scrollUp, "BOTTOM", 0, -4)
  panel.scrollText:SetWidth(panel.scrollUp:GetWidth())
  panel.scrollText:SetJustifyH("CENTER")
  Skin.MutedText(panel.scrollText)
  panel.scrollText:Hide()

  panel:EnableMouseWheel(true)
  panel:SetScript("OnMouseWheel", function(_, delta)
    Step(-delta)
    end)

  panel.emptyLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  panel.emptyLabel:SetJustifyH("LEFT")
  RT.Localized(panel.emptyLabel, spec.emptyKey)
  Skin.MutedText(panel.emptyLabel)

  panel.dropLayer = CreateFrame("Frame", nil, panel)
  panel.dropLayer:SetAllPoints(panel)
  panel.dropLayer:SetFrameLevel(panel:GetFrameLevel() + 10)

  panel.dropLine = panel.dropLayer:CreateTexture(nil, "OVERLAY")
  panel.dropLine:SetTexture(EbonAPI.Bricks.media("solid"))
  panel.dropLine:SetHeight(DROP_LINE_HEIGHT)
  panel.dropLine:Hide()

  panel.rows = {}
  for i = 1, VISIBLE_ROWS do
    local row = CreateRow(browser, panel, tostring(name) .. i)
    row:EnableMouseWheel(true)
    row:SetScript("OnMouseWheel", function(_, delta)
      Step(-delta)
      end)
    panel.rows[i] = row
  end

  Measure(panel)
  panel.spec.height = panelHeight
  panel:SetHeight(panelHeight)
  panel.scrollUp:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -SCROLL_INSET, -panelHeader)

  for i = 1, VISIBLE_ROWS do
    panel.rows[i]:SetPoint("TOPLEFT", panel, "TOPLEFT", PANEL_INSET, -(panelHeader + (i - 1) * (rowHeight + ROW_GAP)))
  end

  EbonAPI.Bricks.reading(panel)

  return panel
end

local function CreateGroupBand(browser, index)
  local spec = browser.spec
  local band = CreateFrame("Button", spec.names.band .. tostring(index), browser.window.content)
  band:SetWidth(GROUP_BAND_WIDTH)
  band:SetHeight(panelHeight)
  band:RegisterForClicks("LeftButtonUp")
  local surface = Skin.Backdrop(band)

  band.arrow = surface:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  band.arrow:SetPoint("TOP", band, "TOP", 0, -6)
  band.arrow:SetText("<<")
  Skin.ApplyColor(band.arrow, "SetTextColor", "heading")

  band.labelHolder = CreateFrame("Frame", nil, surface)
  band.labelHolder:SetPoint("TOPLEFT", band, "TOPLEFT", 3, -BAND_LABEL_TOP)
  band.labelHolder:SetPoint("BOTTOMRIGHT", band, "BOTTOMRIGHT", -3, BAND_LABEL_BOTTOM)

  band.label = band.labelHolder:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  band.label:SetJustifyH("CENTER")

  band.count = surface:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  band.count:SetPoint("BOTTOM", band, "BOTTOM", 0, 6)
  band.count:SetWidth(GROUP_BAND_WIDTH - 6)
  band.count:SetJustifyH("CENTER")
  Skin.MutedText(band.count)

  band:SetScript("OnClick", function(self)
    if self.group then SetOpen(browser, self.group.id) end
    end)

  band:SetScript("OnEnter", function(self)
    if browser.drag then
      return
    end

    Skin.Highlight(self.acbBox, "hover")
    end)

  band:SetScript("OnLeave", function(self)
    if browser.drag then
      return
    end

    Skin.Highlight(self.acbBox, nil)
    end)

  EbonAPI.Tip.bind(band, {
    anchor = "ANCHOR_LEFT",
    key = function(self)
      if browser.drag or not self.group then
        return nil
      end

      return self.group.name .. "\n" .. spec.bandTipKey(self.group.id)
    end,
    fill = function(self, tip)
      EbonAPI.Bricks.tipText(tip, self.group.name)

      for _, line in ipairs(spec.bandLines(self.group.id)) do
        tip:AddLine(line[1], line[2], line[3], line[4])
      end
    end,
  })

  return band
end

local function ContainerWidths(browser)
  local animation, openKey = browser.animation, OpenGroupId(browser)
  local widths = {}

  for _, group in ipairs(Groups(browser)) do
    widths[group.id] = group.id == openKey and GROUP_OPEN_WIDTH or GROUP_BAND_WIDTH
  end

  if animation then
    local grown = (GROUP_OPEN_WIDTH - GROUP_BAND_WIDTH) * animation.progress

    if animation.openingKey then widths[animation.openingKey] = GROUP_BAND_WIDTH + grown end

    if animation.closingKey then widths[animation.closingKey] = GROUP_OPEN_WIDTH - grown end
  end

  return widths, openKey
end

local function LayoutPanels(browser)
  local window = browser.window
  local animation = browser.animation
  local groups = Groups(browser)
  local widths, openKey = ContainerWidths(browser)
  local groupCount = #(groups)
  local total = -PANEL_GAP

  for i = 1, groupCount do
    total = total + widths[groups[i].id] + PANEL_GAP
  end

  Skin.SizeWindow(window, total, panelHeight)

  local content = window.content
  local offset = 0

  for i = 1, groupCount do
    local group = groups[i]
    local width = widths[group.id]

    if group.id == openKey and not animation then
      browser.groupPanel:ClearAllPoints()
      browser.groupPanel:SetWidth(width)
      browser.groupPanel:SetPoint("TOPRIGHT", content, "TOPRIGHT", -offset, 0)
      browser.groupPanel:Show()
      browser.groupBands[i]:Hide()
    else
      local band = browser.groupBands[i]
      band:ClearAllPoints()
      band:SetWidth(width)
      band:SetPoint("TOPRIGHT", content, "TOPRIGHT", -offset, 0)
      band:Show()
    end

    offset = offset + width + PANEL_GAP
  end

  for i = groupCount + 1, #(browser.groupBands) do
    browser.groupBands[i]:Hide()
  end

  if animation or openKey == nil then
    browser.groupPanel:Hide()
  end
end

local function FillPanel(browser, panel, entries)
  panel.entries = entries

  local maxOffset = math.max(0, #(entries) - VISIBLE_ROWS)
  local offset = math.min(ScrollOffset(browser, panel.groupId), maxOffset)

  SetScrollOffset(browser, panel.groupId, offset)

  if maxOffset > 0 then
    panel.scrollUp:Show()
    panel.scrollDown:Show()
    panel.scrollText:SetText(tostring(offset + 1) .. "-" .. tostring(math.min(#(entries), offset + VISIBLE_ROWS)))
    panel.scrollText:Show()
  else
    panel.scrollUp:Hide()
    panel.scrollDown:Hide()
    panel.scrollText:Hide()
  end

  local rowWidth = RowRight(panel, maxOffset > 0)

  for i = 1, VISIBLE_ROWS do
    local row = panel.rows[i]
    local entry = entries[offset + i]

    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", panel, "TOPLEFT", PANEL_INSET, -(panelHeader + (i - 1) * (rowHeight + ROW_GAP)))
    row:SetPoint("RIGHT", panel, "RIGHT", rowWidth, 0)

    if entry then
      row.entry = entry
      row.title:SetText(browser.spec.rowText(entry))
      RefreshRowVisual(browser, row)
      row:Show()
    else
      row.entry = nil
      row:Hide()
    end
  end

  if #(entries) == 0 then
    panel.emptyLabel:ClearAllPoints()
    panel.emptyLabel:SetPoint("TOPLEFT", panel, "TOPLEFT", PANEL_INSET + 2,
        -(panelHeader + 4))
    panel.emptyLabel:SetPoint("RIGHT", panel, "RIGHT", -(PANEL_INSET + 2), 0)
    panel.emptyLabel:Show()
  else
    panel.emptyLabel:Hide()
  end

  EbonAPI.Bricks.reading(panel)
end

Refresh = function(browser)
  local spec = browser.spec
  local window = browser.window

  if not window then
    return
  end

  if spec.beforeRefresh then
    spec.beforeRefresh()
  end

  LayoutPanels(browser)

  local openId = OpenGroupId(browser)
  local _, openGroup = FindGroupIndex(browser, openId)

  if openGroup and not browser.animation then
    browser.groupPanel.groupId = openGroup.id
    browser.groupPanel.title:SetText(openGroup.name)
    FillPanel(browser, browser.groupPanel, spec.groupEntries(openGroup.id))
  end

  local groups = Groups(browser)

  for i = 1, #(groups) do
    local band = browser.groupBands[i]
    local group = groups[i]

    band.group = group
    band.groupId = group.id
    ApplyBandLabel(band, group.name)
    band.count:SetText(tostring(spec.count(group.id)))
    Skin.ApplyColor(band.label, "SetTextColor", "text")
  end
end

local function ClearBandHighlights(browser)
  if not browser.highlightedBand then
    return
  end

  Skin.Highlight(browser.highlightedBand.acbBox, nil)
  browser.highlightedBand = nil
end

local function DropTargetUnderCursor(browser)
  local window = browser.window

  if not window then
    return nil
  end

  local scale = window:GetEffectiveScale() or 1
  local x, y = GetCursorPosition()

  if not x then
    return nil
  end

  x, y = x / scale, y / scale

  local panel = browser.groupPanel

  if IsUnder(panel, x, y) then
    return panel, panel:GetTop() - y, false
  end

  for i = 1, #(browser.groupBands) do
    if IsUnder(browser.groupBands[i], x, y) then
      return browser.groupBands[i], 0, true
    end
  end

  return nil
end

local function GapUnderCursor(browser, panel, depth)
  local entries = panel.entries or {}
  local offset = ScrollOffset(browser, panel.groupId)
  local slot = math.floor((depth - panelHeader) / (rowHeight + ROW_GAP) + 0.5)

  if slot < 0 then
    slot = 0
  elseif slot > VISIBLE_ROWS then
    slot = VISIBLE_ROWS
  end

  local gap = offset + slot

  if gap > #(entries) then
    gap = #(entries)
  end

  return gap, gap - offset
end

local function ShowDropFeedback(panel, gap, visibleSlot, refused)
  local rowWidth = RowRight(panel, #(panel.entries or {}) > VISIBLE_ROWS)

  panel.dropLine:ClearAllPoints()
  panel.dropLine:SetPoint("TOPLEFT", panel, "TOPLEFT", PANEL_INSET,
      -(panelHeader + visibleSlot * (rowHeight + ROW_GAP)) + 1)
  panel.dropLine:SetPoint("RIGHT", panel, "RIGHT", rowWidth, 0)

  Skin.ApplyColor(panel.dropLine, "SetVertexColor", refused and DROP_REFUSED_BORDER or "checked")

  panel.dropLine:Show()
end

local function TrackDrag(browser)
  local drag = browser.drag

  if not drag then
    return
  end

  browser.groupPanel.dropLine:Hide()
  ClearBandHighlights(browser)

  drag.target = nil
  drag.beforeId = nil
  drag.noop = false
  drag.refused = false

  local target, depth, isBand = DropTargetUnderCursor(browser)

  if not target then
    return
  end

  local movingIn = not Core.sameContainer(drag.groupId, target.groupId)
  local refused = movingIn and browser.spec.dropRefused(target.groupId)

  drag.target = target
  drag.refused = refused

  if isBand then
    browser.highlightedBand = target

    Skin.Highlight(target.acbBox, refused and "refused" or "drop")

    drag.noop = not movingIn
    return
  end

  local gap, visibleSlot = GapUnderCursor(browser, target, depth)
  local entries = target.entries or {}
  local nextEntry = entries[gap + 1]
  local beforeId = nextEntry and nextEntry.id or nil

  if beforeId == drag.id then
    beforeId = nil
    drag.noop = true
  end

  drag.beforeId = beforeId

  ShowDropFeedback(target, gap, visibleSlot, refused)
end

BeginEntryDrag = function(browser, entry)
  browser.drag = { id = entry.id, name = entry.name, groupId = browser.spec.entryGroup(entry) }
  EbonAPI.Tip.hide()
  RefreshRowVisuals(browser)
  browser.window:SetScript("OnUpdate", browser.trackDrag)
  TrackDrag(browser)
end

EndDrag = function(browser)
  local pending = browser.drag
  local window = browser.window

  browser.drag = nil

  if window then
    window:SetScript("OnUpdate", nil)
    browser.groupPanel.dropLine:Hide()
    ClearBandHighlights(browser)
    RefreshRowVisuals(browser)
  end

  if not pending then
    return
  end

  if not pending.target or pending.refused then
    return
  end

  if pending.noop and Core.sameContainer(pending.groupId, pending.target.groupId) then
    return
  end

  if browser.spec.moveEntry(pending.id, pending.target.groupId, pending.beforeId) then
    Refresh(browser)
  end
end

SetOpen = function(browser, groupId)
  local spec = browser.spec
  local previous = OpenGroupId(browser)

  if spec.getOpen() == groupId then
    return
  end

  spec.setOpen(groupId)

  local window = browser.window

  if window and window:IsShown() then
    browser.animation = { startedAt = GetTime(), progress = 0, openingKey = OpenGroupId(browser), closingKey = previous }
  end

  Refresh(browser)
end

local function UpdateAnimation(browser)
  local animation = browser.animation

  if not animation then
    return
  end

  local elapsed = GetTime() - animation.startedAt
  local progress = elapsed / ANIMATION_SECONDS

  if progress >= 1 then
    browser.animation = nil
    Refresh(browser)
    return
  end

  animation.progress = 1 - ((1 - progress) * (1 - progress))
  LayoutPanels(browser)
end

local function Create(browser)
  local spec = browser.spec
  local window = spec.createWindow(GROUP_OPEN_WIDTH, GROUP_OPEN_WIDTH)

  browser.window = window

  browser.groupPanel = CreatePanel(browser, spec.names.groupPanel)
  browser.groupPanel:Hide()

  for i = 1, spec.maxGroups() do
    browser.groupBands[i] = CreateGroupBand(browser, i)
    browser.groupBands[i]:Hide()
  end

  window:Hide()

  return window
end

local function Toggle(browser)
  if not browser.window then
    Create(browser)
  end

  local window = browser.window

  if window:IsShown() then
    window:Hide()
  else
    browser.animation = nil
    Refresh(browser)
    window:Show()
  end
end

function RT.BuildBrowser(spec)
  local B = { spec = spec, groupBands = {}, scrollOffsets = {} }

  B.trackDrag = function()
    TrackDrag(B)
  end

  B.Refresh = function()
    return Refresh(B)
  end

  B.UpdateAnimation = function()
    return UpdateAnimation(B)
  end

  B.IsShown = function()
    return B.window ~= nil and B.window:IsShown()
  end

  B.Toggle = function()
    return Toggle(B)
  end

  table.insert(instances, B)

  return B
end

function RT.UpdateBrowserAnimations()
  for i = 1, #(instances) do
    instances[i].UpdateAnimation()
  end
end

function RT.IsAnyBrowserAnimating()
  for i = 1, #(instances) do
    if instances[i].animation then
      return true
    end
  end

  return false
end
