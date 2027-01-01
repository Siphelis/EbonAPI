local _, ns = ...

ns.Search = {}

local Grid, Search = ns.Grid, ns.Search
local At, Extras, Node, Split, Spot = ns.Grid.At, ns.Grid.Extras, ns.Grid.Node, ns.Grid.Split, ns.Grid.Spot

local floor, sqrt, huge = math.floor, math.sqrt, math.huge
local debugprofilestop = debugprofilestop

local BLOCK = 50 / 3
local TILES_KEPT = 120
local CLOCK_EVERY = 16
local SIGHT = 60
local SCALE, SPAN = 16, 65536
local SHARDS = 4096

local job, wide, result

local sharded = {
  __index = function(all, shard)
    local part = {}
    all[shard] = part

    return part
  end,
}

local function push(heap, keys, size, node, key)
  local i = size + 1

  while i > 1 do
    local parent = floor(i / 2)

    if keys[parent] <= key then break end

    heap[i], keys[i] = heap[parent], keys[parent]
    i = parent
  end

  heap[i], keys[i] = node, key

  return size + 1
end

local function pop(heap, keys, size)
  local top, last, key = heap[1], heap[size], keys[size]

  heap[size], keys[size] = nil, nil
  size = size - 1

  if size > 0 then
    local i = 1

    while true do
      local child = i * 2

      if child > size then break end
      if child < size and keys[child + 1] < keys[child] then child = child + 1 end
      if keys[child] >= key then break end

      heap[i], keys[i] = heap[child], keys[child]
      i = child
    end

    heap[i], keys[i] = last, key
  end

  return top, size
end

local function data(node)
  local x, y, rank = Split(node)
  local code, spot, stack = At(x, y)

  if stack then
    code, spot = stack[rank * 3 + 1], stack[rank * 3 + 2]
  end

  local sx, sy = Spot(x, y, spot)

  return x, y, rank, code, sx, sy, stack
end

local function reach(node, sx, sy, pace, cost)
  local shard = node % SHARDS
  local places, costs = job.places[shard], job.cost[shard]
  local place = places[node]

  if place == true then return end

  if not place then
    local _, _, _, code, nx, ny = data(node)

    place = (nx * SCALE * SPAN + ny * SCALE) * 2 + code % 2
    places[node] = place
  end

  local water = place % 2
  local down = (place - water) / 2 % SPAN
  local tx, ty = ((place - water) / 2 - down) / SPAN / SCALE, down / SCALE
  local jump = job.jumps[job.node]
  local total

  jump = jump and jump[node]

  if jump then
    total = cost + jump[3]
  else
    total = cost + sqrt((tx - sx) ^ 2 + (ty - sy) ^ 2) * (pace + (water == 1 and job.swim or job.run)) / 2
  end

  if total < (costs[node] or huge) then
    costs[node], job.from[shard][node] = total, job.node
    job.size = push(job.heap, job.keys, job.size, node, total + sqrt((tx - job.gx) ^ 2 + (ty - job.gy) ^ 2) * job.fastest)
  end
end

local function expand(node)
  local x, y, rank, code, sx, sy, stack = data(node)
  local water, cost = code % 2 == 1, job.cost[node % SHARDS][node]
  local pace = water and job.swim or job.run
  local east, south = floor(code / 4) % 4, floor(code / 16)

  job.node = node

  if east % 2 == 1 then reach(Node(x + 1, y, 0), sx, sy, pace, cost) end
  if south % 2 == 1 then reach(Node(x, y + 1, 0), sx, sy, pace, cost) end

  local westCode, _, westStack = At(x - 1, y)
  local northCode, _, northStack = At(x, y - 1)
  local west, north

  if rank == 0 then
    if westStack then
      for other = 0, westStack.n - 1 do
        if floor(westStack[other * 3 + 1] / 4) % 4 >= 2 then reach(Node(x - 1, y, other), sx, sy, pace, cost) end
      end
    elseif westCode then
      west = floor(westCode / 4) % 4
      if west >= 2 then reach(Node(x - 1, y, 0), sx, sy, pace, cost) end
    end

    if northStack then
      for other = 0, northStack.n - 1 do
        if floor(northStack[other * 3 + 1] / 16) >= 2 then reach(Node(x, y - 1, other), sx, sy, pace, cost) end
      end
    elseif northCode then
      north = floor(northCode / 16)
      if north >= 2 then reach(Node(x, y - 1, 0), sx, sy, pace, cost) end
    end
  end

  local list = Extras(node)

  if list then
    for i = 1, #list do reach(list[i], sx, sy, pace, cost) end
  end

  if stack then return end

  local eastCode, _, eastStack = At(x + 1, y)
  local southCode, _, southStack = At(x, y + 1)

  east = east == 3 and not eastStack and eastCode and (eastCode % 2 == 1) == water
  south = south == 3 and not southStack and southCode and (southCode % 2 == 1) == water
  west = west == 3 and (westCode % 2 == 1) == water
  north = north == 3 and (northCode % 2 == 1) == water

  local corner, stacked, _

  if east and south and floor(eastCode / 16) == 3 and floor(southCode / 4) % 4 == 3 then
    corner, _, stacked = At(x + 1, y + 1)
    if corner and not stacked and (corner % 2 == 1) == water then reach(Node(x + 1, y + 1, 0), sx, sy, pace, cost) end
  end

  if west and north then
    corner, _, stacked = At(x - 1, y - 1)
    if corner and not stacked and (corner % 2 == 1) == water and floor(corner / 4) % 4 == 3 and floor(corner / 16) == 3 then
      reach(Node(x - 1, y - 1, 0), sx, sy, pace, cost)
    end
  end

  if west and south and floor(westCode / 16) == 3 then
    corner, _, stacked = At(x - 1, y + 1)
    if corner and not stacked and (corner % 2 == 1) == water and floor(corner / 4) % 4 == 3 then
      reach(Node(x - 1, y + 1, 0), sx, sy, pace, cost)
    end
  end

  if east and north and floor(northCode / 4) % 4 == 3 then
    corner, _, stacked = At(x + 1, y - 1)
    if corner and not stacked and (corner % 2 == 1) == water and floor(corner / 16) == 3 then
      reach(Node(x + 1, y - 1, 0), sx, sy, pace, cost)
    end
  end
