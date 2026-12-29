local Core = AutoCallboardCore
local L = AutoCallboardLocale
local RT = AutoCallboardRuntime

local Bricks, Format, Palette, State, Tip = EbonAPI.Bricks, EbonAPI.Format, EbonAPI.Palette, EbonAPI.State, EbonAPI.Tip
local fold = EbonAPI.SavesData.fold
local STATE, CADENCE, CATEGORY = Core.STATE, Core.CADENCE, Core.CATEGORY

local ipairs, next, pairs, tonumber, floor, max, min, concat, format, insert, sort = ipairs, next, pairs, tonumber, math.floor, math.max, math.min, table.concat, string.format, table.insert, table.sort

local P = { WIDE = 700, HIGH = 420, CHOICE = 24, OUT = "out", START = "start", LOOP = [[Interface\AddOns\EbonAPI-AutoCallboard\Media\Loop]] }
RT.BoardPanel = P

P.state = {
  view = "map", tab = CATEGORY.OPEN_WORLD, kind = CATEGORY.OPEN_WORLD, continent = 3,
  filter = { text = "", types = {}, crafts = {} },
}
local S = P.state

local BLUE = "|cff6fa8ff"
local SHINE = { 1, 1, 1, 0.25 }
local DOORS = { [CATEGORY.DUNGEON] = true, [CATEGORY.RAID] = true, [CATEGORY.TORMENT] = true }
local LOADING = [[Interface\Glues\LoadingScreens\LoadScreen]]

P.SOLID = Bricks.media("solid")
P.CIRCLE = Bricks.media("circle")

Core.GAINS = {
  { field = "ashes", icon = [[Interface\AddOns\ProjectEbonhold\assets\inv_soulash]] },
  { field = "copper", icon = [[Interface\Icons\INV_Misc_Coin_01]], coin = [[Interface\MoneyFrame\UI-GoldIcon]] },
  { field = "xp", icon = [[Interface\Icons\XP_Icon]] },
  { field = "shards", icon = [[Interface\Icons\inv_10_jewelcrafting3_soulcage_frost]] },
  { field = "orbs", icon = [[Interface\Icons\inv_112_arcane_orb]] },
  { field = "artisan", icon = [[Interface\Icons\ability_argus_soulbombdebufflarge]] },
}

local SCREENS = {
  UTGARDEPINNACLE = "UtgardePinnecle", THENEXUS = "Nexus70", THEOCULUS = "Nexus80", AZJOLNERUB = "AzjolNerub76",
  AHNKALET = "AzjolUpperCity", THEVIOLETHOLD = "DalaranPrison", HALLSOFSTONE = "Ulduar77", HALLSOFLIGHTNING = "Ulduar80",
  OLDSTRATHOLME = "OldStrathome", THEFORGEOFSOULS = "Icecrown5man", CHAMBEROFASPECTS = "ChamberBlack",
  ONYXIAENCOUNTER = "Raid", VAULTOFARCHAVON = "Wintergrasp", CAVERNSOFTIME = "CavernsTime",
  MAGISTERSTERRACE = "Sunwell5Man", SERPENTSHRINECAVERN = "Coilfang", HYJALPAST = "Hyjal",
  STORMWINDSTOCKADES = "StormwindStockade", SCARLETMONASTERY = "Monastery", ZULFARAK = "ZulFarrak",
  STRATHOLME = "Strathome", AQRUINS = "AhnQiraj20man", AQTEMPLE = "AhnQiraj40man",
}

local UNPAINTED = { [46] = "OnyxiaEncounter", [209] = "OldStratholme", [255] = "HallsofReflection" }

function P.Turn(tab)
  if tab ~= S.tab then S.tab, S.area, S.lfg = tab, nil, nil end
end

function P.Follow(card)
  P.Turn(card.state and card.category or P.OUT)

  if not card.state then S.kind = card.category end
end

function P.Category(id)
  for _, each in ipairs(State.CallboardCategories()) do
    if each.id == id then return each end
  end
end

