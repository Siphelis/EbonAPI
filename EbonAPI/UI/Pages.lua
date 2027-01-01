EbonAPI = EbonAPI or {}
EbonAPI.Pages = {}

local Bricks, Cards, DB, L, Lib = EbonAPI.Bricks, EbonAPI.Cards, EbonAPI.DB, EbonAPI.L, EbonAPI.Lib
local Options, Pages, Parameters, Skins, Tip, Window = EbonAPI.Options, EbonAPI.Pages, EbonAPI.Parameters, EbonAPI.Skins, EbonAPI.Tip, EbonAPI.Window

local S = Skins.value
local ipairs, pairs, type, tostring = ipairs, pairs, type, tostring
local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local concat, format, insert = table.concat, string.format, table.insert

local OWNER = "EbonAPI"
local WIDE, HIGH, MOST, LEFT, TOP = 964, 536, 650, 24, 62
local GAP, PACE, GLIDE, SPREAD, LONG = 8, 128, 0.22, 26, 22
local CHECK = "|TInterface\\Buttons\\UI-CheckBox-Check:14:14|t"
local CONTROL = { toggle = true, range = true, select = true, color = true, input = true }
local FIELD = { range = 40, input = 70 }
local BESIDE = { row = 27, select = 170, bar = 200, button = 170 }
local LOOK = {
  mosaic = { row = 27, select = 124, bar = 84, room = 375 },
  wide = { row = 27, select = 124, bar = 100, room = 375, columns = 3, side = 400, gap = SPREAD, button = 170, beside = BESIDE },
  deck = { row = 30, select = 170, bar = 130, room = 292 },
  flip = { row = 27, select = 124, bar = 84, room = 316 },
  broad = { row = 27, select = 124, bar = 84, room = 316, columns = 2, side = 303, gap = 6, beside = { row = 27, select = 78, bar = 78 } },
}

local host = setmetatable({ addonName = OWNER }, { __index = EbonAPI.Handle })
local ease = Cards.ease(host, Lib.safeCall)
local view, canvas, icons, tabs, medals, stones, crowns, ribbon, here
local boards, fronts, sections = {}, {}, {}
local outW, outH = WIDE, HIGH

function Pages.on()
  return S("nav.place") == "TABS" and Skins.origin("nav.place") == Skins.active()
end

function Pages.side()
  return Parameters.player("tabs") or Pages.on() and "RIGHT" or Parameters.value(nil, "tabs")
end

function Pages.size()
  return outW, outH, here and here.node.option.room
end

local function layouts()
  local account = DB.shared().account

  account.pageLayouts = account.pageLayouts or {}

  return account.pageLayouts
end

local function pagesOf()
  local list = {}

  for _, owner in ipairs(Options.owners()) do
    local root = Options.root(owner)

    local function add(node, key)
      list[#list + 1] = {
        id = key and owner .. "/" .. key or owner, owner = owner, key = key, node = node, label = Options.name(node),
        icon = Lib.icon(node.option.icon) or Window.icon(owner), tool = node.option.place == "tool",
      }
    end

    for _, node in ipairs(Options.children(root)) do
      if node.option.place == "tab" or node.option.place == "tool" then add(node, node.key) end
    end

    add(root)
  end

  return list
end

local function pageAt(list, owner, key)
  local found

  for _, page in ipairs(list) do
    if page.owner == owner and (page.key == key or not page.key and not found) then found = page end
  end

  return found
end

