EbonAPI = EbonAPI or {}
EbonAPI.ClientData = {}

EbonAPI.ClientData.FRAME_ART = "Interface\\AddOns\\ProjectEbonhold\\modules\\collections\\Interface\\FrameGeneral\\"

local ClientData, EchoCatalog, Handle = EbonAPI.ClientData, EbonAPI.EchoCatalog, EbonAPI.Handle

local type, ipairs, pairs, floor = type, ipairs, pairs, math.floor
local match, find, sub, lower, upper, gsub, gmatch, format, concat = string.match, string.find, string.sub, string.lower, string.upper, string.gsub, string.gmatch, string.format, table.concat

local CLASS_TEXTURE = "Interface\\TargetingFrame\\UI-Classes-Circles"
local FAMILY_ART = "Interface\\AddOns\\ProjectEbonhold\\assets\\perk_families\\"
local ITEM_WAIT = 3
local asked, itemTip = {}, nil

local CLASS_ORDER = {
  { token = "WARRIOR", label = "Warrior", specs = {
    { "Arms", "Interface\\Icons\\Ability_Rogue_Eviscerate", "Melee DPS" },
    { "Fury", "Interface\\Icons\\Ability_Warrior_InnerRage", "Melee DPS" },
    { "Protection", "Interface\\Icons\\INV_Shield_06", "Tank" } } },
  { token = "PALADIN", label = "Paladin", specs = {
    { "Holy", "Interface\\Icons\\Spell_Holy_HolyBolt", "Healer" },
    { "Protection", "Interface\\Icons\\Spell_Holy_DevotionAura", "Tank" },
    { "Retribution", "Interface\\Icons\\Spell_Holy_AuraOfLight", "Melee DPS" } } },
  { token = "HUNTER", label = "Hunter", specs = {
    { "Beast Mastery", "Interface\\Icons\\Ability_Hunter_BeastTaming", "Ranged DPS" },
    { "Marksmanship", "Interface\\Icons\\Ability_Marksmanship", "Ranged DPS" },
    { "Survival", "Interface\\Icons\\Ability_Hunter_SwiftStrike", "Ranged DPS" } } },
  { token = "ROGUE", label = "Rogue", specs = {
    { "Assassination", "Interface\\Icons\\Ability_Rogue_Eviscerate", "Melee DPS" },
    { "Combat", "Interface\\Icons\\Ability_BackStab", "Melee DPS" },
    { "Subtlety", "Interface\\Icons\\Ability_Stealth", "Melee DPS" } } },
  { token = "PRIEST", label = "Priest", specs = {
    { "Discipline", "Interface\\Icons\\Spell_Holy_WordFortitude", "Healer" },
    { "Holy", "Interface\\Icons\\Spell_Holy_GuardianSpirit", "Healer" },
    { "Shadow", "Interface\\Icons\\Spell_Shadow_ShadowWordPain", "Caster DPS" } } },
  { token = "DEATHKNIGHT", label = "Death Knight", specs = {
    { "Blood", "Interface\\Icons\\Spell_Deathknight_BloodPresence", "Tank" },
    { "Frost", "Interface\\Icons\\Spell_Deathknight_FrostPresence", "Melee DPS" },
    { "Unholy", "Interface\\Icons\\Spell_Deathknight_UnholyPresence", "Melee DPS" } } },
  { token = "SHAMAN", label = "Shaman", specs = {
    { "Elemental", "Interface\\Icons\\Spell_Nature_Lightning", "Caster DPS" },
    { "Enhancement", "Interface\\Icons\\Spell_Nature_LightningShield", "Melee DPS" },
    { "Restoration", "Interface\\Icons\\Spell_Nature_MagicImmunity", "Healer" } } },
  { token = "MAGE", label = "Mage", specs = {
    { "Arcane", "Interface\\Icons\\Spell_Holy_MagicalSentry", "Caster DPS" },
    { "Fire", "Interface\\Icons\\Spell_Fire_FireBolt02", "Caster DPS" },
    { "Frost", "Interface\\Icons\\Spell_Frost_FrostBolt02", "Caster DPS" } } },
  { token = "WARLOCK", label = "Warlock", specs = {
    { "Affliction", "Interface\\Icons\\Spell_Shadow_DeathCoil", "Caster DPS" },
    { "Demonology", "Interface\\Icons\\Spell_Shadow_Metamorphosis", "Caster DPS" },
    { "Destruction", "Interface\\Icons\\Spell_Shadow_RainOfFire", "Caster DPS" } } },
  { token = "DRUID", label = "Druid", specs = {
    { "Balance", "Interface\\Icons\\Spell_Nature_StarFall", "Caster DPS" },
    { "Feral Combat", "Interface\\Icons\\Ability_Racial_BearForm", "Melee DPS" },
    { "Restoration", "Interface\\Icons\\Spell_Nature_HealingTouch", "Healer" } } },
}

