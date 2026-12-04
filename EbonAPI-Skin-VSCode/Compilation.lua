if not (EbonAPI and EbonAPI.BuildMark and EbonAPI.BuildMark.register) then return end

local BuildMark = EbonAPI.BuildMark

local floor, ceil, min, max = math.floor, math.ceil, math.min, math.max
local cos, sin, exp, deg, rad, pi = math.cos, math.sin, math.exp, math.deg, math.rad, math.pi

local MEDIA = "Interface\\AddOns\\EbonAPI-Skin-VSCode\\Media\\Compilation\\"
local ARC = MEDIA .. "Arc"
local TRAIT = MEDIA .. "Trait"
local POINT = MEDIA .. "Point"

local TAU = pi * 2
local PIECE = rad(10)
local RING_FILL = 0.9
local TRAIL_COUNT = 12
local TICK_COUNT = 12
local REST_TIME = 1.3

local SYNTAX = {
  { 86 / 255, 156 / 255, 214 / 255 },
  { 78 / 255, 201 / 255, 176 / 255 },
  { 220 / 255, 220 / 255, 170 / 255 },
  { 206 / 255, 145 / 255, 120 / 255 },
  { 197 / 255, 134 / 255, 192 / 255 },
  { 156 / 255, 220 / 255, 254 / 255 },
}
local GREEN = { 0x89 / 255, 0xD1 / 255, 0x85 / 255 }
local BLUE_FROM = { 0, 120 / 255, 212 / 255 }
local BLUE_STEP = { 79 / 255, 73 / 255, 43 / 255 }
local SPARK = { 79 / 255, 193 / 255, 1 }

local TOKENS = {}

do
  local a, k = -pi / 2, 0

  while a < pi * 1.5 - 0.2 do
    local len = 0.2 + 0.26 * (0.5 + 0.5 * sin(k * 2.7 + 1))

    if a + len > pi * 1.5 - 0.06 then
      len = pi * 1.5 - 0.06 - a
    end

    local color = SYNTAX[(k * 5 + floor(k / 2)) % 6 + 1]

    TOKENS[#TOKENS + 1] = {
      a = a,
      len = len,
      r = color[1],
      g = color[2],
      b = color[3],
      count = ceil(len / PIECE - 0.001),
    }

    a = a + len + 0.09
    k = k + 1
  end
end

local function ease(x)
  x = max(0, min(1, x))
  return 1 - (1 - x) * (1 - x) * (1 - x)
end

local function wrap(a)
  return a % TAU
end

