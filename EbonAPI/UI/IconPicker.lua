EbonAPI.IconPicker = {}

local IconPicker = EbonAPI.IconPicker
local Kit = EbonAPI.Kit

local OWNER = "EbonAPI"
local COLUMNS = 10
local GAP = 4
local ZONE_HEIGHT = 380
local SPACE, PREVIEW, BUTTON_WIDTH, RULE, MARK, NAME_MAX = 8, 40, 110, 1, 2, 32
local DEFAULT_WIDTH = 160
local FOOT = 6
local ICON_DIR = "Interface\\Icons\\"

local window, scroll, child, defaultCell, body, nameBox, okButton, cancelButton
local root, previewCell, footIcon, footButton, ruleHead, ruleFoot
local margin, topInset, headHeight2, buttonHeight, bodyHeight, windowWidth
local pool = {}
local headers = {}
local groupButtons, subButtons = {}, {}
local sorted = {}
local model, viewGroup, viewSub = nil, 1, nil
local state = {}
local size, pitch, zoneWidth, gridWidth, headHeight, leftWidth
local zoneInset, bodyWidth, gridShift = 0, 0, 0

local GROUP_SPELLS, GROUP_ABILITIES, GROUP_CRAFTS, GROUP_MISC = 2, 3, 7, 9
local GROUP_TORMENT, GROUP_ACHIEVEMENTS, GROUP_OTHER = 10, 11, 12
local QUESTION = "INV_Misc_QuestionMark"
local REST = "ICONPICK_SUB_OTHER"

