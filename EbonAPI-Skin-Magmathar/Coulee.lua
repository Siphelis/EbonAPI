local _, ns = ...
if not (EbonAPI and EbonAPI.EchoMark and EbonAPI.EchoMark.register) then return end

local sin, cos, exp, floor, abs = math.sin, math.cos, math.exp, math.floor, math.abs
local PI = math.pi

local BASE = "Interface\\AddOns\\EbonAPI-Skin-Magmathar\\Media\\"
local T_RING = BASE .. "Coulee\\Anneau"
local T_ETIN = BASE .. "Rune\\Etincelle"
local T_ESCA = BASE .. "Rune\\Escarbille"
local T_BRAISE = BASE .. "Coeur\\coeur-braise"
local T_FLASH = BASE .. "Coeur\\coeur-halo"

local SR, SG, SB = 96 / 255, 22 / 255, 10 / 255
local BR, BG, BB = 194 / 255, 51 / 255, 26 / 255
local VR, VG, VB = 1, 90 / 255, 31 / 255
local CR, CG, CB = 1, 179 / 255, 71 / 255

local MOVE = 1
local NEMBER = 6
local NERUPT = 16
local GLOW_MIN = 0.4
local GLOW_MAX = 0.85
local GLOW_PERIOD = 4
local NRING = 3
local ORBIT_OUT = 4
local ZONE_OUT = 9
local ERUPT_END = 2.5
local FLASH_UP = 0.25
local FLASH_DOWN = 0.6
local SHOCK_LEN = 0.9

local EANG, EREACH, EK, ELIFE, ESIZE, EDELAY, ETEX = {}, {}, {}, {}, {}, {}, {}
local ETEXTURES = { T_ETIN, T_ESCA, T_BRAISE }

local function hash(i, j)
  local v = sin(i * 12.9898 + j * 78.233) * 43758.5453
  return v - floor(v)
end

for i = 1, NERUPT do
  EANG[i] = (i - 1) * (2 * PI / NERUPT) + (hash(i, 1) - 0.5) * 0.35
  EREACH[i] = 0.1 + 0.3 * hash(i, 2)
  EK[i] = 1.6 + 1.6 * hash(i, 3)
  ELIFE[i] = 1.2 + 1.2 * hash(i, 4)
  ESIZE[i] = 5 + 4 * hash(i, 5)
  EDELAY[i] = 0.12 * hash(i, 6)
  ETEX[i] = ETEXTURES[(i - 1) % 3 + 1]
end

local function backgroundOn()
  local P = EbonAPI.Parameters
  local read = P and P.animating
  if type(read) ~= "function" then return true end
  return read() and true or false
end

local function emberCount()
  local P = EbonAPI.Parameters
  local read = P and P.animationDensity
  local d = type(read) == "function" and read() or 1
  if d <= 0 then return 0 end
  local n = math.floor(NEMBER * d + 0.5)
  return n < 1 and 1 or n
end

local function ensureHost(st)
  if st.hostReady then return end
  local host = st.mark.host
  local anchor = st.mark.anchor
  st.hostReady = true
  st.rings, st.embers, st.eb = {}, {}, {}
  local G = ns and ns.GOUTTES
  if G and G.orbite then
    st.orbite = G.orbite(host, anchor, st.mark.size * 0.5 + ORBIT_OUT)
  end
  for i = 1, NRING do
    local t = host:CreateTexture(nil, "BACKGROUND", nil, i)
    t:SetTexture(T_RING)
    t:SetPoint("CENTER", anchor, "CENTER", 0, 0)
    st.rings[i] = t
  end
  for i = 1, NEMBER do
    local t = host:CreateTexture(nil, "BACKGROUND", nil, 5)
    t:SetTexture(T_ETIN)
    t:SetBlendMode("ADD")
    st.embers[i] = t
  end
  for i = 1, NERUPT do
    local t = host:CreateTexture(nil, "BACKGROUND", nil, 6)
    t:SetTexture(ETEX[i])
    t:SetBlendMode("ADD")
    st.eb[i] = t
  end
  st.flash = host:CreateTexture(nil, "BACKGROUND", nil, 7)
  st.flash:SetTexture(T_FLASH)
  st.flash:SetBlendMode("ADD")
  st.shock = host:CreateTexture(nil, "BACKGROUND", nil, 7)
  st.shock:SetTexture(T_RING)
  st.shock:SetBlendMode("ADD")
