local Pieces = {}

EbonAPI.PerfPieces = Pieces

local MAX_DEPTH = 32
local EXTENSION_MAX = 48
local RETRY_EVERY = 4.95
local CARDS_FRAME_CAP = 1800
local CARDS_EVENT_CAP = 400

local TARGET_SPEC = [[
DragonUI.Nameplates.module.eventFrame OnEvent
DragonUI.Nameplates.module.scannerFrame OnUpdate
DragonUI.AuraCooldownsModule.frames.eventFrame OnEvent
DragonUI_CombatQueueFrame OnEvent
skillTreeFrame OnUpdate
EbonholdSuperTrackPin.driver OnUpdate
ProjectEbonholdPerkFrame OnUpdate
ProjectEbonholdTrialHUD OnUpdate
HardmodeFrame OnEvent
DragonUI.Nameplates.unitcache.OnCombatLog
DragonUI.Nameplates.auras.HandleCombatLog
DragonUI.Nameplates.auras.PruneCaches
DragonUI.Nameplates.auras.DebuffRuntime.UpdateAuraCacheFromUnit
DragonUI.Nameplates.tap.PruneCache
DragonUI.Nameplates.layout.FlushPendingPlateLayout
DragonUI.Nameplates.identity.FindUniquePlateForUnit
DragonUI.CombatQueue.ProcessQueue
DragonUI.SetupMainBarPageDriver
ProjectEbonhold.SkillTree.UpdateTotalSoulPoints
ProjectEbonhold.HardmodeUI.Refresh
ProjectEbonhold.DeathRecap.Capture
ProjectEbonhold.CallboardUI.Refresh
ToolbeltService.Request
ToolbeltService.GetSellPreview
ToolbeltService.Sell
ToolbeltService.Repair
]]

local EXTENSION_SPEC = "unitcache auras tap layout castbar identity"

local clock = debugprofilestop
local records, index, stats, touched, kids
local touchedN, depth, cost, lastTry, active = 0, 0, 0, 0, false
local scanPlaced, priorityN, extensionN = 0, 0, 0
local recordCount = 0
local targets, targetN, extTables, priorityCap, extensionCap
local cardsFrames, cardsEvents, cardsHooked, cardsTops
local cardsFrameN, cardsEventN, cardsDropped, cardsStart = 0, 0, 0, 0
local scanKeys

local function split(path)
  local parts, n = {}, 0

  for part in string.gmatch(path, "[^%.]+") do
    n = n + 1
    parts[n] = part
  end

  return parts, n
end

local function labelOf(parts, n)
  if n == 1 or (n == 2 and parts[1] == "DragonUI") then
    return parts[n]
  end

  return parts[n - 1] .. "." .. parts[n]
end

