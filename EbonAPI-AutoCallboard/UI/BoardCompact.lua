local Core = AutoCallboardCore
local L = AutoCallboardLocale
local RT = AutoCallboardRuntime

local Cards, Ebonhold, State = EbonAPI.Cards, EbonAPI.Ebonhold, EbonAPI.State
local P = RT.BoardPanel
local S = P.state
local STATE, CADENCE, CATEGORY = Core.STATE, Core.CADENCE, Core.CATEGORY

local ipairs, next, tonumber, ceil, floor, max, min, concat, format, sort = ipairs, next, tonumber, math.ceil, math.floor, math.max, math.min, table.concat, string.format, table.sort

local OUT, CRAFT = P.OUT, CATEGORY.PROFESSION
local WINDOW = "EbonholdCallboardCompactFrame"
local BAND = [[Interface\AchievementFrame\UI-Achievement-Category-Background]]
local CHECK = [[Interface\AchievementFrame\UI-Achievement-Criteria-Check]]
local GOSSIP = [[Interface\GossipFrame\]]
local MAP = [[Interface\Icons\INV_Misc_Map_01]]
local UNKNOWN = [[Interface\Icons\INV_Misc_QuestionMark]]
local GOLD, EDGE, INK = { 0.86, 0.68, 0.36 }, { 0.84, 0.67, 0.35, 0.7 }, { 0, 0, 0 }
local HEAD, BIG, SHUT, GAP, FOLD = 44, 67, 47, 6, 0.24
local ORDER = { 1, 4, 6, 5, 3, 0, 2 }
local ACTS = { [STATE.COMPLETE] = [[Interface\RaidFrame\ReadyCheck-Ready]], [STATE.ACCEPTED] = [[Interface\Buttons\UI-GroupLoot-Pass-Up]] }
local TRADES = { "alchemy", "blacksmithing", "cooking", "enchanting", "engineering", "inscription", "jewelcrafting", "leatherworking", "tailoring" }
local SECTIONS = { [0] = "Today", "This Week", "Once Per Account" }
local EXPLORED = {
  [4] = 728, [9] = 736, [11] = 750, [15] = 760, [16] = 761, [17] = 765, [19] = 766, [20] = 768, [21] = 769, [22] = 770,
  [23] = 771, [24] = 772, [26] = 773, [27] = 627, [28] = 774, [29] = 775, [30] = 776, [32] = 777, [34] = 778, [35] = 779,
  [36] = 780, [37] = 781, [38] = 782, [39] = 802, [40] = 841, [41] = 842, [42] = 844, [43] = 845, [61] = 846, [81] = 847,
  [101] = 848, [121] = 849, [141] = 850, [161] = 851, [181] = 852, [182] = 853, [201] = 854, [241] = 855, [261] = 856,
  [281] = 857, [462] = 859, [463] = 858, [464] = 860, [465] = 862, [467] = 863, [473] = 864, [475] = 865, [476] = 861,
  [477] = 866, [478] = 867, [479] = 843, [486] = 1264, [488] = 1265, [490] = 1266, [491] = 1263, [492] = 1270,
  [493] = 1268, [495] = 1269, [496] = 1267, [499] = 868, [510] = 1457,
}

local C = { folds = {}, at = {} }
local window, inside

local function emblem(group)
  if group.lfg then return P.DoorIcon(group.lfg) end

  if group.trade then return [[Interface\Icons\ui_profession_]] .. TRADES[group.trade - 600689] end

  if group.area then return EXPLORED[group.area] and select(10, GetAchievementInfo(EXPLORED[group.area])) or MAP end

  return P.Category(group.cards[1].category).icon
end

