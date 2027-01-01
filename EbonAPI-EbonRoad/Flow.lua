local _, ns = ...

ns.Flow = {}

local Flow, Grid, Ground = ns.Flow, ns.Grid, ns.Ground
local Ebonhold = EbonAPI.Ebonhold

local floor, ceil, sqrt, abs, sin, cos = math.floor, math.ceil, math.sqrt, math.abs, math.sin, math.cos
local max, min, random, pi, huge = math.max, math.min, math.random, math.pi, math.huge
local GetTime, IsFalling, IsMounted = GetTime, IsFalling, IsMounted

local MEDIA = [[Interface\AddOns\EbonAPI-EbonRoad\Media\]]
local CELL = 50 / 3

local REACH, NEAR, ENTER, LEAVE = 65, 3, 4, 0.34
local SPACING, BEHIND, SPARE = 1.5, 6, 25
local LIFT = 0.3
local MERGE, FADE, SILENCE = 0.45, 0.4, 0.3
local JOIN, SETTLE, LOST = 12, 0.3, 60
local BACK, AHEAD = 3, 5
local BODY, MOUNTED, SHADE, SOFT = 2.2, 1.5, 0.5, 1.2
local CLOSE, CLEAR, FAINT = 3, 9, 0.02
local BEND, SPREAD, OCTAVES, SLOTS = 7.5, 0.115, 3, 128
local THIN = { 1.7, 1.25, 1 }

local PURE, DARK, VIVID, WHITE = { 0, 0 }, { -0.38, -0.38 }, { 0.36, 0.12 }, { 0.62, 0.36 }
local TINTS = { PURE, DARK, VIVID, WHITE }

local strand, wisp, spark = {}, {}, {}

local LAYERS = {
  { draw = strand, from = 1, level = "BACKGROUND", file = "Halo", kinds = 1, step = 1.4, speed = 0.5, width = 4.4, length = 4.2, alpha = 0.17, tint = PURE, drift = 0 },
  { draw = strand, from = 1, level = "BORDER", file = "Fiber", kinds = 3, step = 1, speed = 1.2, width = 2.5, length = 4.4, alpha = 0.5, tint = PURE, drift = 0.5 },
  { draw = strand, from = 2, level = "BORDER", file = "Fiber", kinds = 3, step = 1.3, speed = 1.45, width = 2.5, length = 4.4, alpha = 0.5, tint = DARK, drift = 0.8 },
  { draw = wisp, from = 2, level = "BORDER", file = "Wisp", kinds = 3, step = 1, speed = 0.25, alpha = 0.85 },
  { draw = strand, from = 1, level = "ARTWORK", file = "Fiber", kinds = 3, step = 0.9, speed = 2.1, width = 1.5, length = 3.8, alpha = 0.75, tint = VIVID, drift = 0.42 },
  { draw = strand, from = 3, level = "ARTWORK", file = "Fiber", kinds = 3, step = 1.1, speed = 2.6, width = 1.1, length = 3.4, alpha = 0.6, tint = WHITE, drift = 0.4 },
  { draw = strand, from = 3, level = "ARTWORK", file = "Fiber", kinds = 3, step = 1.2, speed = 2.3, width = 1.7, length = 4, alpha = 0.36, tint = PURE, drift = 0.4, glow = true },
  { draw = wisp, from = 2, level = "OVERLAY", file = "Wisp", kinds = 3, step = 2, speed = 0.25, alpha = 0.85 },
  { draw = spark, from = 2, level = "OVERLAY", file = "Spark", kinds = 1, step = 0.6, speed = 0, alpha = 1 },
  { draw = spark, from = 3, level = "OVERLAY", file = "Spark", kinds = 1, step = 0.8, speed = 0.2, alpha = 1 },
}

local frame = CreateFrame("Frame", nil, UIParent)
local path = { n = 0 }
local norths, wests, heights, lights = {}, {}, {}, {}
local northGaps, westGaps, heightGaps = {}, {}, {}
local xs, ys, sizes, alphas = {}, {}, {}, {}
local shown, spare = {}, {}
local first, last, finish = 1, 0, 0
local here, heard, glow, clock, frames, lens = 0, 0, 0, 0, 0, 1
local look, settled, width, high

