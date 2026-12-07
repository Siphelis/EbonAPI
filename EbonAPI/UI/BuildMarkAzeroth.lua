if not (EbonAPI and EbonAPI.BuildMark and EbonAPI.BuildMark.register) then return end

local BuildMark = EbonAPI.BuildMark

local cos, sin, ceil, min, max, pi = math.cos, math.sin, math.ceil, math.min, math.max, math.pi
local deg, floor = math.deg, math.floor

local TAU = pi * 2
local BAR = "Interface\\AddOns\\EbonAPI\\Media\\BuildMark\\Barre"
local RING = "Interface\\AddOns\\EbonAPI\\Media\\Astrolabe\\AnneauFin"

local RING_FILL = 0.914
local BAR_LENGTH = 0.75
local TICKS = 24
local TRAIL = 10
local ACTIVE_RADII = { 19.3, 19.9, 20.5 }
local TRAIL_RADIUS = 19.9
local TRAIL_SIDE = 9.6
local SUN_RADIUS = 20.4
local LONG_RAY = 6
local SHORT_RAY = 3
local FLASH_RADIUS = 19.9
local STILL_TIME = 1.3
local STILL_SINCE = 9

local GOLD_R, GOLD_G, GOLD_B = 1, 0.82, 0
local PALE_R, PALE_G, PALE_B = 1, 0.953, 0.69
local DARK_R, DARK_G, DARK_B = 0.659, 0.486, 0.039
local SWEEP_R, SWEEP_G, SWEEP_B = 1, 0.941, 0.667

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

local function build(mark)
  local engine = {}
  local size = mark.size
  local unit = size / 40

  local selected, active = false, false
  local sel, act = 0, 0
  local t, ts = STILL_TIME, STILL_SINCE
  local rings, flash, trail, ticks

  local function radius(r)
    return BuildMark.radius(size, r)
  end

  local states = {}

  local function make(layer, path, over, blend)
    local texture = (over or mark.host):CreateTexture(nil, "OVERLAY", nil, layer)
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
    rings = {}
    for k = 1, #ACTIVE_RADII do
      rings[k] = make(1, RING, over, "ADD")
    end
    trail = {}
    for k = 1, TRAIL do
      trail[k] = make(2, BAR, over, "ADD")
    end
    ticks = {}
    for i = 1, TICKS do
      ticks[i] = make(3, BAR, over)
    end
    flash = make(4, RING, over)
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
      texture:SetWidth(side)
      texture:SetHeight(side)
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
    for i = 1, TICKS do vanish(ticks[i]) end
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
      local shown = ceil(TICKS * ease(sel))
      local rot = -t * 0.25 - pi / 2
      local alpha = min(1, sel * 1.5)
      local r1 = radius(SUN_RADIUS)

      for i = 1, TICKS do
        local tick = ticks[i]
        if i <= shown then
          local a = rot + (i - 1) * TAU / TICKS
          local reach = (i - 1) % 6 == 0 and LONG_RAY or SHORT_RAY
          local w = 1.2
          local r, g, b = GOLD_R, GOLD_G, GOLD_B

          if act > 0 then
            local d = wrap(sweep - a)
            if d > pi then d = TAU - d end
            local boost = max(0, 1 - d / 0.55) * act
            reach = reach + 3.5 * boost
            w = w + boost
            if boost > 0.4 then r, g, b = PALE_R, PALE_G, PALE_B end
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

      if ts < 0.4 then
        local p = ts / 0.4
        local rf = FLASH_RADIUS + 13 * ease(p)
        put(flash, 0, 0, 2 * radius(rf) / RING_FILL, nil, PALE_R, PALE_G, PALE_B, 1 - p)
      else
        vanish(flash)
      end
    else
      for i = 1, TICKS do vanish(ticks[i]) end
      vanish(flash)
    end
  end

  function engine.set(isSelected, isActive)
    isSelected = isSelected and true or false
    isActive = isActive and true or false

    if isSelected and not selected then
      ts = 0
    end

    selected, active = isSelected, isActive

    if not (selected or active) then
      sel, act = 0, 0
      t, ts = STILL_TIME, STILL_SINCE
      hideAll()
      return
    end

    draw()
  end

  function engine.step(dt)
    if not (selected or active) then return end

    local targetSel = selected and 1 or 0
    local targetAct = active and 1 or 0

    if not dt or dt <= 0 then
      sel, act = targetSel, targetAct
      t, ts = STILL_TIME, STILL_SINCE
    else
      t = t + dt
      ts = ts + dt
      sel, act = EbonAPI.BuildMark.glide(sel, act, targetSel, targetAct, dt)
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
