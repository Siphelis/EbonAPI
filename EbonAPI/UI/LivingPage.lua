local EbonAPI = _G.EbonAPI

local LivingPage = {}

EbonAPI.LivingPage = LivingPage

local ipairs, pairs, type, rawget, _G = ipairs, pairs, type, rawget, _G
local min, max, abs, exp, sin, cos, random = math.min, math.max, math.abs, math.exp, math.sin, math.cos, math.random
local GetTime = GetTime

local sheets = {}
local lists = {}
local active
local listen = {}

LivingPage.listen = listen

local function get(name) return EbonAPI.Common.get("living." .. name) end

local function media(name)
  local base = EbonAPI.DressTree.artPath("living")

  return base and base .. name
end

local function smooth(low, high, value)
  local part = max(0, min(1, (value - low) / (high - low)))

  return part * part * (3 - 2 * part)
end

local function follow(value, target, elapsed, rate)
  return value + (target - value) * (1 - exp(-elapsed * rate))
end

local function moving() return EbonAPI.Parameters.animating() end

local SHEET_RATE = 1 / 30

local function layout(sheet)
  local frame = sheet.frame
  local width, height = frame:GetWidth() or 0, frame:GetHeight() or 0

  if width < 1 or height < 1 then return end

  sheet.laid = true

  for _, item in ipairs(sheet.items) do
    local rect = item.rect

    item.texture:ClearAllPoints()
    item.texture:SetPoint("TOPLEFT", frame, "TOPLEFT", rect[1] * width, -rect[2] * height)
    item.texture:SetPoint("BOTTOMRIGHT", frame, "TOPLEFT", rect[3] * width, -rect[4] * height)
  end
end

local SHELF = 40
local shelves = {}

