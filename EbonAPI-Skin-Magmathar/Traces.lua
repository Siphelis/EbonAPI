if not (EbonAPI and EbonAPI.BuildMark and EbonAPI.BuildMark.register) then return end

local BuildMark = EbonAPI.BuildMark

local sin, cos, atan2, sqrt, min, max, deg = math.sin, math.cos, math.atan2, math.sqrt, math.min, math.max, math.deg
local PI = math.pi

local BASE = "Interface\\AddOns\\EbonAPI-Skin-Magmathar\\Media\\"
local T_TRAIT = BASE .. "Traces\\Trait"
local T_EMBER = BASE .. "Rune\\Escarbille"
local T_RING = BASE .. "Coulee\\Anneau"

local FRAC = 10 / 32

local NCRACK = 6
local NPART = 4
local NRING = 3
local NEMBER = 3
local RING_OUT = { 14, 11, 8 }
local EMBER_SIZE = 6

local CRUST_R, CRUST_G, CRUST_B = 96 / 255, 22 / 255, 10 / 255
local DARK_R, DARK_G, DARK_B = 122 / 255, 28 / 255, 6 / 255
local MID_R, MID_G, MID_B = 1, 90 / 255, 31 / 255
local HOT_R, HOT_G, HOT_B = 1, 210 / 255, 122 / 255
local COLD_R, COLD_G, COLD_B = 138 / 255, 46 / 255, 18 / 255
local MOTE_R, MOTE_G, MOTE_B = 1, 190 / 255, 90 / 255
local SPARK_R, SPARK_G, SPARK_B = 1, 179 / 255, 71 / 255

local CX, CY, CA = {}, {}, {}

for k = 1, NCRACK do
  local kk = k - 1
  local a0 = kk * 1.047 + 0.3 * sin(kk * 7.1)
  CA[k] = a0
  for j = 1, NPART + 1 do
    local jj = j - 1
    local r = 21.5 + jj * 3.1
    local a = a0 + (jj % 2 == 1 and 1 or -1) * 0.11 * (0.6 + 0.4 * sin(kk * 3.3 + jj))
    CX[(k - 1) * (NPART + 1) + j] = cos(a) * r
    CY[(k - 1) * (NPART + 1) + j] = -sin(a) * r
  end
end

local function ease(x)
  if x < 0 then x = 0 elseif x > 1 then x = 1 end
  local u = 1 - x
  return 1 - u * u * u
end

local function heat(h)
  if h < 0.5 then
    local k = h * 2
    return DARK_R + (MID_R - DARK_R) * k, DARK_G + (MID_G - DARK_G) * k, DARK_B + (MID_B - DARK_B) * k
  end
  local k = (h - 0.5) * 2
  return MID_R + (HOT_R - MID_R) * k, MID_G + (HOT_G - MID_G) * k, MID_B + (HOT_B - MID_B) * k
end