local QUALITY_DATA = {
  { name = "Common", hex = "ffffff" },
  { name = "Uncommon", hex = "19ff19" },
  { name = "Rare", hex = "0066ff" },
  { name = "Epic", hex = "cc66ff" },
  { name = "Legendary", hex = "ff8000" },
}

local FAMILY_DATA = {
  { key = "Tank", icon = FAMILY_ART .. "tank" },
  { key = "Survivability", icon = FAMILY_ART .. "survivability" },
  { key = "Healer", icon = FAMILY_ART .. "healer" },
  { key = "Caster", icon = FAMILY_ART .. "caster_dps" },
  { key = "Melee", icon = FAMILY_ART .. "melee_dps" },
  { key = "Ranged", icon = FAMILY_ART .. "ranged_dps" },
  { key = "No family" },
}

local FAMILY_ALIASES = {
  ["Caster DPS"] = "Caster",
  ["Melee DPS"] = "Melee",
  ["Ranged DPS"] = "Ranged",
}

local FAMILY_WORDS = {
  tank = "Tank",
  survival = "Survivability",
  survivability = "Survivability",
  healer = "Healer",
  caster = "Caster",
  melee = "Melee",
  ranged = "Ranged",
}

local FAMILY_GLOBALS = { Tank = "TANK", Healer = "HEALER", Melee = "MELEE", Ranged = "RANGED" }

local FAMILY_TEXTS = {
  Caster = "FAMILY_CASTER",
  Survivability = "FAMILY_SURVIVABILITY",
  ["No family"] = "FAMILY_NO_FAMILY",
}

local classes, classByToken, specByKey, qualities, families, writtenLanguage

local function specName(spec)
  local L = EbonAPI.L
  local text = L and L["SPEC_" .. spec.class .. "_" .. spec.index]

  if type(text) == "string" and text ~= "" then return text end

  return spec.english
end

local function clientColor(token)
  local colors = type(RAID_CLASS_COLORS) == "table" and RAID_CLASS_COLORS[token]

  if type(colors) == "table" and type(colors.r) == "number" and type(colors.g) == "number"
    and type(colors.b) == "number" then return colors.r, colors.g, colors.b end

  return 0.5, 0.5, 0.5
end

local function clientCoords(token)
  local source = type(CLASS_ICON_TCOORDS) == "table" and CLASS_ICON_TCOORDS[token]

  if type(source) == "table" and type(source[1]) == "number" and type(source[2]) == "number"
    and type(source[3]) == "number" and type(source[4]) == "number" then
    return { source[1], source[2], source[3], source[4] }
  end

  return { 0, 1, 0, 1 }
end

local function clientName(token)
  local names = type(LOCALIZED_CLASS_NAMES_MALE) == "table" and LOCALIZED_CLASS_NAMES_MALE[token]

  if type(names) == "string" and names ~= "" then return names end

  return token
end

