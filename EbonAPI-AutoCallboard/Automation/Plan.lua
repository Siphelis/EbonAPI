local Core = AutoCallboardCore
local L = AutoCallboardLocale
local RT = AutoCallboardRuntime
local state = RT.state

local Lib, ClientData = EbonAPI.Lib, EbonAPI.ClientData
local fold = EbonAPI.SavesData.fold
local CATEGORY, STATE, CADENCE = Core.CATEGORY, Core.STATE, Core.CADENCE

local pairs, ipairs, next, tonumber, concat = pairs, ipairs, next, tonumber, table.concat
local find, gmatch, gsub, match, sub = string.find, string.gmatch, string.gsub, string.match, string.sub

local PREPOSITIONS = { "dans", "à", "au", "aux", "in", "im", "at", "auf", "en" }
local PACK = 7
local LOT = 40
local SAMPLE_AREA = 4
local DALARAN, FOREST = 504, 510

Core.KINDS = {
  { icon = "Ability_Hunter_SniperShot", badge = "1" },
  { icon = "INV_Misc_MonsterClaw_03", badge = "3-6" },
  { icon = "INV_Misc_Pelt_Bear_03", badge = "8-12" },
  { icon = "INV_Misc_Key_04" },
  { icon = "INV_Misc_Head_Dragon_01" },
  { icon = "Spell_Shadow_SoulLeech_3" },
  { icon = "INV_Box_01" },
  { icon = "INV_Misc_Note_01" },
}

local KIND_OF = { [CATEGORY.DUNGEON] = 4, [CATEGORY.RAID] = 5, [CATEGORY.TORMENT] = 6, [CATEGORY.PROFESSION] = 7 }
local CRAFTS = {
  [600690] = 2259, [600691] = 2018, [600692] = 2550, [600693] = 7411, [600694] = 4036,
  [600695] = 45357, [600696] = 25229, [600697] = 2108, [600698] = 3908,
}

local AUTOS = {
  { field = "autoCurrentZoneQuest", name = "AUTO_CURRENT_ZONE_LABEL", body = "PANEL_SOURCE_ZONE_BODY" },
  { field = "autoCurrentInstanceQuest", name = "AUTO_CURRENT_INSTANCE_LABEL", body = "PANEL_SOURCE_INSTANCE_BODY" },
}

RT.kept = {}

local cards, posted = {}, {}
local shownBoard, prepared, settled, lastArea, crafts

function RT.ActiveSelection()
  return Core.findSelection(RT.GetAccountProfile(), RT.GetActiveSelectionId())
end

function RT.Plan()
  local owner = RT.ActiveSelection() or RT.EnsureCharacterState() or {}

  owner.plan = owner.plan or Core.copyPlan()

  return owner.plan
end

function RT.PlaceName(place)
  local name = place < 0 and ClientData.Dungeon(-place).name or ClientData.ZoneName(place) or ""

  return match(name, "^(.-) %- ") or name
end

function RT.DoorOf(lfg)
  for _, door in ipairs((ClientData.Dungeon(lfg) or {}).doors or {}) do
    if door.area then return door, door.area == DALARAN and FOREST or door.area end
  end
end

