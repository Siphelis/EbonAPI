local EbonAPI = _G.EbonAPI

local LivingPage = EbonAPI.LivingPage
local kit = LivingPage.kit
local listen = LivingPage.listen

local type, rawget, tonumber, _G, unpack = type, rawget, tonumber, _G, unpack
local floor, min, max, exp, sin, sqrt, random = math.floor, math.min, math.max, math.exp, math.sin, math.sqrt, math.random
local byte = string.byte
local GetTime = GetTime

local K = 1024 / 1672
local STEP = 64
local BASE = 0.06
local HOLD = 1.4
local STABLE = 0.13
local IDLE = 1 / 15
local BUSY = 1 / 30
local RIPPLES, GLINTS, FRONTS = 24, 24, 4
local TAIL = 650 * K
local PACK = 65

local BRONZE = { 1, 0.66, 0.34 }
local COMMON = { 1, 0.78, 0.52 }
local TONES = { [0] = COMMON, [1] = COMMON, [2] = { 0.35, 0.62, 1 }, [3] = { 0.78, 0.42, 1 }, [4] = BRONZE }
local HEX = { ffffff = 0, ["19ff19"] = 1, ["0066ff"] = 2, cc66ff = 3 }
local INK = { 1, 0.85, 0.6 }
local SPARK = { 1, 0.8, 0.55 }
local arrive = { 1, 1, 1 }

local MYRUN = "ProjectEbonholdEchoJournalMyRunScroll"
local SEARCH = "ProjectEbonholdEchoJournalSearchBox"
local FILTER = "ProjectEbonholdEchoJournalFilterButton"

local S
local count, glintCount, cols, rows, size, width, height = 0, 0, 0, 0, 16, 1024, 512
local texture, nodeX, nodeY, phaseA, phaseB, packed, grid = {}, {}, {}, {}, {}, {}, {}
local columns = {}
local lightR, lightG, lightB, glintNodes = {}, {}, {}, {}
local ripples, glints, fronts = {}, {}, {}
local amb, ambTarget = { unpack(BRONZE) }, { unpack(BRONZE) }
local stir, phase, lastAct, nextGlint = 0, 0, -9, 0
local hovered, pending, pendingAt
local lastFilter
local still
local fixed = {}
local adopted = setmetatable({}, { __mode = "k" })

local function drain(list, n)
  for index = 1, n do
    list[index] = list[index] or {}
    list[index].on = false
  end
end

local function tint(to, from)
  to[1], to[2], to[3] = from[1], from[2], from[3]
end

drain(ripples, RIPPLES)
drain(glints, GLINTS)
drain(fronts, FRONTS)

local function anyOn(list, n)
  for index = 1, n do
    if list[index].on then return true end
  end

  return false
end

local function live()
  return S and kit.moving() and S.frame:IsVisible()
end

local function hurry()
  if S.clock.rate > BUSY then S.clock.rate = BUSY end
end

local function paint(index, r, g, b)
  if r > 1 then r = 1 end
  if g > 1 then g = 1 end
  if b > 1 then b = 1 end

  local qr, qg, qb = floor(r * STEP + 0.5), floor(g * STEP + 0.5), floor(b * STEP + 0.5)
  local key = (qr * PACK + qg) * PACK + qb

  if key ~= packed[index] then
    packed[index] = key
    texture[index]:SetVertexColor(qr / STEP, qg / STEP, qb / STEP, 1)
  end
end

local function ripple(x, y, color, amp, speed, span, life, echo)
  local now = GetTime()
  local slot = 1
  local oldest = now

  for index = 1, math.max(1, math.ceil(RIPPLES * kit.density())) do
    local item = ripples[index]

    if not item.on then
      slot = index
      break
    end

    if item.t < oldest then oldest, slot = item.t, index end
  end

  local function put(at, px, py, a)
    local item = ripples[at]

    item.on, item.x, item.y, item.t, item.a = true, px, py, now, a
    item.speed, item.span, item.life = speed * K, span * K, life
    item.r, item.g, item.b = color[1], color[2], color[3]
  end

  put(slot, x, y, amp)
  lastAct = now

  if echo then
    local used = 0

    for index = 1, RIPPLES do
      if not ripples[index].on then
        used = used + 1
        if used == 1 then put(index, -x, y, amp * 0.5) end
        if used == 2 then put(index, 2 * width - x, y, amp * 0.5) end
        if used == 3 then put(index, x, -y, amp * 0.5) end
        if used == 4 then put(index, x, 2 * height - y, amp * 0.5) end
      end
    end
  end

  hurry()
