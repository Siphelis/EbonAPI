local Core = AutoCallboardCore
local Skin = AutoCallboardSkin
local L = AutoCallboardLocale
local RT = AutoCallboardRuntime

local Bricks, Cards, Ebonhold, Format, Lib, Palette, State = EbonAPI.Bricks, EbonAPI.Cards, EbonAPI.Ebonhold, EbonAPI.Format, EbonAPI.Lib, EbonAPI.Palette, EbonAPI.State
local fold = EbonAPI.SavesData.fold
local P = RT.BoardPanel
local S = P.state
local STATE, CATEGORY = Core.STATE, Core.CATEGORY

local ipairs, pairs, next, tonumber, concat, sort = ipairs, pairs, next, tonumber, table.concat, table.sort
local format, max = string.format, math.max

local WIDE, HIGH = P.WIDE, P.HIGH
local BAR = 36
local SIDE = 326
local DECOR = 150
local FOOT = 40
local HEAD = 62
local FOLD = 26
local WING = 36
local ARROW = [[Interface\Buttons\UI-SpellbookIcon-]]
local FIELD = Bricks.value("widgets.input.field")
local ABOVE = Bricks.value("widgets.input.top")
local VIEWS = { { id = "map", sign = "Map", tip = function() return L.BOARD_VIEW_MAP end }, unpack(Cards.LAYOUTS) }

local page, before
local bar, map, room, list, tiles, side, foot = {}, nil, nil, nil, nil, {}, {}

function P.Break(err)
  if P.broken then return end

  P.broken = true
  Lib.report(err)

  for _, id in ipairs({ "mapZoom", "boardDrag", "boardCraft", "cardTurn", "cardFold" }) do RT.api:Untick(id) end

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

  local _, area = RT.DoorOf(lfg)

  S.lfg, S.area, S.fold, S.view = lfg, area, -lfg, "map"
  S.continent = P.ContinentOf(area) or S.continent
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