function P.Filter()
  local on = RT.state.boardFilters

  return {
    text = S.filter.text, gain = on and S.filter.gain or nil, near = on and S.near,
    category = S.tab ~= P.OUT and S.tab or on and S.kind or nil,
    types = on and S.tab == CATEGORY.OPEN_WORLD and S.filter.types or {},
    crafts = on and S.tab == CATEGORY.PROFESSION and S.filter.crafts or {},
  }
end

function P.HasDoors()
  return DOORS[P.Filter().category]
end

local function artOf(lfg)
  return UNPAINTED[lfg] or select(10, GetLFGDungeonInfo(lfg)) or ""
end

function P.DoorIcon(lfg)
  return [[Interface\AddOns\EbonAPI-AutoCallboard\Media\Doors\]] .. artOf(lfg)
end

function P.Screen(lfg)
  local art = artOf(lfg)

  return LOADING .. (SCREENS[string.upper(art)] or art)
end

function P.IsRaid(lfg)
  return EbonAPI.ClientData.Dungeon(lfg).raid
end

function P.Count(key, number)
  return format(number > 1 and L[key .. "_MANY"] or L[key .. "_ONE"], number)
end

function P.Amount(gain, source, least)
  local value = tonumber(source[gain.field]) or 0

  if gain.coin then value = floor(value / 10000 + 0.5) end

  if value > least then return (gain.coin and Format.number or Format.short)(value), gain.coin or gain.icon end
end

