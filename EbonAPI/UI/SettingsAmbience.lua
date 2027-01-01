local EbonAPI = _G.EbonAPI

EbonAPI.SettingsAmbienceData={brass={size={512,512},rings={{0,0.2063,0.3859,0.5391,0.6733,0.7943,0.906,1.0108,1.1106,1.2066,1.2999,1.3912,1.4813,1.5708,1.6603,1.7504,1.8417,1.935,2.031,2.1308,2.2356,2.3472,2.4683,2.6025,2.7557,2.9353,3.1416,3.3479,3.5275,3.6807,3.8149,3.9359,4.0476,4.1524,4.2522,4.3482,4.4415,4.5328,4.6229,4.7124,4.8019,4.892,4.9833,5.0766,5.1726,5.2723,5.3772,5.4888,5.6099,5.7441,5.8973,6.0769},{0,0.0892,0.1789,0.2698,0.3625,0.4579,0.5568,0.6604,0.7703,0.8887,1.0187,1.1647,1.332,1.5214,1.7172,1.8962,2.0522,2.1896,2.3133,2.4271,2.5337,2.6348,2.7318,2.8257,2.9174,3.0077,3.097,3.1861,3.2755,3.3658,3.4575,3.5514,3.6484,3.7495,3.856,3.9699,4.0936,4.231,4.387,4.566,4.7618,4.9512,5.1185,5.2645,5.3945,5.5129,5.6228,5.7264,5.8253,5.9206,6.0134,6.1043,6.194},{0,0.0898,0.1795,0.2693,0.359,0.4488,0.5386,0.6283,0.7181,0.8078,0.8976,0.9874,1.0771,1.1669,1.2566,1.3464,1.4362,1.5259,1.6157,1.7054,1.7952,1.885,1.9747,2.0645,2.1542,2.244,2.3338,2.4235,2.5133,2.603,2.6928,2.7826,2.8723,2.9621,3.0518,3.1416,3.2314,3.3211,3.4109,3.5006,3.5904,3.6802,3.7699,3.8597,3.9494,4.0392,4.129,4.2187,4.3085,4.3982,4.488,4.5777,4.6675,4.7573,4.847,4.9368,5.0265,5.1163,5.2061,5.2958,5.3856,5.4753,5.5651,5.6549,5.7446,5.8344,5.9241,6.0139,6.1037,6.1934}},knots={2,308,27,29,101,50,2,2,28,30,100,54,34,2,30,30,97,58,33,308,29,29,94,61,68,2,29,30,90,63,101,2,30,30,85,65,135,2,30,30,81,66,169,2,30,30,77,68,203,2,30,30,72,69,237,2,30,30,68,70,271,2,30,30,63,70,305,2,30,30,59,71,339,2,30,30,54,71,373,2,29,30,50,71,406,2,30,30,45,71,440,2,30,30,40,71,474,2,30,30,36,70,2,36,30,30,31,70,36,36,30,30,27,69,70,36,30,30,22,68,104,36,30,30,18,66,138,36,30,30,14,65,172,36,29,30,10,63,66,308,29,29,6,61,205,36,30,30,2,58,239,36,29,30,0,54,99,308,28,29,0,50,272,36,29,30,0,45,305,36,30,30,2,41,131,308,29,29,6,39,339,36,29,30,10,36,372,36,30,30,14,34,406,36,30,30,18,33,440,36,30,30,22,31,474,36,30,30,27,30,2,70,30,30,31,29,36,70,30,30,36,29,70,70,30,30,40,28,104,70,30,30,45,28,138,70,29,30,50,28,171,70,30,30,54,28,205,70,30,30,59,28,239,70,30,30,63,29,273,70,30,30,68,29,307,70,30,30,72,30,341,70,30,30,77,31,375,70,30,30,81,33,409,70,30,30,85,34,443,70,29,30,90,36,164,308,29,29,94,39,476,70,30,30,97,41,2,104,28,30,100,45,197,308,29,29,73,50,34,104,29,30,73,54,67,104,30,30,72,59,101,104,30,30,72,63,135,104,30,30,71,68,169,104,30,30,70,72,230,308,30,29,69,77,203,104,30,30,68,81,237,104,30,30,66,85,271,104,30,30,64,89,305,104,30,30,62,93,264,308,30,29,59,97,298,308,30,29,55,99,239,374,30,27,51,101,35,374,30,28,46,100,339,104,30,30,42,98,373,104,30,30,39,95,407,104,30,30,36,91,441,104,30,30,34,87,475,104,30,30,32,83,2,138,30,30,31,79,36,138,30,30,29,74,70,138,30,30,28,70,104,138,30,30,28,65,138,138,30,30,27,61,172,138,30,30,27,56,206,138,29,30,27,52,239,138,29,30,27,47,272,138,30,30,27,43,306,138,30,30,27,38,340,138,30,30,28,34,374,138,30,30,28,29,408,138,30,30,29,25,442,138,30,30,31,20,476,138,30,30,32,16,2,172,30,30,34,12,36,172,30,30,36,8,70,172,30,30,39,4,104,172,30,30,42,1,332,308,30,29,46,0,69,374,30,28,51,0,138,172,30,30,55,0,366,308,30,29,59,3,172,172,30,30,62,6,206,172,30,30,64,10,240,172,30,30,66,14,274,172,30,30,68,18,400,308,30,29,69,23,308,172,30,30,70,27,342,172,30,30,71,31,376,172,30,30,72,36,410,172,30,30,72,40,444,172,29,30,73,45,434,308,27,29,101,50,477,172,27,30,101,54,2,206,28,30,100,59,34,206,29,30,99,63,465,308,29,29,98,68,67,206,30,30,96,72,101,206,29,30,94,76,134,206,30,30,91,80,168,206,30,30,88,83,2,341,30,29,85,87,36,341,30,29,81,90,202,206,30,30,78,92,236,206,30,30,74,95,270,206,30,30,70,97,304,206,30,30,65,98,70,341,30,29,61,99,103,374,30,28,56,100,273,374,30,27,52,101,307,374,30,27,47,101,137,374,30,28,43,100,104,341,30,29,38,99,338,206,30,30,34,98,372,206,30,30,29,97,406,206,30,30,25,95,440,206,30,30,21,92,138,341,30,29,18,90,172,341,30,29,14,87,474,206,30,30,11,83,2,240,30,30,8,80,36,240,29,30,6,76,69,240,30,30,3,72,206,341,29,29,2,68,103,240,30,30,0,63,137,240,29,30,0,59,170,240,28,30,0,54,239,341,28,29,0,50,202,240,28,30,0,45,234,240,29,30,0,40,267,240,30,30,0,36,271,341,29,29,2,32,301,240,30,30,3,27,335,240,29,30,6,23,368,240,30,30,8,19,402,240,30,30,11,16,304,341,30,29,14,13,338,341,30,29,18,10,436,240,30,30,21,7,470,240,30,30,25,4,2,274,30,30,29,2,36,274,30,30,34,1,70,274,30,30,38,0,372,341,30,29,43,0,171,374,30,28,47,0,205,374,30,28,52,0,406,341,30,29,56,0,104,274,30,30,61,0,138,274,30,30,65,1,172,274,30,30,70,2,206,274,30,30,74,4,240,274,30,30,78,7,440,341,30,29,81,10,474,341,30,29,85,13,274,274,30,30,88,16,308,274,30,30,91,19,342,274,29,30,94,23,375,274,30,30,96,27,2,374,29,29,98,32,409,274,29,30,99,36,442,274,28,30,100,40,474,274,27,30,101,45}}}
EbonAPI.SettingsAmbienceData.velvet={files={"VelvetNode1"},n=18,u={0,0.2,0.4,0.6,0.8,1,1.2,1.4,1.6,1.8,2,2.25,2.5,2.75,3,3.3333,3.6667,4},len={27.53,27.53,27.53,27.53,27.53,30.08,30.08,30.08,30.08,30.08,31.25,31.25,31.25,31.25,27.49,27.49,27.49},gamma=0.5,sprites={{a=1,l=0.70605,r=0.74072,t=0,b=0.30078,x=164,y=-4,w=72,h=78},{a=1,l=0.1875,r=0.229,t=0,b=0.41016,x=150,y=-4,w=86,h=106},{a=1,l=0.14453,r=0.18701,t=0,b=0.41016,x=148,y=-4,w=88,h=106},{a=1,l=0.0498,r=0.09814,t=0,b=0.41016,x=136,y=-4,w=100,h=106},{a=1,l=0.09863,r=0.14404,t=0,b=0.41016,x=136,y=-4,w=94,h=106},{a=1,l=0.59668,r=0.62744,t=0,b=0.39453,x=132,y=0,w=64,h=102},{a=1,l=0,r=0.04932,t=0,b=0.51172,x=66,y=40,w=102,h=132},{a=1,l=0.62793,r=0.67725,t=0,b=0.37109,x=64,y=92,w=102,h=96},{a=1,l=0.85645,r=0.86572,t=0,b=0.12109,x=56,y=160,w=20,h=32},{a=1,l=0.86621,r=0.87158,t=0,b=0.09766,x=64,y=162,w=12,h=26},{a=1,l=0.88379,r=0.88818,t=0,b=0.03516,x=64,y=178,w=10,h=10},{},{},{},{},{},{},{},{a=1,l=0.74121,r=0.77588,t=0,b=0.30078,x=164,y=-4,w=72,h=78},{a=1,l=0.22949,r=0.271,t=0,b=0.41016,x=150,y=-4,w=86,h=106},{a=1,l=0.27148,r=0.31299,t=0,b=0.41016,x=150,y=-4,w=86,h=106},{a=1,l=0.31348,r=0.35498,t=0,b=0.41016,x=150,y=-4,w=86,h=106},{a=1,l=0.43945,r=0.47998,t=0,b=0.41016,x=150,y=-4,w=84,h=106},{a=1,l=0.56152,r=0.59619,t=0,b=0.40234,x=136,y=-2,w=72,h=104},{a=1,l=0.81152,r=0.8335,t=0,b=0.16016,x=150,y=60,w=46,h=42},{a=1,l=0.87207,r=0.87744,t=0,b=0.03516,x=156,y=92,w=12,h=10},{},{},{},{},{},{},{},{},{},{},{a=1,l=0.77637,r=0.81104,t=0,b=0.30078,x=164,y=-4,w=72,h=78},{a=1,l=0.52148,r=0.56104,t=0,b=0.41016,x=154,y=-4,w=82,h=106},{a=1,l=0.35547,r=0.39697,t=0,b=0.41016,x=150,y=-4,w=86,h=106},{a=1,l=0.39746,r=0.43896,t=0,b=0.41016,x=150,y=-4,w=86,h=106},{a=1,l=0.48047,r=0.521,t=0,b=0.41016,x=150,y=-4,w=84,h=106},{a=1,l=0.67773,r=0.70557,t=0,b=0.36328,x=150,y=8,w=58,h=94},{a=1,l=0.83398,r=0.85596,t=0,b=0.16016,x=154,y=60,w=46,h=42},{a=1,l=0.87793,r=0.8833,t=0,b=0.03516,x=156,y=92,w=12,h=10},{},{},{},{},{},{},{},{},{},{}}}

