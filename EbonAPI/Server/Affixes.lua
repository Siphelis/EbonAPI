EbonAPI = EbonAPI or {}
EbonAPI.Affixes = {}

local Affixes, Bus = EbonAPI.Affixes, EbonAPI.Bus

local type, tonumber, gsub, pcall = type, tonumber, string.gsub, pcall
local sub, match, format, upper, max = string.sub, string.match, string.format, string.upper, math.max

local MIN_ENCHANT, MIN_QUALITY = 10000, 3
local CHANGE_ID, CHANGE_DELAY, APPLIED_DELAY = "affixes-changed", 0.2, 0.5
local OPCODE_APPLIED, OPCODE_LEARNED = 512, 513
local ENCHANT_FIELD = "^[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:[^:]*:([^:]*)"

local learnedReceived, learnedSpells, learnedRanks, linePrefixes = false, nil, {}, {}
local bagLinks, bagCount = {}, nil
local NO_AFFIX = {}

local CATEGORIES = {
  { key = "offensive", icon = "Interface\\Icons\\Ability_Warrior_OffensiveStance", color = { 0xE0 / 255, 0x5A / 255, 0x4E / 255 } },
  { key = "defensive", icon = "Interface\\Icons\\Ability_Warrior_DefensiveStance", color = { 0x4A / 255, 0x9B / 255, 0xE0 / 255 } },
  { key = "resource", icon = "Interface\\Icons\\INV_Elemental_Mote_Mana", color = { 0x4C / 255, 0xC2 / 255, 0x6A / 255 } },
  { key = "utility", icon = "Interface\\Icons\\INV_Misc_Gear_01", color = { 0xF0 / 255, 0x8A / 255, 0x28 / 255 } },
  { key = "mobility", icon = "Interface\\Icons\\Ability_Rogue_Sprint", color = { 0xB0 / 255, 0x6A / 255, 0xE0 / 255 } },
}

local function database()
  local pe = _G.ProjectEbonhold
  local db = pe and pe.AffixDatabase

  if type(db) == "table" then return db end
end

local function reference(index, key)
  local db = database()
  local ref = db and db[index] and db[index][key]

  if not ref or not db.families then return nil end

  local family = db.families[ref.familyId]

  if not family then return nil end

  return ref, family
end

local function resolve(index, key)
  local ref, family = reference(index, key)

  if not ref then return nil end

  return { familyId = ref.familyId, rank = ref.rank, family = family, entry = family.ranks and family.ranks[ref.rank] }
end

local function propertyOf(link)
  return type(link) == "string" and tonumber(match(link, ENCHANT_FIELD)) or 0
end

local function enchantOf(link)
  local enchantId = propertyOf(link)

  if enchantId < MIN_ENCHANT then return nil end

  return enchantId
end

local function describe(link)
  local enchantId = enchantOf(link)

  if not enchantId then return nil end

  local ref, family = reference("byEnchant", enchantId)

  if not ref then return nil end

  local entry = family.ranks and family.ranks[ref.rank]

  return {
    familyId = ref.familyId,
    rank = ref.rank,
    enchantId = enchantId,
    spellId = entry and entry.spellId,
    family = family,
    entry = entry,
  }
end

function Affixes.GetFamilies()
  local db = database()

  return db and db.families or nil
end

function Affixes.Categories()
  return CATEGORIES
end

function Affixes.CategoryName(index)
  local category = CATEGORIES[index]

  return category and EbonAPI.L["AFFIX_CATEGORY_" .. upper(category.key)]
end

function Affixes.Category(enchantId)
  local _, family = reference("byEnchant", enchantId)

  return family and family.category
end

function Affixes.Rank(enchantId)
  local ref = reference("byEnchant", enchantId)

  return ref and ref.rank
end