local function clamp(value)
  return value < 0 and 0 or value > 1 and 1 or value
end

local function smooth(list, n)
  for _ = 1, 2 do
    local before, own = list[1], list[2]

    for i = 2, n - 1 do
      local after = list[i + 1]

      list[i] = (before + 2 * own + after) / 4
      before, own = own, after
    end
  end
end

local function heightOf(point, other)
  return point.height or Ground.Height(point.x, point.y) or other or 0
end

local function trace(route, step, fallback)
  local before, corner = route[step - 1], route[step]
  local dx, dy = corner.x - before.x, corner.y - before.y
  local size = dx * dx + dy * dy
  local part = size > 0 and clamp(((path.x - before.x) * dx + (path.y - before.y) * dy) / size) or 0
  local reached = sqrt(size) * CELL * part
  local along = max(0, reached - BEHIND)
  local at = floor((reached - along) / SPACING) + 1
  local wanted = REACH + SPARE + 2 * BEHIND
  local xList, yList, n, i, done, height = {}, {}, 0, step, 0, fallback

  if before.jump then return xList, yList, n, at, false end

  while true do
    local a, b = route[i - 1], route[i]
    local length = sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2) * CELL
    local from = heightOf(a, height)
    local to = heightOf(b, from)
    local stacked = a.height or b.height

    while along <= length and done <= wanted do
      local t = length > 0 and along / length or 0
      local x, y = a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t

      n = n + 1
      xList[n], yList[n] = x, y
      height = not stacked and Ground.Height(x, y) or from + (to - from) * t
      heights[n] = height
      along, done = along + SPACING, done + SPACING
    end

    along = along - length

    if done > wanted then return xList, yList, n, at, true end
    if b.jump or i >= route.n then return xList, yList, n, at, false end

    i = i + 1
  end
end

local function spot(i, fade)
  return norths[i] + (northGaps[i] or 0) * fade, wests[i] + (westGaps[i] or 0) * fade, heights[i] + (heightGaps[i] or 0) * fade
end

local function nearest(from, to, north, west, fade)
  local best, at, part = huge, from, 0
  local an, aw = spot(from, fade)

  for i = from, to - 1 do
    local bn, bw = spot(i + 1, fade)
    local dn, dw = bn - an, bw - aw
    local size = dn * dn + dw * dw
    local t = size > 0 and clamp(((north - an) * dn + (west - aw) * dw) / size) or 0
    local off = (an + dn * t - north) ^ 2 + (aw + dw * t - west) ^ 2

    if off < best then best, at, part = off, i, t end

    an, aw = bn, bw
  end

  return at, part
end

local function around(at, n, north, west, fade)
  return nearest(min(max(1, at - BACK), n - 1), min(n, at + AHEAD), north, west, fade)
end

local function merging(now)
  return clamp(1 - (now - path.laid) / MERGE)
end

local function dye(i, red, green, blue, light)
  lights[i] = light

  for _, tint in ipairs(TINTS) do
    local mix = tint[1] + (tint[2] - tint[1]) * light
    local keep, add = 1 - abs(mix), max(0, mix)

    tint.red[i], tint.green[i], tint.blue[i] = red * keep + add, green * keep + add, blue * keep + add
  end
end