local function blockOf(page, node, nodes, section, whole)
  local option = node.option
  local halved = node.parent and node.parent.option.columns == 2 and option.width ~= "full"
  local each = {
    key = page.id .. "/" .. concat(node.path, "."), node = node, section = section, text = Options.name(node),
    icon = Lib.icon(option.icon) or page.icon, wide = option.wide, columns = option.columns,
    column = halved and (option.column or 1), all = {}, nodes = {},
  }

  for _, child in ipairs(nodes) do
    local own = child.option

    if own.signs then
      each.signs = child
    elseif whole or not (own.tuck and Options.isDisabled(child)) then
      each.all[#each.all + 1] = child

      if own.note then each.note = Options.name(child) else each.nodes[#each.nodes + 1] = child end
    end
  end

  return each
end

local function blocksOf(page, whole)
  local blocks = {}

  local function walk(node, section, deep)
    local loose, at = {}, nil

    for _, child in ipairs(Options.children(node)) do
      local option = child.option

      if option.type ~= "group" then
        at = at or #blocks + 1
        loose[#loose + 1] = child
      elseif option.banner then
        page.banner = child
      elseif option.inline or deep then
        blocks[#blocks + 1] = blockOf(page, child, Options.children(child), section, whole)
      elseif option.place ~= "tab" and option.place ~= "tool" then
        walk(child, option.place == "section" and child or section, true)
      end
    end

    if at then insert(blocks, at, blockOf(page, node, loose, section, whole)) end
  end

  walk(page.node, nil, page.key ~= nil)

  return blocks
end

local function holds(node, words)
  if Options.matches(node, words) then return true end

  for _, child in ipairs(Options.children(node)) do
    if holds(child, words) then return true end
  end

  return false
end

local function search(list, query)
  local words, blocks = Options.words(query), {}

  for _, page in ipairs(list) do
    for _, each in ipairs(page.tool and {} or blocksOf(page, true)) do
      if not Options.matches(each.node, words) then
        local kept = {}

        for _, node in ipairs(each.nodes) do
          if holds(node, words) then kept[#kept + 1] = node end
        end

        each.nodes, each.wide = kept, nil
      end

      each.note = page.label

      if #each.nodes > 0 then blocks[#blocks + 1] = each end
    end
  end

  return blocks
end

local function valueOf(node)
  local kind, value = node.option.type, Options.get(node)

  if kind == "toggle" then return value and VIDEO_OPTIONS_ENABLED or VIDEO_OPTIONS_DISABLED end

  if kind == "range" then
    return node.option.isPercent and format(L.NUMBER_PERCENT, floor(value * 100 + 0.5)) or tostring(floor(value * 100 + 0.5) / 100)
  end

  for _, item in ipairs(kind == "select" and Options.values(node) or {}) do
    if item.key == value then return item.text end
  end
end

local function ruleOf(parent)
  local rule = Cards.picture(parent, "ARTWORK", 1, Bricks.media("solid"))

  rule:SetVertexColor(0.86, 0.68, 0.36, 0.15)

  return rule
end

local function bandOf(widget, kind)
  local band = Cards.picture(widget, "BACKGROUND", 1, Bricks.media("solid"))

  band:SetVertexColor(1, 0.75, 0.2, 0.09)
  band:SetAllPoints(widget)
  band:Hide()
  widget:EnableMouse(true)
  widget:HookScript("OnEnter", function(self)
    band:Show()

    if kind ~= "toggle" and kind ~= "color" then Bricks.enterTip(self) end
  end)
  widget:HookScript("OnLeave", function()
    band:Hide()

    if kind ~= "toggle" and kind ~= "color" then Bricks.hideTip() end
  end)

  return band
end

local function seat(widget, kind, wide, look, add)
  local label = widget.label or widget.title
  local control = widget.box or widget.chip or widget.field or widget.button or widget.edit
  local size, room, long = FIELD[kind] or look[kind], wide - 11, false

  widget.band = widget.band or bandOf(widget, kind)
  widget:SetScript("OnSizeChanged", nil)
  widget:SetWidth(wide)

  for _, item in ipairs(kind == "select" and widget.items or {}) do long = long or strlenutf8(item.text) > LONG end

  control:ClearAllPoints()

  if size then control:SetWidth(long and wide or size) end

  if widget.slider then
    widget.slider:ClearAllPoints()
    widget.slider:SetPoint("RIGHT", control, "LEFT", -12, 0)
    widget.slider:SetWidth(look.bar)
    widget.low:Hide()
    widget.high:Hide()
    room = room - look.bar - 12
  end

  Bricks.font(label, "normal")
  Bricks.paint(label, "SetTextColor", "text")
  label:SetJustifyH("LEFT")
  label:SetWordWrap(true)
  label:ClearAllPoints()
  label:SetWidth(long and room or room - control:GetWidth())
  label:SetHeight(0)

  local high = ceil(label:GetStringHeight())

  if long then
    label:SetPoint("TOPLEFT", widget, "TOPLEFT", 3, -5 - add / 2)
    control:SetPoint("TOPLEFT", label, "BOTTOMLEFT", -3, -4)
    high = high + control:GetHeight() + 13
  else
    label:SetPoint("LEFT", widget, "LEFT", 3, 0)
    control:SetPoint("RIGHT", widget, "RIGHT", 0, 0)
    high = max(look.row, high + 8)
  end

  widget:SetHeight(high + add)

  return high + add
end

local lay

local function fill(parent, ...)
  parent.rules = parent.rules or Cards.reel(ruleOf, parent)
  parent.rules:Start()

  if parent.aside then parent.aside:Hide() end

  local height, lines = lay(parent, ...)

  parent.rules:Finish()

  return height, lines
end

local function drawn(parent, node, rest, left, top, wide, look)
  local height = node.option.height

  local function tall(width)
    return type(height) == "function" and height(width) or height
  end

  local beside = look.side and tall(look.side) > 200
  local span = beside and look.side or wide
  local width = span

  while tall(width) > look.room and width > 100 do width = width - 10 end

  local high, widget = tall(width), Window.build(node, parent, width, view.lined)

  if widget then widget:SetPoint("TOPLEFT", parent, "TOPLEFT", left + (span - width) / 2, -top) end

  if not beside then return top + high, false end

  local aside = parent.aside or CreateFrame("Frame", nil, parent)

  parent.aside = aside
  aside:SetWidth(wide - span - look.gap)

  local other = fill(aside, rest, 0, 0, aside:GetWidth(), look.beside, 0)

  aside:SetHeight(max(1, other))
  aside:SetPoint("TOPLEFT", parent, "TOPLEFT", left + span + look.gap, -top - max(0, high - other) / 2)
  aside:Show()

  return top + max(high, other), true
end

lay = function(parent, nodes, left, top, wide, look, add)
  local count, buttons = look.columns or 1, {}
  local cell = (wide - (count - 1) * SPREAD) / count
  local y, column, tall, lines, bare = top, 0, 0, 0, true

  local function rule(x, width)
    if bare then return end

    local line = parent.rules:Take()

    line:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    line:SetWidth(width)
  end

  local function turn()
    if column > 0 then y, column, tall, lines, bare = y + tall, 0, 0, lines + 1, false end
  end

  for i, node in ipairs(nodes) do
    local kind = node.option.type

    if kind == "execute" then
      buttons[#buttons + 1] = node
    elseif CONTROL[kind] and not node.option.multiline then
      if column == count then turn() end

      local widget, x = Window.build(node, parent, cell, view.lined), left + column * (cell + SPREAD)

      if widget then
        widget:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
        rule(x, cell)
        tall = max(tall, seat(widget, kind, cell, look, add))
        column = column + 1
      end
    else
      turn()

      if kind == "frame" then
        local ended

        y, ended = drawn(parent, node, { unpack(nodes, i + 1) }, left, y, wide, look)
        bare = true

        if ended then return y, 0 end
      elseif kind == "group" then
        local title, more = view.lined.header:acquire(parent), nil

        title:SetWidth(wide)
        title:SetLabel(Options.name(node))
        title:SetPoint("TOPLEFT", parent, "TOPLEFT", left, -y)
        y, more = lay(parent, Options.children(node), left, y + title:GetHeight(), wide, look, add)
        lines, bare = lines + more, false
      else
        local widget, _, high = Window.build(node, parent, wide - 6, view.lined)

        if widget then
          widget:SetPoint("TOPLEFT", parent, "TOPLEFT", left + 3, -y - 4)
          y, bare = y + high + 8, false
        end
      end
    end
  end

  turn()

  if #buttons > 0 then
    local width, need, across, made = look.button or (wide - 5) / 2, 0, 2, {}

    rule(left, wide)
    y = y + (bare and 0 or 6)

    for _, node in ipairs(buttons) do
      local widget = Window.build(node, parent, wide, view.lined)

      made[#made + 1] = widget

      if widget then need = max(need, widget:TextWidth()) end
    end

    if look.button then
      width = max(width, need)
    elseif need > width then
      across = 1
    end

    for i, widget in ipairs(made) do
      local col = (i - 1) % across
      local last = col == across - 1 or i == #made

      widget:SetWidth(not look.button and last and col == 0 and wide or width)
      widget:SetPoint("TOPLEFT", parent, "TOPLEFT", left + col * (width + 5), -y)

      if last then y = y + S("widgets.execute.height") + (i < #made and 5 or 0) end
    end
  end

  return y, lines
end

local function crownOf(parent)
  local crown = Cards.icons(parent, 22, 20, 14, function(id, item) Window.apply(item.node, id) end)
  local show = crown.Fill

  function crown:Fill(each)
    local node, items = each.signs, {}

    for i, item in ipairs(node and Options.values(node) or {}) do
      items[i] = {
        id = item.key, sign = node.option.signs[item.key], node = node,
        tip = function() return item.text, Options.desc(node) end,
      }
    end

    show(self, items, node and Options.get(node))
  end

  return crown
end

local function crowned(card, right)
  card.crown = crownOf(card)
  card.crown:SetPoint("TOPRIGHT", card, "TOPRIGHT", -right, -13)
end

local function stoneOf(parent)
  local card = Cards.stone(OWNER, parent, 32)

  card.face:SetPoint("TOPLEFT", card, "TOPLEFT", 8, -7)
  crowned(card, 10)

  return card
end

local function dressed(card, each, wide, look)
  card:SetWidth(wide)
  card:Group(each, wide - 57 - (each.signs and 56 or 0), 15, 14)
  card:SetHeight(fill(card, each.nodes, 8, 45, wide - 16, look, 0) + 8)
end

local function sumOf(mini, item)
  local each, parts, colors, checks, ticked, first = item.group, {}, {}, 0, 0, nil
  local sum = each.node.option.sum

  if sum or each.note then
    parts[1] = sum and sum() or each.note
  else
    for _, node in ipairs(each.nodes) do
      local kind = node.option.type

      if kind == "toggle" then
        checks, ticked = checks + 1, ticked + (Options.get(node) and 1 or 0)
      elseif kind == "color" then
        colors[#colors + 1] = node
      elseif CONTROL[kind] then
        first = first or valueOf(node)
      end
    end

    if checks > 0 then parts[1] = format("%s %d / %d", CHECK, ticked, checks) end

    if first and (checks == 0 or #colors == 0) then parts[#parts + 1] = first end
  end

  mini.dots:Start()
  mini.sum:SetWidth(0)
  mini.sum:SetText(concat(parts, "   "))

  local dots = #colors * 13
  local wide = min(mini.sum:GetStringWidth(), item.w - 12 - dots)
  local left = -(wide + dots + (#parts > 0 and dots > 0 and 10 or 0)) / 2

  mini.sum:SetWidth(max(1, wide))
  mini.sum:SetHeight(14)
  mini.sum:ClearAllPoints()
  mini.sum:SetPoint("TOPLEFT", mini.name, "BOTTOM", left, -2)

  for i, node in ipairs(colors) do
    local dot, r, g, b = mini.dots:Take(), Options.get(node)

    dot:SetVertexColor(r, g, b)
    dot:SetPoint("TOPRIGHT", mini.name, "BOTTOM", -left - (#colors - i) * 13, -3)
  end

  mini.dots:Finish()
end

local function saying(mini)
  local lines = {}

  for _, node in ipairs(mini.group.nodes) do
    local value = CONTROL[node.option.type] and valueOf(node)

    if value then lines[#lines + 1] = format("%s: %s", Options.name(node), value) end
  end

  return mini.group.text, concat(lines, "\n")
end

local function dotOf(parent)
  return Cards.picture(parent, "OVERLAY", 11, Bricks.media("solid"))
end

local BOARD = {}

BOARD.deck = {
  owner = OWNER, wide = WIDE, high = HIGH, face = 44, left = 18, top = 14, room = 89,
  side = { face = 46, wide = 300, named = 112, at = 61, edge = 3, inset = 16 },
  ease = ease, refresh = Window.render,
  turn = function(self, key) fronts[self.page] = key end,
  build = function(big)
    local sheet = Bricks.create("scroll", big)

    sheet:SetPoint("TOPLEFT", big, "TOPLEFT", 18, -64)
    sheet:SetPoint("BOTTOMRIGHT", big, "BOTTOMRIGHT", -3, 12)
    crowned(big, 18)

    return sheet
  end,
  fill = function(self, each, wide, high)
    local sheet = self.sheet

    sheet:SetView(wide - 36, high - 76)
    sheet:SetContentHeight(fill(sheet.child, each.nodes, 0, 0, wide - 36, LOOK.deck, 0))
    sheet:EnableMouseWheel(sheet.contentHeight > sheet.viewHeight)

    if sheet.key ~= each.key then sheet:SetOffset(0) end

    sheet.key = each.key
  end,
}

BOARD.flip = {
  owner = OWNER, wide = WIDE, high = HIGH, face = 32, left = 8, top = 7, room = 57, large = 15, small = 14,
  ease = ease, refresh = Window.render, sum = sumOf,
  wheel = function(delta) view.scroll:Wheel(delta) end,
  build = function(big)
    local sheet = CreateFrame("Frame", nil, big)

    sheet:SetAllPoints(big)
    crowned(big, 38)

    return sheet
  end,
  fill = function(self, each, wide)
    local look = boards.flip.cells > 2 and LOOK.broad or LOOK.flip
    local high, lines = fill(self.sheet, each.nodes, 8, 45, wide - 16, look, 0)
    local full = max(high + 8, max(1, floor((high + 8 + GAP) / PACE + 0.5)) * PACE - GAP)

    if lines > 0 and full > high + 8 then
      Window.release(view.lined)
      fill(self.sheet, each.nodes, 8, 45, wide - 16, look, (full - high - 8) / lines)
    end

    return full
  end,
  seat = function(self, _, _, high)
    self.rows = floor((high + GAP) / PACE)
    self.row = max(0, min(floor((self.index - 1) / self.count), self.fits - self.rows))
    self.grown = (high + GAP) / self.rows

    return self.column * self.pace, self.row * PACE
  end,
}

local function boardOf(name, top, wide, high)
  local board = boards[name] or Cards.view(canvas, BOARD[name])

  boards[name], board.wide = board, wide
  board:SetWidth(wide)
  board:SetHeight(high)
  board:SetPoint("TOPLEFT", canvas, "TOPLEFT", 0, -top)
  board:Show()

  return board
end

local DRAW = {}

local function cut(page, top, wide)
  local list, kept, chosen = {}, {}, sections[page.id]

  for _, each in ipairs(page.blocks) do
    if each.section and (#list == 0 or list[#list].key ~= each.section.key) then list[#list + 1] = each.section end
  end

  if #list < 2 then return page.blocks, top end

  chosen = chosen or list[1].key

  for i, node in ipairs(list) do
    local tab = view.lined.tab:acquire(canvas)

    tab:SetLabel(Options.name(node))
    tab:SetWidth((wide - 10) / 2)
    tab:SetHeight(22)
    tab:SetPoint("TOPLEFT", canvas, "TOPLEFT", (i - 1) % 2 * (wide + 10) / 2, -top - floor((i - 1) / 2) * 24)
    tab:SetSelected(node.key == chosen)
    tab.onClick = function()
      sections[page.id] = node.key
      view.scroll:SetOffset(0)
      Window.render()
    end
  end

  for _, each in ipairs(page.blocks) do
    if not each.section or each.section.key == chosen then kept[#kept + 1] = each end
  end

  return kept, top + ceil(#list / 2) * 24 + 8
end

function DRAW.list(page, top, wide)
  local blocks, from = cut(page, top, wide)
  local gap, ends = S("page.gap.x"), { from, from }

  for _, each in ipairs(blocks) do
    local width, x, y = wide, 0, max(ends[1], ends[2])

    if each.column then
      width = (wide - gap) / 2
      x, y = (each.column - 1) * (width + gap), ends[each.column]
    end

    local bottom = y + Window.placeGroup(each.text, each.all, canvas, x, y, width, view.pools, each.columns) + S("page.gap.y")

    if each.signs then
      local crown = crowns:Take()

      crown:Fill(each)
      crown:SetPoint("TOPRIGHT", canvas, "TOPLEFT", x + width - 8, 4 - y)
    end

    if each.column then ends[each.column] = bottom else ends[1], ends[2] = bottom, bottom end
  end

  return max(ends[1], ends[2])
end

function DRAW.mosaic(page, top, wide)
  local items, broad = {}, {}

  for _, each in ipairs(page.blocks) do
    if each.wide then broad[#broad + 1] = each else items[#items + 1] = { group = each } end
  end

  local count = max(1, min(#items, floor(wide / 290)))
  local pace = (wide + GAP) / count

  for _, item in ipairs(items) do
    item.card = stones:Take()
    dressed(item.card, item.group, pace - GAP, LOOK.mosaic)
    item.h = item.card:GetHeight()
    item.weight = item.h
  end

  Cards.columns(items, count, pace, GAP)

  local y = top + Cards.stack(items, GAP) + (#items > 0 and GAP or 0)

  for _, item in ipairs(items) do item.card:SetPoint("TOPLEFT", canvas, "TOPLEFT", item.x, -top - item.y) end

  for _, each in ipairs(broad) do
    local card = stones:Take()

    dressed(card, each, wide, LOOK.wide)
    card:SetPoint("TOPLEFT", canvas, "TOPLEFT", 0, -y)
    y = y + card:GetHeight() + GAP
  end

  return y - GAP
end

function DRAW.deck(page, top, wide, high)
  local board = boardOf("deck", top, wide, high - top)

  board.layout, board.groups, board.page = "deck", page.blocks, page.id

  for _, side in ipairs(board.sides) do side:Hide() end

  board:Front(board:Around(fronts[page.id], high - top, 0), min(456, wide - 230), high - top, 0)

  return high
end

function DRAW.flip(page, top, wide, high)
  local board, open = boardOf("flip", top, wide, high - top), nil
  local count = floor((wide + GAP) / 178)
  local pace = (wide + GAP) / count
  local was, places, moved = board.places or {}, {}, false

  board.minis = board.minis or Cards.reel(function(parent)
    local mini = Cards.mini(parent, board)

    mini.dots = Cards.reel(dotOf, mini)

    return Tip.bind(mini, Bricks.tipOf(saying))
  end, board)

  for i, each in ipairs(page.blocks) do
    if each.key == board.open then
      local lines = 0

      for _, node in ipairs(each.nodes) do lines = lines + (CONTROL[node.option.type] and 1 or 0) end

      open, board.index, board.cells = each, i, min(count, (each.wide or lines > 7) and 3 or 2)
      board.column = min((i - 1) % count, count - board.cells)
    end
  end

  board.count, board.pace, board.fits = count, pace, floor((high - top + GAP) / PACE)
  board:Front(open, open and board.cells * pace - GAP, high, 0, true)

  local row, column, from, to = 0, -1, open and board.row or 0, open and board.row + board.rows or 0
  local grown, bottom = open and board.grown or PACE, open and board.row * PACE + board.rows * board.grown or 0

  host:Untick("pageGlide")
  board.minis:Start()

  for _, each in ipairs(page.blocks) do
    if each ~= open then
      repeat
        column = column + 1

        if column == count then row, column = row + 1, 0 end
      until not (row >= from and row < to and column >= board.column and column < board.column + board.cells)

      local inside = row >= from and row < to
      local spot = {
        mini = board.minis:Take(), x = column * pace,
        y = row * PACE + max(0, min(row, to) - from) * (grown - PACE),
      }

      spot.mini:Fill({ group = each, face = 42, large = 14, w = pace - GAP, h = (inside and grown or PACE) - GAP })
      spot.mini:SetWidth(pace - GAP)
      spot.mini:SetHeight((inside and grown or PACE) - GAP)
      places[each.key] = spot
      spot.from = was[each.key] or spot
      moved = moved or spot.from.x ~= spot.x or spot.from.y ~= spot.y
      bottom = max(bottom, spot.y + (inside and grown or PACE))
    end
  end

  board.minis:Finish()
  board.places = places
  board:SetHeight(max(1, bottom - GAP))

  local function put(part)
    for _, spot in pairs(places) do
      spot.mini:SetPoint("TOPLEFT", board, "TOPLEFT", spot.from.x + (spot.x - spot.from.x) * part, -spot.from.y - (spot.y - spot.from.y) * part)
    end
  end

  if moved then ease("pageGlide", GLIDE, put) else put(1) end

  return top + bottom - GAP
end

local function announce(node, wide)
  if ribbon then Lib.setShown(ribbon, node) end

  if not node then return 0 end

  if not ribbon then
    ribbon = CreateFrame("Frame", nil, canvas)
    ribbon:SetHeight(34)
    ribbon:SetPoint("TOPLEFT", canvas, "TOPLEFT", 0, 0)
    ribbon.text = Cards.write(ribbon, "GameFontHighlight")
    ribbon.text:SetPoint("LEFT", ribbon, "LEFT", 10, 0)
    Bricks.frame(ribbon, "small", "bgSoft", "focus")
  end

  ribbon:SetWidth(wide)
  ribbon.text:SetText(Options.name(node))

  for _, each in ipairs(Options.children(node)) do
    local button = Window.build(each, ribbon, wide / 3, view.pools)

    if button then button:SetPoint("RIGHT", ribbon, "RIGHT", -8, 0) end
  end

  return 43
end

local function reset()
  view.scroll:SetOffset(0)

  if boards.flip then boards.flip.open, boards.flip.places = nil, nil end
end

local function choose(id)
  layouts()[here.id] = id
  reset()
  Window.render()
end

local function medalOf(parent)
  local medal = Cards.face(OWNER, parent, 34)
  local glow, hole = Cards.picture(medal, "BACKGROUND", 48, Bricks.media("circle")), Cards.picture(medal, "BORDER", 44, Bricks.media("circle"))

  glow:SetVertexColor(1, 0.82, 0)
  hole:SetVertexColor(0, 0, 0)

  for _, disc in ipairs({ glow, hole }) do disc:SetPoint("CENTER", medal, "CENTER", 0, 0) end

  medal:SetGameRing(true)
  Cards.press(medal, 34, function()
    return medal.page.label, Options.desc(medal.page.node)
  end, function()
    PlaySound("igMainMenuOptionCheckBoxOn")
    Window.select(medal.page.owner, medal.page.key)
  end)

  function medal:Fill(page, on)
    self.page = page
    self:SetArt(page.icon)
    Lib.setShown(glow, on)
    Lib.setShown(hole, on)
  end

  return medal
end

local function fit(page, height)
  local w, h = view.childWidth + 60, page.tool and min(MOST, height + 84) or HIGH

  if w ~= outW or h ~= outH then
    local main, side = view.frame:GetParent(), Pages.side()
    local x, y = side == "LEFT" and main:GetLeft() or main:GetRight(), main:GetTop()

    outW, outH = w, h
    Window.arrange()

    if x then
      main:ClearAllPoints()
      main:SetPoint("TOP" .. side, UIParent, "BOTTOMLEFT", x, y)
    end
  end

  if page.tool then view.scroll:SetView(view.childWidth, outH - 84) end
end

function Pages.hold(host, tall)
  local head = CreateFrame("Frame", nil, view and view.frame or host)

  head:SetWidth(1)
  head:SetHeight(tall)
  head:SetPoint("TOPRIGHT", head:GetParent(), "TOPRIGHT", view and -32 or 0, view and -30 or 0)

  if not view then return head, tall + S("kit.gap") end

  hooksecurefunc(host, "Show", function() head:Show() end)
  hooksecurefunc(host, "Hide", function() head:Hide() end)
  host:HookScript("OnSizeChanged", function()
    if not host:IsVisible() then return end

    fit(here, host:GetHeight())
    view.scroll:SetContentHeight(host:GetHeight())
  end)

  return head, 0
end

local function around(list, found)
  local row, side, sign = {}, "RIGHT", 1

  if Pages.side() == "LEFT" then side, sign = "LEFT", -1 end

  medals:Start()

  for _, page in ipairs(list) do
    page.on = page == here and not found

    if page.tool then
      local medal = medals:Take()

      medal:Fill(page, page.on)
      medal:ClearAllPoints()
      medal:SetPoint("TOP", view.frame, "TOP" .. side, sign * 25, 12 - 52 * medals.count)
    else
      row[#row + 1] = page
    end
  end

  medals:Finish()
  tabs:Fill(row, outW - 52, 0, 0)
end

function Pages.attach(main, own, searchBox)
  local frame = own.frame
  local strip = CreateFrame("Frame", nil, frame)

  view, canvas = own, own.scroll.child
  view.lined = Window.pools(view)
  view.lined.tab = Bricks.slotPool("tab")
  view.search = searchBox
  view.scrollLeft, view.pageTop = LEFT, TOP
  view.visibleHeight = HIGH - 84

  if view.background then view.background:Hide() end

  view.desc:Hide()
  view.title:ClearAllPoints()
  view.title:SetPoint("TOPLEFT", frame, "TOPLEFT", LEFT, -32)
  view.title:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -320, -32)
  view.scroll:ClearAllPoints()
  view.scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -20, 22)
  frame:SetParent(main)
  frame:SetAllPoints(main)
  searchBox:SetParent(frame)
  searchBox:ClearAllPoints()
  searchBox:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -32, -32)

  icons = Cards.icons(frame, 22, 20, 14, choose)
  icons:SetPoint("RIGHT", searchBox, "LEFT", -18, 0)
  strip:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 26, 7)
  strip:SetWidth(1)
  strip:SetHeight(1)
  tabs = Cards.tabs(OWNER, strip, function(page)
    local desc = Options.desc(page.node)

    return desc and page.label, desc
  end, function(page) Window.select(page.owner, page.key) end)
  medals = Cards.reel(medalOf, frame)
  crowns = Cards.reel(crownOf, canvas)
  stones = Cards.reel(stoneOf, canvas)
end

function Pages.paint(query)
  local list, found = pagesOf(), query ~= ""
  local page = pageAt(list, Window.shown())

  if here and here.id ~= page.id then reset() end

  here = page
  view.childWidth = not found and page.node.option.room or WIDE - 60
  Window.surround(view, not found and page.node)

  if found then
    page = { id = "?", label = format(L.UI_SEARCH_RESULTS, query), blocks = search(list, query) }
  else
    page.blocks = page.tool and {} or blocksOf(page)
  end

  view.title:SetText(page.label)
  Lib.setShown(view.search, not page.tool or found)
  Lib.setShown(icons, not found and #page.blocks > 1)
  stones:Start()
  crowns:Start()

  for _, board in pairs(boards) do board:Hide() end

  local layout = found and "mosaic" or #page.blocks > 1 and layouts()[page.id] or "list"
  local wide, high = view.scroll.viewWidth, view.scroll.viewHeight
  local top, height = announce(page.banner, wide), 0

  if #page.blocks > 1 then icons:Fill(Cards.LAYOUTS, layout) end

  if #page.blocks > 0 then
    height = DRAW[layout](page, top, wide, high)
  elseif found then
    local text = view.lined.description:acquire(canvas)

    height = text:SetContent(format(L.UI_SEARCH_NONE, query), wide, "medium")
    text:SetPoint("TOPLEFT", canvas, "TOPLEFT", 0, 0)
  else
    height = top + Window.layoutList(Options.children(page.node), canvas, 0, top, wide, false, view.pools)
  end

  stones:Finish()
  crowns:Finish()
  fit(page, height)
  around(list, found)

  return height
end
