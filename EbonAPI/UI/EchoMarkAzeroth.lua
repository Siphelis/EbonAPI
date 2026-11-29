if not (EbonAPI and EbonAPI.EchoMark and EbonAPI.EchoMark.register) then return end

local EchoMark = EbonAPI.EchoMark

local floor, min, max = math.floor, math.min, math.max

local ASTRO = "Interface\\AddOns\\EbonAPI\\Media\\Astrolabe\\"
local OWN = "Interface\\AddOns\\EbonAPI\\Media\\EchoMark\\"
local LIMB = ASTRO .. "Graduations.tga"
local FINE = ASTRO .. "AnneauFin.tga"
local SPIKE = OWN .. "PointeAze.tga"
local ARROW = OWN .. "Fleche.tga"

local GOLD_R, GOLD_G, GOLD_B = 1, 0.82, 0
local RED_R, RED_G, RED_B = 1, 0.267, 0.267

local BEAT_PERIOD = 0.8
local STRIKE = 0.14
local SPIN_SLOW = 14
local SWAP_PERIOD = 0.8
local SWAP_MOVE = 0.34

local function backOut(e, c1)
  local k = e - 1
  return 1 + (c1 + 1) * k * k * k + c1 * k * k
end

local function build(mark)
  local engine = {}
  local role
  local t = 0
  local want, drop

  local function layer(n, path, r, g, b)
    local texture = mark.host:CreateTexture(nil, "BACKGROUND", nil, n)
    texture:SetTexture(path)
    texture:SetVertexColor(r, g, b)
    texture:SetPoint("CENTER", mark.anchor, "CENTER", 0, 0)
    texture:SetAlpha(0)
    texture:Hide()
    return texture
  end

  local function makeWant()
    local size = mark.size
    local limbSize = size * 1.7
    local fineSize = size * 1.58
    local set = {
      limb = layer(2, LIMB, GOLD_R, GOLD_G, GOLD_B),
      fine = layer(1, FINE, GOLD_R, GOLD_G, GOLD_B),
      spikes = {},
    }

    set.limb:SetWidth(limbSize)
    set.limb:SetHeight(limbSize)
    set.fine:SetWidth(fineSize)
    set.fine:SetHeight(fineSize)

    for index = 1, 4 do
      local spike = layer(3, SPIKE, GOLD_R, GOLD_G, GOLD_B)
      spike:SetWidth(9)
      spike:SetHeight(9)
      spike:SetTexCoord(EchoMark.turned(-(index - 1) * 90))
      set.spikes[index] = spike
    end

    return set
  end

  local function makeDrop()
    local size = mark.size * 1.8
    local set = { layer(3, ARROW, RED_R, RED_G, RED_B), layer(3, ARROW, RED_R, RED_G, RED_B) }

    for index = 1, 2 do
      set[index]:SetWidth(size)
      set[index]:SetHeight(size)
    end

    return set
  end

  local DIRS = { { 0, 1 }, { 1, 0 }, { 0, -1 }, { -1, 0 } }

  local function drawWant(still)
    local limbAngle, alpha, dist

    local rest = mark.size * 0.5 + 10.5

    if still then
      limbAngle, alpha, dist = 20, 1, rest - 2
    else
      local e = min(t / 0.9, 1)
      limbAngle = 300 * (1 - e) * (1 - e) * (1 - e) + SPIN_SLOW * t
      alpha = min(t / 0.12, 1)

      local arrive = min(t / 0.5, 1)
      local pull = 0

      if t > 0.5 then
        local p = ((t - 0.5) / BEAT_PERIOD) % 1

        if p < STRIKE then
          local f = p / STRIKE
          pull = f * f
        else
          local f = 1 - (p - STRIKE) / (1 - STRIKE)
          pull = f * f * f
        end
      end

      dist = rest + 16 * (1 - backOut(arrive, 2.2)) - 5 * pull
    end

    want.limb:SetAlpha(alpha)
    want.limb:SetTexCoord(EchoMark.turned(-limbAngle))
    want.fine:SetAlpha(alpha)

    for index = 1, 4 do
      local spike = want.spikes[index]
      local dir = DIRS[index]

      spike:ClearAllPoints()
      spike:SetPoint("CENTER", mark.anchor, "CENTER", dir[1] * dist, dir[2] * dist)
      spike:SetAlpha(alpha)
    end
  end

  local function drawDrop(still)
    local angle, alpha, scale = 0, 1, 1

    if not still then
      local cycle = floor(t / SWAP_PERIOD)
      local phase = t - cycle * SWAP_PERIOD
      local f = min(phase / SWAP_MOVE, 1)

      angle = 180 * (cycle + backOut(f, 0.9))
      alpha = min(t / 0.15, 1)
      scale = 1 + 0.3 * max(0, 1 - backOut(min(t / 0.3, 1), 1.4))
    end

    local size = mark.size * 1.8 * scale

    for index = 1, 2 do
      local arrow = drop[index]

      arrow:SetWidth(size)
      arrow:SetHeight(size)
      arrow:SetAlpha(alpha)
      arrow:SetTexCoord(EchoMark.turned(-(angle + (index - 1) * 180)))
    end
  end

  local function hideAll()
    if want then
      want.limb:Hide()
      want.fine:Hide()

      for index = 1, 4 do
        want.spikes[index]:Hide()
      end
    end

    if drop then
      drop[1]:Hide()
      drop[2]:Hide()
    end
  end

  local function showWant()
    want.limb:Show()
    want.fine:Show()

    for index = 1, 4 do
      want.spikes[index]:Show()
    end
  end

  function engine.set(newRole)
    hideAll()
    role = newRole
    t = 0

    if role == "want" then
      want = want or makeWant()
      showWant()
      drawWant(false)
    elseif role == "drop" then
      drop = drop or makeDrop()
      drop[1]:Show()
      drop[2]:Show()
      drawDrop(false)
    end
  end

  function engine.step(dt)
    if not role then
      return
    end

    local still = not dt or dt <= 0

    if not still then
      t = t + dt
    end

    if role == "want" then
      drawWant(still)
    else
      drawDrop(still)
    end
  end

  return engine
end

EchoMark.register("Azeroth", { build = build })