local GROUPS = {
  { key = "ICONPICK_GROUP_ALL", icon = "INV_Misc_Book_09" },
  { key = "ICONPICK_GROUP_SPELLS", icon = "Spell_Fire_FlameBolt", subs = {
    { key = "ICONPICK_SCHOOL_FIRE", icon = "Spell_Fire_FireBolt02", segment = "fire" },
    { key = "ICONPICK_SCHOOL_FROST", icon = "Spell_Frost_FrostBolt02", segment = "frost" },
    { key = "ICONPICK_SCHOOL_HOLY", icon = "Spell_Holy_HolyBolt", segment = "holy" },
    { key = "ICONPICK_SCHOOL_SHADOW", icon = "Spell_Shadow_ShadowBolt", segment = "shadow" },
    { key = "ICONPICK_SCHOOL_NATURE", icon = "Spell_Nature_Lightning", segment = "nature" },
    { key = "ICONPICK_SCHOOL_ARCANE", icon = "Spell_Arcane_Blast", segment = "arcane" },
    { key = REST, icon = QUESTION },
  } },
  { key = "ICONPICK_GROUP_ABILITIES", icon = "Ability_Warrior_Charge", subs = {
    { class = "WARRIOR", segment = "warrior" }, { class = "PALADIN", segment = "paladin" },
    { class = "HUNTER", segment = "hunter" }, { class = "ROGUE", segment = "rogue" },
    { class = "PRIEST", segment = "priest" }, { class = "DEATHKNIGHT", segment = "deathknight" },
    { class = "SHAMAN", segment = "shaman" }, { class = "MAGE", segment = "mage" },
    { class = "WARLOCK", segment = "warlock" }, { class = "DRUID", segment = "druid" },
    { key = REST, icon = QUESTION },
  } },
  { key = "ICONPICK_GROUP_WEAPONS", icon = "INV_Sword_04", subs = {
    { key = "ICONPICK_WEAPON_SWORDS", icon = "INV_Sword_27",
      words = "sword glaive warglaive longsword greatsword glave blade" },
    { key = "ICONPICK_WEAPON_AXES", icon = "INV_Axe_09", words = "axe" },
    { key = "ICONPICK_WEAPON_MACES", icon = "INV_Mace_01", words = "mace hammer" },
    { key = "ICONPICK_WEAPON_DAGGERS", icon = "INV_Weapon_ShortBlade_05", words = "shortblade knife dagger" },
    { key = "ICONPICK_WEAPON_STAVES", icon = "INV_Staff_08", words = "staff stave" },
    { key = "ICONPICK_WEAPON_POLEARMS", icon = "INV_Spear_06", words = "polearm spear halberd halbard" },
    { key = "ICONPICK_WEAPON_FIST", icon = "INV_Gauntlets_04", words = "hand fist fistweapon" },
    { key = "ICONPICK_WEAPON_BOWS", icon = "INV_Weapon_Bow_07", words = "bow crossbow" },
    { key = "ICONPICK_WEAPON_GUNS", icon = "INV_Weapon_Rifle_01", words = "rifle firearm musket gun" },
    { key = "ICONPICK_WEAPON_THROWN", icon = "INV_ThrowingKnife_02",
      words = "throwingknife throwingaxe throwingaxepvp ammo quiver arrow bullet" },
    { key = "ICONPICK_WEAPON_WANDS", icon = "INV_Wand_01", words = "wand" },
    { key = REST, icon = QUESTION, weak = "weapon waepon 1h 2h artifact" },
  } },
  { key = "ICONPICK_GROUP_ARMOR", icon = "INV_Chest_Plate01", subs = {
    { text = "INVTYPE_HEAD", icon = "INV_Helmet_01",
      words = "helmet helm crown mask bandana hood goggles hat", parts = "helm" },
    { text = "INVTYPE_SHOULDER", icon = "INV_Shoulder_02", words = "shoulder shoulders pauldrons", parts = "shoulder" },
    { text = "INVTYPE_CLOAK", icon = "INV_Misc_Cape_02", words = "cape cloak" },
    { text = "INVTYPE_CHEST", icon = "INV_Chest_Chain", words = "chest robe robes breastplate", parts = "chest" },
    { key = "ICONPICK_ARMOR_SHIRTS", icon = "INV_Shirt_White_01", words = "shirt tabard tabardpvp tabardsummer" },
    { text = "INVTYPE_WRIST", icon = "INV_Bracer_02",
      words = "bracer bracers vambraces bindingsdominance", parts = "bracer" },
    { text = "INVTYPE_HAND", icon = "INV_Gauntlets_05",
      words = "gauntlets gauntlet glove gloves surgeonglove", parts = "glove" },
    { text = "INVTYPE_WAIST", icon = "INV_Belt_03", words = "belt buckle girdle", parts = "belt" },
    { text = "INVTYPE_LEGS", icon = "INV_Pants_04", words = "pants pant kilt legplates", parts = "pants" },
    { text = "INVTYPE_FEET", icon = "INV_Boots_05", words = "boots boot sabatons", parts = "boots" },
    { key = "ICONPICK_ARMOR_SHIELDS", icon = "INV_Shield_04", words = "shield offhand" },
    { key = REST, icon = QUESTION, weak = "armor plate mail" },
  } },
  { key = "ICONPICK_GROUP_ACCESSORIES", icon = "INV_Jewelry_Ring_03", subs = {
    { text = "INVTYPE_NECK", icon = "INV_Jewelry_Necklace_07",
      words = "necklace necklacea neck lvlupneck maxlvlneck amulet pendant", parts = "necklace" },
    { text = "INVTYPE_FINGER", icon = "INV_Jewelry_Ring_15",
      words = "ring rings ringwod epicring lvlupring maxlvlring oring signet ringmagisterial",
      parts = "signet icecrownring" },
    { text = "INVTYPE_TRINKET", icon = "INV_Jewelry_Talisman_07",
      words = "trinket talisman", parts = "trinket" },
    { text = "INVTYPE_RELIC", icon = "INV_Relics_IdolofRejuvenation", words = "relics idol totem libram sigil" },
    { key = REST, icon = QUESTION, weak = "jewelry dungeonjewelry raidtrinkets" },
  } },
  { key = "ICONPICK_GROUP_CRAFTS", icon = "Trade_BlackSmithing", subs = {
    { key = "ICONPICK_GROUP_TRADES", icon = "Trade_Engineering" },
    { key = "ICONPICK_CRAFT_HERBS", icon = "INV_Misc_Herb_07",
      words = "herb root plant leaf flower branch herbalism seed petal spineleaf thorn vine" },
    { key = "ICONPICK_CRAFT_METALS", icon = "INV_Ingot_03",
      words = "ore ingot bar mining traceore weightstone sharpeningstone grindingstone rock blacksmithing" },
    { key = "ICONPICK_CRAFT_CLOTH", icon = "INV_Fabric_Silk_01",
      words = "fabric thread bolt clothscrap tailoring web embroiderythread spool shadowcloth", weak = "cloth" },
    { key = "ICONPICK_CRAFT_LEATHER", icon = "INV_Misc_LeatherScrap_03",
      words = "pelt armorkit leatherscrap hide scales monsterscales skinning leatherworking leatherworkdye "
        .. "cataclysmarmorkit wartornscrap nerubianchitin", weak = "leather" },
    { key = "ICONPICK_CRAFT_GEMS", icon = "INV_Misc_Gem_Ruby_01",
      words = "gem jewelcrafting bijou crystal jewelencased jewelblessed jewelengraved jewelglyphed diamond pearl ruby "
        .. "epicgem cutgemsuperior cutgemperfect cutgemnormal uncutgemnormal uncutgemsuperior qirajicrystal" },
    { key = "ICONPICK_CRAFT_ENCHANTING", icon = "INV_Enchant_DustArcane",
      words = "enchant enchanting dust essence shard rod prismaticsphere" },
    { key = "ICONPICK_CRAFT_ELEMENTAL", icon = "INV_Elemental_Primal_Fire",
      words = "elemental mote primal eternal crystallized spiritshard" },
    { key = "ICONPICK_CRAFT_ENGINEERING", icon = "INV_Misc_Gear_01",
      words = "enggizmos gizmo gear bomb eng engineering battery dynamite punchcards powder wrench screwdriver "
        .. "missilelarge missilelargecluster missilesmall missilesmallcluster mohawkgrenade grenade pick shovel" },
    { key = "ICONPICK_CRAFT_INSCRIPTION", icon = "INV_Inscription_Tradeskill01",
      words = "inscription inscriptions glyph ink pigment parchment darkmooncard dmc majorglyph minorglyph" },
    { key = "ICONPICK_CRAFT_COOKING", icon = "INV_Misc_Fish_02",
      words = "fish meat cooking egg fishing fishingpole hook spice cauldron fishingchair" },
    { key = REST, icon = QUESTION, weak = "tradeskillitem tradeskill profession archaeology component" },
  } },
  { key = "ICONPICK_GROUP_CONSUMABLES", icon = "INV_Potion_54", subs = {
    { key = "ICONPICK_USE_POTIONS", icon = "INV_Potion_51",
      words = "potion potiona potionb potionf flask emptyflask alchemy elixir vial poison alchemiststone soulash" },
    { key = "ICONPICK_USE_FOOD", icon = "INV_Misc_Food_15",
      words = "food mushroom bread breadofthedead candy noodle chocolate fruit cheese cake crop "
        .. "thanksgiving celebrationcake fortunecookie valentineschocolate valentinesboxofchocolates "
        .. "valentinescandy valentinescandysack petbiscuit" },
    { key = "ICONPICK_USE_DRINKS", icon = "INV_Drink_05",
      words = "drink beer ale wine milk mug cask brew bottle waterskin brewfest" },
    { key = "ICONPICK_USE_BANDAGES", icon = "INV_Misc_Bandage_12", words = "bandage" },
    { key = "ICONPICK_USE_SCROLLS", icon = "INV_Scroll_03", words = "scroll scrollrolled scrollunrolled warscroll" },
  } },
  { key = "ICONPICK_GROUP_MISC", icon = "INV_Misc_Bag_08", subs = {
    { key = "ICONPICK_MISC_BAGS", icon = "INV_Misc_Bag_10", words = "bag pouch sack backpack basket easterbasket pack" },
    { key = "ICONPICK_MISC_CHESTS", icon = "INV_Box_01",
      words = "box crate treasurechest barrel ornatebox chamferchest paragonchest cache" },
    { key = "ICONPICK_MISC_BOOKS", icon = "INV_Misc_Book_11",
      words = "book letter note map stonetablet page paper ticket tome newspaper valentinescard" },
    { key = "ICONPICK_MISC_KEYS", icon = "INV_Misc_Key_03", words = "key keys lock" },
    { key = "ICONPICK_MISC_COINS", icon = "INV_Misc_Coin_02",
      words = "coin coinbag token medal badge frostemblem emblem elvencoins platnumdisks trophy heirloomtoken apexis" },
    { key = "ICONPICK_MISC_PETS", icon = "Ability_Mount_RidingHorse",
      words = "pet rabbit cat dragonkite pheonixpet penguinpet petrewards whistle battlepet spectraltiger",
      parts = "mount saddle whelp ridingphoenix" },
    { key = "ICONPICK_MISC_REMAINS", icon = "INV_Misc_Bone_01",
      words = "head bone claw organ skull ear eye horn foot slime tooth shell feather monsterclaw monstertail monsterhead "
        .. "monsterhorn monsterfang monster birdbeck raptorfoot raptortalon bearclaw organmass heart tentacle scarab "
        .. "boneclub candyskull monsterspidercarapace qiraj qirajidol talon fang tail skullred "
        .. "skullfel tootha toothb blood" },
    { key = "ICONPICK_MISC_RUNES", icon = "INV_Misc_Rune_01",
      words = "rune runestone orb statue runedorb datacrystal diablostone",
      weak = "stone" },
    { key = "ICONPICK_MISC_FESTIVE", icon = "INV_Misc_Gift_01",
      words = "toy holiday gift giftwrap summerfest candle drum lantern bell balloon firework rosebouquet roses valentine "
        .. "valentineperfumebottle valentinecolognebottle valentinepinkrocket marrigolds dice flute pipe ogrepinata "
        .. "darkmoonfaresigil dragoncostume selfiecamera" },
    { key = "ICONPICK_MISC_BANNERS", icon = "INV_Banner_01", words = "banner bannerpvp tournaments flag pennant faction" },
    { key = REST, icon = QUESTION },
  } },
  { key = "ICONPICK_GROUP_TORMENT", icon = "INV_Tormented_INV_Misc_Herb_08", subs = {
    { group = 4 }, { group = 5 }, { group = 6 }, { group = 7 }, { group = 8 }, { group = 9 },
    { key = REST, icon = QUESTION },
  } },
  { key = "ICONPICK_GROUP_ACHIEVEMENTS", icon = "Achievement_General" },
  { key = "ICONPICK_GROUP_OTHER", icon = QUESTION, subs = {
    { key = "ICONPICK_OTHER_ECHOES", icon = "Spell_Holy_SurgeOfLight" },
    { key = REST, icon = QUESTION },
  } },
}

