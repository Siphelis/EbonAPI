local EbonAPI = _G.EbonAPI

local SettingsAmbience = {}

EbonAPI.SettingsAmbience = SettingsAmbience

local ipairs = ipairs
local min, max, sin, cos, sqrt, atan2, floor, random, pi = math.min, math.max, math.sin, math.cos, math.sqrt, math.atan2, math.floor, math.random, math.pi
local GetTime, CreateFrame = GetTime, CreateFrame

local RATE = 1 / 30
local DIV = 0.919
local WIDTH, HEIGHT = 1024, 576
local MOTES = 34
local CANDLE_X, CANDLE_Y = 560, -40
local SPHERE_X, SPHERE_Y, SPHERE_R = 965, 429, 40
local SPOT = 10 / DIV
local LONG = 120 / DIV
local TINT = { 1, 0.886, 0.706 }
local RING_STEPS = 48
local RING_REACH = 14
local PATH = { { 230, 8 }, { 150, 120 }, { 95, 260 }, { 60, 380 }, { 40, 460 } }
local CURTAIN = { { 0, 0 }, { 300, 0 }, { 300, 40 }, { 130, 140 }, { 90, 300 }, { 40, 480 }, { 0, 480 } }
local LIGHTS = { { "LightG1", "LightG2" }, { "LightD1", "LightD2" } }
local EMPTY = {}

local kit = EbonAPI.LivingPage.kit

local state = {}
local lights, velvet, brass, pool, clock
local motes = {}
local rings = {}
local spots = { { 0, 0 }, { 0, 0 }, { 0, 0 } }
local velvetSpot = { { 0, 0 } }
local gust
local flTarget, flNow, swTarget, swNow = 0.8, 0.8, 0.5, 0.5
local gain, gustX, gustY, gustCos, gustSin, gustAlpha = 0, 0, 0, 1, 0, 0
local idle, acc = nil, 0