function P.Gains(source, gap)
  local parts = {}

  for _, gain in ipairs(Core.GAINS) do
    local text, icon = P.Amount(gain, source, gain.field == "shards" and 1 or 0)

    if text then parts[#parts + 1] = text .. " |T" .. icon .. ":0|t" end
  end

  return concat(parts, gap or "  ")
end

function P.Total(cards)
  local total = {}

  for _, card in ipairs(cards) do
    for _, gain in ipairs(Core.GAINS) do
      total[gain.field] = (total[gain.field] or 0) + (tonumber(card.quest[gain.field]) or 0)
    end
  end

  return total
end

function P.IsDone(step)
  for _, card in ipairs(step.cards) do
    if not RT.IsRendered(card) then return false end
  end

  return true
end

function P.Share(cards, inside)
  local taken = 0

  for _, card in ipairs(cards) do
    if inside(card) then taken = taken + 1 end
  end

  return taken > 0 and taken < #cards and taken .. "/" .. #cards or tostring(#cards)
end

function P.Free(cards)
  local list = {}

  for _, card in ipairs(cards) do
    if not RT.IsRendered(card) then list[#list + 1] = card end
  end

  return list
end

function P.Groups(cards)
  local found, all = {}, {}

  for _, card in ipairs(cards) do
    local key = card.place or card.trade or "k" .. card.kind
    local group = found[key]

    if not group then
      group = { key = key, area = card.area, lfg = card.lfg, trade = card.trade, low = 99, cards = {},
        text = card.place and RT.PlaceName(card.place) or card.craft or L.KIND_NAMES[card.kind] }
      group.name = fold(group.text)
      group.rank = (card.area and "0" .. fold(RT.PlaceName(card.area)) or "1") .. "|"
        .. (card.lfg and (P.IsRaid(card.lfg) and 2 or 1) or 0) .. "|" .. group.name
      found[key], all[#all + 1] = group, group
    end

    local level = tonumber(card.quest.level) or 0

    if level > 0 then group.low = min(group.low, level) end

    group.cards[#group.cards + 1] = card
  end

  sort(all, function(a, b) return a.rank < b.rank end)

  return all
end

function P.Distance(card)
  local here, point = RT.PlayerWorldPoint(), RT.CardPoint(card)

  if here and point and here.map == point.map then
    return format(L.PANEL_METRES, Format.number(floor(RT.Apart(here, point) / 10 + 0.5) * 10))
  end
end

function P.State(card)
  if not card.state then return Palette.code("muted") .. L.BOARD_ABSENT .. "|r" end

  if RT.IsRendered(card) then return Palette.code("heading") .. L.BOARD_RENDERED .. "|r" end

  if card.state == STATE.COMPLETE then return Palette.code("success") .. L.CONTRACT_STATE_NAMES[card.state] .. "|r" end

  return card.state == STATE.ACCEPTED and BLUE .. L.CONTRACT_STATE_NAMES[card.state] .. "|r" or nil
end

local function turns(card)
  local left = card.state and card.cadence ~= CADENCE.ONCE and select(card.cadence + 1, State.CallboardResets())

  return tonumber(card.quest.done) or 0, card.quest.max, left and Format.duration(left)
end

function P.Progress(card)
  local state, done, most, left = P.State(card), turns(card)

  if not left or done == 0 or card.state == STATE.COMPLETE then return state end

  local rendered = format("%s%s %d/%d|r", Palette.code("heading"), L.BOARD_RENDERED, done, most)

  if card.state == STATE.EXHAUSTED then return rendered .. " · " .. left end

  return state and not RT.IsRendered(card) and state .. " · " .. rendered or rendered
end

function P.Renewal(card)
  local done, most, left = turns(card)

  return left and format(L.BOARD_DONE_COUNT, done, most, left) or nil
end

function P.Title(card)
  local level = tonumber(card.quest.level)

  if not level or level <= 0 then return card.title end

  local color = GetQuestDifficultyColor(level)

  return format("|cff%02x%02x%02x[%d]|r %s", color.r * 255, color.g * 255, color.b * 255, level, card.title)
end

function P.Warning(card)
  local above = Core.outleveledAbove(card.quest)

  if above <= 0 then return nil end

  if Core.paysNothing(card.quest) then return format(L.QUEST_TOOLTIP_OUTLEVELED, above) end

  return format(L.QUEST_TOOLTIP_OUTLEVELED_PARTIAL, floor(tonumber(card.quest.payPct) or 0), above)
end

function P.TipLine(tip, text, key, wrap)
  if text and text ~= "" then
    local color = Palette.THEME[key]

    tip:AddLine(text, color[1], color[2], color[3], wrap)
  end
end

local CARD_TIP = {
  key = function(self)
    local card = self.card

    if card and card.recipe then return select(2, P.CraftLines(card)) end

    return card and concat({ card.key, card.title, tostring(card.state), P.Renewal(card) or "", card.quest.payPct or 0,
      RT.IsRendered(card) and 1 or 0 }, ":")
  end,
  fill = function(self, tip)
    local card = self.card

    if card.recipe then
      for _, line in ipairs((P.CraftLines(card))) do P.TipLine(tip, line[1], line[2]) end

      return
    end

    P.TipLine(tip, P.Title(card), "text")
    P.TipLine(tip, card.goal, "text", true)
    P.TipLine(tip, card.state and P.State(card), "text")
    P.TipLine(tip, P.Renewal(card), "muted")
    P.TipLine(tip, P.Gains(card.quest), "text")
    P.TipLine(tip, P.Warning(card), "caution", true)
    P.TipLine(tip, self.tipHint and L[self.tipHint], "muted")
  end,
}

function P.CardTip(frame, hint)
  frame.tipHint = hint
  Tip.bind(frame, CARD_TIP)
end

function P.Hint(frame, read)
  Tip.bind(frame, Bricks.tipOf(read))
end

function P.Levels(cards)
  local low, high

  for _, card in ipairs(cards) do
    local level = tonumber(card.quest.level) or 0

    if level > 0 then low, high = min(low or level, level), max(high or level, level) end
  end

  if not low or low >= MAX_PLAYER_LEVEL then return "" end

  local color = GetQuestDifficultyColor(high)

  return format("  |cff%02x%02x%02x%s|r", color.r * 255, color.g * 255, color.b * 255, low == high and low or low .. "-" .. high)
end

local function best(cards)
  local top = {}

  for _, card in ipairs(cards) do
    for _, gain in ipairs(Core.GAINS) do top[gain.field] = max(top[gain.field] or 0, tonumber(card.quest[gain.field]) or 0) end
  end

  return P.Gains(top)
end

function P.PlaceTip(button)
  P.Hint(button, function(self)
    local place, now = self.place, P.now
    local area, lines, open, doors, mine = place > 0 and place, {}, {}, {}, 0
    local cards = {}

    for _, card in ipairs(now.all) do
      if card.place == place or area and card.area == area then
        cards[#cards + 1] = card

        if not card.lfg then
          open[#open + 1] = card
        elseif area then
          doors[card.place] = (doors[card.place] or 0) + 1
        end

        if now.inside(card) then mine = mine + 1 end
      end
    end

    if area then
      for door, count in pairs(doors) do lines[#lines + 1] = RT.PlaceName(door) .. " : " .. count end

      sort(lines)

      if #open > 0 then insert(lines, 1, P.Count("BOARD_OUTSIDE", #open)) end
    else
      lines[1] = (P.IsRaid(-place) and L.BOARD_RAID or L.BOARD_DUNGEON) .. " · " .. RT.PlaceName(RT.DoorOf(-place).area)
      lines[2] = P.Count("BOARD_CONTRACTS", #cards)
    end

    if mine > 0 then lines[#lines + 1] = P.Count("BOARD_INSIDE", mine) end

    local gains = best(cards)

    if gains ~= "" then lines[#lines + 1] = format(L.BOARD_UP_TO, gains) end

    return RT.PlaceName(place) .. P.Levels(open), concat(lines, "\n")
  end)
end

function P.Served(english, values)
  return (string.gsub(EbonAPI.Ebonhold.Text(english), "{(%w+)}", values))
end

function P.Shown(frame, on)
  if on then frame:Show() else frame:Hide() end
end

function P.Ease(id, duration, act)
  local start = GetTime()

  local function step()
    local part = min(1, (GetTime() - start) / duration)

    if part == 1 then RT.api:Untick(id) end

    P.Guarded(act, 1 - (1 - part) ^ 3, part)
  end

  step()
  RT.api:Tick(id, 0.01, step)
end

function P.Reel(build, parent)
  local reel = { count = 0 }

  function reel:Start()
    self.count = 0
  end

  function reel:Take()
    self.count = self.count + 1
    self[self.count] = self[self.count] or build(parent)
    self[self.count]:Show()

    return self[self.count]
  end

  function reel:Finish()
    for i = self.count + 1, #self do self[i]:Hide() end
  end

  return reel
end

function P.Sheet(parent, kinds)
  local scroll, reels, items = Bricks.create("scroll", parent), {}, {}

  scroll:SetMode("VERTICAL")

  for kind, build in pairs(kinds) do reels[kind] = P.Reel(build, scroll.child) end

  local function paint()
    local top = scroll:Offset()
    local bottom = top + scroll.viewHeight

    for _, reel in pairs(reels) do reel:Start() end

    for _, item in ipairs(items) do
      if item.y + item.h > top and item.y < bottom then
        local row = reels[item.kind]:Take()

        row:SetPoint("TOPLEFT", scroll.child, "TOPLEFT", item.x, -item.y)
        row:SetWidth(item.w)
        row:SetHeight(item.h)
        row:Fill(item)
      end
    end

    for _, reel in pairs(reels) do reel:Finish() end
  end

  scroll.bar:HookScript("OnValueChanged", function() P.Guarded(paint) end)

  function scroll:Place(width, height)
    self:SetWidth(width)
    self:SetHeight(height)
    self:SetView(width - Bricks.value("widgets.scroll.width") - 2, height)
  end

  function scroll:Fill(list, height)
    items = list
    self:SetContentHeight(height)
    paint()
  end

  function scroll:Shown(kind)
    return reels[kind]
  end

  return scroll
end

function P.List(width)
  local list = { height = 0, width = width }

  function list:Add(kind, height, item)
    item.kind, item.x, item.y, item.w, item.h = kind, 0, self.height, self.width, height
    self[#self + 1] = item
    self.height = self.height + height
  end

  function list:Pairs(kind, height, cards, fields)
    local half = (self.width - 6) / 2

    for i, card in ipairs(cards) do
      local item = { kind = kind, card = card, x = i % 2 == 0 and half + 6 or 0, y = self.height, w = half, h = height }

      for name, value in pairs(fields or {}) do item[name] = value end

      self[#self + 1] = item

      if i % 2 == 0 or i == #cards then self.height = self.height + height end
    end
  end

  return list
end

function P.Text(parent, role, color, justify)
  local text = Bricks.text(parent, role, color)

  text:SetJustifyH(justify or "LEFT")
  text:SetWordWrap(false)

  return text
end

function P.Resize(text, size, file)
  local font, _, flags = text:GetFont()

  text:SetFont(file or font, size, flags)
end

function P.Outlined(parent, role)
  local text = P.Text(parent, role, "title", "CENTER")

  Bricks.font(text, role, "OUTLINE")
  text:SetTextColor(1, 1, 1)

  return text
end

function P.Fill(parent, layer, r, g, b, a)
  local texture = parent:CreateTexture(nil, layer)

  texture:SetTexture(P.SOLID)
  texture:SetVertexColor(r, g, b, a or 1)

  return texture
end

function P.Tint(object, method, color)
  if type(color) == "table" then object[method](object, unpack(color)) else Bricks.paint(object, method, color) end
end

function P.Dot(parent, layer, size, key)
  local dot = parent:CreateTexture(nil, layer)

  dot:SetTexture(P.CIRCLE)
  dot:SetWidth(size)
  dot:SetHeight(size)
  P.Tint(dot, "SetVertexColor", key)

  return dot
end

function P.Hover(button)
  local glow = P.Fill(button, "HIGHLIGHT", 1, 0.75, 0.3, 0.14)

  glow:SetAllPoints(button)
end

function P.Box(kind, parent, role)
  local box = CreateFrame(kind, nil, parent)
  local rim, fill = P.Fill(box, "BACKGROUND", 0, 0, 0), P.Fill(box, "BORDER", 0, 0, 0)

  rim:SetAllPoints(box)
  fill:SetPoint("TOPLEFT", box, "TOPLEFT", 1, -1)
  fill:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -1, 1)
  box.text = P.Text(box, role, "title", "CENTER")
  box.text:SetPoint("CENTER", box, "CENTER", 0, 0)

  function box:Paint(rimKey, fillKey, textKey)
    P.Tint(rim, "SetVertexColor", rimKey)
    P.Tint(fill, "SetVertexColor", fillKey)
    P.Tint(self.text, "SetTextColor", textKey)
  end

  function box:SetLabel(text)
    if not text then return self:Hide() end

    self.text:SetText(text)
    self:SetWidth(max(self:GetHeight(), self.text:GetStringWidth() + (role == "small" and 6 or 16)))
    self:Show()
  end

  return box
end

function P.Plate(parent, onClick)
  local plate = P.Box("Button", parent, "normal")

  plate:SetHeight(23)
  plate:Paint("border", "bg", "heading")
  P.Hover(plate)
  plate:SetScript("OnClick", function(self) P.Guarded(onClick, self) end)

  return plate
end

function P.Pair(parent, high, keys, pick)
  local pair = CreateFrame("Frame", nil, parent)

  pair:SetHeight(high)

  for i, key in ipairs(keys) do
    local plate = P.Plate(pair, function()
      pick(key)
      P.Refresh()
    end)

    plate:SetHeight(high)
    plate:SetPoint("LEFT", pair[i - 1] or pair, i > 1 and "RIGHT" or "LEFT", i > 1 and 1 or 0, 0)
    pair[i] = plate
  end

  function pair:Fill(chosen, labels)
    local wide = #self - 1

    for i, plate in ipairs(self) do
      local on = keys[i] == chosen

      plate:SetLabel(labels[i])
      plate:Paint("border", on and "heading" or "bg", on and "bg" or "heading")
      wide = wide + plate:GetWidth()
    end

    self:SetWidth(wide)
  end

  return pair
end

function P.Choice(parent, item)
  local button = RT.api:Create("picture", parent, {
    item = item, size = P.CHOICE,
    icon = function(self) return self.spec.item.icon end,
    coords = function(self) return self.spec.item.coords end,
    lit = function(self)
      local each = self.spec.item

      return not each.empty and (each.on() or not each.any())
    end,
    onClick = function(self)
      P.Guarded(self.spec.item.click)
      P.Refresh()
    end,
  })
  local seat, badge, refresh = P.Fill(button, "BORDER", 0.35, 0.29, 0.2), P.Outlined(button, "small"), button.kitRefresh

  P.Resize(badge, select(2, badge:GetFont()) - 1)
  badge:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 2, 0)

  function button:kitRefresh()
    refresh(self)
    badge:SetText(self.spec.item.badge or "")
    Bricks.paint(seat, "SetVertexColor", self.spec.item.on() and "heading" or "borderDim")
  end

  button:Refresh()
  seat:SetPoint("TOPLEFT", button, "TOPLEFT", -1, 1)
  seat:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 1, -1)
  P.Hint(button, function(self) return self.spec.item.tip() end)

  return button
end

function P.Strip(parent, gap, down)
  local strip, pace = CreateFrame("Frame", nil, parent), P.CHOICE + gap

  strip:SetWidth(P.CHOICE)
  strip:SetHeight(P.CHOICE)

  function strip:Fill(items)
    for i, item in ipairs(items) do
      if self[i] then
        self[i].spec.item = item
        self[i]:Refresh()
      else
        self[i] = P.Choice(self, item)
        self[i]:SetPoint("TOPLEFT", self, "TOPLEFT", down and 0 or (i - 1) * pace, down and (1 - i) * pace or 0)
      end
    end

    for i, button in ipairs(self) do P.Shown(button, i <= #items) end

    self[down and "SetHeight" or "SetWidth"](self, max(1, #items * pace - gap))
  end

  return strip
end

local function itemOf(key, icon, name, count, chosen, pick)
  return {
    icon = icon, empty = count == 0,
    on = function() if pick then return key == chosen end return chosen[key] == true end,
    any = function() return pick ~= nil or next(chosen) ~= nil end,
    click = function()
      if not pick then chosen[key] = not chosen[key] or nil elseif count > 0 then pick(key) end
    end,
    tip = function() return name, P.Count("BOARD_CONTRACTS", count) end,
  }
end

function P.AimItems(counts)
  local items = {}

  for kind = 1, 3 do
    local look = Core.KINDS[kind]

    items[kind] = itemOf(kind, [[Interface\Icons\]] .. look.icon, L.KIND_NAMES[kind], counts[kind] or 0, S.filter.types)
    items[kind].badge = look.badge
  end

  return items
end

function P.CraftItems(counts, chosen, pick)
  local items = {}

  for i, craft in ipairs(RT.Crafts()) do
    items[i] = itemOf(craft.trade, craft.icon, craft.name, counts[craft.trade] or 0, pick and chosen or S.filter.crafts, pick)
  end

  return items
end

function P.KindItems()
  local items, counts = {}, {}

  for _, card in ipairs(RT.AbsentCards()) do counts[card.category] = (counts[card.category] or 0) + 1 end

  for _, each in ipairs(State.CallboardCategories()) do
    if not each.hideEmpty then
      items[#items + 1] = itemOf(each.id, each.icon, each.name, counts[each.id] or 0, S.kind, function(kind)
        S.kind, S.area, S.lfg = kind, nil, nil
      end)
    end
  end

  return items
end

function P.Link(parent, onClick, role, color)
  local link = CreateFrame("Button", nil, parent)

  link.text = P.Text(link, role or "normal", color or "heading")
  link.text:SetPoint("LEFT", link, "LEFT", 0, 0)
  link:SetScript("OnClick", function(self) P.Guarded(onClick, self) end)
  link:SetScript("OnMouseDown", function(self) self.text:SetPoint("LEFT", self, "LEFT", 1, -1) end)
  link:SetScript("OnMouseUp", function(self) self.text:SetPoint("LEFT", self, "LEFT", 0, 0) end)
  link:SetHeight(18)

  function link:SetLabel(text)
    self.text:SetText(text)
    self:SetWidth(self.text:GetStringWidth() + 2)
  end

  return link
end

function P.Glyph(parent, name, size, onClick)
  local button = CreateFrame("Button", nil, parent)
  local art = button:CreateTexture(nil, "ARTWORK")

  button:SetWidth(size + 4)
  button:SetHeight(size + 6)
  art:SetPoint("CENTER", button, "CENTER", 0, 0)
  art:SetWidth(size)
  art:SetHeight(size)
  art:SetTexture(Bricks.media("icons"))
  art:SetTexCoord(Bricks.glyphCoords(name))
  Bricks.paint(art, "SetVertexColor", "muted")
  button:SetScript("OnClick", function(self) P.Guarded(onClick, self) end)
  Tip.bind(button, Bricks.tipOf(function(self) return self.tipLabel end))
  button:HookScript("OnEnter", function() Bricks.paint(art, "SetVertexColor", "title") end)
  button:HookScript("OnLeave", function() Bricks.paint(art, "SetVertexColor", "muted") end)

  return button
end

function P.Tick(parent, onClick)
  local tick = RT.api:Create("toggle", parent, { onChange = function(self) P.Guarded(onClick, self) end })
  local width, height = tick.box:GetWidth(), tick.box:GetHeight()

  tick.spec.width = width
  tick:SetWidth(width)
  tick:SetHeight(height)

  function tick:SetState(state)
    self:SetValue(state ~= "none")

    if self.mark then self.mark:SetAlpha(state == "some" and Core.PARTIAL_ALPHA or 1) end
  end

  return tick
end

function P.StateOf(cards, test)
  local count = 0

  for _, card in ipairs(cards) do
    if test(card) then count = count + 1 end
  end

  return count == 0 and "none" or count == #cards and "all" or "some", count
end

function P.Loop(parent, onClick)
  local loop = RT.api:Create("picture", parent, {
    icon = P.LOOP, size = 14,
    lit = function(self) return self.on == true end,
    onClick = function(self) P.Guarded(onClick, self) end,
  })

  Tip.bind(loop, Bricks.tipOf(function(self) return self.on and L.BOARD_LOOP_ON or L.BOARD_LOOP_OFF end))

  function loop:SetOn(on)
    self.on = on
    self:SetAlpha(on and 1 or 0.4)
    self:Refresh()
  end

  return loop
end

function P.CanLoop(card)
  return card.cadence ~= CADENCE.ONCE
end

function P.Face(parent, size)
  local face = RT.api:Create("portrait", parent, { size = size, ringInset = 4 })
  local show = face.SetIcon

  face:SetGameRing(true)

  local above = CreateFrame("Frame", nil, face)

  above:SetAllPoints(face)
  above:SetFrameLevel(face:GetFrameLevel() + 5)
  face.count = P.Outlined(above, "small")
  face.count:SetPoint("BOTTOMRIGHT", face, "BOTTOMRIGHT", 5, -2)
  face.mark = above:CreateTexture(nil, "OVERLAY")
  face.mark:SetWidth(size / 2 + 1)
  face.mark:SetHeight(size / 2 + 1)
  face.mark:SetPoint("BOTTOMLEFT", face, "BOTTOMLEFT", -6, -3)

  function face:SetArt(path, dim)
    if path ~= self.path then
      show(self, path)
      if string.find(path, "AutoCallboard", 1, true) then self.icon:SetTexture(path) end
    end

    local light = dim and 0.6 or 1

    self.icon:SetDesaturated(dim and true or false)
    self.icon:SetVertexColor(light, light, light)
  end

  function face:SetCard(card)
    local dim, count, useful = not card.state or RT.IsRendered(card), card.count > 1 and card.kind < 4 and card.count or "", false

    if card.recipe then dim, count, useful = P.CraftLook(card) end

    P.Seat(self, card.recipe and card)
    self:SetArt(card.good or card.icon, dim)
    self.count:SetText(count)

    if self.gameRing then self.gameRing:SetVertexColor(1, useful and 0.82 or 1, useful and 0 or 1) end

    self.mark:SetTexture(card.state == STATE.COMPLETE and [[Interface\GossipFrame\ActiveQuestIcon]]
      or card.state == STATE.ACCEPTED and [[Interface\GossipFrame\IncompleteQuestIcon]] or nil)
  end

  return face
end

function P.Medal(parent, size, icon, read, onClick)
  local face = P.Face(parent, size)
  local button = CreateFrame("Button", nil, face)

  face:SetArt([[Interface\Icons\]] .. icon)
  button:SetAllPoints(face)
  P.Hint(button, read)

  if onClick then
    P.Dot(button, "HIGHLIGHT", size, SHINE):SetPoint("CENTER", button, "CENTER", 0, 0)
    button:SetScript("OnClick", function(self) P.Guarded(onClick, self) end)
  end

  return face
end

function P.Medals(parent, size, gap, claims)
  local column, board = CreateFrame("Frame", nil, parent), nil

  local function seat(...)
    local medal = P.Medal(column, size, ...)

    medal:SetPoint("TOP", column, "TOP", 0, -#column * (size + gap))
    column[#column + 1] = medal

    return medal
  end

  local active = seat("INV_Misc_Note_02", function() return L.BOARD_UNDER_WAY end, function(self) P.OpenJournal(self) end)
  local claim = claims and seat("INV_Box_01", function()
    if board.claimable == 0 then return L.BOARD_TO_CLAIM end

    return L.BOARD_CLAIM, P.Count("BOARD_CONTRACTS", board.claimable)
  end, function()
    if board.claimable > 0 then RT.SendBoardClaim(0) end
  end)
  local log = seat("INV_Misc_Book_09", function()
    local lines = {}

    for i, key in ipairs({ "BOARD_UNDER_WAY", "BOARD_TO_CLAIM", "BOARD_OTHER_QUESTS" }) do
      if board[i] > 0 then lines[#lines + 1] = format("%s (%d)", L[key], board[i]) end
    end

    lines[#lines + 1] = format(L.BOARD_ROOM_LEFT, P.Room())

    return L.BOARD_JOURNAL, concat(lines, "\n")
  end)
  local tier = seat("INV_Misc_Bone_Skull_02", function() return L.LISTS_MENU_DIFFICULTY, RT.FormatDifficultyStatus() end,
    EbonAPI.Ebonhold.OpenHardmode)

  column:SetWidth(size)
  column:SetHeight(#column * (size + gap) - gap)

  function column:Fill()
    local held, current = MAX_QUESTLOG_QUESTS - P.Room(), RT.GetCurrentDifficulty()

    board = RT.GetBoardSummary() or { accepted = 0, claimable = 0, ready = 0 }
    board[1], board[2], board[3] = board.accepted, board.ready, held - board.accepted - board.ready
    active.count:SetText(board.accepted)

    if claim then claim.count:SetText((board.claimable > 0 and "|cff1eff00" or "") .. board.claimable) end

    log.count:SetText(format(P.Room() > 0 and "%d / %d" or "|cffff5a4a%d / %d", held, MAX_QUESTLOG_QUESTS))
    tier.count:SetText(current and Core.difficultyLabel(current, "%s") or "")
  end

  column:RegisterEvent("QUEST_LOG_UPDATE")
  column:SetScript("OnEvent", function(self) P.Guarded(self.Fill, self) end)

  return column
end

function P.Guarded(run, ...)
  local ok, err = pcall(run, ...)

  if not ok then P.Break(err) end

  return ok
end
