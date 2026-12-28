local Core = AutoCallboardCore
local L = AutoCallboardLocale
local RT = AutoCallboardRuntime

local Ebonhold, State = EbonAPI.Ebonhold, EbonAPI.State
local P = RT.BoardPanel
local S = P.state
local STATE, CADENCE, CATEGORY = Core.STATE, Core.CADENCE, Core.CATEGORY

local ipairs, next, tonumber, unpack, ceil, floor, max, min, concat, format, sort = ipairs, next, tonumber, unpack, math.ceil, math.floor, math.max, math.min, table.concat, string.format, table.sort

local OUT, CRAFT = "out", CATEGORY.PROFESSION
local WINDOW = "EbonholdCallboardCompactFrame"
local ASSETS = [[Interface\AddOns\ProjectEbonhold\assets\]]
local STOCK, RIM = ASSETS .. "cache_card_stock", ASSETS .. "cache_card_rim"
local BAND = [[Interface\AchievementFrame\UI-Achievement-Category-Background]]
local CHECK = [[Interface\AchievementFrame\UI-Achievement-Criteria-Check]]
local GOSSIP = [[Interface\GossipFrame\]]
local MAP = [[Interface\Icons\INV_Misc_Map_01]]
local UNKNOWN = [[Interface\Icons\INV_Misc_QuestionMark]]
local MORPHEUS = [[Fonts\MORPHEUS.ttf]]
local GOLD, EDGE, INK = { 0.86, 0.68, 0.36 }, { 0.84, 0.67, 0.35, 0.7 }, { 0, 0, 0 }
local TURN, DEAL, WAIT, SHINE = 0.22, 0.24, 0.045, 0.52
local TILE, HEAD, BIG = 178, 44, 67
local ORDER = { 1, 4, 6, 5, 3, 0, 2 }
local LAYOUTS = { "list", "mosaic", "deck", "flip" }
local LABELS = { list = "BOARD_VIEW_LIST", mosaic = "LAYOUT_MOSAIC", deck = "LAYOUT_DECK", flip = "LAYOUT_FLIP" }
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

local C = { kind = CATEGORY.OPEN_WORLD, folds = {}, at = {} }
local window, page, inside

local function category(id)
  for _, each in ipairs(State.CallboardCategories()) do
    if each.id == id then return each end
  end
end

