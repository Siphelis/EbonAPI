local _, ns = ...

local RT = AutoCallboardRuntime
local Grid, Search, Pace, Flow = ns.Grid, ns.Search, ns.Pace, ns.Flow

local sqrt, abs, max, huge = math.sqrt, math.abs, math.max, math.huge

local BLOCK = 50 / 3
local BUDGET = 3
local START_REACH, TARGET_REACH = 3, 6
local MOVED = 2 / BLOCK
local ASTRAY = 40 / BLOCK
local LANDED = 50 / BLOCK
local LEVEL = 8
local RETRY = 2
local DRIFT = 1.1
local AHEAD = 40 / BLOCK

local NEIGHBOURS = 5

local trip, survey = {}, nil
local worker = CreateFrame("Frame")

worker:Hide()
worker:SetScript("OnUpdate", function(self)
  if Search.Work(BUDGET) then self:Hide() end
end)

local function distance(ax, ay, bx, by)
  return sqrt((ax - bx) ^ 2 + (ay - by) ^ 2)
end

local function aside(px, py, a, b)
  local dx, dy = b.x - a.x, b.y - a.y
  local length = dx * dx + dy * dy
  local t = length > 0 and ((px - a.x) * dx + (py - a.y) * dy) / length or 0

  t = t < 0 and 0 or t > 1 and 1 or t

  return distance(px, py, a.x + dx * t, a.y + dy * t), t
end

local function plan(px, py, height, now)
  local from = Grid.Nearest(px, py, height, nil, START_REACH)
  local to = from and Grid.Nearest(trip.gx, trip.gy, nil, Grid.Piece(from), TARGET_REACH)

  trip.planned, trip.planX, trip.planY = now, px, py

  if not to then
    Search.Stop()
    trip.route, trip.aimX = nil, nil
    return
  end

  trip.run, trip.swim = Pace.Get()
  trip.pending = true
  Search.Start(from, to, trip.run, trip.swim)
  worker:Show()
end

local function collect()
  local route = Search.Result()

  trip.pending, trip.route, trip.step, trip.px, trip.aimX = nil, route, 1, nil, nil

  if route then
    route.n = route.n + 1
    route[route.n] = { x = trip.gx, y = trip.gy }
    route[0] = { x = trip.planX, y = trip.planY }
  end
end

local function changedPace()
  local run, swim = Pace.Get()
  local change = run / swim * trip.swim / trip.run

  return max(change, 1 / change) > DRIFT
end

local function stops(route, i)
  local before, here, after = route[i - 1], route[i], route[i + 1]

  return not after or here.jump
    or i > 1 and here.height and (here.x - before.x) * (after.x - here.x) + (here.y - before.y) * (after.y - here.y) < 0
end

local function locate(route, px, py, height)
  local step, best, near, along = trip.step, huge, 0, 0
  local left = AHEAD

  for i = step, route.n do
    local before, here = route[i - 1], route[i]
    local off, part = aside(px, py, before, here)
    local rise = (height and before.height and (height - before.height) * (1 - part) or 0)
      + (height and here.height and (height - here.height) * part or 0)
    local apart = off * off + (rise / BLOCK) ^ 2

    if apart <= best then trip.step, best, near, along = i, apart, off, part end

    left = left - distance(before.x, before.y, here.x, here.y) * (i == step and 1 - part or 1)

    if left <= 0 or here.jump then break end
  end

  return near, along
end

local function advance(route, px, py, height)
  local jump, after = route[trip.step].jump, route[trip.step + 1]

  if jump and height and distance(px, py, after.x, after.y) <= LANDED and abs(height - jump[5]) <= LEVEL then
    trip.step = trip.step + (after.jump and 1 or 2)
  end

  local near, along = locate(route, px, py, height)

  while trip.step < route.n and not route[trip.step].jump and Search.Clear(px, py, route[trip.step + 1].x, route[trip.step + 1].y) do
    route[trip.step] = { x = px, y = py }
    trip.step, near, along = trip.step + 1, 0, 0
  end

  return near, along
end