function P.SetTab(tab)
  P.Turn(tab)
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

  if first then P.Follow(first.cards[1]) end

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
  local gain, near = P.now.filter.gain, P.now.filter.near
  local here = near and RT.PlayerWorldPoint()

  if gain then
    return function(a, b)
      local first, second = tonumber(a.quest[gain]) or 0, tonumber(b.quest[gain]) or 0

      if first ~= second then return first > second end

      return byName(a, b)
    end
  end

  if not near then return byName end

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
  local filter = P.Filter()
  local takes, finds = RT.Matcher(filter), RT.Matcher({ text = filter.text, types = {}, gain = filter.gain })
  local now = {
    filter = filter, list = content, inside = inside, steps = RT.Steps(content), route = {}, loops = RT.Plan().loops, all = {}, shown = {}, tabs = {},
  }

  local function isHere(card)
    return (card.state == nil) == (S.tab == P.OUT) and (not filter.category or card.category == filter.category)
  end

  local function add(tab, card)
    local each = now.tabs[tab] or { count = 0, claim = 0, found = 0 }

    now.tabs[tab] = each
    each.count = each.count + 1

    if card.state == STATE.COMPLETE then each.claim = each.claim + 1 end

    if filter.text ~= "" and finds(card) then each.found = each.found + 1 end

    if isHere(card) then
      now.all[#now.all + 1] = card
      now.placed = now.placed or card.area ~= nil

      if takes(card) then now.shown[#now.shown + 1] = card end
    end
  end

  for _, card in ipairs(RT.PostedCards()) do add(card.category, card) end

  for _, card in ipairs(RT.AbsentCards()) do add(P.OUT, card) end

  for _, step in ipairs(now.steps) do
    if P.StateOf(step.cards, isHere) ~= "none" then now.route[#now.route + 1] = step end
  end

  now.mapped = S.view == "map" and now.placed
  now.flat = filter.gain ~= nil or filter.near == true
  now.filtered = now.flat or filter.text ~= "" or next(filter.types) ~= nil or next(filter.crafts) ~= nil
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

  if S.tab == P.OUT then
    sort(cards, order)
    rows:Pairs("card", 38, cards)
  end

  for cadence = 0, S.tab == P.OUT and -1 or #L.CADENCE_NAMES do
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

local function paintList(layout)
  local now, top, order, cards = P.now, S.area and 40 or 6, sorter(), visible()
  local whole = (S.tab ~= CATEGORY.OPEN_WORLD or now.filtered) and #cards > 1 and (now.flat or not S.area)
  local seen = concat({ layout, S.tab, S.area or 0, S.lfg or 0, P.FilterName(now.filter), now.filter.near and 1 or 0 }, "|")

  if layout ~= "list" then return tiles:Deal(layout, cards, order, whole, seen, top) end

  list:SetPoint("TOPLEFT", page, "TOPLEFT", 8, -BAR - top)
  list:Place(WIDE - 12, HIGH - top - 4)

  local rows, groups, lost = P.List(list.viewWidth), now.flat and {} or P.Groups(cards), nil

  if whole and #groups ~= 1 then
    rows:Add("group", 27, { text = P.Count("BOARD_CONTRACTS", #cards), cards = cards })
  end

  if now.flat then
    sort(cards, order)
    rows:Pairs("card", 38, cards, { flat = true })
  end

  for _, group in ipairs(groups) do
    if not group.area then lost = lost or rows.height end

    sort(group.cards, order)
    rows:Add("group", 27, { text = group.text, area = group.area, lfg = group.lfg, cards = group.cards })
    rows:Pairs("card", 38, group.cards)
  end

  if #cards == 0 then rows:Add("empty", 60, { text = L.BOARD_NOTHING }) end

  list:Fill(rows, rows.height)

  if S.toLost or seen ~= list.seen then
    list:SetOffset(S.toLost and lost or 0)
    list.seen, S.toLost = seen, nil
  end
end

local function hint()
  return P.now.mapped and not S.lfg and (not S.area or P.HasDoors()) and L.BOARD_HINT_WORLD or L.BOARD_HINT_ROOM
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
  local ids, free = {}, P.Room()
  local count = 0

  for _, card in ipairs(now.list) do
    if card.state == STATE.AVAILABLE and not RT.IsRendered(card) then
      count = count + 1

      if #ids < free then ids[#ids + 1] = card.quest.questId end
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

local function ownItems(now)
  if S.tab == P.OUT then return P.KindItems() end

  if S.tab ~= CATEGORY.OPEN_WORLD and S.tab ~= CATEGORY.PROFESSION then return {} end

  local counts, takes = {}, RT.Matcher({ text = S.filter.text, types = {}, gain = S.filter.gain })

  for _, card in ipairs(now.all) do
    local key = card.trade or card.kind

    if here(card) and takes(card) and not RT.IsRendered(card) then counts[key] = (counts[key] or 0) + 1 end
  end

  return (S.tab == CATEGORY.OPEN_WORLD and P.AimItems or P.CraftItems)(counts)
end

local function paintBar(now, layout)
  local on, items = RT.state.boardFilters, ownItems(now)
  local top = #items > 0 and #items * (P.CHOICE + 4) + 9 or 0

  bar.toggle:Paint("border", on and "heading" or "bg", on and "bg" or "heading")
  bar.own:Fill(items)
  bar.gains:Fill(bar.gains.items)
  bar.gains:SetPoint("TOP", bar.wing, "TOP", 0, -6 - top)
  bar.line:SetPoint("TOPLEFT", bar.wing, "TOPLEFT", 2, -1 - top)
  bar.wing:SetHeight(top + #bar.gains.items * (P.CHOICE + 4) + 8)
  P.Shown(bar.line, #items > 0)
  P.Shown(bar.wing, on)
  bar.views:Fill(now.placed and VIEWS or Cards.LAYOUTS, now.mapped and "map" or layout)
  P.Shown(bar.clear, now.filtered)
end

local function paintHead(now)
  local walls, group = {}, nil

  if S.area then
    if not now.mapped then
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

  if not now.mapped or not group or #group == 0 then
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

local function tabsOf(now)
  local tabs, chosen = {}, false

  for _, each in ipairs(State.CallboardCategories()) do
    if not each.hideEmpty or now.tabs[each.id] then tabs[#tabs + 1] = each end
  end

  tabs[#tabs + 1] = { id = P.START, name = L.BOARD_START_ZONE }
  tabs[#tabs + 1] = { id = P.OUT, name = L.BOARD_OUT }

  for _, each in ipairs(tabs) do
    each.count, each.claim, each.found = 0, 0, 0
    chosen = chosen or each.id == S.tab

    for name, value in pairs(now.tabs[each.id] or {}) do each[name] = value end
  end

  if not chosen then P.SetTab(CATEGORY.OPEN_WORLD) end

  return tabs
end

local function labelOf(each)
  if S.filter.text == "" or each.id == P.START then
    return each.name .. (each.claim > 0 and " |cff1eff00(" .. each.claim .. ")|r" or "")
  end

  return each.found > 0 and each.name .. " |cffffffff" .. Format.number(each.found) .. "|r" or Palette.code("muted") .. each.name .. "|r"
end

local function paintFoot(now)
  local tabs = tabsOf(now)

  for _, each in ipairs(tabs) do each.label, each.on = labelOf(each), each.id == S.tab end

  foot.tabs:Fill(tabs, foot.frame:GetWidth(), -10, -10)
  foot.medals:Fill()
end

local function tabTip(each)
  if each.id == P.START then
    return each.name, P.Served("Move your start to another starting zone, only while you are in a starting zone.", {})
  end

  return each.name, P.Count("BOARD_CONTRACTS", each.count)
    .. (each.claim > 0 and "\n|cff1eff00" .. P.Served("{ready} ready to claim", { ready = each.claim }) .. "|r" or "")
end

local function pick()
  local board, picker = RT.GetBoard(), Ebonhold.CallboardStartZone()

  if not picker or not picker.Show then return end

  if S.tab ~= P.START then return picker.Hide() end

  for _, part in ipairs({ bar.frame, foot.over, side.column, map, map.over, room.frame, list, tiles }) do part:Hide() end

  picker.Show(RT.GetBoardWindow(), board and board.startValley)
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

local function paintWings()
  local start, broad, railed = S.tab == P.START, RT.state.boardSide and SIDE or FOLD, RT.state.boardRail
  local more = start and 0 or broad - SIDE + (railed and 0 or FOLD)

  side.column:SetWidth(broad)
  P.Shown(side.frame, broad == SIDE)
  P.Shown(foot.closed, not railed and not start)
  foot.closed:SetPoint("TOPLEFT", page, "TOPLEFT", WIDE + broad, 0)
  side.fold:Fill(WIDE, not start)
  foot.fold:Fill(WIDE + broad, not start)

  if foot.more == more and foot.railed == railed then return end

  foot.more, foot.railed = more, railed
  page:SetRail(railed, more)
  P.Refresh()
end

function P.Paint()
  local now, layout = gather(), P.LayoutOf(S.tab)

  paintWings()
  paintFoot(now)
  pick()

  if S.tab == P.START then return end

  bar.frame:Show()
  side.column:Show()
  foot.over:Show()
  paintBar(now, layout)

  local walls = paintHead(now)
  local shownRoom, shownMap = now.mapped and S.lfg ~= nil, now.mapped and not S.lfg

  local listed = not now.mapped and layout == "list"

  for part, on in pairs({
    [map] = shownMap, [map.over] = shownMap, [room.frame] = shownRoom, [list] = listed, [tiles] = not now.mapped and not listed,
  }) do P.Shown(part, on) end

  if shownMap then map:Paint(now, walls) elseif shownRoom then paintRoom() else paintList(layout) end

  paintSide(now)
  paintStatus()
  P.PaintSheet()
  RT.api:After("boardTimes", 60, P.Refresh)
end

local function sortItems()
  local items = {}

  local function sorted() return S.filter.gain ~= nil or S.near == true end

  for i, gain in ipairs(Core.GAINS) do
    items[i] = {
      icon = gain.icon,
      on = function() return S.filter.gain == gain.field end,
      any = sorted,
      click = function() S.filter.gain, S.near = S.filter.gain ~= gain.field and gain.field or nil, nil end,
      tip = function() return L.GAIN_NAMES[gain.field], L.BOARD_GAIN_FIRST end,
    }
  end

  items[#items + 1] = {
    icon = [[Interface\Minimap\MinimapArrow]], coords = { 0.22, 0.78, 0.22, 0.78 },
    on = function() return S.near == true end,
    any = sorted,
    click = function()
      S.filter.gain, S.near = nil, not S.near or nil
      S.view = S.near and "list" or S.view
    end,
    tip = function() return L.BOARD_DISTANCE, L.BOARD_NEAR_FIRST end,
  }

  return items
end

local function look(id)
  local carded = id ~= "map"

  S.view, RT.state.listed[S.tab] = carded and "list" or "map", carded or nil
  P.SetLayout(carded and id or P.LayoutOf(S.tab))
end

local function buildBar()
  bar.frame = CreateFrame("Frame", nil, page)
  bar.frame:SetPoint("TOPLEFT", page, "TOPLEFT", 0, 0)
  bar.frame:SetWidth(WIDE)
  bar.frame:SetHeight(BAR)
  P.Fill(bar.frame, "BACKGROUND", 0.08, 0.055, 0.04, 0.9):SetAllPoints(bar.frame)
  bar.search = RT.api:Create("input", bar.frame, {
    width = 136, hint = L.BOARD_SEARCH_HINT,
    onInput = function(_, text)
      S.filter.text = Core.trim(text)
      P.Refresh()
    end,
  })
  bar.toggle = P.Plate(bar.frame, function()
    RT.state.boardFilters = not RT.state.boardFilters
    P.Refresh()
  end)
  bar.toggle:SetLabel(L.BOARD_FILTERS)
  bar.toggle:SetPoint("LEFT", bar.frame, "LEFT", 6, 0)
  P.Hint(bar.toggle, function() return RT.state.boardFilters and L.BOARD_FILTERS_HIDE or L.BOARD_FILTERS_SHOW end)
  bar.search:SetPoint("TOPLEFT", bar.toggle, "TOPRIGHT", 6, (FIELD - 23) / 2 + ABOVE)
  bar.clear = P.Glyph(bar.frame, "close", 9, function()
    if RT.state.boardFilters then S.filter, S.near = { types = {}, crafts = {} }, nil end

    S.filter.text = ""
    bar.search:SetValue("")
    bar.search.edit:ClearFocus()
    P.Refresh()
  end)
  bar.clear:SetFrameLevel(bar.search.edit:GetFrameLevel() + 2)
  bar.clear:SetPoint("RIGHT", bar.search.edit, "RIGHT", -3, 0)
  bar.clear.tipLabel = L.BOARD_CLEAR_FILTERS

  bar.wing = CreateFrame("Frame", nil, bar.frame)
  bar.wing:SetPoint("TOPRIGHT", bar.frame, "TOPLEFT", -8, 0)
  bar.wing:SetWidth(WING)
  Bricks.frame(bar.wing, "small", "bg", "border")
  bar.line = P.Fill(bar.wing, "ARTWORK", 0.36, 0.29, 0.21)
  bar.line:SetWidth(WING - 4)
  bar.line:SetHeight(1)
  bar.own, bar.gains = P.Strip(bar.wing, 4, true), P.Strip(bar.wing, 4, true)
  bar.own:SetPoint("TOP", bar.wing, "TOP", 0, -6)
  bar.gains.items = sortItems()
  bar.views = Cards.icons(bar.frame, 28, 26, 18, look)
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

local function foldOf(field, hide, show)
  local button = CreateFrame("Button", nil, page)

  button:SetWidth(FOLD)
  button:SetHeight(FOLD)
  button:SetFrameLevel(page.edge:GetFrameLevel() + 10)
  button:SetHighlightTexture([[Interface\Buttons\UI-Common-MouseHilight]], "ADD")
  button:SetScript("OnClick", function()
    PlaySound("igMainMenuOptionCheckBoxOn")
    RT.state[field] = not RT.state[field]
    P.Refresh()
  end)
  P.Hint(button, function() return L[RT.state[field] and hide or show] end)

  function button:Fill(x, on)
    local arrow = ARROW .. (RT.state[field] and "Prev" or "Next") .. "Page-"

    self:SetNormalTexture(arrow .. "Up")
    self:SetPushedTexture(arrow .. "Down")
    self:SetPoint("TOPLEFT", page, "TOPLEFT", x, -5)
    P.Shown(self, on)
  end

  return button
end

local function buildSide()
  local column = CreateFrame("Frame", nil, page)
  local frame = CreateFrame("Frame", nil, column)

  side.column, side.frame = column, frame
  column:SetPoint("TOPLEFT", page, "TOPLEFT", WIDE, 0)
  column:SetHeight(BAR + HIGH)
  frame:SetPoint("TOPLEFT", column, "TOPLEFT", 0, 0)
  frame:SetWidth(SIDE)
  frame:SetHeight(BAR + HIGH)
  P.Fill(column, "BACKGROUND", 0.13, 0.085, 0.05, 0.95):SetAllPoints(column)

  local edge, line = P.Fill(column, "BORDER", 0.69, 0.48, 0.21), P.Fill(frame, "BORDER", 0.36, 0.29, 0.21)

  edge:SetPoint("TOPLEFT", column, "TOPLEFT", 0, 0)
  edge:SetPoint("BOTTOMLEFT", column, "BOTTOMLEFT", 0, 0)
  edge:SetWidth(1)
  line:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -BAR)
  line:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -BAR)
  line:SetHeight(1)
  side.open = P.Button(frame, L.BOARD_COLLECTIONS, function(self) P.OpenCollections(self) end)
  side.open:SetPoint("TOPLEFT", frame, "TOPLEFT", FOLD + 4, -7)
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

    P.SetTab(S.tab == P.OUT and CATEGORY.OPEN_WORLD or S.tab)
  end, SIDE / 2 - 10)
  side.start:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", SIDE / 2 + 2, 8)
end

local function buildWings()
  local slate = P.Fill(page, "BORDER", 1, 1, 1)

  slate:SetTexture([[Interface\AddOns\ProjectEbonhold\assets\journeysframebackground]])
  slate:SetTexCoord(300 / 1024, 325 / 1024, 0, 434 / 512)
  slate:SetWidth(FOLD)
  slate:SetHeight(BAR + HIGH)
  foot.closed = slate
  side.fold = foldOf("boardSide", "BOARD_SIDE_HIDE", "BOARD_SIDE_SHOW")
  foot.fold = foldOf("boardRail", "BOARD_RAIL_HIDE", "BOARD_RAIL_SHOW")
  paintWings()
end

local function buildFoot()
  local frame = CreateFrame("Frame", nil, page)
  local wood = frame:CreateTexture(nil, "BACKGROUND")

  foot.frame = frame
  frame:SetPoint("TOPLEFT", page, "BOTTOMLEFT", 14, -3)
  frame:SetPoint("TOPRIGHT", page.edge, "BOTTOMRIGHT", -16, -3)
  frame:SetHeight(35)
  wood:SetTexture([[Interface\QuestFrame\UI-QuestLogDualPane-Left]])
  wood:SetTexCoord(420 / 512, 511 / 512, 417 / 512, 432 / 512)
  wood:SetPoint("TOPLEFT", page, "BOTTOMLEFT", 0, 0)
  wood:SetPoint("BOTTOMRIGHT", page.edge, "BOTTOMRIGHT", 0, -15)

  foot.tabs = Cards.tabs(RT.api.addonName, frame, tabTip, function(each) P.Guarded(P.SetTab, each.id) end)
  foot.medals = P.Medals(frame, 35, 22, true)
  foot.medals:SetPoint("TOPLEFT", page.edge, "TOPRIGHT", 11, -6)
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
  list, tiles = P.Sheet(page, P.LIST_ROWS), P.BuildCards(page)
  tiles:SetPoint("TOPLEFT", page, "TOPLEFT", 5, -BAR)
  buildSide()
  buildFoot()
  buildWings()
  page:HookScript("OnShow", P.Home)
  P.Home()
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
