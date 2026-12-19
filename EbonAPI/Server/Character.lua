EbonAPI = EbonAPI or {}
EbonAPI.Character = {}

local Character = EbonAPI.Character
local Lib, Bus = EbonAPI.Lib, EbonAPI.Bus

local cache, dirty = nil, true

local OWNER = "EbonAPI.Character"
local STAT_KEYS = { "strength", "agility", "stamina", "intellect", "spirit" }
local EVENTS = { "UNIT_STATS", "UNIT_AURA", "UNIT_DAMAGE", "UNIT_ATTACK_SPEED", "UNIT_ATTACK_POWER", "UNIT_MAXHEALTH", "UNIT_MAXPOWER", "UNIT_LEVEL", "PLAYER_LEVEL_UP", "PLAYER_EQUIPMENT_CHANGED", "COMBAT_RATING_UPDATE", "SPELLS_CHANGED" }

local function rating(constant, fallback)
  return GetCombatRating(constant or fallback) or 0
end

local function fillMelee(melee)
  local minMain, maxMain, minOff, maxOff = UnitDamage("player")
  local mainSpeed, offSpeed = UnitAttackSpeed("player")

  melee.min = minMain or 0
  melee.max = maxMain or 0
  melee.speed = mainSpeed or 0
  melee.offMin = minOff or 0
  melee.offMax = maxOff or 0
  melee.offSpeed = offSpeed or 0
end

local function fillRanged(ranged)
  local rangedSpeed, minRanged, maxRanged = UnitRangedDamage("player")

  ranged.min = minRanged or 0
  ranged.max = maxRanged or 0
  ranged.speed = rangedSpeed or 0
end

local function fillRatings(stats)
  stats.critMelee = GetCritChance()
  stats.critRanged = GetRangedCritChance()
  stats.critSpell = GetSpellCritChance(2)
  stats.critRatingMelee = rating(CR_CRIT_MELEE, 9)
  stats.critRatingRanged = rating(CR_CRIT_RANGED, 10)
  stats.critRatingSpell = rating(CR_CRIT_SPELL, 11)

  local hasteConstant, hitConstant = CR_HASTE_MELEE or 18, CR_HIT_MELEE or 6
  stats.hasteRating = GetCombatRating(hasteConstant) or 0
  stats.hastePercent = GetCombatRatingBonus(hasteConstant)
  stats.hitRating = GetCombatRating(hitConstant) or 0
  stats.hitPercent = GetCombatRatingBonus(hitConstant)
  stats.expertiseRating = GetCombatRating(CR_EXPERTISE or 24) or 0
  stats.expertisePercent = GetExpertise()
  stats.armorPenRating = GetCombatRating(CR_ARMOR_PENETRATION or 25) or 0
  stats.armorPenPercent = GetArmorPenetration()

  stats.defenseRating = GetCombatRating(2) or 0
  stats.resilienceRating = GetCombatRating(17) or 0
end

local function build()
  local stats = cache or { spellPower = {}, melee = {}, ranged = {} }

  stats.level = UnitLevel("player")
  local _, classToken = UnitClass("player")
  stats.classToken = classToken

  for i = 1, #STAT_KEYS do
    stats[STAT_KEYS[i]] = select(2, UnitStat("player", i))
  end

  local apBase, apPos, apNeg = UnitAttackPower("player")
  stats.attackPower = (apBase or 0) + (apPos or 0) + (apNeg or 0)
  local rapBase, rapPos, rapNeg = UnitRangedAttackPower("player")
  stats.rangedAttackPower = (rapBase or 0) + (rapPos or 0) + (rapNeg or 0)

  for school = 1, 7 do
    stats.spellPower[school] = GetSpellBonusDamage(school)
  end

  local _, effectiveArmor = UnitArmor("player")
  stats.armor = effectiveArmor
  stats.health = UnitHealthMax("player")
  stats.power = UnitPowerMax and UnitPowerMax("player", 0) or UnitManaMax("player")
  stats.powerType = UnitPowerType("player")

  fillRatings(stats)
  fillMelee(stats.melee)
  fillRanged(stats.ranged)

  local mainHandLink = GetInventoryItemLink("player", 16)
  stats.twoHanded = (mainHandLink and select(9, GetItemInfo(mainHandLink))) == "INVTYPE_2HWEAPON"
  stats.titanGrip = (IsSpellKnown and IsSpellKnown(46917)) and true or false

  return stats
end

local function markDirty()
  dirty = true
end

function Character.GetStats()
  if dirty or not cache then
    cache = build()
    dirty = false
  end

  return Lib.copyDeep(cache)
end

for index = 1, #EVENTS do
  Bus.on(EVENTS[index], markDirty, OWNER)
end