local function emblem(group)
  if group.lfg then return P.DoorIcon(group.lfg) end

  if group.trade then return [[Interface\Icons\ui_profession_]] .. TRADES[group.trade - 600689] end

  if group.area then return EXPLORED[group.area] and select(10, GetAchievementInfo(EXPLORED[group.area])) or MAP end

  return category(group.cards[1].category).icon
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
  local list, kind = {}, tab == OUT and C.kind or tab

  for _, card in ipairs(tab == OUT and RT.AbsentCards() or RT.PostedCards()) do
    if card.category == kind and card.state ~= STATE.EXHAUSTED then list[#list + 1] = card end
  end

  return list
end

local function isRanged(tab)
  return tab == OUT or tab == CRAFT
end

local function groupsOf(tab, cards)
  local groups = P.Groups(cards)

  for _, group in ipairs(groups) do sort(group.cards, function(a, b) return a.hay < b.hay end) end

  sort(groups, function(a, b)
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

local function fold(self)
  PlaySound(self.open and "igMainMenuOptionCheckBoxOff" or "igMainMenuOptionCheckBoxOn")
  C.folds[self.key] = not self.open
  P.Refresh()
end

local function sign(texture, open)
  texture:SetTexture(open and [[Interface\Buttons\UI-MinusButton-Up]] or [[Interface\Buttons\UI-PlusButton-Up]])
end

local function mark(card)
  return GOSSIP .. (card.cadence == CADENCE.DAILY and "DailyQuestIcon" or "AvailableQuestIcon")
end

local function hue(pieces, r, g, b)
  for _, piece in ipairs(pieces) do piece:SetVertexColor(r, g, b) end
end

local function nine(parent, layer, file, wide, high, left, top, right, bottom, cut, size)
  local xs, ys, pieces = { left, left + cut, right - cut, right }, { top, top + cut, bottom - cut, bottom }, {}

  for line = 0, 2 do
    for column = 0, 2 do
      local piece = parent:CreateTexture(nil, layer)

      piece:SetTexture(file)
      piece:SetTexCoord(xs[column + 1] / wide, xs[column + 2] / wide, ys[line + 1] / high, ys[line + 2] / high)
      piece:SetPoint("TOPLEFT", parent, (line < 2 and "TOP" or "BOTTOM") .. (column < 2 and "LEFT" or "RIGHT"),
        column < 2 and column * size or -size, line < 2 and -line * size or size)
      piece:SetPoint("BOTTOMRIGHT", parent, (line < 1 and "TOP" or "BOTTOM") .. (column < 1 and "LEFT" or "RIGHT"),
        column < 1 and size or (column - 2) * size, line < 1 and -size or (2 - line) * size)
      pieces[#pieces + 1] = piece
    end
  end

  return pieces
end

local function write(parent, font, size)
  local text = parent:CreateFontString(nil, "OVERLAY", font)

  text:SetJustifyH("LEFT")

  if size then P.Resize(text, size) end

  return text
end

local function picture(parent, layer, size, file)
  local texture = parent:CreateTexture(nil, layer)

  texture:SetWidth(size)
  texture:SetHeight(size)
  texture:SetTexture(file)

  return texture
end

local function slab(parent, lift)
  local card = CreateFrame("Button", nil, parent)

  card:SetFrameLevel(parent:GetFrameLevel() + (lift or 1))
  card.stock = nine(card, "BACKGROUND", STOCK, 256, 512, 0, 0, 256, 512, 44, 20)
  card.rim = nine(card, "BORDER", RIM, 256, 512, 0, 0, 256, 512, 44, 20)

  function card:Tone(light, gray)
    local r, g, b = GOLD[1] * light, GOLD[2] * light, GOLD[3] * light

    if gray then r, b = g, g end

    hue(self.rim, r, g, b)

    if self.face then
      self.ring:SetVertexColor(r, g, b)
      self.face.icon:SetDesaturated(gray)
      self.face.icon:SetVertexColor(light, light, light)
    end
  end

  card:Tone(1)

  return card
end

local function stone(parent, size, lift)
  local card = slab(parent, lift)

  card.face = P.Face(card, size)
  card.face:SetGameRing(false)
  card.ring = card.face:CreateTexture(nil, "OVERLAY")
  card.ring:SetTexture(ASSETS .. "cache_card_ring")
  card.ring:SetPoint("TOPLEFT", card.face, "TOPLEFT", -3, 3)
  card.ring:SetPoint("BOTTOMRIGHT", card.face, "BOTTOMRIGHT", 3, -3)
  card.name, card.note = write(card, "GameFontNormal"), write(card, "GameFontHighlightSmall")
  card.note:SetTextColor(0.72, 0.66, 0.55)
  card:Tone(1)

  function card:Name(text, wide, large, small)
    local name = self.name

    name:SetWidth(0)
    P.Resize(name, large, MORPHEUS)
    name:SetText(text)

    if name:GetStringWidth() > wide then
      large = small
      P.Resize(name, large)
    end

    local high = (name:GetStringWidth() > wide and 2 or 1) * (large + 1)

    name:SetWidth(wide)
    name:SetHeight(high)

    return high
  end

  function card:Head(icon, text, note, wide, large, small)
    self.face:SetArt(icon)
    self.note:SetText(note)
    self.name:SetPoint("TOPLEFT", self.face, "TOPRIGHT", 9, (self:Name(text, wide, large, small) + 11 - self.face:GetHeight()) / 2)
    self.note:SetPoint("TOPLEFT", self.name, "BOTTOMLEFT", 0, 0)
  end

  function card:Group(group, wide, large, small)
    self:Head(emblem(group), group.text, P.Count("BOARD_CONTRACTS", #group.cards), wide, large, small)
  end

  return card
end

local function square(parent, onClick)
  local button = P.Plate(parent, onClick)

  button:SetWidth(22)
  button:SetHeight(22)
  button:Paint(EDGE, INK, "title")
  button.icon = picture(button, "ARTWORK", 18)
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
  row.tick = P.Tick(row, function() P.Toggle({ row.card }) end)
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

    if card.state then
      self.act.icon:SetTexture(ACTS[card.state] or mark(card))
      self.go.icon:SetDesaturated(self.stone and not self.stone.known)
    else
      self.tick:SetState(inside(card) and "all" or "none")
    end

    self.name:SetText(card.title)

    if card.state == STATE.COMPLETE then self.name:SetTextColor(0.12, 1, 0) else self.name:SetTextColor(1, 1, 1) end

    return self.stone and 52 or 27
  end
end

local function lineOf(parent)
  local line = CreateFrame("Button", nil, parent)

  line.name, line.gains = write(line, "GameFontHighlight"), write(line, "GameFontHighlightSmall")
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
    P.Resize(self.name, big or 11)
    P.Resize(self.gains, big and 11 or 10)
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
  local toggle, text, line = picture(title, "OVERLAY", 14), write(title, "GameFontNormal"), P.Fill(title, "ARTWORK", 1, 1, 1)

  toggle:SetPoint("BOTTOMLEFT", title, "BOTTOMLEFT", 2, 2)
  text:SetPoint("LEFT", toggle, "RIGHT", 3, 0)
  line:SetHeight(1)
  line:SetPoint("LEFT", text, "RIGHT", 8, 0)
  line:SetPoint("RIGHT", title, "RIGHT", -4, 0)
  line:SetGradientAlpha("HORIZONTAL", 1, 0.82, 0, 0.45, 1, 0.82, 0, 0)
  title:SetScript("OnClick", fold)
  title:SetScript("OnEnter", function() text:SetTextColor(1, 1, 1) end)
  title:SetScript("OnLeave", function() text:SetTextColor(1, 0.82, 0) end)

  function title:Fill(item)
    self.key, self.open = item.key, item.open
    sign(toggle, item.open)
    text:SetText(item.text)
  end

  return title
end

local function rowOf(parent)
  local row, cells = CreateFrame("Button", nil, parent), {}

  hue(nine(row, "BACKGROUND", BAND, 256, 32, 2, 1, 165, 27, 9, 9), 0.8, 0.8, 0.8)
  row:SetHighlightTexture([[Interface\QuestFrame\UI-QuestLogTitleHighlight]], "ADD")

  local glow = row:GetHighlightTexture()

  glow:ClearAllPoints()
  glow:SetPoint("TOPLEFT", row, "TOPLEFT", 4, -4)
  glow:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -4, 4)
  glow:SetVertexColor(1, 0.75, 0.2)
  glow:SetAlpha(0.5)
  row.face = P.Face(row, 24)
  row.face:SetPoint("LEFT", row, "LEFT", 9, 0)
  row.name = write(row, "GameFontHighlight")
  row.name:SetPoint("LEFT", row, "LEFT", 40, 0)
  row.name:SetWidth(150)
  row.name:SetHeight(30)

  for i = 1, 4 do
    cells[i] = write(row, "GameFontHighlightSmall")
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

local function tileOf(parent)
  local tile = stone(parent, 32)
  local toggle, lines = picture(tile, "OVERLAY", 14), P.Reel(lineOf, tile)
  local each, gains, rule = write(tile, "GameFontHighlightSmall"), write(tile, "GameFontHighlightSmall"), P.Fill(tile, "ARTWORK", GOLD[1], GOLD[2], GOLD[3], 0.33)

  tile.face:SetPoint("TOPLEFT", tile, "TOPLEFT", 8, -7)
  toggle:SetPoint("TOPRIGHT", tile, "TOPRIGHT", -7, -8)
  each:SetPoint("LEFT", tile, "BOTTOMLEFT", 8, 15)
  each:SetTextColor(0.72, 0.66, 0.55)
  each:SetText(L.BOARD_EACH)
  gains:SetPoint("RIGHT", tile, "BOTTOMRIGHT", -8, 15)
  rule:SetHeight(1)
  rule:SetPoint("BOTTOMLEFT", tile, "BOTTOMLEFT", 8, 26)
  rule:SetPoint("BOTTOMRIGHT", tile, "BOTTOMRIGHT", -8, 26)
  tile:SetScript("OnClick", fold)
  tile:SetScript("OnEnter", function(self) self.name:SetTextColor(1, 1, 1) end)
  tile:SetScript("OnLeave", function(self) self.name:SetTextColor(1, 0.82, 0) end)

  function tile:Fill(item)
    local group, y = item.group, HEAD
    local first = group.cards[1]

    self.key, self.open = group.key, item.open
    self:EnableMouse(item.region)
    self:Group(group, item.region and 109 or 121, 15, 13)
    sign(toggle, item.open)
    P.Shown(toggle, item.region)
    P.Shown(each, item.same)
    P.Shown(gains, item.same)
    P.Shown(rule, item.same)

    if item.same then fit(gains, first.quest, first.trade and first.icon, 12, " ", TILE - 22 - each:GetStringWidth()) end

    lines:Start()

    for i, card in ipairs(item.open and group.cards or {}) do
      local line = lines:Take()

      line:SetPoint("TOPLEFT", self, "TOPLEFT", 8, -y)
      line:SetWidth(TILE - 16)
      line:SetHeight(item.each)
      line:Fill({ card = card, w = TILE - 16, h = item.each, gains = not item.same, rule = i > 1 })
      y = y + item.each + 1
    end

    lines:Finish()
  end

  return tile
end

local function miniOf(view)
  return function(parent)
    local mini = stone(parent, 28)
    local gains, glow = write(mini, "GameFontHighlightSmall"), nine(mini, "HIGHLIGHT", STOCK, 256, 512, 0, 0, 256, 512, 44, 20)

    for _, piece in ipairs(glow) do
      piece:SetBlendMode("ADD")
      piece:SetAlpha(0.8)
    end

    mini.name:SetJustifyH("CENTER")
    mini:SetScript("OnClick", function(self)
      local x, y = self:GetCenter()
      local left, top = view:GetLeft(), view:GetTop()

      view.open, view.from = self.key, { x - left, top - y }
      P.Refresh()
    end)

    function mini:Fill(item)
      local group = item.group
      local empty, small = #group.cards == 0, item.face == 28
      local high = self:Name(group.text, item.w - 8, small and 13 or 15, 12)
      local under = empty and self.note or gains

      self.key = group.key
      self.face:SetSize(item.face)
      self.face:SetArt(emblem(group))
      self.face:SetPoint("TOP", self, "TOP", 0, (item.face + high + 20 - item.h) / 2)
      self.name:SetPoint("TOP", self.face, "BOTTOM", 0, -3)
      under:SetPoint("TOP", self.name, "BOTTOM", 0, -2)
      self.note:SetText(empty and L.BOARD_NOTHING or "")
      fit(gains, P.Total(group.cards), nil, 11, "  ", item.w - 10, 3)
      self:Tone(empty and 0.5 or 1, empty)

      if empty then
        self.name:SetTextColor(0.49, 0.46, 0.42)
        self:Disable()
      else
        self.name:SetTextColor(1, 0.82, 0)
        self:Enable()
      end
    end

    return mini
  end
end

local function bigOf(view)
  local big = stone(view, 40, 6)

  big.face:SetPoint("TOPLEFT", big, "TOPLEFT", 13, -10)
  big.sheet = P.Sheet(big, { line = lineOf })
  big.sheet:SetPoint("TOPLEFT", big, "TOPLEFT", 13, 10 - BIG)
  big.sheet:SetScript("OnMouseWheel", function(self, delta)
    if select(2, self.bar:GetMinMaxValues()) > 0 then self:Wheel(delta) else view:Step(-delta) end
  end)
  big.close = CreateFrame("Button", nil, big, "UIPanelCloseButton")
  big.close:SetPoint("TOPRIGHT", big, "TOPRIGHT", -5, -5)
  big.close:SetScript("OnClick", function()
    view.open = nil
    P.Refresh()
  end)
  P.Hint(big.close, function() return L.BOARD_TURN end)

  function big:Seat(x, y, scale)
    self:SetScale(scale)
    self:SetPoint("CENTER", view, "TOPLEFT", (192 + x) / scale, (y - self.middle) / scale)
  end

  function big:Bare(on)
    for _, part in ipairs({ self.face, self.name, self.note, self.sheet }) do P.Shown(part, not on) end

    P.Shown(self.close, not on and self.closes)
  end

  function big:Fill(group, wide, high, top)
    local rows

    self.middle, self.high = top + high / 2, high
    self:SetWidth(wide)
    self:SetHeight(high)
    self:Group(group, wide - 75 - (self.closes and 30 or 0), 20, 17)
    self.sheet:Place(wide - 18, high - BIG)
    rows = P.List(self.sheet.viewWidth)

    for i, card in ipairs(group.cards) do
      rows:Add("line", max(32, min(50, floor((high - BIG) / #group.cards))), { card = card, big = wide > 310 and 12 or 11, gains = true, rule = i > 1 })
    end

    if self.key ~= group.key then self.sheet:SetOffset(0) end

    self.key = group.key
    self.sheet:Fill(rows, rows.height)
    self:Bare(false)
    self:Seat(0, 0, 1)
  end

  function big:Slide(from)
    P.Ease("boardCard", TURN, function(ease) self:Seat(from * (1 - ease), 0, 0.88 + 0.12 * ease) end)
  end

  function big:Turn(from)
    local wide, high, x, y = self:GetWidth(), self.high, from[1] - 192, self.middle - from[2]

    P.Ease("boardCard", TURN, function(ease, part)
      self:SetWidth(40 + (wide - 40) * ease)
      self:SetHeight(high * (0.35 + 0.65 * ease))
      self:Seat(x * (1 - ease), y * (1 - ease), 1)
      self:Bare(part < 1)
    end)
  end

  return big
end

local function sideOf(view, side)
  local card = stone(view, 36)

  card.face:SetPoint(side, card, side, side == "LEFT" and -1 or 1, 0)
  hue(card.stock, 0.6, 0.6, 0.6)
  card:SetWidth(230)
  card:SetScript("OnClick", function(self) view:Turn(self.key) end)
  card:HookScript("OnEnter", function(self) self:Tone(1) end)
  card:HookScript("OnLeave", function(self) self:Tone(0.6) end)
  P.Hint(card, function(self) return self.label, self.count end)

  function card:Fill(group, high, top)
    self.key, self.label, self.count = group.key, group.text, P.Count("BOARD_CONTRACTS", #group.cards)
    self.face:SetArt(emblem(group))
    self:Tone(0.6)
    self:SetHeight(high - 26)
    self:SetPoint("TOP" .. side, view, "TOPLEFT", side == "LEFT" and 3 or 381, -top - 13)
  end

  return card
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

function LAY.mosaic(_, rows, groups)
  local ends = { 0, 0 }

  for _, group in ipairs(groups) do
    local column, region = ends[2] < ends[1] and 2 or 1, isRegion(group)
    local item = { kind = "tile", group = group, region = region, open = isOpen(group), x = (column - 1) * (TILE + 6), y = ends[column], w = TILE }

    item.same = item.open and alike(group.cards)
    item.each = item.same and 29 or 42
    item.h = item.open and HEAD + #group.cards * (item.each + 1) + 11 + (item.same and 19 or 0) or 47
    rows[#rows + 1], ends[column] = item, ends[column] + item.h + 6
  end

  rows.height = max(ends[1], ends[2]) - 6
end

function LAY.deck(view, _, groups, tab, _, high, top)
  local count = #groups

  view.index = 1

  for i, group in ipairs(groups) do
    if group.key == (C.at[tab] or C.here) then view.index = i end
  end

  for i, side in ipairs({ "LEFT", "RIGHT" }) do
    view.sides[i] = view.sides[i] or sideOf(view, side)

    if count > 2 or i == 2 and count > 1 then
      view.sides[i]:Fill(groups[(view.index + 2 * i - 4) % count + 1], high, top)
      view.sides[i]:Show()
    end
  end

  return groups[view.index], 310
end

function LAY.flip(view, rows, groups, tab, _, high)
  local cells, chosen = groups, S.filter.crafts

  if tab == CRAFT then
    cells = {}

    for _, craft in ipairs(RT.Crafts()) do
      local cell = { key = craft.trade, trade = craft.trade, text = craft.name, cards = {} }

      for _, group in ipairs(groups) do
        if group.key == craft.trade then cell = group end
      end

      if chosen[craft.trade] or not next(chosen) then cells[#cells + 1] = cell end
    end
  end

  local count = #cells
  local columns, long = count > 4 and 3 or 2, count > 9
  local lines = ceil(count / columns)
  local wide = ((long and 362 or 378) - (columns - 1) * 6) / columns
  local each = long and 88 or (high - (lines - 1) * 6) / lines

  for i, group in ipairs(cells) do
    if count == 1 or group.key == view.open then return group, 378, count > 1 end

    local line = floor((i - 1) / columns)

    rows[i] = { kind = "mini", group = group, face = lines == 1 and 64 or lines == 2 and 46 or 28,
      x = (i - 1 - line * columns) * (wide + 6), y = line * (each + 6), w = wide, h = each }
  end

  rows.height = lines * (each + 6) - 6
end

local function kindItems()
  local items, counts = {}, {}

  for _, card in ipairs(RT.AbsentCards()) do counts[card.category] = (counts[card.category] or 0) + 1 end

  for _, each in ipairs(State.CallboardCategories()) do
    local count = counts[each.id] or 0

    if not each.hideEmpty then
      items[#items + 1] = {
        icon = each.icon, empty = count == 0,
        on = function() return C.kind == each.id end,
        any = function() return true end,
        click = function()
          if count > 0 then C.kind = each.id end
        end,
        tip = function() return each.name, P.Count("BOARD_CONTRACTS", count) end,
      }
    end
  end

  return items
end

local function viewOf(parent, lift)
  local view = CreateFrame("Frame", nil, parent)

  view:SetWidth(384)
  view:SetHeight(266)
  view:SetFrameLevel(parent:GetFrameLevel() + (lift or 1))
  view:EnableMouseWheel(true)
  view:SetScript("OnMouseWheel", function(self, delta) self:Step(-delta) end)
  view.sides = {}
  view.strip = P.Strip(view)
  view.strip:SetPoint("TOPLEFT", view, "TOPLEFT", 3, 0)
  view.sheet = P.Sheet(view, { title = titleOf, row = rowOf, tile = tileOf, mini = miniOf(view), empty = P.LIST_ROWS.empty })

  function view:Turn(key)
    for i, group in ipairs(self.groups) do
      if group.key == key and i ~= self.index then
        C.at[self.tab] = key
        self.slide = (i - self.index) % #self.groups <= #self.groups / 2 and 70 or -70
        P.Refresh()
      end
    end
  end

  function view:Step(way)
    local count = self.layout == "deck" and #self.groups or 0

    if count > 1 then self:Turn(self.groups[(self.index - 1 + way) % count + 1].key) end
  end

  function view:Paint(tab, layout, cards)
    local ranged, crafts, counts, kept = isRanged(tab), S.filter.crafts, {}, cards
    local top, high = ranged and 30 or 1, ranged and 229 or 258
    local seen = concat({ tab, layout, C.kind }, "|")
    local rows = P.List(layout == "list" and 354 or 362)

    if tab == CRAFT then
      kept = {}

      for _, card in ipairs(cards) do
        counts[card.trade] = (counts[card.trade] or 0) + 1

        if layout == "deck" or crafts[card.trade] or not next(crafts) then kept[#kept + 1] = card end
      end

      for _, craft in ipairs(RT.Crafts()) do seen = seen .. (crafts[craft.trade] and craft.trade or "") end
    end

    if self.seen ~= seen then
      self.seen, self.open = seen, self.from and self.open or nil
      self.sheet:SetOffset(0)
    end

    self.tab, self.layout, self.groups = tab, layout, groupsOf(tab, kept)

    for _, side in ipairs(self.sides) do side:Hide() end

    local group, wide, closes

    if #kept > 0 then
      group, wide, closes = LAY[layout](self, rows, self.groups, tab, kept, high, top)
    else
      rows:Add("empty", 60, { text = L.BOARD_NOTHING })
    end

    P.Shown(self.strip, ranged)

    if tab == OUT then
      self.strip:Fill(kindItems())
    elseif ranged and layout == "deck" then
      self.strip:Fill(P.CraftItems(counts, group.trade, function(trade) self:Turn(trade) end))
    elseif ranged then
      self.strip:Fill(P.CraftItems(counts))
    end

    P.Shown(self.sheet, not group)

    if group then
      self.big = self.big or bigOf(self)
      self.big.closes = closes
      self.big:Fill(group, wide, high, top)
      self.big:Show()

      if self.slide then self.big:Slide(self.slide) elseif self.from then self.big:Turn(self.from) end
    else
      if self.big then self.big:Hide() end

      self.sheet:SetPoint("TOPLEFT", self, "TOPLEFT", 3, -top)
      self.sheet:Place(378, high + 4)
      self.sheet:Fill(rows, rows.height)
    end

    self.slide, self.from = nil, nil
  end

  return view
end

local function layoutOf(tab)
  local layout = RT.state.layouts[tab]

  return LABELS[layout] and layout or "list"
end

local function dress(frame)
  local tab = CreateFrame("Button", nil, frame)

  window = { frame = frame, tab = tab, tabs = {}, ids = {}, view = viewOf(frame) }
  window.view:SetPoint("TOPLEFT", frame, "TOPLEFT", 15, -123)
  window.medals = P.Medals(frame, 32, 18)
  window.medals:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", -22, 12)

  for i, each in ipairs(State.CallboardCategories()) do window.ids[i] = each.id end

  for _, child in ipairs({ frame:GetChildren() }) do
    if child.ready and child.edge then
      window.tabs[#window.tabs + 1] = child
      child:HookScript("PreClick", function() C.out = nil end)
    end
  end

  tab:SetWidth(26)
  tab:SetHeight(26)
  tab:SetHighlightTexture([[Interface\Buttons\ButtonHilight-Square]], "ADD")
  tab.edge = P.Fill(tab, "BACKGROUND", 1, 0.82, 0)
  tab.edge:SetPoint("TOPLEFT", tab, "TOPLEFT", -1, 1)
  tab.edge:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", 1, -1)
  tab.icon = picture(tab, "ARTWORK", 26, [[Interface\Icons\INV_Scroll_03]])
  tab.icon:SetPoint("CENTER", tab, "CENTER", 0, 0)
  tab.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
  tab:SetScript("OnClick", function()
    PlaySound("igCharacterInfoTab")
    C.out = true
    P.Refresh()
  end)
  P.Hint(tab, function() return L.BOARD_OUT, P.Count("BOARD_CONTRACTS", #RT.AbsentCards()) end)
end

local function light(tab, on)
  tab.icon:SetDesaturated(not on)
  tab.icon:SetAlpha(on and 1 or 0.75)
end

local function chosen()
  local last, name = nil, window.frame.catName

  for i, tab in ipairs(window.tabs) do
    if tab:IsShown() then
      last = tab

      if tab.edge[1]:IsShown() then C.tab = window.ids[i] end

      if C.out then
        light(tab)

        for _, side in ipairs(tab.edge) do side:Hide() end
      end
    end
  end

  light(window.tab, C.out)
  P.Shown(window.tab.edge, C.out)
  window.tab:SetPoint("LEFT", last, "RIGHT", 6, 0)
  name:ClearAllPoints()
  name:SetPoint("LEFT", window.tab, "RIGHT", 8, 0)

  if C.out then name:SetText(L.BOARD_OUT) end

  return C.out and OUT or C.tab
end

local function paintWindow(frame)
  if not window then dress(frame) end

  local tab = chosen()
  local layout, cards = layoutOf(tab), cardsOf(tab)
  local own = tab == OUT or #cards > 0 and (tab == CRAFT or layout ~= "list")

  P.Shown(frame.scroll, not own)
  P.Shown(window.view, own)

  if own then window.view:Paint(tab, layout, cards) end

  window.medals:Fill()
  P.PaintSheet()
end

local function lit(card, on)
  card:Tone(on and 1 or 0.5)

  for _, text in ipairs({ card.name, card.note }) do text:SetAlpha(on and 1 or 0.6) end
end

local function paintPage()
  local tabs, cards = page.tabs, cardsOf(page.tab)

  for i, plaque in ipairs(tabs) do
    plaque:Head(plaque.icon, plaque.label, L[LABELS[layoutOf(plaque.tab)]], 98, 14, 13)
    lit(plaque, plaque.tab == page.tab)
  end

  for i, offer in ipairs(page.offers) do
    offer.view:Paint(page.tab, LAYOUTS[i], cards)
    offer:Lit()
  end
end

local function deal()
  local count = #page.offers
  local whole = DEAL + (count - 1) * WAIT

  P.Ease("boardOffers", whole, function(_, part)
    for i, offer in ipairs(page.offers) do
      local own = max(0, min(1, (part * whole - (i - 1) * WAIT) / DEAL))

      offer:SetWidth(max(40, offer.wide * (1 - (1 - own) ^ 3)))
      P.Shown(offer.name, own == 1)
      P.Shown(offer.view, own == 1)
      P.Shown(offer, own > 0)
    end
  end)
end

local function plaqueOf(tab, icon, label)
  local plaque = stone(page, 38)

  plaque.tab, plaque.icon, plaque.label = tab, icon, label
  plaque.face:SetPoint("LEFT", plaque, "LEFT", 11, 0)
  plaque.note:SetTextColor(1, 1, 1)
  plaque:SetWidth(158)
  plaque:SetHeight(58)
  plaque:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -63 * #page.tabs)
  plaque:SetScript("OnEnter", function(self) lit(self, true) end)
  plaque:SetScript("OnLeave", function(self) lit(self, self.tab == page.tab) end)
  plaque:SetScript("OnClick", function(self)
    if self.tab == page.tab then return end

    PlaySound("igCharacterInfoTab")
    page.tab = self.tab
    P.Refresh()
    P.Guarded(deal)
  end)
  page.tabs[#page.tabs + 1] = plaque
end

local function offerOf(i, wide)
  local offer, layout = slab(page), LAYOUTS[i]
  local cover, shade, shine

  offer.wide = wide
  offer:SetWidth(wide)
  offer:SetHeight(214)
  offer:SetPoint("CENTER", page, "TOPLEFT", 168 + wide / 2 + (i - 1) % 2 * (wide + 8), -107 - floor((i - 1) / 2) * 222)
  offer.name = write(offer, "GameFontNormal")
  P.Resize(offer.name, 17, MORPHEUS)
  offer.name:SetPoint("TOP", offer, "TOP", 0, -9)
  offer.name:SetText(L[LABELS[layout]])
  offer.view = viewOf(offer)
  offer.view:SetScale(0.669)
  offer.view:SetPoint("TOP", offer, "TOP", 0, -49)
  cover = CreateFrame("Button", nil, offer)
  cover:SetAllPoints(offer)
  cover:SetFrameLevel(offer:GetFrameLevel() + 15)
  cover:EnableMouseWheel(true)
  cover:SetScript("OnMouseWheel", function() end)
  shade, shine = P.Fill(cover, "ARTWORK", 0, 0, 0), cover:CreateTexture(nil, "OVERLAY")
  shade:SetPoint("TOPLEFT", cover, "TOPLEFT", 2, -2)
  shade:SetPoint("BOTTOMRIGHT", cover, "BOTTOMRIGHT", -2, 2)
  shine:SetAllPoints(shade)
  shine:SetTexture(ASSETS .. "echo_card_shine")
  shine:SetBlendMode("ADD")
  shine:Hide()

  function offer:Lit(over)
    local on = layoutOf(page.tab) == layout

    self:Tone((on or over) and 1 or 0.5)
    shade:SetAlpha(on and 0 or over and 0.1 or 0.4)
  end

  cover:SetScript("OnEnter", function() offer:Lit(true) end)
  cover:SetScript("OnLeave", function() offer:Lit() end)
  cover:SetScript("OnClick", function()
    if layoutOf(page.tab) == layout then return end

    PlaySound("igMainMenuOptionCheckBoxOn")
    RT.state.layouts[page.tab] = layout
    RT.TouchState()
    P.Refresh()
    P.Ease("boardShine", SHINE, function(_, part)
      shine:SetTexCoord(part * 0.6, part * 0.6 + 0.4, 0, 1)
      P.Shown(shine, part < 1)
    end)
  end)
  page.offers[i] = offer
end

function RT.LayoutsHeight()
  return 436
end

function RT.BuildLayouts(parent, width)
  if page then return page end

  page = CreateFrame("Frame", nil, parent)
  page.tab, page.tabs, page.offers = CRAFT, {}, {}

  for _, each in ipairs(State.CallboardCategories()) do
    if not each.hideEmpty then plaqueOf(each.id, each.icon, each.name) end
  end

  plaqueOf(OUT, [[Interface\Icons\INV_Scroll_03]], L.BOARD_OUT)

  for i in ipairs(LAYOUTS) do offerOf(i, floor((width - 176) / 2)) end

  page:SetScript("OnShow", P.Refresh)
  P.Refresh()

  return page
end

function P.CompactWindow()
  return Ebonhold.Frame(WINDOW)
end

function P.PaintCompact()
  local frame = P.CompactWindow()
  local open, options = RT.FrameIsVisibleOrShown(frame), page and page:IsVisible()

  if not open and not options then return end

  inside, C.here = RT.InContent(), RT.PlayerPlace() or C.here

  if open then paintWindow(frame) end

  if options then paintPage() end
end

function P.LeaveCompact()
  if not window then return end

  window.frame.scroll:Show()
  window.view:Hide()
  window.tab:Hide()
  window.medals:Hide()
end

RT.api:On("CALLBOARD_COMPACT_REFRESHED", function()
  if not P.broken then P.Guarded(P.PaintCompact) end
end)
