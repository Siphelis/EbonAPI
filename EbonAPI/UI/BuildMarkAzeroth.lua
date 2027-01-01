if not (EbonAPI and EbonAPI.BuildMark and EbonAPI.BuildMark.register) then return end

local BuildMark = EbonAPI.BuildMark

local ipairs = ipairs
local cos, sin, ceil, min, max, pi, deg, floor = math.cos, math.sin, math.ceil, math.min, math.max, math.pi, math.deg, math.floor

local TAU = pi * 2
local BAR = "Interface\\AddOns\\EbonAPI\\Media\\BuildMark\\Barre"
local RING = "Interface\\AddOns\\EbonAPI\\Media\\Astrolabe\\AnneauFin"

local RING_FILL, BAR_LENGTH, TICKS, TRAIL = 0.914, 0.75, 24, 10
local ACTIVE_RADII = { 19.3, 19.9, 20.5 }
local TRAIL_RADIUS, TRAIL_SIDE, SUN_RADIUS, LONG_RAY, SHORT_RAY, FLASH_RADIUS, STILL_TIME, STILL_SINCE = 19.9, 9.6, 20.4, 6, 3, 19.9, 1.3, 9

local GOLD_R, GOLD_G, GOLD_B = 1, 0.82, 0
local PALE_R, PALE_G, PALE_B = 1, 0.953, 0.69
local DARK_R, DARK_G, DARK_B = 0.659, 0.486, 0.039
local SWEEP_R, SWEEP_G, SWEEP_B = 1, 0.941, 0.667
local VOID_R, VOID_G, VOID_B = 0.09, 0.063, 0.051
local WHOLE = { 0, 0 }
local CORNERS = { { -1, -1 }, { -1, 1 }, { 1, 1 }, { 1, -1 } }
local BLEND, EDGE = 0.16, 0.08

local function ease(x)
  if x < 0 then x = 0 elseif x > 1 then x = 1 end
  local k = 1 - x
  return 1 - k * k * k
end

local function wrap(a)
  a = a % TAU
  if a < 0 then a = a + TAU end
  return a
end

local function mix(k, r, g, b, r2, g2, b2)
  return r + (r2 - r) * k, g + (g2 - g) * k, b + (b2 - b) * k
end

