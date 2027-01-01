local EbonAPI = _G.EbonAPI

local QueueAmbience = {}

EbonAPI.QueueAmbience = QueueAmbience

local sqrt = math.sqrt
local floor, min, max, sin, cos, random, abs = math.floor, math.min, math.max, math.sin, math.cos, math.random, math.abs
local PI, TWO_PI = math.pi, 2 * math.pi
local GetTime, pairs, type = GetTime, pairs, type
local unpackNumbers = EbonAPI.Lib.unpackNumbers

local kit = EbonAPI.LivingPage.kit

local RATE = 1 / 30
local POOL = 16
local GEM_REACH = 109
local STRETCH, BIG = 1.15, 1.5
local SPEED, SPREAD = 200, 0.1
local FADE = 2.6
local RISE, FALL, HOLD = 4, 1.3, 0.5
local PULSE_FALL, HUB_FALL = 2, 1.2
local PENDING_MAX = 12
local GAP_MIN, GAP_MAX = 0.08, 0.5
local FLOOR = 0.003
local GATE2 = 9
local LIGHT_STEPS, GEM_STEPS, GROUP_STEPS = 32, 64, 100
local GEM_HALF = sqrt((GEM_REACH * STRETCH) ^ 2 + GEM_REACH ^ 2)
local TEXC = 1e-4
local EMPTY = {}

local state = {}
local ground = {}
local lightTex = {}
local groups, order, orderCount = {}, {}, 0
local routeList, routeCount = {}, 0
local upList, upCount, leftList, leftCount = {}, 0, {}, 0
local UP_CHANCE = 0.4
local clock, built, shown, awake

local gem = {}
local gRoute, gS, gDir, gSpeed, gState, gFade, gPhase, gBig, gAlpha = {}, {}, {}, {}, {}, {}, {}, {}, {}
local memoGem = {}
local lightX, lightY, lightA = {}, {}, {}
local lightR, lightU, lightV, lightAt = {}, {}, {}, {}
local spriteSlot, weight, stamp = {}, {}, {}
local curList, curCount, prevList, prevCount = {}, 0, {}, 0
local glowDirty, passNo = false, 0
local NEAR, REACH = 62, 158
local lightAcc, pulsing = 0, false
local rotated = {}
local corners = {}
local alive = 0
local pendSend, pendRecv, gap, spawnTimer, flip = 0, 0, GAP_MAX, 0, false
local lastSent, lastRecv, wantBig
local glow, hub, quiet = 0, 0, 0

local function group(name)
  local entry = groups[name]

  if not entry then
    orderCount = orderCount + 1
    entry = { name = name, textures = {}, count = 0, alpha = -1, pulse = 0, phase = orderCount * 1.3, shown = false }
    groups[name] = entry
    order[orderCount] = entry
  end
  return entry
end

local function unpackAll(owner)
  for key, value in pairs(owner) do
    if type(value) == "string" then owner[key] = unpackNumbers(value) end
  end
end

local function unpackData(Data)
  for _, route in pairs(Data.routes) do unpackAll(route) end

  unpackAll(Data.glow.sprites)

  for _, spots in pairs(Data.glow.byRoute) do unpackAll(spots) end
end

local function prepare()
  local Data = EbonAPI.QueueAmbienceData

  unpackData(Data)

  for id, route in pairs(Data.routes or EMPTY) do
    local points = route.x and #route.x or 0

    if points >= 2 and route.y and #route.y == points and route.r and #route.r == points and (route.step or 0) > 0 then
      route.points = points
      route.key = id
      route.len = route.len and route.len > 0 and route.len or (points - 1) * route.step
      routeCount = routeCount + 1
      routeList[routeCount] = route

      for _, stop in pairs(route.stops or EMPTY) do group(stop.k) end
    end
  end

  for id, route in pairs(Data.routes or EMPTY) do
    if route.points then
      if id == "envoi" or id == "traverse" then
        upCount = upCount + 1
        upList[upCount] = route
      else
        leftCount = leftCount + 1
        leftList[leftCount] = route
      end
    end
  end

  for _, light in pairs(Data.lights or EMPTY) do group(light.g) end
