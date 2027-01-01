EbonAPI = EbonAPI or {}
EbonAPI.EchoCatalog = {}

local EchoCatalog = EbonAPI.EchoCatalog
local Ebonhold = EbonAPI.Ebonhold
local Handle = EbonAPI.Handle
local Problems = EbonAPI.Problems

local type, next, pairs, ipairs = type, next, pairs, ipairs
local sort = table.sort

Problems.declare("EbonAPI", "EBONAPI", {
  ["ECHOES.CATALOG_MISSING"] = { class = "echec" },
})

local QUALITY_WORDS = " Common Uncommon Rare Epic Legendary "
local LOWER_WORDS = QUALITY_WORDS:lower()
local NAME_PREFIXES = { "tome of ", "codex of ", "scroll of ", "manual of ", "grimoire of ", "libram of ", "tablet of " }
local CLASS_BITS = {
  WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16,
  DEATHKNIGHT = 32, SHAMAN = 64, MAGE = 128, WARLOCK = 256, DRUID = 1024,
}

local UPGRADE_COST = { 250, 500 }

local NONE = {}
local missingOpen = false
local lastSource = nil
local sortedIds, sortedSource
local groupsCache, namesCache, qualitiesCache
local variantsSource
local tomeItems, tomeSource
local familyCache, knownFamilies = {}
local rating

function EchoCatalog.Database()
  local database = Ebonhold.PerkDatabase()

  if type(database) ~= "table" or next(database) == nil then
    lastSource = nil

    if not missingOpen then
      Problems.report(Problems.new("EbonAPI", "ECHOES.CATALOG_MISSING", { reason = "source_missing" }))
      missingOpen = true
    end

    return nil, "source_missing"
  end

  if missingOpen then
    missingOpen = false
    Problems.restore("EbonAPI", "ECHOES.CATALOG_MISSING")
  end

  lastSource = database

  return database
end

function EchoCatalog.Entry(spellId)
  local database = type(spellId) == "number" and EchoCatalog.Database()

  return database and database[spellId] or nil
end

function EchoCatalog.Count()
  local database = EchoCatalog.Database()
  local count = 0

  if database then
    for _ in pairs(database) do
      count = count + 1
    end
  end

  return count
end

function EchoCatalog.Families(spellId)
  if type(spellId) ~= "number" then return {} end

  local cached = familyCache[spellId]

  if cached then return cached end

  local entry = EchoCatalog.Entry(spellId)

  if not entry then return {} end

  if not knownFamilies then
    knownFamilies = {}

    for _, family in ipairs(EbonAPI.ClientData.Families()) do
      if family.key ~= "No family" then knownFamilies[family.key] = true end
    end
  end

  local set = {}

  for _, raw in ipairs(entry.families or NONE) do
    local key = EbonAPI.ClientData.Family(raw)

    if knownFamilies[key] then set[key] = true end
  end

  familyCache[spellId] = set

  return set
end

function EchoCatalog.SetRating(provider)
  if type(provider) ~= "table" or type(provider.Stars) ~= "function" or type(provider.Row) ~= "table" then
    error("EbonAPI.EchoCatalog.SetRating expects a table with a Stars function and a Row table", 2)
  end

  rating = provider
end

function EchoCatalog.Rating()
  return rating
end

function Handle:EchoCatalog()
  return EchoCatalog
end

local function stripQuality(text)
  local stripped, word = text:match("^(.+) %- (%a+)$")

  return stripped and QUALITY_WORDS:find(" " .. word .. " ", 1, true) and stripped or text
end