local SettingsAmbience = {}

EbonAPI.SettingsAmbience = SettingsAmbience

local ipairs, pairs = ipairs, pairs
local min, max, sin, cos, sqrt, floor, random, pi, ceil = math.min, math.max, math.sin, math.cos, math.sqrt, math.floor, math.random, math.pi, math.ceil
local GetTime = GetTime

local RATE = 1 / 30
local DIV = 0.919
local WIDTH, HEIGHT = 1024, 576
local MOTES = 34
local CANDLE_X, CANDLE_Y = 560, -40
local LONG = 120 / DIV
local TINT = { 1, 0.886, 0.706 }
local PATH = { { 230, 8 }, { 150, 120 }, { 95, 260 }, { 60, 380 }, { 40, 460 } }
local LIGHTS = { { "LightG1", "LightG2" }, { "LightD1", "LightD2" } }

local BRASS = EbonAPI.SettingsAmbienceData.brass
local BRASS_X, BRASS_Y, BRASS_SPAN, BRASS_TEXELS, BRASS_STEPS = 915, 379, 100, 128, 64
local TWO_PI = 2 * pi
local VELVET_STEP = 64
local MOTE_ALPHA_STEP, MOTE_PIXEL_STEP = 64, 10
local LIGHT_STEP = 64

local kit = EbonAPI.LivingPage.kit

