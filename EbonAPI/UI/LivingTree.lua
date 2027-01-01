local EbonAPI = _G.EbonAPI

local LivingTree = {}

EbonAPI.LivingTree = LivingTree

local ipairs, tonumber = ipairs, tonumber
local CreateFrame, floor = CreateFrame, math.floor
local min, max, exp, sin, cos, random = math.min, math.max, math.exp, math.sin, math.cos, math.random

local kit = EbonAPI.LivingPage.kit
local KINDS = { "sap", "bead", "ember", "smoke" }
local GROUND, TREE, TRUNK, BOUGH = "TreeGround", "ashTree", "TreeTrunk", "TreeBough"
local sheet, spec, raised, strata
local cut, lead, shift = 0, 0, 0
local trunked, solid = false, false
local waves = {}
local clock, nextWave, nextLeaf, wait, stirred = 0, 0, 0, 0, 0

local function moving() return EbonAPI.Parameters.animating() end

local function along(list, at, key, value)
  local from = list[1]

  for index = 2, #list do
    local to = list[index]

    if at <= to[key] then
      return from[value] + (to[value] - from[value]) * max(0, at - from[key]) / (to[key] - from[key])
    end

    from = to
  end

  return from[value]
end

function LivingTree.axis(y)
  return along(EbonAPI.Common.get("stal.seals").axis, y, 2, 1)
end

local function trunk(x, y)
  return kit.smooth(spec.trunk.from, spec.trunk.to, x - LivingTree.axis(y))
end

local function cover(x, y)
  if raised and shift > 0 then return along(spec.veil, x + shift - spec.width, 1, 2) end

  return solid and trunk(x, y) or 0
end

local function pieces(name, front)
  local data = EbonAPI.LivingTreeData
  local list = sheet[name] or {}
  local knots = data.knots[name]

  sheet[name] = list

  for ax, ay, w, h, x, y, k in data.pieces[name]:gmatch("(%d+) (%d+) (%d+) (%d+) (%d+) (%d+) (%d+)") do
    local rect = {
      x / data.sheetWidth, y / data.sheetHeight, (x + w) / data.sheetWidth, (y + h) / data.sheetHeight,
    }
    local left, right, middle = rect[1] * spec.width, rect[3] * spec.width, (rect[2] + rect[4]) / 2 * spec.height

    if not front or right > spec.reach or trunk(right, middle) > 0 then
      local texture = kit.draw(kit.shelf(front and sheet.front or sheet.back), "TreeSap", "OVERLAY", "ADD")

      texture:SetTexCoord(ax / data.width, (ax + w) / data.width, ay / data.height, (ay + h) / data.height)
      texture:Hide()
      kit.pin(sheet, texture, rect)
      list[#list + 1] = {
        texture = texture, at = tonumber(k) / knots, front = front, rect = rect, left = left, right = right, middle = middle,
        rooted = name == "smoke" or middle > spec.root.top and right < spec.root.right, from = 0, to = 0,
      }
    end
  end
end

local function paint(piece, red, green, blue)
  local from, to = piece.from, piece.to

  if (red + green + blue) * max(from, to) < spec.floor then
    if piece.lit then
      piece.lit = nil
      piece.texture:Hide()
    end

    return
  end

  red, green, blue = min(1, red), min(1, green), min(1, blue)
  piece.texture:SetGradient("HORIZONTAL", red * from, green * from, blue * from, red * to, green * to, blue * to)

  if not piece.lit then
    piece.lit = true
    piece.texture:Show()
  end
end

local function weigh()
  for _, name in ipairs(KINDS) do
    for _, piece in ipairs(sheet[name]) do
      local from, to = cover(piece.left, piece.middle), cover(piece.right, piece.middle)

      if not piece.front then
        from = from < 1 and 1 or 0
        to = from
      end

      piece.from, piece.to = from, to

      if from + to == 0 then paint(piece, 0, 0, 0) end
    end
  end
end