local function build(mark)
  local engine = {}
  local host, anchor, size = mark.host, mark.anchor, mark.size
  local u = BuildMark.radius(size, 1)

  local PX, PY = {}, {}
  for i = 1, NCRACK * (NPART + 1) do
    PX[i], PY[i] = CX[i] * u, CY[i] * u
  end

  local cracks, ring, embers, motes
  local selected, active = false, false
  local sel, act, clock = 0, 0, 0

  local function make(layer, path, blend)
    local texture = host:CreateTexture(nil, "OVERLAY", nil, layer)
    texture:SetTexture(path)
    if blend then texture:SetBlendMode("ADD") end
    texture:SetPoint("CENTER", anchor, "CENTER", 0, 0)
    texture:Hide()
    return texture
  end

  local function ensure()
    if cracks then return end
    cracks, ring, embers, motes = {}, {}, {}, {}
    for i = 1, NRING do
      ring[i] = make(i, T_RING, false)
      ring[i]:SetWidth(size + RING_OUT[i])
      ring[i]:SetHeight(size + RING_OUT[i])
    end
    ring[1]:SetVertexColor(CRUST_R, CRUST_G, CRUST_B)
    ring[2]:SetVertexColor(MID_R, MID_G, MID_B)
    ring[3]:SetVertexColor(SPARK_R, SPARK_G, SPARK_B)
    for i = 1, NCRACK * NPART do cracks[i] = make(4, T_TRAIT, false) end
    for i = 1, NCRACK do motes[i] = make(5, T_EMBER, true) end
    for i = 1, NEMBER do embers[i] = make(6, T_EMBER, true) end
  end

  local function dot(texture, x, y, w, r, g, b, a)
    texture:ClearAllPoints()
    texture:SetPoint("CENTER", anchor, "CENTER", x, y)
    texture:SetWidth(w)
    texture:SetHeight(w)
    texture:SetVertexColor(r, g, b)
    texture:SetAlpha(a)
    texture:Show()
  end

  local function hideAll()
    if not cracks then return end
    for i = 1, NCRACK * NPART do cracks[i]:Hide() end
    for i = 1, NRING do ring[i]:Hide() end
    for i = 1, NEMBER do embers[i]:Hide() end
    for i = 1, NCRACK do motes[i]:Hide() end
  end

  local function draw(t)
    ensure()
    local both = min(sel, act)

    if sel > 0 then
      local prog = ease(sel) * NPART
      for k = 1, NCRACK do
        local row = (k - 1) * (NPART + 1)
        for j = 1, NPART do
          local texture = cracks[(k - 1) * NPART + j]
          local part = prog - (j - 1)
          if part > 1 then part = 1 end
          if part <= 0 then
            texture:Hide()
          else
            local x1, y1 = PX[row + j], PY[row + j]
            local dx, dy = (PX[row + j + 1] - x1) * part, (PY[row + j + 1] - y1) * part
            local h = 0.5 + 0.5 * sin((j - 1) * 1.3 - t * 5 + (k - 1) * 1.7)
            local r, g, b = COLD_R, COLD_G, COLD_B
            if both > 0 then
              local hr, hg, hb = heat(0.35 + 0.65 * h)
              r, g, b = r + (hr - r) * both, g + (hg - g) * both, b + (hb - b) * both
            end
            local thick = max(1.5, (2.2 - (j - 1) * 0.35 + 0.5 * both) * u)
            local length = sqrt(dx * dx + dy * dy)
            texture:ClearAllPoints()
            texture:SetPoint("CENTER", anchor, "CENTER", x1 + dx * 0.5, y1 + dy * 0.5)
            texture:SetTexCoord(BuildMark.turned(deg(atan2(dy, dx))))
            local side = max(length * 1.15, thick / FRAC)
            texture:SetWidth(side)
            texture:SetHeight(side)
            texture:SetVertexColor(r, g, b)
            texture:SetAlpha(1)
            texture:Show()
          end
        end

        local mote = motes[k]
        if both > 0.5 then
          local p = (t * 0.8 + (k - 1) * 0.37) % 1
          local a = CA[k] - 0.06
          local rr = (34 + p * 4.5) * u
          local w = max(5, 2.6 * u * (1 - p * 0.5))
          dot(mote, cos(a) * rr, -sin(a) * rr, w, MOTE_R, MOTE_G, MOTE_B, (1 - p) * both)
        else
          mote:Hide()
        end
      end
    else
      for i = 1, NCRACK * NPART do cracks[i]:Hide() end
      for i = 1, NCRACK do motes[i]:Hide() end
    end

    if act > 0 then
      local breathe = 0.5 + 0.5 * sin(t * 1.5)
      ring[1]:SetAlpha(act)
      ring[2]:SetAlpha(act)
      ring[3]:SetAlpha((0.45 + 0.45 * breathe) * act)
      for i = 1, NRING do ring[i]:Show() end
      for e = 0, NEMBER - 1 do
        local pe = (t * 0.45 + e * 0.33) % 1
        local ae = -PI * 0.5 + (e - 1) * 0.7
        local rr = 23 * u
        local ex = cos(ae) * rr + sin(t * 2 + e) * 1.5 * u
        local ey = -sin(ae) * rr + pe * 12 * u
        dot(embers[e + 1], ex, ey, EMBER_SIZE, SPARK_R, SPARK_G, SPARK_B, sin(PI * pe) * act)
      end
    else
      for i = 1, NRING do ring[i]:Hide() end
      for i = 1, NEMBER do embers[i]:Hide() end
    end
  end

  function engine.set(isSelected, isActive)
    isSelected = isSelected and true or false
    isActive = isActive and true or false
    selected, active = isSelected, isActive
    if not (selected or active) then
      sel, act = 0, 0
      hideAll()
      return
    end
    draw(clock)
  end

  function engine.step(dt)
    if not (selected or active) then return end
    if dt <= 0 then
      sel = selected and 1 or 0
      act = active and 1 or 0
      draw(1.3)
      return
    end
    clock = clock + dt
    sel, act = EbonAPI.BuildMark.glide(sel, act, selected and 1 or 0, active and 1 or 0, dt)
    draw(clock)
  end

  return engine
end

EbonAPI.BuildMark.register("Magmathar", { build = build })