local function idsOf(database)
  if sortedSource ~= database then
    local ids = {}

    for spellId in pairs(database) do
      if type(spellId) == "number" then
        ids[#ids + 1] = spellId
      end
    end

    sort(ids)
    sortedIds, sortedSource = ids, database
  end

  return sortedIds
end

local function forClass(database, spellIds, classToken)
  local bitValue = CLASS_BITS[classToken]

  for i = 1, bitValue and #spellIds or 0 do
    local mask = database[spellIds[i]].classMask or 0

    if mask == 0 or bit.band(mask, bitValue) ~= 0 then return spellIds[i] end
  end

  return spellIds[1]
end

function EchoCatalog.TomeEcho(itemID, classToken)
  local database = type(itemID) == "number" and EchoCatalog.Database()

  if not database then return nil end

  if tomeSource ~= database then
    local items = {}

    for _, spellId in ipairs(idsOf(database)) do
      local entry = database[spellId]
      local item = type(entry) == "table" and entry.isTome and entry.requiredSpell

      if type(item) == "number" and item > 0 then
        local list = items[item]

        if list then list[#list + 1] = spellId else items[item] = { spellId } end
      end
    end

    tomeItems, tomeSource = items, database
  end

  local spellIds = tomeItems[itemID]

  return spellIds and forClass(database, spellIds, classToken)
end

local function groupsOf(database)
  if groupsCache and groupsCache.source == database then
    return groupsCache
  end

  local keys, members = {}, {}

  for _, spellId in ipairs(idsOf(database)) do
    local group = database[spellId].groupId
    local key = (type(group) == "number" and group > 0) and group or spellId
    local list = members[key]

    if not list then
      list = {}
      members[key] = list
    end

    keys[spellId] = key
    list[#list + 1] = spellId
  end

  groupsCache = { source = database, keys = keys, members = members }

  return groupsCache
end

local function addName(names, name, spellId, data)
  local quality = data.quality
  local mask = data.classMask or 0
  local existing = names[name]

  if not existing then
    existing = {
      spellId = spellId,
      name = name,
      lname = name:lower(),
      quality = quality,
      families = data.families or NONE,
      classMask = mask,
      spellIds = {},
    }
    names[name] = existing
  else
    existing.classMask = bit.bor(existing.classMask, mask)

    if quality > existing.quality then
      existing.spellId = spellId
      existing.quality = quality
      existing.families = data.families or NONE
    end
  end

  if not existing.spellIds[quality] then
    existing.spellIds[quality] = spellId
  end
end

local function qualitySet(sets, spellIds)
  local mask = 0

  for quality in pairs(spellIds) do mask = mask + 2 ^ quality end

  local set = sets[mask]

  if not set then
    set = {}
    sets[mask] = set

    for quality in pairs(spellIds) do set[quality] = true end
  end

  return set
end

local function compareVariants(a, b)
  local qa, qb = variantsSource[a].quality, variantsSource[b].quality

  if qa ~= qb then return qa < qb end

  return a < b
end

local function namesOf(database)
  if namesCache and namesCache.source == database then
    return namesCache
  end

  local names, nameOf, sets = {}, {}, {}

  for _, spellId in ipairs(idsOf(database)) do
    local data = database[spellId]
    local raw = data.comment

    if type(raw) == "string" and raw ~= "" then
      local name = stripQuality(raw)

      nameOf[spellId] = name
      addName(names, name, spellId, data)
    end
  end

  for _, entry in pairs(names) do entry.qualities = qualitySet(sets, entry.spellIds) end

  namesCache = { source = database, names = names, nameOf = nameOf }

  return namesCache
end

function EchoCatalog.StripQuality(text)
  if type(text) ~= "string" then return nil, "not_a_string" end

  return stripQuality(text)
end

function EchoCatalog.NormalizeName(text)
  if type(text) ~= "string" then return nil, "not_a_string" end

  local name = text:lower()

  for _, prefix in ipairs(NAME_PREFIXES) do
    if name:sub(1, #prefix) == prefix then
      name = name:sub(#prefix + 1)
      break
    end
  end

  local stripped, word = name:match("^(.*) %- (%a+)$")

  return stripped and LOWER_WORDS:find(" " .. word .. " ", 1, true) and stripped or name
end

local function lookup(value, missing, use, extra)
  if type(value) ~= "number" then return nil end

  local database, reason = EchoCatalog.Database()

  if not database then return missing, reason end

  return use(database, value, extra)
end

local function baseName(database, spellId)
  local data = database[spellId]
  local raw = data and data.comment

  if type(raw) ~= "string" or raw == "" then return nil end

  return stripQuality(raw)
end

function EchoCatalog.BaseName(spellId)
  return lookup(spellId, nil, baseName)
end

function EchoCatalog.GroupKey(spellId)
  if type(spellId) ~= "number" then
    return nil
  end

  local cache = groupsCache

  if cache and cache.source == lastSource then
    local key = cache.keys[spellId]

    if key then
      return key
    end
  end

  local database, reason = EchoCatalog.Database()

  if not database then
    return spellId, reason
  end

  return groupsOf(database).keys[spellId] or spellId
end

local function hasGroup(database, spellId)
  local data = database[spellId]
  local group = data and data.groupId

  return type(group) == "number" and group > 0
end

function EchoCatalog.HasGroup(spellId)
  return lookup(spellId, false, hasGroup)
end

local function groupMembers(database, key)
  return groupsOf(database).members[key]
end

function EchoCatalog.GroupMembers(key)
  return lookup(key, nil, groupMembers)
end

function EchoCatalog.ClassBit(token)
  return CLASS_BITS[token]
end

local function groupSpell(database, key, classToken)
  local list = groupsOf(database).members[key]

  if not list then return key end

  local bitValue = classToken and CLASS_BITS[classToken]

  for i = 1, #list do
    local mask = database[list[i]].classMask or 0

    if not bitValue or mask == 0 or bit.band(mask, bitValue) ~= 0 then
      return list[i]
    end
  end

  return list[1]
end

function EchoCatalog.GroupSpell(key, classToken)
  return lookup(key, nil, groupSpell, classToken)
end

local function upgrade(database, spellId, classToken)
  local quality = ((database[spellId] or NONE).quality or 0) + 1
  local cost = UPGRADE_COST[quality]

  if not cost or not hasGroup(database, spellId) then return nil end

  local bitValue = CLASS_BITS[classToken] or 0
  local target

  for _, id in ipairs(groupsOf(database).members[database[spellId].groupId]) do
    local entry = database[id]

    if (entry.quality or 0) == quality and not entry.disabled then
      if bit.band(entry.classMask or 0, bitValue) ~= 0 then
        target = id
        break
      end

      target = target or id
    end
  end

  if target and UnitLevel("player") >= (database[target].minLevel or 1) then return target, cost end
end

function EchoCatalog.Upgrade(spellId, classToken)
  return lookup(spellId, nil, upgrade, classToken)
end

function EchoCatalog.Names()
  local database, reason = EchoCatalog.Database()

  if not database then return nil, reason end

  return namesOf(database).names
end

local function nameKey(database, spellId)
  return namesOf(database).nameOf[spellId]
end

function EchoCatalog.NameKey(spellId)
  return lookup(spellId, nil, nameKey)
end

local function variantsOf(cache)
  local lists = {}

  for spellId, name in pairs(cache.nameOf) do
    local list = lists[name]

    if list then list[#list + 1] = spellId else lists[name] = { spellId } end
  end

  variantsSource = cache.source

  for _, list in pairs(lists) do sort(list, compareVariants) end

  variantsSource = nil

  return lists
end

local function variants(database, spellId)
  local cache = namesOf(database)
  local name = cache.nameOf[spellId]

  if not name then return nil end

  cache.variants = cache.variants or variantsOf(cache)

  return cache.variants[name]
end

function EchoCatalog.Variants(spellId)
  return lookup(spellId, nil, variants)
end

local function compareQualities(a, b)
  if a.name ~= b.name then
    return a.name < b.name
  end

  if a.quality ~= b.quality then
    return a.quality < b.quality
  end

  return a.spellId < b.spellId
end

function EchoCatalog.NameList()
  local database, reason = EchoCatalog.Database()

  if not database then
    return nil, reason
  end

  local cache = namesOf(database)

  if not cache.list then
    local list = {}

    for _, entry in pairs(cache.names) do list[#list + 1] = entry end

    sort(list, compareQualities)
    cache.list = list
  end

  return cache.list
end

function EchoCatalog.QualityList()
  local database, reason = EchoCatalog.Database()

  if not database then
    return nil, reason
  end

  if qualitiesCache and qualitiesCache.source == database then
    return qualitiesCache.list
  end

  local list = {}

  for _, spellId in ipairs(idsOf(database)) do
    local data = database[spellId]
    local raw = data.comment

    if type(raw) == "string" and raw ~= "" then
      local name = stripQuality(raw)

      list[#list + 1] = {
        spellId = spellId,
        name = name,
        lname = name:lower(),
        quality = data.quality,
        classMask = data.classMask or 0,
      }
    end
  end

  sort(list, compareQualities)
  qualitiesCache = { source = database, list = list }

  return list
end

function EchoCatalog.Description(spellId, stacks)
  if type(spellId) ~= "number" then return nil end

  local utils = Ebonhold.Utils()

  if not utils or type(utils.GetSpellDescription) ~= "function" then return nil end

  local ok, text = pcall(utils.GetSpellDescription, spellId, 4000, stacks or 1)

  return ok and type(text) == "string" and text ~= "" and text or nil
end