end

local function anyRoute()
  if upCount > 0 and (leftCount == 0 or random() < UP_CHANCE) then return upList[random(upCount)] end

  if leftCount > 0 then return leftList[random(leftCount)] end
  return routeList[random(routeCount)]
end

local function hideLight(index)
  lightX[index] = nil

  if lightR[index] then
    lightR[index] = nil
    glowDirty = true
  end
end

local function hideGem(index)
  hideLight(index)

  if memoGem[index].on then
    memoGem[index].on = false
    gem[index]:Hide()
  end
end

local function put(texture, memo, cx, cy, hw, hh, c)
  local left, top = state.left, state.top
  local x0, y0 = cx - hw, cy - hh
  local ax, ay = max(x0, left), max(y0, top)
  local bx, by = min(cx + hw, state.right), min(cy + hh, state.bottom)

  if bx <= ax or by <= ay then
    if memo.on then
      memo.on = false
      texture:Hide()
    end
    return false
  end

  local s0, s1, t0, t1 = (ax - x0) / (2 * hw), (bx - x0) / (2 * hw), (ay - y0) / (2 * hh), (by - y0) / (2 * hh)
  local w, h = bx - ax, by - ay
  local moved, resized = memo.ax ~= ax or memo.ay ~= ay, memo.w ~= w or memo.h ~= h
  local changed = false

  for corner = 1, 4 do
    local s, t = corner < 3 and s0 or s1, (corner == 1 or corner == 3) and t0 or t1
    local i = corner * 2 - 1
    corners[i] = (1 - t) * ((1 - s) * c[1] + s * c[5]) + t * ((1 - s) * c[3] + s * c[7])
    corners[i + 1] = (1 - t) * ((1 - s) * c[2] + s * c[6]) + t * ((1 - s) * c[4] + s * c[8])
  end

  for i = 1, 8 do
    if not memo[i] or abs(memo[i] - corners[i]) > TEXC then
      changed = true
      break
    end
  end

  if changed then
    for i = 1, 8 do memo[i] = corners[i] end

    texture:SetTexCoord(corners[1], corners[2], corners[3], corners[4], corners[5], corners[6], corners[7], corners[8])
  end

  if moved then
    memo.ax, memo.ay = ax, ay
    texture:SetPoint("TOPLEFT", state.win, "TOPLEFT", ax, -ay)
  end

  if resized then
    memo.w, memo.h = w, h
    texture:SetSize(w, h)
  end

  if not memo.on and not memo.hold then
    memo.on = true
    texture:Show()
  end
  return true
end

local function glowData()
  local data = EbonAPI.QueueAmbienceData.glow

  if data and data.files and data.sprites and data.byRoute then return data end
end

local function applySprite(data, id, weightSum)
  local a = floor(min(1, weightSum) * GEM_STEPS + 0.5) / GEM_STEPS
  local slot = spriteSlot[id]

  if a <= 0 then
    if slot and slot.on then
      slot.on = false
      slot.texture:Hide()
    end
    return
  end

  local sprites = data.sprites
  local left = sprites.l[id]

  if not left then return end

  if not slot then
    local texture = state.win:CreateTexture(nil, "ARTWORK")

    texture:SetBlendMode("ADD")
    texture:Hide()
    slot = {
      texture = texture, on = false, hold = true, fit = false,
      c = {
        left, sprites.t[id], left, sprites.b[id], sprites.r[id], sprites.t[id], sprites.r[id], sprites.b[id],
      },
    }
    spriteSlot[id] = slot
  end

  local k = state.k

  if slot.lk ~= k or slot.ll ~= state.left or slot.lt ~= state.top or slot.lr ~= state.right or slot.lb ~= state.bottom or slot.lx ~= state.ox or slot.ly ~= state.oy then
    slot.lk, slot.ll, slot.lt, slot.lr, slot.lb, slot.lx, slot.ly = k, state.left, state.top, state.right, state.bottom, state.ox, state.oy

    if not slot.file then
      slot.file = true
      slot.texture:SetTexture(state.dir .. data.files[sprites.a[id]])
    end

    local hw, hh = sprites.w[id] * k / 2, sprites.h[id] * k / 2

    slot.fit = put(slot.texture, slot, state.left + (sprites.x[id] - state.ox) * k + hw, state.top + (sprites.y[id] - state.oy) * k + hh, hw, hh, slot.c)
  end

  if slot.alpha ~= a then
    slot.alpha = a
    slot.texture:SetAlpha(a)
  end

  if slot.fit and not slot.on then
    slot.on = true
    slot.texture:Show()
  end