local function inCurtain(x, y)
  local inside = false
  local count = #CURTAIN
  local previous = count

  for index = 1, count do
    local ax, ay = CURTAIN[index][1], CURTAIN[index][2]
    local bx, by = CURTAIN[previous][1], CURTAIN[previous][2]

    if (ay > y) ~= (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax then inside = not inside end

    previous = index
  end

  return inside
end

local function nearRing(x, y)
  for _, ring in ipairs(rings) do
    local dx, dy = x - ring[1], y - ring[2]

    if dx * dx + dy * dy <= RING_REACH * RING_REACH then return true end
  end

  return false
end

local function velvetAlpha(x, y)
  local dx, dy = x - gustX, y - gustY
  local along = (dx * gustCos + dy * gustSin) / LONG
  local across = (dy * gustCos - dx * gustSin) / (LONG * 0.38)
  local radius = sqrt(along * along + across * across)

  if radius >= 1 then return 0 end

  if radius <= 0.6 then return gustAlpha * (1 - radius / 0.6 * 0.55) end

  return gustAlpha * 0.45 * (1 - radius) / 0.4
end

local function sphereAlpha(x, y)
  local rest = 1

  for _, spot in ipairs(spots) do
    local dx, dy = x - spot[1], y - spot[2]

    rest = rest * (1 - max(0, 1 - sqrt(dx * dx + dy * dy) / SPOT))
  end

  return (1 - rest) * gain
end

local function spawn(mote)
  local roll = random()

  if roll < 0.7 then
    mote.x, mote.y, mote.side = random() * WIDTH, 2 / DIV, 0
  elseif roll < 0.85 then
    mote.x, mote.y, mote.side = 10 / DIV, random() * HEIGHT * 0.6, -0.45
  else
    mote.x, mote.y, mote.side = WIDTH - 10 / DIV, random() * HEIGHT * 0.6, 0.45
  end

  mote.speed = (9 + random() * 9) / DIV
  mote.phase = random() * 6.28
  mote.rate = 0.25 + random() * 0.35
  mote.size = (0.6 + random() * 0.9) / DIV
  mote.reach = HEIGHT * (0.35 + random() * 0.75)
  mote.run, mote.age = 0, 0

  return mote
end

local function setLights(first, second, boost, layer)
  for side = 1, 2 do
    local alpha = side == 1 and first or second

    for part = 1, 2 do
      lights[side][part][1]:SetAlpha(alpha)
      lights[side][part][2]:SetAlpha(layer == side and boost or 0)
    end
  end
end

local function douse()
  velvet:light(velvetAlpha, 0, EMPTY)
  brass:light(sphereAlpha, 0, EMPTY)
  kit.quench(pool)

  for _, mote in ipairs(motes) do mote.shown = false end
end

local function settle()
  idle = true
  setLights(0.5, 0.5, 0, 0)
  douse()
end

local function flicker(dt, t)
  swTarget = max(0, min(1, swTarget + (random() - 0.5) * dt * 3 + (0.5 - swTarget) * dt * 0.8))
  swNow = swNow + (swTarget - swNow) * min(1, dt * 6)

  flTarget = flTarget + (random() - 0.5) * dt * 9
  flTarget = flTarget + (0.8 - flTarget) * dt * 2.2

  if random() < dt * 0.35 then flTarget = flTarget - 0.35 end

  flTarget = max(0.35, min(1.15, flTarget))
  flNow = flNow + (flTarget - flNow) * min(1, dt * 14)

  return flNow + 0.06 * sin(t * 11.3) + 0.04 * sin(t * 17.9 + 2)
end

local function moveSphere(t, fl)
  local angle = t * 0.35
  local turns = { angle, angle * 1.3 + 2.1, angle * 0.8 + 4.2 }

  for index, ring in ipairs({ { SPHERE_R, SPHERE_R * 0.42 }, { SPHERE_R * 0.45, SPHERE_R }, { SPHERE_R, SPHERE_R } }) do
    spots[index][1] = SPHERE_X + cos(turns[index]) * ring[1]
    spots[index][2] = SPHERE_Y + sin(turns[index]) * ring[2]
  end

  gain = 0.85 * max(0, fl)
  brass:light(sphereAlpha, SPOT, spots)
end

local function moveVelvet(t)
  if not gust or t > gust.stop + gust.rest then
    gust = {
      start = t, stop = t + 6.5 + random() * 4, rest = 1.5 + random() * 5,
      peak = 0.45 + random() * 0.35, bend = (random() - 0.5) * 40,
    }
  end

  if t > gust.stop then
    velvet:light(velvetAlpha, 0, EMPTY)

    return
  end

  local part = (t - gust.start) / (gust.stop - gust.start)
  local eased = part * part * (3 - 2 * part)
  local scaled = eased * (#PATH - 1)
  local index = min(#PATH - 1, floor(scaled) + 1)
  local along = scaled - (index - 1)
  local from, to = PATH[index], PATH[index + 1]
  local angle = atan2(to[2] - from[2], to[1] - from[1])

  gustX = from[1] + (to[1] - from[1]) * along + gust.bend * sin(pi * eased)
  gustY = from[2] + (to[2] - from[2]) * along
  gustCos, gustSin = cos(angle), sin(angle)
  gustAlpha = gust.peak * sin(pi * eased) * (0.85 + 0.15 * sin(t * 1000 / 310))
  velvetSpot[1][1], velvetSpot[1][2] = gustX, gustY
  velvet:light(velvetAlpha, LONG, velvetSpot)
end

local function moveMotes(dt, t, fl)
  local flow = pi / 2 + 0.22 * sin(t * 0.05) + 0.1 * sin(t * 0.13 + 1)
  local k, left, top = state.k, state.left, state.top

  for index, mote in ipairs(motes) do
    local texture = pool[index].texture
    local direction = flow + mote.side + 0.38 * sin(t * mote.rate + mote.phase) + 0.18 * sin(t * mote.rate * 2.3 + mote.phase * 2)

    mote.x = mote.x + cos(direction) * mote.speed * dt
    mote.y = mote.y + sin(direction) * mote.speed * dt
    mote.run = mote.run + mote.speed * dt
    mote.age = mote.age + dt

    local remaining = mote.reach - mote.run

    if remaining <= 0 or mote.y > HEIGHT - 8 / DIV or mote.x < 4 / DIV or mote.x > WIDTH - 4 / DIV then
      spawn(mote)
      texture:Hide()
      mote.shown = false
    else
      local birth = min(1, mote.age / 1.2)
      local death = min(1, remaining / (mote.reach * 0.25))
      local dx, dy = mote.x - CANDLE_X, mote.y - CANDLE_Y
      local near = max(0, 1 - sqrt(dx * dx + dy * dy) * DIV / 700)

      texture:ClearAllPoints()
      texture:SetPoint("CENTER", state.main, "TOPLEFT", left + mote.x * k, -top - mote.y * k)
      texture:SetVertexColor(TINT[1], TINT[2], TINT[3], max(0, min(1, (0.22 + 0.45 * near) * birth * death * fl)))

      if not mote.shown then
        texture:SetSize(mote.size * 4 * k, mote.size * 4 * k)
        texture:Show()
        mote.shown = true
      end
    end
  end
end

local function tick(dt)
  if not kit.moving() then
    if not idle then settle() end

    return
  end

  idle = false

  local t = GetTime()
  local fl = flicker(dt, t)
  local lit, sway = max(0, fl), swNow
  local first, second = min(1, lit * (1 - sway)), min(1, lit * sway)

  setLights(first, second, max(0, lit - 1), sway < 0.5 and 1 or 2)
  moveSphere(t, fl)
  moveVelvet(t)
  moveMotes(dt, t, fl)
end

local function build(main)
  lights = {}

  for side = 1, 2 do
    lights[side] = {}

    for part = 1, 2 do
      lights[side][part] = {}

      for copy = 1, 2 do
        local texture = main:CreateTexture(nil, "ARTWORK", nil, 1)

        texture:SetBlendMode("ADD")
        texture:SetTexCoord(0, 1, 0, 1)
        lights[side][part][copy] = texture
      end
    end
  end

  for step = 0, RING_STEPS - 1 do
    local angle = step / RING_STEPS * 2 * pi

    rings[#rings + 1] = { SPHERE_X + cos(angle) * SPHERE_R, SPHERE_Y + sin(angle) * SPHERE_R * 0.42 }
    rings[#rings + 1] = { SPHERE_X + cos(angle) * SPHERE_R * 0.45, SPHERE_Y + sin(angle) * SPHERE_R }
    rings[#rings + 1] = { SPHERE_X + cos(angle) * SPHERE_R, SPHERE_Y + sin(angle) * SPHERE_R }
  end

  velvet = kit.glowGrid(main, "ARTWORK", 2, state.base .. "Velvet", { 0, 0, 300, 480 }, { 0, 0, 300, 480 }, 16, inCurtain, 1)
  brass = kit.glowGrid(main, "ARTWORK", 2, state.base .. "Brass", { 915, 379, 1015, 479 }, { 915, 379, 1015, 479 }, 4, nearRing, 2)
  pool = kit.sparks(main, MOTES, "ARTWORK", 3)

  for index = 1, MOTES do
    local mote = spawn({})
    local part = random() * 0.8

    mote.x = mote.x - sin(mote.side) * mote.reach * part
    mote.y = mote.y + cos(mote.side) * mote.reach * part
    mote.run, mote.age = mote.reach * part, 9
    motes[index] = mote
  end

  clock = CreateFrame("Frame", nil, main)
  clock:EnableMouse(false)
  clock:SetScript("OnUpdate", function(_, elapsed)
    acc = acc + elapsed

    if acc < RATE then return end

    local dt = min(acc, 0.05)

    acc = 0
    tick(dt)
  end)
end

local function layout()
  local main, base, left, top, inner, k = state.main, state.base, state.left, state.top, state.inner, state.k
  local first, second = inner * 512 / 1024, inner * 64 / 1024

  for side = 1, 2 do
    for part = 1, 2 do
      for copy = 1, 2 do
        local texture = lights[side][part][copy]

        texture:SetTexture(base .. LIGHTS[side][part])
        texture:ClearAllPoints()
        texture:SetPoint("TOPLEFT", main, "TOPLEFT", left, part == 1 and -top or -top - first)
        texture:SetSize(inner, part == 1 and first or second)
        texture:Show()
      end
    end
  end

  velvet:place(left, top, k)
  brass:place(left, top, k)

  for _, mote in ipairs(motes) do mote.shown = false end
end

function SettingsAmbience.show(main, base, left, top, inner)
  state.main, state.base, state.left, state.top, state.inner, state.k = main, base, left, top, inner, inner / WIDTH

  if not clock then build(main) end

  layout()
  idle = nil
  acc = 0
  clock:Show()
end

function SettingsAmbience.hide()
  if not clock then return end

  clock:Hide()

  for side = 1, 2 do
    for part = 1, 2 do
      for copy = 1, 2 do lights[side][part][copy]:Hide() end
    end
  end

  douse()
end
