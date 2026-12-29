local Core = AutoCallboardCore
local L = AutoCallboardLocale
local RT = AutoCallboardRuntime
local state = RT.state

local Bricks, Palette = EbonAPI.Bricks, EbonAPI.Palette
local P = RT.BoardPanel
local S = P.state
local STATE = Core.STATE

local ipairs, next, pairs, tonumber, concat, format, max, min, sort = ipairs, next, pairs, tonumber, table.concat, string.format, math.max, math.min, table.sort

local ROWS, WAITING = 22, 14
local BROAD, MARGIN = 300, 14
local PAY = "Pay {cost} to the Call Board for \"{title}\"?\n\nYou have {money}. The gold is not given back."

local function open(build, anchor)
  local items = build()

  if #items > ROWS then
    local rest = {}

    while #items >= ROWS do table.insert(rest, 1, table.remove(items)) end

    items[ROWS] = { text = L.BOARD_MORE, into = function() return rest end }
  end

  for _, item in ipairs(items) do
    local run, into, stay = item.onClick, item.into, item.stay

    if into then
      item.onClick = function() open(into, anchor) end
    elseif run then
      item.onClick = function()
        P.Guarded(run)

        if stay then open(build, anchor) end
      end
    end
  end

  RT.api:OpenMenu(items, anchor)
end

local function with(text, note)
  return note and note ~= "" and text .. "   " .. Palette.code("muted") .. note .. "|r" or text
end

