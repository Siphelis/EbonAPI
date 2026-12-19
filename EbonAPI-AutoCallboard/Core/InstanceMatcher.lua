local Core = AutoCallboardCore or {}
AutoCallboardCore = Core

local type, tonumber = type, tonumber

local trim = Core.trim
local normalizeMatchText = Core.normalizeMatchText

function Core.instanceCategory(instanceType)
  instanceType = normalizeMatchText(instanceType)

  if instanceType == "party" then
    return Core.CATEGORY.DUNGEON
  end

  if instanceType == "raid" then
    return Core.CATEGORY.RAID
  end

  return 0
end

local function isInstanceCategory(category)
  return category == Core.CATEGORY.DUNGEON or category == Core.CATEGORY.RAID
end

function Core.buildCurrentInstanceTarget(info)
  if type(info) ~= "table" then
    return nil
  end

  if info.builtTarget then
    return info
  end

  local category = Core.sanitizeCategory(info.category)
  if category == 0 then
    category = Core.instanceCategory(info.instanceType)
  end

  if not isInstanceCategory(category) then
    return nil
  end

  local lfg = tonumber(info.lfg)

  if not lfg then
    local zone = trim(info.name)

    return nil, Core.problem("MATCHER.NO_ALIAS", { zone = zone ~= "" and zone or "-", name = zone })
  end

  local dungeon = EbonAPI.ClientData.Dungeon(lfg)

  return {
    builtTarget = true,
    instanceType = trim(info.instanceType),
    name = dungeon and dungeon.name or trim(info.name),
    category = category,
    areaId = tonumber(info.areaId),
    lfg = lfg,
  }
end

local function questMatchesBuiltTarget(quest, target)
  if type(quest) ~= "table" or not target or Core.questCategory(quest) ~= target.category then
    return false
  end

  local _, lfg = EbonAPI.ClientData.PlaceIn(Core.questTitle(quest) .. " " .. Core.objectiveText(quest))

  return lfg == target.lfg
end

function Core.isQuestExcluded(excluded, key)
  return type(excluded) == "table" and key ~= nil and excluded[key] == true
end

function Core.questMatchesInstanceTarget(quest, currentInstanceTarget)
  local target = Core.buildCurrentInstanceTarget(currentInstanceTarget)

  if not target then
    return false
  end

  return questMatchesBuiltTarget(quest, target)
end

function Core.contractZone(quest)
  if type(quest) ~= "table" or Core.questCategory(quest) ~= Core.CATEGORY.OPEN_WORLD then
    return nil
  end

  local area = tonumber(quest.poiArea)

  return area and area > 0 and area or nil
end

local function zoneTakes(quest, area)
  return area ~= nil and Core.contractZone(quest) == area and (tonumber(quest.cost) or 0) == 0
end

function Core.wantedContracts(quests, desired, currentInstanceTarget, excluded, zoneArea)
  local wanted, unpaid = {}, {}

  if type(quests) ~= "table" then
    return wanted, unpaid
  end

  local target = Core.buildCurrentInstanceTarget(currentInstanceTarget)
  local taken = {}

  local function consider(quest, isWanted)
    local key = Core.questKey(quest)

    if key and isWanted and not taken[key]
        and tonumber(quest.state) == Core.STATE.AVAILABLE
        and not Core.isQuestExcluded(excluded, key) then
      taken[key] = true

      if Core.paysNothing(quest) then
        unpaid[#(unpaid) + 1] = quest
      else
        wanted[#(wanted) + 1] = quest
      end
    end
  end

  if target then
    for i = 1, #(quests) do
      consider(quests[i], questMatchesBuiltTarget(quests[i], target))
    end
  end

  if type(desired) == "table" then
    for i = 1, #(quests) do
      consider(quests[i], desired[Core.questKey(quests[i]) or ""] == true)
    end
  end

  if zoneArea then
    for i = 1, #(quests) do
      consider(quests[i], zoneTakes(quests[i], zoneArea))
    end
  end

  return wanted, unpaid
end

function Core.pickContract(wanted, inJournal, finished, busy)
  local held

  for i = 1, #(wanted) do
    local quest = wanted[i]

    if not inJournal(quest) then
      if not finished[Core.questKey(quest)] then
        return quest, false
      end

      held = held or quest
    end
  end

  if held and not busy then
    return held, true
  end

  return nil, false, held
end
