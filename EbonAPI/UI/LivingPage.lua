local EbonAPI = _G.EbonAPI

local LivingPage = {}

EbonAPI.LivingPage = LivingPage

local ipairs, pairs, type, rawget, _G = ipairs, pairs, type, rawget, _G
local min, max, abs, exp, sin, cos, random = math.min, math.max, math.abs, math.exp, math.sin, math.cos, math.random
local GetTime = GetTime

local sheets = {}
local lists = {}
local active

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

local function moving() return EbonAPI.Parameters.prestigeAnimation() end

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

local function draw(holder, name, layer, sublevel, blend)
  local texture = holder:CreateTexture(nil, layer, nil, sublevel)

  texture:SetTexture(media(name))
  texture:SetBlendMode(blend or "BLEND")

  return texture
end

local function pin(sheet, texture, rect)
  sheet.items[#sheet.items + 1] = { texture = texture, rect = rect }

  return texture
end

local function glaze(sheet, holder, spec, layer)
  local texture = draw(holder, spec.texture, layer or "ARTWORK", spec.sublevel or 0, spec.blend or "ADD")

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

local function sparks(holder, count, layer, sublevel)
  local pool = {}

  for index = 1, count do
    local texture = draw(holder, "Spark", layer, sublevel, "ADD")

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

local function lightSpark(pool, holder, x, y, size, tall)
  for _, spark in ipairs(pool) do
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

local function dim(set)
  if not set.shown then return end

  set.shown = nil

  for index = 1, set.count do
    for _, texture in ipairs(set.cells[index].textures) do texture:Hide() end
  end

  set.count = 0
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
    texture = keep(sheet, draw(front or sheet.fond, "Shade", "OVERLAY", 3))
    sheet.shades[anchor] = texture
  end

  texture:ClearAllPoints()
  texture:SetPoint("CENTER", anchor, "CENTER", 0, spec.y or 0)
  texture:SetSize(spec.width, spec.height)
  texture:SetAlpha(spec.alpha)
  texture:Show()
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
    local texture = keep(sheet, glaze(sheet, fond, { texture = "Glass", sublevel = 2, rect = rect }))

    texture:SetTexCoord(column / glass.columns, (column + 1) / glass.columns, line / glass.columns, (line + 1) / glass.columns)
    sheet.glass[index] = texture
  end

  for _, spec in ipairs(get("prestigeShades")) do
    local texture = keep(sheet, glaze(sheet, fond, { texture = "Shade", blend = "BLEND", sublevel = 3, rect = spec.rect }, "OVERLAY"))

    texture:SetAlpha(spec.alpha)
  end

  sheet.cast = keep(sheet, draw(fond, "Shade", "OVERLAY", 4))
  sheet.cast:Hide()
  sheet.back = sparks(fond, get("sparksBack"), "OVERLAY", 5)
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

  scene.sparks = sparks(front, get("sparksFront"), "OVERLAY", 3)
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

local function updatePrestige(sheet, elapsed)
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

  glow.force = follow(glow.force, reward.force, elapsed, 5)
  glow.fire = follow(glow.fire, reward.fire, elapsed, 3)
  glow.button = follow(glow.button, press and 1 or 0, elapsed, 7)

  local shown = follow(glow.cover or 1, reward.flying and 0 or 1, elapsed, 8)

  if shown < 0.01 then shown = 0 elseif shown > 0.99 then shown = 1 end

  if scene.cover and shown ~= glow.cover then scene.cover:SetAlpha(shown) end

  glow.cover = shown

  local burning = reward.force > 0.5

  glow.scorch = follow(glow.scorch, burning and 1 or 0, elapsed, burning and 0.9 or 1.6)

  for index = 1, 3 do
    glow.color[index] = follow(glow.color[index], reward.color[index], elapsed, 5)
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

function LivingPage.scene(parts)
  for key, value in pairs(parts) do scene[key] = value end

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

  if abs(area) < 1 then
    cast:Hide()
    return
  end

  local halfX, halfY = abs(ax) + abs(bx), abs(ay) + abs(by)
  local line = view.y + oy

  local function corner(px, py)
    local u, v = (px * by - py * bx) / area, (py * ax - px * ay) / area

    return 0.5 + 0.5 * u, 0.5 + 0.5 * v
  end

  local centerX, centerY = view.x + ox - left, line - bottom
  local west, east = max(-halfX, -centerX), min(halfX, frame:GetWidth() - centerX)
  local south, north = max(-halfY, -centerY), min(halfY, frame:GetHeight() - centerY)

  if east - west < 1 or north - south < 1 then
    cast:Hide()
    return
  end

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

  local entry = { button = button, base = base, shade = draw(button, "Shade", "BACKGROUND", -8) }

  list.buttons[button] = entry
  settle(entry)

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
  local step = abs(offset - (list.offset or offset))

  list.offset = offset
  adoptAll(list)
  tear(list)

  if step < 1 then return end

  list.power = min(1, (list.power or 0) + step / get("pulse"))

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
    list.top = draw(frame, spec.top.texture, "ARTWORK", 0)
    list.top:SetSize(spec.top.width, spec.top.height)
    list.bottom = draw(frame, spec.bottom.texture, "ARTWORK", 0)
    list.bottom:SetSize(spec.bottom.width, spec.bottom.height)
    list.sparks = sparks(frame, get("dust").pool, "OVERLAY", 0)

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

local RAY = 7.5
local RAYS = 48
local RATE = 1 / 30
local TURN = 360
local rayLevels, rayGold = {}, {}

local function turn(angle)
  angle = angle % TURN

  return angle > TURN / 2 and angle - TURN or angle
end

local function beams(fond, spec)
  return { fond = fond, spec = spec, cells = {}, count = 0 }
end

local function cornerOf(dx, dy, inner, outer, reach, fall)
  local far = (dx * dx + dy * dy) ^ 0.5

  if far >= reach then return 0, 0, 0 end

  local at = (math.deg(math.atan2(dx, dy)) % TURN) / RAY
  local low = math.floor(at)

  return smooth(inner, outer, far) * (1 - far / reach) ^ fall, low % RAYS + 1, at - low
end

local function castRays(set, frame, anchor, size)
  local spec = set.spec
  local x, y = anchor:GetCenter()
  local left, top = frame:GetLeft(), frame:GetTop()

  if not x or not left then return false end

  local scale = anchor:GetEffectiveScale() / frame:GetEffectiveScale()
  local reach = size * spec.size * scale

  x, y = x * scale - left, top - y * scale

  if set.shown and abs(x - set.x) < 0.5 and abs(y - set.y) < 0.5 and set.reach == reach then return true end

  dim(set)

  local width, height = frame:GetWidth(), frame:GetHeight()
  local rect = spec.rect
  local rx, ry = rect[1] * width, rect[2] * height
  local rw, rh = (rect[3] - rect[1]) * width, (rect[4] - rect[2]) * height
  local west, east = max(rx, x - reach), min(rx + rw, x + reach)
  local north, south = max(ry, y - reach), min(ry + rh, y + reach)

  if east - west < 1 or south - north < 1 then return false end

  local columns = math.ceil((east - west) / spec.cell[1])
  local lines = math.ceil((south - north) / spec.cell[2])
  local wide, tall = (east - west) / columns, (south - north) / lines
  local inner, outer = size * spec.hub[1] * scale, size * spec.hub[2] * scale
  local count = 0

  for line = 1, lines do
    local y0 = north + (line - 1) * tall
    local dy = y - y0 - tall / 2

    for column = 1, columns do
      local x0 = west + (column - 1) * wide
      local f1, a1, p1 = cornerOf(x0 - x, dy, inner, outer, reach, spec.fall)
      local f2, a2, p2 = cornerOf(x0 + wide - x, dy, inner, outer, reach, spec.fall)

      if f1 > 0.004 or f2 > 0.004 then
        count = count + 1

        local cell = set.cells[count]

        if not cell then
          cell = { textures = {} }

          for layer = 1, spec.stack or 1 do
            cell.textures[layer] = draw(shelf(set.fond), spec.texture, "ARTWORK", 2, "ADD")
          end

          set.cells[count] = cell
        end

        cell.f1, cell.a1, cell.p1 = f1, a1 > 0 and a1 or a2, p1
        cell.f2, cell.a2, cell.p2 = f2, a2 > 0 and a2 or a1, p2

        for _, texture in ipairs(cell.textures) do
          texture:SetTexCoord((x0 - rx) / rw, (x0 + wide - rx) / rw, (y0 - ry) / rh, (y0 + tall - ry) / rh)
          texture:ClearAllPoints()
          texture:SetPoint("TOPLEFT", frame, "TOPLEFT", x0, -y0)
          texture:SetPoint("BOTTOMRIGHT", frame, "TOPLEFT", x0 + wide, -y0 - tall)
          texture:Show()
        end
      end
    end
  end

  set.shown, set.x, set.y, set.reach, set.count = true, x, y, reach, count

  return count > 0
end

local function shadeOf(spec, low, part)
  local high = low % RAYS + 1
  local level = rayLevels[low] + (rayLevels[high] - rayLevels[low]) * part
  local gold = rayGold[low] + (rayGold[high] - rayGold[low]) * part
  local from, to = spec.cold, spec.gold

  return min(1, level),
    from[1] + (to[1] - from[1]) * gold, from[2] + (to[2] - from[2]) * gold, from[3] + (to[3] - from[3]) * gold
end

local function lightRays(set)
  local spec = set.spec

  for index = 1, set.count do
    local cell = set.cells[index]
    local l1, r1, g1, b1 = shadeOf(spec, cell.a1, cell.p1)
    local l2, r2, g2, b2 = shadeOf(spec, cell.a2, cell.p2)

    for _, texture in ipairs(cell.textures) do
      texture:SetGradientAlpha("HORIZONTAL", r1, g1, b1, l1 * cell.f1, r2, g2, b2, l2 * cell.f2)
    end
  end
end

local function trail(angle, head, reach, lead)
  local behind = (head - angle) % TURN

  local ahead = smooth(0, 1, 1 - (TURN - behind) / lead)

  return max(ahead, exp(-behind / reach))
end

local function buildRays(light, spec)
  local both = light.selected * light.active

  for index = 1, RAYS do
    local angle = RAY * (index - 1)
    local sweep = light.active * trail(angle, light.sweep, spec.reach, spec.lead) * (spec.sweep + spec.gain * both)
    local sun = light.selected * (spec.sun + spec.beam * (0.5 + 0.5 * cos(math.rad(4 * turn(angle - light.turn)))))

    rayLevels[index] = sweep + sun * (1 + 0.5 * both * trail(angle, light.sweep, spec.reach, spec.lead)) + spec.flash * light.flash
    rayGold[index] = sweep > sun and 1 - light.selected * 0.5 or 1
  end
end

local function emblemRays(light, spec)
  local whole = spec.idle + spec.awake * light.power

  for index = 1, RAYS do
    local angle = RAY * (index - 1)
    local off = turn(angle - light.needle) / spec.width
    local needle = exp(-off * off) * (spec.needle + spec.hunt * light.power)
    local comets = 0

    for ring = 1, 3 do
      comets = comets + light.power * spec.comet * trail(angle, light.comets[ring], spec.reach, spec.lead)
    end

    local warm = needle + comets + spec.flash * light.flash
    local level = whole + warm

    rayLevels[index] = level
    rayGold[index] = level > 0 and min(1, warm / level * 1.2) or 0
  end
end

local function echoLights(sheet)
  local used = 0

  EbonAPI.BuildMark.lights(function(mark, light)
    local spec = get("echoBuild")
    local set = sheet.rays[used + 1]

    if not set then
      set = beams(sheet.fond, spec)
      sheet.rays[used + 1] = set
    end

    if castRays(set, sheet.frame, mark.anchor, mark.size) then
      buildRays(light, spec)
      lightRays(set)
      used = used + 1
    end
  end)

  for index = used + 1, #sheet.rays do dim(sheet.rays[index]) end

  local emblem = scene.emblem
  local spec = get("echoEmblem")

  if emblem and emblem:IsVisible() and castRays(sheet.compassRays, sheet.frame, emblem, emblem:GetWidth()) then
    local light = emblem.ebonapiLight()

    emblemRays(light, spec)
    lightRays(sheet.compassRays)

    return min(1, spec.paper + spec.lit * light.power + light.flash)
  end

  dim(sheet.compassRays)

  return 0
end

local function buildEchoes(sheet)
  local fond = sheet.fond

  sheet.parts = { top = {}, bottom = {} }
  sheet.rays = {}
  sheet.compassRays = beams(fond, get("echoEmblem"))

  for _, spec in ipairs(get("echoLayers")) do
    sheet.parts[spec.key] = keep(sheet, glaze(sheet, fond, spec))
  end

  local cuts = get("echoCuts")

  for _, band in ipairs(get("echoBands")) do
    for index = 1, cuts do
      local low, high = (index - 1) / cuts, index / cuts
      local texture = keep(sheet, glaze(sheet, fond, {
        texture = band.texture, sublevel = 0, rect = { low, band.rect[2], high, band.rect[4] },
      }))

      texture:SetTexCoord(low, high, 0, 1)
      sheet.parts[band.key][index] = texture
    end
  end

  for _, rect in ipairs(get("echoFolds")) do
    keep(sheet, glaze(sheet, fond, { texture = "EchoFold", blend = "BLEND", sublevel = 2, rect = rect }))
  end

  for _, spec in ipairs(get("echoShades")) do
    local texture = keep(sheet, glaze(sheet, fond, { texture = "Shade", blend = "BLEND", sublevel = 3, rect = spec.rect }, "OVERLAY"))

    texture:SetAlpha(spec.alpha)
  end
end

local function wave(slices, color, base, gain, power, now)
  local count = #slices
  local red, green, blue = color[1], color[2], color[3]

  local function strength(index)
    return min(1, base + gain * power * (0.55 + 0.45 * sin(now * 6 - abs(index - count / 2) * 1.4)))
  end

  for index, texture in ipairs(slices) do
    texture:SetGradientAlpha("HORIZONTAL", red, green, blue, strength(index - 1), red, green, blue, strength(index))
  end
end

local function updateEchoes(sheet, elapsed)
  local now = GetTime()
  local live = moving()
  local power = 0

  elapsed = min(elapsed, 0.05)

  for _, list in pairs(lists) do
    list.power = list.power * exp(-elapsed * get("pulseFade"))

    if list.scroll:IsVisible() then power = max(power, list.power) end
    if live then moveSparks(list.sparks, list.scroll, elapsed, now) end
  end

  sheet.wait = (sheet.wait or 0) + elapsed

  if sheet.wait >= RATE or not sheet.target then
    sheet.wait = 0
    sheet.target = echoLights(sheet)
  end

  local target = sheet.target
  local compass = follow(sheet.compass or 0, target, elapsed, 6)

  if power < 0.004 then power = 0 end
  if abs(compass - target) < 0.004 then compass = target end
  if power == sheet.power and compass == sheet.compass then return end

  sheet.power, sheet.compass = power, compass

  local tone = get("echoTones")

  wave(sheet.parts.top, tone.top, 0.1, 0.75, power, live and now or 0)
  wave(sheet.parts.bottom, tone.bottom, 0.04, 0.42, power, live and now or 0)
  tint(sheet.parts.sides, tone.sides, 0.04 + 0.34 * power)
  tint(sheet.parts.compass, tone.compass, 0.1 + 0.9 * compass)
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
    for _, set in ipairs(sheet.rays) do dim(set) end

    dim(sheet.compassRays)
    sheet.target = nil

    for _, list in pairs(lists) do
      list.frame:Hide()
      list.power = 0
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
    sheet.frame:SetScript("OnUpdate", function(_, elapsed)
      if not sheet.laid then layout(sheet) end

      UPDATE[name](sheet, elapsed)
    end)
  end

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
  end
end

local function glowGrid(parent, layer, sublevel, textureName, rect, texRect, cell, keep, copies)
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
      local texture = parent:CreateTexture(nil, layer, nil, sublevel)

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

LivingPage.kit = {
  draw = draw, pin = pin, media = media, shelf = shelf, level = levelShelves,
  sparks = sparks, quench = quench, smooth = smooth, follow = follow, moving = moving, glowGrid = glowGrid,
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

EbonAPI:On("PARAMETER_CHANGED", function(_, name)
  if name ~= "prestigeAnimation" or moving() then return end

  if sheets.prestige then rest() end

  for _, list in pairs(lists) do quench(list.sparks) end
end)