local function capital(text)
  local first = Core.truncateLetters(text, 1)

  return Lib.upper(first) .. sub(text, #first + 1)
end

local function target(goal)
  local name, cut = gsub(match(goal, "^%S+%s+(.+)$") or "", "^a ", ""), nil

  for _, word in ipairs(PREPOSITIONS) do
    local at = find(name, " " .. word .. " ", 1, true)

    if at and (not cut or at < cut) then cut = at end
  end

  return cut and capital(sub(name, 1, cut - 1))
end

local function place(card, quest, text)
  if card.kind == 7 then return end

  local area, lfg = tonumber(quest.poiArea) or 0, nil

  if card.kind > 3 and card.kind < 7 then
    lfg = select(2, ClientData.PlaceIn(text))
    area = select(2, RT.DoorOf(lfg))

    if area then card.area, card.lfg, card.place = area, lfg, -lfg end

    return
  end

  if area <= 0 then area = (card.kind < 4 or Core.EVENTS[card.category]) and ClientData.PlaceIn(text) or nil end

  if area == DALARAN then area = FOREST end

  card.area, card.place = area, area
end

function RT.Crafts()
  if not crafts then
    crafts = {}

    for trade, spell in pairs(CRAFTS) do
      local name, _, icon = GetSpellInfo(spell)

      crafts[#crafts + 1] = { trade = trade, name = name or "", icon = icon }
    end

    table.sort(crafts, function(a, b) return fold(a.name) < fold(b.name) end)
  end

  return crafts
end

local function describe(quest, key)
  local title = gsub(Core.questTitle(quest), "\194\160", " ")
  local goal = gsub(Core.objectiveText(quest), "\194\160", " ")
  local count = tonumber(match(goal, "%d+")) or 1
  local category = Core.questCategory(quest)

  if category == 0 then
    local area, lfg = ClientData.PlaceIn(title .. " " .. goal)

    category = lfg and (ClientData.Dungeon(lfg).raid and CATEGORY.RAID or CATEGORY.DUNGEON) or area and CATEGORY.OPEN_WORLD or CATEGORY.OTHER
  end

  local head, tail = match(title, "^(.-)%s*:%s+(.+)$")
  local card = { key = key, title = title, goal = goal, count = count, cadence = tonumber(quest.cadence) or 0, category = category }

  card.kind = category == CATEGORY.OPEN_WORLD and (count == 1 and 1 or count < PACK and 2 or 3) or KIND_OF[category] or 8
  place(card, quest, title .. " " .. goal)

  if card.kind <= 3 or Core.EVENTS[category] then
    card.name = capital(tail or title)
  elseif card.kind <= 5 then
    card.name = count > 1 and head or target(goal) or capital(tail or title)
  elseif card.kind == 6 and card.lfg then
    card.name = match(title, "(%S+%s+%S+)$") or title
  else
    card.name = title
  end

  if card.kind == 7 then
    local trade = tonumber(quest.item)
    local craft, _, icon = GetSpellInfo(CRAFTS[trade] or 0)

    card.trade, card.craft, card.icon = craft and trade, craft, icon
    card.recipe = craft and EbonAPI.Crafts.Of(tonumber(quest.questId))
    card.good = card.recipe and GetItemIcon(card.recipe.item)
  end

  card.icon = Core.BOSS_FACES[tonumber(quest.questId)] or card.icon or Core.EVENTS[category]
    or "Interface\\Icons\\" .. Core.KINDS[card.kind].icon
  card.hay = fold(title .. " " .. goal .. " " .. (card.place and RT.PlaceName(card.place) or "") .. " "
    .. (card.area and ClientData.ZoneName(card.area) or "") .. " " .. (card.craft or "") .. " " .. L.KIND_NAMES[card.kind])

  return card
end

function RT.Card(quest)
  local key = Core.questIndexKey(quest)
  local card = cards[key]

  if not card or card.source ~= quest.title then
    settled = settled or ClientData.ZoneName(SAMPLE_AREA) ~= nil
    card = describe(quest, key)
    card.source = quest.title

    if settled then cards[key] = card end
  end

  card.quest = quest

  return card
end

function RT.PostedCards()
  local board = RT.GetBoard()

  if board ~= shownBoard or not settled then
    for _, card in ipairs(posted) do card.state = nil end

    posted, shownBoard = {}, board

    for i, quest in ipairs(board and board.quests or {}) do
      posted[i] = RT.Card(quest)
      posted[i].state = quest.state
    end
  end

  return posted
end

function RT.CardOf(key)
  RT.PostedCards()

  local card = cards[key]

  if card then return card end

  return RT.Card(Core.knownQuest(state.knownQuests, key) or { key = key, title = match(key, "^title:(.+)$") or L.QUEST_UNKNOWN_TITLE })
end

local function prepare()
  local known = state.knownQuests

  for i = prepared + 1, prepared + LOT do
    if not known[i] then
      prepared = math.huge
      RT.RefreshBoardGraft()
      return
    end

    if not cards[Core.questIndexKey(known[i])] then RT.Card(known[i]) end
  end

  prepared = prepared + LOT
  RT.api:After("cards", 0.01, prepare)
end

function RT.AbsentCards()
  local list = {}

  if not prepared then
    prepared = 0
    RT.api:After("cards", 0.01, prepare)
  end

  RT.PostedCards()

  for _, quest in ipairs(state.knownQuests) do
    local card = cards[Core.questIndexKey(quest)] or prepared == math.huge and RT.Card(quest)

    if card and not card.state then list[#list + 1] = card end
  end

  return list
end

function RT.Matcher(filter)
  local words, types, crafts, gain, category = {}, filter.types, filter.crafts or {}, filter.gain, filter.category

  for word in gmatch(fold(filter.text), "%S+") do words[#words + 1] = word end

  return function(card)
    if category and card.category ~= category or next(types) and not types[card.kind] or gain and (card.quest[gain] or 0) <= 0
      or card.kind == 7 and next(crafts) and not crafts[card.trade] then return false end

    for _, word in ipairs(words) do
      if not find(card.hay, word, 1, true) then return false end
    end

    return true
  end
end

local function free(card)
  return card.state and (card.quest.cost or 0) == 0
end

local function playerArea()
  local area, mapShown = RT.PlayerArea()

  if not mapShown then lastArea = area end

  return lastArea
end

local function matchers()
  local list = {}

  for i, filter in ipairs(RT.Plan().filters) do list[i] = RT.Matcher(filter) end

  return list
end

local function any(list, card)
  for _, takes in ipairs(list) do
    if takes(card) then return true end
  end

  return false
end

function RT.Chosen()
  local selection = RT.ActiveSelection()

  return selection and selection.desiredQuests or state.desiredQuests
end

local function holders()
  local kept, skips = matchers(), RT.Plan().skips
  local area = state.autoCurrentZoneQuest and playerArea()
  local lfg = state.autoCurrentInstanceQuest and ClientData.DungeonHere()

  return function(card)
    if skips[card.key] or not free(card) then return end

    return area and card.area == area and card.kind <= 3 and "autoCurrentZoneQuest"
      or lfg and card.lfg == lfg and "autoCurrentInstanceQuest" or any(kept, card) and "filters" or nil
  end
end

function RT.InContent()
  local chosen, holder = RT.Chosen(), holders()

  return function(card) return chosen[card.key] == true or holder(card) ~= nil end
end

function RT.ForgetSkips(holder)
  local skips = RT.Plan().skips

  for key, by in pairs(skips) do
    if by == holder then skips[key] = nil end
  end
end

local function unasked(held)
  local list = {}

  for _, auto in ipairs(AUTOS) do
    local kept = RT.kept[auto.field]

    if state[auto.field] and (held and held[auto.field] and kept ~= "held" or not held and not kept) then list[#list + 1] = auto end
  end

  return list
end

local function askAutos(held)
  local list, names, lines = unasked(held), {}, {}

  if #list == 0 then return end

  for i, auto in ipairs(list) do
    RT.kept[auto.field], names[i], lines[i] = held and "held" or "picked", L[auto.name], L[auto.body]
  end

  lines[#lines + 1] = L.AUTO_CHOICE_ASK
  AutoCallboardSkin.Dialog({
    title = concat(names, " · "), body = concat(lines, "\n\n"),
    acceptText = L.ZONE_LEFT_YES, cancelText = L.ZONE_LEFT_NO,
    onAccept = function()
      for _, auto in ipairs(list) do RT.SetField(auto.field, false) end
    end,
  })
end

local function picked()
  if #unasked() == 0 then return RT.InContent() end

  local chosen = RT.Chosen()

  return function(card) return chosen[card.key] == true end
end

function RT.Content()
  local inside, list = RT.InContent(), {}

  for key in pairs(RT.Chosen()) do list[#list + 1] = RT.CardOf(key) end

  for _, card in ipairs(RT.PostedCards()) do
    if not RT.Chosen()[card.key] and inside(card) then list[#list + 1] = card end
  end

  return list, inside
end

function RT.IsRendered(card)
  return card.state == STATE.EXHAUSTED or RT.GetConsumedQuests()[card.key] == true
end

function RT.WantedNow()
  local kept = matchers()

  if #kept == 0 then return state.desiredQuests end

  local wanted, skips = Core.copyDesiredMap(state.desiredQuests), RT.Plan().skips

  for _, card in ipairs(RT.PostedCards()) do
    if free(card) and not skips[card.key] and any(kept, card) then wanted[card.key] = true end
  end

  return wanted
end

function RT.SetContent(list, wanted, quiet)
  local keys, plan, selection, holder, held = {}, RT.Plan(), RT.ActiveSelection(), holders(), {}

  for i, card in ipairs(list) do
    local by = not wanted and holder(card)

    keys[i] = card.key

    if wanted then
      plan.skips[card.key] = nil
    else
      plan.loops[card.key] = nil

      if by then held[by], plan.skips[card.key] = true, by end
    end
  end

  if selection then
    RT.SetQuestsInSelection(selection, keys, wanted)
  else
    RT.SetWantedKeys(keys, wanted)
  end

  RT.TouchState()
  RT.RefreshBoardGraft()

  if not quiet and list[1] then askAutos(not wanted and held or nil) end
end

function RT.SetLooped(list, on)
  local loops, inside, added, again = RT.Plan().loops, #list == 1 and picked() or RT.InContent(), {}, {}

  for _, card in ipairs(list) do
    if card.cadence ~= CADENCE.ONCE then
      loops[card.key] = on or nil

      if on and not inside(card) then
        added[#added + 1] = card
      elseif on and RT.GetConsumedQuests()[card.key] then
        again[#again + 1] = card.key
      end
    end
  end

  RT.SetWantedKeys(again, true)

  if #added > 0 then RT.SetContent(added, true) elseif on and #list == 1 then askAutos() end

  RT.TouchState()
  RT.RefreshBoardGraft()
end

local FILLS = { zone = "autoCurrentZoneQuest", abandon = "zoneAbandon", instance = "autoCurrentInstanceQuest" }

function RT.KeepFills()
  local fills = {}

  for name, field in pairs(FILLS) do fills[name] = state[field] == true end

  RT.Plan().fills = fills
end

function RT.ApplyFills()
  local fills = RT.Plan().fills or { zone = false, abandon = state.zoneAbandon, instance = state.autoCurrentInstanceQuest }

  for name, field in pairs(FILLS) do
    if state[field] ~= fills[name] then RT.SetField(field, fills[name]) end
  end

  RT.KeepFills()
end

function RT.AdoptPlan()
  local entry, selection = RT.EnsureCharacterState(), RT.ActiveSelection()

  if not entry or entry.loose then return end

  entry.loose = {}

  if not selection then return end

  local desired = {}

  for key in pairs(entry.desiredQuests) do
    if not selection.desiredQuests[key] then entry.loose[key] = true end
  end

  for key in pairs(selection.desiredQuests) do
    if not entry.consumedQuests[key] then desired[key] = true end
  end

  entry.plan = Core.copyPlan({ fills = {
    zone = state.autoCurrentZoneQuest, abandon = state.zoneAbandon, instance = state.autoCurrentInstanceQuest,
  } })
  entry.desiredQuests, state.desiredQuests = desired, desired
  RT.ApplyFills()
end

function RT.ForgetLoose(keep)
  local entry = RT.EnsureCharacterState()

  if not entry then return end

  if not RT.GetActiveSelectionId() then
    RT.KeepFills()
    RT.SetDesiredQuests({})
  end

  local plan = entry.plan or {}

  entry.loose, entry.plan = {}, Core.copyPlan({ fills = plan.fills, filters = keep and plan.filters, skips = keep and plan.skips })
end