end

local function zoneOn(st)
  if st.zoneOn then return end
  local R = ns and ns.ROUGEOIEMENT
  if not R then return end
  if not st.zone then
    local host = st.mark.host
    local zone = CreateFrame("Frame", nil, host)
    local w = st.mark.size + ZONE_OUT
    zone:SetWidth(w)
    zone:SetHeight(w)
    zone:SetPoint("CENTER", st.mark.anchor, "CENTER", 0, 0)
    local level = host:GetFrameLevel() - 1
    zone:SetFrameLevel(level > 0 and level or 0)
    st.zone = zone
  end
  st.zone:Show()
  R.poser(st.zone)
  st.zoneOn = true
end

local function zoneOff(st)
  if not st.zoneOn then return end
  st.zoneOn = false
  local R = ns and ns.ROUGEOIEMENT
  if R then R.retirer(st.zone) end
  st.zone:Hide()
end

local function hideErupt(st)
  st.eHid = true
  for i = 1, NERUPT do st.eb[i]:Hide() end
  st.flash:Hide()
  st.shock:Hide()
end

local function hideHost(st)
  if not st.hostReady then return end
  for i = 1, NRING do st.rings[i]:Hide() end
  for i = 1, NEMBER do st.embers[i]:Hide() end
  if st.orbite then st.orbite.cacher() end
  zoneOff(st)
  hideErupt(st)
end

local function place(tex, anchor, x, y, w, r, g, b, a)
  tex:ClearAllPoints()
  tex:SetPoint("CENTER", anchor, "CENTER", x, y)
  tex:SetWidth(w)
  tex:SetHeight(w)
  tex:SetVertexColor(r, g, b)
  tex:SetAlpha(a)
  tex:Show()
end

local function eruption(st, t)
  local anchor, s = st.mark.anchor, st.mark.size
  if t >= ERUPT_END then
    if not st.eHid then hideErupt(st) end
    return
  end
  st.eHid = false
  if t < FLASH_UP + FLASH_DOWN then
    local w, a
    if t < FLASH_UP then
      local u = 1 - t / FLASH_UP
      w, a = s * 1.6 * (1 - u * u), 1
    else
      local u = 1 - (t - FLASH_UP) / FLASH_DOWN
      w, a = s * 1.6, u * u
    end
    place(st.flash, anchor, 0, 0, w, 1, 0.82, 0.5, a)
  else
    st.flash:Hide()
  end
  if t < SHOCK_LEN then
    local u = t / SHOCK_LEN
    local m = 1 - u
    local e = 1 - m * m * m
    place(st.shock, anchor, 0, 0, s * (1 + 1.2 * e), CR, CG, CB, m * m)
  else
    st.shock:Hide()
  end
  for i = 1, NERUPT do
    local tex = st.eb[i]
    local te = t - EDELAY[i]
    local life = ELIFE[i]
    if te < 0 or te >= life then
      tex:Hide()
    else
      local p = 1 - exp(-EK[i] * te)
      local rad = s * 0.5 + EREACH[i] * s * p * 2
      local a = (1 - te / life) * 1.6
      place(tex, anchor, cos(EANG[i]) * rad, sin(EANG[i]) * rad - s * 0.05 * te * te, ESIZE[i], CR, CG - 0.1 * (i % 3), CB, a > 1 and 1 or a)
    end
  end
end

