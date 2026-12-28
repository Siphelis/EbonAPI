local L = AutoCallboardLocale
local RT = AutoCallboardRuntime

local Bricks, Kit = EbonAPI.Bricks, EbonAPI.Kit
local P = RT.BoardPanel
local S = P.state

local ipairs, concat = ipairs, table.concat

local PLACE = "|cffcbbd9f"

local function rowOf(parent, onClick)
  local row = CreateFrame("Button", nil, parent)

  row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  P.Hover(row)
  row:SetScript("OnClick", function(self, mouse) P.Guarded(onClick, self, mouse) end)

  return row
end

local function ground(row, r, g, b, a)
  local fill, line = P.Fill(row, "BACKGROUND", r, g, b, a), P.Fill(row, "BORDER", 0.36, 0.25, 0.12, 0.5)

  fill:SetAllPoints(row)
  line:SetHeight(1)
  line:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
  line:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 0, 0)
end

local function lights(row)
  row:HookScript("OnEnter", function(self) P.Light(self.card) end)
  row:HookScript("OnLeave", function() P.Light(nil) end)
end

local function loopOf(row)
  return P.Loop(row, function(self) RT.SetLooped({ row.card }, not self.on) end)
end

local function titleRow(parent)
  local row = CreateFrame("Frame", nil, parent)

  row.text = P.Text(row, "normal", "heading")
  row.text:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 6, 5)
  ground(row, 0, 0, 0, 0)

  function row:Fill(item) self.text:SetText(item.text) end

  return row
end

local function emptyRow(parent)
  local row = CreateFrame("Frame", nil, parent)

  row.text = P.Text(row, "normal", "muted", "CENTER")
  row.text:SetAllPoints(row)
  row.text:SetWordWrap(true)

  function row:Fill(item) self.text:SetText(item.text) end

  return row
end

