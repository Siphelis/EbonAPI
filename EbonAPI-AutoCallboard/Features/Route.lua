local Core = AutoCallboardCore
local RT = AutoCallboardRuntime

local ClientData = EbonAPI.ClientData
local STATE = Core.STATE

local ipairs, tonumber, sqrt, concat = ipairs, tonumber, math.sqrt, table.concat

local FAR = 1e6
local GAIN = 0.01
local GROUND_FROM, GROUND_TO = 4, 20
local TOURS_KEPT = 40

local centres, frozen, tours, flown, asked = {}, {}, {}, {}, {}
local toursKept = 0

function RT.ForgetTours()
  tours, flown, toursKept = {}, {}, 0
end

function RT.PlacePoint(place)
  if centres[place] == nil then
    local door = place < 0 and RT.DoorOf(-place) or { x = 0.5, y = 0.5, area = place }
    local point = RT.WorldPointFor(nil, door.x, door.y, door.area + 1)

    if point then point.area = door.area end

    centres[place] = point or false
  end

  return centres[place] or nil
end

function RT.CardPoint(card)
  if not card.place then return nil end

  return card.lfg and RT.PlacePoint(card.place) or RT.ContractWorldPoint(card.quest)
end

function RT.StonePoint(card)
  local stone = RT.BoardStone(card)

  for _, node in ipairs(stone and RT.GetTravelCheckpoints() or {}) do
    if node.id == stone.id then return RT.WorldPointFor(nil, node.x, node.y, node.mapId) end
  end
end

function RT.PlayerPlace()
  local lfg = ClientData.DungeonHere()

  return lfg and -lfg or RT.PlayerArea()
end

local function apart(a, b)
  if not a or not b then return FAR * 10 end

  return (a.map == b.map and 0 or FAR) + sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
end

RT.Apart = apart