local function build()
  classes, classByToken, specByKey = {}, {}, {}

  for index, data in ipairs(CLASS_ORDER) do
    local r, g, b = clientColor(data.token)
    local card = {
      token = data.token,
      index = index,
      name = clientName(data.token),
      r = r,
      g = g,
      b = b,
      bit = EchoCatalog.ClassBit(data.token),
      texture = CLASS_TEXTURE,
      coords = clientCoords(data.token),
      specs = {},
    }

    for specIndex, entry in ipairs(data.specs) do
      local key = data.label .. " - " .. entry[1]
      local spec = {
        class = data.token,
        index = specIndex,
        key = key,
        icon = entry[2],
        english = entry[1],
        role = entry[3],
      }

      spec.name = specName(spec)
      card.specs[specIndex] = spec
      specByKey[key] = spec
    end

    classes[index] = card
    classByToken[data.token] = card
  end
end

local function currentLanguage()
  local Locale = EbonAPI.Locale

  if type(Locale) == "table" and type(Locale.current) == "function" then return Locale.current() end
end

local function ready()
  if not classes then build() end

  local language = currentLanguage()

  if language ~= nil and language == writtenLanguage then return end

  for _, card in ipairs(classes) do
    for _, spec in ipairs(card.specs) do
      spec.name = specName(spec)
    end
  end

  writtenLanguage = language
end

function ClientData.Classes()
  ready()
  return classes
end

function ClientData.Class(token)
  if type(token) ~= "string" then return nil end

  ready()
  return classByToken[token]
end

function ClientData.Spec(token, index)
  local card = ClientData.Class(token)

  if not card or type(index) ~= "number" then return nil end

  return card.specs[index]
end

function ClientData.SpecByKey(key)
  if type(key) ~= "string" then return nil end

  ready()
  return specByKey[key]
end

local function buildQualities()
  qualities = {}

  for index, data in ipairs(QUALITY_DATA) do
    local name = type(_G) == "table" and _G["ITEM_QUALITY" .. index .. "_DESC"]
    local hex = data.hex

    qualities[index] = {
      index = index - 1,
      name = (type(name) == "string" and name ~= "") and name or data.name,
      r = tonumber(hex:sub(1, 2), 16) / 255,
      g = tonumber(hex:sub(3, 4), 16) / 255,
      b = tonumber(hex:sub(5, 6), 16) / 255,
      hex = hex,
    }
  end
end

function ClientData.Qualities()
  if not qualities then buildQualities() end

  return qualities
end

function ClientData.Quality(q)
  if type(q) ~= "number" or q ~= floor(q) or q < 0 or q > 4 then
    return nil
  end

  return ClientData.Qualities()[q + 1]
end

function ClientData.Families()
  if not families then
    families = {}

    for index, data in ipairs(FAMILY_DATA) do
      families[index] = { key = data.key, icon = data.icon }
    end
  end

  return families
end

function ClientData.Family(raw)
  if raw == nil or raw == "None" then return "No family" end

  return FAMILY_ALIASES[raw] or raw
end

function ClientData.FamilyName(raw)
  local key = ClientData.Family(raw)

  if type(key) == "string" then key = FAMILY_WORDS[lower(key)] or key end

  local text = _G[FAMILY_GLOBALS[key]]

  if type(text) == "string" and text ~= "" then return text end

  return FAMILY_TEXTS[key] and EbonAPI.L[FAMILY_TEXTS[key]] or key
end

local mapAreaZone, mapAreaFile, mapAreaWaits
local memoryAccount = {}

local function mapAreaAccount()
  local DB = EbonAPI.DB
  if DB.isAttached() then
    return DB.store("EbonAPI", { account = {} }).account
  end
  return memoryAccount
end