end

local function flushGlow()
  glowDirty = false
  passNo = passNo + 1
  curCount = 0

  local data = glowData()

  if data then
    local byRoute = data.byRoute

    for index = 1, POOL do
      local route = lightR[index]
      local spots = route and byRoute[route.key]

      if spots then
        local ids, at = spots[1], spots[2]
        local step, u, alpha = route.step, lightU[index], lightV[index]
        local reach = REACH / step
        local lo, hi = u - reach, u + reach
        local n = #ids
        local i = lightAt[index] or 1

        if i > n then i = n end

        if i < 1 then i = 1 end

        while i > 1 and at[i - 1] > lo do i = i - 1 end

        while i <= n and at[i] <= lo do i = i + 1 end

        lightAt[index] = i

        local comp = 1
        local a = i

        while a <= n and at[a] <= u do a = a + 1 end

        if a > 1 and a <= n then
          local cl, cr = at[a - 1], at[a]
          local span = cr - cl

          if span > 0 then
            local f = (u - cl) / span
            local dl = f * span * step
            local dr = span * step - dl
            local p = (1 - f) * (0.6 * max(0, 1 - dl / NEAR) + 0.4 * max(0, 1 - dl / REACH))
              + f * (0.6 * max(0, 1 - dr / NEAR) + 0.4 * max(0, 1 - dr / REACH))

            if p > 0 then comp = 1 / p end
          end
        end

        alpha = alpha * comp

        for j = i, n do
          local c = at[j]

          if c >= hi then break end

          local d = abs(c - u) * step
          local id = ids[j]

          if stamp[id] ~= passNo then
            stamp[id] = passNo
            weight[id] = 0
            curCount = curCount + 1
            curList[curCount] = id
          end

          weight[id] = weight[id] + alpha * (0.6 * max(0, 1 - d / NEAR) + 0.4 * max(0, 1 - d / REACH))
        end
      end
    end

    for n = 1, curCount do
      local id = curList[n]

      applySprite(data, id, weight[id])
    end
  end

  for n = 1, prevCount do
    local id = prevList[n]

    if stamp[id] ~= passNo then applySprite(nil, id, 0) end
  end

  curList, prevList = prevList, curList
  prevCount = curCount
end

local function placeLight(index, route, u, alpha)
  local data = glowData()
  local spots = data and route.key and data.byRoute[route.key]

  if not spots or #spots[1] < 1 then
    hideLight(index)
    return
  end

  lightR[index], lightU[index], lightV[index] = route, u, alpha
  glowDirty = true
end

local function paintGroup(entry)
  for index = 1, entry.count do
    local texture = entry.textures[index]

    if entry.shown and not texture.off then texture:Show() else texture:Hide() end
  end
end

local function showGroup(entry, on)
  if entry.shown == on then return end

  entry.shown = on
  paintGroup(entry)
end

local function rest()
  glow, hub, quiet, lightAcc, pulsing = 0, 0, 0, 0, false
  pendSend, pendRecv, alive, state.bigOut = 0, 0, 0, nil

  for index = 1, orderCount do
    local entry = order[index]

    entry.pulse, entry.alpha = 0, -1
    showGroup(entry, false)
  end

  for index = 1, POOL do
    gState[index] = 0
    hideGem(index)
  end

  if glowDirty then flushGlow() end

  if clock then clock:Hide() end

  awake = false
end