local function build(mark)
  local engine = {}
  local size = mark.size
  local unit = size / 40

  local rise = mark.rise
  local selected, active, spent = false, false, false
  local sel, act = 0, 0
  local t, ts = STILL_TIME, STILL_SINCE
  local rings, flash, trail, ticks
  local quarters, count, folds = mark.quarters, mark.ticks or TICKS, {}

  for q, quarter in ipairs(quarters or folds) do
    local part = quarter.lit and 1 or 0

    folds[q] = { part = part, target = part, since = STILL_SINCE }
  end

  local radius = function(r) return BuildMark.radius(size, r) end
  local states = {}

  local function make(over, layer, path, blend)
    local texture = over:CreateTexture(nil, layer)
    texture:SetTexture(path)
    texture:SetBlendMode(blend or "BLEND")
    texture:SetPoint("CENTER", mark.anchor, "CENTER", 0, 0)
    texture:SetAlpha(0)
    texture:Hide()
    states[texture] = { anchor = mark.anchor, x = 0, y = 0, shown = false, alpha = 0 }
    return texture
  end

  local function ensure()
    if rings then return end
    local over = CreateFrame("Frame", nil, mark.button)
    over:SetAllPoints(mark.button)
    over:SetFrameLevel(mark.button:GetFrameLevel() + 1)
    over:EnableMouse(false)
    rings, trail, ticks = {}, {}, {}
    for k = 1, #ACTIVE_RADII do rings[k] = make(over, "BACKGROUND", RING, "ADD") end
    for k = 1, TRAIL do trail[k] = make(over, "BORDER", BAR, "ADD") end
    for i = 1, count do ticks[i] = make(over, "ARTWORK", BAR) end
    flash = make(over, "OVERLAY", RING)

    for q, fold in ipairs(folds) do
      local left, top = (CORNERS[q][1] + 1) / 4, (1 - CORNERS[q][2]) / 4

      fold.flash = make(over, "OVERLAY", RING)
      fold.flash:SetTexCoord(left, left + 0.5, top, top + 0.5)
    end
  end

  local function put(texture, x, y, side, turn, r, g, b, a)
    local state = states[texture]

    if state.anchor ~= mark.anchor then
      texture:ClearAllPoints()
      state.anchor, state.x, state.y = mark.anchor, nil, nil
    end

    if state.x ~= x or state.y ~= y then
      texture:SetPoint("CENTER", mark.anchor, "CENTER", x, y)
      state.x, state.y = x, y
    end

    if state.side ~= side then
      texture:SetSize(side, side)
      state.side = side
    end

    if turn then
      local key = floor(turn + 0.5) % 360

      if state.key ~= key then
        texture:SetTexCoord(BuildMark.turned(turn))
        state.key = key
      end
    end

    if state.r ~= r or state.g ~= g or state.b ~= b then
      texture:SetVertexColor(r, g, b)
      state.r, state.g, state.b = r, g, b
    end

    if state.alpha ~= a then
      texture:SetAlpha(a)
      state.alpha = a
    end

    if not state.shown then
      texture:Show()
      state.shown = true
    end
  end

  local function vanish(texture)
    local state = states[texture]

    if state.shown then
      texture:Hide()
      state.shown = false
    end
  end

  local function hideAll()
    if not rings then return end
    for k = 1, #rings do vanish(rings[k]) end
    vanish(flash)
    for k = 1, TRAIL do vanish(trail[k]) end
    for i = 1, count do vanish(ticks[i]) end
    for _, fold in ipairs(folds) do vanish(fold.flash) end
  end

  local function burst(texture, since, share, corner)
    if since >= 0.4 then return vanish(texture) end

    local p = since / 0.4
    local side = 2 * radius(FLASH_RADIUS + 13 * ease(p)) / RING_FILL * share

    put(texture, corner[1] * side / 2, corner[2] * side / 2, side, nil, PALE_R, PALE_G, PALE_B, 1 - p)
  end

  local function tint(q, part)
    q = q % 4 + 1

    local quarter = quarters[q]
    local color = quarter.color

    if part < ease(folds[q].part) then
      return true, mix(quarter.hover and 0.35 or 0, color[1], color[2], color[3], 1, 1, 1)
    end

    return false, mix(quarter.hover and 0.5 or 0.32, VOID_R, VOID_G, VOID_B, color[1], color[2], color[3])
  end

  local function shade(a)
    local turn = wrap(a - pi / 2) / (pi / 2)
    local q = floor(turn)
    local part = turn - q
    local lit, r, g, b = tint(q, part)

    if part < EDGE then
      local _, r2, g2, b2 = tint(q - 1, 0.999)

      return lit, mix(0.5 - part / BLEND, r, g, b, r2, g2, b2)
    elseif part > 1 - EDGE then
      local _, r2, g2, b2 = tint(q + 1, 0)

      return lit, mix((part - 1 + EDGE) / BLEND, r, g, b, r2, g2, b2)
    end

    return lit, r, g, b
  end

  local function draw()
    ensure()

    if act > 0 then
      for k = 1, #ACTIVE_RADII do
        put(rings[k], 0, 0, 2 * radius(ACTIVE_RADII[k]) / RING_FILL, nil, DARK_R, DARK_G, DARK_B, act)
      end
    else
      for k = 1, #rings do vanish(rings[k]) end
    end

    local sweep = t * 2.1

    if act > 0 then
      local rt = radius(TRAIL_RADIUS)
      for k = 1, TRAIL do
        local a = sweep - 1.0 + (k - 1) * 0.1 + 0.05
        put(trail[k], cos(a) * rt, -sin(a) * rt, TRAIL_SIDE, -deg(a), SWEEP_R, SWEEP_G, SWEEP_B, act * k / TRAIL)
      end
    else
      for k = 1, TRAIL do vanish(trail[k]) end
    end

    if sel > 0 then
      local shown = ceil(count * (rise and sel or ease(sel)))
      local rot = -t * 0.25 - pi / 2
      local alpha = min(1, sel * 1.5)
      local r1 = radius(SUN_RADIUS)

      for i = 1, count do
        local tick = ticks[i]
        if i <= shown then
          local a = rot + (i - 1) * TAU / count
          local reach = (i - 1) % 6 == 0 and LONG_RAY or SHORT_RAY
          local w = 1.2
          local lit, r, g, b = true, GOLD_R, GOLD_G, GOLD_B

          if quarters then lit, r, g, b = shade(a) end

          if act > 0 and lit then
            local d = wrap(sweep - a)
            if d > pi then d = TAU - d end
            local boost = max(0, 1 - d / 0.55) * act
            reach = reach + 3.5 * boost
            w = w + boost
            if boost > 0.4 then r, g, b = mix(quarters and 0.7 or 1, r, g, b, PALE_R, PALE_G, PALE_B) end
          end

          local length = reach * unit
          local side = max(length / BAR_LENGTH, w * unit * 4, 4)
          local span = side * BAR_LENGTH
          local mid = r1 + span * 0.5
          put(tick, cos(a) * mid, -sin(a) * mid, side, -deg(a) - 90, r, g, b, alpha)
        else
          vanish(tick)
        end
      end
    else
      for i = 1, count do vanish(ticks[i]) end
    end

    burst(flash, (sel > 0 or spent) and ts or STILL_SINCE, 1, WHOLE)

    for q, fold in ipairs(folds) do burst(fold.flash, sel > 0 and fold.since or STILL_SINCE, 0.5, CORNERS[q]) end
  end

  function engine.set(isSelected, isActive)
    isSelected = isSelected and true or false
    isActive = isActive and true or false

    if isSelected and not selected then
      ts = rise and STILL_SINCE or 0
    end

    selected, active, spent = isSelected, isActive, false

    if not (selected or active) then
      sel, act = 0, 0
      t, ts = STILL_TIME, STILL_SINCE
      hideAll()
      return
    end

    draw()
  end

  function engine.burst()
    sel, act, ts, spent = 0, 0, 0, true
  end

  function engine.step(dt)
    dt = dt or 0

    if not (selected or active) then return end

    local targetSel = selected and not spent and (mark.part or 1) or 0
    local targetAct = active and not spent and 1 or 0

    local still = dt <= 0

    if still then
      sel, act = targetSel, targetAct
      t, ts = STILL_TIME, STILL_SINCE
    else
      t = t + dt
      ts = ts + dt
      sel, act = EbonAPI.BuildMark.glide(sel, act, targetSel, targetAct, dt, rise)
    end

    for q, fold in ipairs(folds) do
      local target = quarters[q].lit and 1 or 0

      if quarters[q].replay then
        quarters[q].replay = nil
        fold.part, fold.target = 0, 0
      end

      fold.since = still and STILL_SINCE or target > fold.target and 0 or fold.since + dt
      fold.target = target
      fold.part = EbonAPI.BuildMark.glide(fold.part, 0, target, 0, dt)
    end

    draw()
  end

  local light = {}

  function engine.light()
    light.selected = sel > 0 and ease(sel) or 0
    light.active = act
    light.sweep = deg(t * 2.1) + 90
    light.turn = deg(-t * 0.25)
    light.flash = sel > 0 and max(0, 1 - ts / 0.4) or 0

    return light
  end

  return engine
end

EbonAPI.BuildMark.register("Azeroth", { build = build })
