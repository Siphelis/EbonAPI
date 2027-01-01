local _, ns = ...

ns.Ground = {}

local Grid, Ground, DIGIT = ns.Grid, ns.Ground, ns.digits

local floor, abs, byte, max, min = math.floor, math.abs, string.byte, math.max, math.min

local TOTAL, FLOOR, BASE = 4096, 262144, 92
local SIDE, TILES, DEEP = 32, 64, 1100
local PATCH, PATCHES, HUES = 4, 8, 24
local STEEP = 14
local KEPT = 24

local soils, map, count = {}, nil, 0

local function reader(text)
  local state, at = 0, 4

  for i = 1, 4 do state = state * BASE + DIGIT[byte(text, i)] end

  local function refill()
    while state < FLOOR do
      at = at + 1
      state = state * BASE + DIGIT[byte(text, at)]
    end
  end

  local function digit()
    local value = state % TILES

    state = (state - value) / TILES
    refill()

    return value
  end

  return function(model)
    local slot, from, i = state % TOTAL, 0, 2

    while from + model[i] <= slot do from, i = from + model[i], i + 2 end

    state = model[i] * (state - slot) / TOTAL + slot - from
    refill()

    if model[i - 1] then return model[i - 1] end

    return nil, digit() * 64 + digit() - DEEP
  end
end

local function decode(text, tx, ty)
  local models, next = Grid.Map().models, reader(text)
  local hues, heights, gaps = {}, {}, {}

  for i = 1, PATCHES * PATCHES do
    local before = hues[i % PATCHES == 1 and i - PATCHES or i - 1] or 1
    local light = (before - 1 - (before - 1) % HUES) / HUES
    local hue = ((before - 1) % HUES + next(models[7])) % HUES

    hues[i] = hue + (light + next(models[8])) % 2 * HUES + 1
  end

  for y = 0, SIDE - 1 do
    for x = 0, SIDE - 1 do
      local i = y * SIDE + x + 1
      local above = y > 0 and heights[i - SIDE]
      local left = x > 0 and heights[i - 1] or above or 0

      above = above or left

      local corner = x > 0 and y > 0 and heights[i - SIDE - 1] or above
      local guess = max(min(left, above), min(max(left, above), left + above - corner))
      local code, _, stack = Grid.At(tx * SIDE + x, ty * SIDE + y)

      if code and not stack then
        local rough = (x > 0 and gaps[i - 1] or 0) + (gaps[i - SIDE] or 0) + (x < SIDE - 1 and gaps[i - SIDE + 1] or 0)
        local rank = rough == 0 and 1 or rough < 2 and 2 or rough < 4 and 3 or rough < 7 and 4 or rough < 13 and 5 or 6
        local gap, height = next(models[rank])

        heights[i] = height or guess + gap
        gaps[i] = abs(heights[i] - guess)
      else
        heights[i], gaps[i] = guess, 0
      end
    end
  end

  return { hues = hues, heights = heights }
end

local function soil(tx, ty)
  if map ~= Grid.Map() or count > KEPT then soils, map, count = {}, Grid.Map(), 0 end

  local key = tx * TILES + ty
  local known = soils[key]

  if known == nil then
    known = map.ground[key] and decode(map.ground[key], tx, ty) or false
    soils[key], count = known, count + 1
  end

  return known
end

local function level(x, y)
  local code, _, stack = Grid.At(x, y)

  if not code or stack then return nil end

  return soil(floor(x / SIDE), floor(y / SIDE)).heights[y % SIDE * SIDE + x % SIDE + 1]
end

function Ground.Height(x, y)
  local own = level(floor(x), floor(y))

  if not own then return nil end

  local left, top = floor(x - 0.5), floor(y - 0.5)
  local east, south = x - 0.5 - left, y - 0.5 - top
  local sum, weight = 0, 0

  for i = 0, 1 do
    for j = 0, 1 do
      local height = level(left + i, top + j)

      if height and abs(height - own) <= STEEP then
        local part = (i == 0 and 1 - east or east) * (j == 0 and 1 - south or south)

        sum, weight = sum + height * part, weight + part
      end
    end
  end

  return sum / weight
end

function Ground.Color(x, y)
  local across, down = x / PATCH - 0.5, y / PATCH - 0.5
  local left, top = floor(across), floor(down)
  local east, south = across - left, down - top
  local red, green, blue, light, weight = 0, 0, 0, 0, 0

  for i = 0, 1 do
    for j = 0, 1 do
      local known = soil(floor((left + i) / PATCHES), floor((top + j) / PATCHES))

      if known then
        local hue = known.hues[(top + j) % PATCHES * PATCHES + (left + i) % PATCHES + 1]
        local color, part = ns.colors[hue], (i == 0 and 1 - east or east) * (j == 0 and 1 - south or south)

        red, green, blue = red + color[1] * part, green + color[2] * part, blue + color[3] * part
        light, weight = light + (hue > HUES and part or 0), weight + part
      end
    end
  end

  return red / weight, green / weight, blue / weight, light / weight
end