local PREFIXES = { spell = GROUP_SPELLS, ability = GROUP_ABILITIES, achievement = GROUP_ACHIEVEMENTS }
local OBJECTS = { inv = true, ivn = true, item = true, jewelcrafting = true }
local segments, strong, weak, parts, tormented = {}, {}, {}, {}, {}

local function spread(into, words, group, sub)
  for word in string.gmatch(words or "", "%S+") do
    into[word] = { group, sub }
  end
end

for group = 2, #GROUPS do
  for sub, entry in ipairs(GROUPS[group].subs or {}) do
    if entry.segment then
      segments[group] = segments[group] or {}
      segments[group][entry.segment] = sub
    end

    if entry.group then
      tormented[entry.group] = sub
    end

    for part in string.gmatch(entry.parts or "", "%S+") do
      parts[#parts + 1] = { part, group, sub }
    end

    spread(strong, entry.words, group, sub)
    spread(weak, entry.weak, group, sub)
  end
end

local function noLines() end

local function T(key, fallback)
  local L = EbonAPI.L
  local value = L and L[key]

  if type(value) == "string" and value ~= key then
    return value
  end

  return fallback
end

local function fullPath(name)
  if type(name) ~= "string" or name == "" then
    return ICON_DIR .. QUESTION
  end

  if string.find(name, "[\\/]") then
    return name
  end

  return ICON_DIR .. name
end

local function shortName(name)
  return string.lower(string.match(name or "", "[^\\/]*$") or "")
end

local function setClassIcon(tex, token)
  local card = token and EbonAPI.ClientData.Class(token)

  local coords = card and card.texture and (card.coords or (CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[token]))

  tex:SetTexture(card and card.texture or ICON_DIR .. QUESTION)

  if coords then
    tex:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
  else
    tex:SetTexCoord(0, 1, 0, 1)
  end
end

local function subLabel(entry)
  if entry.class then
    return LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[entry.class] or entry.class
  end

  if entry.text then
    return _G[entry.text]
  end

  local source = entry.group and GROUPS[entry.group] or entry

  return T(source.key, source.key)
end

local function subIcon(entry)
  if entry.class then
    local card = EbonAPI.ClientData.Class(entry.class)

    return card and card.texture
  end

  return fullPath(entry.group and GROUPS[entry.group].icon or entry.icon)
end

local function classifyObject(file)
  local weakest

  for token in string.gmatch(file, "[^_%-%s]+") do
    local word = string.match(token, "^%d*(.-)%d*$")
    local found = strong[word]

    if found then
      return found[1], found[2]
    end

    weakest = weakest or weak[word] or weak[token]
  end

  for i = 1, #parts do
    local part = parts[i]

    if string.find(file, part[1], 1, true) then
      return part[2], part[3]
    end
  end

  if weakest then
    return weakest[1], weakest[2]
  end

  return GROUP_MISC, #GROUPS[GROUP_MISC].subs
end

local function classifyPlain(file, object)
  local first, second = string.match(file, "^([^_%-]*)[_%-]?([^_]*)")
  local group = PREFIXES[first]

  if group then
    local subs = GROUPS[group].subs

    return group, subs and (segments[group][second] or #subs) or nil
  end

  if first == "trade" then
    return GROUP_CRAFTS, 1
  end

  if first == "echo" then
    return GROUP_OTHER, 1
  end

  if object or OBJECTS[first] then
    return classifyObject(file)
  end

  return GROUP_OTHER, #GROUPS[GROUP_OTHER].subs
end

local function classify(name)
  local file = shortName(name)
  local source = string.match(file, "^inv_tormented_(.+)$")

  if source then
    local group, sub = classifyPlain(source, true)

    if tormented[group] then
      return GROUP_TORMENT, tormented[group], sub
    end

    return GROUP_TORMENT, #GROUPS[GROUP_TORMENT].subs, group
  end

  return classifyPlain(file)
end

function IconPicker.Classify(name)
  return classify(name)
end

local function partCount(group, entry)
  if group ~= GROUP_TORMENT then
    return 1
  end

  return entry.group and #GROUPS[entry.group].subs or #GROUPS
end

function IconPicker.Sort(list)
  local buckets = {}

  for group = 2, #GROUPS do
    local subs = GROUPS[group].subs
    local bucket = {}

    for sub = 1, subs and #subs or 1 do
      bucket[sub] = {}

      for part = 1, partCount(group, subs and subs[sub]) do
        bucket[sub][part] = {}
      end
    end

    buckets[group] = bucket
  end

  for i = 1, #list do
    local name = list[i]
    local group, sub, part = classify(name)
    local icons = buckets[group][sub or 1][part or 1]

    icons[#icons + 1] = name
  end

  return buckets
end

local function readIcons(itemsOnly)
  local icons = {}

  if not itemsOnly then
    for i = 1, GetNumMacroIcons() do
      icons[#icons + 1] = GetMacroIconInfo(i)
    end
  end

  for i = 1, GetNumMacroItemIcons() do
    icons[#icons + 1] = GetMacroItemIconInfo(i)
  end

  return icons
end

local function ensureSorted()
  local source = state.items and "items" or "all"

  if not sorted[source] then
    sorted[source] = IconPicker.Sort(readIcons(state.items))
  end

  return sorted[source]
end

local function join(first, second)
  return string.format(T("ICONPICK_SECTION", "%s · %s"), first, second)
end

local function sectionTitle(group, sub, part)
  local title = subLabel(GROUPS[group])
  local entry = GROUPS[group].subs and GROUPS[group].subs[sub]

  if not entry then
    return title
  end

  if group ~= GROUP_TORMENT then
    return join(title, subLabel(entry))
  end

  if not entry.group then
    return join(title, subLabel(GROUPS[part]))
  end

  local source = GROUPS[entry.group].subs[part]

  if source.key == REST then
    title = join(title, subLabel(entry))
  end

  return join(title, subLabel(source))
end

function IconPicker.BuildModel(buckets, group, sub, lead)
  local rows = {}
  local top = 0

  if lead and lead > 0 then
    rows[1] = { kind = "default", top = 0, height = lead }
    top = lead
  end

  local first = group ~= 1 and group or 2
  local last = group ~= 1 and group or #GROUPS
  local started = false

  local function section(g, s, part, list)
    local height = headHeight * (started and 2 or 1)

    rows[#rows + 1] = {
      kind = "header", top = top, height = height, title = sectionTitle(g, s, part), separated = started,
    }
    top = top + height
    started = true

    for index = 1, #list, COLUMNS do
      rows[#rows + 1] = {
        kind = "icons",
        top = top,
        height = pitch,
        list = list,
        first = index,
        count = math.min(COLUMNS, #list - index + 1),
      }
      top = top + pitch
    end
  end

  for g = first, last do
    for s = sub or 1, sub or #buckets[g] do
      for part, list in ipairs(buckets[g][s]) do
        if #list > 0 then
          section(g, s, part, list)
        end
      end
    end
  end

  return rows, top
end

function IconPicker.FirstVisible(rows, offset)
  local low, high = 1, #rows

  while low < high do
    local mid = math.floor((low + high) / 2)
    local row = rows[mid]

    if row.top + row.height > offset then
      high = mid
    else
      low = mid + 1
    end
  end

  return low
end

function IconPicker.NextView(group, sub, clickedGroup, clickedSub)
  if clickedGroup then
    return clickedGroup, nil
  end

  if clickedSub == sub then
    return group, nil
  end

  return group, clickedSub
end

local function scrollOffset()
  return scroll.kitScroll:Offset() or 0
end

local function scrollView()
  return scroll.kitScroll:GetHeight() or bodyHeight
end

local function scrollHeight(height)
  local content = scroll._content

  height = math.max(1, height)

  if content.spec.height == height then return end

  content.spec.height = height
  content:SetHeight(height)
  scroll:Layout()
end

local function scrollSize(width, height)
  if scroll.spec.width ~= width or scroll.spec.height ~= height then
    scroll.spec.width, scroll.spec.height = width, height
    scroll:SetWidth(width)
    scroll:Layout()
  end

  local content, view = scroll._content, scroll.kitScroll.child:GetWidth()

  if content.spec.width ~= view then
    content.spec.width = view
    content:SetWidth(view)
    scroll:Layout()
  end
end

local paintVisible, applyDefault, paintPreview

local function pick(texture)
  if state.named then
    state.current = texture
    paintVisible()
    applyDefault()
    paintPreview()
    return
  end

  local onPick = state.onPick

  state.picked = true

  if onPick then
    onPick(texture)
  end

  window:Close()
end

local function mark(cell, checked)
  local edge = cell.selectionEdge

  cell:SetCheckedState(checked)

  if checked and not edge then
    local Bricks = EbonAPI.Bricks

    edge = CreateFrame("Frame", nil, cell)
    edge:SetAllPoints(cell.icon)
    edge:SetBackdrop({ edgeFile = Bricks.media("solid"), edgeSize = MARK })
    EbonAPI.Palette.paint(edge, "SetBackdropBorderColor", Bricks.value("kit.icon.checked"))
    cell.selectionEdge = edge
  end

  if edge then
    edge[checked and "Show" or "Hide"](edge)
  end
end

local function paintCell(cell, list, index, top, left)
  local icon = list[index]

  cell.iconName = icon
  cell.spec.icon = fullPath(icon)
  cell:kitRefresh()
  mark(cell, state.current ~= nil and shortName(icon) == shortName(state.current))
  cell:ClearAllPoints()
  cell:SetPoint("TOPLEFT", child, "TOPLEFT", left + gridShift, -top)
  cell:Show()
end

local function newCell()
  local cell = Kit.create(OWNER, "icon", child, { size = size, icon = ICON_DIR .. QUESTION, glow = true })

  cell.spec.onClick = function()
    pick(fullPath(cell.iconName))
  end

  return cell
end

local function newHeader()
  return {
    title = Kit.create(OWNER, "heading", child, { text = "", width = gridWidth }),
    rule = Kit.create(OWNER, "heading", child, { text = "", width = gridWidth }),
  }
end

local function placeHeader(entry, row)
  local titleTop = row.top

  if row.separated then
    entry.rule:ClearAllPoints()
    entry.rule:SetPoint("TOPLEFT", child, "TOPLEFT", gridShift, -row.top)
    entry.rule:Show()
    titleTop = row.top + headHeight
  else
    entry.rule:Hide()
  end

  entry.title.spec.text = row.title
  entry.title:kitRefresh()
  entry.title:ClearAllPoints()
  entry.title:SetPoint("TOPLEFT", child, "TOPLEFT", gridShift, -titleTop)
  entry.title:Show()
end

function paintVisible()
  if not model then return end

  local offset = scrollOffset()
  local bottom = offset + scrollView()
  local cells, heads = 0, 0

  for i = IconPicker.FirstVisible(model, offset), #model do
    local row = model[i]

    if row.top >= bottom then
      break
    end

    if row.kind == "header" then
      heads = heads + 1

      local entry = headers[heads]

      if not entry then
        entry = newHeader()
        headers[heads] = entry
      end

      placeHeader(entry, row)
    elseif row.kind == "icons" then
      for k = 0, row.count - 1 do
        cells = cells + 1

        local cell = pool[cells]

        if not cell then
          cell = newCell()
          pool[cells] = cell
        end

        paintCell(cell, row.list, row.first + k, row.top, k * pitch)
      end
    end
  end

  for i = cells + 1, #pool do
    pool[i]:Hide()
  end

  for i = heads + 1, #headers do
    headers[i].title:Hide()
    headers[i].rule:Hide()
  end
end

local function placeZone(columns)
  local left = columns * pitch - GAP + SPACE

  scroll:ClearAllPoints()
  scroll:SetPoint("TOPLEFT", body, "TOPLEFT", left, zoneInset)
  scrollSize(bodyWidth - left, bodyHeight + zoneInset)
  gridShift = math.floor((scroll.kitScroll.child:GetWidth() - gridWidth) / 2)
end

local function filled(bucket)
  for _, list in ipairs(bucket) do
    if #list > 0 then
      return true
    end
  end

  return false
end

local function anyFilled(buckets)
  for _, bucket in ipairs(buckets) do
    if filled(bucket) then
      return true
    end
  end

  return false
end

local function refreshColumns()
  local buckets, row = ensureSorted(), 0

  for g = 1, #GROUPS do
    local button = groupButtons[g]

    mark(button, g == viewGroup)

    if g == 1 or anyFilled(buckets[g]) then
      button:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -row * pitch)
      button:Show()
      row = row + 1
    else
      button:Hide()
    end
  end

  local subs = GROUPS[viewGroup].subs

  placeZone(subs and 2 or 1)
  row = 0

  for s = 1, #subButtons do
    local button = subButtons[s]

    if subs and subs[s] and filled(buckets[viewGroup][s]) then
      button.entry = subs[s]
      button:Refresh()
      mark(button, s == viewSub)
      button:SetPoint("TOPLEFT", body, "TOPLEFT", pitch, -row * pitch)
      button:Show()
      row = row + 1
    else
      button:Hide()
    end
  end
end

function paintPreview()
  if not previewCell then return end

  local def = state.default

  previewCell.spec.icon = fullPath(state.current or (def and def.icon) or nil)
  previewCell:kitRefresh()
end

function applyDefault()
  local def = state.default

  defaultCell:Hide()
  footIcon:Hide()
  footButton:Hide()

  if not def then
    return
  end

  local checked = state.current ~= nil and shortName(def.icon) == shortName(state.current)

  if state.named then
    footIcon.spec.icon = fullPath(def.icon)
    footIcon.spec.tip = def.tip
    footIcon:kitRefresh()
    mark(footIcon, checked)
    footIcon:Show()
    footButton.spec.text = def.text
    footButton.spec.tip = def.tip
    footButton:kitRefresh()
    footButton:Show()
    return
  end

  defaultCell:ClearAllPoints()
  defaultCell:SetPoint("TOPLEFT", child, "TOPLEFT", gridShift, 0)
  defaultCell.spec.icon = fullPath(def.icon)
  defaultCell.spec.text = def.text
  defaultCell.spec.tip = def.tip
  defaultCell:kitRefresh()
  mark(defaultCell, checked)
  defaultCell:Show()
end

local function applyView(group, sub)
  viewGroup, viewSub = group, sub

  local total

  model, total = IconPicker.BuildModel(ensureSorted(), group, sub, state.default and not state.named and pitch or 0)
  scrollHeight(total)
  scroll.kitScroll:SetOffset(0)
  refreshColumns()
  applyDefault()
  paintVisible()
end

local function newColumnButton(parent, left, top, entryOf, onClick)
  local button = Kit.create(OWNER, "icon", parent, {
    size = size,
    glow = true,
    icon = function(self)
      return subIcon(entryOf(self))
    end,
    text = function(self)
      return subLabel(entryOf(self))
    end,
    tip = noLines,
    onClick = onClick,
  })

  hooksecurefunc(button, "Refresh", function(self)
    local entry = entryOf(self)

    if entry.class then
      setClassIcon(self.icon, entry.class)
    else
      self.icon:SetTexCoord(0, 1, 0, 1)
    end
  end)

  button:SetPoint("TOPLEFT", parent, "TOPLEFT", left, -top)

  return button
end

local function accept()
  if not state.named then return end

  local text = nameBox.edit:GetText() or ""
  local name = text:gsub("^%s+", ""):gsub("%s+$", "")

  if name == "" then
    name = state.name or ""
  end

  local texture = state.current or (state.default and fullPath(state.default.icon)) or fullPath(nil)
  local onAccept = state.onAccept

  state.picked = true
  window:Close()

  if onAccept then
    onAccept(name, texture)
  end
end

local function cancel()
  window:Close()
end

local function mostSubs()
  local most = 0

  for g = 1, #GROUPS do
    most = math.max(most, #(GROUPS[g].subs or {}))
  end

  return most
end

local function buildColumns(parent)
  for g = 1, #GROUPS do
    groupButtons[g] = newColumnButton(parent, 0, (g - 1) * pitch, function()
      return GROUPS[g]
    end, function()
      applyView(IconPicker.NextView(viewGroup, viewSub, g, nil))
    end)
  end

  for s = 1, mostSubs() do
    local button = newColumnButton(parent, pitch, (s - 1) * pitch, function(self)
      return self.entry or {}
    end, function()
      applyView(IconPicker.NextView(viewGroup, viewSub, nil, s))
    end)

    button.entry = {}
    button:Hide()
    subButtons[s] = button
  end
end

local function newRule()
  local rule = root:CreateTexture(nil, "ARTWORK")

  rule:SetTexture(EbonAPI.Bricks.media("solid"))
  rule:SetHeight(RULE)
  EbonAPI.Palette.paint(rule, "SetVertexColor", "borderDim")

  return rule
end

local function selectDefault()
  if state.default then
    pick(fullPath(state.default.icon))
  end
end

local function build()
  local value = EbonAPI.Bricks.value

  size = value("kit.icon.size")
  pitch = size + GAP
  gridWidth = COLUMNS * pitch - GAP
  zoneWidth = gridWidth + 2 * value("widgets.group.padding") + value("widgets.scroll.width") + value("kit.gap")
  headHeight = value("widgets.heading.height") + GAP
  leftWidth = 2 * pitch - GAP
  margin = value("kit.padding")
  topInset = value("kit.header") + value("kit.spacing")
  buttonHeight = value("widgets.button.height")
  headHeight2 = math.max(PREVIEW, value("widgets.input.height"))
  bodyHeight = math.max(ZONE_HEIGHT, math.max(#GROUPS, mostSubs()) * pitch - GAP)
  windowWidth = 2 * margin + leftWidth + SPACE + zoneWidth
  bodyWidth = leftWidth + SPACE + zoneWidth
  zoneInset = value("widgets.group.title")

  window = Kit.window(OWNER, "iconpicker", {
    text = function()
      return state.title or T("ICONPICK_TITLE", "Choose an icon")
    end,
    width = windowWidth,
    height = topInset + bodyHeight + margin,
  })
  window.kitStrata = "DIALOG"
  window:SetFrameStrata(window.kitStrata)
  window:HookScript("OnHide", function()
    local onClose = state.onClose
    local picked = state.picked

    state.picked = false

    if not picked and onClose then
      onClose()
    end
  end)

  root = CreateFrame("Frame", nil, window)

  root:SetAllPoints(window)
  root:SetFrameLevel(window:GetFrameLevel() + 5)

  body = CreateFrame("Frame", nil, root)
  body:SetWidth(bodyWidth)
  body:SetHeight(bodyHeight)

  buildColumns(body)

  previewCell = Kit.create(OWNER, "icon", root, { size = PREVIEW, icon = ICON_DIR .. QUESTION, tip = noLines })
  previewCell:SetPoint("TOPLEFT", root, "TOPLEFT", margin, -topInset)
  previewCell:EnableMouse(false)
  previewCell:Hide()

  nameBox = Kit.create(OWNER, "input", root, {
    text = function()
      return T("ICONPICK_NAME", "Name")
    end,
    width = windowWidth - 2 * margin - PREVIEW - SPACE,
  })
  nameBox:SetPoint("TOPLEFT", root, "TOPLEFT", margin + PREVIEW + SPACE, -topInset)
  nameBox.edit:HookScript("OnEnterPressed", accept)
  nameBox.edit:HookScript("OnEscapePressed", cancel)
  nameBox:Hide()

  ruleHead = newRule()
  ruleHead:SetPoint("TOPLEFT", root, "TOPLEFT", margin, -(topInset + headHeight2 + SPACE))
  ruleHead:SetPoint("TOPRIGHT", root, "TOPRIGHT", -margin, -(topInset + headHeight2 + SPACE))
  ruleHead:Hide()

  ruleFoot = newRule()
  ruleFoot:SetPoint("BOTTOMLEFT", root, "BOTTOMLEFT", margin, margin + FOOT + buttonHeight + SPACE)
  ruleFoot:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -margin, margin + FOOT + buttonHeight + SPACE)
  ruleFoot:Hide()

  cancelButton = Kit.create(OWNER, "button", root, { text = CANCEL, width = BUTTON_WIDTH, onClick = cancel })
  cancelButton:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -margin, margin + FOOT)
  cancelButton:Hide()

  okButton = Kit.create(OWNER, "button", root, { text = OKAY, width = BUTTON_WIDTH, onClick = accept })
  okButton:SetPoint("BOTTOMRIGHT", cancelButton, "BOTTOMLEFT", -SPACE, 0)
  okButton:Hide()

  footIcon = Kit.create(OWNER, "icon", root, {
    size = buttonHeight,
    glow = true,
    icon = ICON_DIR .. QUESTION,
    tip = "",
    onClick = selectDefault,
  })
  footIcon:SetPoint("BOTTOMLEFT", root, "BOTTOMLEFT", margin, margin + FOOT)
  footIcon:Hide()

  footButton = Kit.create(OWNER, "button", root, {
    text = "",
    tip = "",
    width = DEFAULT_WIDTH,
    onClick = selectDefault,
  })
  footButton:SetPoint("BOTTOMLEFT", footIcon, "BOTTOMRIGHT", GAP, 0)
  footButton:Hide()

  scroll = Kit.create(OWNER, "group", body, { scroll = "VERTICAL", width = zoneWidth, height = bodyHeight + zoneInset })
  scroll._content = scroll:Add("bar", { layout = "NONE", width = 1, height = 1 })
  scroll.kitScroll.bar:HookScript("OnValueChanged", paintVisible)
  scroll:SetPoint("TOPLEFT", body, "TOPLEFT", leftWidth + SPACE, zoneInset)
  scrollSize(zoneWidth, bodyHeight + zoneInset)
  child = scroll._content

  defaultCell = Kit.create(OWNER, "icon", child, {
    size = size,
    glow = true,
    icon = ICON_DIR .. QUESTION,
    text = "",
    tip = "",
    onClick = selectDefault,
  })
  defaultCell:SetPoint("TOPLEFT", child, "TOPLEFT", 0, 0)
  defaultCell:Hide()

  return window
end

local function arrange()
  local named = state.named
  local bodyTop = topInset
  local height = topInset + bodyHeight + margin

  if named then
    bodyTop = topInset + headHeight2 + SPACE + RULE + SPACE
    height = bodyTop + bodyHeight + SPACE + RULE + SPACE + buttonHeight + margin + FOOT
  end

  window.spec.height = height
  window:SetHeight(height)
  body:ClearAllPoints()
  body:SetPoint("TOPLEFT", root, "TOPLEFT", margin, -bodyTop)

  if named then
    nameBox.edit:SetMaxLetters(state.letters)
    nameBox:SetValue(state.name)
  end

  for _, frame in ipairs({ previewCell, nameBox, ruleHead, ruleFoot, okButton, cancelButton }) do
    frame[named and "Show" or "Hide"](frame)
  end
end

function IconPicker.Open(options)
  options = options or {}

  if window and window:IsShown() then
    local previousClose = state.onClose

    state.onPick = nil
    state.onClose = nil

    if previousClose then
      previousClose()
    end
  end

  state.current = options.current
  state.onPick = options.onPick
  state.onClose = options.onClose
  state.named = options.name ~= nil
  state.name = options.name
  state.letters = options.letters or NAME_MAX
  state.items = options.items
  state.onAccept = options.onAccept
  state.title = options.title
  state.default = options.default
  state.picked = false

  if not window then
    build()
  end

  arrange()
  paintPreview()

  window:ClearAllPoints()

  if options.anchor then
    window:SetPoint("TOPLEFT", options.anchor, "TOPRIGHT", 8, 0)
  else
    window:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  end

  window:Open()
  applyView(1, nil)

  if state.named then
    nameBox.edit:SetFocus()
    nameBox.edit:HighlightText()
  end
end

function IconPicker.Close()
  if window and window:IsShown() then
    state.picked = true
    window:Close()
  end
end

function IconPicker.IsShown()
  return window ~= nil and window:IsShown()
end