local function lay(route, step, now)
  local old = {}

  if path.n > 1 and glow > look.opacity / 2 then
    local fade = merging(now)

    for i = 1, path.n do old[i] = { spot(i, fade) } end
  end

  local xList, yList, n, at, open = trace(route, step, path.z)

  if n < 2 then
    path.n, path.route, path.step, path.open = 0, route, step, false
    return
  end

  smooth(xList, n)
  smooth(yList, n)
  smooth(heights, n)

  for i = 1, n do
    wests[i], norths[i] = Grid.ToWorld(xList[i], yList[i])
    dye(i, Ground.Color(xList[i], yList[i]))
    northGaps[i], westGaps[i], heightGaps[i] = 0, 0, 0
  end

  local west, north = Grid.ToWorld(path.x, path.y)
  local part

  at, part = around(at, n, north, west, 0)

  local base = here - (at - 1 + part) * SPACING

  for i = 1, #old > 0 and n or 0 do
    local place = (base + (i - 1) * SPACING - path.base) / SPACING + 1
    local low = floor(place)
    local a, b = old[low], old[low + 1]

    if a and b then
      local t = place - low

      northGaps[i] = a[1] + (b[1] - a[1]) * t - norths[i]
      westGaps[i] = a[2] + (b[2] - a[2]) * t - wests[i]
      heightGaps[i] = a[3] + (b[3] - a[3]) * t - heights[i]
    end
  end

  path.n, path.base, path.at, path.laid, path.open, path.route, path.step = n, base, at, now, open, route, step
end

local function project(north, west, height)
  local nx, ny, depth, range = Ebonhold.ToScreen(north, west, height)

  if not nx or depth <= CLOSE then return nil end

  local aside = nx * nx + (ny * high / width) ^ 2

  if aside > 0.02 then lens = sqrt(max(0.01, (range / depth) ^ 2 - 1) / aside) end

  return (nx + 1) * 0.5 * width, (ny + 1) * 0.5 * high, width / (2 * lens * depth), depth
end

local function follow(now, elapsed)
  local north, west, height = Ebonhold.PlayerSpot()

  if not north then return false end

  local fade = merging(now)
  local at, part = around(path.at, path.n, north, west, fade)
  local an, aw, ah = spot(at, fade)
  local bn, bw, bh = spot(at + 1, fade)
  local dn, dw = north - an - (bn - an) * part, west - aw - (bw - aw) * part
  local dh = height and height - ah - (bh - ah) * part or 0
  local off = sqrt(dn * dn + dw * dw)

  if off > LOST then return false end

  if not settled then
    settled = dh
  elseif not IsFalling() then
    settled = settled + (dh - settled) * min(1, elapsed / SETTLE)
  end

  path.at, here = at, path.base + (at - 1 + part) * SPACING
  first = max(1, floor((here - path.base) / SPACING) + 1)
  finish = min(REACH, path.base + (path.n - 1) * SPACING - here)
  last = min(path.n, ceil((here + finish - path.base) / SPACING) + 1)

  local join = max(JOIN, 1.5 * off, 2 * abs(settled))
  local bulk = IsMounted() and MOUNTED or 1
  local footX, footY, _, footDepth = project(north, west, height or 0)
  local headX, headY = project(north, west, (height or 0) + BODY * bulk)

  for i = first, last do
    local away = path.base + (i - 1) * SPACING - here
    local pull = clamp(1 - away / join)
    local n, w, h = spot(i, fade)

    pull = pull * pull * (3 - 2 * pull)

    local x, y, size, depth = project(n + dn * pull, w + dw * pull, h + settled * pull + LIFT)

    if x then
      local alpha = clamp((away - NEAR) / ENTER) * clamp((finish - away) / (finish * LEAVE)) * clamp((depth - CLOSE) / CLEAR)

      if footX and headX and depth > footDepth then
        local aside, above = x - footX, y < footY and footY - y or y > headY and y - headY or 0

        alpha = alpha * clamp((sqrt(aside * aside + above * above) / size - SHADE * bulk) / SOFT)
      end

      xs[i], ys[i], sizes[i], alphas[i] = x, y, size, alpha
    else
      sizes[i], alphas[i] = false, 0
    end
  end

  return true
end

local function sample(along)
  local place = (along - path.base) / SPACING + 1
  local i = floor(place)

  if i < first or i >= last then
    i = i < first and first or last - 1
    place = min(max(place, first), last)
  end

  if not sizes[i] or not sizes[i + 1] then return nil end

  local t = place - i

  return xs[i] + (xs[i + 1] - xs[i]) * t, ys[i] + (ys[i + 1] - ys[i]) * t, i, t