local function spawn(dir)
  for index = 1, math.max(1, math.ceil(POOL * kit.density())) do
    if gState[index] == 0 then
      local route = anyRoute()
      local big = wantBig and not state.bigOut

      if big then state.bigOut = index end

      gRoute[index], gDir[index], gState[index] = route, dir, 1
      gS[index] = dir > 0 and 0 or route.len
      gSpeed[index] = SPEED * (1 - SPREAD + random() * 2 * SPREAD)
      gFade[index], gPhase[index], gBig[index], gAlpha[index] = 1, random() * 6, big, -1
      alive, hub = alive + 1, 1
      return true
    end
  end
  return false
end

local function pulseStops(route, before, after)
  local stops = route.stops

  if not stops then return end

  for index = 1, #stops do
    local stop = stops[index]

    if before ~= stop.s and (before - stop.s) * (after - stop.s) <= 0 then group(stop.k).pulse = 1 end
  end
end

local function place(index)
  local route = gRoute[index]
  local at = gS[index] / route.step
  local last = route.points - 1

  if at > last then at = last end

  local base = floor(at)

  if base >= last then base = last - 1 end

  local part = at - base
  local first, second = base + 1, base + 2
  local xs, ys, vs, as, rs = route.x, route.y, route.v, route.a, route.r
  local x = xs[first] + (xs[second] - xs[first]) * part
  local y = ys[first] + (ys[second] - ys[first]) * part
  local alpha = gFade[index]
  local lightAlpha = floor(alpha * LIGHT_STEPS + 0.5) / LIGHT_STEPS

  if vs then alpha = alpha * (vs[first] + (vs[second] - vs[first]) * part) end

  if as then alpha = alpha * (as[first] + (as[second] - as[first]) * part) end

  if alpha < 0.01 then
    hideGem(index)
    return
  end

  alpha = floor(alpha * GEM_STEPS + 0.5) / GEM_STEPS

  local k = state.k * (gBig[index] and BIG or 1)
  local px, py = state.left + (x - state.ox) * state.k, state.top + (y - state.oy) * state.k

  if gAlpha[index] ~= alpha then
    gAlpha[index] = alpha
    gem[index]:SetAlpha(alpha)
  end

  local first_angle, second_angle = rs[first], rs[second]
  local turn = second_angle - first_angle

  if turn > PI then turn = turn - TWO_PI elseif turn < -PI then turn = turn + TWO_PI end

  local angle = first_angle + turn * part

  local ca, sa = cos(angle), sin(angle)

  if lightAlpha >= 0.01 and glowData() then
    if not lightX[index] or lightA[index] ~= lightAlpha or (px - lightX[index]) ^ 2 + (py - lightY[index]) ^ 2 > GATE2 then
      lightX[index], lightY[index], lightA[index] = px, py, lightAlpha
      placeLight(index, route, first + part, lightAlpha)
    end
  else
    hideLight(index)
  end

  if gDir[index] < 0 then
    angle = angle + PI
    ca, sa = cos(angle), sin(angle)
  end
  local half = GEM_HALF * k
  local scaleX, scaleY = 1 / (2 * GEM_REACH * STRETCH * k), 1 / (2 * GEM_REACH * k)

  for corner = 1, 4 do
    local dx, dy = corner < 3 and -half or half, (corner == 1 or corner == 3) and -half or half
    local i = corner * 2 - 1

    rotated[i] = 0.5 + (ca * dx + sa * dy) * scaleX
    rotated[i + 1] = 0.5 + (ca * dy - sa * dx) * scaleY
  end

  put(gem[index], memoGem[index], px, py, half, half, rotated)
end

local function moveGems(dt)
  for index = 1, POOL do
    local mode = gState[index]

    if mode == 1 then
      local route, dir = gRoute[index], gDir[index]
      local before = gS[index]
      local after = before + dir * gSpeed[index] * dt

      if dir > 0 and after >= route.len then
        after, gState[index] = route.len, 2
      elseif dir < 0 and after <= 0 then
        after, gState[index] = 0, 2
      end

      gS[index] = after
      pulseStops(route, before, after)
      place(index)
    elseif mode == 2 then
      gFade[index] = gFade[index] - dt * FADE

      if gFade[index] <= 0 then
        gState[index] = 0
        alive = alive - 1

        if state.bigOut == index then state.bigOut = nil end

        hideGem(index)
      else
        place(index)
      end
    end
  end

  if glowDirty then flushGlow() end
