local _, ns = ...

ns.maps, ns.digits = {}, {}
ns.Grid = {}

local Grid = ns.Grid

local floor, sqrt, byte = math.floor, math.sqrt, string.byte

local WORLD, BLOCK = 51200 / 3, 50 / 3
local SIDE, TILES, COLUMN, RANKS = 32, 64, 2048, 64
local FULL, DEEP = 27.5, 1100
local EMPTY, MANY, STOP = 64, 65, 66
local LENGTHS = { 4, 5, 6, 7, 8, 9, 10, 11, 12, 14, 16, 18, 20, 24, 28, 32, 40, 48, 64, 80, 96, 128, 256, 512, 1024 }

local DIGIT = ns.digits
local count = 0

for i = 33, 126 do
  if i ~= 34 and i ~= 92 then
    DIGIT[i] = count
    count = count + 1
  end
end

local map, tiles, extras, pieces, loaded

local function unpackText(text)
  local out, n, i, size = {}, 0, 1, #text

  while i <= size do
    local value = DIGIT[byte(text, i)]

    if value > STOP then
      local back = DIGIT[byte(text, i + 1)] * 92 + DIGIT[byte(text, i + 2)]

      for _ = 1, LENGTHS[value - STOP] do
        n = n + 1
        out[n] = out[n - back]
      end

      i = i + 3
    else
      n = n + 1
      out[n] = value
      i = i + 1
    end
  end

  return out, n
end

local function join(from, to)
  local list = extras[from]

  if list then
    list[#list + 1] = to
  else
    extras[from] = { to }
  end
end

local function decode(text, tx, ty)
  local data, size = unpackText(text)
  local codes, spots, stacks = {}, {}, {}
  local at = 1

  for block = 0, SIDE * SIDE - 1 do
    local value = data[at]
    at = at + 1

    if value == EMPTY then
      codes[block + 1] = false
    elseif value == MANY then
      local stack = { n = data[at] }
      at = at + 1

      for rank = 1, stack.n do
        local code, spot = data[at], FULL
        at = at + 1

        if code % 4 >= 2 then
          spot = data[at]
          at = at + 1
        end

        stack[rank * 3 - 2], stack[rank * 3 - 1], stack[rank * 3] = code, spot, data[at] * 64 + data[at + 1] - DEEP
        at = at + 2
      end

      codes[block + 1], spots[block + 1], stacks[block + 1] = stack[1], stack[2], stack
    else
      codes[block + 1] = value

      if value % 4 >= 2 then
        spots[block + 1] = data[at]
        at = at + 1
      end
    end
  end

  local function node(block, rank)
    return ((tx * SIDE + block % SIDE) * COLUMN + ty * SIDE + floor(block / SIDE)) * RANKS + rank
  end

  at = at + 1

  while data[at] ~= STOP do
    local block, state = data[at] * 64 + data[at + 1], data[at + 4]
    local from, way = node(block, data[at + 2]), floor(state / 4)
    local to = node(block, data[at + 3]) + (way == 0 and COLUMN * RANKS or way == 1 and RANKS or 0)

    if state % 2 == 1 then join(from, to) end
    if state % 4 >= 2 then join(to, from) end

    at = at + 5
  end

  at = at + 1

  while at <= size do
    local block, rank, piece = data[at] * 64 + data[at + 1], data[at + 3], data[at + 4]

    for step = 0, data[at + 2] do
      pieces[node(block + step, rank)] = piece
    end

    at = at + 5
  end

  return { codes = codes, spots = spots, stacks = stacks }
end

function Grid.Open(number)
  if map == number then return true end
  if not ns.maps[number] then return false end

  map = number
  Grid.Clear()

  return true
end

function Grid.Map()
  return ns.maps[map]
end

function Grid.Clear()
  tiles, extras, pieces, loaded = {}, {}, {}, 0

  for _, jump in ipairs(Grid.Map().jumps) do
    join(jump[1], jump[2])
  end
end

function Grid.Loaded()
  return loaded
end

function Grid.Jumps()
  local all = {}

  for _, jump in ipairs(Grid.Map().jumps) do
    all[jump[1]] = all[jump[1]] or {}
    all[jump[1]][jump[2]] = jump
  end

  return all
end

function Grid.At(x, y)
  local tx, ty = floor(x / SIDE), floor(y / SIDE)

  if tx < 0 or ty < 0 or tx >= TILES or ty >= TILES then return nil end

  local key = tx * TILES + ty
  local tile = tiles[key]

  if tile == nil then
    local text = Grid.Map().tiles[key]

    tile = text and decode(text, tx, ty) or false
    tiles[key] = tile
    loaded = loaded + 1
  end

  if not tile then return nil end

  local index = (y % SIDE) * SIDE + x % SIDE + 1

  return tile.codes[index], tile.spots[index] or FULL, tile.stacks[index]
end

function Grid.Extras(node)
  return extras[node]
end

function Grid.Piece(node)
  return pieces[node] or 0
end

function Grid.Node(x, y, rank)
  return (x * COLUMN + y) * RANKS + rank
end

function Grid.Split(node)
  local rank = node % RANKS
  local cell = (node - rank) / RANKS
  local y = cell % COLUMN

  return (cell - y) / COLUMN, y, rank
end

function Grid.Spot(x, y, spot)
  if spot == FULL then return x + 0.5, y + 0.5 end

  local down = spot % 8

  return x + ((spot - down) / 8 + 0.5) / 8, y + (down + 0.5) / 8
end

function Grid.FromWorld(west, north)
  return (WORLD - west) / BLOCK, (WORLD - north) / BLOCK
end

function Grid.ToWorld(x, y)
  return WORLD - x * BLOCK, WORLD - y * BLOCK
end

function Grid.Nearest(px, py, height, piece, reach)
  local bx, by = floor(px), floor(py)
  local best, bestScore

  for ring = 0, reach do
    if best and bestScore <= ring - 1 then break end

    for x = bx - ring, bx + ring do
      local edge = x == bx - ring or x == bx + ring

      for y = by - ring, by + ring, (edge or ring == 0) and 1 or ring * 2 do
        local code, spot, stack = Grid.At(x, y)

        for rank = 0, code and (stack and stack.n or 1) - 1 or -1 do
          local node = Grid.Node(x, y, rank)

          if not piece or Grid.Piece(node) == piece then
            local sx, sy = Grid.Spot(x, y, stack and stack[rank * 3 + 2] or spot)
            local score = ring == 0 and 0 or sqrt((sx - px) ^ 2 + (sy - py) ^ 2)

            if stack and height then
              score = score + math.abs(stack[rank * 3 + 3] - height) / 8
            end

            score = score + rank * 0.01

            if not best or score < bestScore then
              best, bestScore = node, score
            end
          end
        end
      end
    end
  end

  return best
end
