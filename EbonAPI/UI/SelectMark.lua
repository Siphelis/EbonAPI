EbonAPI = EbonAPI or {}

local floor, min, max = math.floor, math.min, math.max
local pairs = pairs

local SelectMark = {}
EbonAPI.SelectMark = SelectMark

local POINT = "Interface\\AddOns\\EbonAPI\\Media\\SelectMark\\Point"

local SIDE_TIME, RAMP, BIRTH, FADE, TRAIL = 2, 0.4, 0.35, 0.3, 0.9
local SAMPLES = 10
local HEAD, CORE, TAIL_FROM, TAIL_TO = 8, 3.5, 6, 2
local TAIL_ALPHA = 0.85
local DT_MAX = 0.05
local MIN_SPEED = 0.25 / SIDE_TIME

local states = setmetatable({}, { __mode = "k" })
local live = {}
local liveCount = 0
local driver

local function place(texture, host, w, h, d, size)
  local s = d % 4
  local k = floor(s)
  local f = s - k
  local x, y

  if k == 0 then
    x, y = f * w, 0
  elseif k == 1 then
    x, y = w, f * h
  elseif k == 2 then
    x, y = w - f * w, h
  else
    x, y = 0, h - f * h
  end

  texture:ClearAllPoints()
  texture:SetPoint("CENTER", host, "TOPLEFT", x, -y)
  texture:SetWidth(size)
  texture:SetHeight(size)
end

local function build(state)
  local host = state.host
  local dots = {}

  for p = 1, 4 do
    local dot = { trail = {} }

    for s = 1, SAMPLES do
      local t = host:CreateTexture(nil, "OVERLAY")
      t:SetTexture(POINT)
      t:SetBlendMode("ADD")
      t:Hide()
      dot.trail[s] = t
    end

    dot.head = host:CreateTexture(nil, "OVERLAY")
    dot.head:SetTexture(POINT)
    dot.head:SetBlendMode("ADD")
    dot.head:Hide()

    dot.core = host:CreateTexture(nil, "OVERLAY")
    dot.core:SetTexture(POINT)
    dot.core:SetBlendMode("ADD")
    dot.core:Hide()

    dots[p] = dot
  end

  state.dots = dots
end

local function hideAll(state)
  local dots = state.dots

  if not dots then
    return
  end

  for p = 1, 4 do
    local dot = dots[p]

    dot.head:Hide()
    dot.core:Hide()

    for s = 1, SAMPLES do
      dot.trail[s]:Hide()
    end
  end
end

local function draw(state)
  local dots = state.dots
  local host = state.host
  local w, h = state.w, state.h
  local u = min(w, h) / 40
  local r, g, b = state.r, state.g, state.b
  local birth = min(1, state.age / BIRTH)
  local left = 1

  if state.mode == "leaving" then
    left = max(0, min(1, (state.target - state.d) / FADE))
  end

  local trail = min(TRAIL, state.d)

  if state.mode == "leaving" then
    trail = trail * max(0.15, left)
  end

  local sizeK = (0.5 + 0.5 * birth) * (0.4 + 0.6 * left)
  local alpha = birth * left

  for p = 1, 4 do
    local dot = dots[p]
    local base = p - 1 + state.d

    place(dot.head, host, w, h, base, HEAD * u * sizeK)
    place(dot.core, host, w, h, base, CORE * u * sizeK)

    if alpha > 0.01 then
      dot.head:SetVertexColor(r, g, b, alpha)
      dot.head:Show()
      dot.core:SetVertexColor(1, 1, 1, alpha)
      dot.core:Show()
    else
      dot.head:Hide()
      dot.core:Hide()
    end

    for s = 1, SAMPLES do
      local f = s / (SAMPLES + 1)
      local a = (1 - f) * TAIL_ALPHA * alpha
      local t = dot.trail[s]

      if a > 0.01 then
        place(t, host, w, h, base - trail * f, (TAIL_FROM - (TAIL_FROM - TAIL_TO) * f) * u * sizeK)
        t:SetVertexColor(r, g, b, a)
        t:Show()
      else
        t:Hide()
      end
    end
  end
end

local function relist()
  local count = 0

  for _, state in pairs(states) do
    if state.mode ~= "off" then
      count = count + 1
      live[count] = state
    end
  end

  for index = count + 1, liveCount do
    live[index] = nil
  end

  liveCount = count

  if count > 0 then
    if driver then
      driver:Show()
    end
  elseif driver then
    driver:Hide()
  end
end

local function tick(_, elapsed)
  local dt = min(elapsed, DT_MAX)
  local changed = false

  for index = 1, liveCount do
    local state = live[index]

    if state.button:IsVisible() then
      state.age = state.age + dt
      state.d = state.d + dt * max(min(1, state.age / RAMP) / SIDE_TIME, MIN_SPEED)

      if state.mode == "leaving" and state.d >= state.target then
        state.mode = "off"
        hideAll(state)
        changed = true
      else
        draw(state)
      end
    elseif state.mode == "leaving" then
      state.mode = "off"
      hideAll(state)
      changed = true
    end
  end

  if changed then
    relist()
  end
end

local function ensureDriver()
  if not driver then
    driver = CreateFrame("Frame", nil, UIParent)
    driver:SetScript("OnUpdate", tick)
  end
end

function SelectMark.set(button, selected, r, g, b)
  local state = states[button]

  if not state then
    if not selected then
      return
    end

    local host = CreateFrame("Frame", nil, button)

    host:SetFrameLevel(button:GetFrameLevel() + 1)
    host:SetAllPoints(button)

    state = { button = button, host = host, mode = "off", d = 0, age = 0, target = 0, w = 40, h = 40, r = 1, g = 1, b = 1 }
    states[button] = state
  end

  if selected then
    state.r, state.g, state.b = r or 1, g or 1, b or 1
    state.w = button:GetWidth()
    state.h = button:GetHeight()

    if not state.dots then
      build(state)
    end

    if state.mode == "off" then
      state.d = 0
      state.age = 0
    end

    local was = state.mode
    state.mode = "on"

    if was == "off" then
      ensureDriver()
      relist()
    end

    draw(state)
  elseif state.mode == "on" then
    state.mode = "leaving"
    state.target = floor(state.d + 1e-6) + 1
  end
end

function SelectMark.selected(button)
  local state = states[button]

  return state ~= nil and state.mode == "on"
end