end

local function alphaOf(entry, t)
  local name = entry.name
  local phase = entry.phase

  if name == "steles" then
    return min(1, glow) * (0.86 + 0.14 * sin(t * 11 + phase) * sin(t * 4.3 + phase * 2))
  elseif entry.flat then
    return glow
  elseif name == "bloc" then
    return min(1, max(hub * 0.7, glow * 0.3))
  end
  return min(1, glow * 0.85 + entry.pulse * 0.45) * (0.92 + 0.08 * sin(t * 9 + phase) * sin(t * 3.7 + phase * 2))
end

local function moveLights(dt, t)
  local pulsing = false

  for index = 1, orderCount do
    local entry = order[index]

    if entry.pulse > 0 then
      entry.pulse = max(0, entry.pulse - dt * PULSE_FALL)
      pulsing = pulsing or entry.pulse > 0
    end

    if entry.count > 0 then
      local alpha = floor(alphaOf(entry, t) * GROUP_STEPS + 0.5) / GROUP_STEPS

      if alpha < 0.004 then
        alpha = 0
        showGroup(entry, false)
      else
        showGroup(entry, true)
      end

      if alpha ~= entry.alpha then
        entry.alpha = alpha

        for part = 1, entry.count do
          local texture = entry.textures[part]

          texture:SetAlpha(alpha * texture.base)
        end
      end
    end
  end
  return pulsing
end

local function births(dt)
  if pendSend + pendRecv == 0 then return end

  spawnTimer = spawnTimer - dt

  if spawnTimer > 0 then return end

  local dir

  if pendSend > 0 and (pendRecv == 0 or flip) then dir = 1 else dir = -1 end

  flip = not flip

  if spawn(dir) then
    if dir > 0 then pendSend = pendSend - 1 else pendRecv = pendRecv - 1 end

    spawnTimer = gap
  else
    spawnTimer = GAP_MIN
  end
end

local function tick(dt)
  if not kit.moving() then
    rest()
    return
  end

  births(dt)
  moveGems(dt)
  lightAcc = lightAcc + dt

  local busy = alive > 0 or pendSend + pendRecv > 0

  quiet = busy and 0 or quiet + dt

  if lightAcc < RATE then return end

  local step = lightAcc

  lightAcc = 0
  glow = kit.follow(glow, (busy or quiet < HOLD) and 1 or 0, step, (busy or quiet < HOLD) and RISE or FALL)
  hub = max(0, hub - step * HUB_FALL)
  pulsing = moveLights(step, GetTime())

  if not busy and quiet >= HOLD and glow < FLOOR and hub < FLOOR and not pulsing then rest() end
end

local function wake()
  if awake then return end

  awake = true
  clock.rewind()
  clock:Show()
end

local function build(win)
  for index = 1, 2 do
    ground[index] = win:CreateTexture(nil, "BORDER")
    ground[index]:Hide()
  end

  for index = 1, POOL do
    gem[index] = win:CreateTexture(nil, "ARTWORK")
    gem[index]:SetBlendMode("ADD")
    gem[index]:Hide()
    gState[index], memoGem[index] = 0, { on = false }
  end

  clock = kit.clock(win, tick, 0, "queue")
  clock:Hide()

  prepare()
  built = true
end

local function layoutGround(w, h, u0, u1, v0, v1)
  kit.groundPair(state.win, ground, state.base .. "1", state.base .. "2", state.left, state.top, w, h, { u0, u1, v0, v1 })
end