local function mapAreaSignature()
  local parts = {}
  for c = 1, 4 do
    parts[#parts + 1] = c .. ":" .. concat({ GetMapZones(c) }, ",")
  end
  return concat(parts, "|")
end

local mapAreaZones

function mapAreaZones()
  if mapAreaZone then return mapAreaZone end
  local account = mapAreaAccount()
  local signature = mapAreaSignature()
  local saved = account.mapAreaZones
  if type(saved) == "table" and saved.signature == signature and type(saved.zones) == "table" and type(saved.files) == "table" then
    mapAreaZone, mapAreaFile = saved.zones, saved.files
    return mapAreaZone
  end
  if WorldMapFrame and WorldMapFrame:IsShown() then
    if not mapAreaWaits then
      mapAreaWaits = true
      WorldMapFrame:HookScript("OnHide", mapAreaZones)
    end
    return nil
  end
  local zones, files = {}, {}
  for c = 1, 4 do
    for i, name in ipairs({ GetMapZones(c) }) do
      SetMapZoom(c, i)
      zones[GetCurrentMapAreaID() - 1] = name
      local file = GetMapInfo()
      if file then files[file] = name end
    end
  end
  SetMapToCurrentZone()
  account.mapAreaZones = { signature = signature, zones = zones, files = files }
  mapAreaZone, mapAreaFile = zones, files
  return zones
end

function ClientData.ZoneName(key)
  if not mapAreaZones() then return nil end
  if type(key) == "number" then return mapAreaZone[key] end
  if type(key) == "string" then return mapAreaFile[key] end
end

local creatureTip

function ClientData.CreatureName(npc)
  creatureTip = creatureTip or CreateFrame("GameTooltip", "EbonAPICreatureTip", nil, "GameTooltipTemplate")
  creatureTip:SetOwner(WorldFrame, "ANCHOR_NONE")
  creatureTip:SetHyperlink(format("unit:0xF130%06X000000", npc))
  local name = creatureTip:NumLines() > 0 and EbonAPICreatureTipTextLeft1:GetText()
  creatureTip:Hide()
  return name and name ~= "" and name or nil
end

function ClientData.CreatureOf(guid)
  local high = type(guid) == "string" and upper(sub(guid, 3, 5))

  if high == "F13" or high == "F15" then return tonumber(sub(guid, 7, 12), 16) end
end

local mapNumbers

function ClientData.MapNumber(file)
  if not mapNumbers then
    local areas = EbonAPI.Ebonhold.Service("CallboardMapAreas")
    if not areas then return nil end
    mapNumbers = {}
    for number, area in pairs(areas) do mapNumbers[area.name] = number end
  end
  return mapNumbers[file]
end

function ClientData.OpenMap(file)
  if type(file) ~= "string" or not WorldMapFrame then return false end
  local number, level = ClientData.MapNumber(file), nil
  if not number then
    local base, floorNumber = match(file, "^(.-)(%d+)$")
    number, level = base and ClientData.MapNumber(base), tonumber(floorNumber)
  end
  if not number then return false end
  if not WorldMapFrame:IsShown() then
    if InCombatLockdown() then return false, ERR_NOT_IN_COMBAT end
    ShowUIPanel(WorldMapFrame)
    if not WorldMapFrame:IsShown() then return false end
  end
  SetMapByID(number)
  if level then SetDungeonMapLevel(level) end
  return true
end

local dungeonCards, dungeonNames
local PORTALS = {
  [172] = { x = 0.7064, y = 0.6982 }, [173] = { x = 0.7183, y = 0.5482 }, [174] = { x = 0.7457, y = 0.5762 },
  [293] = { x = 0.6135, y = 0.5259 },
}

local function dragonMap()
  local dragon = EbonAPI.Ebonhold.Frame("DragonUI")
  local map = dragon and dragon.WorldMap
  return type(map) == "table" and type(map.Entrances) == "table" and map or nil
end

local function ofLocale(source, locale)
  return type(source) == "table" and (source[locale] or (locale == "esMX" and source.esES)) or nil
end

local function nameDungeon(names, name, lfg)
  if type(name) ~= "string" or name == "" then return end
  names[name] = names[name] or lfg
  local wing = match(name, "^(.-) %- ")
  if wing then names[wing] = names[wing] or lfg end
end

local function dungeons()
  if dungeonCards then return dungeonCards end
  local map = dragonMap()
  if not map then return nil end
  local cards, names, named = {}, {}, false
  local areas = type(map.EntranceZone) == "table" and map.EntranceZone or {}
  for file, doors in pairs(map.Entrances) do
    for i = 1, #doors do
      local door = doors[i]
      local lfg = door.lfg
      if lfg then
        local card = cards[lfg]
        if not card then
          local localized = GetLFGDungeonInfo and GetLFGDungeonInfo(lfg)
          named = named or localized ~= nil
          card = { lfg = lfg, name = localized or door.name, raid = door.raid == true, doors = {} }
          cards[lfg] = card
          nameDungeon(names, localized, lfg)
        end
        local spot = PORTALS[lfg] or door
        card.doors[#card.doors + 1] = { file = file, area = areas[file], x = spot.x, y = spot.y }
        nameDungeon(names, door.header, lfg)
        nameDungeon(names, door.name, lfg)
      end
    end
  end
  local locale = GetLocale()
  for name, lfg in pairs(ofLocale(map.EntranceHeader, locale) or {}) do nameDungeon(names, name, lfg) end
  for lfg, name in pairs(ofLocale(EbonAPI.DungeonNames, locale) or {}) do nameDungeon(names, name, lfg) end
  if named then dungeonCards, dungeonNames = cards, names end
  return cards
end

function ClientData.Dungeon(lfg)
  local cards = type(lfg) == "number" and dungeons()
  return cards and cards[lfg] or nil
end

function ClientData.DungeonNamed(name)
  if type(name) ~= "string" then return nil end
  dungeons()
  return dungeonNames and dungeonNames[name] or nil
end

local zoneWords, dungeonWords
local placed = {}

local GERMAN_ARTICLES = { der = true, die = true, das = true, den = true, dem = true, des = true,
  im = true, am = true, vom = true, zum = true, zur = true, beim = true, ins = true }

local function word(text)
  if GetLocale() ~= "deDE" then return (gsub(lower(text), "[^%w]", "")) end
  local stems = {}
  for token in gmatch(lower(text), "[^%s%p]+") do
    if not GERMAN_ARTICLES[token] then stems[#stems + 1] = match(token, "^(.-)e?[nmrs]?$") end
  end
  return concat(stems)
end

local function addWord(list, name, key)
  local short = word(name)
  if short ~= "" then list[#list + 1] = { short, key } end
end

local function lastNamed(text, list)
  local best, bestEnd, bestLength
  for i = 1, #list do
    local name = list[i][1]
    local stop, from = nil, 1
    while true do
      local start, finish = find(text, name, from, true)
      if not start then break end
      stop, from = finish, start + 1
    end
    if stop and (not best or stop > bestEnd or (stop == bestEnd and #name > bestLength)) then
      best, bestEnd, bestLength = list[i][2], stop, #name
    end
  end
  return best
end

function ClientData.PlaceIn(text)
  if type(text) ~= "string" or text == "" then return nil end
  local hit = placed[text]
  if hit then return hit[1], hit[2] end
  if not zoneWords and mapAreaZones() then
    zoneWords = {}
    for area, name in pairs(mapAreaZone) do
      addWord(zoneWords, name, area)
      for file, named in pairs(mapAreaFile) do
        if named == name then addWord(zoneWords, (gsub(file, "(%l)(%u)", "%1 %2")), area) end
      end
    end
  end
  if not dungeonWords then
    dungeons()
    if dungeonNames then
      dungeonWords = {}
      for name, lfg in pairs(dungeonNames) do addWord(dungeonWords, name, lfg) end
    end
  end
  local short = word(text)
  local area = zoneWords and lastNamed(short, zoneWords)
  local lfg = dungeonWords and lastNamed(short, dungeonWords)
  if zoneWords and dungeonWords then placed[text] = { area, lfg } end
  return area, lfg
end

function ClientData.ItemLink(item)
  local _, link = GetItemInfo(item)
  if link then return link end
  local now = GetTime()
  if not asked[item] then
    asked[item] = now
    itemTip = itemTip or CreateFrame("GameTooltip", "EbonAPIItemTip", nil, "GameTooltipTemplate")
    itemTip:SetOwner(WorldFrame, "ANCHOR_NONE")
    itemTip:SetHyperlink("item:" .. item)
  end
  if now - asked[item] < ITEM_WAIT then return false end
end

function ClientData.DungeonHere()
  if not IsInInstance() then return nil end
  return select(2, ClientData.PlaceIn(GetRealZoneText())) or select(2, ClientData.PlaceIn((GetInstanceInfo())))
end

function Handle:ClientData()
  return ClientData
end
