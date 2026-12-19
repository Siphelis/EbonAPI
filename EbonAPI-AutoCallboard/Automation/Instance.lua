local Core = AutoCallboardCore
local L = AutoCallboardLocale
local RT = AutoCallboardRuntime
local state = RT.state

local Log = RT.Log

RT.instanceTargetDirty = true

local DUNGEON_MAX_ATTEMPTS = 20
local DUNGEON_RETRY_INTERVAL = 0.5

function RT.InvalidateInstanceTarget()
  RT.instanceTargetDirty = true
  RT.instanceTargetAttempts = 0
  RT.instanceTargetRetryAt = nil
end

function RT.ComputeCurrentInstanceQuestTarget()
  RT.instanceTargetPending = false

  if not state or not state.autoCurrentInstanceQuest then
    return nil, "disabled"
  end

  if not IsInInstance then
    return nil, "missing_is_in_instance"
  end

  local ok, inInstance, instanceType = pcall(IsInInstance)
  if not ok then
    return nil, "is_in_instance_failed"
  end

  if not inInstance then
    return nil, "not_in_instance"
  end

  if (not instanceType or instanceType == "") and GetInstanceInfo then
    local infoOk, _, infoInstanceType = pcall(GetInstanceInfo)
    if infoOk and type(infoInstanceType) == "string" then
      instanceType = infoInstanceType
    end
  end

  if Core.instanceCategory(instanceType) == 0 then
    return nil, "unsupported_instance_type:" .. tostring(instanceType)
  end

  local lfg = EbonAPI.ClientData.DungeonHere()
  local target, problem = Core.buildCurrentInstanceTarget({
      instanceType = instanceType,
      lfg = lfg,
      name = RT.SafeCall(GetRealZoneText),
    })

  if target then
    return target
  end

  local attempts = (RT.instanceTargetAttempts or 0) + 1

  RT.instanceTargetAttempts = attempts
  RT.instanceTargetPending = attempts < DUNGEON_MAX_ATTEMPTS

  if attempts == DUNGEON_MAX_ATTEMPTS and problem then
    Core.report(problem)
  end

  return nil, "unknown_dungeon"
end

function RT.GetCurrentInstanceQuestTarget()
  if not RT.instanceTargetDirty then
    return RT.instanceTargetCache, RT.instanceTargetReason
  end

  local now = GetTime()

  if RT.instanceTargetRetryAt and now < RT.instanceTargetRetryAt then
    return RT.instanceTargetCache, RT.instanceTargetReason
  end

  local target, reason = RT.ComputeCurrentInstanceQuestTarget()

  if not target and RT.requestedInstanceTarget then
    target, reason = RT.requestedInstanceTarget, nil
  end

  if target then
    RT.instanceTargetSignature = tostring(target.category) .. ":" .. tostring(target.name)
  else
    RT.instanceTargetSignature = "none:" .. tostring(reason)
  end

  RT.instanceTargetDirty = RT.instanceTargetPending == true

  if RT.instanceTargetDirty then
    RT.instanceTargetRetryAt = now + DUNGEON_RETRY_INTERVAL
  else
    RT.instanceTargetRetryAt = nil
  end

  RT.instanceTargetCache = target
  RT.instanceTargetReason = reason

  return target, reason
end

local API_INSTANCE_KINDS = { [2] = "party", [3] = "raid" }

function RT.BuildRequestedInstanceTarget(areaId, questType, name)
  areaId = math.floor(tonumber(areaId) or 0)

  local instanceType = API_INSTANCE_KINDS[tonumber(questType) or 0]

  if areaId <= 0 or not instanceType then
    return nil
  end

  local areaName = Core.travelAreaName(areaId)
  local label = Core.trim(name)
  local lfg = EbonAPI.ClientData.DungeonNamed(label) or EbonAPI.ClientData.DungeonNamed(areaName)

  return Core.buildCurrentInstanceTarget({
    instanceType = instanceType,
    areaId = areaId,
    lfg = lfg,
    name = label ~= "" and label or areaName,
  })
end

function RT.SetRequestedInstance(areaId, questType, name)
  local target = RT.BuildRequestedInstanceTarget(areaId, questType, name)

  RT.requestedInstanceTarget = target
  RT.requestedInstance = target and {
    areaId = target.areaId,
    questType = tonumber(questType),
    name = target.name,
  } or nil
  RT.InvalidateInstanceTarget()

  return target ~= nil
end

function RT.RefreshCurrentInstanceQuestTarget(source)
  local target, reason = RT.GetCurrentInstanceQuestTarget()

  local signature = RT.instanceTargetSignature

  if RT.currentInstanceQuestSignature ~= signature then
    RT.currentInstanceQuestSignature = signature
    if target then
      Log("instance", "target source=", source, " category=", target.category, " name=", target.name, " lfg=", target.lfg)
    elseif state and state.autoCurrentInstanceQuest then
      Log("instance", "target unavailable source=", source, " reason=", reason)
    end
  end

  return target
end

local zone = { dirty = true }
local ask

RT.zoneTargetSignature = "off"

local function ZoneActive()
  return state and state.autoCurrentZoneQuest and RT.IsStarted() and RT.GetActiveSelectionId() == nil
end

local function InInstance()
  local ok, inside = pcall(IsInInstance)

  return ok and inside and true or false
end