local state = {}
local lights, pool, clock, velvetData
local motes = {}
local gust
local flTarget, flNow, swTarget, swNow = 0.8, 0.8, 0.5, 0.5
local idle = nil
local brassGain, brassLay
local brassKnots, brassRings, brassTurns = {}, {}, { 0, 0, 0 }
local velvetTex, velvetLast, velvetStamp = {}, {}, {}
local velvetLive, velvetPass = {}, 0
local velvetIds, velvetVals = { 0, 0, 0, 0 }, { 0, 0, 0, 0 }
local lightQ = {}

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

local function stepLight(slot, side, copy, alpha)
  local q = floor(alpha * LIGHT_STEP + 0.5)

  if lightQ[slot] == q then return end

  lightQ[slot] = q
  alpha = q / LIGHT_STEP
  lights[side][1][copy]:SetAlpha(alpha)
  lights[side][2][copy]:SetAlpha(alpha)
end

local function setLights(first, second, boost, layer)
  for side = 1, 2 do
    stepLight(side * 2 - 1, side, 1, side == 1 and first or second)
    stepLight(side * 2, side, 2, layer == side and boost or 0)
  end
end

local function velvetProfile(r)
  if r >= 1 then return 0 end

  if r <= 0.6 then return 1 - r / 0.6 * 0.55 end

  return 0.45 * (1 - r) / 0.4