local function hostWant(st, t, calm)
  local anchor = st.mark.anchor
  local s = st.mark.size
  local pop = 1
  if not calm then pop = 1 + 0.12 * exp(-5 * t) end
  local breathe = 0.5 + 0.5 * sin(t * 1.5)
  local rings = st.rings
  local w = (s + 12) * pop
  rings[1]:SetWidth(w)
  rings[1]:SetHeight(w)
  rings[1]:SetVertexColor(SR, SG, SB)
  rings[1]:SetAlpha(1)
  w = (s + 9) * pop
  rings[2]:SetWidth(w)
  rings[2]:SetHeight(w)
  rings[2]:SetVertexColor(VR, VG, VB)
  rings[2]:SetAlpha(1)
  w = (s + 4) * pop
  rings[3]:SetWidth(w)
  rings[3]:SetHeight(w)
  rings[3]:SetVertexColor(CR, CG, CB)
  rings[3]:SetAlpha(0.45 + 0.45 * breathe)
  for i = 1, NRING do rings[i]:Show() end
  if st.orbite then
    if not calm then
      st.orbite.pas(t)
    elseif st.orbite.dernier then
      st.orbite.cacher()
    end
  end
  local nEmber = emberCount()
  for i = 1, NEMBER do
    local tex = st.embers[i]
    if calm or i > nEmber then
      tex:Hide()
    else
      local life = (t * (0.14 + 0.02 * i) + i * 0.37) % 1
      local ox = sin(i * 2.7) * s * 0.35 + sin(t * 2 + i) * 2
      local oy = s * 0.3 + life * s * 0.95
      place(tex, anchor, ox, oy, 5 + (i % 3), VR, VG + 0.25, VB + 0.1, sin(PI * life) * 0.9)
    end
  end
  if calm then
    if not st.eHid then hideErupt(st) end
  else
    eruption(st, t)
  end
end

local function hostDrop(st, t, calm)
  local s = st.mark.size
  local rings = st.rings
  if st.orbite then st.orbite.cacher() end
  local w = s + 9
  rings[1]:SetWidth(w)
  rings[1]:SetHeight(w)
  rings[1]:SetVertexColor(SR, SG, SB)
  rings[1]:SetAlpha(1)
  w = s + 6
  rings[2]:SetWidth(w)
  rings[2]:SetHeight(w)
  rings[2]:SetVertexColor(BR, BG, BB)
  rings[2]:SetAlpha(1)
  w = s + 2.6
  rings[3]:SetWidth(w)
  rings[3]:SetHeight(w)
  rings[3]:SetVertexColor(VR, VG, VB)
  rings[3]:SetAlpha(calm and GLOW_MAX or GLOW_MIN + (GLOW_MAX - GLOW_MIN) * (0.5 + 0.5 * sin(2 * PI * t / GLOW_PERIOD)))
  for i = 1, NRING do rings[i]:Show() end
  for i = 1, NEMBER do st.embers[i]:Hide() end
  if not st.eHid then hideErupt(st) end
  if calm then zoneOff(st) else zoneOn(st) end
end

local function build(mark)
  local st = { mark = mark, t = 0, eHid = true, lx = 0, ly = 0 }
  local engine = {}

  mark.host:HookScript("OnHide", function()
    if st.orbite then st.orbite.cacher() end
    st.dirty = true
  end)

  function engine.set(role)
    if not role then
      st.role = nil
      hideHost(st)
      return
    end
    ensureHost(st)
    if role ~= st.role then
      st.role = role
      st.t = 0
      st.eHid = false
      st.dirty = true
      if role ~= "drop" then zoneOff(st) end
    end
  end

  function engine.step(dt)
    local role = st.role
    if not role then return end
    local calm = dt <= 0 or not backgroundOn()
    if not calm then st.t = st.t + dt end
    local tt = calm and 6 or st.t
    if role ~= "want" then
      hostDrop(st, tt, calm)
      return
    end
    hostWant(st, tt, calm)
    local gx, gy = mark.anchor:GetCenter()
    if not gx then return end
    local es = mark.anchor:GetEffectiveScale()
    local cx, cy = gx * es, gy * es
    if st.dirty or abs(cx - st.lx) > MOVE or abs(cy - st.ly) > MOVE then
      st.dirty = false
      st.lx, st.ly = cx, cy
      if st.orbite then st.orbite.bouge() end
    end
  end

  return engine
end

EbonAPI.EchoMark.register("Magmathar", { build = build })