end

local function launch(x, color, tx, ty)
  for index = 1, FRONTS do
    local item = fronts[index]

    if not item.on then
      item.on, item.x, item.t, item.fired = true, x, GetTime(), false
      item.r, item.g, item.b, item.tx, item.ty = color[1], color[2], color[3], tx, ty

      return
    end
  end
end

local function toCanvas(px, py, scale)
  local frame = S.frame
  local left, top, w, h = frame:GetLeft(), frame:GetTop(), frame:GetWidth(), frame:GetHeight()

  if not (px and py and left and top and w and h and w > 0 and h > 0) then return end

  local ratio = scale / frame:GetEffectiveScale()

  return (px * ratio - left) / w * width, (top - py * ratio) / h * height
end

local function centerOf(region, owner)
  local px, py = region:GetCenter()

  return toCanvas(px, py, owner:GetEffectiveScale())
end

local function toneOf(button)
  local data = button.perkData
  local quality = type(data) == "table" and tonumber(data.quality) or 0

  return TONES[quality] or COMMON
end

local function onEnter(button)
  if not live() then return end

  hovered, pending, pendingAt = button, button, GetTime()
  hurry()
end

local function onLeave(button)
  if hovered == button then hovered, pending = nil, nil end
end

local function onClick(button)
  if not live() or type(button.iconBase) ~= "table" then return end

  local x, y = centerOf(button.iconBase, button)

  if not x then return end

  local color = toneOf(button)
  local run = rawget(_G, MYRUN)
  local tx, ty

  if run and run:IsVisible() and button.ebonapiRunTile ~= true then
    tx, ty = toCanvas(run:GetRight(), run:GetTop(), run:GetEffectiveScale())
  end

  ripple(x, y, color, 1.25, 760, 34, 1.7, true)

  if tx and tx < x then launch(x, color, tx, ty) end
end

local function onSearch(box)
  if not live() then return end

  local x, y = centerOf(box, box)

  if x then ripple(x, y, INK, 0.45, 600, 18, 0.9) end
end

local function onFilter(button, text)
  local same = text == lastFilter

  lastFilter = text

  if not live() or same then return end

  local red, green, blue, found = 0, 0, 0, 0

  if type(text) == "string" then
    for hex in text:gmatch("|cff(%x%x%x%x%x%x)") do
      local tone = TONES[HEX[hex:lower()]]

      if tone then
        red, green, blue, found = red + tone[1], green + tone[2], blue + tone[3], found + 1
      end
    end
  end

  if found > 0 then
    ambTarget[1], ambTarget[2], ambTarget[3] = red / found, green / found, blue / found
  else
    tint(ambTarget, BRONZE)
  end

  local x, y = centerOf(button, button)

  if x then
    launch(x, ambTarget, -1e9)
    ripple(x, y, ambTarget, 0.5, 500, 20, 1)
  end

  hurry()
end

local function hookFixed()
  local box = rawget(_G, SEARCH)

  if box and not fixed.box then
    fixed.box = true
    box:HookScript("OnTextChanged", onSearch)
  end

  local filter = rawget(_G, FILTER)

  if filter and not fixed.filter then
    fixed.filter = true
    hooksecurefunc(filter, "SetText", onFilter)
  end
end

function listen.adopt(button, scroll)
  if adopted[button] then return end

  adopted[button] = true
  button.ebonapiRunTile = scroll == MYRUN
  button:HookScript("OnEnter", onEnter)
  button:HookScript("OnLeave", onLeave)
  button:HookScript("OnHide", onLeave)
  button:HookScript("OnClick", onClick)
end

function listen.roll(delta)
  if not live() then return end

  stir = min(1, stir + (delta < 0 and -delta or delta) * 0.004)
  phase = phase + delta * 0.004

  if S.clock.rate > BUSY then S.clock.rate = BUSY end
end

