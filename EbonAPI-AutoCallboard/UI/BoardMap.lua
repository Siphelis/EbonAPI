local L = AutoCallboardLocale
local RT = AutoCallboardRuntime

local Bricks, ClientData, Ebonhold = EbonAPI.Bricks, EbonAPI.ClientData, EbonAPI.Ebonhold
local P = RT.BoardPanel
local S = P.state

local ipairs, pairs, next, tonumber, tostring = ipairs, pairs, next, tonumber, tostring
local abs, cos, floor, max, min, sin, sqrt = math.abs, math.cos, math.floor, math.max, math.min, math.sin, math.sqrt
local concat, match, sort = table.concat, string.match, table.sort

local WIDE, HIGH = P.WIDE, P.HIGH
local FULL = WIDE * 668 / 1002
local CUT = (FULL - HIGH) / 2
local CONTINENTS = { "Kalimdor", "Azeroth", "Expansion01", "Northrend" }
local SHIFT = {
  BladesEdgeMountains = -19, Netherstorm = -16, Zangarmarsh = -30, Hellfire = -33, Nagrand = -26, TerokkarForest = -33,
  ShadowmoonValley = -40, HowlingFjord = -30, Dragonblight = -35, BoreanTundra = 19,
}
local THUMB, THUMB_HIGH, THUMB_GAP = 82, 47, 8
local ZOOM_TIME = 0.26
local PASSES = 160
local ROUTE = [[Interface\AddOns\EbonAPI-AutoCallboard\Media\Line]]
local ROUTE_LOOKS, ROUTE_TEXELS = { { "ARTWORK", 4.5, 0, 0, 0, 0.7 }, { "OVERLAY", 2.5, 1, 0.82, 0, 1 } }, 32
local KEPT = 24
local PAPER, INK = { 0.88, 0.75, 0.48 }, { 0.22, 0.12, 0.04 }
local SEALS = [[Interface\AddOns\EbonAPI-AutoCallboard\Media\Seals]]
local WAXES = {
  { { 0.86, 0.64, 0.41 }, { 0.14, 0.06, 0.02 } },
  { { 0.93, 0.64, 0.52 }, { 0.22, 0.02, 0.01 } },
  { { 0.81, 0.71, 0.55 }, { 0.23, 0.14, 0.06 } },
}

local continents, laid, laidCount = {}, {}, 0

function P.FileOf(area)
  local areas = Ebonhold.Service("CallboardMapAreas")

  return areas and areas[area] and areas[area].name
end

local function onMap(file, point)
  if point then return Ebonhold.MapPoint(file, point.y, point.x, tonumber(match(point.map, "^%d+"))) end
end

local function spot(file, point)
  local x, y = onMap(file, point)

  if x then return x * WIDE, y * FULL - CUT end
end

local function continentAt(point)
  for i, file in ipairs(CONTINENTS) do
    if onMap(file, point) then return i end
  end
end

function P.ContinentOf(place)
  continents[place] = continents[place] or continentAt(RT.PlacePoint(place))

  return continents[place]
end

function P.ContinentHere()
  return continentAt(RT.PlayerWorldPoint()) or P.ContinentOf(RT.PlayerPlace() or 0)
end

function P.ContinentName(index)
  return ClientData.ZoneName(CONTINENTS[index]) or select(index, GetMapContinents()) or ""
end

local function tiles(parent, layer, width)
  local unit, set = width / 1002, {}

  for i = 1, 12 do
    local tile, column, line = parent:CreateTexture(nil, layer), (i - 1) % 4, floor((i - 1) / 4)
    local wide, high = column == 3 and 234 or 256, line == 2 and 156 or 256

    tile:SetPoint("TOPLEFT", parent, "TOPLEFT", column * 256 * unit, -line * 256 * unit)
    tile:SetWidth(wide * unit)
    tile:SetHeight(high * unit)
    tile:SetTexCoord(0, wide / 256, 0, high / 256)
    set[i] = tile
  end

  return function(file)
    for i, tile in ipairs(set) do tile:SetTexture([[Interface\WorldMap\]] .. file .. "\\" .. file .. i) end
  end, set
end