local function shelf(fond)
  local last = shelves[#shelves]

  if not last or last.count >= SHELF or last.fond ~= fond then
    last = { fond = fond, count = 0, frame = CreateFrame("Frame", "EbonAPILivingShelf" .. #shelves + 1, fond) }
    last.frame:SetAllPoints(fond)
    last.frame:EnableMouse(false)
    last.frame:SetFrameLevel(fond:GetFrameLevel())
    shelves[#shelves + 1] = last
  end

  last.count = last.count + 1

  return last.frame
end

local function levelShelves()
  for _, entry in ipairs(shelves) do
    entry.frame:SetFrameLevel(entry.fond:GetFrameLevel())
  end
end

local function draw(holder, name, layer, blend)
  local texture = holder:CreateTexture(nil, layer)

  texture:SetTexture(media(name))
  texture:SetBlendMode(blend or "BLEND")

  return texture
end

local function pin(sheet, texture, rect)
  sheet.items[#sheet.items + 1] = { texture = texture, rect = rect }

  return texture
end

local function glaze(sheet, holder, spec, layer)
  local texture = draw(holder, spec.texture, layer or "ARTWORK", spec.blend or "ADD")

  return pin(sheet, texture, spec.rect)
end

local function keep(sheet, texture)
  sheet.own[#sheet.own + 1] = texture

  return texture
end

local function tint(texture, color, alpha, scale)
  local part = scale or 1

  texture:SetVertexColor(color[1] * part, color[2] * part, color[3] * part, max(0, min(1, alpha)))
end

local function sparks(holder, count, layer)
  local pool = {}

  for index = 1, count do
    local texture = draw(holder, "Spark", layer, "ADD")

    texture:Hide()
    pool[index] = { texture = texture, age = 1, life = 0 }
  end

  return pool
end

local function moveSparks(pool, sheet, elapsed, now)
  for _, spark in ipairs(pool) do
    if spark.age < spark.life then
      spark.age = spark.age + elapsed
      spark.speed = spark.speed + (spark.weight or 0) * elapsed
      spark.x = spark.x + (spark.drift + (spark.sway or 0) * sin(now * 1.7 + spark.phase)) * elapsed
      spark.y = spark.y + spark.speed * elapsed

      local part = spark.age / spark.life
      local color = spark.color

      spark.texture:SetPoint("CENTER", sheet, "TOPLEFT", spark.x, spark.y)
      spark.texture:SetVertexColor(
        color[1], color[2] * (1 - 0.35 * part), color[3] * (1 - 0.5 * part),
        spark.alpha * smooth(0, 0.12, part) * (1 - smooth(0.5, 1, part))
      )

      if spark.age >= spark.life then spark.texture:Hide() end
    end
  end
end

local function flying(pool)
  for _, spark in ipairs(pool) do
    if spark.age < spark.life then return true end
  end
end

local function lightSpark(pool, holder, x, y, size, tall)
  local limit = max(1, math.ceil(#pool * EbonAPI.Parameters.animationDensity()))

  for index = 1, min(limit, #pool) do
    local spark = pool[index]

    if spark.age >= spark.life then
      spark.x, spark.y, spark.age = x, y, 0
      spark.phase = random() * 7
      spark.texture:ClearAllPoints()
      spark.texture:SetPoint("CENTER", holder, "TOPLEFT", x, y)
      spark.texture:SetSize(size, size * (tall or 1))
      spark.texture:SetAlpha(1)
      spark.texture:Show()

      return spark
    end
  end
end

local function quench(pool)
  for _, spark in ipairs(pool) do
    spark.age, spark.life = 1, 0
    spark.texture:Hide()
  end
end

local function newSheet(fond, art)
  local sheet = { fond = fond, art = art, items = {}, own = {}, frame = CreateFrame("Frame", nil, fond) }

  sheet.frame:SetAllPoints(art)
  sheet.frame:EnableMouse(false)
  sheet.frame:Hide()
  sheet.frame:SetScript("OnSizeChanged", function() layout(sheet) end)

  return sheet
end

local scene = { models = {}, lights = {} }
local glow = { force = 0, fire = 0, scorch = 0, button = 0, color = { 1, 0.5, 0.2 } }
local current

local function modelName(model)
  local path = model:GetModel()

  return type(path) == "string" and path:lower():match("([^\\/]+)%.%w+$") or nil
end

local function rewardOf(model)
  local name = modelName(model)

  if not name then return nil end

  local rewards = get("rewards")

  return rewards[name] or rewards.default, rewards[name] and name or nil
end

local function shownModel()
  for model in pairs(scene.models) do
    if model:IsShown() then return model end
  end
end

local function fadeGround(piece, r, g, b, alpha)
  piece.texture:SetGradientAlpha("VERTICAL", r, g, b, alpha * piece.bottom, r, g, b, alpha * piece.top)
end

local function groundPiece(sheet, spec, top, bottom, from, to, art)
  local ground = get("ground")
  local rect = { spec.rect[1], top, spec.rect[3], bottom }
  local texture = scene.cover:CreateTexture(nil, art and "BACKGROUND" or spec.blend and "BORDER" or "ARTWORK")

  texture:SetTexture(art or media(spec.texture))
  texture:SetBlendMode(art and "BLEND" or spec.blend or "ADD")
  texture:SetTexCoord(0, 1, from, to)
  pin(sheet, texture, rect)

  local span = ground.high - ground.low

  return {
    texture = texture,
    top = max(0, min(1, (top - ground.low) / span)),
    bottom = max(0, min(1, (bottom - ground.low) / span)),
  }
end

local function groundOf(sheet, spec, low, high, art)
  local ground = get("ground")
  local y0, y1 = spec.rect[2], spec.rect[4]
  local pieces = {}

  local function add(top, bottom)
    if bottom - top < 0.001 then return end

    local from = low + (high - low) * (top - y0) / (y1 - y0)
    local to = low + (high - low) * (bottom - y0) / (y1 - y0)

    pieces[#pieces + 1] = groundPiece(sheet, spec, top, bottom, from, to, art)
  end

  add(max(y0, ground.low), min(y1, ground.high))
  add(max(y0, ground.high), y1)

  return pieces
end

local function buildGround(sheet)
  local path = EbonAPI.DressTree.artPath("prestige")

  if not path then return end

  local crop = get("groundCrop")
  local ground = {}

  for _, piece in ipairs(groundOf(sheet, { rect = { 0, 0, 1, 1 } }, crop, 1 - crop, path)) do
    fadeGround(piece, 1, 1, 1, 1)
  end

  local wanted = {}

  for _, key in ipairs(get("ground").order) do wanted[key] = true end

  for _, spec in ipairs(get("prestigeLayers")) do
    if wanted[spec.key] then ground[spec.key] = groundOf(sheet, spec, 0, 1) end
  end

  scene.ground = ground
end

local function shade(sheet, anchor, spec, front)
  if not anchor then return end

  sheet.shades = sheet.shades or {}

  local texture = sheet.shades[anchor]

  if not texture then
    texture = keep(sheet, draw(front or sheet.fond, "Shade", "OVERLAY"))
    sheet.shades[anchor] = texture
    anchor:HookScript("OnShow", function()
      if sheets[active] == sheet then texture:Show() end
    end)
    anchor:HookScript("OnHide", function() texture:Hide() end)
  end

  texture:ClearAllPoints()
  texture:SetPoint("CENTER", anchor, "CENTER", 0, spec.y or 0)
  texture:SetSize(spec.width, spec.height)
  texture:SetAlpha(spec.alpha)

  if anchor:IsShown() then texture:Show() else texture:Hide() end
end

local function buildPrestige(sheet)
  local fond = sheet.fond

  sheet.parts = {}

  for _, spec in ipairs(get("prestigeLayers")) do
    sheet.parts[spec.key] = keep(sheet, glaze(sheet, fond, spec))
  end

  local glass = get("glass")

  sheet.glass = {}

  for index, rect in ipairs(glass.rects) do
    local column, line = (index - 1) % glass.columns, math.floor((index - 1) / glass.columns)
    local texture = keep(sheet, glaze(sheet, fond, { texture = "Glass", rect = rect }))

    texture:SetTexCoord(column / glass.columns, (column + 1) / glass.columns, line / glass.columns, (line + 1) / glass.columns)
    sheet.glass[index] = texture
  end

  for _, spec in ipairs(get("prestigeShades")) do
    local texture = keep(sheet, glaze(sheet, fond, { texture = "Shade", blend = "BLEND", rect = spec.rect }, "OVERLAY"))

    texture:SetAlpha(spec.alpha)
  end

  sheet.cast = keep(sheet, draw(fond, "Shade", "OVERLAY"))
  sheet.cast:Hide()
  sheet.back = sparks(fond, get("sparksBack"), "OVERLAY")
end

local function buildFront(sheet)
  if scene.front or not scene.page then return end

  local front = CreateFrame("Frame", nil, scene.page)

  front:SetAllPoints(sheet.frame)
  front:EnableMouse(false)
  scene.front = front
  scene.cover = CreateFrame("Frame", nil, front)
  scene.cover:SetAllPoints(front)
  scene.cover:EnableMouse(false)
  scene.stones = {}
  buildGround(sheet)

  for _, spec in ipairs(get("prestigeFront")) do
    scene.stones[spec.key] = glaze(sheet, scene.cover, spec, "OVERLAY")
  end

  scene.sparks = sparks(front, get("sparksFront"), "OVERLAY")
  layout(sheet)
end

local function setLight(model, fire)
  local light = get("modelLight")

  if not model.SetLight then return end

  if not scene.lights[model] and model.GetLight then
    scene.lights[model] = { model:GetLight() }
  end

  local power = light.base + light.gain * fire

  model:SetLight(
    1, 0, light.x, light.y, light.z,
    light.ambient, light.ambientColor[1], light.ambientColor[2], light.ambientColor[3],
    min(1, power), light.color[1], light.color[2], light.color[3]
  )
end

local function dropLights()
  for model, saved in pairs(scene.lights) do
    if #saved > 0 then model:SetLight(unpack(saved)) end
  end

  scene.lights = {}
end

local function feedSparks(sheet, elapsed, fire)
  local spec = get("sparks")

  if random() > elapsed * (spec.base + spec.gain * fire) then return end

  local side = random() * 2 - 1
  local width, height = sheet.frame:GetWidth(), sheet.frame:GetHeight()
  local size = spec.size + random() * random() * spec.spread
  local ahead = random() < spec.ahead and scene.sparks
  local spark = lightSpark(
    ahead or sheet.back, sheet.frame,
    width * (spec.x + side * spec.width), -height * (spec.y + random() * spec.height),
    size, spec.tall
  )

  if spark then
    spark.drift, spark.sway = -side * 8, 10
    spark.speed = 22 + random() * 40
    spark.weight = nil
    spark.life = 2 + random() * 3.2
    spark.alpha = 0.55 + 0.4 * random()
    spark.color = spec.color
  end
end

local function cover(parts, key, color, alpha)
  tint(parts[key], color, alpha)

  local ground = scene.ground and scene.ground[key]

  if not ground then return end

  alpha = max(0, min(1, alpha))

  for _, piece in ipairs(ground) do
    fadeGround(piece, color[1], color[2], color[3], alpha)
  end
end

local STAINED = { 1, 1, 1 }

local function projectGlass(sheet, live)
  local ring = scene.circle
  local read = ring and ring:IsVisible() and ring.ebonapiLight
  local spec = get("glass")
  local light = read and live and read() or nil

  for index, texture in ipairs(sheet.glass) do
    local gold = light and light.gold[index] or spec.still[index]
    local level = light and light.levels[index] or (read and spec.stillLevel or 0)

    for part = 1, 3 do
      STAINED[part] = spec.blue[part] + (spec.gold[part] - spec.blue[part]) * gold
    end

    tint(texture, STAINED, level)
  end

  if light then return light.warmth, light.wave end

  return read and spec.stillWarmth or 0, 0
end

local busy

local function chase(value, target, elapsed, rate)
  if abs(target - value) < 0.002 then return target end

  busy = true

  return follow(value, target, elapsed, rate)
end

local function updatePrestige(sheet, elapsed)
  busy = false
  local now = GetTime()
  local live = moving()
  local parts = sheet.parts
  local model = shownModel()
  local reward = model and rewardOf(model)

  elapsed = min(elapsed, 0.05)

  if model ~= current then
    current = model
    glow.lit = nil
  end

  if not reward then sheet.cast:Hide() end

  reward = reward or get("rewards").default

  local press = scene.button and scene.button:IsVisible() and scene.button:IsMouseOver()

  glow.force = chase(glow.force, reward.force, elapsed, 5)
  glow.fire = chase(glow.fire, reward.fire, elapsed, 3)
  glow.button = chase(glow.button, press and 1 or 0, elapsed, 7)

  local shown = chase(glow.cover or 1, reward.flying and 0 or 1, elapsed, 8)

  if shown < 0.01 then shown = 0 elseif shown > 0.99 then shown = 1 end

  if scene.cover and shown ~= glow.cover then scene.cover:SetAlpha(shown) end

  glow.cover = shown

  local burning = reward.force > 0.5

  glow.scorch = chase(glow.scorch, burning and 1 or 0, elapsed, burning and 0.9 or 1.6)

  for index = 1, 3 do
    glow.color[index] = chase(glow.color[index], reward.color[index], elapsed, 5)
  end

  local flicker, sway = 1, 0.5

  if live then
    flicker = 0.86 + 0.09 * sin(now * 9.1) + 0.07 * sin(now * 15.7 + 1.3) + 0.05 * sin(now * 27.3 + 0.4)
    sway = 0.5 + 0.28 * sin(now * 6.3) + 0.22 * sin(now * 10.9 + 2)
  end

  local fire = glow.fire * (0.82 + 0.18 * flicker)
  local heat = glow.force * flicker
  local strong = min(fire, 1.5)
  local tone = get("prestigeTones")

  cover(parts, "light1", glow.color, heat * 1.15 * (0.3 + 0.7 * sway))
  cover(parts, "light2", glow.color, heat * 1.15 * (1 - 0.7 * sway))

  local warmth, wave = projectGlass(sheet, live)

  tint(parts.medal, tone.medal, warmth)
  cover(parts, "gauge", tone.gauge, 0.22 + 0.35 * glow.button + 0.3 * wave)
  cover(parts, "filigree", tone.ink, 0.1 + 0.6 * wave)
  cover(parts, "garland", tone.ink, 0.1 + 0.25 * glow.button + 0.5 * wave)
  cover(parts, "pyre", tone.pyre, 0.12 + 0.62 * strong * flicker)
  tint(parts.phoenix, tone.phoenix, 0.05 + 0.62 * strong)
  cover(parts, "scorch", tone.plain, glow.scorch)
  cover(parts, "ember", tone.ember, glow.scorch * (0.35 + 0.65 * flicker) * (burning and 1 or 0.25))

  if scene.stones then
    tint(scene.stones.light, glow.color, heat * 0.62)
    tint(scene.stones.fire, tone.stones, 0.06 + 0.26 * min(fire, 1.4) * flicker)
  end

  if model and (not glow.lit or abs(glow.lit - glow.fire) > 0.02) then
    glow.lit = glow.fire
    setLight(model, glow.fire)
  end

  if live then
    feedSparks(sheet, elapsed, fire)
    moveSparks(sheet.back, sheet.frame, elapsed, now)

    if scene.sparks then moveSparks(scene.sparks, sheet.frame, elapsed, now) end
  end

  return not live and not busy
end

local function rest()
  quench(sheets.prestige.back)

  if scene.sparks then quench(scene.sparks) end
end

local function shadeScene(sheet)
  local spec = get("sceneShades")

  shade(sheet, scene.circle, spec.circle)
  shade(sheet, scene.button, spec.button, scene.front)
  shade(sheet, scene.previous, spec.arrow, scene.front)
  shade(sheet, scene.next, spec.arrow, scene.front)
  shade(sheet, scene.bar, spec.bar, scene.front)
end

local function wake()
  local sheet = active and sheets[active]

  if not (sheet and sheet.clock) then return end

  sheet.target = nil
  sheet.clock.rate = SHEET_RATE
  sheet.clock:Show()
end

local WATCH = {
  button = { "OnEnter", "OnLeave", "OnShow", "OnHide" },
  circle = { "OnShow", "OnHide" },
  emblem = { "OnShow", "OnHide" },
}

local function watch(key, frame)
  if not frame or frame.ebonapiWake then return end

  frame.ebonapiWake = true

  for _, script in ipairs(WATCH[key]) do frame:HookScript(script, wake) end
end

function LivingPage.scene(parts)
  for key, value in pairs(parts) do
    scene[key] = value

    if WATCH[key] then watch(key, value) end
  end

  wake()

  local sheet = sheets.prestige

  if not sheet or active ~= "prestige" then return end

  buildFront(sheet)
  shadeScene(sheet)

  if scene.front then scene.front:Show() end

  LivingPage.levels()
end

function LivingPage.model(model)
  scene.models[model] = true
  glow.lit = nil
  wake()

  if sheets.prestige then sheets.prestige.cast:Hide() end
end

function LivingPage.levels()
  if not scene.front or not scene.page then return end

  local level = max(0, scene.page:GetFrameLevel() - 1)

  scene.front:SetFrameLevel(level)
  scene.cover:SetFrameLevel(level)
end

function LivingPage.closeScene()
  dropLights()

  scene.models = {}
  current = nil

  if scene.front then scene.front:Hide() end
end

function LivingPage.reward(model)
  if active ~= "prestige" then return nil end

  return rewardOf(model)
end

function LivingPage.restLine(reward)
  local frame = sheets.prestige and sheets.prestige.frame
  local top = frame and frame:GetTop()

  if not top or not reward.rest then return nil end

  return top - reward.rest * frame:GetHeight()
end

local function seen(view, x, y)
  local ex, ey, ez = x + view.zoom - view.cx, y - view.cy, view.low - view.cz
  local depth = 2 * (ex * view.fx + ey * view.fy + ez * view.fz + view.push) * view.near

  return (ex * view.rx + ey * view.ry + view.right) / depth, (ex * view.ux + ey * view.uy + ez * view.uz + view.up) / depth
end

function LivingPage.cast(model, reward, name, view)
  local sheet = sheets.prestige
  local cast = sheet and sheet.cast
  local frame = sheet and sheet.frame
  local left, bottom = frame and frame:GetLeft(), frame and frame:GetBottom()

  if not cast or not left or model ~= shownModel() then return end

  local radius = reward.radius or reward.reach * view.distance
  local facing = model:GetFacing() or 0
  local c, s = cos(facing), sin(facing)
  local mx, my = reward.x or 0, reward.y or 0
  local x, y = c * mx - s * my, s * mx + c * my
  local ox, oy = seen(view, x, y)
  local ax1, ay1 = seen(view, x + c * radius, y + s * radius)
  local ax2, ay2 = seen(view, x - c * radius, y - s * radius)
  local bx1, by1 = seen(view, x - s * radius, y + c * radius)
  local bx2, by2 = seen(view, x + s * radius, y - c * radius)
  local wide, flat = (reward.wide or 1) / 2, (reward.flat or 1) / 2
  local ax, ay, bx, by = (ax1 - ax2) * wide, (ay1 - ay2) * flat, (bx1 - bx2) * wide, (by1 - by2) * flat
  local area = ax * by - bx * ay

  if abs(area) < 1 then return cast:Hide() end

  local halfX, halfY = abs(ax) + abs(bx), abs(ay) + abs(by)
  local line = view.y + oy

  local function corner(px, py)
    local u, v = (px * by - py * bx) / area, (py * ax - px * ay) / area

    return 0.5 + 0.5 * u, 0.5 + 0.5 * v
  end

  local centerX, centerY = view.x + ox - left, line - bottom
  local west, east = max(-halfX, -centerX), min(halfX, frame:GetWidth() - centerX)
  local south, north = max(-halfY, -centerY), min(halfY, frame:GetHeight() - centerY)

  if east - west < 1 or north - south < 1 then return cast:Hide() end

  local ulx, uly = corner(west, north)
  local llx, lly = corner(west, south)
  local urx, ury = corner(east, north)
  local lrx, lry = corner(east, south)

  if cast.ebonapiName ~= (name or "") then
    cast.ebonapiName = name or ""
    cast:SetTexture(media(name and "Shadow_" .. name or "Shade"))
  end

  cast:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
  cast:ClearAllPoints()
  cast:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", centerX + west, centerY + south)
  cast:SetSize(east - west, north - south)
  cast:SetAlpha(reward.shade)
  cast:Show()
end

local function eachShade(fn)
  for _, list in pairs(lists) do
    for _, entry in pairs(list.buttons) do fn(entry) end
  end
end

local function settle(entry)
  local spec = get("echoShade")
  local side = entry.base:GetWidth() * spec.size

  entry.shade:SetSize(side, side)
  entry.shade:ClearAllPoints()
  entry.shade:SetPoint("CENTER", entry.base, "CENTER", 0, spec.near)
  entry.shade:SetAlpha(spec.alpha)
end

local function adopt(list, button)
  local base = button.iconBase

  if type(base) ~= "table" or list.buttons[button] then return end

  local entry = { button = button, base = base, shade = draw(button, "Shade", "BACKGROUND") }

  list.buttons[button] = entry
  settle(entry)

  if listen.adopt then listen.adopt(button, list.spec.scroll) end

  if active ~= "echoes" then entry.shade:Hide() end
end

local function adoptAll(list)
  local child = list.scroll:GetScrollChild()
  local count = child and child:GetNumChildren() or 0

  if count == list.count then return end

  list.count = count

  for _, button in ipairs({ child:GetChildren() }) do adopt(list, button) end
end

local function placeLip(list, texture, spec, part, side)
  texture:SetAlpha(part)
  texture:ClearAllPoints()
  texture:SetPoint(side .. "LEFT", list.scroll, side .. "LEFT", spec.x, spec.y + (side == "TOP" and 1 or -1) * get("lipSlide") * (1 - part))
end

local function tear(list)
  local offset = list.scroll:GetVerticalScroll() or 0
  local range = list.scroll:GetVerticalScrollRange() or 0
  local reach = get("lipReach")

  placeLip(list, list.top, list.spec.top, smooth(0, reach, offset), "TOP")
  placeLip(list, list.bottom, list.spec.bottom, smooth(0, reach, range - offset), "BOTTOM")
end

local function dust(list, power)
  local spec = get("dust")
  local scroll = list.scroll
  local width, height = scroll:GetWidth(), scroll:GetHeight()

  for _ = 1, max(1, power * spec.count) do
    local low = random() < spec.low
    local y = low and -(height - list.spec.bottom.edge) or -list.spec.top.edge
    local size = spec.size + random() * random() * spec.spread
    local spark = lightSpark(list.sparks, scroll, spec.margin + random() * (width - 2 * spec.margin), y, size)

    if not spark then return end

    spark.drift, spark.sway = (random() - 0.5) * 22, 0
    spark.speed = low and (6 + random() * 20) or -(8 + random() * 22)
    spark.weight = low and -9 or -38
    spark.life = 0.6 + random() * 1.1
    spark.alpha = spec.alpha
    spark.color = spec.color
  end
end

local function rolled(list)
  if active ~= "echoes" then return end

  local offset = list.scroll:GetVerticalScroll() or 0
  local delta = offset - (list.offset or offset)
  local step = abs(delta)

  list.offset = offset
  adoptAll(list)
  tear(list)

  if step < 1 then return end

  wake()

  if listen.roll then listen.roll(delta) end

  if moving() then dust(list, min(1, step / get("pulse"))) end
end

local function dressList(spec)
  local scroll = rawget(_G, spec.scroll)

  if not scroll then return end

  local list = lists[spec.scroll]

  if not list then
    local frame = CreateFrame("Frame", nil, scroll)

    list = { scroll = scroll, spec = spec, frame = frame, buttons = {}, power = 0 }
    lists[spec.scroll] = list
    frame:SetAllPoints(scroll)
    frame:EnableMouse(false)

    for _, side in ipairs({ "top", "bottom" }) do
      list[side] = draw(frame, spec[side].texture, "ARTWORK")
      list[side]:SetSize(spec[side].width, spec[side].height)
    end

    list.sparks = sparks(frame, get("dust").pool, "OVERLAY")

    local function roll() rolled(list) end

    scroll:HookScript("OnVerticalScroll", roll)
    scroll:HookScript("OnScrollRangeChanged", roll)
    scroll:HookScript("OnShow", roll)
  end

  list.frame:SetFrameLevel(scroll:GetFrameLevel() + get("lipLevel"))
  list.frame:Show()
  list.count = nil
  list.offset = scroll:GetVerticalScroll() or 0
  adoptAll(list)
  tear(list)
end

local function buildEchoes(sheet)
  if listen.build then listen.build(sheet) end
end

local function updateEchoes(sheet, elapsed)
  local now = GetTime()
  local flown = false

  elapsed = min(elapsed, 0.05)

  if moving() then
    for _, list in pairs(lists) do
      moveSparks(list.sparks, list.scroll, elapsed, now)
      flown = flown or flying(list.sparks)
    end
  end

  local rest = true

  if listen.update then rest = listen.update(sheet, elapsed, now) end

  if flown then
    if sheet.clock.rate > SHEET_RATE then sheet.clock.rate = SHEET_RATE end

    return false
  end

  return rest
end

local BUILD = { prestige = buildPrestige, echoes = buildEchoes }
local UPDATE = { prestige = updatePrestige, echoes = updateEchoes }
local OPEN, CLOSE = {}, {}

local function hide(name)
  local sheet = sheets[name]

  if not sheet then return end

  sheet.frame:Hide()

  for _, texture in ipairs(sheet.own) do texture:Hide() end

  if name == "prestige" then
    if scene.front then scene.front:Hide() end

    dropLights()
    glow.lit = nil
    rest()
  elseif CLOSE[name] then
    CLOSE[name](sheet)
  else
    if listen.close then listen.close(sheet) end

    sheet.target = nil

    for _, list in pairs(lists) do
      list.frame:Hide()
      quench(list.sparks)
    end

    eachShade(function(entry) entry.shade:Hide() end)
  end
end

local function show(name, fond, art)
  local sheet = sheets[name]

  if not sheet then
    sheet = newSheet(fond, art)
    sheets[name] = sheet
    BUILD[name](sheet)
    sheet.clock = LivingPage.kit.clock(sheet.frame, function(elapsed)
      if not sheet.laid then layout(sheet) end

      if UPDATE[name](sheet, elapsed) and sheet.laid then sheet.clock:Hide() end
    end, SHEET_RATE, "living:" .. name)
  end

  sheet.clock.rate = SHEET_RATE
  sheet.clock.rewind()
  sheet.clock:Show()

  for _, texture in ipairs(sheet.own) do
    if texture ~= sheet.cast then texture:Show() end
  end

  sheet.frame:Show()
  sheet.power = nil
  layout(sheet)

  if name == "prestige" then
    buildFront(sheet)
    shadeScene(sheet)

    if scene.front then scene.front:Show() end

    LivingPage.levels()
  elseif OPEN[name] then
    OPEN[name](sheet)
  else
    for _, spec in ipairs(get("echoLists")) do dressList(spec) end

    eachShade(function(entry) entry.shade:Show() end)

    if listen.open then listen.open(sheet) end
  end
end

local function glowGrid(parent, layer, textureName, rect, texRect, cell, keep, copies)
  local grid = { cells = {}, copies = copies or 1, k = 1, originX = 0, originY = 0 }
  local cells, at, lit, fresh, stamp = grid.cells, {}, {}, {}, 0
  local columns = math.ceil((rect[3] - rect[1]) / cell)
  local rows = math.ceil((rect[4] - rect[2]) / cell)

  for row = 0, rows - 1 do
    for column = 0, columns - 1 do
      local x, y = rect[1] + column * cell, rect[2] + row * cell
      local x1, y1 = min(x + cell, rect[3]), min(y + cell, rect[4])
      local cx, cy = (x + x1) / 2, (y + y1) / 2

      if keep(cx, cy) then
        local entry = { x0 = x, y0 = y, x1 = x1, y1 = y1, cx = cx, cy = cy, textures = {}, first = 0, second = 0, stamp = 0 }

        cells[#cells + 1] = entry
        at[row * columns + column] = entry
      end
    end
  end

  local function anchor(entry)
    local k = grid.k

    for _, texture in ipairs(entry.textures) do
      texture:ClearAllPoints()
      texture:SetPoint("TOPLEFT", parent, "TOPLEFT", grid.originX + entry.x0 * k, -grid.originY - entry.y0 * k)
      texture:SetSize((entry.x1 - entry.x0) * k, (entry.y1 - entry.y0) * k)
    end
  end

  local function build(entry)
    local width, height = texRect[3] - texRect[1], texRect[4] - texRect[2]

    for index = 1, grid.copies do
      local texture = parent:CreateTexture(nil, layer)

      texture:SetTexture(textureName)
      texture:SetBlendMode("ADD")
      texture:SetTexCoord(
        (entry.x0 - texRect[1]) / width, (entry.x1 - texRect[1]) / width,
        (entry.y0 - texRect[2]) / height, (entry.y1 - texRect[2]) / height
      )
      texture:Hide()
      entry.textures[index] = texture
    end

    anchor(entry)
  end

  function grid:place(originX, originY, k)
    self.originX, self.originY, self.k = originX, originY, k

    for _, entry in ipairs(cells) do anchor(entry) end
  end

  local function set(entry, first, second)
    first, second = math.floor(first * 100 + 0.5), math.floor(second * 100 + 0.5)

    if first == entry.first and second == entry.second then return end

    entry.first, entry.second = first, second

    if first <= 0 and second <= 0 then
      for _, texture in ipairs(entry.textures) do texture:Hide() end
    else
      if not entry.textures[1] then build(entry) end

      for _, texture in ipairs(entry.textures) do
        texture:SetGradientAlpha("HORIZONTAL", 1, 1, 1, first / 100, 1, 1, 1, second / 100)
        texture:Show()
      end
    end
  end

  function grid:light(fn, radius, spots)
    local reach = radius + cell
    local count = 0

    stamp = stamp + 1

    for _, spot in ipairs(spots) do
      local c0 = max(0, math.floor((spot[1] - reach - rect[1]) / cell))
      local c1 = min(columns - 1, math.floor((spot[1] + reach - rect[1]) / cell))
      local r0 = max(0, math.floor((spot[2] - reach - rect[2]) / cell))
      local r1 = min(rows - 1, math.floor((spot[2] + reach - rect[2]) / cell))

      for row = r0, r1 do
        for column = c0, c1 do
          local entry = at[row * columns + column]

          if entry and entry.stamp ~= stamp then
            entry.stamp = stamp
            set(entry, max(0, min(1, fn(entry.x0, entry.cy))), max(0, min(1, fn(entry.x1, entry.cy))))
            count = count + 1
            fresh[count] = entry
          end
        end
      end
    end

    for index = 1, #lit do
      local entry = lit[index]

      if entry.stamp ~= stamp then set(entry, 0, 0) end

      lit[index] = nil
    end

    lit, fresh = fresh, lit
  end

  return grid
end

local TOP_SPLIT = 512 / 576

local clocks = setmetatable({}, { __mode = "v" })
local clockWrapper
local clockFloor = 0
local FLOORS = { low = 1 / 20, normal = 1 / 30 }

local function drive(entry)
  entry.frame:SetScript("OnUpdate", EbonAPI.Parameters.animating() and entry.step or nil)
end

local function economyFloor()
  clockFloor = FLOORS[EbonAPI.Parameters.animationQuality()] or 0

  for entry in pairs(clocks) do drive(entry) end
end

local function clockFn(entry)
  return clockWrapper and clockWrapper("clock:" .. entry.name, "EbonAPI", entry.raw) or entry.raw
end

local function clock(parent, tick, rate, name)
  local acc = 0
  local frame = CreateFrame("Frame", nil, parent)
  local entry = { name = name or string.match(debugstack(2, 1, 0), "AddOns\\([^:]+:%d+)") or "?", raw = tick }

  entry.fn = clockFn(entry)
  entry.frame = frame
  clocks[entry] = entry
  frame.rate = rate
  frame:EnableMouse(false)
  entry.step = function(_, elapsed)
    acc = acc + elapsed

    if acc < frame.rate or acc < clockFloor then return end

    local dt = min(acc, 0.05)

    acc = 0
    entry.fn(dt)
  end
  frame.rewind = function() acc = 0 end
  economyFloor()

  return frame
end

local function wrapClocks(make)
  clockWrapper = make

  for entry in pairs(clocks) do entry.fn = clockFn(entry) end
end

local function groundPair(parent, textures, path1, path2, left, top, width, height, crop)
  local paths = { path1, path2 }

  if not crop then
    local first, second = width * 512 / 1024, width * 64 / 1024

    for index = 1, 2 do
      local texture = textures[index]

      texture:SetTexture(paths[index])
      texture:SetTexCoord(0, 1, 0, 1)
      texture:ClearAllPoints()
      texture:SetPoint("TOPLEFT", parent, "TOPLEFT", left, index == 1 and -top or -top - first)
      texture:SetSize(width, index == 1 and first or second)
      texture:Show()
    end

    return
  end

  local u0, u1, v0, v1 = crop[1], crop[2], crop[3], crop[4]
  local parts = { { 0, TOP_SPLIT }, { TOP_SPLIT, 1 } }

  for index = 1, 2 do
    local part = parts[index]
    local from, to = max(part[1], v0), min(part[2], v1)
    local texture = textures[index]

    if to > from then
      local span = part[2] - part[1]

      texture:SetTexture(paths[index])
      texture:SetTexCoord(u0, u1, (from - part[1]) / span, (to - part[1]) / span)
      texture:ClearAllPoints()
      texture:SetPoint("TOPLEFT", parent, "TOPLEFT", left, -(top + (from - v0) / (v1 - v0) * height))
      texture:SetSize(width, (to - from) / (v1 - v0) * height)
      texture:Show()
    else
      texture:Hide()
    end
  end
end

local function cell(index, columns, wide, tall, width, height)
  local left, top = index % columns * wide / width, math.floor(index / columns) * tall / height

  return left, left + wide / width, top, top + tall / height
end

LivingPage.kit = {
  clock = clock, wrapClocks = wrapClocks, cell = cell, groundPair = groundPair,
  draw = draw, pin = pin, layout = layout, media = media, shelf = shelf, level = levelShelves,
  sparks = sparks, quench = quench, smooth = smooth, follow = follow, moving = moving, glowGrid = glowGrid,
  density = EbonAPI.Parameters.animationDensity, animating = EbonAPI.Parameters.animating,
}

function LivingPage.add(name, page)
  BUILD[name], UPDATE[name], OPEN[name], CLOSE[name] = page.build, page.update, page.open, page.close
end

function LivingPage.page(name, fond, art)
  local wanted = name and BUILD[name] and media("") and name or nil

  if active and active ~= wanted then
    local leaving = active

    active = nil
    hide(leaving)
  end

  if art then art:SetDrawLayer(wanted and "BORDER" or "ARTWORK") end

  if not wanted then return end

  active = wanted
  show(wanted, fond, art)
  levelShelves()
end

LivingPage.wake = wake

EbonAPI:On("PARAMETER_CHANGED", function(_, name)
  if name == "animationQuality" then economyFloor() end
end)

EbonAPI:On("PARAMETER_CHANGED", function(_, name)
  if name ~= "animationQuality" then return end

  wake()

  if moving() then return end

  if sheets.prestige then rest() end

  for _, list in pairs(lists) do quench(list.sparks) end

  for entry in pairs(clocks) do
    if entry.frame:IsVisible() then entry.fn(0.05) end
  end
end)