local function build(mark)
  local engine = {}
  local size = mark.size
  local unit = size / 40
  local ringR = 27 * unit
  local pulse = 4.5 * unit
  local wobble = 3 * unit
  local tickBase = 31 * unit
  local tickRise = 5 * unit
  local cursorSize = 7 * unit * 32 / 22
  local headSize = 4 * unit

  local selTarget, actTarget = 0, 0
  local sel, act = 0, 0
  local t = 0
  local tokenSet, trail, ticks, cursor, head

  local colorGreen = GREEN
  local value = EbonAPI.Skins and EbonAPI.Skins.value and EbonAPI.Skins.value("palette.success")

  if type(value) == "number" then
    colorGreen = {
      floor(value / 65536) % 256 / 255,
      floor(value / 256) % 256 / 255,
      value % 256 / 255,
    }
  end

  local function newTexture(layer, path)
    local texture = mark.host:CreateTexture(nil, "OVERLAY", nil, layer)
    texture:SetTexture(path)
    texture:SetPoint("CENTER", mark.anchor, "CENTER", 0, 0)
    texture:SetAlpha(0)
    texture:Hide()
    return texture
  end

  local function ensureTokens()
    if tokenSet then
      return
    end

    tokenSet = {}

    for index = 1, #TOKENS do
      local pieces = {}

      for piece = 1, TOKENS[index].count do
        pieces[piece] = newTexture(3, ARC)
      end

      tokenSet[index] = pieces
    end

    cursor = newTexture(6, TRAIT)
    cursor:SetWidth(cursorSize)
    cursor:SetHeight(cursorSize)
  end

  local function ensureTrail()
    if trail then
      return
    end

    trail = {}

    for index = 1, TRAIL_COUNT do
      trail[index] = newTexture(4, ARC)
    end

    head = newTexture(5, POINT)
    head:SetWidth(headSize)
    head:SetHeight(headSize)
  end

  local function ensureTicks()
    if ticks then
      return
    end

    ticks = {}

    for index = 1, TICK_COUNT do
      ticks[index] = newTexture(7, TRAIT)
    end
  end

  local function hideList(list, from)
    if list then
      for index = from, #list do
        local item = list[index]

        if type(item) == "table" and not item.Hide then
          hideList(item, 1)
        else
          item:Hide()
        end
      end
    end
  end

  local function hideTokens(from)
    hideList(tokenSet, from)

    if cursor then
      cursor:Hide()
    end
  end

  local function hideTrail()
    hideList(trail, 1)

    if head then
      head:Hide()
    end
  end

  local function hideTicks()
    hideList(ticks, 1)
  end

  local function hideAll()
    hideTokens(1)
    hideTrail()
    hideTicks()
  end

  local function orbit(a, both)
    return ringR + wobble * cos(5 * a + t * 0.3) * (1 - both)
  end

  local function ring(texture, center, radius, r, g, b, alpha)
    local box = 2 * radius / RING_FILL

    texture:SetWidth(box)
    texture:SetHeight(box)
    texture:SetTexCoord(BuildMark.turned(-(deg(center) + 90)))
    texture:SetVertexColor(r, g, b)
    texture:SetAlpha(alpha)
    texture:Show()
  end

  local function spot(texture, a, radius, alpha, r, g, b)
    texture:ClearAllPoints()
    texture:SetPoint("CENTER", mark.anchor, "CENTER", cos(a) * radius, -sin(a) * radius)
    texture:SetTexCoord(BuildMark.turned(-(deg(a) + 90)))
    texture:SetVertexColor(r, g, b)
    texture:SetAlpha(alpha)
    texture:Show()
  end

  local function drawTokens(th, both)
    if sel <= 0 then
      hideTokens(1)
      return
    end

    ensureTokens()

    local typed = ease(sel) * #TOKENS
    local alpha = min(1, sel * 1.5)
    local endA = -pi / 2

    for index = 1, #TOKENS do
      local token = TOKENS[index]
      local part = max(0, min(1, typed - (index - 1)))

      if part <= 0 then
        hideTokens(index)
        break
      end

      local radius, r, g, b = ringR, token.r, token.g, token.b

      if both > 0 then
        local x = wrap(th - (token.a + token.len / 2))

        if x < 1.8 then
          radius = radius + pulse * exp(-3 * x) * cos(9 * x) * both

          local k = exp(-2.2 * x) * both
          local tr, tg, tb = colorGreen[1], colorGreen[2], colorGreen[3]

          if x < 0.5 then
            tr, tg, tb = 1, 1, 1
          end

          r = r + (tr - r) * k
          g = g + (tg - g) * k
          b = b + (tb - b) * k
        end
      end

      local length = token.len * part
      local count = min(token.count, max(1, ceil(length / PIECE - 0.001)))
      local pieces = tokenSet[index]

      for piece = 1, token.count do
        if piece <= count then
          local center

          if count == 1 then
            center = token.a + length / 2
          else
            center = token.a + PIECE / 2 + (piece - 1) * (length - PIECE) / (count - 1)
          end

          ring(pieces[piece], center, radius, r, g, b, alpha)
        else
          pieces[piece]:Hide()
        end
      end

      endA = token.a + length
    end

    if both < 0.5 then
      local ca = -pi / 2 + t * 0.7

      if sel < 1 then
        ca = endA + 0.05
      end

      if sel < 1 or (t * 2 % 1) < 0.6 then
        spot(cursor, ca, ringR, 1, 1, 1, 1)
      else
        cursor:Hide()
      end
    else
      cursor:Hide()
    end
  end

  local function drawTrail(th, both)
    if act <= 0 then
      hideTrail()
      return
    end

    ensureTrail()

    local span = 2.4

    for index = 1, TRAIL_COUNT do
      local f = (index - 0.5) / TRAIL_COUNT
      local a = th - span * (1 - f) + span / TRAIL_COUNT * 0.5

      ring(
        trail[index],
        a,
        orbit(a, both),
        BLUE_FROM[1] + BLUE_STEP[1] * f,
        BLUE_FROM[2] + BLUE_STEP[2] * f,
        BLUE_FROM[3] + BLUE_STEP[3] * f,
        f * act
      )
    end

    spot(head, th, orbit(th, both), act, 1, 1, 1)
  end

  local function drawTicks(th, both)
    local q = 2

    if both > 0.9 then
      q = wrap(th + pi / 2) / TAU / 0.16
    end

    if q >= 1 then
      hideTicks()
      return
    end

    ensureTicks()

    local inner = tickBase + tickRise * ease(q)
    local length = (4 * (1 - q) + 0.5) * unit
    local box = length * 32 / 22

    for index = 1, TICK_COUNT do
      local tick = ticks[index]

      tick:SetWidth(box)
      tick:SetHeight(box)
      spot(tick, (index - 1) * TAU / TICK_COUNT + 0.2, inner + length / 2, 1 - q, SPARK[1], SPARK[2], SPARK[3])
    end
  end

  local function draw()
    if sel <= 0 and act <= 0 then
      hideAll()
      return
    end

    local th = t * 2.2
    local both = min(sel, act)

    drawTokens(th, both)
    drawTrail(th, both)
    drawTicks(th, both)
  end

  function engine.set(selected, active)
    selected = selected and 1 or 0
    active = active and 1 or 0

    selTarget, actTarget = selected, active

    if selected == 0 and active == 0 then
      sel, act = 0, 0
      hideAll()
    end
  end

  function engine.step(dt)
    if dt <= 0 then
      sel, act = selTarget, actTarget
      t = REST_TIME
    else
      t = t + dt
      sel, act = EbonAPI.BuildMark.glide(sel, act, selTarget, actTarget, dt)
    end

    draw()
  end

  return engine
end

EbonAPI.BuildMark.register("VSCode", { build = build })
