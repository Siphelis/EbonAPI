local EbonAPI = _G.EbonAPI

local LivingTree = {}

EbonAPI.LivingTree = LivingTree

local ipairs, tonumber = ipairs, tonumber
local CreateFrame, floor = CreateFrame, math.floor
local min, max, exp, sin, cos, random = math.min, math.max, math.exp, math.sin, math.cos, math.random

local kit = EbonAPI.LivingPage.kit
local sheet, spec, raised, strata
local cut = 0
local waves = {}
local clock, nextWave, nextLeaf, wait, stirred = 0, 0, 0, 0, 0

local function moving() return EbonAPI.Parameters.backgroundAnimations() end

local function pieces(name)
  local data = EbonAPI.LivingTreeData
  local list = {}
  local knots = data.knots[name]

  for ax, ay, w, h, x, y, k in data.pieces[name]:gmatch("(%d+) (%d+) (%d+) (%d+) (%d+) (%d+) (%d+)") do
    local left, top = tonumber(x), tonumber(y)
    local texture = kit.draw(kit.shelf(sheet.front), "TreeSap", "ARTWORK", 0, "ADD")

    texture:SetTexCoord(ax / data.width, (ax + w) / data.width, ay / data.height, (ay + h) / data.height)
    texture:Hide()
    kit.pin(sheet, texture, {
      left / data.sheetWidth, top / data.sheetHeight, (left + w) / data.sheetWidth, (top + h) / data.sheetHeight,
    })
    list[#list + 1] = { texture = texture, at = tonumber(k) / knots }
  end

  return list
end

local function paint(piece, red, green, blue)
  if red + green + blue < spec.floor then
    if piece.lit then
      piece.lit = nil
      piece.texture:Hide()
    end

    return
  end

  piece.texture:SetVertexColor(min(1, red), min(1, green), min(1, blue), 1)

  if not piece.lit then
    piece.lit = true
    piece.texture:Show()
  end
end

local function shape(distance, edge, fall)
  if distance < 0 then
    return exp(-distance * distance / edge)
  end

  return exp(-distance / fall)
end

local function flow(list, curve, gain)
  for _, piece in ipairs(list) do
    local red, green, blue = 0, 0, 0

    for _, wave in ipairs(waves) do
      if wave.head then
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

      rotate(leaf.texture, leaf.turn + sin(age * 1.2 + leaf.phase) * 0.9)
      leaf.texture:SetWidth(max(1, size * (0.55 + 0.45 * cos(age * 1.9 + leaf.phase))))
      leaf.texture:SetHeight(size)
      leaf.texture:SetPoint("CENTER", sheet.frame, "TOPLEFT", x * scale, -y * scale)
      leaf.texture:SetAlpha(min(1, age * 1.2, (zone.ground - y) / zone.fade) * zone.alpha)
      leaf.texture:Show()
    elseif age >= 0 then
      leaf.start = nil
      leaf.texture:Hide()
    end
  end
end

local function moveAsh(scale)
  local zone = spec.ash

  for _, flake in ipairs(sheet.ash) do
    local part = (flake.part + clock * flake.speed) % 1
    local tone = part < zone.cooling and zone.hot or zone.cold

    flake.texture:SetVertexColor(tone[1], tone[2], tone[3], zone.alpha * sin(part * 3.1416))
    flake.texture:SetPoint("CENTER", sheet.frame, "TOPLEFT",
      (flake.x + sin(clock * 0.5 + flake.phase + part * 5) * zone.sway) * scale, -(zone.y - part * zone.rise) * scale)
  end
end

local function pool(count, texture, layer)
  local list = {}

  for index = 1, count do
    local piece = kit.shelf(sheet.front):CreateTexture(nil, layer)

    piece:SetTexture(texture)
    piece:Hide()
    list[index] = { texture = piece }
  end

  return list
end

local function rest()
  for index = #waves, 1, -1 do waves[index] = nil end

  stirred = 0

  for _, leaf in ipairs(sheet.leaves) do
    leaf.start = nil
    leaf.texture:Hide()
  end

  for _, flake in ipairs(sheet.ash) do flake.texture:Hide() end
end

local function still()
  flow(sheet.sap, spec.front, 0)
  flow(sheet.bead, spec.tail, 0)
  glow(sheet.ember, spec.tones.ember, emberForce)
  glow(sheet.smoke, spec.tones.smoke, smokeForce)
end

local function level()
  if not sheet then return end

  local base = sheet.fond:GetFrameLevel()
  local layer = raised and strata or sheet.fond:GetFrameStrata()

  for _, frame in ipairs({ sheet.veil, sheet.front }) do
    if frame:GetFrameStrata() ~= layer then frame:SetFrameStrata(layer) end
  end

  local height = max(1, sheet.frame:GetHeight() or 1)

  sheet.paint:ClearAllPoints()
  sheet.paint:SetPoint("TOPLEFT", sheet.veil, "TOPLEFT", 0, -cut)
  sheet.paint:SetPoint("BOTTOMRIGHT", sheet.veil, "BOTTOMRIGHT", 0, 0)
  sheet.paint:SetTexCoord(0, 1, min(1, cut / height), 1)

  sheet.veil:SetFrameLevel(raised or base)
  sheet.front:SetFrameLevel(raised and raised + 1 or base)
  kit.level()

  if raised then sheet.veil:Show() else sheet.veil:Hide() end
end

function LivingTree.raise(value, layer, trim)
  raised, strata, cut = value, layer, trim or 0
  level()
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

  if column < 0 or row < 0 or column >= data.columns or row >= data.rows then return false end

  local at = row * data.columns / 4 + floor(column / 4) + 1
  local cell = tonumber(data.mask:sub(at, at), 16)

  return floor(cell / 2 ^ (3 - column % 4)) % 2 == 1
end

local function build(made)
  sheet, spec = made, EbonAPI.Common.get("living.tree")
  sheet.veil = CreateFrame("Frame", "EbonAPILivingTreeVeil", sheet.frame)
  sheet.front = CreateFrame("Frame", "EbonAPILivingTreeFront", sheet.frame)

  for _, name in ipairs({ "veil", "front" }) do
    sheet[name]:SetAllPoints(sheet.frame)
    sheet[name]:EnableMouse(false)
  end

  sheet.paint = kit.draw(sheet.veil, "TreeFront", "ARTWORK")

  for _, name in ipairs({ "sap", "bead", "ember", "smoke" }) do sheet[name] = pieces(name) end

  if LivingTree.ready then LivingTree.ready() end

  sheet.leaves = pool(spec.leaf.count, kit.media("TreeLeaf"), "OVERLAY")
  sheet.ash = pool(spec.ash.count, EbonAPI.Bricks.media("solid"), "OVERLAY")

  for _, flake in ipairs(sheet.ash) do
    local size = spec.ash.size * (0.7 + random() * 0.9)

    flake.x = spec.ash.x + random() * spec.ash.width
    flake.part, flake.phase = random(), random() * 6
    flake.speed = spec.ash.speed + random() * spec.ash.gust
    flake.texture:SetWidth(size)
    flake.texture:SetHeight(size)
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

    for _, flake in ipairs(sheet.ash) do flake.texture:Show() end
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

  for _, name in ipairs({ "sap", "bead", "ember", "smoke" }) do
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
  if name == "backgroundAnimations" then EbonAPI.LivingPage.wake() end
end)
