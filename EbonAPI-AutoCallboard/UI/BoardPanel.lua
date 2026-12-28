local Core = AutoCallboardCore
local Skin = AutoCallboardSkin
local L = AutoCallboardLocale
local RT = AutoCallboardRuntime

local Bricks, Ebonhold, Format, Lib, Palette = EbonAPI.Bricks, EbonAPI.Ebonhold, EbonAPI.Format, EbonAPI.Lib, EbonAPI.Palette
local fold = EbonAPI.SavesData.fold
local P = RT.BoardPanel
local S = P.state
local STATE = Core.STATE

local ipairs, pairs, next, tonumber, concat, sort = ipairs, pairs, next, tonumber, table.concat, table.sort
local format, max = string.format, math.max

local WIDE, HIGH = P.WIDE, P.HIGH
local BAR = 36
local SIDE = 326
local DECOR = 150
local FOOT = 40
local HEAD = 62
local FIELD = Bricks.value("widgets.input.field")
local ABOVE = Bricks.value("widgets.input.top")

local page, before
local bar, map, room, list, side, foot = {}, nil, nil, nil, {}, {}

function P.Break(err)
  if P.broken then return end

  P.broken = true
  Lib.report(err)

  for _, id in ipairs({ "mapZoom", "boardDrag", "boardCard", "boardOffers", "boardShine" }) do RT.api:Untick(id) end

  P.LeaveCompact()

  if P.sheet then P.sheet:Hide() end

  if foot.frame then foot.frame:Hide() end

  if page then page:Release() end
end

function P.Button(parent, text, onClick, width)
  local button = Skin.MakeButton(parent, { text = text, width = width, onClick = function(self) P.Guarded(onClick, self) end })

  P.Hint(button, function(self) return self.tipLabel end)

  return button
end

function P.Room()
  return max(0, MAX_QUESTLOG_QUESTS - select(2, GetNumQuestLogEntries()))
end

local function repaint()
  if P.broken then return end

  if page and page:IsVisible() then P.Guarded(P.Paint) end

  P.Guarded(P.PaintCompact)
end

function P.Refresh()
  RT.api:After("boardPanel", 0.01, repaint)
end

function P.Light(card)
  if card and P.dragged then return end

  map:Light(card)
end

function P.Toggle(cards)
  local free = #cards > 1 and P.Free(cards) or cards

  RT.SetContent(free, P.StateOf(free, RT.InContent()) ~= "all")
end

function P.GoTo(area)
  S.area, S.lfg, S.fold, S.view, S.continent = area, nil, area, "map", P.ContinentOf(area) or S.continent
  P.Refresh()
end

function P.Enter(lfg)
  if not S.lfg then S.from = S.area and "region" or "continent" end

  local door = RT.DoorOf(lfg)

  S.lfg, S.area, S.fold, S.view = lfg, door.area, -lfg, "map"
  S.continent = P.ContinentOf(door.area) or S.continent
  P.Refresh()
end

function P.Leave()
  if S.lfg and S.from ~= "continent" then
    S.lfg = nil
  else
    S.area, S.lfg = nil, nil
  end

  P.Refresh()
end

function P.SetContinent(index)
  S.continent = index
  P.Refresh()
end

function P.ShowLost()
  S.view, S.toLost = "list", true
  P.Refresh()
end

local function frameOn(steps)
  local first = steps[1]

  S.view, S.area, S.lfg, S.from = "map", nil, nil, "region"

  if not first then return end

  S.continent = P.ContinentOf(first.area) or S.continent

  for _, step in ipairs(steps) do
    if step.area ~= first.area then return end
  end

  S.area, S.lfg = first.area, #steps == 1 and first.lfg or nil
end

local function snapshot(entry)
  return entry and {
    id = entry.id, desiredQuests = Core.copyDesiredMap(entry.desiredQuests), plan = Core.copyPlan(entry.plan), difficulty = entry.difficulty,
  }
end

function P.OpenCollection(id)
  RT.LoadCollection(id)
  before = snapshot(RT.ActiveSelection())
  frameOn(RT.Steps((RT.Content())))
  P.Refresh()
end

