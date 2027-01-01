EbonAPI = EbonAPI or {}

local QuestSpots, Ebonhold, Bus, Tip, Palette = EbonAPI.QuestSpots, EbonAPI.Ebonhold, EbonAPI.Bus, EbonAPI.Tip, EbonAPI.Palette

local pairs, ipairs, next, wipe = pairs, ipairs, next, wipe
local concat, sort, remove = table.concat, table.sort, table.remove
local gmatch, gsub, match, format = string.gmatch, string.gsub, string.match, string.format
local abs, atan2, cos, floor, max, min, pi, rad, sin, sqrt = math.abs, math.atan2, math.cos, math.floor, math.max, math.min, math.pi, math.rad, math.sin, math.sqrt

local ART, SHAPES, MENU_SHAPE = [[Interface\AddOns\EbonAPI\Media\QuestSpots\]], 4, 2
local WIDTH, UNIT, HALF, TURN = 835, 38, 50, rad(83)
local LINK, SPREAD, MARGIN, BOSS_MARGIN, ROUND = 31, 95, 17, 25, 0.6
local MOVE, FADE, BIRTH, INK = 0.55, 0.4, 0.1, 0.8
local PARCHMENT, DARK, READABLE = { 214 / 255, 167 / 255, 94 / 255 }, { 20 / 255, 17 / 255, 14 / 255 }, 4.5
local DOT, DOT_GAP, DOT_STEP, MENU_INSET = 22, 6, 18, 12
local BOSSES = "bosses"
local CORNERS = { -1, -1, -1, 1, 1, -1, 1, 1 }
local NONE = {}

local layer, colors, dragon, over
local dirty, opened, openedId, jump = false, nil, nil, false
local blobs, free, dots = {}, {}, {}
local ranks, rankCount, rankedOn = {}, 0, nil
local tints, tips = {}, {}