local function settle()
  if shift == (sheet.settled or 0) then return end

  sheet.settled = shift

  for _, name in ipairs(KINDS) do
    for _, piece in ipairs(sheet[name]) do
      if piece.rooted then
        piece.rect[1], piece.rect[3] = (piece.left - shift) / spec.width, (piece.right - shift) / spec.width
      end
    end
  end

  kit.layout(sheet)
end

local function shape(distance, edge, fall)
  return exp(distance < 0 and -distance * distance / edge or -distance / fall)
end

local function flow(list, curve, gain)
  for _, piece in ipairs(list) do
    local red, green, blue = 0, 0, 0

    for _, wave in ipairs(waves) do
      if wave.head and piece.from + piece.to > 0 then
        local at = wave.back and 1 - piece.at or piece.at
        local force = shape(wave.head - at, curve.edge, curve.fall) * wave.force * gain

        red, green, blue = red + force * wave.color[1], green + force * wave.color[2], blue + force * wave.color[3]
      end
    end

    paint(piece, red, green, blue)
  end
end

local function glow(list, color, force)
  for _, piece in ipairs(list) do
    local part = max(0, force(piece.at))

    paint(piece, color[1] * part, color[2] * part, color[3] * part)
  end
end

local function emberForce(at)
  return 0.2 + 0.13 * sin(clock * 0.7 - at * 16) + 0.07 * sin(clock * 1.13 + at * 31) + stirred * 0.5
end

local function smokeForce(at)
  local swell = 0.5 + 0.5 * sin(at * 11 - clock * 0.75)

  return swell * swell * 0.75 + 0.2 * sin(at * 23 - clock * 1.2)
end

local function send(wave)
  waves[#waves + 1] = {
    start = clock + (wave.delay or 0), time = wave.time, force = wave.force, back = wave.back,
    color = spec.tones[wave.tone],
  }
end

local function advance()
  local kept = 0

  for index = 1, #waves do
    local wave = waves[index]
    local part = (clock - wave.start) / wave.time

    waves[index] = nil

    if part <= 1 then
      wave.head = part >= 0 and spec.from + part * spec.span or nil
      kept = kept + 1
      waves[kept] = wave
    end
  end
end

local function shed(count, delay)
  local zone = spec.leaf

  for _, leaf in ipairs(sheet.leaves) do
    if count == 0 then return end

    if not leaf.start then
      count = count - 1
      leaf.start = clock + delay + random() * zone.spread
      leaf.x, leaf.y = zone.x + random() * zone.width, zone.y + random() * zone.height
      leaf.speed = zone.speed + random() * zone.gust
      leaf.phase, leaf.turn = random() * 6, random() * 6
      leaf.size = zone.size * (zone.small + random() * (1 - zone.small))
    end
  end
end

local function rotate(texture, angle)
  local c, s = cos(angle) * 0.5, sin(angle) * 0.5

  texture:SetTexCoord(
    0.5 - c + s, 0.5 - s - c, 0.5 - c - s, 0.5 - s + c, 0.5 + c + s, 0.5 + s - c, 0.5 + c - s, 0.5 + s + c
  )
end

local function moveLeaves(scale)
  local zone = spec.leaf

  for _, leaf in ipairs(sheet.leaves) do
    local age = leaf.start and clock - leaf.start or -1
    local y = age >= 0 and leaf.y + age * leaf.speed or 0

    if age >= 0 and y < zone.ground then
      local x = leaf.x - age * zone.drift + sin(age * 1.5 + leaf.phase) * zone.sway
      local size = leaf.size * scale
      local force = min(1, age * 1.2, (zone.ground - y) / zone.fade) * zone.alpha

      for index, texture in ipairs(leaf.textures) do
        rotate(texture, leaf.turn + sin(age * 1.2 + leaf.phase) * 0.9)
        texture:SetWidth(max(1, size * (0.55 + 0.45 * cos(age * 1.9 + leaf.phase))))
        texture:SetHeight(size)
        texture:SetPoint("CENTER", sheet.frame, "TOPLEFT", x * scale, -y * scale)
        texture:SetAlpha(index == 1 and force or force * cover(x, y))
        texture:Show()
      end
    elseif age >= 0 then
      leaf.start = nil

      for _, texture in ipairs(leaf.textures) do texture:Hide() end
    end
  end