function listen.build(sheet)
  S = sheet

  local data = EbonAPI.EchoResonanceData

  if type(data) ~= "table" or type(data.map) ~= "string" then return end

  size, cols, rows = data.s, data.cols, data.rows
  width, height = size * (cols - 1), size * (rows - 1)
  count, glintCount = 0, 0
  columns = {}

  local map = data.map

  for j = 0, rows - 1 do
    for i = 0, cols - 1 do
      local mark = byte(map, j * cols + i + 1)

      if mark and mark ~= 48 then
        local x, y = size * i, size * j
        local class = 1 + i % 2 + 2 * (j % 2)
        local piece = kit.draw(sheet.fond, "EchoGlow" .. class, "ARTWORK", 0, "ADD")
        local x0, y0, x1, y1 = max(0, x - size) / width, max(0, y - size) / height, min(width, x + size) / width, min(height, y + size) / height

        count = count + 1
        piece:SetTexCoord(x0, x1, y0, y1)
        kit.pin(sheet, piece, { x0, y0, x1, y1 })
        sheet.own[#sheet.own + 1] = piece
        texture[count], nodeX[count], nodeY[count] = piece, x, y
        phaseA[count] = (0.0055 * x + 0.0035 * (y + 32)) / K
        phaseB[count] = (0.0033 * x - 0.0021 * (y + 32)) / K
        grid[j * cols + i + 1] = count

        local column = columns[i]

        if not column then
          column = { n = 0 }
          columns[i] = column
        end

        column.n = column.n + 1
        column[column.n] = count
        lightR[count], lightG[count], lightB[count] = 0, 0, 0

        if mark == 50 then
          glintCount = glintCount + 1
          glintNodes[glintCount] = count
        end

        paint(count, BASE * BRONZE[1], BASE * BRONZE[2], BASE * BRONZE[3])
      end
    end
  end
end

function listen.open()
  still = false
  lastAct = GetTime()
  nextGlint = lastAct + HOLD
  hookFixed()
end

function listen.close()
  hovered, pending = nil, nil

  drain(ripples, RIPPLES)
  drain(glints, GLINTS)
  drain(fronts, FRONTS)
end

local function addRipple(item, now)
  local age = now - item.t

  if age >= item.life * 2.2 then item.on = false return false end

  local radius, span = item.speed * age, item.span
  local limit = radius + 3 * span
  local amp = item.a * exp(-age / item.life)
  local r, g, b = item.r, item.g, item.b
  local ix, iy = item.x, item.y
  local tail, soft, wave = radius - TAIL, 160 * K, 0.06 / K

  local i0, i1 = max(0, floor((ix - limit) / size)), min(cols - 1, floor((ix + limit) / size) + 1)

  for i = i0, i1 do
    local column = columns[i]

    for at = 1, column and column.n or 0 do
      local index = column[at]
      local dx = nodeX[index] - ix

      if dx <= limit and dx >= -limit then
        local dy = nodeY[index] - iy
        local dist = sqrt(dx * dx + dy * dy)

        if dist <= limit and dist >= tail then
          local u = (dist - radius) / span
          local v = exp(-u * u)

          if dist < radius then
            v = v + 0.4 * exp((dist - radius) / soft) * (0.6 + 0.4 * sin(dist * wave - age * 14))
          end

          v = v * amp

          if v >= 0.004 then
            lightR[index], lightG[index], lightB[index] = lightR[index] + r * v, lightG[index] + g * v, lightB[index] + b * v
          end
        end
      end
    end
  end

  return true
end

local function addFront(item, now)
  local xf = item.x - 1300 * K * (now - item.t)

  if not item.fired and xf <= item.tx then
    item.fired = true
    arrive[1], arrive[2], arrive[3] = item.r, item.g, item.b
    ripple(item.tx, item.ty, arrive, 0.7, 420, 20, 0.9)
  end

  if xf < -200 * K then item.on = false return false end

  local r, g, b, from = item.r, item.g, item.b, item.x
  local wide, trail = 70 * K, 260 * K

  local i0, i1 = max(0, floor((xf - 3 * wide) / size)), min(cols - 1, floor((xf + 5 * trail) / size) + 1)

  for i = i0, i1 do
    local column = columns[i]

    for at = 1, column and column.n or 0 do
      local index = column[at]
      local x = nodeX[index]
      local d = x - xf

      if d > -3 * wide and d < 5 * trail then
        local u = d / wide
        local v = exp(-u * u) * 0.9

        if d > 0 and x < from then v = v + 0.12 * exp(-d / trail) end

        lightR[index], lightG[index], lightB[index] = lightR[index] + r * v, lightG[index] + g * v, lightB[index] + b * v
      end
    end
  end

  return true
end

local function addGlint(item, now)
  local age = now - item.t

  if age >= item.life then item.on = false return end

  local radius = item.r
  local cx = item.x + item.vx * age
  local part = sin(3.14159265 * age / item.life)
  local peak = item.a * part * part
  local r2 = radius * radius
  local i0, i1 = max(0, floor((cx - 3 * radius) / size)), min(cols - 1, floor((cx + 3 * radius) / size) + 1)
  local j0, j1 = max(0, floor((item.y - 1.5 * radius) / size)), min(rows - 1, floor((item.y + 1.5 * radius) / size) + 1)

  for j = j0, j1 do
    for i = i0, i1 do
      local index = grid[j * cols + i + 1]

      if index then
        local dx, dy = nodeX[index] - cx, nodeY[index] - item.y
        local d2 = dx * dx + dy * dy * 4

        if d2 <= 9 * r2 then
          local v = peak * exp(-d2 / r2)

          lightR[index], lightG[index], lightB[index] = lightR[index] + v, lightG[index] + SPARK[2] * v, lightB[index] + SPARK[3] * v
        end
      end
    end
  end
end

local function spawnGlint(now)
  for index = 1, math.max(1, math.ceil(GLINTS * kit.density())) do
    local item = glints[index]

    if not item.on then
      local node = glintNodes[random(glintCount)]

      item.on, item.x, item.y, item.t = true, nodeX[node], nodeY[node], now
      item.life = 1.8 + random() * 2.2
      item.r = (30 + random() * 45) * K
      item.vx = (random() < 0.5 and -1 or 1) * (25 + random() * 50) * K
      item.a = 0.75 + random() * 0.5

      return
    end
  end
end

function listen.update(sheet, dt, now)
  if count == 0 then return true end

  if not kit.moving() then
    if not still then
      still = true
      listen.close()
      tint(amb, BRONZE)
      tint(ambTarget, BRONZE)
      for index = 1, count do paint(index, BASE * amb[1], BASE * amb[2], BASE * amb[3]) end
    end

    return true
  end

  still = false

  if pending and now - pendingAt >= STABLE then
    local button = pending

    pending = nil

    if type(button.iconBase) == "table" and button:IsVisible() then
      local x, y = centerOf(button.iconBase, button)

      if x then ripple(x, y, toneOf(button), 0.55, 520, 24, 1.1) end
    end
  end

  local follow = 1 - exp(-dt * 2.45)

  for channel = 1, 3 do amb[channel] = amb[channel] + (ambTarget[channel] - amb[channel]) * follow end

  stir = stir * exp(-dt * 2.45)
  phase = phase + stir * 1.2 * dt

  if stir < 0.004 then stir = 0 end

  if not hovered and now - lastAct > HOLD and now > nextGlint and glintCount > 0 then
    spawnGlint(now)
    nextGlint = now + 0.2 + random() * 0.55
  end

  local gain = 0.3 + stir * 1.6
  local ar, ag, ab = amb[1], amb[2], amb[3]
  local t1, t2, drift = 0.85 * now, 0.55 * now, phase * 0.6
  local calm = not (anyOn(ripples, RIPPLES) or anyOn(fronts, FRONTS) or anyOn(glints, GLINTS))

  for index = 1, count do
    local s1, s2 = sin(phaseA[index] - t1 + phase), sin(phaseB[index] + t2 - drift)
    local a = BASE

    if s1 > 0 then
      local q = s1 * s1
      local q4 = q * q
      local q8 = q4 * q4

      a = a + gain * 0.6 * q8 * q
    end

    if s2 > 0 then
      local q = s2 * s2
      local q4 = q * q
      local q8 = q4 * q4

      a = a + gain * 0.35 * q8 * q8
    end

    if calm then
      paint(index, ar * a, ag * a, ab * a)
    else
      lightR[index], lightG[index], lightB[index] = ar * a, ag * a, ab * a
    end
  end

  local busy = pending ~= nil

  for index = 1, RIPPLES do
    local item = ripples[index]

    if item.on and addRipple(item, now) then busy = true end
  end

  for index = 1, FRONTS do
    local item = fronts[index]

    if item.on and addFront(item, now) then busy = true end
  end

  for index = 1, GLINTS do
    local item = glints[index]

    if item.on then addGlint(item, now) end
  end

  if not calm then
    for index = 1, count do paint(index, lightR[index], lightG[index], lightB[index]) end
  end

  sheet.clock.rate = busy and BUSY or IDLE

  return false
end