end

local function paint(texture, i, tint, alpha)
  texture:SetVertexColor(tint.red[i], tint.green[i], tint.blue[i], alpha)
end

local function keep(texture)
  if not texture.on then
    texture.on = true
    texture:Show()
  end

  texture.seen = frames
  shown[#shown + 1] = texture
end

local function place(texture, x, y, tx, ty, wide, long, mirror)
  local ax, ay = 0.5 * (abs(tx) * long + abs(ty) * wide), 0.5 * (abs(ty) * long + abs(tx) * wide)

  if wide > high or long > width or x + ax < 0 or x - ax > width or y + ay < 0 or y - ay > high then return false end

  local p, q = ax * ty / wide * mirror, ay * tx / wide * mirror
  local r, s = ax * tx / long, ay * ty / long

  texture:SetPoint("BOTTOMLEFT", x - ax, y - ay)
  texture:SetSize(2 * ax, 2 * ay)
  texture:SetTexCoord(0.5 - p - q, 0.5 + r - s, 0.5 - p + q, 0.5 + r + s, 0.5 + p - q, 0.5 - r - s, 0.5 + p + q, 0.5 - r + s)
  keep(texture)

  return true
end

local function heading(along, half)
  local ax, ay = sample(max(along - half, here))
  local bx, by = sample(min(along + half, here + finish))

  if not ax or not bx then return nil end

  local dx, dy = bx - ax, by - ay
  local long = sqrt(dx * dx + dy * dy)

  if long < 0.5 then return nil end

  return dx / long, dy / long, long
end

local function turn(tx, ty, texture)
  return tx * texture.turnX - ty * texture.turnY, tx * texture.turnY + ty * texture.turnX
end

local function twist(texture, most)
  local angle = (random() - 0.5) * most

  texture.turnX, texture.turnY = cos(angle), sin(angle)
end

function strand.birth(texture, layer)
  texture.power = layer.alpha * (0.72 + 0.28 * random())
  texture.wide = layer.width * (0.62 + 0.7 * random())
  texture.aside = (random() - 0.5) * layer.drift
  texture.side = random(2) == 1 and 1 or -1
  twist(texture, 0.16)

  if layer.glow then texture:SetBlendMode("ADD") end
end

function strand.show(texture, layer, along, away, x, y, size, i, power)
  local tx, ty, long = heading(along, layer.length * (BEND + away) * SPREAD / 2)

  if not tx then return end

  x, y = x + ty * texture.aside * size, y - tx * texture.aside * size
  tx, ty = turn(tx, ty, texture)

  if place(texture, x, y, tx, ty, texture.wide * size, long * 1.12 + 2, texture.side) then
    paint(texture, i, layer.tint, power * texture.power)
  end
end

local function aging(texture, seed)
  local lives = clock / texture.life + texture.phase
  local cycle = floor(lives)

  if cycle ~= texture.cycle then
    texture.cycle = cycle
    seed(texture)
  end

  return lives - cycle
end

function wisp.birth(texture)
  texture.life, texture.phase = 1.5 + 1.1 * random(), random()
  texture.tint = random(2) == 1 and VIVID or PURE
end

function wisp.seed(texture)
  texture.side = random(2) == 1 and 1 or -1
  texture.wide = 1 + random() ^ 1.5 * 2.2
  twist(texture, 1.4)
end

function wisp.show(texture, layer, along, _, x, y, size, i, power)
  local age = aging(texture, wisp.seed)
  local wide, aside = texture.wide * size * (0.75 + 0.35 * age), texture.side * (0.3 + 0.5 * age) * size

  power = power * layer.alpha * sin(pi * age)

  if wide < 5 or power < FAINT * glow then return end

  local tx, ty = heading(along, 2)

  if not tx then return end

  x, y = x + ty * aside, y - tx * aside
  tx, ty = turn(tx, ty, texture)
  aside = texture.side * 0.5

  if place(texture, x + (ty * aside + tx * 0.36) * wide, y + (ty * 0.36 - tx * aside) * wide, tx, ty, wide, wide, texture.side) then
    paint(texture, i, texture.tint, power)
  end
end

function spark.birth(texture)
  texture.life, texture.phase = 1.6 + 1.8 * random(), random()
end

function spark.seed(texture)
  texture.aside, texture.wide = (random() - 0.5) * 3.7, 0.1 + 0.13 * random()
end

function spark.show(texture, layer, _, _, x, y, size, i, power)
  local age = aging(texture, spark.seed)
  local wide = max(2, texture.wide * size)

  power = min(glow, 1.6 * power) * layer.alpha * sin(pi * age)

  if power < FAINT * glow then return end

  texture:SetPoint("BOTTOMLEFT", x + texture.aside * size - wide / 2, y + (0.05 + 0.35 * age) * size - wide / 2)
  texture:SetSize(wide, wide)
  keep(texture)
  paint(texture, i, VIVID, power)
end

local function piece(layer, slot)
  local texture = frame:CreateTexture(nil, layer.level)

  texture:SetTexture(MEDIA .. layer.file .. (layer.kinds > 1 and random(layer.kinds) or ""))
  texture:Hide()
  layer.draw.birth(texture, layer)
  layer[slot] = texture

  return texture
end

local function stream(layer)
  local shift = clock * layer.speed

  for octave = 0, OCTAVES do
    local jump = 2 ^ octave
    local near, far = BEND * (jump - 1), min(BEND * (2 * jump - 1), finish)
    local step = layer.step * THIN[look.quality] * jump

    if near >= finish then break end

    for k = ceil((here + max(near, NEAR) - shift) / step), floor((here + far - shift) / step) do
      local along = k * step + shift
      local away = along - here
      local x, y, i, t = sample(along)
      local power = x and glow * (alphas[i] + (alphas[i + 1] - alphas[i]) * t) or 0

      if k % 2 == 1 then power = power * clamp(2 - (BEND + away) / (BEND * jump)) end
      if layer.glow then power = power * (1 - (lights[i] or 0)) end

      if power > FAINT * glow then
        local slot = k * jump % SLOTS

        layer.draw.show(layer[slot] or piece(layer, slot), layer, along, away, x, y, sizes[i] + (sizes[i + 1] - sizes[i]) * t, i, power)
      end
    end
  end
end

local function sweep()
  for i = #spare, 1, -1 do
    local texture = spare[i]

    if texture.seen ~= frames and texture.on then
      texture.on = false
      texture:Hide()
    end

    spare[i] = nil
  end

  shown, spare = spare, shown
end

for _, tint in ipairs(TINTS) do tint.red, tint.green, tint.blue = {}, {}, {} end

frame:SetAllPoints(UIParent)
frame:SetFrameStrata("BACKGROUND")
frame:Hide()

frame:SetScript("OnHide", function()
  path.n, path.route, glow, settled = 0, nil, 0, nil
end)

frame:SetScript("OnUpdate", function(self, elapsed)
  local now = GetTime()
  local lit = now - heard < SILENCE and path.n > 1

  glow = min(look.opacity, max(0, glow + (lit and elapsed or -elapsed) / FADE))
  clock, frames = clock + elapsed * look.speed, frames + 1

  if glow > 0 and path.n > 1 then
    width, high = self:GetWidth(), self:GetHeight()

    if follow(now, elapsed) and finish > NEAR then
      for i = 1, #LAYERS do
        if LAYERS[i].from <= look.quality then stream(LAYERS[i]) end
      end
    end
  end

  sweep()

  if glow == 0 and not lit then self:Hide() end
end)

function Flow.Follow(route, step, x, y, height, settings)
  local now = GetTime()

  heard, look, path.x, path.y, path.z = now, settings, x, y, height

  if route ~= path.route or step ~= path.step
      or path.open and path.base + (path.n - 1) * SPACING - here < REACH + BEHIND then
    lay(route, step, now)
  end

  frame:Show()
end
