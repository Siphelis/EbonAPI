EbonAPI = EbonAPI or {}
EbonAPI.Windows = {}

local Windows = EbonAPI.Windows
local Bricks = EbonAPI.Bricks
local Skins = EbonAPI.Skins
local DB = EbonAPI.DB
local Catalog = EbonAPI.Catalog

local type, ipairs, pairs, next, sort, abs, max, min = type, ipairs, pairs, next, table.sort, math.abs, math.max, math.min

local S = Skins.value

local containers = {}
local list = {}
local store = nil

local function positions()
  if not DB.isAttached() then return nil end

  store = store or DB.store("EbonAPI", { account = { windows = {} } })

  if type(store.account.windows) ~= "table" then store.account.windows = {} end

  return store.account.windows
end

local function save(frame)
  local saved = positions()

  if not saved then return end

  local point, _, relativePoint, x, y = frame:GetPoint(1)

  saved[frame.id] = { point = point, relativePoint = relativePoint, x = x, y = y }
end

Windows.save = save

local function nearest(best, candidate, distance)
  if abs(candidate) <= distance and (best == nil or abs(candidate) < abs(best)) then return candidate end

  return best
end

function Windows.snap(frame)
  local distance = S("windows.snap")
  local left, right, top, bottom = frame:GetLeft(), frame:GetRight(), frame:GetTop(), frame:GetBottom()

  if distance <= 0 or not (left and right and top and bottom) then return false end

  local gap = S("windows.gap")
  local dx, dy = nil, nil

  for _, other in ipairs(list) do
    if other ~= frame and other:IsShown() then
      local oLeft, oRight, oTop, oBottom = other:GetLeft(), other:GetRight(), other:GetTop(), other:GetBottom()

      if oLeft and oRight and oTop and oBottom then
        local sideBySide = bottom < oTop + distance and top > oBottom - distance
        local stacked = left < oRight + distance and right > oLeft - distance

        if sideBySide then
          dx = nearest(dx, oRight + gap - left, distance)
          dx = nearest(dx, oLeft - gap - right, distance)
          dy = nearest(dy, oTop - top, distance)
          dy = nearest(dy, oBottom - bottom, distance)
        end

        if stacked then
          dy = nearest(dy, oBottom - gap - top, distance)
          dy = nearest(dy, oTop + gap - bottom, distance)
          dx = nearest(dx, oLeft - left, distance)
          dx = nearest(dx, oRight - right, distance)
        end
      end
    end
  end

  if dx == nil and dy == nil then return false end

  frame:ClearAllPoints()
  frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left + (dx or 0), top + (dy or 0))

  return true
end

local function anyShown(group)
  for _, frame in ipairs(list) do
    if frame.group == group and frame:IsShown() then return true end
  end

  return false
end

Windows.anyShown = anyShown

local function moved(self)
  Windows.snap(self)
  save(self)

  if self.afterMoved then self.afterMoved(self) end
end

local pending = {}
local waiter = nil