local function collections(make)
  local profile, items = RT.GetAccountProfile(), {}

  for _, entry in ipairs(Core.selectionsInContainer(profile, nil)) do items[#items + 1] = make(entry) end

  for _, group in ipairs(profile.groups) do
    local entries = Core.selectionsInContainer(profile, group.id)

    if #entries > 0 then items[#items + 1] = { text = group.name, title = true } end

    for _, entry in ipairs(entries) do items[#items + 1] = make(entry) end
  end

  return items
end

local function size(map)
  local count = 0

  for _ in pairs(map) do count = count + 1 end

  return count
end

local function described(entry)
  return with(entry.name, size(entry.desiredQuests) .. (entry.difficulty and " · " .. Core.difficultyLabel(entry.difficulty) or ""))
end

function P.OpenCollections(anchor)
  open(function()
    local active, loose = RT.ActiveSelection(), nil
    local items = collections(function(entry)
      return {
        text = described(entry),
        checked = active == entry,
        onClick = function() P.OpenCollection(entry.id) end,
      }
    end)

    loose = active and RT.EnsureCharacterState().loose or state.desiredQuests

    if #items == 0 then items[1] = { text = L.LISTS_WINDOW_EMPTY, disabled = true } end

    if active or next(loose) then
      table.insert(items, 1, {
        text = with(L.BOARD_LOOSE, size(loose)),
        checked = not active,
        onClick = function() P.OpenCollection(nil) end,
      })
      table.insert(items, 2, { separator = true })
    end

    return items
  end, anchor)
end

local function addTo(card)
  local items = collections(function(entry)
    local inside = entry.desiredQuests[card.key] == true

    return {
      text = described(entry),
      checked = inside,
      onClick = function()
        entry.plan.loops[card.key] = not inside and RT.Plan().loops[card.key] or nil
        RT.SetQuestsInSelection(entry, { card.key }, not inside)
      end,
    }
  end)

  table.insert(items, 1, { text = L.BOARD_ADD_TO, title = true })

  if #items == 1 then items[2] = { text = L.LISTS_WINDOW_EMPTY, disabled = true } end

  return items
end

local function back(name, build, items)
  table.insert(items, 1, { text = "< " .. name, into = build })
  table.insert(items, 2, { separator = true })

  return items
end

function P.SetOrder(order, route)
  local plan = RT.Plan()

  plan.order, plan.route = order, route
  RT.TouchState()
  P.Refresh()
end

local function routes()
  local plan, items = RT.Plan(), {}

  items[1] = { text = L.BOARD_ROUTE_NEAREST, checked = #plan.order == 0, onClick = function() P.SetOrder({}) end }
  items[2] = {
    text = L.BOARD_ROUTE_MINE, checked = #plan.order > 0 and not plan.route,
    onClick = function()
      local order = {}

      for i, step in ipairs(P.now.steps) do order[i] = step.place end

      P.SetOrder(order)
    end,
  }

  for _, route in ipairs(RT.GetAccountProfile().savedRoutes) do
    local order = RT.RegionsOf(route)

    if #order > 1 then
      items[#items + 1] = { text = route.name, checked = plan.route == route.id, onClick = function() P.SetOrder(order, route.id) end }
    end
  end

  return items
end

local function difficulties(entry)
  local items = {}

  for tier = Core.MIN_DIFFICULTY - 1, Core.maxDifficulty() do
    local value = tier >= Core.MIN_DIFFICULTY and tier or nil

    items[#items + 1] = {
      text = value and Core.difficultyLabel(value) or L.DIFFICULTY_NONE,
      checked = entry.difficulty == value,
      onClick = function() RT.RequestSetSelectionDifficulty(entry, value) end,
    }
  end

  return items
end

local function groups(entry)
  local profile = RT.GetAccountProfile()
  local items, mine = {}, entry.groupId and Core.findGroup(profile, entry.groupId)

  items[1] = { text = L.LISTS_MOVE_TO_LIST, checked = not mine, onClick = function() RT.MoveSelection(entry, nil) end }

  for _, group in ipairs(profile.groups) do
    items[#items + 1] = { text = group.name, checked = group == mine, onClick = function() RT.MoveSelection(entry, group.id) end }
  end

  items[#items + 1] = { separator = true }
  items[#items + 1] = { text = L.BOARD_NEW_GROUP, onClick = function() RT.RequestCreateGroup(entry) end }

  if mine then
    items[#items + 1] = { text = format(L.BOARD_RENAME_GROUP, mine.name), onClick = function() RT.RequestRenameGroup(mine) end }
    items[#items + 1] = { text = format(L.BOARD_DELETE_GROUP, mine.name), onClick = function() RT.RequestDeleteGroup(mine) end }
  end

  return items
end

local function routeName(plan)
  if plan.route then
    local route = Core.findRoute(RT.GetAccountProfile(), plan.route)

    if route then return route.name end
  end

  return #plan.order > 0 and L.BOARD_ROUTE_MINE or L.BOARD_ROUTE_NEAREST
end

function P.OpenOptions(anchor)
  local function main()
    local entry, plan = RT.ActiveSelection(), RT.Plan()

    local function into(name, note, list)
      return { text = with(name, note .. " >"), into = function() return back(name, main, list(entry)) end }
    end

    local items = { into(L.BOARD_ROUTE, routeName(plan), routes) }

    if not entry then return items end

    local group = entry.groupId and Core.findGroup(RT.GetAccountProfile(), entry.groupId)

    items[2] = into(L.LISTS_MENU_DIFFICULTY, entry.difficulty and Core.difficultyLabel(entry.difficulty) or L.DIFFICULTY_NONE, difficulties)
    items[3] = into(L.BOARD_GROUP, group and group.name or L.LISTS_MOVE_TO_LIST, groups)
    items[4] = { separator = true }

    for step, key in pairs({ [-1] = "LISTS_MENU_UP", [1] = "LISTS_MENU_DOWN" }) do
      items[step < 0 and 5 or 6] = {
        text = L[key], stay = true, disabled = not RT.SelectionBeside(entry, step),
        onClick = function() RT.MoveSelectionBy(entry, step) end,
      }
    end

    items[7] = { separator = true }
    items[8] = { text = L.BOARD_UNDO, disabled = not P.IsChanged(entry), onClick = function() P.Undo(entry) end }
    items[9] = { text = L.LISTS_MENU_DELETE, onClick = function() RT.RequestDeleteSelection(entry) end }

    return items
  end

  open(main, anchor)
end

local function craftNames(crafts)
  local words = {}

  for _, craft in ipairs(RT.Crafts()) do
    if crafts and crafts[craft.trade] then words[#words + 1] = craft.name end
  end

  return words[1] and concat(words, ", ")
end

function P.FilterName(filter)
  local kinds, category = {}, filter.category and P.Category(filter.category)
  local words = { craftNames(filter.crafts) or category and category.name }

  for kind in pairs(filter.types) do kinds[#kinds + 1] = kind end

  sort(kinds)

  for _, kind in ipairs(kinds) do words[#words + 1] = L.KIND_NAMES[kind] end

  if filter.text ~= "" then words[#words + 1] = format(L.BOARD_QUOTED, filter.text) end

  if filter.gain then words[#words + 1] = L.GAIN_NAMES[filter.gain] end

  return concat(words, " · ")
end

local function kept(filter)
  for i, each in ipairs(RT.Plan().filters) do
    if P.FilterName(each) == P.FilterName(filter) then return i end
  end
end

local function setFilter(filter)
  local filters, at = RT.Plan().filters, kept(filter)

  if at then table.remove(filters, at) else filters[#filters + 1] = Core.copyFilter(filter) end

  RT.ForgetSkips("filters")

  RT.TouchState()
  RT.EvaluateBoard("filter")
  RT.RefreshBoardGraft()
end

local function rule(field, text, more)
  local item = { text = text, checked = state[field] == true, stay = true, onClick = function() RT.SetField(field, not state[field]) end }

  for key, value in pairs(more or {}) do item[key] = value end

  return item
end

function P.OpenFills(anchor)
  open(function()
    local filter = P.Filter()

    return {
      { text = L.BOARD_FILL_TITLE, title = true },
      rule("autoCurrentZoneQuest", L.BOARD_FILL_ZONE),
      rule("zoneAbandon", "    " .. L.PANEL_MENU_ABANDON, { disabled = not state.autoCurrentZoneQuest }),
      rule("autoCurrentInstanceQuest", L.BOARD_FILL_INSTANCE),
      S.tab ~= P.OUT and {
        text = format(L.BOARD_FILL_FILTER, P.FilterName(filter)), checked = kept(filter) ~= nil, stay = true,
        onClick = function() setFilter(filter) end,
      } or nil,
    }
  end, anchor)
end

local function named(text, name)
  return name and name ~= "" and text .. " : " .. name or text
end

function P.Rules()
  local rules = {}

  if state.autoCurrentZoneQuest then
    local area = RT.PlayerArea()

    rules[1] = {
      text = named(L.BOARD_MY_ZONE, RT.GetZoneTargetName() or area and RT.PlaceName(area)),
      drop = function() RT.SetField("autoCurrentZoneQuest", false) end,
    }
  end

  if state.autoCurrentInstanceQuest then
    local lfg = EbonAPI.ClientData.DungeonHere()

    rules[#rules + 1] = {
      text = named(L.BOARD_MY_INSTANCE, lfg and RT.PlaceName(-lfg)),
      drop = function() RT.SetField("autoCurrentInstanceQuest", false) end,
    }
  end

  for _, filter in ipairs(RT.Plan().filters) do
    rules[#rules + 1] = { text = P.FilterName(filter), drop = function() setFilter(filter) end }
  end

  return rules
end

local function longName(card)
  return card.lfg and RT.PlaceName(card.place) .. " · " .. card.name or card.name
end

function P.OpenJournal(anchor)
  open(function()
    local items, lists = {}, { {}, {}, {} }

    for _, card in ipairs(RT.PostedCards()) do
      local list = card.state == STATE.COMPLETE and 1 or card.state == STATE.ACCEPTED and 2
        or card.state == STATE.EXHAUSTED and RT.Plan().loops[card.key] and #lists[3] < WAITING and 3

      if list then lists[list][#lists[list] + 1] = card end
    end

    for i, key in ipairs({ "BOARD_TO_CLAIM", "BOARD_UNDER_WAY", "BOARD_LOOP_WAITING" }) do
      if #lists[i] > 0 then items[#items + 1] = { text = format("%s (%d)", L[key], #lists[i]), title = true } end

      for _, card in ipairs(lists[i]) do
        items[#items + 1] = { text = longName(card), onClick = function() P.OpenSheet(card, anchor) end }
      end
    end

    if #items == 0 then items[1] = { text = L.BOARD_JOURNAL_EMPTY, disabled = true } end

    return items
  end, anchor)
end

local function reward(quest)
  local item = tonumber(quest.item) or 0

  if item == 0 then return nil end

  local label, count = select(2, GetItemInfo(item)), tonumber(quest.itemCount) or 1

  return label and (count > 1 and label .. " x" .. count or label)
end

local function pay(card)
  return P.Served(PAY, { cost = GetCoinTextureString(card.quest.cost), title = card.title, money = GetCoinTextureString(GetMoney()) })
end

function P.Act(card)
  local id = card.quest.questId

  if card.state == STATE.COMPLETE and (tonumber(card.quest.cost) or 0) > 0 then
    RT.api:Confirm(pay(card), function() RT.SendBoardClaim(id) end)
  elseif card.state == STATE.COMPLETE then
    RT.SendBoardClaim(id)
  elseif card.state == STATE.ACCEPTED then
    RT.api:AbandonQuests({ id })
  elseif not RT.AcceptBoardLot({ id }) then
    RT.SendBoardAccept(id)
  end
end

local function actOf(card)
  return card.state == STATE.COMPLETE and L.BOARD_CLAIM or card.state == STATE.ACCEPTED and L.BOARD_ABANDON or L.BOARD_TAKE,
    card.state == STATE.COMPLETE or card.state == STATE.ACCEPTED or card.state == STATE.AVAILABLE and P.Room() > 0
end

function P.OpenCraft(card, anchor)
  open(function()
    local label, able = actOf(card)
    local looped = RT.Plan().loops[card.key] == true

    return {
      { text = card.title, title = true },
      { text = label, disabled = not able, onClick = function() P.Act(card) end },
      { text = L.BOARD_LOOPED, checked = looped, onClick = function() RT.SetLooped({ card }, not looped) end },
      { text = L.BOARD_ADD_TO_MORE, into = function() return addTo(card) end },
    }
  end, anchor)
end

local function outside(self)
  if not (IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton")) then
    self.armed = true
    return
  end

  if not self.armed then return end

  self.armed = false

  local focus = GetMouseFocus()

  while focus do
    if focus == self then return end

    if focus == self:GetParent() or focus == WorldFrame then return self:Hide() end

    focus = focus:GetParent()
  end
end

local function buildSheet()
  local sheet = CreateFrame("Frame")

  sheet:SetWidth(BROAD)
  sheet:EnableMouse(true)
  sheet:SetClampedToScreen(true)
  Bricks.frame(sheet, "small", "bg", "border")
  Bricks.ground(sheet, 1)
  sheet.lines = {}

  for i, look in ipairs({ { "normal", "title" }, { "small", "muted" }, { "small", "text" }, { "small", "title" }, { "small", "muted" }, { "small", "title" }, { "small", "caution" } }) do
    local text = P.Text(sheet, look[1], look[2])

    text:SetWordWrap(true)
    text:SetWidth(BROAD - 2 * MARGIN)
    sheet.lines[i] = text
  end

  sheet.tick = P.Tick(sheet, function() P.Toggle({ sheet.card }) end)
  sheet.owner = P.Link(sheet, function() P.Toggle({ sheet.card }) end)
  sheet.owner:SetPoint("LEFT", sheet.tick, "RIGHT", 5, 0)
  sheet.loop = P.Loop(sheet, function(self) RT.SetLooped({ sheet.card }, not self.on) end)
  sheet.loopText = P.Link(sheet, function() RT.SetLooped({ sheet.card }, not sheet.loop.on) end)
  sheet.loop:SetPoint("LEFT", sheet.owner, "RIGHT", 14, 0)
  sheet.loopText:SetPoint("LEFT", sheet.loop, "RIGHT", 5, 0)
  sheet.loopText:SetLabel(L.BOARD_LOOPED)
  sheet.act = P.Button(sheet, L.BOARD_TAKE, function() P.Act(sheet.card) end)
  sheet.travel = P.Button(sheet, L.PANEL_TRAVEL, function()
    RT.SetTravelSelection(sheet.card.quest.questId)
    RT.TravelToSuggestion("board")
  end)
  sheet.travel.tipLabel = L.BOARD_TRAVEL_TIP
  sheet.add = P.Button(sheet, L.BOARD_ADD_TO_MORE, function(self) open(function() return addTo(sheet.card) end, self) end)
  sheet.act:SetPoint("BOTTOMLEFT", sheet, "BOTTOMLEFT", MARGIN - 4, 10)
  sheet.travel:SetPoint("LEFT", sheet.act, "RIGHT", 4, 0)
  sheet.add:SetPoint("LEFT", sheet.travel, "RIGHT", 4, 0)

  for _, button in ipairs({ sheet.act, sheet.travel, sheet.add }) do
    button:SetPadding(8)
    button:Fit()
  end

  sheet:SetScript("OnUpdate", outside)
  sheet:SetScript("OnHide", sheet.Hide)
  sheet:Hide()

  return sheet
end

function P.PaintSheet()
  local sheet = P.sheet

  if not sheet or not sheet:IsShown() then return end

  local card = RT.CardOf(sheet.card.key)
  local quest, y, taken = card.quest, MARGIN, RT.InContent()(card)
  local where = card.place and named(RT.PlaceName(card.place), nil) or card.craft or L.KIND_NAMES[card.kind]
  local description = Core.trim(quest.description)
  local goods = { P.Gains(quest), card.craft or reward(quest) }
  local entry = RT.ActiveSelection()

  if card.lfg then where = where .. " · " .. RT.PlaceName(card.area) end

  sheet.card = card

  for i, text in ipairs({
    P.Title(card),
    concat({ where, P.Distance(card) or L.CADENCE_NAMES[card.cadence], P.Distance(card) and L.CADENCE_NAMES[card.cadence] }, " · "),
    description ~= card.goal and description or "",
    card.goal .. " " .. (P.State(card) or ""),
    P.Renewal(card) or "",
    concat(goods, "  "),
    P.Warning(card) or "",
  }) do
    local line = sheet.lines[i]

    line:SetText(text)

    if text == "" then
      line:Hide()
    else
      line:SetPoint("TOPLEFT", sheet, "TOPLEFT", MARGIN, -y)
      line:Show()
      y = y + line:GetStringHeight() + (i == 1 and 4 or 8)
    end
  end

  sheet.tick:SetPoint("TOPLEFT", sheet, "TOPLEFT", MARGIN, -y - 4)
  sheet.tick:SetState(taken and "all" or "none")
  sheet.owner:SetLabel(entry and Core.truncateLetters(entry.name, 18) or L.BOARD_TICKED)

  for _, part in ipairs({ sheet.loop, sheet.loopText }) do
    if P.CanLoop(card) then part:Show() else part:Hide() end
  end

  sheet.loop:SetOn(RT.Plan().loops[card.key] == true)

  local label, able = actOf(card)

  sheet.act:SetText(label)
  RT.SetButtonEnabled(sheet.act, able)
  RT.SetButtonEnabled(sheet.travel, card.place ~= nil and RT.IsTravelEnabled())
  sheet:SetHeight(y + 66)
end

function P.OpenSheet(card, anchor)
  if card.recipe then return P.OpenCraft(card, anchor) end

  P.sheet = P.sheet or buildSheet()

  local sheet, home = P.sheet, P.page and P.page:IsVisible() and P.page or P.CompactWindow()
  local left, top = anchor:GetCenter(), anchor:GetTop()
  local ratio = anchor:GetEffectiveScale() / home:GetEffectiveScale()
  local x = left * ratio - home:GetLeft() + 20

  sheet:SetParent(home)
  sheet:SetFrameLevel(home:GetFrameLevel() + 30)
  sheet.card, sheet.armed = card, false
  EbonAPI.Tip.hide(anchor)
  sheet:Show()
  P.PaintSheet()

  local y = home:GetTop() - top * ratio - 10

  sheet:ClearAllPoints()
  sheet:SetPoint("TOPLEFT", home, "TOPLEFT", min(x, home:GetWidth() - BROAD - 6), -min(max(y, 4), max(4, home:GetHeight() - sheet:GetHeight() - 4)))
end