local function colorOf(rank)
  return { Palette.unpackColor(colors[(rank - 1) % #colors + 1]) }
end

local function clean(text)
  return (gsub(text or "", "\194\160", " "))
end

local function lineOf(text)
  local label, have, need = match(clean(text), "^(.-)%s*:%s*(%d+)%s*/%s*(%d+)%s*$")

  return label and format("- %s/%s %s", have, need, label) or "- " .. clean(text)
end

local function openQuest()
  return DragonUIWorldMapQuestDetail:IsShown() and opened or nil
end

local function questsShown(quest)
  if quest then return { quest } end

  local list = {}

  for index = 1, GetNumQuestLogEntries() do
    local _, _, _, _, isHeader = GetQuestLogTitle(index)

    if not isHeader then list[#list + 1] = index end
  end

  return list
end

local function goalsOn(file, index)
  local title, _, _, _, _, _, _, _, id = GetQuestLogTitle(index)
  local goals = QuestSpots.Goals(index, id)
  local rank = 0

  for i = 1, #goals do
    local goal = goals[i]

    if QuestSpots.Has(file, goal.npcs) then
      rank = rank + 1
      goal.rank, goal.sign = rank, concat(goal.npcs, ",")
    end
  end

  return goals, title
end

local function sceneOf(scenes, sign, rank, color, places)
  if not tints[sign] then
    tints[sign], tips[sign] = color, {}
    scenes[#scenes + 1] = { sign = sign, rank = rank, places = places }
  end
end

local function tell(sign, title, line)
  local tip = tips[sign]

  if tip.title ~= title then
    tip.title = title
    tip[#tip + 1] = { title = title }
  end

  tip[#tip + 1] = { line = line }
end

local function rankOf(sign)
  if not ranks[sign] then
    rankCount = rankCount + 1
    ranks[sign] = rankCount
  end

  return ranks[sign]
end

local function addBosses(scenes, file)
  local bosses, instance = QuestSpots.Bosses(file)

  for i = 1, #bosses do
    local boss = bosses[i]

    if not tints[boss.npc] then
      local rank = rankOf(BOSSES)

      sceneOf(scenes, boss.npc, rank, colorOf(rank), boss.places)
    end

    tell(boss.npc, Ebonhold.Text(instance), "- " .. Ebonhold.Text(match(boss.name, "^%s*(.-)%s*$")))
  end
end

local function survey()
  local file = GetMapInfo()

  wipe(tints)
  wipe(tips)

  if rankedOn ~= file then
    rankedOn, rankCount = file, 0
    wipe(ranks)
  end

  if not file or not dragon.WorldMap.ObjectivesShown() then return NONE end

  local scenes, quest = {}, openQuest()

  for _, index in ipairs(questsShown(quest)) do
    local goals, title = goalsOn(file, index)

    for i = 1, #goals do
      local goal = goals[i]
      local sign = not goal.finished and goal.sign

      if sign then
        local rank = quest and goal.rank or rankOf(sign)

        sceneOf(scenes, sign, rank, colorOf(rank), QuestSpots.Alive(file, goal.npcs))
        tell(sign, title, lineOf(goal.text))
      end
    end
  end

  if not quest then addBosses(scenes, file) end

  return scenes, file
end

local function byGap(a, b)
  return a.gap < b.gap
end

local function groupsOf(points)
  local groupOf, pairsNear, groups = {}, {}, {}

  for i = 1, #points do
    groupOf[i] = { points[i] }

    for j = 1, i - 1 do
      local gap = sqrt((points[i].x - points[j].x) ^ 2 + (points[i].y - points[j].y) ^ 2)

      if gap < LINK then pairsNear[#pairsNear + 1] = { gap = gap, i = i, j = j } end
    end
  end

  sort(pairsNear, byGap)

  for n = 1, #pairsNear do
    local a, b = groupOf[pairsNear[n].i], groupOf[pairsNear[n].j]
    local wide = a == b

    for i = 1, wide and 0 or #a do
      for j = 1, #b do
        if (a[i].x - b[j].x) ^ 2 + (a[i].y - b[j].y) ^ 2 >= SPREAD * SPREAD then wide = true end
      end
    end

    if not wide then
      for j = 1, #b do a[#a + 1] = b[j] end

      for i = 1, #points do
        if groupOf[i] == b then groupOf[i] = a end
      end
    end
  end

  for i = 1, #points do
    if not groups[groupOf[i]] then
      groups[groupOf[i]] = true
      groups[#groups + 1] = groupOf[i]
    end
  end

  return groups
end

local function extent(group, c, s)
  local low, high

  for i = 1, #group do
    local at = group[i].x * c + group[i].y * s

    low, high = min(low or at, at), max(high or at, at)
  end

  return (low + high) / 2, (high - low) / 2
end

local function oval(group)
  local mx, my, a, b, c = 0, 0, 0, 0, 0
  local margin = group[1].boss and BOSS_MARGIN or MARGIN

  for i = 1, #group do mx, my = mx + group[i].x / #group, my + group[i].y / #group end

  for i = 1, #group do
    local dx, dy = group[i].x - mx, group[i].y - my

    a, b, c = a + dx * dx, b + dx * dy, c + dy * dy
  end

  local t = atan2(2 * b, a - c) / 2
  local ct, st = cos(t), sin(t)
  local u, ru = extent(group, ct, st)
  local v, rv = extent(group, -st, ct)

  ru = ru + margin

  return { u * ct - v * st, u * st + v * ct, t, ru, max(rv + margin, ru * ROUND) }
end

local function paint(blob)
  local pose, texture = blob.pose, blob.texture
  local scale = layer:GetWidth() / WIDTH
  local c, s, su, sv = cos(pose[3]), sin(pose[3]), pose[4] / UNIT, pose[5] / UNIT
  local hx = HALF * sqrt((su * c) ^ 2 + (sv * s) ^ 2)
  local hy = HALF * sqrt((su * s) ^ 2 + (sv * c) ^ 2)
  local gc, gs, at = cos(blob.turn), sin(blob.turn), blob.corners

  for i = 1, #CORNERS, 2 do
    local x, y = CORNERS[i] * hx, CORNERS[i + 1] * hy
    local u, v = (x * c + y * s) / su, (y * c - x * s) / sv

    at[i], at[i + 1] = (u * gc + v * gs) / (2 * HALF) + 0.5, (v * gc - u * gs) / (2 * HALF) + 0.5
  end

  texture:SetTexCoord(at[1], at[2], at[3], at[4], at[5], at[6], at[7], at[8])
  texture:SetSize(2 * hx * scale, 2 * hy * scale)
  texture:SetPoint("CENTER", layer, "TOPLEFT", pose[1] * scale, -pose[2] * scale)
end

local function newBlob(seed, pose)
  local blob = next(free)

  if blob then
    free[blob] = nil
  else
    blob = { texture = layer:CreateTexture(nil, "ARTWORK"), pose = {}, from = {}, corners = {} }
  end

  blob.texture:SetTexture(ART .. seed % SHAPES + 1)
  blob.texture:Show()
  blob.turn, blob.alpha = seed * TURN, 0

  for i = 1, 5 do blob.pose[i] = pose[i] end

  blob.pose[4], blob.pose[5] = UNIT * BIRTH, UNIT * BIRTH
  blobs[#blobs + 1] = blob

  return blob
end

local function aim(blob, pose)
  pose[3] = pose[3] + floor((blob.pose[3] - pose[3]) / pi + 0.5) * pi

  local moved = blob.gone or not blob.to

  for i = 1, 5 do
    moved = moved or abs(blob.to[i] - pose[i]) > 0.01
  end

  if moved then
    for i = 1, 5 do blob.from[i] = blob.pose[i] end

    blob.to, blob.at = pose, 0
  end

  blob.gone = nil
end

local function owners(sign)
  local list = {}

  for _, blob in ipairs(blobs) do
    if blob.sign == sign then
      for key in pairs(blob.keys) do list[key] = blob end
    end
  end

  return list
end

local function draw()
  dirty = false

  local scenes, file = survey()
  local level, height, kept = QuestSpots.Floor(), WIDTH * layer:GetHeight() / layer:GetWidth(), {}

  if jump then
    jump = false

    local count, best, most = {}, level, 0

    for floor = level - GetCurrentMapDungeonLevel() + 1, level - GetCurrentMapDungeonLevel() + GetNumDungeonMapLevels() do
      for _, scene in ipairs(scenes) do
        for _, place in ipairs(scene.places) do
          if QuestSpots.Point(file, place, floor) then count[floor] = (count[floor] or 0) + (place.floor == floor and 2 or 1) end
        end
      end

      if (count[floor] or 0) > most then best, most = floor, count[floor] end
    end

    if most > 0 and not count[level] then
      return SetDungeonMapLevel(GetCurrentMapDungeonLevel() + best - level)
    end
  end

  for _, scene in ipairs(scenes) do
    local points, held = {}, owners(scene.sign)

    for _, place in ipairs(scene.places) do
      local x, y = QuestSpots.Point(file, place, level)

      if x then points[#points + 1] = { x = x * WIDTH, y = y * height, key = place.key, boss = place.boss } end
    end

    for _, group in ipairs(groupsOf(points)) do
      local pose, keys, blob = oval(group), {}, nil

      for i = 1, #group do
        local owner = held[group[i].key]

        keys[group[i].key] = true
        if owner and not kept[owner] then blob = blob or owner end
      end

      blob = blob or newBlob(floor(group[1].x + group[1].y), pose)
      kept[blob] = true
      blob.sign, blob.keys, blob.color = scene.sign, keys, tints[scene.sign]
      aim(blob, pose)
    end
  end

  for _, blob in ipairs(blobs) do blob.gone = not kept[blob] end
end

local function ease(share)
  return share * share * (3 - 2 * share)
end

local function animate(elapsed)
  for i = #blobs, 1, -1 do
    local blob = blobs[i]

    if blob.at then
      blob.at = min(blob.at + elapsed, MOVE)

      local share = ease(blob.at / MOVE)

      for part = 1, 5 do blob.pose[part] = blob.from[part] + (blob.to[part] - blob.from[part]) * share end

      paint(blob)

      if blob.at == MOVE then blob.at = nil end
    end

    local alpha = max(0, min(1, blob.alpha + (blob.gone and -elapsed or elapsed) / FADE))

    if alpha ~= blob.alpha or blob.color ~= blob.ink then
      blob.alpha, blob.ink = alpha, blob.color
      blob.texture:SetVertexColor(blob.color[1], blob.color[2], blob.color[3], alpha)
    end

    if blob.gone and blob.alpha == 0 then
      blob.texture:Hide()
      blob.gone, blob.to, blob.at, free[blob] = nil, nil, nil, true
      remove(blobs, i)
    end
  end
end

local function under()
  if GetMouseFocus() ~= WorldMapButton then return nil end

  local x, y = GetCursorPosition()
  local scale = layer:GetEffectiveScale()
  local unit = layer:GetWidth() / WIDTH

  x, y = (x / scale - layer:GetLeft()) / unit, (layer:GetTop() - y / scale) / unit

  for i = #blobs, 1, -1 do
    local pose = blobs[i].pose
    local dx, dy, c, s = x - pose[1], y - pose[2], cos(pose[3]), sin(pose[3])
    local u, v = (dx * c + dy * s) * UNIT / pose[4], (dy * c - dx * s) * UNIT / pose[5]

    if not blobs[i].gone and u * u + v * v < (HALF * INK) ^ 2 then return blobs[i].sign end
  end
end

local TIP = {
  anchor = "ANCHOR_CURSOR",
  key = function()
    local lines = tips[over] or NONE
    local text = {}

    for i = 1, #lines do text[i] = lines[i].title or lines[i].line end

    return concat(text, "\n")
  end,
  fill = function(_, tip)
    for _, entry in ipairs(tips[over]) do
      if entry.title then tip:AddLine(entry.title, 1, 0.82, 0) else tip:AddLine(entry.line, 1, 1, 1) end
    end
  end,
}

local function onUpdate(_, elapsed)
  if dirty then draw() end

  animate(elapsed)

  local sign = under()

  if sign == over then return end

  over = sign

  if sign then Tip.show(layer, TIP) else Tip.hide(layer) end
end

local function refresh()
  dirty = true
  layer:SetFrameLevel(WorldMapButton:GetFrameLevel() + 1)
end

local function refreshSoon()
  if layer:IsVisible() then Bus.after("EbonAPI:questmap", FADE, refresh) end
end

local function inked(sign, against)
  return Palette.legible(tints[sign], against, READABLE)
end

local function dressDetail(detail, file)
  for i, goal in ipairs((goalsOn(file, opened))) do
    if goal.sign and not goal.finished and tints[goal.sign] then
      local color = inked(goal.sign, PARCHMENT)

      detail.lines[i]:SetTextColor(color[1], color[2], color[3])
    end
  end
end

local function dressRow(row, file)
  local text, codes = row.objectives:GetText(), {}

  for _, goal in ipairs((goalsOn(file, row._index))) do
    if goal.sign and not goal.finished and tints[goal.sign] then
      local color = inked(goal.sign, DARK)

      codes[QUEST_DASH .. goal.text] = format("|cff%06x", Palette.packColor(color[1], color[2], color[3]))
    end
  end

  if not text or not next(codes) then return end

  local lines = {}

  for line in gmatch(text .. "\n", "(.-)\n") do
    lines[#lines + 1] = codes[line] and codes[line] .. line .. "|r" or line
  end

  row.objectives:SetText(concat(lines, "\n"))
end

local function onPanel(scroll)
  local listed = scroll == DragonUIWorldMapQuestList

  if not (listed or scroll == DragonUIWorldMapQuestDetailScroll) or not WorldMapFrame:IsShown() then return end

  if not listed then
    opened = GetQuestLogSelection()

    local id = select(9, GetQuestLogTitle(opened))

    openedId, jump = id, jump or id ~= openedId
  elseif openQuest() then
    return
  else
    openedId = nil
  end

  local _, file = survey()

  refresh()

  if not file then return end

  if not listed then return dressDetail(DragonUIWorldMapQuestDetail, file) end

  for _, row in ipairs({ scroll:GetScrollChild():GetChildren() }) do
    if row._questID and row:IsShown() then dressRow(row, file) end
  end
end

local function hideDots()
  for i = 1, #dots do dots[i]:Hide() end
end

local function dressFloors(_, entries)
  local menu = DragonUIMenu

  if not menu or not menu:IsShown() or #entries ~= GetNumDungeonMapLevels() or not entries[1] or entries[1].checked == nil then return end

  local scenes, file = survey()
  local first, used, width = QuestSpots.Floor() - GetCurrentMapDungeonLevel(), 0, menu:GetWidth()

  for level = 1, #entries do
    local button = menu.buttons[level]
    local left, marked = button.text:GetStringWidth() + DOT_GAP, {}

    for _, scene in ipairs(scenes) do
      local here = false

      for _, place in ipairs(scene.places) do here = here or QuestSpots.Point(file, place, level + first) ~= nil end

      if here and not marked[scene.rank] then
        marked[scene.rank] = true

        local dot, color = dots[used + 1] or menu:CreateTexture(nil, "OVERLAY"), inked(scene.sign, DARK)

        used = used + 1
        dots[used] = dot
        dot:SetTexture(ART .. MENU_SHAPE)
        dot:SetSize(DOT, DOT)
        dot:SetParent(button)
        dot:SetPoint("LEFT", button.text, "LEFT", left, 0)
        dot:SetVertexColor(color[1], color[2], color[3])
        dot:Show()
        left = left + DOT_STEP
        width = max(width, (select(4, button.text:GetPoint(1))) + left + DOT - DOT_STEP + 2 * MENU_INSET)
      end
    end
  end

  menu:SetWidth(width)
end

local function install()
  dragon = Ebonhold.Frame("DragonUI")

  if layer or not dragon or not DragonUIWorldMapQuestDetail then return end

  layer = CreateFrame("Frame", nil, WorldMapButton)
  layer:SetAllPoints(WorldMapDetailFrame)
  layer:SetScript("OnUpdate", onUpdate)
  layer:SetScript("OnShow", refresh)
  layer:SetScript("OnSizeChanged", function()
    for _, blob in ipairs(blobs) do paint(blob) end
  end)
  layer:SetScript("OnHide", function()
    over, rankedOn = nil, nil
    Tip.hide(layer)
  end)
  hooksecurefunc(dragon.PanelChrome, "SyncScrollBarVisibility", onPanel)
  hooksecurefunc(dragon.Menu, "Open", hideDots)
  hooksecurefunc(dragon.WorldMap, "OpenNavMenu", dressFloors)
  hooksecurefunc("WorldMapQuestShowObjectives_Toggle", refresh)
  Bus.onCore("WORLD_MAP_UPDATE", refresh)
  Bus.on("QUEST_LOG_UPDATE", refreshSoon)
  EbonAPI:On("QUEST_SPOTS_CHANGED", refresh)
  refresh()
end

function Ebonhold.ShowQuestTargets(list)
  if not colors then
    QuestSpots.Start()
    WorldMapFrame:HookScript("OnShow", install)
  end

  colors = list

  if layer then refresh() end
end