end

local function moveAsh(scale)
  local zone = spec.ash

  for _, flake in ipairs(sheet.ash) do
    local part = (flake.part + clock * flake.speed) % 1
    local tone = part < zone.cooling and zone.hot or zone.cold
    local x, y = flake.x + sin(clock * 0.5 + flake.phase + part * 5) * zone.sway, zone.y - part * zone.rise
    local force = zone.alpha * sin(part * 3.1416)

    for index, texture in ipairs(flake.textures) do
      texture:SetVertexColor(tone[1], tone[2], tone[3], index == 1 and force or force * cover(x, y))
      texture:SetPoint("CENTER", sheet.frame, "TOPLEFT", x * scale, -y * scale)
    end
  end
end

local function pool(count, path)
  local list = {}

  for index = 1, count do list[index] = { textures = {} } end

  for _, holder in ipairs({ sheet.back, sheet.front }) do
    for _, item in ipairs(list) do
      local texture = kit.shelf(holder):CreateTexture(nil, "OVERLAY")

      texture:SetTexture(path)
      texture:Hide()
      item.textures[#item.textures + 1] = texture
    end
  end

  return list
end

local function rest()
  for index = #waves, 1, -1 do waves[index] = nil end

  stirred = 0

  for _, leaf in ipairs(sheet.leaves) do
    leaf.start = nil

    for _, texture in ipairs(leaf.textures) do texture:Hide() end
  end

  for _, flake in ipairs(sheet.ash) do
    for _, texture in ipairs(flake.textures) do texture:Hide() end
  end
end

local function still()
  flow(sheet.sap, spec.front, 0)
  flow(sheet.bead, spec.tail, 0)
  glow(sheet.ember, spec.tones.ember, emberForce)
  glow(sheet.smoke, spec.tones.smoke, smokeForce)
end

local function stretch(holder, name, from, to, first, last, upper, lower)
  local list = holder.strips
  local width, height = sheet.frame:GetWidth(), max(1, sheet.frame:GetHeight())
  local origin, span, tall = shift, spec.width, height
  local bottom = (lower or spec.height) / spec.height * height
  local top = min(bottom, max(holder == sheet.veil and cut or 0, (upper or 0) / spec.height * height))

  if name == GROUND then
    origin, span = 0, spec.ground
  elseif name == TRUNK then
    origin, span = spec.trunk.left, spec.width - spec.trunk.left
  elseif name == BOUGH then
    span, tall = spec.bough.width, spec.bough.height / spec.height * height
  end

  list.used = list.used + 1

  local texture = list[list.used] or holder:CreateTexture()
  local scale = width / spec.width

  list[list.used] = texture
  texture:SetTexture(name == TREE and EbonAPI.DressTree.artPath(TREE) or kit.media(name))
  texture:SetDrawLayer(name == GROUND and "BORDER" or "ARTWORK")
  texture:SetTexCoord((from - origin) / span, (to - origin) / span, top / tall, bottom / tall)
  texture:SetGradientAlpha("HORIZONTAL", 1, 1, 1, first, 1, 1, 1, last)
  texture:ClearAllPoints()
  texture:SetPoint("TOPLEFT", sheet.frame, "TOPLEFT", (from - shift) * scale, -top)
  texture:SetPoint("BOTTOMRIGHT", sheet.frame, "TOPLEFT", (to - shift) * scale, -bottom)
  texture:Show()
end

local function behind()
  local back, bough = sheet.back, spec.bough
  local start, low = shift + bough.width, bough.height
  local from, full = shift + bough.from, shift + bough.to

  stretch(back, GROUND, 0, spec.ground, 1, 1)
  stretch(back, BOUGH, shift, start, 1, 1, 0, low)
  stretch(back, TREE, start, full, 1, 1, 0, low)
  stretch(back, TREE, from, full, 0, 1, low)
  stretch(back, TREE, full, shift + spec.width, 1, 1)
end

local function before()
  local edge, veil, rim = spec.edge, spec.veil, spec.width

  for index = 2, #edge do
    stretch(sheet.veil, shift > 0 and GROUND or TREE, edge[index - 1][1], edge[index][1], edge[index - 1][2], edge[index][2])
  end

  if solid then stretch(sheet.veil, TRUNK, spec.trunk.left, rim, 1, 1) end
  if shift == 0 then return end

  for index = 2, #veil do
    stretch(sheet.veil, TREE, rim + veil[index - 1][1], rim + veil[index][1], veil[index - 1][2], veil[index][2])
  end

  stretch(sheet.veil, TREE, rim, rim + shift, 1, 1)
end

local function place()
  local width = sheet.frame:GetWidth() or 0

  if width < 1 then return end

  shift = lead * spec.width / width
  solid = raised and trunked and shift == 0 or false

  for _, holder in ipairs({ sheet.back, sheet.veil }) do holder.strips.used = 0 end

  if shift > 0 then behind() end
  if raised then before() end

  for _, holder in ipairs({ sheet.back, sheet.veil }) do
    for index = holder.strips.used + 1, #holder.strips do holder.strips[index]:Hide() end
  end

  settle()
  weigh()
end

local function level()
  if not sheet then return end

  local base = sheet.fond:GetFrameLevel()
  local layer = raised and strata or sheet.fond:GetFrameStrata()

  for _, frame in ipairs({ sheet.veil, sheet.front }) do
    if frame:GetFrameStrata() ~= layer then frame:SetFrameStrata(layer) end
  end

  sheet.back:SetFrameStrata(sheet.fond:GetFrameStrata())
  sheet.back:SetFrameLevel(base)
  sheet.veil:SetFrameLevel(raised or base)
  sheet.front:SetFrameLevel(raised and raised + 1 or base)
  kit.level()
  place()
end

function LivingTree.raise(value, layer, trim, bearing)
  raised, strata, cut, trunked = value, layer, trim or 0, bearing
  level()
end

function LivingTree.shift(value)
  lead = value

  if sheet then place() end
end

function LivingTree.layer()
  if raised and sheet then return strata, raised + 1 end
end

function LivingTree.raised() return raised and sheet and sheet.frame:IsVisible() and raised or nil end

function LivingTree.steady() return not (raised and sheet) or sheet.veil:GetFrameLevel() == raised end

function LivingTree.frame() return sheet and sheet.frame end

function LivingTree.covers(x, y)
  if not LivingTree.raised() then return false end

  local frame, data = sheet.frame, EbonAPI.LivingTreeData
  local scale, left, top = frame:GetEffectiveScale(), frame:GetLeft(), frame:GetTop()
  local width, height = frame:GetWidth() or 0, frame:GetHeight() or 0

  if not left or not top or width < 1 or height < 1 then return false end

  local column = floor((x / scale - left) / width * data.columns)
  local row = floor((top - y / scale) / height * data.rows)
  local page = floor((x / scale - left + lead) / width * data.columns)

  if page < 0 or row < 0 or row >= data.rows then return false end
  if page < data.edge then return true end

  column = column - data.trunk

  if not solid or column < 0 or column >= data.columns - data.trunk then return false end

  local at = row * (data.columns - data.trunk) / 4 + floor(column / 4) + 1
  local cell = tonumber(data.mask:sub(at, at), 16)

  return floor(cell / 2 ^ (3 - column % 4)) % 2 == 1
end

local function build(made)
  sheet, spec = made, EbonAPI.Common.get("living.tree")
  sheet.back = CreateFrame("Frame", "EbonAPILivingTreeBack", sheet.frame)
  sheet.veil = CreateFrame("Frame", "EbonAPILivingTreeVeil", sheet.frame)
  sheet.front = CreateFrame("Frame", "EbonAPILivingTreeFront", sheet.frame)
  sheet.back.strips, sheet.veil.strips = {}, {}

  for _, name in ipairs({ "back", "veil", "front" }) do
    sheet[name]:SetAllPoints(sheet.frame)
    sheet[name]:EnableMouse(false)
  end

  for _, front in ipairs({ false, true }) do
    for _, name in ipairs(KINDS) do pieces(name, front) end
  end

  sheet.frame:HookScript("OnSizeChanged", place)

  if LivingTree.ready then LivingTree.ready() end

  sheet.leaves = pool(spec.leaf.count, kit.media("TreeLeaf"))
  sheet.ash = pool(spec.ash.count, EbonAPI.Bricks.media("solid"))

  for _, flake in ipairs(sheet.ash) do
    local size = spec.ash.size * (0.7 + random() * 0.9)

    flake.x = spec.ash.x + random() * spec.ash.width
    flake.part, flake.phase = random(), random() * 6
    flake.speed = spec.ash.speed + random() * spec.ash.gust

    for _, texture in ipairs(flake.textures) do
      texture:SetWidth(size)
      texture:SetHeight(size)
    end
  end
end

local function open()
  level()
  wait = spec.rate
  sheet.resting, sheet.breath = nil, spec.breath
  nextWave, nextLeaf = clock + spec.first, clock + spec.leaf.first
end

local function update(_, elapsed)
  wait = wait + elapsed

  if wait < spec.rate then return end

  local step = min(wait, 0.1)

  wait = 0

  if not moving() then
    if not sheet.resting then
      sheet.resting = true
      rest()
      still()
    end

    return true
  end

  if sheet.resting ~= false then
    sheet.resting = false

    for _, flake in ipairs(sheet.ash) do
      for _, texture in ipairs(flake.textures) do texture:Show() end
    end
  end

  clock = clock + step
  stirred = max(0, stirred - step * spec.calm)

  if clock >= nextWave then
    nextWave = clock + spec.every
    send(spec.pulses.rest)
  end

  if clock >= nextLeaf then
    nextLeaf = clock + spec.leaf.every + random() * spec.leaf.every
    shed(1, 0)
  end

  advance()

  if #waves > 0 or sheet.flowing then
    sheet.flowing = #waves > 0
    flow(sheet.sap, spec.front, 1 / EbonAPI.LivingTreeData.gain)
    flow(sheet.bead, spec.tail, spec.bead)
  end

  sheet.breath = (sheet.breath or 0) + 1

  if stirred > 0 or sheet.breath >= spec.breath then
    sheet.breath = 0
    glow(sheet.ember, spec.tones.ember, emberForce)
    glow(sheet.smoke, spec.tones.smoke, smokeForce)
  end

  local scale = (sheet.frame:GetWidth() or 0) / spec.width

  moveLeaves(scale)
  moveAsh(scale)
end

local function close()
  rest()
  sheet.flowing = nil

  for _, name in ipairs(KINDS) do
    for _, piece in ipairs(sheet[name]) do paint(piece, 0, 0, 0) end
  end
end

function LivingTree.pulse(kind)
  if not (sheet and sheet.frame:IsVisible() and moving()) then return end

  local pulse = spec.pulses[kind]

  if not pulse then return end

  nextWave = max(nextWave, clock + spec.every)
  send(pulse)

  if pulse.echo then send(pulse.echo) end
  if pulse.stir then stirred = pulse.stir end
  if pulse.leaves then shed(pulse.leaves, pulse.leafDelay) end
end

EbonAPI.LivingPage.add("ashTree", { build = build, open = open, update = update, close = close })

EbonAPI:On("PARAMETER_CHANGED", function(_, name)
  if name == "animationQuality" then EbonAPI.LivingPage.wake() end
end)