local function later(run)
  pending[#pending + 1] = run

  if not waiter then
    waiter = CreateFrame("Frame")
    waiter:RegisterEvent("PLAYER_REGEN_ENABLED")
    waiter:SetScript("OnEvent", function()
      local queue = pending

      pending = {}

      for _, job in ipairs(queue) do
        job()
      end
    end)
  end
end

local function locked()
  return InCombatLockdown and InCombatLockdown()
end

local SERVER = {
  "CollectionsJournal", "CustomKnowledgeBaseFrame", "DragonUI_BagsterFrame1", "DragonUI_BagsterFrame2",
  "DragonUI_BagsterFrame3", "EbonholdCallboardCompactFrame", "EbonholdCallboardFrame",
  "EbonholdContractsFrame", "EbonholdExtractionFrame", "EbonholdTalentFrame", "ExtBankFrame", "HardmodeFrame",
  "ItemRecoveryFrame", "ProjectEbonholdPeddlerPanel", "ProjectEbonholdScavengersEyePanel", "TradeSkillFrame",
  "VoidStorageFrame", "WardrobeFrame", "WorldMapFrame",
}
local LEVEL_TOP, LEVEL_ROOF, LEVEL_FLOOR = 127, 95, 25

local pile = {}
local owedSettle = false

local function protectedNow(frame)
  return locked() and frame.IsProtected and frame:IsProtected()
end

local function squeezed(set, from, gap)
  local levels, placed, at = {}, {}, from

  for level in pairs(set) do levels[#levels + 1] = level end

  sort(levels)

  for index, level in ipairs(levels) do
    if index > 1 then at = at + min(gap, level - levels[index - 1]) end

    placed[level] = at
  end

  return placed, at
end

local function fit(window, high)
  local strata, own = window:GetFrameStrata(), window:GetFrameLevel()
  local frames, under, over = {}, { [own] = true }, {}

  local function walk(frame, raised)
    for _, child in ipairs({ frame:GetChildren() }) do
      local level = child:GetFrameLevel()
      local set = (raised or high ~= strata and child:GetFrameStrata() == high) and over or under

      frames[#frames + 1] = { child, level, set }
      set[level] = true

      if set == over and not raised then child:SetFrameStrata(strata) end

      walk(child, set == over)
    end
  end

  walk(window, false)

  local room = LEVEL_ROOF - LEVEL_FLOOR
  local gap, placed, top = room, {}, nil

  repeat
    placed[under], top = squeezed(under, 1, gap)

    if next(over) then placed[over], top = squeezed(over, top + 1, gap) end

    gap = gap - 1
  until gap == 0 or top <= room

  window:SetFrameLevel(placed[under][own])

  for _, item in ipairs(frames) do item[1]:SetFrameLevel(placed[item[3]][item[2]]) end
end

local followed, picked = false, nil

local function followPick()
  if followed then return end

  followed = true

  hooksecurefunc("WorldMapFrame_SelectQuestFrame", function(quest)
    local level = WorldMapPOIFrame:GetFrameLevel()

    if picked then picked:SetFrameLevel(level) end

    picked = quest.poiIcon
    picked:SetFrameLevel(level + 1)
  end)
end

local function extent(frame, low, top, strata, strays)
  for _, child in ipairs({ frame:GetChildren() }) do
    local own, level = strays and child:GetFrameStrata(), child:GetFrameLevel()

    if own and own ~= strata and not strays[child] then
      strays[child] = own
      strays[#strays + 1] = child
    end

    low, top = extent(child, strays and strays[child] and low or min(low, level), max(top, level), strata, strays)
  end

  return low, top
end

local function container(frame)
  while frame do
    local at = frame.kitAttach

    if frame.frontOnShow and not at then return frame end

    frame = at and (at.ancestor or at.frame) or frame.GetParent and frame:GetParent() or nil
  end

  return nil
end

local function managed(frame)
  return frame:GetParent() == UIParent and not frame.kitAttach and not frame.kitStrata
end

local function above(frame, low, need, roof, stacked)
  local strata, top = frame:GetFrameStrata(), 0

  for _, other in ipairs({ UIParent:GetChildren() }) do
    local leaving = stacked and other.frontOnShow and managed(other) and not protectedNow(other)

    if other ~= frame and not other.kitAttach and not leaving and other:IsShown() and other:GetFrameStrata() == strata then
      local _, reach = extent(other, 0, max(top, other:GetFrameLevel()))

      top = reach
    end
  end

  EbonAPI.Kit.relevel(frame, min(top + 1, max(1, roof - need)) + frame:GetFrameLevel() - low)
end

local function settle()
  local order, high = Catalog.strataOrder, S("window.strata")
  local rank, level, front, deferred = 1, LEVEL_FLOOR, true, false

  while order[rank] ~= high do rank = rank + 1 end

  for index = #pile, 1, -1 do
    local window = pile[index]

    if managed(window) then
      if protectedNow(window) then
        deferred = true
      else
        local was = window:GetFrameStrata()

        if window:GetName() == "WorldMapFrame" and was ~= high then
          fit(window, high)
          followPick()
        end

        local base, strays = window:GetFrameLevel(), window.strays or {}
        local low, top = extent(window, base, base, was, strays)

        if top - low + 1 >= LEVEL_TOP then
          fit(window, was)
          base = window:GetFrameLevel()
          low, top = extent(window, base, base, was, strays)
        end

        local need = top - low + 1

        if not front and level - need < LEVEL_FLOOR and level < LEVEL_ROOF then
          rank, level = max(1, rank - 1), LEVEL_ROOF
        end

        window.strays = not front and strays or nil
        window:SetFrameStrata(order[rank])

        for _, child in ipairs(strays) do
          child:SetFrameStrata(child:IsObjectType("GameTooltip") and strays[child] or order[rank])
        end

        if front then
          above(window, low, need, LEVEL_ROOF, true)

          for _, child in ipairs(strays) do child:SetFrameStrata(strays[child]) end
        else
          level = max(1, min(max(LEVEL_FLOOR, level - need), LEVEL_TOP + 1 - need))
          EbonAPI.Kit.relevel(window, level + base - low)
        end

        if window:GetFrameStrata() ~= was or window:GetFrameLevel() ~= base then EbonAPI:Emit("WINDOW_STACKED", window) end
      end

      front = false
    end
  end

  if deferred and not owedSettle then
    owedSettle = true
    later(function()
      owedSettle = false
      settle()
    end)
  end
end

local function unstack(window)
  for index, candidate in ipairs(pile) do
    if candidate == window then
      table.remove(pile, index)
      return settle()
    end
  end
end

function Windows.front(target)
  local window = container(target)

  if not (window and window:IsShown()) or pile[#pile] == window then return end

  if not window.kitStrata then
    for index = #pile, 1, -1 do
      if pile[index] == window then table.remove(pile, index) end
    end

    pile[#pile + 1] = window
    settle()
  elseif not protectedNow(window) then
    local level = window:GetFrameLevel()
    local low, top = extent(window, level, level)

    above(window, low, top - low + 1, LEVEL_TOP + 1, false)
  end
end

function Windows.join(frame)
  if frame.frontOnShow then return end

  frame.frontOnShow = true
  frame:HookScript("OnShow", function()
    if not frame.kitAttach then Windows.front(frame) end
  end)
  frame:HookScript("OnHide", unstack)
  Windows.front(frame)
end

Bricks.join = Windows.join

local held = nil

CreateFrame("Frame"):SetScript("OnUpdate", function()
  for index = #SERVER, 1, -1 do
    local frame = rawget(_G, SERVER[index])

    if frame then
      table.remove(SERVER, index)
      Windows.join(frame)
    end
  end

  local down = IsMouseButtonDown()

  if down and not held then Windows.front(GetMouseFocus()) end

  held = down
end)

function Windows.create(id, name, group, matter)
  local frame = containers[id]

  if frame then return frame end

  frame = Bricks.Container(name, matter)
  frame.id = id
  frame.group = group
  frame.onMoved = moved

  if name and type(UISpecialFrames) == "table" then
    UISpecialFrames[#UISpecialFrames + 1] = name
  end

  frame:HookScript("OnHide", function()
    Bricks.closeMenu()

    if not group and not anyShown() then Bricks.sound("window.sound.close") end
  end)

  containers[id] = frame
  list[#list + 1] = frame

  return frame
end

local function unlist(frame)
  for index, candidate in ipairs(list) do
    if candidate == frame then
      table.remove(list, index)
      return true
    end
  end

  return false
end

local function restore(frame, origin)
  frame:ClearAllPoints()

  for _, p in ipairs(origin) do
    frame:SetPoint(p[1], p[2], p[3], p[4], p[5])
  end
end

local function placeNow(frame, initial)
  local saved = positions()
  local position = saved and saved[frame.id]

  frame:ClearAllPoints()

  if type(position) == "table" and position.point then
    frame:SetPoint(position.point, UIParent, position.relativePoint or position.point, position.x or 0, position.y or 0)
  elseif initial then
    initial(frame)
  elseif frame.adoptOrigin and #frame.adoptOrigin.points > 0 then
    restore(frame, frame.adoptOrigin.points)
  else
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  end
end

function Windows.place(frame, initial)
  frame.placeInitial = initial

  if (frame.adoptOrigin or frame.adoptPending) and locked() then
    later(function()
      placeNow(frame, initial)
    end)

    return
  end

  placeNow(frame, initial)
end

function Windows.entrust(frame, onMoved, initial)
  local saved = positions()

  if saved then saved[frame.id] = nil end

  frame.onMoved, frame.placeInitial = onMoved, initial
end

function Windows.keep(frame)
  local saved = positions()
  local position = saved and frame.id and saved[frame.id]

  if frame.adoptOrigin and type(position) == "table" and position.point then Windows.place(frame, frame.placeInitial) end
end

local tick = 0
local follow

local function adoptNow(id, frame, group)
  follow()

  if frame.adoptOrigin and containers[id] == frame then
    frame.group = group
    return
  end

  local origin = { points = {}, movable = frame:IsMovable() and true or false }

  for i = 1, frame:GetNumPoints() do
    local point, relativeTo, relativePoint, x, y = frame:GetPoint(i)
    origin.points[i] = { point, relativeTo, relativePoint, x, y }
  end

  origin.dragStart = frame:GetScript("OnDragStart")
  origin.dragStop = frame:GetScript("OnDragStop")
  origin.parent = frame:GetParent()

  local other = containers[id]

  if other and other ~= frame then unlist(other) end

  frame.adoptOrigin = origin
  frame.adoptPending = nil
  frame.id = id
  frame.group = group
  frame.onMoved = moved
  Bricks.drag(frame)

  containers[id] = frame

  for _, candidate in ipairs(list) do
    if candidate == frame then return end
  end

  list[#list + 1] = frame
end

function Windows.adopt(id, frame, group)
  frame.adoptTick = tick

  if frame.adoptOrigin and containers[id] == frame then
    frame.group = group
    return frame
  end

  if locked() then
    frame.adoptPending = true
    later(function()
      adoptNow(id, frame, group)
    end)

    return frame
  end

  adoptNow(id, frame, group)

  return frame
end

local function releaseNow(frame)
  local origin = frame.adoptOrigin

  if not origin then
    frame.adoptPending = nil
    return
  end

  if containers[frame.id] == frame then containers[frame.id] = nil end

  unlist(frame)
  restore(frame, origin.points)
  frame:SetMovable(origin.movable)
  frame:SetScript("OnDragStart", origin.dragStart)
  frame:SetScript("OnDragStop", origin.dragStop)

  if not origin.dragStart and not origin.dragStop then
    frame:RegisterForDrag()
  end

  frame.adoptOrigin, frame.adoptPending, frame.id, frame.group, frame.onMoved = nil, nil, nil, nil, nil
end

function Windows.release(frame)
  if not (frame.adoptOrigin or frame.adoptPending) then return end

  if locked() then
    later(function()
      releaseNow(frame)
    end)

    return
  end

  releaseNow(frame)
end

function Windows.apply(id, frame, group, enabled, initial)
  if enabled then
    Windows.adopt(id, frame, group)
    Windows.place(frame, initial)
  else
    Windows.release(frame)
  end

  return frame
end

function Windows.reset()
  local saved = positions()

  if saved then
    for key in pairs(saved) do saved[key] = nil end
  end

  local frames = {}

  for _, frame in ipairs(list) do
    if not frame.kitAttach then
      frames[#frames + 1] = frame
    end
  end

  for pass = 1, 2 do
    for _, frame in ipairs(frames) do
      if (frame.placeInitial ~= nil) == (pass == 2) then
        Windows.place(frame, frame.placeInitial)
      end
    end
  end
end

function Windows.get(id)
  return containers[id]
end

function Windows.all()
  return list
end

function Windows.hideAll(group)
  for _, frame in ipairs(list) do
    if frame.group == group then frame:Hide() end
  end
end

local followers = {}
local seen = nil
local owed = false

function Windows.onSkin(run)
  if type(run) == "function" then followers[#followers + 1] = run end
end

local function adopted(stale)
  local found, known = {}, {}

  for _, group in ipairs({ list, containers }) do
    for _, frame in pairs(group) do
      if (frame.adoptOrigin or frame.adoptPending) and not known[frame] and (not stale or frame.adoptTick ~= tick) then
        known[frame] = true
        found[#found + 1] = frame
      end
    end
  end

  return found
end

function Windows.releaseAll()
  for _, frame in ipairs(adopted(false)) do
    Windows.release(frame)
  end
end

local function changed(name, before)
  settle()

  for _, frame in ipairs(adopted(true)) do
    Windows.release(frame)
  end

  for _, run in ipairs(followers) do
    local ok, err = pcall(run, name, before)

    if not ok and EbonAPI.Lib and EbonAPI.Lib.report then EbonAPI.Lib.report(err, "EbonAPI") end
  end
end

local function skinFollowed()
  local name = Skins.active()

  if name == seen then return end

  local before = seen

  seen = name

  if before == nil then return end

  if locked() then
    if not owed then
      owed = true
      later(function()
        owed = false
        changed(Skins.active(), before)
      end)
    end

    return
  end

  changed(name, before)
end

follow = function()
  if Windows.following then return end

  Windows.following = true
  seen = Skins.active()

  local resolve = Skins.resolve

  Skins.resolve = function(...)
    tick = tick + 1

    local result = resolve(...)

    skinFollowed()

    return result
  end
end