end

function Search.Clear(ax, ay, bx, by)
  local x, y, lastX, lastY = floor(ax), floor(ay), floor(bx), floor(by)
  local dx, dy = bx - ax, by - ay
  local stepX, stepY = dx > 0 and 1 or -1, dy > 0 and 1 or -1
  local nextX = dx ~= 0 and ((dx > 0 and x + 1 or x) - ax) / dx or huge
  local nextY = dy ~= 0 and ((dy > 0 and y + 1 or y) - ay) / dy or huge
  local perX, perY = dx ~= 0 and stepX / dx or huge, dy ~= 0 and stepY / dy or huge
  local code, _, stack = At(x, y)

  if not code or stack then return false end

  local water = code % 2 == 1

  while x ~= lastX or y ~= lastY do
    local across = nextX < nextY
    local toX, toY = across and x + stepX or x, across and y or y + stepY

    if across and nextX > 1 or not across and nextY > 1 then break end

    local nextCode, _, nextStack = At(toX, toY)

    if not nextCode or nextStack or (nextCode % 2 == 1) ~= water then return false end

    local gate = (across and stepX > 0 or not across and stepY > 0) and code or nextCode

    if (across and floor(gate / 4) % 4 or not across and floor(gate / 16)) ~= 3 then return false end
    if nextCode % 4 >= 2 and (toX ~= lastX or toY ~= lastY) then return false end

    if across then nextX = nextX + perX else nextY = nextY + perY end

    x, y, code = toX, toY, nextCode
  end

  return true
end

local function add(i)
  local route = job.route
  local _, _, rank, _, x, y, stack = data(job.nodes[i])

  route.n = route.n + 1
  route[route.n] = { x = x, y = y, height = stack and stack[rank * 3 + 3] }
  job.anchor = i
end

local function trace(node)
  local back = {}

  while node do
    back[#back + 1] = node
    node = job.from[node % SHARDS][node]
  end

  job.nodes, job.route = {}, { n = 0 }

  for i = #back, 1, -1 do job.nodes[#job.nodes + 1] = back[i] end

  add(1)
end

local function straighten()
  local nodes, jumps, route = job.nodes, job.jumps, job.route
  local from, far = route[route.n], job.anchor + 1

  if far > #nodes then return true end

  from.jump = jumps[nodes[job.anchor]] and jumps[nodes[job.anchor]][nodes[far]]

  if not from.jump then
    for i = far + 1, math.min(#nodes, far + SIGHT) do
      local before = jumps[nodes[i - 1]]
      local _, _, _, _, x, y = data(nodes[i])

      if before and before[nodes[i]] or not Search.Clear(from.x, from.y, x, y) then break end

      far = i
    end
  end

  add(far)

  return false
end

local function open(from, run, swim)
  if Grid.Loaded() > TILES_KEPT then Grid.Clear() end

  local fresh = {
    gx = 0, gy = 0, run = BLOCK / run, swim = BLOCK / swim, fastest = 0, heap = {}, keys = {}, jumps = Grid.Jumps(),
    cost = setmetatable({}, sharded), from = setmetatable({}, sharded), places = setmetatable({}, sharded),
  }

  fresh.cost[from % SHARDS][from] = 0
  fresh.size = push(fresh.heap, fresh.keys, 0, from, 0)

  return fresh
end

function Search.Start(from, to, run, swim)
  job, result = open(from, run, swim), nil
  job.goal, job.fastest = to, BLOCK / math.max(run, swim)
  job.gx, job.gy = select(5, data(to))
end

function Search.Spread(from, goals, run, swim, done)
  wide = open(from, run, swim)
  wide.goals, wide.done, wide.found = goals, done, {}
end

function Search.Stop()
  job = nil
end

function Search.Forget()
  wide = nil
end

function Search.Running()
  return job ~= nil
end

function Search.Result()
  return result
end

local function advance()
  local node

  repeat
    if job.size == 0 then
      if job.goals then job.over = true else job = nil end
      return true
    end

    node, job.size = pop(job.heap, job.keys, job.size)
  until job.places[node % SHARDS][node] ~= true

  if node == job.goal then
    trace(node)
    return true
  end

  if job.goals and job.goals[node] then
    job.found[node], job.goals[node] = job.cost[node % SHARDS][node], nil
    job.over = next(job.goals) == nil

    if job.over then return true end
  end

  expand(node)
  job.places[node % SHARDS][node] = true

  return false
end

local function roam()
  local kept = wide

  job, wide = wide, nil

  for _ = 1, CLOCK_EVERY do
    if advance() then break end
  end

  job, wide = nil, kept

  if kept.over then
    wide = nil
    kept.done(kept.found)
  end
end

function Search.Work(budget)
  local limit = debugprofilestop() + budget

  while job or wide do
    if not job then
      roam()
    elseif job.nodes then
      if straighten() then
        job, result = nil, job.route
      end
    else
      for _ = 1, CLOCK_EVERY do
        if advance() then break end
      end
    end

    if debugprofilestop() >= limit then break end
  end

  return not job and not wide
end