local function PlayerArea()
  if WorldMapFrame and RT.FrameIsVisibleOrShown(WorldMapFrame) then
    return nil, true
  end

  RT.SafeCall(SetMapToCurrentZone)

  local id = tonumber(RT.SafeCall(GetCurrentMapAreaID))

  if not id or id <= 1 then
    return nil
  end

  return id - 1
end

local function ZoneName(area)
  local name = EbonAPI.ClientData.ZoneName(area)

  if type(name) ~= "string" or name == "" then
    name = RT.SafeCall(GetRealZoneText)
  end

  return type(name) == "string" and name or ""
end

local function BoardHasZone(board, area)
  for _, quest in ipairs(board and board.quests or {}) do
    if Core.contractZone(quest) == area then
      return true
    end
  end

  return false
end

local function ZoneContractsInProgress(area)
  local board = RT.GetBoard()
  local list = {}

  for _, quest in ipairs(board and board.accepted or {}) do
    local index = Core.contractZone(quest) == area and RT.FindQuestLogIndexByID(quest.questId)

    if index then
      local _, _, _, _, _, _, complete = GetQuestLogTitle(index)

      if (tonumber(complete) or 0) <= 0 then
        list[#list + 1] = quest
      end
    end
  end

  return list
end

local function CloseAsk()
  local current = ask
  local frame = current and current.frame

  ask = nil

  if frame and frame.options and frame.options.onCancel == current.cancel then
    EbonAPI.Kit.closeDialog(false)
  end
end

local function StopForZone(token)
  local ids = {}

  if state.zoneAbandon and #(token.ids) > 0 then
    local still = {}

    for _, quest in ipairs(ZoneContractsInProgress(token.from)) do
      still[quest.questId] = true
    end

    for _, questId in ipairs(token.ids) do
      if still[questId] then
        ids[#ids + 1] = questId
      end
    end
  end

  RT.Stop()

  if #ids == 0 then
    return
  end

  if type(RT.api.AbandonQuests) ~= "function" then
    RT.api:Report(RT.api:Problem("ABANDON.API_MISSING", { count = #ids }))
    return
  end

  Log("zone", "abandon on leaving count=", #ids)
  RT.api:AbandonQuests(ids, true)
end

local function Ask()
  if ask then
    return
  end

  local token = { from = zone.followed, ids = {} }
  local titles = {}

  for i, quest in ipairs(ZoneContractsInProgress(token.from)) do
    token.ids[i] = quest.questId
    titles[i] = Core.questTitle(quest)
  end

  token.cancel = function()
    if ask ~= token then
      return
    end

    ask = nil
    zone.followed, zone.followedName = nil, nil
    Log("zone", "kept after leaving")
    RT.OnZoneMaybeChanged("continue")
  end

  local spec = {
    title = L.ZONE_LEFT_TITLE,
    text = string.format(L.ZONE_LEFT_BODY, zone.followedName or ""),
    accept = L.ZONE_LEFT_YES,
    cancel = L.ZONE_LEFT_NO,
    onAccept = function()
      if ask ~= token then
        return
      end

      ask = nil
      Log("zone", "stopped after leaving")
      StopForZone(token)
    end,
    onCancel = token.cancel,
  }

  if #titles > 0 then
    spec.content = function(box)
      box:Add("toggle", {
        text = string.format(L.ZONE_LEFT_ABANDON, #titles),
        tip = string.format(L.ZONE_LEFT_ABANDON_TIP, table.concat(titles, "\n")),
        value = state.zoneAbandon == true,
        onChange = function(_, value)
          RT.SetField("zoneAbandon", value and true or false)
        end,
      })
    end
  end

  ask = token
  token.frame = RT.api:Dialog(spec)
end

function RT.RefreshZoneTarget(source)
  local area, why = nil, "off"

  if not ZoneActive() then
    zone.followed, zone.followedName = nil, nil
    CloseAsk()
  elseif UnitOnTaxi and UnitOnTaxi("player") then
    why = "taxi"
  elseif InInstance() then
    why = "instance"
  else
    local here, mapShown = PlayerArea()

    if mapShown then
      zone.dirty = true
      return zone.current
    end

    if not here or not BoardHasZone(RT.GetBoard(), here) then
      why = "none"
    elseif zone.followed == nil or zone.followed == here then
      if zone.followed == nil then
        zone.followed, zone.followedName = here, ZoneName(here)
      end

      CloseAsk()
      area, why = here, "zone"
    else
      why = "ask"
      Ask()
    end
  end

  zone.dirty = false
  zone.current = area

  local signature = why .. ":" .. tostring(zone.followed)

  if signature ~= RT.zoneTargetSignature then
    RT.zoneTargetSignature = signature
    Log("zone", "target source=", source, " state=", why, " followed=", tostring(zone.followed))
  end

  return area
end

function RT.GetZoneTarget()
  if zone.dirty then
    return RT.RefreshZoneTarget("pending")
  end

  return zone.current
end

function RT.GetZoneTargetName()
  return zone.current and zone.followedName or nil
end

function RT.OnZoneMaybeChanged(source)
  local before = RT.zoneTargetSignature

  RT.RefreshZoneTarget(source)

  if RT.zoneTargetSignature ~= before then
    RT.EvaluateBoard("zone")
    RT.RefreshBoardGraft()
  end
end

if WorldMapFrame and WorldMapFrame.HookScript then
  WorldMapFrame:HookScript("OnHide", function()
    if zone.dirty and ZoneActive() then
      RT.OnZoneMaybeChanged("map")
    end
  end)
end