local function layoutLights()
  local lights = EbonAPI.QueueAmbienceData.lights or EMPTY
  local k, ox, oy, left, top = state.k, state.ox, state.oy, state.left, state.top
  local x1v, y1v = ox + state.visW, oy + state.visH

  for index = 1, #lights do
    local light = lights[index]
    local texture = lightTex[index]

    if not texture then
      local entry = group(light.g)

      texture = state.win:CreateTexture(nil, "ARTWORK")
      texture:SetBlendMode("ADD")
      texture:SetAlpha(0)
      texture:Hide()
      lightTex[index] = texture
      texture.base = light.a or 1

      if light.c then texture:SetVertexColor(light.c[1], light.c[2], light.c[3]) end

      entry.flat = light.g == "ambiance" or light.g == "hub"
      entry.count = entry.count + 1
      entry.textures[entry.count] = texture
    end

    local x0, y0 = max(light.x, ox), max(light.y, oy)
    local x1, y1 = min(light.x + light.w, x1v), min(light.y + light.h, y1v)

    texture:SetTexture(state.dir .. light.f)

    texture.off = x1 <= x0 or y1 <= y0

    if not texture.off then
      local l, r, t, b = light.l, light.r, light.t, light.b

      texture:SetTexCoord(
        l + (r - l) * (x0 - light.x) / light.w, l + (r - l) * (x1 - light.x) / light.w,
        t + (b - t) * (y0 - light.y) / light.h, t + (b - t) * (y1 - light.y) / light.h
      )
      texture:ClearAllPoints()
      texture:SetPoint("TOPLEFT", state.win, "TOPLEFT", left + (x0 - ox) * k, -(top + (y0 - oy) * k))
      texture:SetSize((x1 - x0) * k, (y1 - y0) * k)
    end
  end

  for index = 1, orderCount do paintGroup(order[index]) end
end

local function layout()
  local win = state.win
  local backdrop = win:GetBackdrop()
  local insets = backdrop and backdrop.insets or EMPTY
  local left, top = insets.left or 0, insets.top or 0
  local w = win:GetWidth() - left - (insets.right or 0)
  local h = win:GetHeight() - top - (insets.bottom or 0)

  if w <= 0 or h <= 0 then return end

  local Data = EbonAPI.QueueAmbienceData
  local k = max(w / Data.width, h / Data.height)
  local visW, visH = w / k, h / k

  state.k, state.left, state.top, state.visW, state.visH = k, left, top, visW, visH
  state.ox, state.oy = (Data.width - visW) / 2, (Data.height - visH) / 2
  state.right, state.bottom = left + w, top + h

  layoutGround(w, h, state.ox / Data.width, (state.ox + visW) / Data.width, state.oy / Data.height, (state.oy + visH) / Data.height)
  layoutLights()

  for index = 1, POOL do
    gAlpha[index], lightX[index] = -1, nil
    memoGem[index].w, memoGem[index].ax = -1, nil
  end

  for _, slot in pairs(spriteSlot) do slot.w, slot.ax, slot.lk = -1, nil, nil end
end

function QueueAmbience.show(win)
  local base = EbonAPI.DressTree.artPath("queue")

  if not base then
    QueueAmbience.hide()
    return
  end

  if not built then build(win) end

  state.win, state.base, state.dir = win, base, base:match("^(.*\\)") or ""
  lastSent, lastRecv = nil, nil
  shown = true
  rest()
  layout()

  for index = 1, POOL do
    gem[index]:SetTexture(state.dir .. "QueueGem")
  end
end

function QueueAmbience.hide()
  if not built then return end

  shown = false
  rest()
  ground[1]:Hide()
  ground[2]:Hide()
end

function QueueAmbience.resize()
  if shown then layout() end
end

function QueueAmbience.feed(sent, received, big)
  if not shown or routeCount == 0 then return end

  local oldSent, oldRecv = lastSent, lastRecv

  lastSent, lastRecv = sent, received

  if not oldSent or not kit.moving() then return end

  local doneSend, doneRecv = max(0, sent - oldSent), max(0, received - oldRecv)

  if doneSend + doneRecv == 0 then return end

  wantBig = big and true or false
  pendSend = min(PENDING_MAX, pendSend + doneSend)
  pendRecv = min(PENDING_MAX, pendRecv + doneRecv)
  gap = min(GAP_MAX, max(GAP_MIN, 1 / (pendSend + pendRecv)))
  spawnTimer = min(spawnTimer, 0)
  quiet = 0
  wake()
end