local function aim(route, px, py, along)
  local i, left, far = trip.step, AHEAD, 0
  local before, here = route[i - 1], route[i]
  local x, y = before.x + (here.x - before.x) * along, before.y + (here.y - before.y) * along

  trip.aimX, trip.aimY = here.x, here.y

  if distance(x, y, here.x, here.y) > AHEAD and Search.Clear(px, py, here.x, here.y) then return end

  repeat
    here = route[i]

    local length = distance(x, y, here.x, here.y)
    local part = length > left and left / length or 1

    x, y, left = x + (here.x - x) * part, y + (here.y - y) * part, left - length

    local away = distance(px, py, x, y)

    if away >= far then trip.aimX, trip.aimY, far = x, y, away end

    i = i + 1
  until left <= 0 or stops(route, i - 1)
end

local function measure()
  local study, i = survey, survey.at + 1
  local n, run, swim = #study.points, Pace.Get()

  if i > n then
    survey = nil

    for a = 1, n do
      for b = 1, n do study.ways[a][b] = study.ways[a][b] or a == b and 0 or study.far[a][b] * study.worst end
    end

    study.done(study.ways)
    return
  end

  study.at = i

  local point, near, goals, owner = study.points[i], {}, {}, {}
  local from = Grid.Nearest(point.gx, point.gy, nil, nil, TARGET_REACH)

  for j = 1, n do near[j] = j end

  table.sort(near, function(a, b) return study.far[i][a] < study.far[i][b] end)

  for k = 2, from and math.min(n, NEIGHBOURS + 1) or 1 do
    local goal = study.points[near[k]]
    local node = Grid.Nearest(goal.gx, goal.gy, nil, Grid.Piece(from), TARGET_REACH)

    if node then
      goals[node], owner[node] = true, owner[node] or {}
      owner[node][#owner[node] + 1] = near[k]
    end
  end

  if not next(goals) then return measure() end

  Search.Spread(from, goals, run, swim, function(found)
    for node, cost in pairs(found) do
      for _, j in ipairs(owner[node]) do
        study.ways[i][j] = cost * run
        study.worst = max(study.worst, study.far[i][j] > 0 and cost * run / study.far[i][j] or 1)
      end
    end

    measure()
  end)
end

function RT.GroundDistances(continent, points, done)
  if survey or not continent or not Grid.Open(continent) then return false end

  survey = { at = 0, map = continent, points = {}, far = {}, ways = {}, worst = 1, done = done }

  for i, point in ipairs(points) do
    local gx, gy = Grid.FromWorld(point.x, point.y)

    survey.points[i], survey.far[i], survey.ways[i] = { gx = gx, gy = gy }, {}, {}

    for j, other in ipairs(points) do survey.far[i][j] = distance(point.x, point.y, other.x, other.y) end
  end

  measure()
  worker:Show()

  return true
end

function RT.GroundWaypoint(here, there)
  if survey and here.continent ~= survey.map then
    survey = nil
    Search.Forget()
  end

  if not here.continent or not Grid.Open(here.continent) then return nil end

  local px, py = Grid.FromWorld(here.x, here.y)
  local gx, gy = Grid.FromWorld(there.x, there.y)
  local now = GetTime()

  if trip.map ~= here.continent or trip.gx ~= gx or trip.gy ~= gy then
    trip = { map = here.continent, gx = gx, gy = gy }
    plan(px, py, here.z, now)
  end

  if trip.pending and not Search.Running() then collect() end

  if not trip.px or distance(px, py, trip.px, trip.py) >= MOVED or here.z ~= trip.z then
    trip.px, trip.py, trip.z = px, py, here.z

    local ready = not trip.pending and now - trip.planned > RETRY

    if trip.route then
      local near, along = advance(trip.route, px, py, here.z)
      local corner = trip.route[trip.step]

      aim(trip.route, px, py, along)

      if ready and (changedPace() or near > ASTRAY and not Search.Clear(px, py, corner.x, corner.y)) then plan(px, py, here.z, now) end
    elseif ready and distance(px, py, trip.planX, trip.planY) > ASTRAY then
      plan(px, py, here.z, now)
    end
  end

  if not trip.aimX then return nil end

  local settings = RT.state.groundPath

  if settings.on and not UnitOnTaxi("player") then Flow.Follow(trip.route, trip.step, px, py, here.z, settings) end

  return Grid.ToWorld(trip.aimX, trip.aimY)
end