end

local function velvetWeights(u, bend)
  local data = velvetData
  local n, nodes = data.n, data.u
  local k = 1

  while k < n - 1 and nodes[k + 1] <= u do k = k + 1 end

  local f = max(0, min(1, (u - nodes[k]) / (nodes[k + 1] - nodes[k])))
  local t = max(0, min(2, bend / 20 + 1))
  local l = min(1, floor(t))
  local g = t - l
  local ds = data.len[k]
  local sp = 20 * sin(pi * u / (#PATH - 1))
  local across = LONG * 0.38
  local pu = (1 - f) * velvetProfile(f * ds / LONG) + f * velvetProfile((1 - f) * ds / LONG)
  local pl = (1 - g) * velvetProfile(g * sp / across) + g * velvetProfile((1 - g) * sp / across)
  local comp = (pu * pl) ^ -data.gamma
  local count = 0

  for dk = 0, 1 do
    local wk = dk == 0 and 1 - f or f

    for dl = 0, 1 do
      local wl = dl == 0 and 1 - g or g
      local a = floor(min(1, wk * wl * comp) * VELVET_STEP + 0.5)

      if a > 0 then
        count = count + 1
        velvetIds[count] = (l + dl) * n + k + dk
        velvetVals[count] = a
      end
    end
  end

  return count
end

local function velvetRest()
  for id in pairs(velvetLive) do
    velvetLive[id] = nil
    velvetLast[id] = 0
    velvetTex[id]:Hide()
  end
end

local function stepKnot(id, weight)
  local knot = brassKnots[id]
  local q = floor(weight * brassGain * BRASS_STEPS + 0.5)

  if q == knot.q then return end

  knot.q = q

  if q <= 0 then
    if knot.on then
      knot.on = false
      knot.texture:Hide()
    end
  else
    knot.texture:SetAlpha(q / BRASS_STEPS)

    if not knot.on then
      knot.on = true
      knot.texture:Show()
    end
  end
end

local function moveRing(ring, turn)
  local angles, count, cursor = ring.angles, ring.count, ring.cursor
  local theta = turn - floor(turn / TWO_PI) * TWO_PI

  if theta < angles[cursor] then cursor = 1 end

  while cursor < count and theta >= angles[cursor + 1] do cursor = cursor + 1 end

  ring.cursor = cursor

  local from = angles[cursor]
  local fraction = (theta - from) / ((angles[cursor + 1] or TWO_PI) - from)
  local first, second = ring.first + cursor, ring.first + cursor % count + 1

  if ring.a and ring.a ~= first and ring.a ~= second then stepKnot(ring.a, 0) end
  if ring.b and ring.b ~= first and ring.b ~= second then stepKnot(ring.b, 0) end

  ring.a, ring.b = first, second
  stepKnot(first, 1 - fraction)
  stepKnot(second, fraction)
end

local function moveSphere(t, fl)
  local angle = t * 0.35

  brassGain = min(1, floor(0.85 * max(0, fl) * 100 + 0.5) / 100)
  brassTurns[1], brassTurns[2], brassTurns[3] = angle, angle * 1.3 + 2.1, angle * 0.8 + 4.2

  for ring = 1, 3 do moveRing(brassRings[ring], brassTurns[ring]) end
end

local function douseBrass()
  for id = 1, #brassKnots do
    local knot = brassKnots[id]

    if knot.on then
      knot.on = false
      knot.texture:Hide()
    end

    knot.q = 0
  end

  for ring = 1, 3 do brassRings[ring].a, brassRings[ring].b = nil, nil end
end

local function douse()
  velvetRest()
  douseBrass()
  kit.quench(pool)

  for _, mote in ipairs(motes) do
    mote.shown = false
    mote.px, mote.py, mote.pa = nil, nil, nil
  end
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

local function moveVelvet(t)
  if not gust or t > gust.stop + gust.rest then
    gust = {
      start = t, stop = t + 6.5 + random() * 4, rest = 1.5 + random() * 5,
      peak = 0.45 + random() * 0.35, bend = (random() - 0.5) * 40,
    }
  end

  if t > gust.stop then
    velvetRest()

    return
  end

  local part = (t - gust.start) / (gust.stop - gust.start)
  local eased = part * part * (3 - 2 * part)
  local gain = floor(min(1, gust.peak * sin(pi * eased) * (0.85 + 0.15 * sin(t * 1000 / 310))) * VELVET_STEP + 0.5)

  if gain <= 0 then
    velvetRest()

    return
  end

  local count = velvetWeights(eased * (#PATH - 1), gust.bend)

  velvetPass = velvetPass + 1

  for index = 1, count do
    local id = velvetIds[index]
    local q = floor(velvetVals[index] * gain / VELVET_STEP + 0.5)
    local texture = velvetTex[id]

    if texture and q > 0 then
      velvetStamp[id] = velvetPass

      if velvetLast[id] ~= q then
        velvetLast[id] = q
        texture:SetAlpha(q / VELVET_STEP)
      end

      if not velvetLive[id] then
        velvetLive[id] = true
        texture:Show()
      end
    end
  end

  for id in pairs(velvetLive) do
    if velvetStamp[id] ~= velvetPass then
      velvetLive[id] = nil
      velvetLast[id] = 0
      velvetTex[id]:Hide()
    end
  end
end

local function moveMotes(dt, t, fl)
  local flow = pi / 2 + 0.22 * sin(t * 0.05) + 0.1 * sin(t * 0.13 + 1)
  local k, left, top = state.k, state.left, state.top

  local limit = max(1, ceil(MOTES * kit.density()))

  for index, mote in ipairs(motes) do
    local texture = pool[index].texture
    if index > limit then
      if mote.shown then
        texture:Hide()
        mote.shown = false
        mote.px, mote.py, mote.pa = nil, nil, nil
      end
    else
      local direction = flow + mote.side + 0.38 * sin(t * mote.rate + mote.phase) + 0.18 * sin(t * mote.rate * 2.3 + mote.phase * 2)

      mote.x = mote.x + cos(direction) * mote.speed * dt
      mote.y = mote.y + sin(direction) * mote.speed * dt
      mote.run = mote.run + mote.speed * dt
      mote.age = mote.age + dt

      local remaining = mote.reach - mote.run

      if remaining <= 0 or mote.y > state.high - 8 / DIV or mote.x < 4 / DIV or mote.x > WIDTH - 4 / DIV then
        spawn(mote)
        texture:Hide()
        mote.shown = false
        mote.px, mote.py, mote.pa = nil, nil, nil
      else
        local birth = min(1, mote.age / 1.2)
        local death = min(1, remaining / (mote.reach * 0.25))
        local dx, dy = mote.x - CANDLE_X, mote.y - CANDLE_Y
        local near = max(0, 1 - sqrt(dx * dx + dy * dy) * DIV / 700)

        local px = floor((left + mote.x * k) * MOTE_PIXEL_STEP + 0.5)
        local py = floor((-top - mote.y * k) * MOTE_PIXEL_STEP + 0.5)

        if mote.px ~= px or mote.py ~= py then
          mote.px, mote.py = px, py
          texture:SetPoint("CENTER", state.main, "TOPLEFT", px / MOTE_PIXEL_STEP, py / MOTE_PIXEL_STEP)
        end

        local pa = floor(max(0, min(1, (0.22 + 0.45 * near) * birth * death * fl)) * MOTE_ALPHA_STEP + 0.5)

        if mote.pa ~= pa then
          mote.pa = pa
          texture:SetVertexColor(TINT[1], TINT[2], TINT[3], pa / MOTE_ALPHA_STEP)
        end

        if not mote.shown then
          texture:SetSize(mote.size * 4 * k, mote.size * 4 * k)
          texture:Show()
          mote.shown = true
        end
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
  if state.high >= BRASS_Y + BRASS_SPAN then moveSphere(t, fl) end

  moveVelvet(t)
  moveMotes(dt, t, fl)
end

local function buildVelvet(main)
  local data = EbonAPI.SettingsAmbienceData.velvet

  velvetData = data

  for id, sprite in ipairs(data.sprites) do
    if sprite.a then
      local texture = main:CreateTexture(nil, "ARTWORK")

      texture:SetTexture(state.base .. data.files[sprite.a])
      texture:SetBlendMode("ADD")
      texture:SetTexCoord(sprite.l, sprite.r, sprite.t, sprite.b)
      texture:Hide()
      velvetTex[id] = texture
      velvetLast[id] = 0
    end
  end
end

local function buildBrass(main)
  local width, height = BRASS.size[1], BRASS.size[2]
  local file, list, unit, id = state.base .. "BrassKnots", BRASS.knots, BRASS_SPAN / BRASS_TEXELS, 0

  for ring = 1, 3 do
    local angles = BRASS.rings[ring]

    brassRings[ring] = { angles = angles, count = #angles, first = id, cursor = 1 }

    for _ = 1, #angles do
      local o = id * 6
      local x, y, w, h = list[o + 1], list[o + 2], list[o + 3], list[o + 4]
      local texture = main:CreateTexture(nil, "ARTWORK")

      texture:SetTexture(file)
      texture:SetBlendMode("ADD")
      texture:SetTexCoord(x / width, (x + w - 0.5) / width, y / height, (y + h - 0.5) / height)
      texture:Hide()
      id = id + 1
      brassKnots[id] = { texture = texture, x = list[o + 5] * unit, y = list[o + 6] * unit, w = (w - 0.5) * unit, h = (h - 0.5) * unit, q = 0, on = false }
    end
  end
end

local function build(main)
  lights = {}

  for side = 1, 2 do
    lights[side] = {}

    for part = 1, 2 do
      lights[side][part] = {}

      for copy = 1, 2 do
        local texture = main:CreateTexture(nil, "ARTWORK")

        texture:SetBlendMode("ADD")
        texture:SetTexCoord(0, 1, 0, 1)
        lights[side][part][copy] = texture
      end
    end
  end

  buildVelvet(main)
  buildBrass(main)
  pool = kit.sparks(main, MOTES, "ARTWORK")

  for index = 1, MOTES do
    local mote = spawn({})
    local part = random() * 0.8

    mote.x = mote.x - sin(mote.side) * mote.reach * part
    mote.y = mote.y + cos(mote.side) * mote.reach * part
    mote.run, mote.age = mote.reach * part, 9
    motes[index] = mote
  end

  clock = kit.clock(main, tick, RATE, "settings")
end

local function layoutVelvet(main, left, top, k)
  for id, texture in pairs(velvetTex) do
    local sprite = velvetData.sprites[id]

    texture:ClearAllPoints()
    texture:SetPoint("TOPLEFT", main, "TOPLEFT", left + sprite.x * k, -top - sprite.y * k)
    texture:SetSize(sprite.w * k, sprite.h * k)
  end
end

local function layoutBrass(main, left, top, k)
  if brassLay and brassLay[1] == left and brassLay[2] == top and brassLay[3] == k then return end

  brassLay = { left, top, k }

  for id = 1, #brassKnots do
    local knot = brassKnots[id]

    knot.texture:ClearAllPoints()
    knot.texture:SetPoint("TOPLEFT", main, "TOPLEFT", left + (BRASS_X + knot.x) * k, -top - (BRASS_Y + knot.y) * k)
    knot.texture:SetSize(knot.w * k, knot.h * k)
  end
end

local function layout()
  local main, base, left, top, inner, k = state.main, state.base, state.left, state.top, state.inner, state.k

  for side = 1, 2 do
    for copy = 1, 2 do
      kit.groundPair(main, { lights[side][1][copy], lights[side][2][copy] }, base .. LIGHTS[side][1], base .. LIGHTS[side][2], left, top, inner, state.tall, state.crop)
    end
  end

  layoutVelvet(main, left, top, k)
  layoutBrass(main, left, top, k)

  for _, mote in ipairs(motes) do
    mote.shown = false
    mote.px, mote.py, mote.pa = nil, nil, nil
  end
end

function SettingsAmbience.show(main, base, left, top, inner, tall, crop)
  state.main, state.base, state.left, state.top, state.inner, state.k = main, base, left, top, inner, inner / WIDTH
  state.tall, state.crop, state.high = tall, crop, tall and tall / state.k or HEIGHT

  if not clock then build(main) end

  layout()
  douseBrass()
  idle = nil
  clock.rewind()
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