local function craftsRow(parent)
  local row = CreateFrame("Frame", nil, parent)

  row.text = P.Text(row, "normal", "heading")
  row.text:SetPoint("LEFT", row, "LEFT", 6, 0)
  row.text:SetText(L.KIND_NAMES[7])
  row.tick = P.Tick(row, function() P.Toggle(row.cards) end)
  row.tick:SetPoint("RIGHT", row, "RIGHT", -6, 0)
  row.strip = P.Strip(row)
  row.strip:SetPoint("RIGHT", row.tick, "LEFT", -14, 0)

  function row:Fill(item)
    self.cards = item.cards
    self.strip:Fill(item.items)
    self.tick:SetState((P.StateOf(item.cards, P.now.inside)))
    P.Shown(self.tick, #item.cards > 0)
  end

  return row
end

local function groupRow(parent)
  local row = rowOf(parent, function(self)
    if self.item.lfg then P.Enter(self.item.lfg) elseif self.item.area then P.GoTo(self.item.area) end
  end)

  row.face = P.Face(row, 18)
  row.face:SetPoint("LEFT", row, "LEFT", 5, 0)
  row.text, row.zone = P.Text(row, "normal", "heading"), P.Text(row, "small", "muted")
  row.zone:SetPoint("LEFT", row.text, "RIGHT", 8, 0)
  row.tick = P.Tick(row, function() P.Toggle(row.item.cards) end)
  row.tick:SetPoint("RIGHT", row, "RIGHT", -6, 0)

  function row:Fill(item)
    self.item = item
    self.text:SetPoint("LEFT", self, "LEFT", item.lfg and 32 or 6, 0)
    self.text:SetText(item.text)
    self.zone:SetText(item.lfg and not S.area and RT.PlaceName(item.area) or "")

    if item.lfg then
      self.face:SetArt(P.DoorIcon(item.lfg))
      self.face:Show()
    else
      self.face:Hide()
    end

    if #item.cards > 0 then
      self.tick:SetState((P.StateOf(item.cards, P.now.inside)))
      self.tick:Show()
    else
      self.tick:Hide()
    end
  end

  return row
end

local function cardRow(parent)
  local row = rowOf(parent, function(self) P.OpenSheet(self.card, self) end)

  ground(row, 0.09, 0.07, 0.06, 0.85)
  row.face = P.Face(row, 26)
  row.face:SetPoint("LEFT", row, "LEFT", 8, 0)
  row.tick = P.Tick(row, function() P.Toggle({ row.card }) end)
  row.tick:SetPoint("RIGHT", row, "RIGHT", -6, 0)
  row.loop = loopOf(row)
  row.loop:SetPoint("RIGHT", row.tick, "LEFT", -5, 0)
  row.name, row.sub = P.Text(row, "normal", "title"), P.Text(row, "small", "muted")
  row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 45, -5)
  row.name:SetPoint("RIGHT", row.loop, "LEFT", -4, 0)
  row.name:SetHeight(14)
  row.sub:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 45, 5)
  row.sub:SetPoint("RIGHT", row.loop, "LEFT", -4, 0)
  row.sub:SetHeight(12)
  P.CardTip(row)
  lights(row)

  function row:Fill(item)
    local card, words = item.card, {}
    local taken = P.now.inside(card)

    self.card = card
    self.face:SetCard(card)
    self.name:SetText(card.name)

    if item.flat and card.place then words[1] = PLACE .. RT.PlaceName(card.place) .. "|r" end

    words[#words + 1] = card.state and P.Progress(card) or not item.room and card.cadence > 0 and L.CADENCE_NAMES[card.cadence] or nil

    if S.near then words[#words + 1] = P.Distance(card) end

    words[#words + 1] = "|cffffffff" .. P.Gains(card.quest) .. "|r"
    self.sub:SetText(concat(words, "  "))
    self.tick:SetState(taken and "all" or "none")

    if taken and P.CanLoop(card) then
      self.loop:SetOn(P.now.loops[card.key] == true)
      self.loop:Show()
    else
      self.loop:Hide()
    end
  end

  return row
end

local function ruleRow(parent)
  local row = CreateFrame("Frame", nil, parent)
  local dot = P.Dot(row, "ARTWORK", 12, "success")

  ground(row, 0.08, 0.15, 0.06, 0.6)
  dot:SetPoint("LEFT", row, "LEFT", 7, 0)
  row.close = P.Glyph(row, "close", 9, function(self)
    self:GetParent().item.drop()
    P.Refresh()
  end)
  row.close.tipLabel = L.BOARD_REMOVE
  row.close:SetPoint("RIGHT", row, "RIGHT", -5, 0)
  row.text = P.Text(row, "small", "title")
  row.text:SetPoint("LEFT", row, "LEFT", 26, 0)
  row.text:SetPoint("RIGHT", row.close, "LEFT", -4, 0)

  function row:Fill(item)
    self.item = item
    self.text:SetText(item.text)
  end

  return row
end

local function stepRow(parent)
  local row = rowOf(parent, function(self)
    S.fold = self.step.place

    if self.step.lfg then P.Enter(self.step.lfg) elseif self.step.area then P.GoTo(self.step.area) end
  end)

  ground(row, 0.1, 0.08, 0.06, 0.9)
  row.disc = P.Dot(row, "ARTWORK", 17, "heading")
  row.disc:SetPoint("LEFT", row, "LEFT", 6, 0)
  row.rank = P.Text(row, "small", "bg", "CENTER")
  row.rank:SetPoint("CENTER", row.disc, "CENTER", 0, 0)
  row.rank:SetShadowColor(0, 0, 0, 0)
  row.face = P.Face(row, 17)
  row.face:SetPoint("LEFT", row, "LEFT", 32, 0)
  row.count = P.Text(row, "small", "muted", "RIGHT")
  row.count:SetPoint("RIGHT", row, "RIGHT", -8, 0)
  row.title = P.Text(row, "normal", "title")
  row.aim = P.Fill(row, "OVERLAY", 1, 0.82, 0)
  row.aim:SetHeight(2)
  row.aim:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
  row.aim:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, 0)
  row.aim:Hide()
  row:RegisterForDrag("LeftButton")
  row:SetScript("OnDragStart", function(self)
    if self.step.place then P.Guarded(P.Drag, self) end
  end)
  row:SetScript("OnDragStop", function() P.Guarded(P.Drop) end)

  function row:Fill(item)
    local step, done = item.step, P.IsDone(item.step)

    self.step = step
    self.rank:SetText(item.rank or "")
    self.title:SetText(step.place and RT.PlaceName(step.place) or L.BOARD_NO_PLACE)
    self.title:SetPoint("LEFT", self, "LEFT", step.lfg and 57 or 32, 0)
    self.title:SetPoint("RIGHT", self.count, "LEFT", -4, 0)
    self.count:SetText(#step.cards)
    Bricks.paint(self.disc, "SetVertexColor", done and "muted" or "heading")
    Bricks.paint(self.title, "SetTextColor", done and "muted" or "title")

    if item.rank then self.disc:Show() else self.disc:Hide() end

    if step.lfg then
      self.face:SetArt(P.DoorIcon(step.lfg), done)
      self.face:Show()
    else
      self.face:Hide()
    end
  end

  return row
end

local function endRow(parent)
  local row = CreateFrame("Frame", nil, parent)

  row.aim = P.Fill(row, "OVERLAY", 1, 0.82, 0)
  row.aim:SetHeight(2)
  row.aim:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
  row.aim:SetPoint("TOPRIGHT", row, "TOPRIGHT", 0, 0)
  row.aim:Hide()
  row.Fill = function() end

  return row
end

local function lineRow(parent)
  local row = rowOf(parent, function(self) P.OpenSheet(self.card, self) end)

  ground(row, 0.04, 0.03, 0.02, 0.5)
  row.face = P.Face(row, 15)
  row.face:SetPoint("LEFT", row, "LEFT", 12, 0)
  row.close = P.Glyph(row, "close", 9, function() RT.SetContent({ row.card }, false) end)
  row.close.tipLabel = L.BOARD_REMOVE
  row.close:SetPoint("RIGHT", row, "RIGHT", -4, 0)
  row.loop = loopOf(row)
  row.loop:SetPoint("RIGHT", row, "RIGHT", -20, 0)
  row.state = P.Text(row, "small", "muted", "RIGHT")
  row.state:SetPoint("RIGHT", row, "RIGHT", -40, 0)
  row.text = P.Text(row, "small", "text")
  row.text:SetPoint("LEFT", row, "LEFT", 34, 0)
  row.text:SetPoint("RIGHT", row.state, "LEFT", -4, 0)
  P.CardTip(row)
  lights(row)

  function row:Fill(item)
    local card = item.card
    local rendered = RT.IsRendered(card)

    self.card = card
    self.face:SetArt(card.icon, not card.state or rendered)
    self.text:SetText(card.name)
    Bricks.paint(self.text, "SetTextColor", card.state and not rendered and "text" or "muted")
    self.state:SetText(P.Progress(card) or "")

    if P.CanLoop(card) then
      self.loop:SetOn(P.now.loops[card.key] == true)
      self.loop:Show()
    else
      self.loop:Hide()
    end

    if RT.Chosen()[card.key] then self.close:Show() else self.close:Hide() end
  end

  return row
end

P.LIST_ROWS = { title = titleRow, group = groupRow, card = cardRow, crafts = craftsRow, empty = emptyRow }
P.CONTENT_ROWS = { rule = ruleRow, step = stepRow, line = lineRow, last = endRow, empty = emptyRow }

local function aimed(act)
  for _, kind in ipairs({ "step", "last" }) do
    for _, row in ipairs(P.content:Shown(kind)) do
      if row:IsShown() then act(row, P.content:IsMouseOver() and row:IsMouseOver()) end
    end
  end
end

function P.Drag(row)
  P.dragged = row.step.place
  Kit.beginDrag(RT.api.addonName, P.dragged, row)
  RT.api:Tick("boardDrag", 0.05, function()
    aimed(function(each, over)
      if over then each.aim:Show() else each.aim:Hide() end
    end)
  end)
end

function P.Drop()
  local place, before, found = P.dragged, nil, false

  Kit.endDrag()
  RT.api:Untick("boardDrag")
  P.dragged = nil
  aimed(function(row, over)
    row.aim:Hide()

    if over then before, found = row.step and row.step.place, true end
  end)

  if place and found and before ~= place then
    local order = {}

    for _, step in ipairs(P.now.steps) do
      if step.place == before then order[#order + 1] = place end

      if step.place ~= place then order[#order + 1] = step.place end
    end

    if not before then order[#order + 1] = place end

    P.SetOrder(order)
  end
end