local function loot(quest, size, craft)
  local parts = {}

  local function add(text, icon)
    parts[#parts + 1] = format("|T%s:%d:%d|t %s", icon, size, size, text)
  end

  for _, i in ipairs(ORDER) do
    local item = i == 0 and tonumber(quest.item) or 0

    if item > 0 then
      add((quest.itemCount or 1) > 1 and quest.itemCount or "", craft or GetItemIcon(item) or UNKNOWN)
    elseif i > 0 then
      local text, icon = P.Amount(Core.GAINS[i], quest, 0)

      if text then add(text, icon) end
    end
  end

  return parts
end

local function lootOf(card)
  return concat(loot(card.quest, 12, card.trade and card.icon))
end

local function fit(text, quest, craft, size, gap, wide, most)
  local parts, tight = loot(quest, size, craft), gap == " "
  local count = min(most or #parts, #parts)

  text:SetText(concat(parts, gap, 1, count))

  if count > 1 and text:GetStringWidth() > wide then
    fit(text, quest, craft, tight and size or size - 2, " ", wide, tight and count - 1 or count)
  end
end

local function alike(cards)
  local first = lootOf(cards[1])

  for i = 2, #cards do
    if lootOf(cards[i]) ~= first then return false end
  end

  return #cards > 1
end

local function cardsOf(tab)
  local list, kind = {}, tab == OUT and S.kind or tab

  for _, card in ipairs(tab == OUT and RT.AbsentCards() or RT.PostedCards()) do
    if card.category == kind and card.state ~= STATE.EXHAUSTED then list[#list + 1] = card end
  end

  return list
end

local function isRanged(tab)
  return tab == OUT or tab == CRAFT
end

local function groupsOf(tab, cards, order, flat)
  local groups = P.Groups(cards)

  for _, group in ipairs(groups) do
    sort(group.cards, order or function(a, b) return a.hay < b.hay end)
    group.icon, group.note = emblem(group), P.Count("BOARD_CONTRACTS", #group.cards)
  end

  sort(groups, function(a, b)
    if flat then return order(a.cards[1], b.cards[1]) end

    if not isRanged(tab) and a.low ~= b.low then return a.low < b.low end

    return a.name < b.name
  end)

  return groups
end

local function sectionsOf(tab, cards, groups)
  if isRanged(tab) then return groups end

  local list = {}

  for cadence = 0, #SECTIONS do
    local mine = {}

    for _, card in ipairs(cards) do
      if card.cadence == cadence then mine[#mine + 1] = card end
    end

    if tab == CATEGORY.OPEN_WORLD and cadence == CADENCE.DAILY then
      for _, group in ipairs(groupsOf(tab, mine)) do
        group.text = group.text .. P.Levels(group.cards)
        list[#list + 1] = group
      end
    elseif #mine > 0 then
      list[#list + 1] = { key = "c" .. cadence, text = Ebonhold.Text(SECTIONS[cadence]), cards = mine }
    end
  end

  return list
end

local function isRegion(group)
  return group.area ~= nil and not group.lfg
end

local function isOpen(group)
  local open = C.folds[group.key]

  if open == nil then return not isRegion(group) or group.area == C.here end

  return open
end

local function clack(open)
  PlaySound(open and "igMainMenuOptionCheckBoxOff" or "igMainMenuOptionCheckBoxOn")
end

local function fold(self)
  clack(self.open)
  C.folds[self.key] = not self.open
  P.Refresh()
end

local function mark(card)
  return GOSSIP .. (card.cadence == CADENCE.DAILY and "DailyQuestIcon" or "AvailableQuestIcon")
end

local function crown(card, right, top, room)
  local frame = CreateFrame("Frame", nil, card)

  card.crown, frame.head, frame.tick = frame, CreateFrame("Button", nil, frame), P.TickAll(frame)
  frame:SetAllPoints(card)
  frame.head:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
  frame.head:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", -room, -HEAD)
  frame.head:SetScript("OnClick", function() P.Guarded(P.Visit, card.group) end)
  frame.tick:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -right, -top)
  Cards.warm(frame.head, card.name)

  function frame:Fill(group)
    self.tick:Fill(group.cards)
    P.Shown(self.head, group.area)
  end
end

local function square(parent, onClick)
  local button = P.Plate(parent, onClick)

  button:SetWidth(22)
  button:SetHeight(22)
  button:Paint(EDGE, INK, "title")
  button.icon = Cards.picture(button, "ARTWORK", 18)
  button.icon:SetPoint("CENTER", button, "CENTER", 0, 0)

  return button
end

local function actTip(card)
  local cost = (tonumber(card.quest.cost) or 0) > 0 and { cost = GetCoinTextureString(card.quest.cost) }

  if card.state == STATE.COMPLETE then return cost and P.Served("Pay {cost}", cost) or Ebonhold.Text("Claim Reward") end

  if card.state == STATE.ACCEPTED then return Ebonhold.Text("Abandon") end

  return cost and P.Served("Accept (costs {cost})", cost) or ACCEPT
end

local function deeds(row)
  row.act = square(row, function() P.Act(row.card) end)
  row.go = square(row, function()
    if row.stone.known then RT.SendBoardTravel(row.stone) end
  end)
  row.go.icon:SetTexture([[Interface\Icons\Spell_Arcane_PortalDalaran]])
  row.go.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  row.go:SetPoint("RIGHT", row.act, "LEFT", -3, 0)
  row.make = P.Face(row, 22)
  row.make.mark:Hide()
  row.tick = P.Tick(row, function() P.Toggle({ row.card }) end)
  P.OnCard(row, row.make)
  P.CardTip(row)
  P.Hint(row.act, function() return actTip(row.card) end)
  P.Hint(row.go, function()
    return P.Served("Waystone: {name}", { name = Ebonhold.Text(row.stone.name) }),
      Ebonhold.Text(row.stone.known and "Travel to the waystone nearest to this contract." or "Undiscovered. Walk onto this waystone to discover it.")
  end)

  function row:Take(card, right, top)
    local side, main = top and "TOPRIGHT" or "RIGHT", card.state and self.act or self.tick

    self.card, self.stone = card, card.state and RT.BoardStone(card)
    P.Shown(self.act, card.state)
    P.Shown(self.go, self.stone)
    P.Shown(self.tick, not card.state)
    main:ClearAllPoints()
    main:SetPoint(side, self, side, right, top or 0)
    self.make:SetPoint("RIGHT", main, "LEFT", -3, 0)
    P.Shown(self.make, card.recipe)

    if card.recipe then self.make:SetCard(card) end

    if card.state then
      self.act.icon:SetTexture(ACTS[card.state] or mark(card))
      self.go.icon:SetDesaturated(self.stone and not self.stone.known)
    else
      self.tick:SetState(inside(card) and "all" or "none")
    end

    self.name:SetText(card.title)

    if card.state == STATE.COMPLETE then self.name:SetTextColor(0.12, 1, 0) else self.name:SetTextColor(1, 1, 1) end

    return (self.stone or card.recipe) and 52 or 27
  end
end

local function lineOf(parent)
  local line = CreateFrame("Button", nil, parent)

  line.name, line.gains = Cards.write(line, "GameFontHighlight"), Cards.write(line, "GameFontHighlightSmall")
  line.rule = P.Fill(line, "BORDER", GOLD[1], GOLD[2], GOLD[3], 0.15)
  line.rule:SetHeight(1)
  line.rule:SetPoint("TOPLEFT", line, "TOPLEFT", 0, 0)
  line.rule:SetPoint("TOPRIGHT", line, "TOPRIGHT", 0, 0)
  line.gains:SetPoint("TOPLEFT", line.name, "BOTTOMLEFT", 0, 0)
  P.Hover(line)
  deeds(line)

  function line:Fill(item)
    local card, big, high = item.card, item.big, item.big and 14 or 24
    local room = self:Take(card, 0, item.gains and not big and -3 or nil)

    P.Shown(self.rule, item.rule)
    Cards.resize(self.name, big or 11)
    Cards.resize(self.gains, big and 11 or 10)
    self.name:SetWidth(item.w - room)
    self.name:SetHeight(high)
    self.name:SetJustifyV(item.gains and "TOP" or "MIDDLE")
    self.name:SetPoint("TOPLEFT", self, "TOPLEFT", 0, (high + (big and 16 or item.gains and 14 or 0) - item.h) / 2)
    self.gains:SetHeight(big and 16 or 14)
    P.Shown(self.gains, item.gains)

    if item.gains then fit(self.gains, card.quest, card.trade and card.icon, big and 15 or 12, big and "    " or "  ", item.w) end
  end

  return line
end

local function titleOf(parent)
  local title = CreateFrame("Button", nil, parent)
  local toggle, text, line = Cards.picture(title, "OVERLAY", 14), Cards.write(title, "GameFontNormal"), P.Fill(title, "ARTWORK", 1, 1, 1)

  toggle:SetPoint("BOTTOMLEFT", title, "BOTTOMLEFT", 2, 2)
  text:SetPoint("LEFT", toggle, "RIGHT", 3, 0)
  line:SetHeight(1)
  line:SetPoint("LEFT", text, "RIGHT", 8, 0)
  line:SetPoint("RIGHT", title, "RIGHT", -4, 0)
  line:SetGradientAlpha("HORIZONTAL", 1, 0.82, 0, 0.45, 1, 0.82, 0, 0)
  title:SetScript("OnClick", fold)
  Cards.warm(title, text)

  function title:Fill(item)
    self.key, self.open = item.key, item.open
    Cards.fold(toggle, item.open)
    text:SetText(item.text)
  end

  return title
end

local function rowOf(parent)
  local row, cells = CreateFrame("Button", nil, parent), {}

  Cards.hue(Cards.nine(row, "BACKGROUND", BAND, 256, 32, 2, 1, 165, 27, 9, 9), 0.8, 0.8, 0.8)
  row:SetHighlightTexture([[Interface\QuestFrame\UI-QuestLogTitleHighlight]], "ADD")

  local glow = row:GetHighlightTexture()

  glow:ClearAllPoints()
  glow:SetPoint("TOPLEFT", row, "TOPLEFT", 4, -4)
  glow:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -4, 4)
  glow:SetVertexColor(1, 0.75, 0.2)
  glow:SetAlpha(0.5)
  row.face = P.Face(row, 24)
  row.face:SetPoint("LEFT", row, "LEFT", 9, 0)
  row.name = Cards.write(row, "GameFontHighlight")
  row.name:SetPoint("LEFT", row, "LEFT", 40, 0)
  row.name:SetWidth(150)
  row.name:SetHeight(30)

  for i = 1, 4 do
    cells[i] = Cards.write(row, "GameFontHighlightSmall")
    cells[i]:SetPoint("LEFT", row, "TOPLEFT", i % 2 == 1 and 194 or 246, i < 3 and -12.5 or -28.5)
  end

  deeds(row)

  function row:Fill(item)
    local card, badge = item.card, self.face.mark
    local parts, done = loot(card.quest, 14, card.trade and card.icon), card.state == STATE.COMPLETE

    self:Take(card, -7)
    self.face:SetArt(card.icon)
    badge:SetTexture(done and CHECK or card.state == STATE.ACCEPTED and GOSSIP .. "ActiveQuestIcon" or card.state and mark(card) or nil)
    badge:SetTexCoord(0, done and 0.5625 or 1, 0, 1)
    badge:SetDesaturated(card.state == STATE.ACCEPTED)

    for i, cell in ipairs(cells) do cell:SetText(parts[i] or "") end
  end

  return row
end

local function tileOf(parent, view)
  local broad = view.broad
  local tile = Cards.stone(view.spec.owner, parent, 32)
  local toggle, lines, foot = Cards.picture(tile, "OVERLAY", 14), P.Reel(broad and P.BareRow or lineOf, tile), CreateFrame("Frame", nil, tile)
  local each, gains, rule = Cards.write(foot, "GameFontHighlightSmall"), Cards.write(foot, "GameFontHighlightSmall"), P.Fill(foot, "ARTWORK", GOLD[1], GOLD[2], GOLD[3], 0.33)

  tile.face:SetPoint("TOPLEFT", tile, "TOPLEFT", 8, -7)
  toggle:SetPoint("TOPRIGHT", tile, "TOPRIGHT", broad and -34 or -7, broad and -16 or -8)
  foot:SetPoint("TOPLEFT", tile, "BOTTOMLEFT", 8, 26)
  foot:SetPoint("BOTTOMRIGHT", tile, "BOTTOMRIGHT", -8, 4)
  each:SetPoint("LEFT", foot, "LEFT", 0, 0)
  each:SetTextColor(0.72, 0.66, 0.55)
  each:SetText(L.BOARD_EACH)
  gains:SetPoint("RIGHT", foot, "RIGHT", 0, 0)
  rule:SetHeight(1)
  rule:SetPoint("TOPLEFT", foot, "TOPLEFT", 0, 0)
  rule:SetPoint("TOPRIGHT", foot, "TOPRIGHT", 0, 0)
  tile:SetScript("OnClick", function(self)
    clack(self.open)
    view.was, view.touched, view.open = view.menu or "", self.group.key, self.open and "" or self.group.key
    P.Refresh()
  end)

  if broad then crown(tile, 5, 10, 50) else Cards.warm(tile, tile.name) end

  function tile:Fill(item)
    local first, base = item.group.cards[1], item.h - HEAD - (item.same and 26 or 4)

    self.open = item.open
    self:EnableMouse(item.region)
    self:Group(item.group, item.w - (item.region and 69 or 57) - (broad and 30 or 0), 15, 13)
    Cards.fold(toggle, item.open)
    P.Shown(toggle, item.region)
    P.Shown(foot, item.same)
    foot:SetAlpha(item.share)

    if item.same then fit(gains, first.quest, first.trade and first.icon, 12, " ", item.w - 22 - each:GetStringWidth()) end

    lines:Start()

    for _, own in ipairs(item.lines) do
      local seen = item.share == 1 and 1 or min(1, (base - own.y - own.h) / 16)

      if seen > 0 then
        local line = lines:Take()

        line:SetPoint("TOPLEFT", self, "TOPLEFT", 8, -HEAD - own.y)
        line:SetWidth(own.w)
        line:SetHeight(own.h)
        line:SetAlpha(seen)
        line:Fill(own)
      end
    end

    lines:Finish()
  end

  return tile
end

local function sum(mini, item)
  fit(mini.sum, P.Total(item.group.cards), nil, 11, "  ", item.w - 10, 3)

  if mini.tick then mini.tick:Fill(item.group.cards) end
end

local function miniOf(parent, view)
  local mini = Cards.mini(parent, view)

  if view.broad then
    mini.tick = P.TickAll(mini)
    mini.tick:SetPoint("TOPRIGHT", mini, "TOPRIGHT", -4, -4)
  end

  return mini
end

local function build(big, view)
  local sheet = P.Sheet(big, { line = lineOf, card = P.BareRow })

  sheet:SetPoint("TOPLEFT", big, "TOPLEFT", 13, 10 - BIG)
  sheet:SetScript("OnMouseWheel", function(self, delta)
    if select(2, self.bar:GetMinMaxValues()) > 0 then self:Wheel(delta) else view:Step(-delta) end
  end)

  if view.broad then
    crown(big, 12, 17, 72)
    big.close:ClearAllPoints()
    big.close:SetPoint("RIGHT", big.crown.tick, "LEFT", 3, 0)
  end

  return sheet
end

local function fill(big, group, wide, high)
  local sheet = big.sheet

  sheet:Place(wide - 18, high - BIG)

  local rows = P.List(sheet.viewWidth)

  if big.crown then
    rows:Pairs("card", 44, group.cards, nil, floor(wide / 210))
  else
    for i, card in ipairs(group.cards) do
      rows:Add("line", max(32, min(50, floor((high - BIG) / #group.cards))), { card = card, big = wide > 310 and 12 or 11, gains = true, rule = i > 1 })
    end
  end

  if sheet.key ~= group.key then sheet:SetOffset(0) end

  sheet.key = group.key
  sheet:Fill(rows, rows.height)
end

local LAY = {}

function LAY.list(_, rows, groups, tab, cards)
  for _, section in ipairs(sectionsOf(tab, cards, groups)) do
    local open = isOpen(section)

    rows:Add("title", 20, { key = section.key, text = section.text, open = open })

    for _, card in ipairs(open and section.cards or {}) do
      rows.height = rows.height + 2
      rows:Add("row", 40, { card = card })
    end

    rows.height = rows.height + 4
  end
end

local function menuOf(view, groups)
  local first

  for _, group in ipairs(groups) do
    if isRegion(group) then
      if group.key == view.open then return group.key end

      first = first or group.key
    end
  end

  return view.open == "" and "" or view.broad and P.now.filtered and first or C.here
end

local function stack(rows, part)
  for _, item in ipairs(rows) do
    item.share = item.live and (item.open and part or 1 - part) or 1
    item.h = SHUT + (item.full - SHUT) * item.share
  end

  rows.height = Cards.stack(rows, GAP)
end

local function unroll(view, rows)
  local sheet, touched = view.sheet, nil

  for _, item in ipairs(rows) do
    if item.group.key == view.touched then touched = item end
  end

  P.Ease("cardFold", FOLD, function(ease, part)
    if view.rows ~= rows then return end

    stack(rows, ease)
    sheet:Move(rows.height)

    local top = sheet:Offset()
    local over = max(0, touched.y + touched.h - top - sheet.viewHeight)

    sheet:SetOffset(top + min(over, touched.y - top))

    if part == 1 then
      for _, item in ipairs(rows) do item.live = nil end
    end
  end)
end

function LAY.mosaic(view, rows, groups)
  local broad, was, count = view.broad, view.was, view.broad and 3 or 2
  local wide = (rows.width + GAP) / count - GAP

  view.menu = menuOf(view, groups)

  for i, group in ipairs(groups) do
    local region = #groups > 1 and isRegion(group)
    local open = not region or group.key == view.menu
    local live = was and region and (open or group.key == was)
    local item = { kind = "tile", group = group, region = region, open = open, live = live, w = wide, full = SHUT, lines = P.List(wide - 16) }

    if open or live then
      item.same = not broad and alike(group.cards)

      for at, card in ipairs(group.cards) do
        item.lines:Add("line", broad and 44 or item.same and 29 or 42, { card = card, gains = not item.same, rule = at > 1 })
        item.lines.height = item.lines.height + 1
      end

      item.full = HEAD + item.lines.height + 11 + (item.same and 19 or 0)
    end

    item.weight = region and SHUT or item.full
    rows[i] = item
  end

  Cards.columns(rows, count, wide + GAP, GAP)
  stack(rows, was and 0 or 1)
end

function LAY.deck(view, _, _, tab, _, high, top)
  return view:Around(C.at[tab] or C.here, high, top), view.broad and 456 or 310
end

function LAY.flip(view, rows, groups, tab, _, high)
  local cells, chosen, broad = groups, S.filter.crafts, view.broad

  if tab == CRAFT and not broad then
    cells = {}

    for _, craft in ipairs(RT.Crafts()) do
      local cell = { key = craft.trade, trade = craft.trade, text = craft.name, cards = {}, none = L.BOARD_NOTHING }

      cell.icon = emblem(cell)

      for _, group in ipairs(groups) do
        if group.key == craft.trade then cell = group end
      end

      if chosen[craft.trade] or not next(chosen) then cells[#cells + 1] = cell end
    end
  end

  local count = #cells
  local columns, long = broad and 5 or count > 4 and 3 or 2, broad or count > 9
  local lines = ceil(count / columns)
  local wide = ((long and rows.width or view.wide - 6) - (columns - 1) * 6) / columns
  local each = broad and 102 or long and 88 or (high - (lines - 1) * 6) / lines

  for i, group in ipairs(cells) do
    if count == 1 or group.key == view.open then return group, view.wide - 6, count > 1 end

    local line = floor((i - 1) / columns)

    rows[i] = { kind = "mini", group = group, face = broad and 37 or lines == 1 and 64 or lines == 2 and 46 or 28,
      large = (broad or lines < 3) and 15 or 13,
      x = (i - 1 - line * columns) * (wide + 6), y = line * (each + 6), w = wide, h = each }
  end

  rows.height = lines * (each + 6) - 6
end

local function viewOf(parent, broad)
  local view = Cards.view(parent, {
    owner = RT.api.addonName, ease = P.Ease, refresh = P.Refresh, build = build, fill = fill, sum = sum,
    turn = function(self, key) C.at[self.tab] = key end,
    wide = broad and P.WIDE - 6 or 384, high = broad and P.HIGH or 266,
    face = 40, left = 13, top = 10, room = broad and 105 or 75,
    side = { face = broad and 48 or 36, wide = broad and 275 or 230, named = broad and 110, at = 61, edge = 3, inset = 13 },
  })

  view.broad = broad
  view.strip = P.Strip(view, 7)
  view.strip:SetPoint("TOPLEFT", view, "TOPLEFT", 3, 0)
  view.sheet = P.Sheet(view, {
    title = titleOf, row = rowOf, empty = P.LIST_ROWS.empty,
    mini = function(child) return miniOf(child, view) end,
    tile = function(child) return tileOf(child, view) end,
  })

  function view:Lay(tab, layout, cards, groups, seen, top, high)
    local rows = P.List(layout == "list" and 354 or self.wide - 22)
    local group, wide, closes

    if self.seen ~= seen then
      self.seen, self.open = seen, self.from and self.open or nil
      self.sheet:SetOffset(0)
    end

    self.tab, self.layout, self.groups, self.rows = tab, layout, groups, rows

    for _, side in ipairs(self.sides) do side:Hide() end

    if #cards > 0 then
      group, wide, closes = LAY[layout](self, rows, groups, tab, cards, high, top)
    else
      rows:Add("empty", 60, { text = L.BOARD_NOTHING })
    end

    P.Shown(self.sheet, not group)
    self:Front(group, wide, high, top, closes)

    if not group then
      self.sheet:SetPoint("TOPLEFT", self, "TOPLEFT", 3, -top)
      self.sheet:Place(self.wide - 6, high + 4)
      self.sheet:Fill(rows, rows.height)

      if self.was then unroll(self, rows) end
    end

    self.was = nil

    return group, rows
  end

  function view:Paint(tab, layout, cards)
    local ranged, crafts, counts, kept = isRanged(tab), S.filter.crafts, {}, cards
    local seen = concat({ tab, layout, S.kind }, "|")

    if tab == CRAFT then
      kept = {}

      for _, card in ipairs(cards) do
        counts[card.trade] = (counts[card.trade] or 0) + 1

        if layout == "deck" or crafts[card.trade] or not next(crafts) then kept[#kept + 1] = card end
      end

      for _, craft in ipairs(RT.Crafts()) do seen = seen .. (crafts[craft.trade] and craft.trade or "") end
    end

    local group = self:Lay(tab, layout, kept, groupsOf(tab, kept), seen, ranged and 30 or 1, ranged and 229 or 258)

    P.Shown(self.strip, ranged)

    if tab == OUT then
      self.strip:Fill(P.KindItems())
    elseif ranged and layout == "deck" then
      self.strip:Fill(P.CraftItems(counts, group.trade, function(trade) self:Turn(trade) end))
    elseif ranged then
      self.strip:Fill(P.CraftItems(counts))
    end
  end

  return view
end

function P.BuildCards(parent)
  local view = viewOf(parent, true)
  local all = P.LIST_ROWS.group(view)

  function view:Deal(layout, cards, order, whole, seen, top)
    local groups, lost = groupsOf(S.tab, cards, order, P.now.flat), nil

    C.here = RT.PlayerPlace() or C.here
    whole = whole and #groups > 1
    P.Shown(all, whole)

    if whole then
      all:SetPoint("TOPLEFT", self, "TOPLEFT", 3, -top)
      all:SetWidth(self.wide - 22)
      all:SetHeight(27)
      all:Fill({ text = P.Count("BOARD_CONTRACTS", #cards), cards = cards })
      top = top + 30
    end

    if S.toLost then
      for _, group in ipairs(groups) do lost = lost or not group.area and group.key or nil end

      self.seen, self.open, C.at[S.tab], S.toLost = seen, lost, lost, nil
    end

    local _, rows = self:Lay(S.tab, layout, cards, groups, seen, top, P.HIGH - top - 8)

    for _, row in ipairs(lost and rows or {}) do
      if row.group.key == lost then self.sheet:SetOffset(row.y) end
    end
  end

  return view
end

function P.LayoutOf(tab)
  return RT.state.layouts[tab] or "list"
end

function P.SetLayout(layout)
  RT.state.layouts[S.tab] = layout
  RT.TouchState()
  P.Refresh()
end

local function dress(frame)
  local tab = CreateFrame("Button", nil, frame)

  window = { frame = frame, tab = tab, tabs = {}, ids = {}, view = viewOf(frame) }
  window.view:SetPoint("TOPLEFT", frame, "TOPLEFT", 15, -123)
  window.medals = P.Medals(frame, 32, 20)
  window.medals:SetPoint("TOPLEFT", frame, "TOPRIGHT", 5, -58)
  window.looks = Cards.icons(frame, 20, 16, 12, P.SetLayout)
  window.looks:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -62, -12)

  for i, each in ipairs(State.CallboardCategories()) do window.ids[i] = each.id end

  for _, child in ipairs({ frame:GetChildren() }) do
    if child.ready and child.edge then
      local id = window.ids[#window.tabs + 1]

      window.tabs[#window.tabs + 1] = child
      child:HookScript("PreClick", function() P.Turn(id) end)
    end
  end

  tab:SetWidth(26)
  tab:SetHeight(26)
  tab:SetHighlightTexture([[Interface\Buttons\ButtonHilight-Square]], "ADD")
  tab.edge = P.Fill(tab, "BACKGROUND", 1, 0.82, 0)
  tab.edge:SetPoint("TOPLEFT", tab, "TOPLEFT", -1, 1)
  tab.edge:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", 1, -1)
  tab.icon = Cards.picture(tab, "ARTWORK", 26, [[Interface\Icons\INV_Scroll_03]])
  tab.icon:SetPoint("CENTER", tab, "CENTER", 0, 0)
  tab.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  tab:SetScript("OnClick", function()
    PlaySound("igCharacterInfoTab")
    P.SetTab(OUT)
  end)
  P.Hint(tab, function() return L.BOARD_OUT, P.Count("BOARD_CONTRACTS", #RT.AbsentCards()) end)
end

local function follow()
  for i, tab in ipairs(window.tabs) do
    if window.ids[i] == S.tab and tab:IsShown() and not tab.edge[1]:IsShown() then tab:Click() end
  end
end

local function light(tab, on)
  tab.icon:SetDesaturated(not on)
  tab.icon:SetAlpha(on and 1 or 0.75)
end

local function chosen()
  local last, name, out = nil, window.frame.catName, S.tab == OUT

  for i, tab in ipairs(window.tabs) do
    if tab:IsShown() then
      last = tab

      if out then
        light(tab)

        for _, side in ipairs(tab.edge) do side:Hide() end
      elseif tab.edge[1]:IsShown() then
        P.Turn(window.ids[i])
      end
    end
  end

  light(window.tab, out)
  P.Shown(window.tab.edge, out)
  window.tab:SetPoint("LEFT", last, "RIGHT", 6, 0)
  name:ClearAllPoints()
  name:SetPoint("LEFT", window.tab, "RIGHT", 8, 0)

  if out then name:SetText(L.BOARD_OUT) end

  return S.tab
end

local function paintWindow(frame)
  if not window then
    dress(frame)
    frame:HookScript("OnShow", follow)
    follow()
  end

  local tab = chosen()
  local layout, cards = P.LayoutOf(tab), cardsOf(tab)
  local own = tab == OUT or #cards > 0 and (tab == CRAFT or layout ~= "list")

  P.Shown(frame.scroll, not own)
  P.Shown(window.view, own)

  if own then window.view:Paint(tab, layout, cards) end

  window.looks:Fill(Cards.LAYOUTS, layout)
  window.medals:Fill()
  P.PaintSheet()
end

function P.CompactWindow()
  return Ebonhold.Frame(WINDOW)
end

function P.PaintCompact()
  local frame = P.CompactWindow()

  if not RT.FrameIsVisibleOrShown(frame) then return end

  inside, C.here = RT.InContent(), RT.PlayerPlace() or C.here
  paintWindow(frame)
end

function P.LeaveCompact()
  if not window then return end

  window.frame.scroll:Show()

  for _, part in ipairs({ window.view, window.tab, window.medals, window.looks }) do part:Hide() end
end

RT.api:On("CALLBOARD_COMPACT_REFRESHED", function()
  if not P.broken then P.Guarded(P.PaintCompact) end
end)