function Affixes.TopRank()
  local top = 0

  for _, family in pairs(Affixes.GetFamilies() or {}) do
    top = max(top, family.ranks and #family.ranks or 0)
  end

  return top
end

function Affixes.GetBySpell(spellId)
  return resolve("bySpell", spellId)
end

function Affixes.GetByEnchant(enchantId)
  return resolve("byEnchant", enchantId)
end

local scratch = { name = nil, familyName = nil }

local function service()
  local value = _G.ExtractionService

  return type(value) == "table" and value or nil
end

function Affixes.GetFamilyName(family)
  local original = type(family) == "table" and family.name

  if type(original) ~= "string" then return nil end

  local source = service()

  if source and type(source.DisplayName) == "function" then
    scratch.name = original
    scratch.familyName = original

    local ok, translated = pcall(source.DisplayName, scratch)

    scratch.name = nil
    scratch.familyName = nil

    if ok and type(translated) == "string" and translated ~= "" then return translated end
  end

  return original
end

local function hasMarkers(text)
  return type(text) == "string" and text:find("@value@", 1, true) ~= nil
end

local SCAN_NAME, CARRIER_ITEM, clientTemplates, scanner = "EbonAPIAffixScanTooltip", 6948, {}, nil

local function carrierItem()
  for slot = 1, 19 do
    local link = GetInventoryItemLink("player", slot)
    local itemId = link and tonumber(match(link, "item:(%d+)"))

    if itemId then return itemId end
  end

  return CARRIER_ITEM
end

local function clientTemplate(enchantId)
  if type(enchantId) ~= "number" then return nil end

  local cached = clientTemplates[enchantId]

  if cached then return cached end

  scanner = scanner or CreateFrame("GameTooltip", SCAN_NAME, nil, "GameTooltipTemplate")

  scanner:SetOwner(WorldFrame, "ANCHOR_NONE")
  scanner:SetHyperlink(format("item:%d:%d", carrierItem(), enchantId))

  local found = nil

  for index = 2, scanner:NumLines() do
    local line = _G[SCAN_NAME .. "TextLeft" .. index]
    local text = line and line:GetText()

    if hasMarkers(text) then
      text = gsub(text, "|c%x%x%x%x%x%x%x%x", "")
      found = gsub(text, "|r", "")

      break
    end
  end

  scanner:Hide()

  if found then
    clientTemplates[enchantId] = found
  end

  return found
end

local function templateOf(entry)
  local original = entry.text
  local client = hasMarkers(original) and clientTemplate(entry.enchantId)

  if client then return client end

  local source = service()

  if source and type(source.DisplayText) == "function" then
    local ok, translated = pcall(source.DisplayText, entry)

    if ok and type(translated) == "string" and translated ~= "" and (hasMarkers(translated) or not hasMarkers(original)) then return translated end
  end

  return original
end

function Affixes.RenderText(entry, twoHanded)
  if type(entry) ~= "table" or type(entry.text) ~= "string" then return nil end

  local template = templateOf(entry)
  local ui = _G.ExtractionUI
  local render = type(ui) == "table" and ui.RenderAffixText

  if type(render) == "function" then
    local rendered = render(template, twoHanded)

    if rendered then return rendered end
  end

  local text = gsub(template, "@value@(.-)@value@", "%1")

  return (gsub(text, "@range@(.-)@range@", "%1"))
end

function Affixes.AllowedCategories(equipLoc)
  local source = EbonAPI.AffixSlots

  if type(source) == "table" then return source[equipLoc] end
end

function Affixes.EngraveRules(link)
  local _, _, quality, _, _, _, _, _, equipLoc = GetItemInfo(link)

  if (quality or 0) < MIN_QUALITY then return nil, "quality" end

  local property = propertyOf(link)

  if property ~= 0 and not reference("byEnchant", property) then return nil, "random" end

  local allowed = Affixes.AllowedCategories(equipLoc)

  return allowed, not allowed and "slot" or nil
end

function Affixes.GetEquipped()
  local result = {}

  for slot = 1, 19 do
    local link = GetInventoryItemLink("player", slot)
    local info = link and describe(link)

    if info then
      result[slot] = { slot = slot, itemLink = link, familyId = info.familyId, rank = info.rank, enchantId = info.enchantId, spellId = info.spellId }
    end
  end

  return result
end

local function inBags(keep)
  local result = {}

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) do
      local link = GetContainerItemLink(bag, slot)
      local info = link and describe(link)

      if link and keep(link, info) then
        info = info or NO_AFFIX
        result[#result + 1] = { bag = bag, slot = slot, itemLink = link, familyId = info.familyId, rank = info.rank, enchantId = info.enchantId, spellId = info.spellId }
      end
    end
  end

  return result
end

local function hasAffix(_, info)
  return info
end

function Affixes.GetBagged()
  return inBags(hasAffix)
end

function Affixes.GetEngravable()
  return inBags(Affixes.EngraveRules)
end

function Affixes.ServerPosition(bag, slot)
  if not bag then return 255, slot - 1 end

  if bag == 0 then return 255, 22 + slot end

  return 18 + bag, slot - 1
end

function Affixes.IsLearnedReceived()
  return learnedReceived
end

function Affixes.GetLearned()
  if not learnedReceived then return nil end

  local result = {}

  for index = 1, #learnedSpells do
    local found = resolve("bySpell", learnedSpells[index])

    if found and found.entry then
      result[#result + 1] = { familyId = found.familyId, rank = found.rank, spellId = found.entry.spellId, enchantId = found.entry.enchantId }
    end
  end

  return result
end

function Affixes.GetFromLink(link)
  local info = describe(link)

  if not info then return nil end

  local family = info.family

  return {
    familyId = info.familyId,
    rank = info.rank,
    enchantId = info.enchantId,
    spellId = info.spellId,
    name = family and Affixes.GetFamilyName(family),
    text = Affixes.RenderText(info.entry),
  }
end

function Affixes.GetEffect(enchantId)
  return EbonAPI.AffixEffects and EbonAPI.AffixEffects[enchantId]
end

local PREFIX_LENGTH, MAX_SCAN = 24, 6

local function normalize(text)
  if type(text) ~= "string" then return "" end

  text = gsub(gsub(gsub(gsub(text, "|c%x%x%x%x%x%x%x%x", ""), "|r", ""), "@value@", ""), "@range@", "")

  return (gsub(text, "[%d%p%s]", ""))
end

local function prefixesFor(enchantId)
  local cached = linePrefixes[enchantId]

  if cached then return cached end

  local found = resolve("byEnchant", enchantId)
  local entry = found and found.entry

  if not entry or type(entry.text) ~= "string" then return nil end

  local list = {}
  local sources = { entry.text }
  local source = _G.ExtractionService
  local display = type(source) == "table" and type(source.DisplayText) == "function" and source.DisplayText(entry)

  if type(display) == "string" and display ~= "" then
    sources[#sources + 1] = display
  end

  for index = 1, #sources do
    local prefix = sub(normalize(sources[index]), 1, PREFIX_LENGTH)

    if prefix ~= "" then list[#list + 1] = prefix end
  end

  if #list == 0 then return nil end

  linePrefixes[enchantId] = list

  return list
end

function Affixes.IsLearned(enchantId)
  if not learnedReceived or type(enchantId) ~= "number" then
    return false
  end

  local ref = reference("byEnchant", enchantId)

  return ref ~= nil and (learnedRanks[ref.familyId] or 0) >= ref.rank
end

function Affixes.IsUnlearned(link)
  local enchantId = enchantOf(link)

  return enchantId ~= nil and not Affixes.IsLearned(enchantId)
end

local function matches(prefixes, current)
  local flat = normalize(current)

  for position = 1, #prefixes do
    if flat:find(prefixes[position], 1, true) then return true end
  end

  return false
end

function Affixes.FindTooltipLine(tooltip, enchantId, hint, name)
  name = name or (tooltip and tooltip:GetName())

  if not name then return nil end

  local prefixes = prefixesFor(enchantId)

  if not prefixes then return nil end

  if hint then
    local line = _G[name .. "TextLeft" .. hint]
    local current = line and line:GetText()

    if current and matches(prefixes, current) then
      return line, current, hint
    end
  end

  local last = tooltip:NumLines()

  if last > MAX_SCAN + 1 then last = MAX_SCAN + 1 end

  for index = 2, last do
    local line = _G[name .. "TextLeft" .. index]
    local current = line and line:GetText()

    if current and matches(prefixes, current) then
      return line, current, index
    end
  end

  return nil
end

local function emitChanged()
  EbonAPI:Emit("AFFIXES_CHANGED")
end

local function changed()
  Bus.after(CHANGE_ID, CHANGE_DELAY, emitChanged)
end

local function bagsDiffer()
  local index, differs = 0, bagCount == nil

  for bag = 0, 4 do
    for slot = 1, GetContainerNumSlots(bag) do
      index = index + 1

      local link = GetContainerItemLink(bag, slot) or ""

      if bagLinks[index] ~= link then
        bagLinks[index] = link
        differs = true
      end
    end
  end

  for stale = index + 1, bagCount or 0 do
    bagLinks[stale] = nil
  end

  if index ~= bagCount then differs = true end

  bagCount = index

  return differs
end

local function onBagUpdate()
  if bagsDiffer() then changed() end
end

Bus.on("PLAYER_EQUIPMENT_CHANGED", changed)
Bus.on("BAG_UPDATE", onBagUpdate)

local function onLearned(value)
  learnedSpells = type(value) == "table" and value.spellIds or {}
  learnedRanks = {}

  for index = 1, #learnedSpells do
    local ref = reference("bySpell", learnedSpells[index])

    if ref then learnedRanks[ref.familyId] = max(learnedRanks[ref.familyId] or 0, ref.rank) end
  end

  learnedReceived = true
  changed()
end

local function onApplied(value)
  if value.ok then Bus.after(CHANGE_ID, APPLIED_DELAY, emitChanged) end
end

local function subscribe()
  local Decoders = EbonAPI.Decoders

  if not (Decoders and Decoders.subscribe) then return false end

  Decoders.subscribe(OPCODE_APPLIED, onApplied)

  return Decoders.subscribe(OPCODE_LEARNED, onLearned)
end

local function retrySubscribe()
  subscribe()
end

local function onPlayerLogin()
  if subscribe() then return end

  Bus.after("affixes-learned-sub", 1, retrySubscribe)
end

Bus.on("PLAYER_LOGIN", onPlayerLogin, "EbonAPI.Affixes")