local function part(items, high, walls)
  for turn = 1, PASSES do
    local moved = false

    for i = 1, #items - 1 do
      local a = items[i]

      for j = i + 1, #items do
        local b = items[j]
        local dx, dy, room = b.x - a.x, b.y - a.y, a.r + b.r + 3

        if abs(dx) < room and abs(dy) < room then
          if dx == 0 and dy == 0 then dx, dy = cos(i + j), sin(i + j) end

          local far = sqrt(dx * dx + dy * dy)

          if far < room - 0.1 then
            local push = (room - far) / far / 2

            a.x, a.y, b.x, b.y, moved = a.x - dx * push, a.y - dy * push, b.x + dx * push, b.y + dy * push, true
          end
        end
      end
    end

    for _, item in ipairs(items) do
      local r = item.r

      item.x, item.y = min(WIDE - r - 4, max(r + 4, item.x)), min(high - r - 4, max(r + 4, item.y))

      for _, wall in ipairs(walls) do
        local left, right = item.x + r - wall[1], wall[3] - item.x + r
        local up, down = item.y + r - wall[2], wall[4] - item.y + r

        if left > 0 and right > 0 and up > 0 and down > 0 then
          local axis, step

          for _, way in ipairs({
            { "x", -left, wall[1] > 40 }, { "x", right, wall[3] < WIDE - 40 },
            { "y", -up, wall[2] > 40 }, { "y", down, wall[4] < high - 40 },
          }) do
            if way[3] and (not step or abs(way[2]) < abs(step)) then axis, step = way[1], way[2] end
          end

          item[axis], moved = item[axis] + step, true
        end
      end
    end

    if not moved then return end
  end
end