local function arrange(groups, places, wanted)
  local rank, order, rest = {}, {}, {}

  for i, place in ipairs(wanted) do rank[place] = i end

  for _, place in ipairs(places) do
    local region = rank[groups[place].area]

    rank[place] = rank[place] or region and region + 0.5

    local list = rank[place] and order or rest
    list[#list + 1] = place
  end

  table.sort(order, function(a, b) return rank[a] < rank[b] or rank[a] == rank[b] and a < b end)

  local from = #order == 0 and RT.PlayerWorldPoint() or RT.PlacePoint(order[#order] or 0)
  local here = #order == 0 and RT.PlayerPlace()

  while #rest > 0 do
    local best, near

    for i, place in ipairs(rest) do
      local far = place == here and -1 or apart(from, RT.PlacePoint(place))

      if not best or far < near then best, near = i, far end
    end

    order[#order + 1] = table.remove(rest, best)
    from, here = RT.PlacePoint(order[#order]), nil
  end

  return order
end

function RT.Steps(list)
  local groups, places, steps = {}, {}, {}

  for _, card in ipairs(list) do
    if card.place then
      local step = groups[card.place]

      if not step then
        step = { place = card.place, area = card.area, lfg = card.lfg, cards = {} }
        groups[card.place], places[#places + 1] = step, card.place
      end

      step.cards[#step.cards + 1] = card
    end
  end

  table.sort(places)

  local wanted = RT.Plan().order
  local signature = concat(places, ",") .. "|" .. concat(wanted, ",")

  if not RT.IsStarted() then frozen = {} end

  frozen[signature] = frozen[signature] or arrange(groups, places, wanted)

  for i, place in ipairs(frozen[signature]) do steps[i] = groups[place] end

  return steps
end

function RT.RegionsOf(route)
  local areas, order, seen = {}, {}, {}

  for _, checkpoint in ipairs(RT.GetTravelCheckpoints() or {}) do
    areas[tonumber(checkpoint.id)] = (tonumber(checkpoint.mapId) or 0) - 1
  end

  for _, step in ipairs(route.steps) do
    local area = areas[Core.resolveCheckpointId(step.checkpoint)]

    if area and area > 0 and not seen[area] then order[#order + 1], seen[area] = area, true end
  end

  return order
end

local function shorten(order, d)
  local n, better = #order, true

  while better do
    better = false

    for i = 1, n - 1 do
      for j = i + 1, n do
        local a, b, c, e = order[i], order[i + 1], order[j], order[j % n + 1]

        if a ~= e and d[a][c] + d[b][e] < d[a][b] + d[c][e] - GAIN then
          local low, high = i + 1, j

          while low < high do
            order[low], order[high] = order[high], order[low]
            low, high = low + 1, high - 1
          end

          better = true
        end
      end
    end

    for i = 1, n > 3 and n or 0 do
      local point = table.remove(order, i)
      local before, after = order[(i - 2) % (n - 1) + 1], order[(i - 1) % (n - 1) + 1]
      local best, at = d[before][point] + d[point][after] - d[before][after] - GAIN, i

      for j = 1, n - 1 do
        local u, v = order[j], order[j % (n - 1) + 1]
        local added = d[u][point] + d[point][v] - d[u][v]

        if added < best then best, at, better = added, j + 1, true end
      end

      table.insert(order, at, point)
    end
  end

  return order
end

local function chain(d)
  local order, rest = { 1 }, {}

  for i = 2, #d do rest[#rest + 1] = i end

  while #rest > 0 do
    local from, best = order[#order], 1

    for i = 2, #rest do
      if d[from][rest[i]] < d[from][rest[best]] then best = i end
    end

    order[#order + 1] = table.remove(rest, best)
  end

  return order
end

local function settle(tour, ways)
  local n, even = #tour.stops, {}

  for i = 1, n do
    even[i] = {}

    for j = 1, n do even[i][j] = (ways[i][j] + ways[j][i]) / 2 end
  end

  tour.ways, tour.order = ways, shorten(chain(even), even)
end

local function straight(stops)
  local ways = {}

  for i, from in ipairs(stops) do
    ways[i] = {}

    for j, to in ipairs(stops) do ways[i][j] = apart(from.point, to.point) end
  end

  return ways
end

local function enter(tour, here)
  local order, n, d = tour.order, #tour.order, tour.ways
  local best, cost, path

  for way = -1, 1, 2 do
    local whole = 0

    for i = 1, n do whole = whole + d[order[i]][order[(i - 1 + way) % n + 1]] end

    for i = 1, n do
      local first = order[i]
      local total = apart(here, tour.stops[first].point) + whole - d[order[(i - 1 - way) % n + 1]][first]

      if not best or total < cost - GAIN then best, cost, path = i, total, way end
    end
  end

  tour.cards = {}

  for i = 1, n do tour.cards[i] = tour.stops[order[(best - 1 + (i - 1) * path) % n + 1]].card end
end

local function refine(tour, here)
  if tour.asked or not RT.GroundDistances or not here or flown[here.map] or tour.stops[1].point.map ~= here.map
    or #tour.stops < GROUND_FROM or #tour.stops > GROUND_TO then return end

  local points = {}

  for i, stop in ipairs(tour.stops) do points[i] = stop.point end

  tour.asked = RT.GroundDistances(here.continent, points, function(ways)
    settle(tour, ways)
    tour.entered = false
    RT.RefreshBoardGraft()
  end)
end

function RT.Tour(list, place)
  local stops, keys = {}, {}

  for _, card in ipairs(list) do
    local point = not RT.IsRendered(card) and RT.CardPoint(card)

    if point then stops[#stops + 1] = { card = card, point = point } end
  end

  if #stops == 0 then return stops end

  table.sort(stops, function(a, b) return a.card.key < b.card.key end)

  for i, stop in ipairs(stops) do keys[i] = stop.card.key end

  local here, signature = RT.PlayerWorldPoint(), concat(keys, ",")

  if here and not flown[here.map] and IsFlying() then
    RT.ForgetTours()
    flown[here.map] = true
  end

  local tour = tours[signature]

  if not tour then
    if toursKept >= TOURS_KEPT then tours, toursKept = {}, 0 end

    tour = { stops = stops }
    settle(tour, straight(stops))
    tours[signature], toursKept = tour, toursKept + 1
  end

  refine(tour, here)

  local there = RT.PlayerPlace() == place

  if not (there and tour.entered) then enter(tour, here) end

  tour.entered = there

  return tour.cards
end

function RT.Path(list)
  local path = {}

  for _, step in ipairs(RT.Steps(list)) do
    for _, card in ipairs(step.lfg and step.cards or RT.Tour(step.cards, step.place)) do path[#path + 1] = card end
  end

  return path
end

local function pick(list, here, outdoors)
  local place = RT.PlayerPlace()
  local best, bestPoint, rank

  for _, card in ipairs(RT.Path(list)) do
    local point = card.state == STATE.ACCEPTED and not (outdoors and card.lfg) and RT.CardPoint(card)

    if point then
      local order = card.place == place and 0 or point.map == here.map and 1 or 2

      if not best or order < rank then best, bestPoint, rank = card.quest, point, order end
    end
  end

  return best, bestPoint, best and rank < 2
end

local function upcoming(board, outdoors)
  local here = RT.PlayerWorldPoint()

  if not here then return nil end

  local contract, point, same = pick(RT.Content(), here, outdoors)

  if contract then return contract, point, same end

  return pick(RT.PostedCards(), here, outdoors)
end

function RT.NextContractTarget(outdoors)
  local board, now, key = RT.GetBoard(), GetTime(), outdoors and "outdoors" or "all"

  if not board or #board.accepted == 0 then return nil end

  if not asked[key] or asked[key].at ~= now or asked[key].board ~= board then
    asked[key] = { at = now, board = board, upcoming(board, outdoors) }
  end

  return unpack(asked[key], 1, 3)
end