local function buildTargets()
  targets, targetN = {}, 0

  for path, script in string.gmatch(TARGET_SPEC, "(%S+)[ ]?(%a*)\n") do
    local parts, n = split(path)

    targetN = targetN + 1
    targets[targetN] = { parts = parts, n = n, script = script ~= "" and script or nil, label = labelOf(parts, n) }
  end

  priorityCap = targetN
  extensionCap = math.min(EXTENSION_MAX, EbonAPI.Perf.LIMITS.pieceWraps - priorityCap)
  extTables = {}

  for name in string.gmatch(EXTENSION_SPEC, "%S+") do
    local parts, n = split("DragonUI.Nameplates." .. name)

    extTables[#extTables + 1] = { parts = parts, n = n, name = name }
  end
end

local function ensure()
  if records then return end

  records, index, stats, touched, kids = {}, {}, {}, {}, {}
  cardsFrames, cardsEvents, cardsTops = {}, {}, {}
  cardsHooked = setmetatable({}, { __mode = "k" })
  scanKeys = {}

  for i = 1, MAX_DEPTH do
    kids[i] = 0
  end

  buildTargets()
end

local function step(node, key)
  return node[key]
end

local function walk(parts, n)
  local node = _G

  for i = 1, n do
    if type(node) ~= "table" then return nil end

    local ok, value = pcall(step, node, parts[i])

    if not ok then return nil end

    node = value
  end

  return node
end

local function leave(st, ev, c0, c1, ok, ...)
  local c2 = clock()
  local level = depth
  local net = c2 - c1 - kids[level]

  depth = level - 1
  net = net > 0 and net or 0
  st.calls, st.total, st.net = st.calls + 1, st.total + c2 - c1, st.net + net

  if ev then
    ev.calls, ev.total, ev.net = ev.calls + 1, ev.total + c2 - c1, ev.net + net
  end

  if not st.touched then
    st.touched = true
    touchedN = touchedN + 1
    touched[touchedN] = st
  end

  st.fc, st.fnet = st.fc + 1, st.fnet + net

  local c3 = clock()

  cost = cost + (c1 - c0) + (c3 - c2)

  if level > 1 then
    kids[level - 1] = kids[level - 1] + (c3 - c0)
  end

  if ok then
    return ...
  end

  error((...), 0)
end

local function makeFunction(orig, st)
  return function(...)
    if not active or depth >= MAX_DEPTH then
      return orig(...)
    end

    local c0 = clock()

    depth = depth + 1
    kids[depth] = 0

    local c1 = clock()

    return leave(st, nil, c0, c1, pcall(orig, ...))
  end
end

local function eventStat(events, event)
  local ev = events[event]

  if not ev then
    ev = { calls = 0, total = 0, net = 0 }
    events[event] = ev
  end

  return ev
end

local function makeEvent(orig, st)
  local events = st.ev

  return function(self, event, ...)
    if not active or depth >= MAX_DEPTH then
      return orig(self, event, ...)
    end

    local c0 = clock()
    local ev = event ~= nil and eventStat(events, event) or nil

    depth = depth + 1
    kids[depth] = 0

    local c1 = clock()

    return leave(st, ev, c0, c1, pcall(orig, self, event, ...))
  end
end

local function statFor(label, withEvents)
  local st = stats[label]

  if not st then
    st = { label = label, calls = 0, total = 0, net = 0, fc = 0, fnet = 0, touched = false, ev = withEvents and {} or nil }
    stats[label] = st
  end

  return st
end

local function record(owner, key, orig, wrapper, script, st)
  local byOwner = index[owner]

  if not byOwner then
    byOwner = {}
    index[owner] = byOwner
  end

  local rec = { owner = owner, key = key, orig = orig, wrapper = wrapper, script = script, st = st }

  byOwner[key] = rec
  recordCount = recordCount + 1
  records[recordCount] = rec
end

local function placeFrame(owner, script, label)
  if type(owner) ~= "table" or type(owner.GetScript) ~= "function" or type(owner.SetScript) ~= "function"
    or type(owner.IsProtected) ~= "function" then
    return false
  end

  local byOwner = index[owner]

  if byOwner and byOwner[script] then return false end

  local okProt, protected = pcall(owner.IsProtected, owner)

  if not okProt or protected then return false end

  local okGet, orig = pcall(owner.GetScript, owner, script)

  if not okGet or type(orig) ~= "function" then return false end

  local isEvent = script == "OnEvent"
  local st = statFor(label, isEvent)
  local wrapper = isEvent and makeEvent(orig, st) or makeFunction(orig, st)

  if not pcall(owner.SetScript, owner, script, wrapper) then return false end

  record(owner, script, orig, wrapper, script, st)

  return true
end

local function placeField(owner, key, label, prefix)
  if type(owner) ~= "table" then return false end

  local byOwner = index[owner]

  if byOwner and byOwner[key] then return false end

  local orig = owner[key]

  if type(orig) ~= "function" then return false end

  local st = statFor(label or (prefix .. "." .. key), false)
  local wrapper = makeFunction(orig, st)

  owner[key] = wrapper
  record(owner, key, orig, wrapper, nil, st)

  return true
end

local function placePriority()
  for i = 1, targetN do
    if priorityN >= priorityCap then return end

    local target = targets[i]
    local done

    if target.script then
      done = placeFrame(walk(target.parts, target.n), target.script, target.label)
    else
      done = placeField(walk(target.parts, target.n - 1), target.parts[target.n], target.label)
    end

    if done then
      priorityN = priorityN + 1
      scanPlaced = scanPlaced + 1
    end
  end
end

local function sortedFunctionKeys(owner)
  local keyN = 0

  for key, value in pairs(owner) do
    if type(key) == "string" and type(value) == "function" then
      keyN = keyN + 1
      scanKeys[keyN] = key
    end
  end

  table.sort(scanKeys)

  return keyN
end

local function placeExtensions()
  for i = 1, #extTables do
    if extensionN >= extensionCap then return end

    local ext = extTables[i]
    local owner = walk(ext.parts, ext.n)

    if type(owner) == "table" then
      local keyN = sortedFunctionKeys(owner)

      for j = 1, keyN do
        if extensionN >= extensionCap then break end

        if placeField(owner, scanKeys[j], nil, ext.name) then
          extensionN = extensionN + 1
          scanPlaced = scanPlaced + 1
        end
      end

      for j = 1, keyN do
        scanKeys[j] = nil
      end
    end
  end
end

local scanFailed

local function scanBody()
  scanFailed = true
  placePriority()
  placeExtensions()
  scanFailed = false
end

local function scan()
  scanPlaced = 0
  pcall(scanBody)

  if scanFailed then
    for j = 1, #scanKeys do
      scanKeys[j] = nil
    end

    scanPlaced = 0
  end

  return scanPlaced
end

local function cardsReset()
  cardsFrames, cardsEvents, cardsFrameN, cardsEventN, cardsDropped, cardsStart = {}, {}, 0, 0, 0, GetTime()
end

local function cardsTenth(value)
  return value and math.floor(value * 10 + 0.5) / 10 or "nil"
end

local function cardsNote(what, buttonIndex)
  if not active then return end

  if cardsEventN >= CARDS_EVENT_CAP then
    cardsDropped = cardsDropped + 1

    return
  end

  cardsEventN = cardsEventN + 1
  cardsEvents[cardsEventN] = string.format("%.2f;%s;%d", GetTime() - cardsStart, what, buttonIndex)
end

local function cardsHook(button, buttonIndex)
  if cardsHooked[button] then return end

  cardsHooked[button] = true

  button:HookScript("OnEnter", function() cardsNote("enter", buttonIndex) end)
  button:HookScript("OnLeave", function() cardsNote("leave", buttonIndex) end)
end

local function cardsFocus()
  local focus = GetMouseFocus()

  if not focus then return "none" end

  local name = focus:GetName()

  if name then return name end

  local parent = focus:GetParent()

  return focus:GetObjectType() .. " in " .. ((parent and parent:GetName()) or "?")
end

local function cardsFrame(elapsed)
  local lootCards = EbonAPI.LootCards
  local frame, buttons, roots

  if lootCards and lootCards.Frames then
    frame, buttons, roots = lootCards.Frames()
  end

  if not frame or not frame:IsShown() then return end

  for buttonIndex = 1, #buttons do
    cardsHook(buttons[buttonIndex], buttonIndex)
  end

  if cardsFrameN >= CARDS_FRAME_CAP then
    cardsDropped = cardsDropped + 1

    return
  end

  local rootN = #roots

  for rootIndex = 1, rootN do
    cardsTops[rootIndex] = cardsTenth(roots[rootIndex]:GetTop())
  end

  local perk = rawget(_G, "ProjectEbonholdPerkFrame")
  local _, centerY = perk and perk:GetCenter()

  cardsFrameN = cardsFrameN + 1
  cardsFrames[cardsFrameN] = string.format("%.2f;%s;%s;%s;%s", GetTime() - cardsStart,
    cardsTenth(elapsed and elapsed * 1000), table.concat(cardsTops, ",", 1, rootN), cardsTenth(centerY), cardsFocus())
end

function Pieces.cards()
  if cardsFrameN == 0 and cardsEventN == 0 then return nil end

  return { fmt = "t;dtMs;rootTops;perkCenterY;focus", frames = cardsFrames, events = cardsEvents, dropped = cardsDropped }
end

function Pieces.place()
  ensure()
  clock = debugprofilestop
  cardsReset()

  if recordCount == 0 then
    for label in pairs(stats) do
      stats[label] = nil
    end

    for i = touchedN, 1, -1 do
      touched[i] = nil
    end

    touchedN, cost = 0, 0
  end

  active = true
  lastTry = GetTime()

  return scan()
end

function Pieces.retry()
  if not active or priorityN + extensionN >= priorityCap + extensionCap then return 0 end

  local at = GetTime()

  if at - lastTry < RETRY_EVERY then return 0 end

  lastTry = at

  return scan()
end

function Pieces.remove()
  for i = recordCount, 1, -1 do
    local rec = records[i]

    if rec.script then
      local ok, current = pcall(rec.owner.GetScript, rec.owner, rec.script)

      if ok and current == rec.wrapper then
        pcall(rec.owner.SetScript, rec.owner, rec.script, rec.orig)
      end
    elseif rec.owner[rec.key] == rec.wrapper then
      rec.owner[rec.key] = rec.orig
    end

    records[i] = nil
  end

  if index then
    for owner in pairs(index) do
      index[owner] = nil
    end
  end

  recordCount, priorityN, extensionN, active = 0, 0, 0, false
end

function Pieces.original(owner, key, current)
  local rec = index and index[owner] and index[owner][key]

  return rec and rec.wrapper == current and rec.orig or current
end

function Pieces.placed() return recordCount end

function Pieces.depth() return depth end

function Pieces.stats()
  ensure()

  return stats
end

function Pieces.takeCost()
  local taken = cost

  cost = 0

  return taken
end

function Pieces.frame(elapsed)
  if active then cardsFrame(elapsed) end

  for i = touchedN, 1, -1 do
    local st = touched[i]

    st.touched, st.fc, st.fnet = false, 0, 0
    touched[i] = nil
  end

  touchedN = 0
end

local function byNet(a, b)
  return a.net > b.net
end

function Pieces.top(limit)
  local out, count = {}, 0

  for i = 1, touchedN do
    local st = touched[i]

    if st.fnet > 0 or st.fc > 0 then
      count = count + 1
      out[count] = { label = st.label, calls = st.fc, net = st.fnet }
    end
  end

  table.sort(out, byNet)

  for i = count, limit + 1, -1 do
    out[i] = nil
  end

  return out
end