local function settle(items, high, walls)
  local keys = {}

  sort(items, function(a, b) return a.key < b.key end)

  for i, item in ipairs(items) do keys[i] = item.key end

  local signature = concat({ S.continent, S.area or 0, #walls, concat(keys, ",") }, "|")
  local seats = laid[signature]

  if not seats then
    part(items, high, walls)

    if laidCount >= KEPT then laid, laidCount = {}, 0 end

    seats, laidCount = {}, laidCount + 1
    laid[signature] = seats

    for i, item in ipairs(items) do seats[i] = { item.x, item.y } end
  end

  for i, item in ipairs(items) do item.x, item.y = seats[i][1], seats[i][2] end
end

local function mark(map, size)
  local button = CreateFrame("Button", nil, map.canvas)

  button:SetWidth(size)
  button:SetHeight(size)
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")

  function button:Seat(item)
    self.item, self.card = item, item.card
    self:SetPoint("CENTER", map.canvas, "TOPLEFT", item.x, -item.y)
  end

  return button
end

local function cardMark(map)
  local button = mark(map, 30)

  button.glow = P.Dot(button, "BACKGROUND", 34, "title")
  button.glow:SetPoint("CENTER", button, "CENTER", 0, 0)
  button.face = P.Face(button, 24)
  button.face:SetPoint("CENTER", button, "CENTER", 0, 0)
  button.badge = CreateFrame("Frame", nil, button.face)
  button.badge:SetWidth(14)
  button.badge:SetHeight(14)
  button.badge:SetPoint("TOPRIGHT", button, "TOPRIGHT", 3, 3)
  P.Dot(button.badge, "BACKGROUND", 14, INK):SetAllPoints(button.badge)
  P.Dot(button.badge, "BORDER", 12, PAPER):SetPoint("CENTER", button.badge, "CENTER", 0, 0)
  button.badge.art = button.badge:CreateTexture(nil, "ARTWORK")
  button.badge.art:SetPoint("CENTER", button.badge, "CENTER", 0, 0)
  P.Tint(button.badge.art, "SetVertexColor", INK)
  button:SetScript("OnClick", function(self, mouse)
    if mouse == "RightButton" then P.Guarded(P.OpenSheet, self.card, self) else P.Guarded(P.Toggle, { self.card }) end
  end)
  button:SetScript("OnEnter", function(self) P.Light(self.card) end)
  button:SetScript("OnLeave", function() P.Light(nil) end)
  P.CardTip(button, "BOARD_RIGHT_CLICK")

  function button:Fill(item, now)
    local taken, looped = now.inside(item.card), now.loops[item.card.key]

    self:Seat(item)
    self.glow:Hide()
    self.face:SetCard(item.card)
    self.face:SetRing(taken and "heading" or nil)

    if taken then
      self.badge.art:SetTexture(looped and P.LOOP or [[Interface\Buttons\UI-CheckBox-Check]])
      self.badge.art:SetWidth(looped and 9 or 17)
      self.badge.art:SetHeight(looped and 9 or 17)
      self.badge:Show()
    else
      self.badge:Hide()
    end
  end

  return button
end

local function stepState(item)
  local mine, done, held = #item.steps > 0, true, #item.cards == 0 and {} or item.cards

  for _, step in ipairs(item.steps) do
    done = done and P.IsDone(step)

    if held ~= item.cards then
      for _, card in ipairs(step.cards) do held[#held + 1] = card end
    end
  end

  return mine, mine and done, held
end

local function doorMark(map)
  local button = mark(map, 38)

  button.face = P.Face(button, 34)
  button.face:SetPoint("CENTER", button, "CENTER", 0, 0)
  button:SetScript("OnClick", function(self) P.Guarded(P.Enter, self.item.lfg) end)
  P.PlaceTip(button)

  function button:Fill(item, now)
    local mine, done, held = stepState(item)
    local size = S.area and 34 or 26

    self:SetWidth(size + 4)
    self:SetHeight(size + 4)
    self.place = -item.lfg
    self:Seat(item)

    if size ~= self.size then
      self.size = size
      self.face:SetSize(size):SetGameRing(true)
    end

    self.face:SetArt(P.DoorIcon(item.lfg), done)
    self.face:SetRing(mine and not done and "heading" or nil)
    self.face.count:SetText(P.Share(held, now.inside))
  end

  return button
end

local function zoneMark(map)
  local button = mark(map, 20)
  local seal, digits = button:CreateTexture(nil, "BORDER"), {}

  seal:SetTexture(SEALS)
  seal:SetPoint("CENTER", button, "CENTER", 0, 0)
  seal:SetWidth(29)
  seal:SetHeight(29)

  for i, layer in ipairs({ "OVERLAY", "ARTWORK" }) do
    local text = P.Text(button, "normal", "title", "CENTER")

    text:SetDrawLayer(layer)
    text:SetFont([[Fonts\MORPHEUS.ttf]], 12.5)
    text:SetShadowOffset(0.8, 0)
    text:SetPoint("CENTER", button, "CENTER", (i - 1) * 1.6 - 0.4, 1 - (i - 1) * 0.8)
    digits[i] = text
  end

  button:SetScript("OnClick", function(self) P.Guarded(P.GoTo, self.item.area) end)
  P.PlaceTip(button)

  function button:Fill(item)
    local mine, done, held = stepState(item)
    local wax, form = done and 3 or mine and 2 or 1, item.area % 4

    self.place = item.area
    self:Seat(item)
    seal:SetTexCoord(form / 4, (form + 1) / 4, (wax - 1) / 4, wax / 4)

    for i, text in ipairs(digits) do
      text:SetText(#held)
      P.Tint(text, "SetTextColor", WAXES[wax][i])
      P.Tint(text, "SetShadowColor", WAXES[wax][i])
    end
  end

  return button
end

local function gather(now, file)
  local items, places = {}, {}
  local only = next(S.filter.types) ~= nil

  for kind in pairs(S.filter.types) do only = only and kind > 3 and kind < 7 end

  local function group(key, make)
    if places[key] == nil then
      local item = make()

      places[key] = item or false

      if item and item.x then
        item.key, item.cards, item.steps = key, {}, {}
        items[#items + 1] = item
      end
    end

    return places[key]
  end

  local function door(lfg)
    return group("d" .. lfg, function()
      local x, y = spot(file, RT.PlacePoint(-lfg))

      return { x = x, y = y, r = S.area and 23 or 18, d = S.area and 19 or 15, lfg = lfg }
    end)
  end

  local function region(area)
    return group("z" .. area, function()
      local x, y = spot(file, RT.PlacePoint(area))

      return { x = x, y = y and y + (SHIFT[P.FileOf(area)] or 0), r = 12, area = area }
    end)
  end

  local function seat(area, lfg)
    if S.area then return lfg and door(lfg) end

    return only and lfg and door(lfg) or region(area)
  end

  for _, card in ipairs(now.shown) do
    if card.area and (S.area and card.area == S.area or not S.area and P.ContinentOf(card.area) == S.continent) then
      local holder = seat(card.area, card.lfg)

      if holder and holder.cards then
        holder.cards[#holder.cards + 1] = card
      elseif S.area and not card.lfg then
        local x, y = spot(file, RT.CardPoint(card) or not card.state and RT.StonePoint(card))

        if x then
          items[#items + 1] = { key = "c" .. card.key, x = x, y = y, r = 15, card = card }
        end
      end
    end
  end

  for _, step in ipairs(now.steps) do
    if S.area and step.area == S.area or not S.area and P.ContinentOf(step.area) == S.continent then
      local holder = seat(step.area, step.lfg)

      if holder and holder.cards then
        holder.steps[#holder.steps + 1] = step
        step.item = holder
      end
    end
  end

  return items
end

local function trail(now, items)
  local points, last, byKey = {}, nil, {}

  for _, item in ipairs(items) do
    if item.card then byKey[item.card.key] = item end
  end

  local function add(item)
    if item and item ~= last then points[#points + 1], last = item, item end
  end

  for _, step in ipairs(now.steps) do
    if not P.IsDone(step) then
      if step.item then
        add(step.item)
      elseif step.area == S.area and not step.lfg then
        for _, card in ipairs(RT.Tour(step.cards, step.place)) do add(byKey[card.key]) end
      end
    end
  end

  return points
end

local function stretch(line, canvas, from, to, thick)
  local dx, dy = to.x - from.x, to.y - from.y
  local ratio = max(sqrt(dx * dx + dy * dy), 1) * ROUTE_TEXELS * thick
  local c, s, w, h = dx / ratio, dy / ratio, abs(dx) + thick, abs(dy) + thick

  local function at(x, y) return 0.5 + (x * c + y * s) / 2, 0.5 + (y * c - x * s) / 2 end

  local ulx, uly = at(-w, -h)
  local llx, lly = at(-w, h)
  local urx, ury = at(w, -h)

  line:SetTexCoord(ulx, uly, llx, lly, urx, ury, at(w, h))
  line:SetWidth(w)
  line:SetHeight(h)
  line:ClearAllPoints()
  line:SetPoint("CENTER", canvas, "TOPLEFT", (from.x + to.x) / 2, -(from.y + to.y) / 2)
end

local function drawTrail(map)
  local before = map.arrow:IsShown() and map.arrow or nil

  map.lines:Start()

  for _, point in ipairs(map.trail) do
    if before then
      for _, look in ipairs(ROUTE_LOOKS) do
        local line = map.lines:Take()

        line:SetDrawLayer(look[1])
        line:SetVertexColor(look[3], look[4], look[5], look[6])
        stretch(line, map.canvas, before, point, look[2])
      end
    end

    before = point
  end

  map.lines:Finish()
end

local function follow(map)
  if S.lfg or not map.file then return end

  local lfg, point = ClientData.DungeonHere(), RT.PlayerWorldPoint()
  local x, y

  if lfg then
    for _, item in ipairs(map.items) do
      if item.lfg == lfg then x, y = item.x - item.d, item.y + item.d - 3 end
    end
  elseif not S.area or RT.PlayerPlace() == S.area then
    x, y = spot(map.file, point)
  end

  local arrow = map.arrow

  if x and arrow.x and abs(arrow.x - x) + abs(arrow.y - y) < 0.5 and arrow:IsShown() then return end

  arrow.x, arrow.y = x, y

  if x then
    arrow:SetPoint("CENTER", map.canvas, "TOPLEFT", x, -y)
    arrow:Show()
  else
    arrow:Hide()
  end

  drawTrail(map)
end

local function hover(map, gone)
  local focus, ground = GetMouseFocus(), map.ground
  local title, file, partX, partY, wide, high, left, top

  if not gone and not S.area and not WorldMapFrame:IsShown() and focus and (focus == map.canvas or focus:GetParent() == map.canvas) then
    if GetCurrentMapContinent() ~= S.continent or GetCurrentMapZone() ~= 0 then
      SetMapZoom(S.continent)
      RT.InvalidatePlayerMap()
    end

    local x, y = GetCursorPosition()
    local scale, centre = ground:GetEffectiveScale(), focus.place and P.Centre(focus.place)

    if centre then
      x, y = centre[1], centre[2] + CUT
    else
      x, y = x / scale - ground:GetLeft(), ground:GetTop() - y / scale
    end

    map.borrowed = true
    title, file, partX, partY, wide, high, left, top = UpdateMapHighlight(x / WIDE, y / FULL)
  elseif map.borrowed then
    map.borrowed = nil

    if not WorldMapFrame:IsShown() then SetMapToCurrentZone() end
  end

  local land = file and ClientData.MapNumber(file)

  if land == map.land then return end

  map.land = land
  map.sign:SetText(land and title or "")

  if land and wide > 0 and high > 0 then
    map.shine:SetTexture([[Interface\WorldMap\]] .. file .. "\\" .. file .. "Highlight")
    map.shine:SetTexCoord(0, partX, 0, partY)
    map.shine:SetWidth(wide * WIDE)
    map.shine:SetHeight(high * FULL)
    map.shine:SetPoint("TOPLEFT", ground, "TOPLEFT", left * WIDE, -top * FULL)
    map.shine:Show()
  else
    map.shine:Hide()
  end
end

local function travel(map, board)
  local canvas = map.canvas

  canvas:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  canvas:RegisterForDrag("LeftButton")
  canvas:SetScript("OnUpdate", function() hover(map) end)
  canvas:SetScript("OnHide", function() hover(map, true) end)
  canvas:SetScript("OnClick", function(_, mouse)
    if mouse == "RightButton" then
      if S.area then P.Guarded(P.Leave) end
    elseif map.land then
      P.Guarded(P.GoTo, map.land)
    end
  end)

  for _, script in ipairs({ "OnDragStart", "OnDragStop" }) do
    canvas:SetScript(script, function() board:GetScript(script)(board) end)
  end
end

local function zoom(map, deep, x, y)
  local from = deep and 0.6 or 1.8

  P.Ease("mapZoom", ZOOM_TIME, function(ease)
    local scale = from + (1 - from) * ease

    map.ground:SetScale(scale)
    map.ground:SetPoint("TOPLEFT", map.child, "TOPLEFT", x * (1 - scale) / scale, (CUT - (y + CUT) * (1 - scale)) / scale)
    map.ground:SetAlpha(ease)
    map.canvas:SetAlpha(ease)
  end)
end

local function turn(map)
  local was, now = map.at, { S.continent, S.area, S.area and P.Centre(S.area) }

  map.at = now

  if not was or was[1] ~= now[1] or was[2] == now[2] then return end

  local centre = now[3] or was[3] or { WIDE / 2, HIGH / 2 }

  zoom(map, now[2] ~= nil, centre[1], centre[2])
end

function P.Centre(area)
  local x, y = spot(CONTINENTS[P.ContinentOf(area) or 0], RT.PlacePoint(area))

  return x and { x, y }
end

local function thumbs(map, parent)
  map.thumbs = {}

  for i, file in ipairs(CONTINENTS) do
    local thumb = CreateFrame("Button", nil, parent)
    local art, rim = CreateFrame("Frame", nil, thumb), P.Fill(thumb, "BACKGROUND", 1, 1, 1)
    local shade

    thumb:SetWidth(THUMB)
    thumb:SetHeight(THUMB_HIGH)
    thumb:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -8, -8 - (i - 1) * (THUMB_HIGH + THUMB_GAP))
    rim:SetPoint("TOPLEFT", thumb, "TOPLEFT", -1, 1)
    rim:SetPoint("BOTTOMRIGHT", thumb, "BOTTOMRIGHT", 1, -1)
    P.Fill(thumb, "BORDER", 0, 0, 0):SetAllPoints(thumb)
    art:SetPoint("TOPLEFT", thumb, "TOPLEFT", (THUMB - THUMB_HIGH * 1.5) / 2, 0)
    art:SetWidth(1)
    art:SetHeight(1)

    local set, list = tiles(art, "ARTWORK", THUMB_HIGH * 1.5)

    set(file)

    function shade(light)
      for _, tile in ipairs(list) do tile:SetVertexColor(light, light, light) end
    end

    shade(0.55)
    thumb.over = CreateFrame("Frame", nil, thumb)
    thumb.over:SetAllPoints(thumb)
    thumb.over:SetFrameLevel(art:GetFrameLevel() + 1)
    thumb.count, thumb.name = P.Outlined(thumb.over, "normal"), P.Outlined(thumb.over, "small")
    thumb.count:SetPoint("TOPRIGHT", thumb, "TOPRIGHT", -3, -2)
    thumb.name:SetPoint("BOTTOM", thumb, "BOTTOM", 0, 2)
    thumb.name:SetWidth(THUMB - 4)
    thumb.name:SetWordWrap(true)
    thumb:SetScript("OnEnter", function() shade(0.95) end)
    thumb:SetScript("OnLeave", function() shade(0.55) end)
    thumb:SetScript("OnClick", function() P.Guarded(P.SetContinent, i) end)
    thumb.rim = rim
    map.thumbs[i] = thumb
  end
end

function P.BuildMap(parent)
  local map = CreateFrame("ScrollFrame", nil, parent)

  map:SetWidth(WIDE)
  map:SetHeight(HIGH)
  map.child = CreateFrame("Frame", nil, map)
  map.child:SetWidth(WIDE)
  map.child:SetHeight(HIGH)
  map:SetScrollChild(map.child)
  map.ground, map.canvas = CreateFrame("Frame", nil, map.child), CreateFrame("Button", nil, map.child)
  map.ground:SetWidth(WIDE)
  map.ground:SetHeight(FULL)
  map.ground:SetPoint("TOPLEFT", map.child, "TOPLEFT", 0, CUT)
  map.canvas:SetAllPoints(map.child)
  map.canvas:SetFrameLevel(map.ground:GetFrameLevel() + 1)
  map.arrow = CreateFrame("Frame", nil, map.child)
  map.arrow:SetWidth(28)
  map.arrow:SetHeight(28)
  map.arrow:SetFrameLevel(map.canvas:GetFrameLevel() + 7)
  map.arrow:Hide()

  local pointer = map.arrow:CreateTexture(nil, "OVERLAY")

  pointer:SetTexture([[Interface\Minimap\MinimapArrow]])
  pointer:SetAllPoints(map.arrow)
  map.set = tiles(map.ground, "ARTWORK", WIDE)
  map.shine = map.ground:CreateTexture(nil, "OVERLAY")
  map.shine:SetBlendMode("ADD")
  map.shine:Hide()
  map.items, map.trail = {}, {}
  map.lines = P.Reel(function(canvas)
    local line = canvas:CreateTexture(nil, "ARTWORK")

    line:SetTexture(ROUTE)

    return line
  end, map.canvas)
  map.reels = {
    card = P.Reel(function() return cardMark(map) end),
    door = P.Reel(function() return doorMark(map) end),
    zone = P.Reel(function() return zoneMark(map) end),
  }

  map.over = CreateFrame("Frame", nil, parent)
  map.over:SetAllPoints(map)
  map.over:SetFrameLevel(map.arrow:GetFrameLevel() + 2)
  thumbs(map, map.over)
  map.title = P.Outlined(map.over, "large")
  Bricks.paint(map.title, "SetTextColor", "heading")
  map.title:SetPoint("BOTTOMLEFT", map.over, "BOTTOMLEFT", 12, 9)
  map.sign = P.Outlined(map.over, "large")
  Bricks.paint(map.sign, "SetTextColor", "heading")
  map.sign:SetPoint("TOPLEFT", map.over, "TOPLEFT", 12, -10)
  map.lost = P.Plate(map.over, function() P.ShowLost() end)
  map.lost:SetPoint("BOTTOMLEFT", map.over, "BOTTOMLEFT", 8, 8)

  travel(map, RT.GetBoardWindow())

  function map:Follow() follow(self) end

  function map:Light(card)
    for _, button in ipairs(self.reels.card) do P.Shown(button.glow, button.card == card) end
  end

  function map:Paint(now, walls)
    local file = S.area and P.FileOf(S.area) or CONTINENTS[S.continent]

    if file ~= self.file then
      self.file = file
      self.set(file)
    end

    local counts, lost = { 0, 0, 0, 0 }, 0

    for _, card in ipairs(now.shown) do
      local index = card.area and P.ContinentOf(card.area)

      if index then counts[index] = counts[index] + 1 else lost = lost + 1 end
    end

    walls[#walls + 1] = S.area and { 0, HIGH - 32, 0, HIGH } or { WIDE - THUMB - 16, 0, WIDE, 4 * (THUMB_HIGH + THUMB_GAP) + 8 }

    for i, thumb in ipairs(self.thumbs) do
      if S.area then thumb:Hide() else thumb:Show() end

      thumb.count:SetText(counts[i])
      thumb.name:SetText(P.ContinentName(i))
      Bricks.paint(thumb.rim, "SetVertexColor", i == S.continent and "heading" or "borderDim")
    end

    self.lost:SetLabel(not S.area and lost > 0 and L.BOARD_NO_PLACE .. "  |cffffffff" .. lost .. "|r" or nil)
    self.title:SetText(S.area and RT.PlaceName(S.area) or "")

    if S.area then walls[#walls][3] = self.title:GetStringWidth() + 24 elseif lost > 0 then walls[#walls + 1] = { 0, HIGH - 36, 100, HIGH } end

    self.items = gather(now, file)
    settle(self.items, HIGH, walls)

    for _, reel in pairs(self.reels) do reel:Start() end

    for _, item in ipairs(self.items) do
      self.reels[item.card and "card" or item.lfg and "door" or "zone"]:Take():Fill(item, now)
    end

    for _, reel in pairs(self.reels) do reel:Finish() end

    self.trail = trail(now, self.items)
    self.arrow.x = nil
    follow(self)
    turn(self)
  end

  return map
end