local function digest(entry)
  local words = { entry.difficulty or 0, concat(entry.plan.order, ",") }

  for name, set in pairs({ d = entry.desiredQuests, l = entry.plan.loops, s = entry.plan.skips }) do
    for key in pairs(set) do words[#words + 1] = name .. key end
  end

  for _, filter in ipairs(entry.plan.filters) do words[#words + 1] = P.FilterName(filter) end

  for name, on in pairs(entry.plan.fills or {}) do words[#words + 1] = name .. tostring(on) end

  sort(words, function(a, b) return tostring(a) < tostring(b) end)

  return concat(words, "|")
end

function P.IsChanged(entry)
  return before ~= nil and before.id == entry.id and digest(before) ~= digest(entry)
end

function P.Undo(entry)
  RT.RestoreSelection(entry, before)
  before = snapshot(RT.ActiveSelection())
end

local function proposed()
  local places, areas, continents, kinds = {}, {}, {}, {}

  for _, card in ipairs(P.now.list) do
    places[card.place or 0], kinds[card.kind] = true, true

    if card.area then
      areas[card.area] = true
      continents[P.ContinentOf(card.area) or 0] = true
    end
  end

  local function only(set)
    local key = next(set)

    return key and key ~= 0 and next(set, key) == nil and key
  end

  local place, area, continent, kind = only(places), only(areas), only(continents), only(kinds)

  return place and RT.PlaceName(place) or area and RT.PlaceName(area) or continent and P.ContinentName(continent)
    or kind and L.KIND_NAMES[kind] or nil
end

local function create()
  if #P.now.list == 0 then return end

  local name = Core.trim(side.name.edit:GetText())

  side.name.edit:ClearFocus()
  RT.CreateCollection(name ~= "" and name or proposed())
  before = snapshot(RT.ActiveSelection())
  side.shownName = nil
end

local function byName(a, b)
  if a.kind ~= b.kind then return a.kind < b.kind end

  if a.cadence ~= b.cadence then return a.cadence < b.cadence end

  local first, second = fold(a.name), fold(b.name)

  return first == second and a.key < b.key or first < second
end

local function sorter()
  local gain, here = S.filter.gain, S.near and RT.PlayerWorldPoint()

  if gain then
    return function(a, b)
      local first, second = tonumber(a.quest[gain]) or 0, tonumber(b.quest[gain]) or 0

      if first ~= second then return first > second end

      return byName(a, b)
    end
  end

  if not S.near then return byName end

  local far = {}

  for _, card in ipairs(P.now.shown) do far[card] = RT.Apart(here, RT.CardPoint(card)) end

  return function(a, b)
    local first, second = far[a] or 0, far[b] or 0

    if first ~= second then return first < second end

    return byName(a, b)
  end
end

local function here(card)
  if S.lfg then return card.lfg == S.lfg end

  return not S.area or card.area == S.area
end

local function gather()
  local content, inside = RT.Content()
  local takes = RT.Matcher(S.filter)
  local kinds = RT.Matcher({ text = S.filter.text, types = {}, crafts = S.filter.crafts, gain = S.filter.gain })
  local sides = { RT.PostedCards(), RT.AbsentCards() }
  local now = {
    list = content, inside = inside, steps = RT.Steps(content), loops = RT.Plan().loops, all = sides[S.out and 2 or 1],
    shown = {}, counts = {}, sides = {},
  }

  for i, side in ipairs(sides) do
    local count = 0

    for _, card in ipairs(side) do
      if takes(card) then
        count = count + 1

        if side == now.all then now.shown[count] = card end
      end

      if side == now.all and (S.out or card.state == STATE.AVAILABLE) and here(card) and kinds(card) then
        now.counts[card.kind] = (now.counts[card.kind] or 0) + 1
      end
    end

    now.sides[i] = count
  end

  P.now = now

  return now
end

local function visible()
  local cards = {}

  for _, card in ipairs(P.now.shown) do
    if here(card) then cards[#cards + 1] = card end
  end

  return cards
end

local function paintRoom()
  local rows, order, cards = P.List(room.sheet.viewWidth), sorter(), visible()

  if S.out then
    sort(cards, order)
    rows:Pairs("card", 38, cards)
  end

  for cadence = 0, S.out and -1 or #L.CADENCE_NAMES do
    local group = {}

    for _, card in ipairs(cards) do
      if card.cadence == cadence then group[#group + 1] = card end
    end

    if #group > 0 then
      sort(group, order)
      rows:Add("title", 26, { text = L.CADENCE_NAMES[cadence] })
      rows:Pairs("card", 38, group, { room = true })
    end
  end

  if #cards == 0 then rows:Add("empty", 60, { text = L.BOARD_NOTHING }) end

  room.sheet:Fill(rows, rows.height)

  if room.lfg ~= S.lfg then
    room.lfg = S.lfg
    room.sheet:SetOffset(0)
    room.decor:SetTexture(P.Screen(S.lfg))
    room.face:SetArt(P.DoorIcon(S.lfg))
    room.name:SetText(RT.PlaceName(-S.lfg))
    room.kind:SetText((P.IsRaid(S.lfg) and L.BOARD_RAID or L.BOARD_DUNGEON) .. " · " .. RT.PlaceName(S.area))
  end
end

local function filtered()
  return next(S.filter.types) ~= nil or S.filter.text ~= "" or S.filter.gain ~= nil or S.near == true
end

local function crafts(cards)
  local takes = RT.Matcher({ text = S.filter.text, types = S.filter.types, gain = S.filter.gain })
  local counts, mine = {}, {}

  for _, card in ipairs(P.now.all) do
    if card.trade and here(card) and takes(card) and not RT.IsRendered(card) then counts[card.trade] = (counts[card.trade] or 0) + 1 end
  end

  for _, card in ipairs(cards) do
    if card.trade then mine[#mine + 1] = card end
  end

  return next(counts) and { items = P.CraftItems(counts), cards = P.Free(mine) }
end

local function paintList()
  local top = S.area and 40 or 6

  list:SetPoint("TOPLEFT", page, "TOPLEFT", 8, -BAR - top)
  list:Place(WIDE - 12, HIGH - top - 4)

  local rows, order, cards = P.List(list.viewWidth), sorter(), visible()
  local flat = S.filter.gain ~= nil or S.near
  local choice, alone, lost = crafts(cards), next(S.filter.types) == 7 and next(S.filter.types, 7) == nil, nil

  local function choose(on)
    if choice and on then
      rows:Add("crafts", 30, choice)
      choice = nil
    end
  end

  if filtered() and #cards > 1 and (flat or not S.area) and not (choice and alone) then
    rows:Add("group", 27, { text = P.Count("BOARD_CONTRACTS", #cards), cards = P.Free(cards) })
  end

  if flat then
    choose(S.filter.types[7])
    sort(cards, order)
    rows:Pairs("card", 38, cards, { flat = true })
  else
    for _, group in ipairs(P.Groups(cards)) do
      if not group.area then lost = lost or rows.height end

      choose(group.trade)

      sort(group.cards, order)
      rows:Add("group", 27, { text = group.text, area = group.area, lfg = group.lfg, cards = P.Free(group.cards) })
      rows:Pairs("card", 38, group.cards)
    end

    choose(true)
  end

  if #cards == 0 then rows:Add("empty", 60, { text = L.BOARD_NOTHING }) end

  list:Fill(rows, rows.height)

  local seen = concat({ S.area or 0, S.lfg or 0, P.FilterName(S.filter), S.near and 1 or 0, S.out and 1 or 0 }, "|")

  if S.toLost or seen ~= list.seen then
    list:SetOffset(S.toLost and lost or 0)
    list.seen, S.toLost = seen, nil
  end
end

local function hint()
  return S.lfg and L.BOARD_HINT_ROOM or S.area and L.BOARD_HINT_REGION or L.BOARD_HINT_WORLD
end

local function opened(steps)
  if #steps == 1 then return steps[1].place end

  if RT.IsStarted() then
    for _, step in ipairs(steps) do
      if not P.IsDone(step) then return step.place end
    end
  end

  local place = S.lfg and -S.lfg or S.area

  for _, step in ipairs(steps) do
    if step.place == place then return place end
  end

  return S.fold
end

local function paintContent(now)
  local rows, free, open = P.List(P.content.viewWidth), {}, opened(now.steps)

  for _, rule in ipairs(P.Rules()) do rows:Add("rule", 25, rule) end

  for i, step in ipairs(now.steps) do
    rows:Add("step", 26, { step = step, rank = i })

    if step.place == open then
      sort(step.cards, byName)

      for _, card in ipairs(step.cards) do rows:Add("line", 23, { card = card }) end
    end
  end

  if #now.steps > 1 then rows:Add("last", 10, {}) end

  for _, card in ipairs(now.list) do
    if not card.place then free[#free + 1] = card end
  end

  if #free > 0 then
    sort(free, byName)
    rows:Add("step", 26, { step = { cards = free } })

    for _, card in ipairs(free) do rows:Add("line", 23, { card = card }) end
  end

  if #now.list == 0 then rows:Add("empty", 60, { text = hint() }) end

  P.content:Fill(rows, rows.height)
end

local function takeable(now)
  local ids, room = {}, P.Room()
  local count = 0

  for _, card in ipairs(now.list) do
    if card.state == STATE.AVAILABLE and not RT.IsRendered(card) then
      count = count + 1

      if #ids < room then ids[#ids + 1] = card.quest.questId end
    end
  end

  return ids, count
end

local function paintSide(now)
  local entry, loops = RT.ActiveSelection(), {}
  local ids, count = takeable(now)

  for _, card in ipairs(now.list) do
    if P.CanLoop(card) then loops[#loops + 1] = card end
  end

  if (not before or not entry or before.id ~= entry.id) then before = snapshot(entry) end

  local name = entry and entry.name or ""

  if (side.shownId ~= (entry and entry.id) or side.shownName ~= name) and (not side.name.edit:HasFocus() or side.shownId ~= (entry and entry.id)) then
    side.shownId, side.shownName = entry and entry.id, name
    side.name:SetValue(name)
  end

  side.loops = loops
  side.name.spec.width = SIDE - 62 - (entry and 0 or side.create:GetWidth() + 8)
  side.name.spec.hint = entry and "" or L.BOARD_NAME_HINT
  side.name:kitRefresh()

  if entry then side.create:Hide() else side.create:Show() end

  RT.SetButtonEnabled(side.create, #now.list > 0)

  local looped = P.StateOf(loops, function(card) return now.loops[card.key] == true end)

  side.loop:SetOn(#loops > 0 and looped ~= "none")

  if looped == "some" then side.loop:SetAlpha(0.7) end

  side.gains = #now.list > 0 and P.Gains(P.Total(now.list)) or ""
  P.Shown(side.clear, #now.list > 0)
  side.take:SetText(count > 0 and format("%s (%d)", L.BOARD_TAKE, #ids) or L.BOARD_TAKE)
  side.take.tipLabel = L.BOARD_TAKE_TIP .. (count > #ids and "\n" .. format(L.BOARD_ROOM_LEFT, P.Room()) or "")
  side.ids = ids
  RT.SetButtonEnabled(side.take, #ids > 0 and not RT.IsStarted())
  paintContent(now)
end

local function paintBar(now)
  for _, button in ipairs(bar.filters) do button:Refresh() end

  for kind, button in ipairs(bar.kinds) do
    local on = (now.counts[kind] or 0) > 0

    button:SetAlpha(on and 1 or 0.45)
  end

  bar.views:Fill(S.view, { L.BOARD_VIEW_MAP, L.BOARD_VIEW_LIST })
  P.Shown(bar.clear, filtered())
end

local function paintHead(now)
  local onList = S.view == "list"
  local walls, group = {}, nil

  if S.area then
    if onList then
      foot.back:SetLabel("< " .. (S.lfg and RT.PlaceName(S.area) or L.BOARD_ALL_REGIONS))
    else
      foot.back:SetLabel("< " .. (S.lfg and S.from ~= "continent" and RT.PlaceName(S.area) or P.ContinentName(S.continent)))
    end

    walls[1] = { 0, 0, foot.back:GetWidth() + 14, 36 }
    group = {}

    for _, card in ipairs(P.Free(visible())) do
      if S.lfg or not card.lfg then group[#group + 1] = card end
    end
  else
    foot.back:SetLabel(nil)
  end

  if onList or not group or #group == 0 then
    foot.all:SetLabel(nil)
  else
    foot.all.cards = group
    foot.all:SetLabel((not S.lfg and L.BOARD_WHOLE_REGION or P.IsRaid(S.lfg) and L.BOARD_WHOLE_RAID or L.BOARD_WHOLE_DUNGEON))
    foot.all:SetWidth(foot.all:GetWidth() + foot.all.tick:GetWidth() + 4)
    foot.all.tick:SetState((P.StateOf(group, now.inside)))
    walls[#walls + 1] = { WIDE - foot.all:GetWidth() - 14, 0, WIDE, 36 }
  end

  return walls
end

local function stepText(now)
  if not RT.IsStarted() then return end

  for i, step in ipairs(now.steps) do
    if not P.IsDone(step) then
      return Palette.code("heading") .. format(L.BOARD_STEP, i, #now.steps, RT.PlaceName(step.place)) .. "|r"
    end
  end
end

local function paintStatus()
  local now = P.now

  side.news = RT.GetBoardStatusText() or stepText(now)
  side.total:SetText(side.news and "" or side.gains)
  side.count:SetText(side.news or P.Count("BOARD_CONTRACTS", #now.list) .. (#now.steps > 1 and " · " .. P.Count("BOARD_STEPS", #now.steps) or ""))
  side.count:SetWidth(SIDE - 22 - side.total:GetStringWidth())
  RT.UpdateStartButtonState(side.start, RT.IsBoardAvailable())
end

local function paintFoot(now)
  for i, key in ipairs({ "BOARD_POSTED", "BOARD_OUT" }) do
    foot[i]:SetLabel(L[key] .. "  |cffffffff" .. Format.number(now.sides[i]) .. "|r", not S.start and (S.out == true) == (i == 2))
  end

  foot.medals:Fill()
end

local function pick()
  local frame, board = RT.GetBoardWindow(), RT.GetBoard()
  local picker = Ebonhold.CallboardStartZone()

  if not picker or not picker.Show then return end

  if S.start then
    for _, part in ipairs({ bar.frame, foot.over, side.frame, map, map.over, room.frame, list }) do part:Hide() end

    picker.Show(frame, board and board.startValley)
  else
    picker.Hide()
  end
end

local function turn(out, start)
  S.out, S.start = out, start
  pick()
  P.Refresh()
end

local function clear()
  local entry = RT.ActiveSelection()

  local function run()
    RT.SetContent(P.now.list, false, entry ~= nil)

    if not entry then RT.ForgetLoose(true) end

    P.Refresh()
  end

  if not entry then return run() end

  Skin.Dialog({
    title = L.BOARD_CLEAR, body = format(L.BOARD_CLEAR_CONFIRM, entry.name),
    acceptText = L.BOARD_CLEAR, cancelText = L.BUTTON_CANCEL, onAccept = run,
  })
end

function P.Paint()
  local now = gather()

  if S.start then
    paintFoot(now)
    pick()
    return
  end

  bar.frame:Show()
  side.frame:Show()
  foot.over:Show()
  paintBar(now)

  local walls = paintHead(now)
  local shownRoom = S.view == "map" and S.lfg ~= nil
  local shownMap = S.view == "map" and not S.lfg

  for part, on in pairs({ [map] = shownMap, [map.over] = shownMap, [room.frame] = shownRoom, [list] = S.view == "list" }) do
    if on then part:Show() else part:Hide() end
  end

  if shownMap then map:Paint(now, walls) elseif shownRoom then paintRoom() else paintList() end

  paintSide(now)
  paintStatus()
  paintFoot(now)
  P.PaintSheet()
  RT.api:After("boardTimes", 60, P.Refresh)
end

local function buildBar()
  local x = 152

  bar.frame = CreateFrame("Frame", nil, page)
  bar.frame:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
  bar.frame:SetWidth(WIDE)
  bar.frame:SetHeight(BAR)
  P.Fill(bar.frame, "BACKGROUND", 0.08, 0.055, 0.04, 0.9):SetAllPoints(bar.frame)
  bar.filters, bar.kinds = {}, {}
  bar.search = RT.api:Create("input", bar.frame, {
    width = 136, hint = L.BOARD_SEARCH_HINT,
    onInput = function(_, text)
      S.filter.text = Core.trim(text)
      P.Refresh()
    end,
  })
  bar.search:SetPoint("TOPLEFT", bar.frame, "TOPLEFT", 6, -(BAR - FIELD) / 2 + ABOVE)
  bar.clear = P.Glyph(bar.frame, "close", 9, function()
    S.filter.text, S.filter.types, S.filter.gain, S.near = "", {}, nil, nil
    bar.search:SetValue("")
    bar.search.edit:ClearFocus()
    P.Refresh()
  end)
  bar.clear:SetFrameLevel(bar.search.edit:GetFrameLevel() + 2)
  bar.clear:SetPoint("RIGHT", bar.search.edit, "RIGHT", -3, 0)
  bar.clear.tipLabel = L.BOARD_CLEAR_FILTERS

  local function seat(item, gap)
    local button = P.Choice(bar.frame, item)

    button:SetPoint("LEFT", bar.frame, "LEFT", x, 0)
    x = x + P.CHOICE + (gap or 4)
    bar.filters[#bar.filters + 1] = button

    return button
  end

  for kind, look in ipairs(Core.KINDS) do
    bar.kinds[kind] = seat({
      icon = [[Interface\Icons\]] .. look.icon, badge = look.badge,
      on = function() return S.filter.types[kind] == true end,
      any = function() return next(S.filter.types) ~= nil end,
      click = function() S.filter.types[kind] = not S.filter.types[kind] or nil end,
      tip = function() return L.KIND_NAMES[kind], P.Count("BOARD_CONTRACTS", P.now.counts[kind] or 0) end,
    }, 6)
  end

  x = x + 7

  local function sorted() return S.filter.gain ~= nil or S.near == true end

  for _, gain in ipairs(Core.GAINS) do
    seat({
      icon = gain.icon,
      on = function() return S.filter.gain == gain.field end,
      any = sorted,
      click = function() S.filter.gain, S.near = S.filter.gain ~= gain.field and gain.field or nil, nil end,
      tip = function() return L.GAIN_NAMES[gain.field], L.BOARD_GAIN_FIRST end,
    })
  end

  seat({
    icon = [[Interface\Minimap\MinimapArrow]], coords = { 0.22, 0.78, 0.22, 0.78 },
    on = function() return S.near == true end,
    any = sorted,
    click = function()
      S.filter.gain, S.near = nil, not S.near or nil
      S.view = S.near and "list" or S.view
    end,
    tip = function() return L.BOARD_DISTANCE, L.BOARD_NEAR_FIRST end,
  })
  bar.views = P.Pair(bar.frame, 23, { "map", "list" }, function(view) S.view = view end)
  bar.views:SetPoint("RIGHT", bar.frame, "RIGHT", -5, 0)
end

local function buildRoom()
  room = { frame = CreateFrame("Frame", nil, page) }
  room.frame:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -BAR)
  room.frame:SetWidth(WIDE)
  room.frame:SetHeight(HIGH)
  room.decor = room.frame:CreateTexture(nil, "BORDER")
  room.decor:SetPoint("TOPLEFT", room.frame, "TOPLEFT", 0, 0)
  room.decor:SetWidth(WIDE)
  room.decor:SetHeight(DECOR)
  room.decor:SetTexCoord(0, 1, 0.33, 0.61)

  local shade = P.Fill(room.frame, "ARTWORK", 1, 1, 1)

  shade:SetPoint("BOTTOMLEFT", room.decor, "BOTTOMLEFT", 0, 0)
  shade:SetPoint("BOTTOMRIGHT", room.decor, "BOTTOMRIGHT", 0, 0)
  shade:SetHeight(DECOR * 0.7)
  shade:SetGradientAlpha("VERTICAL", 0.05, 0.035, 0.025, 1, 0.05, 0.035, 0.025, 0)
  room.face = P.Face(room.frame, 40)
  room.face:SetPoint("BOTTOMLEFT", room.decor, "BOTTOMLEFT", 14, 12)
  room.name, room.kind = P.Outlined(room.frame, "large"), P.Outlined(room.frame, "small")
  Bricks.paint(room.name, "SetTextColor", "heading")
  room.name:SetPoint("BOTTOMLEFT", room.face, "RIGHT", 12, 0)
  room.kind:SetPoint("TOPLEFT", room.face, "RIGHT", 12, -4)
  room.sheet = P.Sheet(room.frame, P.LIST_ROWS)
  room.sheet:SetPoint("TOPLEFT", room.frame, "TOPLEFT", 8, -DECOR)
  room.sheet:Place(WIDE - 12, HIGH - DECOR - 4)
end

local function buildHead()
  foot.over = CreateFrame("Frame", nil, page)
  foot.over:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -BAR)
  foot.over:SetWidth(WIDE)
  foot.over:SetHeight(1)
  foot.over:SetFrameLevel(map.over:GetFrameLevel() + 1)
  foot.back = P.Plate(foot.over, P.Leave)
  foot.back:SetPoint("TOPLEFT", foot.over, "TOPLEFT", 8, -8)
  foot.all = P.Plate(foot.over, function(self) P.Toggle(self.cards) end)
  foot.all:SetPoint("TOPRIGHT", foot.over, "TOPRIGHT", -8, -8)
  foot.all.tick = P.Tick(foot.all, function() P.Toggle(foot.all.cards) end)
  foot.all.tick:SetPoint("LEFT", foot.all, "LEFT", 5, 0)
  foot.all.text:SetPoint("CENTER", foot.all, "CENTER", foot.all.tick:GetWidth() / 2 + 2, 0)
  P.Hint(foot.all, function()
    if not S.lfg then return L.BOARD_WHOLE_REGION_TIP, L.BOARD_WHOLE_REGION_NOTE end
  end)
end

local function buildSide()
  local frame = CreateFrame("Frame", nil, page)

  side.frame = frame
  frame:SetPoint("TOPLEFT", page, "TOPLEFT", WIDE, 0)
  frame:SetWidth(SIDE)
  frame:SetHeight(BAR + HIGH)
  P.Fill(frame, "BACKGROUND", 0.13, 0.085, 0.05, 0.95):SetAllPoints(frame)

  local edge, line = P.Fill(frame, "BORDER", 0.69, 0.48, 0.21), P.Fill(frame, "BORDER", 0.36, 0.29, 0.21)

  edge:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
  edge:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 0, 0)
  edge:SetWidth(1)
  line:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -BAR)
  line:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -BAR)
  line:SetHeight(1)
  side.open = P.Button(frame, L.BOARD_COLLECTIONS, function(self) P.OpenCollections(self) end)
  side.open:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -7)
  side.new = P.Link(frame, function()
    P.OpenCollection(nil)
    side.name.edit:SetFocus()
  end)
  side.new:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -8, -9)
  side.new:SetLabel(L.BOARD_NEW)
  side.name = RT.api:Create("input", frame, {
    width = SIDE - 62, hint = "",
    onChange = function(_, text)
      local entry = RT.ActiveSelection()

      if entry and entry.id == side.shownId then
        side.shownName = nil
        RT.RenameCollection(entry, text)
        P.Refresh()
      end
    end,
  })
  side.name.edit:SetMaxLetters(Core.MAX_SELECTION_NAME_LENGTH)
  side.name.edit:HookScript("OnEnterPressed", function()
    if not RT.ActiveSelection() then P.Guarded(create) end
  end)
  side.name:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -BAR - 8 + ABOVE)
  side.create = P.Button(frame, L.BOARD_CREATE, create)
  side.create:SetPoint("LEFT", side.name.edit, "RIGHT", 6, 0)
  side.options = P.Glyph(frame, "dots", 14, function(self) P.OpenOptions(self) end)
  side.options.tipLabel = L.BOARD_OPTIONS
  side.options:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -5, -BAR - 8)
  side.loop = P.Loop(frame, function(self)
    RT.SetLooped(side.loops, P.StateOf(side.loops, function(card) return P.now.loops[card.key] == true end) ~= "all")
    P.Refresh()
  end)
  side.loop:SetPoint("RIGHT", side.options, "LEFT", -6, 0)
  P.Hint(side.loop, function() return L.BOARD_LOOP_ALL end)
  side.count, side.total = P.Text(frame, "small", "muted"), P.Text(frame, "small", "title", "RIGHT")
  side.count:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -BAR - 12 - FIELD)
  side.total:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -8, -BAR - 12 - FIELD)

  local zone = CreateFrame("Frame", nil, frame)

  zone:SetAllPoints(side.count)
  zone:EnableMouse(true)
  P.Hint(zone, function() return side.news, RT.GetDifficultyRefusal() and RT.FormatDifficultyStatus() end)
  P.content = P.Sheet(frame, P.CONTENT_ROWS)
  P.content:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -BAR - HEAD)
  P.content:Place(SIDE - 2, HIGH - HEAD - FOOT - 26)
  side.add = P.Link(frame, function(self) P.OpenFills(self) end)
  side.add:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 10, FOOT + 4)
  side.add:SetLabel(L.BOARD_FILL_ADD)
  side.clear = P.Link(frame, clear)
  side.clear:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -8, FOOT + 4)
  side.clear:SetLabel(L.BOARD_CLEAR)
  side.take = P.Button(frame, L.BOARD_TAKE, function() RT.AcceptBoardLot(side.ids) end, SIDE / 2 - 10)
  side.take:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 8, 8)
  side.start = P.Button(frame, L.BUTTON_START, function()
    if RT.IsStarted() then RT.Stop() else RT.Start() end

    S.out = nil
    P.Refresh()
  end, SIDE / 2 - 10)
  side.start:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", SIDE / 2 + 2, 8)
end

local function buildFoot()
  local frame = CreateFrame("Frame", nil, page)
  local wood = frame:CreateTexture(nil, "BACKGROUND")

  foot.frame = frame
  frame:SetPoint("TOPLEFT", page, "BOTTOMLEFT", 14, -3)
  frame:SetPoint("TOPRIGHT", page, "BOTTOMRIGHT", -16, -3)
  frame:SetHeight(35)
  wood:SetTexture([[Interface\QuestFrame\UI-QuestLogDualPane-Left]])
  wood:SetTexCoord(420 / 512, 511 / 512, 417 / 512, 432 / 512)
  wood:SetPoint("TOPLEFT", page, "BOTTOMLEFT", 0, 0)
  wood:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", 0, -15)

  for i = 1, 2 do
    foot[i] = RT.api:Create("boardtab", frame, { onClick = function() P.Guarded(turn, i == 2 or nil) end })
    foot[i]:SetPoint("TOPLEFT", foot[i - 1] or frame, i > 1 and "TOPRIGHT" or "TOPLEFT", i > 1 and -16 or 0, i > 1 and 0 or -10)
  end

  foot.start = P.Medal(frame, 35, "INV_Misc_Rune_01", function()
    return L.BOARD_START_ZONE, P.Served("Move your start to another starting zone, only while you are in a starting zone.", {})
  end, function() turn(S.out, not S.start or nil) end)
  foot.start:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
  foot.medals = P.Medals(frame, 35, 15, true)
  foot.medals:SetPoint("RIGHT", foot.start, "LEFT", -15, 0)
end

local function build()
  page = RT.api:BoardTab({ full = true })

  if not page then return end

  P.page = page
  P.Fill(page, "BACKGROUND", 0.05, 0.035, 0.025):SetAllPoints(page)
  buildBar()
  map = P.BuildMap(page)
  map:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -BAR)
  buildRoom()
  buildHead()
  list = P.Sheet(page, P.LIST_ROWS)
  buildSide()
  buildFoot()
  S.continent = P.ContinentHere() or S.continent
end

RT.RefreshBoardGraft = P.Refresh

function RT.RefreshBoardStatus()
  if page and P.now and not P.broken and page:IsVisible() then
    P.Guarded(function()
      paintStatus()
      map:Follow()
    end)
  end
end

function RT.ToggleBoardWindow()
  local ui = Ebonhold.CallboardUI()

  if type(ui) ~= "table" or type(ui.Show) ~= "function" then
    RT.Error(L.STATUS_BOARD_UNAVAILABLE)
  elseif RT.IsBoardWindowShown() or RT.FrameIsVisibleOrShown(P.CompactWindow()) then
    ui.Hide()
  else
    ui.Show()
  end
end

RT.api:On("CALLBOARD_UI_CREATED", function() P.Guarded(build) end)
RT.api:On("CALLBOARD_UI_REFRESHED", RT.RefreshBoardGraft)
