local _, ns = ...
local JOINTS = ns and ns.JOINTS
local B = EbonAPI and EbonAPI.Bricks
if not JOINTS or not (B and B.onDecorate and B.mosaic and B.decor) then return end

local abs, floor, ceil, sin, sqrt, min, max = math.abs, math.floor, math.ceil, math.sin, math.sqrt, math.min, math.max
local PI = math.pi
local TAU = 2 * math.pi

local GOUTTE_PIC = 1
local GOUTTE_TAILLE = 7
local GOUTTE_DECAL = { -6, -3, 0, 3, 6 }
local GOUTTE_POIDS = { 0.3, 0.6, 1, 0.6, 0.3 }
local VITESSE_MIN = 10.5
local VITESSE_MAX = 15
local PREMIERE_MIN = 1
local PREMIERE_MAX = 3
local GRAND_LARGEUR = 700
local GRAND_HAUTEUR = 400
local GRAND_MIN = 5
local GRAND_MAX = 10
local PETIT_MIN = 1
local PETIT_MAX = 5
local TPETIT_LARGEUR = 450
local TPETIT_HAUTEUR = 120
local TPETIT_MIN = 1
local TPETIT_MAX = 2
local MAX_PAR_CADRE = 10
local CIBLE_PERIODE_MIN = 4
local CIBLE_PERIODE_MAX = 9
local DEPART_MIN = 0.4
local DEPART_MAX = 2.5
local DEPART_RATTRAPAGE = 1
local ESSAIS = 8
local TIRAGES = 40
local ARETES_MAX = 40
local TOURNANT_MIN = -0.5
local MARGE_POINT = 8
local MARGE_CADRE = 6
local LONG_MIN = 36
local LONG_MAX = 134
local LONG_CIBLE = 77
local ESPACE = 1.5
local MAX_POINTS = 88
local SEUIL = 0.005
local GRAINE = 20261125
local TRAJET_ENTREE = 2.5
local TRAJET_SORTIE = 3.5
local TRAJET_NIVEAU_MIN = 0.30
local TRAJET_NIVEAU_MAX = 0.60
local TRAJET_PERIODE = 4
local TRAJET_EPAISSEUR = 4
local TRAJET_ESPACE = 3
local TRAJET_MAX_POINTS = 44
local TRAJET_BOUT = 4
local TRAJET_PLANCHER = 0.1
local TRAJET_SEUIL = 0.004
local ORBITE_GOUTTES = 3
local ORBITE_POINTS = 48
local ORBITE_TOUR_MAX = 0.75
local ORBITE_NAISSANCE = 1
local ORBITE_SORTIE = 0.8
local ORBITE_MIN = 20
local ORBITE_MIN_FIXE = 8
local ORBITE_TIRAGES = 8
local ORBITE_PERDU = 3
local CROIX_MAX = 24
local ORBITE_ESSAI = 2
local ORBITE_REPOS = 0.3
local ORBITE_PAS_MAX = 0.1
local ORBITE_PREMIERE = 1.2
local ORBITE_ECART = 3
local ORBITE_PAUSE_MIN = 0.5
local ORBITE_PAUSE_MAX = 2
local SOMBRE = { 96, 22, 10 }
local BRAISE = { 194, 51, 26 }
local VIVE = { 255, 90, 31 }
local FOND = "fond-fenetre"

local BS = string.char(92)
local TEXTURE = "Interface" .. BS .. "AddOns" .. BS .. "EbonAPI-Skin-Magmathar" .. BS .. "Media" .. BS .. "Coeur" .. BS .. "coeur-point"

local WEAK = { __mode = "k" }
local connus = setmetatable({}, WEAK)
local crochets = setmetatable({}, WEAK)
local etats = setmetatable({}, WEAK)
local reserves = setmetatable({}, WEAK)
local couronnes = setmetatable({}, WEAK)

local actifs = {}
local nbActifs = 0
local compteur = 0
local moteur
local moteurOn = false
local BX1, BX2, BY1, BY2 = 0, 0, 0, 0
local stamp = 0
local marque = {}
local JUMELLES = JOINTS.jumelles or {}
local NA = {}
do
  local ares = JOINTS.aretes
  for i = 1, #ares do
    local liste = { ares[i].a, ares[i].b, JUMELLES[ares[i].a], JUMELLES[ares[i].b] }
    for q = 1, 4 do
      local n = liste[q]
      if n then
        local lst = NA[n]
        if not lst then
          lst = {}
          NA[n] = lst
        end
        if lst[#lst] ~= i then lst[#lst + 1] = i end
      end
    end
  end
end

local function nouveauTampon()
  return { X = {}, Y = {}, S = {}, E = {}, ES = {}, n = 0, ne = 0, len = 0 }
end
local TA, TB = nouveauTampon(), nouveauTampon()

local function alea(graine)
  local s = graine % 4294967296
  return function()
    s = (s * 1664525 + 1013904223) % 4294967296
    return s / 4294967296
  end
end

local function montrer(L, on)
  if L.s ~= on then
    L.s = on
    if on then L.t:Show() else L.t:Hide() end
  end
end

local function placer(L, x, y)
  if L.x == nil or abs(L.x - x) >= 0.01 or abs(L.y - y) >= 0.01 then
    L.x, L.y = x, y
    L.t:SetPoint("CENTER", L.f, "TOPLEFT", x, y)
  end
end

local function ecrireAlpha(L, a, seuil)
  if L.a == nil or abs(L.a - a) >= (seuil or SEUIL) or (a == 0 and L.a ~= 0) then
    L.a = a
    L.t:SetAlpha(a)
  end
end

local function teinte(g)
  local a, b, h
  if g < 0.5 then
    a, b, h = SOMBRE, BRAISE, g * 2
  else
    a, b, h = BRAISE, VIVE, (g - 0.5) * 2
  end
  return (a[1] + (b[1] - a[1]) * h) / 255, (a[2] + (b[2] - a[2]) * h) / 255, (a[3] + (b[3] - a[3]) * h) / 255
end

local function lisse(x)
  if x <= 0 then return 0 elseif x >= 1 then return 1 end
  return x * x * (3 - 2 * x)
end

local function creerReserve(frame)
  local R = { n = 0, occ = {} }
  reserves[frame] = R
  return R
end

local function creerPlace(frame, R)
  local lignes = {}
  for i = 1, #GOUTTE_DECAL do
    local t = frame:CreateTexture(nil, "ARTWORK")
    t:SetTexture(TEXTURE)
    t:SetBlendMode("ADD")
    t:SetVertexColor(1, 179 / 255, 71 / 255)
    t:SetSize(GOUTTE_TAILLE, GOUTTE_TAILLE)
    t:SetAlpha(0)
    t:Hide()
    lignes[i] = { t = t, s = false, a = nil, x = nil, y = nil, f = frame }
  end
  R.n = R.n + 1
  local trajet = {}
  for i = 1, TRAJET_MAX_POINTS do
    local t = frame:CreateTexture(nil, "ARTWORK")
    t:SetDrawLayer("ARTWORK", -1)
    t:SetTexture(TEXTURE)
    t:SetBlendMode("BLEND")
    t:SetSize(TRAJET_EPAISSEUR, TRAJET_EPAISSEUR)
    t:SetAlpha(0)
    t:Hide()
    trajet[i] = { t = t, s = false, a = nil, x = nil, y = nil, f = frame, p = 1, cf = nil }
  end
  local place = {
    lignes = lignes, trajet = trajet, nt = 0, occupee = false, R = R, par = R.n % 2,
    tr = { X = {}, Y = {}, cum = {}, n = 0 }, edges = {}, ne = 0,
  }
  R[R.n] = place
  return place
end

local function prendrePlace(frame)
  local R = reserves[frame] or creerReserve(frame)
  for i = 1, R.n do
    if not R[i].occupee then
      R[i].occupee = true
      return R[i]
    end
  end
  if R.n < MAX_PAR_CADRE then
    local place = creerPlace(frame, R)
    place.occupee = true
    return place
  end
  return nil
end

local function finir(r)
  local place = r.place
  if place then
    for i = 1, #place.lignes do
      montrer(place.lignes[i], false)
      ecrireAlpha(place.lignes[i], 0)
    end
    for i = 1, TRAJET_MAX_POINTS do
      montrer(place.trajet[i], false)
      ecrireAlpha(place.trajet[i], 0)
    end
    local occ = place.R.occ
    for i = 1, place.ne do occ[place.edges[i]] = nil end
    place.ne = 0
    place.occupee = false
  end
  r.place = nil
  r.tr = nil
  r.on = false
end

local function positionAu(tr, d)
  local cum = tr.cum
  local n = tr.n
  local total = cum[n]
  if d < 0 then d = 0 elseif d > total then d = total end
  local i = 2
  while i < n and cum[i] < d do i = i + 1 end
  local seg = cum[i] - cum[i - 1]
  local u = seg > 0 and (d - cum[i - 1]) / seg or 0
  local X, Y = tr.X, tr.Y
  return X[i - 1] + (X[i] - X[i - 1]) * u, Y[i - 1] + (Y[i] - Y[i - 1]) * u
end

local function poserTrajet(place, tr, total)
  local trajet = place.trajet
  local nt = min(TRAJET_MAX_POINTS, max(2, ceil(total / TRAJET_ESPACE) + 1))
  place.nt = nt
  for i = 1, TRAJET_MAX_POINTS do
    local L = trajet[i]
    if i <= nt then
      local d = total * (i - 1) / (nt - 1)
      local x, y = positionAu(tr, d)
      placer(L, x, y)
      L.p = TRAJET_PLANCHER + (1 - TRAJET_PLANCHER) * min(1, min(d, total - d) / TRAJET_BOUT)
      L.t:SetVertexColor(teinte(0.1 + 0.7 * L.p))
    else
      L.p = 0
      montrer(L, false)
      ecrireAlpha(L, 0)
    end
  end
end

local function descend(frame, racine)
  local f = frame
  while f do
    if f == racine then return true end
    f = f.GetParent and f:GetParent() or nil
  end
  return false
end

local function trouverMosaique(ring)
  local m = B.mosaic(ring)
  if m then return m end
  local cx, cy = ring:GetCenter()
  if not (cx and cy) then return nil end
  local es = ring:GetEffectiveScale() or 1
  return B.mosaic(cx * es, cy * es, es)
end

local function couronneSur(cadre)
  for ring in pairs(couronnes) do
    if ring:IsVisible() then
      local m = trouverMosaique(ring)
      if m and m.frame == cadre then return true end
    end
  end
  return false
end

local function fondValide(m)
  if not m or type(m.image) ~= "string" or not m.tile or m.tile <= 0 then return false end
  local image = string.lower(m.image)
  return #image >= #FOND and string.sub(image, -#FOND) == FOND
end

local function sensDe(c, node)
  local a = JOINTS.aretes[c].a
  if a == node or a == JUMELLES[node] then return 1 end
  return -1
end

local function virageOk(T, c, sens)
  local n = T.n
  if n < 2 then return true end
  local b = n > 7 and n - 6 or 1
  local ix, iy = T.X[n] - T.X[b], T.Y[n] - T.Y[b]
  local p = JOINTS.aretes[c].p
  local np = #p / 2
  local k1, k2 = 1, min(np, 7)
  if sens < 0 then k1, k2 = np, max(1, np - 6) end
  local jx, jy = p[2 * k2 - 1] - p[2 * k1 - 1], -(p[2 * k2] - p[2 * k1])
  local li, lo = sqrt(ix * ix + iy * iy), sqrt(jx * jx + jy * jy)
  if li < 0.001 or lo < 0.001 then return true end
  return (ix * jx + iy * jy) / (li * lo) > TOURNANT_MIN
end

local function marcher(T, m, ts, tp, ox, oy, e, k0, sens, cible, rnd, occ)
  stamp = stamp + 1
  local ares, noeuds = JOINTS.aretes, JOINTS.noeuds
  local X, Y, S, E, ES = T.X, T.Y, T.S, T.E, T.ES
  local n, ne, len = 0, 0, 0
  local sx, sy = ox * tp, oy * tp
  local left, top = m.left, m.top
  local premier = true
  local fini = false
  while not fini do
    marque[e] = stamp
    ne = ne + 1
    E[ne] = e
    ES[ne] = len
    local p = ares[e].p
    local np = #p / 2
    local ka, kb, st
    if sens > 0 then
      ka, kb, st = premier and k0 or 1, np, 1
    else
      ka, kb, st = premier and k0 or np, 1, -1
    end
    premier = false
    for k = ka, kb, st do
      local px = left + ts * (p[2 * k - 1] + sx + 0.5)
      local py = top - ts * (p[2 * k] + sy + 0.5)
      if px < BX1 or px > BX2 or py < BY1 or py > BY2 then
        fini = true
        break
      end
      if n > 0 then
        local dx, dy = px - X[n], py - Y[n]
        len = len + sqrt(dx * dx + dy * dy)
      end
      n = n + 1
      X[n], Y[n], S[n] = px, py, len
      if len >= cible then
        fini = true
        break
      end
    end
    if fini or ne >= ARETES_MAX then break end
    local node = sens > 0 and ares[e].b or ares[e].a
    local lst = NA[node]
    if not lst then break end
    T.n = n
    local cnt = 0
    for i = 1, #lst do
      local c = lst[i]
      if marque[c] ~= stamp and not occ[c] and virageOk(T, c, sensDe(c, node)) then cnt = cnt + 1 end
    end
    if cnt == 0 then break end
    local pick = 1 + floor(rnd() * cnt)
    local choisie, csens
    for i = 1, #lst do
      local c = lst[i]
      if marque[c] ~= stamp and not occ[c] then
        local cs = sensDe(c, node)
        if virageOk(T, c, cs) then
          pick = pick - 1
          if pick == 0 then
            choisie, csens = c, cs
            break
          end
        end
      end
    end
    local depart = csens > 0 and ares[choisie].a or ares[choisie].b
    sx = sx + noeuds[node][1] - noeuds[depart][1]
    sy = sy + noeuds[node][2] - noeuds[depart][2]
    e, sens = choisie, csens
  end
  T.n, T.ne, T.len = n, ne, len
end

local function bornesCadre(m, es)
  local cadre = m.frame
  local ratio = m.scale / es
  local cg, ch = cadre:GetLeft(), cadre:GetTop()
  local cl, chh = cadre:GetWidth(), cadre:GetHeight()
  if cg and ch and cl and chh and ratio > 0 then
    BX1, BX2 = cg * ratio + MARGE_CADRE, (cg + cl) * ratio - MARGE_CADRE
    BY2, BY1 = ch * ratio - MARGE_CADRE, (ch - chh) * ratio + MARGE_CADRE
    return cadre, cg, ch, ratio
  end
  return nil
end

local function poser(S, r, best, cadre, bgauche, bhaut, bratio, bcible, bR)
  if best.len < LONG_MIN then return false end
  local place = prendrePlace(cadre)
  if not place then return false end
  local lp = min(best.len, bcible)
  local n = min(MAX_POINTS, max(3, ceil(lp / ESPACE) + 1))
  local tr = place.tr
  local TX, TY, TC = tr.X, tr.Y, tr.cum
  local BXs, BYs, BSs = best.X, best.Y, best.S
  local np = best.n
  local j = 2
  for i = 1, n do
    local s = lp * (i - 1) / (n - 1)
    while j < np and BSs[j] < s do j = j + 1 end
    local seg = BSs[j] - BSs[j - 1]
    local u = seg > 0 and (s - BSs[j - 1]) / seg or 0
    if u < 0 then u = 0 elseif u > 1 then u = 1 end
    TX[i] = (BXs[j - 1] + (BXs[j] - BXs[j - 1]) * u) / bratio - bgauche
    TY[i] = (BYs[j - 1] + (BYs[j] - BYs[j - 1]) * u) / bratio - bhaut
    if i == 1 then
      TC[1] = 0
    else
      local dx, dy = TX[i] - TX[i - 1], TY[i] - TY[i - 1]
      TC[i] = TC[i - 1] + sqrt(dx * dx + dy * dy)
    end
  end
  tr.n = n
  local occ = bR.occ
  local ne = 0
  for i = 1, best.ne do
    if best.ES[i] < lp then
      ne = ne + 1
      place.edges[ne] = best.E[i]
      occ[best.E[i]] = true
    end
  end
  place.ne = ne
  local v = VITESSE_MIN + S.rnd() * (VITESSE_MAX - VITESSE_MIN)
  r.place = place
  r.tr = tr
  r.lie, r.entree = nil, nil
  r.k = 1 / bratio
  r.total = TC[n]
  r.dur = max(0.2, lp / v)
  r.t0 = S.t
  r.fin = TRAJET_ENTREE + r.dur + TRAJET_SORTIE
  poserTrajet(place, tr, r.total)
  r.on = true
  return true
end

local function lancer(S, r)
  local frame = S.frame
  local largeur, hauteur = frame:GetWidth(), frame:GetHeight()
  local gauche, haut = frame:GetLeft(), frame:GetTop()
  if not (largeur and hauteur and gauche and haut) or largeur <= 2 * MARGE_POINT or hauteur <= 2 * MARGE_POINT then
    return false
  end
  local es = frame:GetEffectiveScale() or 1
  local rnd = S.rnd
  local ares = JOINTS.aretes
  local tp = JOINTS.taille
  local cur, best = TA, TB
  cur.len, best.len = 0, 0
  local bm, bgauche, bhaut, bratio, bcible, bR
  for _ = 1, ESSAIS do
    local x = gauche + MARGE_POINT + rnd() * (largeur - 2 * MARGE_POINT)
    local y = haut - MARGE_POINT - rnd() * (hauteur - 2 * MARGE_POINT)
    local m = B.mosaic(x * es, y * es, es)
    if fondValide(m) and descend(m.frame, frame) then
      if couronneSur(m.frame) then return false end
      local cadre, cg, ch, ratio = bornesCadre(m, es)
      if cadre then
        local R = reserves[cadre] or creerReserve(cadre)
        local ts = m.tile / tp
        local cible = LONG_CIBLE + rnd() * (LONG_MAX - LONG_CIBLE)
        local e, k, ox, oy
        for _ = 1, TIRAGES do
          local ee = 1 + floor(rnd() * #ares)
          if not R.occ[ee] then
            local p = ares[ee].p
            local kk = 1 + floor(rnd() * (#p / 2))
            local qx, qy = p[2 * kk - 1], p[2 * kk]
            local o1 = floor(((x - m.left) / ts - 0.5 - qx) / tp + 0.5)
            local o2 = floor(((m.top - y) / ts - 0.5 - qy) / tp + 0.5)
            local px = m.left + ts * (qx + tp * o1 + 0.5)
            local py = m.top - ts * (qy + tp * o2 + 0.5)
            if px >= BX1 and px <= BX2 and py >= BY1 and py <= BY2 then
              e, k, ox, oy = ee, kk, o1, o2
              break
            end
          end
        end
        if e then
          marcher(cur, m, ts, tp, ox, oy, e, k, rnd() < 0.5 and 1 or -1, cible, rnd, R.occ)
          if cur.len > best.len then
            cur, best = best, cur
            bm, bgauche, bhaut, bratio, bcible, bR = m, cg, ch, ratio, cible, R
          end
          if best.len >= LONG_CIBLE then break end
        end
      end
    end
  end
  if not bm then return false end
  return poser(S, r, best, bm.frame, bgauche, bhaut, bratio, bcible, bR)
end

local function preparer(xe, ye)
  if type(xe) ~= "number" or type(ye) ~= "number" then return nil end
  local S
  local m0 = B.mosaic(xe, ye, 1)
  if not m0 then return nil end
  for i = 1, nbActifs do
    if descend(m0.frame, actifs[i].frame) then
      S = actifs[i]
      break
    end
  end
  if not S then return nil end
  local es = S.frame:GetEffectiveScale() or 1
  local m = B.mosaic(xe, ye, es)
  if not fondValide(m) or couronneSur(m.frame) then return nil end
  local cadre, cg, ch, ratio = bornesCadre(m, es)
  if not cadre then return nil end
  local libre
  for i = 1, MAX_PAR_CADRE do
    if not S.recs[i].on then
      libre = S.recs[i]
      break
    end
  end
  if not libre then return nil end
  return S, m, es, cadre, cg, ch, ratio, libre
end

local function prolonger(T, px, py)
  if T.n < 1 then return end
  local X, Y, D, ES = T.X, T.Y, T.S, T.ES
  local dx, dy = X[1] - px, Y[1] - py
  local lien = sqrt(dx * dx + dy * dy)
  if lien < 0.5 then return end
  for i = T.n, 1, -1 do
    X[i + 1], Y[i + 1], D[i + 1] = X[i], Y[i], D[i] + lien
  end
  X[1], Y[1], D[1] = px, py, 0
  T.n = T.n + 1
  for i = 1, T.ne do ES[i] = ES[i] + lien end
  T.len = T.len + lien
end

local XA, XE, XK, XS, XO1, XO2, XX, XY = {}, {}, {}, {}, {}, {}, {}, {}

local function lancerCroisement(xe, ye, rayon, choisir)
  local S, m, es, cadre, cg, ch, ratio, libre = preparer(xe, ye)
  if not S then return false, 0 end
  local R = reserves[cadre] or creerReserve(cadre)
  local ares = JOINTS.aretes
  local tp = JOINTS.taille
  local ts = m.tile / tp
  local x, y = xe / es, ye / es
  local u, v = (x - m.left) / ts - 0.5, (m.top - y) / ts - 0.5
  local rho = rayon / es / ts
  local n = 0
  for e = 1, #ares do
    if n >= CROIX_MAX then break end
    if not R.occ[e] then
      local p = ares[e].p
      for k = 1, #p / 2 - 1 do
        local ax, ay = p[2 * k - 1], p[2 * k]
        local o1 = floor((u - ax) / tp + 0.5)
        local o2 = floor((v - ay) / tp + 0.5)
        local dax, day = ax + tp * o1 - u, ay + tp * o2 - v
        local dbx, dby = p[2 * k + 1] + tp * o1 - u, p[2 * k + 2] + tp * o2 - v
        local da, db = sqrt(dax * dax + day * day), sqrt(dbx * dbx + dby * dby)
        if (da - rho) * (db - rho) < 0 and n < CROIX_MAX then
          local s = (rho - da) / (db - da)
          local ix, iy = dax + (dbx - dax) * s, day + (dby - day) * s
          n = n + 1
          XA[n] = math.atan2(-iy, ix)
          XE[n], XO1[n], XO2[n] = e, o1, o2
          if db > da then
            XK[n], XS[n] = k + 1, 1
          else
            XK[n], XS[n] = k, -1
          end
          XX[n], XY[n] = x + ix * ts, y - iy * ts
        end
      end
    end
  end
  if n == 0 then return false, 0 end
  local c = choisir(n, XA)
  if not c then return false, n end
  local rnd = S.rnd
  local cible = LONG_CIBLE + rnd() * (LONG_MAX - LONG_CIBLE)
  local T = TA
  marcher(T, m, ts, tp, XO1[c], XO2[c], XE[c], XK[c], XS[c], cible, rnd, R.occ)
  prolonger(T, XX[c], XY[c])
  if not poser(S, libre, T, cadre, cg, ch, ratio, cible, R) then return false, n end
  return true, n, XA[c], libre, S, es
end

local function lancerDepuis(xe, ye, rayon)
  local S, m, es, cadre, cg, ch, ratio, libre = preparer(xe, ye)
  if not S then return false end
  local R = reserves[cadre] or creerReserve(cadre)
  local ares = JOINTS.aretes
  local tp = JOINTS.taille
  local ts = m.tile / tp
  local x, y = xe / es, ye / es
  local u, v = (x - m.left) / ts - 0.5, (m.top - y) / ts - 0.5
  local meilleur, be, bk, bo1, bo2 = nil, nil, nil, nil, nil
  for e = 1, #ares do
    if not R.occ[e] then
      local p = ares[e].p
      for k = 1, #p / 2 do
        local qx, qy = p[2 * k - 1], p[2 * k]
        local o1 = floor((u - qx) / tp + 0.5)
        local o2 = floor((v - qy) / tp + 0.5)
        local dx, dy = u - qx - tp * o1, v - qy - tp * o2
        local d = dx * dx + dy * dy
        if not meilleur or d < meilleur then
          local px = m.left + ts * (qx + tp * o1 + 0.5)
          local py = m.top - ts * (qy + tp * o2 + 0.5)
          if px >= BX1 and px <= BX2 and py >= BY1 and py <= BY2 then
            meilleur, be, bk, bo1, bo2 = d, e, k, o1, o2
          end
        end
      end
    end
  end
  if not be then return false end
  local rnd = S.rnd
  local cible = LONG_CIBLE + rnd() * (LONG_MAX - LONG_CIBLE)
  local cur, best = TA, TB
  cur.len, best.len = 0, 0
  local premier = rnd() < 0.5 and 1 or -1
  for q = 0, 1 do
    marcher(cur, m, ts, tp, bo1, bo2, be, bk, q == 0 and premier or -premier, cible, rnd, R.occ)
    if cur.len > best.len then cur, best = best, cur end
  end
  local angle
  if rayon and best.len > 0 and best.n >= 1 then
    local dx, dy = best.X[1] - x, best.Y[1] - y
    local dist = sqrt(dx * dx + dy * dy)
    local rr = rayon / es
    angle = math.atan2(dy, dx)
    if dist > rr + 1 then
      prolonger(best, x + dx / dist * rr, y + dy / dist * rr)
    end
  end
  if not poser(S, libre, best, cadre, cg, ch, ratio, cible, R) then return false end
  return true, angle, libre, S, es
end

local function densite()
  local P = EbonAPI and EbonAPI.Parameters
  local lire = P and P.animationDensity
  if type(lire) ~= "function" then return 1 end
  return lire() or 1
end

local function mise(n, d)
  if d <= 0 then return 0 end
  return min(MAX_PAR_CADRE, max(1, floor(n * d + 0.5)))
end

local function orbite(cadre, ancre, rayon)
  local R = { n = 0, occ = {} }
  local places = {}
  for g = 1, ORBITE_GOUTTES do
    local place = creerPlace(cadre, R)
    for i = 1, #place.lignes do place.lignes[i].f = ancre end
    for i = 1, TRAJET_MAX_POINTS do place.trajet[i].f = ancre end
    places[g] = place
  end
  local premiere = places[1]
  local tr = premiere.tr
  local o = { total = 0 }
  local rnd = alea(GRAINE + 31)
  local vitesse = (VITESSE_MIN + VITESSE_MAX) / 2
  local gouttes = {}
  for g = 1, ORBITE_GOUTTES do
    gouttes[g] = { on = false, d = 0, age = 0, essai = 0, attente = ORBITE_PREMIERE + (g - 1) * ORBITE_ECART }
  end

  local function oublier(G)
    local r = G.plan
    if not r then return true end
    if r.on and r.t0 == G.planT0 and G.planS.t >= r.t0 then return false end
    if r.on and r.t0 == G.planT0 then finir(r) end
    G.plan, G.planT0, G.planS, G.reste = nil, nil, nil, nil
    return true
  end

  local depart, trajetArc

  local function plusProche(n, A, d)
    local total = o.total
    local meilleur, choix
    for c = 1, n do
      local delta = (((-A[c]) % TAU) / TAU * total - d) % total
      if not meilleur or delta < meilleur then meilleur, choix = delta, c end
    end
    return meilleur, choix
  end

  local function choisir(n, A)
    local total = o.total
    if depart then
      local delta, c = plusProche(n, A, depart)
      if delta < ORBITE_MIN_FIXE then return nil end
      trajetArc = delta
      return c
    end
    local bd, bdelta, bc
    for _ = 1, ORBITE_TIRAGES do
      local d = rnd() * total
      local delta, c = plusProche(n, A, d)
      if not bdelta or delta > bdelta then bd, bdelta, bc = d, delta, c end
      if delta >= ORBITE_MIN then break end
    end
    if bdelta < ORBITE_MIN_FIXE then return nil end
    depart, trajetArc = bd, bdelta
    return bc
  end

  local function viser(G, naissance)
    local total = o.total
    G.essai = ORBITE_ESSAI
    local cx, cy = ancre:GetCenter()
    if not cx then return false end
    local hs = ancre:GetEffectiveScale() or 1
    depart, trajetArc = (not naissance) and G.d or nil, nil
    local ok, n, angle, r, S, es = lancerCroisement(cx * hs, cy * hs, rayon * hs, choisir)
    local reste
    if ok then
      reste = trajetArc
      G.d = depart
    elseif n == 0 then
      ok, angle, r, S, es = lancerDepuis(cx * hs, cy * hs, rayon * hs)
      if not ok or not angle then return false end
      local cible = ((-angle) % TAU) / TAU * total
      if naissance then
        reste = ORBITE_MIN + rnd() * (total * ORBITE_TOUR_MAX - ORBITE_MIN)
        G.d = (cible - reste) % total
      else
        reste = (cible - G.d) % total
      end
    else
      return false
    end
    local entree = reste / vitesse
    if entree > TRAJET_ENTREE then entree = TRAJET_ENTREE elseif entree < 0.05 then entree = 0.05 end
    r.lie = true
    r.entree = entree
    r.dur = max(0.2, (r.total / r.k) * es / (vitesse * hs))
    r.fin = entree + r.dur + TRAJET_SORTIE
    r.t0 = S.t + reste / vitesse - entree
    G.plan, G.planT0, G.planS, G.reste = r, r.t0, S, reste
    G.perdu = 0
    return true
  end

  local function eteindre(G, place)
    G.on = false
    local lignes = place.lignes
    for i = 1, #lignes do
      montrer(lignes[i], false)
      ecrireAlpha(lignes[i], 0)
    end
  end

  local function tracer()
    local l, h = ancre:GetWidth(), ancre:GetHeight()
    if not l or not h or l <= 0 or h <= 0 then return false end
    local ox, oy = l / 2, -h / 2
    local X, Y, C = tr.X, tr.Y, tr.cum
    for i = 1, ORBITE_POINTS + 1 do
      local a = -TAU * (i - 1) / ORBITE_POINTS
      X[i] = ox + rayon * math.cos(a)
      Y[i] = oy + rayon * math.sin(a)
      if i == 1 then
        C[1] = 0
      else
        local dx, dy = X[i] - X[i - 1], Y[i] - Y[i - 1]
        C[i] = C[i - 1] + sqrt(dx * dx + dy * dy)
      end
    end
    tr.n = ORBITE_POINTS + 1
    o.total = C[tr.n]
    poserTrajet(premiere, tr, o.total)
    for i = 1, premiere.nt do
      local L = premiere.trajet[i]
      L.p = 1
      L.t:SetVertexColor(teinte(0.8))
    end
    return true
  end

  function o.pas(t)
    if o.total <= 0 and not tracer() then return end
    local total = o.total
    local dt = t - (o.dernier or t)
    o.dernier = t
    if dt < 0 then dt = 0 elseif dt > ORBITE_PAS_MAX then dt = ORBITE_PAS_MAX end
    if o.repos then
      o.repos = o.repos - dt
      if o.repos <= 0 then o.repos = nil end
    end
    local permises = mise(ORBITE_GOUTTES, densite())
    for g = 1, ORBITE_GOUTTES do
      local G = gouttes[g]
      local place = places[g]
      if not G.on then
        G.attente = G.attente - dt
        if G.attente <= 0 and not o.repos and g <= permises then
          if viser(G, true) then
            G.on, G.age, G.fuite = true, 0, nil
          else
            G.attente = ORBITE_ESSAI
          end
        end
      else
        G.age = G.age + dt
        G.d = (G.d + vitesse * dt) % total
        local env = lisse(G.age / ORBITE_NAISSANCE)
        local fin = GOUTTE_DECAL[#GOUTTE_DECAL]
        if G.fuite then
          G.fuite = G.fuite - dt
          local q = G.fuite / ORBITE_SORTIE
          if q < env then env = q > 0 and q or 0 end
          if G.fuite <= 0 then
            G.attente = ORBITE_PAUSE_MIN + rnd() * (ORBITE_PAUSE_MAX - ORBITE_PAUSE_MIN)
            eteindre(G, place)
          end
        elseif G.reste then
          G.reste = G.reste - vitesse * dt
          if G.reste <= -fin then
            G.plan, G.planT0, G.planS, G.reste = nil, nil, nil, nil
            G.attente = ORBITE_PAUSE_MIN + rnd() * (ORBITE_PAUSE_MAX - ORBITE_PAUSE_MIN)
            eteindre(G, place)
          end
        elseif not o.repos then
          G.essai = G.essai - dt
          G.perdu = (G.perdu or 0) + dt
          if G.essai <= 0 and not viser(G, false) and G.perdu >= ORBITE_PERDU then
            G.fuite = ORBITE_SORTIE
          end
        end
        if G.on then
          local lignes = place.lignes
          local reste = G.reste
          for i = 1, #lignes do
            local L = lignes[i]
            if reste and reste - GOUTTE_DECAL[i] < 0 then
              ecrireAlpha(L, 0)
              montrer(L, false)
            else
              local x, y = positionAu(tr, (G.d + GOUTTE_DECAL[i]) % total)
              placer(L, x, y)
              ecrireAlpha(L, GOUTTE_PIC * GOUTTE_POIDS[i] * env)
              montrer(L, L.a ~= nil and L.a > 0)
            end
          end
        end
      end
    end
    local niveau = TRAJET_NIVEAU_MIN + (TRAJET_NIVEAU_MAX - TRAJET_NIVEAU_MIN) * (0.5 + 0.5 * sin(TAU * t / TRAJET_PERIODE))
    local trajet = premiere.trajet
    for i = 1, premiere.nt do
      local L = trajet[i]
      ecrireAlpha(L, niveau * L.p, TRAJET_SEUIL)
      montrer(L, true)
    end
  end

  function o.bouge()
    for g = 1, ORBITE_GOUTTES do
      local G = gouttes[g]
      if G.plan and oublier(G) then
        G.essai = 0
        G.perdu = 0
      end
    end
    o.repos = ORBITE_REPOS
  end

  function o.cacher()
    o.dernier = nil
    o.repos = nil
    for g = 1, ORBITE_GOUTTES do
      local G = gouttes[g]
      oublier(G)
      G.plan, G.planT0, G.planS, G.reste, G.fuite = nil, nil, nil, nil, nil
      G.attente = ORBITE_PREMIERE + (g - 1) * ORBITE_ECART
      eteindre(G, places[g])
    end
    for i = 1, TRAJET_MAX_POINTS do
      montrer(premiere.trajet[i], false)
      ecrireAlpha(premiere.trajet[i], 0)
    end
  end

  return o
end

if ns then
  ns.GOUTTES = { orbite = orbite }
end

local function pasGoutte(S, r)
  local e = S.t - r.t0
  if e >= r.fin then
    finir(r)
    return
  end
  local place = r.place
  local lignes = place.lignes
  local entree = r.entree or TRAJET_ENTREE
  local lie = r.lie
  local u = (e - entree) / r.dur
  local u0 = lie and -GOUTTE_DECAL[#GOUTTE_DECAL] * r.k / r.total or 0
  if u >= u0 and u < 1 then
    local env = sin(PI * u)
    if lie and u < 0.5 then env = 1 end
    local d = u * r.total
    local tr = r.tr
    for i = 1, #lignes do
      local L = lignes[i]
      local di = d + GOUTTE_DECAL[i] * r.k
      if lie and di < 0 then
        ecrireAlpha(L, 0)
        montrer(L, false)
      else
        local x, y = positionAu(tr, di)
        placer(L, x, y)
        ecrireAlpha(L, GOUTTE_PIC * GOUTTE_POIDS[i] * env)
        montrer(L, L.a ~= nil and L.a > 0)
      end
    end
  else
    for i = 1, #lignes do
      ecrireAlpha(lignes[i], 0)
      montrer(lignes[i], false)
    end
  end
  local fondu
  if e < entree then
    fondu = lisse(e / entree)
  elseif e > r.fin - TRAJET_SORTIE then
    fondu = lisse((r.fin - e) / TRAJET_SORTIE)
  else
    fondu = 1
    if (S.cnt + place.par) % 2 == 1 then return end
  end
  local niveau = TRAJET_NIVEAU_MIN + (TRAJET_NIVEAU_MAX - TRAJET_NIVEAU_MIN) * (0.5 + 0.5 * sin(TAU * e / TRAJET_PERIODE))
  local trajet = place.trajet
  for i = 1, place.nt do
    local L = trajet[i]
    ecrireAlpha(L, niveau * L.p * fondu, TRAJET_SEUIL)
    montrer(L, L.a ~= nil and L.a > 0)
  end
end

local function bornes(frame)
  local w, h = frame:GetWidth() or 0, frame:GetHeight() or 0
  local d = densite()
  if w < TPETIT_LARGEUR or h < TPETIT_HAUTEUR then return mise(TPETIT_MIN, d), mise(TPETIT_MAX, d) end
  if w >= GRAND_LARGEUR and h >= GRAND_HAUTEUR then return mise(GRAND_MIN, d), mise(GRAND_MAX, d) end
  return mise(PETIT_MIN, d), mise(PETIT_MAX, d)
end

local function avancer(S, elapsed)
  S.t = S.t + elapsed
  S.cnt = S.cnt + 1
  local t = S.t
  local rnd = S.rnd
  local recs = S.recs
  local nb = 0
  for i = 1, MAX_PAR_CADRE do
    local r = recs[i]
    if r.on then
      pasGoutte(S, r)
      if r.on then nb = nb + 1 end
    end
  end
  if t >= S.tcible then
    local mn, mx = bornes(S.frame)
    S.mn = mn
    S.cible = mn + floor(rnd() * (mx - mn + 1))
    S.tcible = t + CIBLE_PERIODE_MIN + rnd() * (CIBLE_PERIODE_MAX - CIBLE_PERIODE_MIN)
  end
  if nb < S.cible and (t >= S.suiv or (nb < S.mn and t >= S.dep + DEPART_MIN)) then
    local libre
    for i = 1, MAX_PAR_CADRE do
      if not recs[i].on then
        libre = recs[i]
        break
      end
    end
    if libre then lancer(S, libre) end
    local fin = nb < S.mn and DEPART_RATTRAPAGE or DEPART_MAX
    S.dep = t
    S.suiv = t + DEPART_MIN + rnd() * (fin - DEPART_MIN)
  end
end

local function creerEtat(frame)
  compteur = compteur + 1
  local S = {
    frame = frame, rnd = alea(GRAINE + compteur * 7919), t = 0, cnt = 0, suiv = 0, dep = 0, tcible = 0,
    cible = 0, mn = 0, recs = {}, actif = false,
  }
  for i = 1, MAX_PAR_CADRE do S.recs[i] = { on = false } end
  etats[frame] = S
  return S
end

local function desactiver(S)
  for i = 1, MAX_PAR_CADRE do
    if S.recs[i].on then finir(S.recs[i]) end
  end
  S.actif = false
end

local function estRacine(frame)
  local p = frame.GetParent and frame:GetParent() or nil
  while p do
    if B.decor(p) then return false end
    p = p.GetParent and p:GetParent() or nil
  end
  return true
end

local function racineActive(frame)
  if not frame:IsVisible() then return false end
  local m = B.mosaic(frame)
  return fondValide(m)
end

local evaluerTout
local PAS = 1 / 20

local function pas(elapsed)
  local stale = false
  for i = 1, nbActifs do
    local S = actifs[i]
    if S.frame:IsVisible() then
      avancer(S, elapsed)
    else
      stale = true
    end
  end
  if stale then evaluerTout() end
end

local function reglageActif()
  local P = EbonAPI and EbonAPI.Parameters
  local lire = P and P.animating
  if type(lire) ~= "function" then return true end
  return lire() and true or false
end

evaluerTout = function()
  local permis = reglageActif()
  for frame in pairs(connus) do
    local S = etats[frame]
    local actif = permis and estRacine(frame) and racineActive(frame)
    if actif then
      if not S then S = creerEtat(frame) end
      if not S.actif then
        S.actif = true
        S.t = 0
        S.tcible = 0
        S.suiv = PREMIERE_MIN + S.rnd() * (PREMIERE_MAX - PREMIERE_MIN)
      end
    elseif S and S.actif then
      desactiver(S)
    end
  end
  local n = 0
  for frame in pairs(connus) do
    local S = etats[frame]
    if S and S.actif then
      n = n + 1
      actifs[n] = S
    end
  end
  for i = n + 1, nbActifs do actifs[i] = nil end
  nbActifs = n
  if not moteur then
    moteur = EbonAPI.LivingPage.kit.clock(UIParent, pas, PAS, "MagmatharGouttes")
    moteur:Hide()
  end
  local veut = n > 0
  if veut ~= moteurOn then
    moteurOn = veut
    if veut then moteur:Show() else moteur:Hide() end
  end
end

B.onDecorate(function(frame)
  if not frame or not frame.HookScript then return end
  if not crochets[frame] then
    crochets[frame] = true
    connus[frame] = true
    frame:HookScript("OnShow", evaluerTout)
    frame:HookScript("OnHide", evaluerTout)
    frame:HookScript("OnSizeChanged", function(self)
      local S = etats[self]
      if not (S and S.actif) then evaluerTout() end
    end)
  end
  evaluerTout()
end)

if EbonAPI and EbonAPI.On then
  EbonAPI:On("PARAMETER_CHANGED", function(_, name)
    if name == "animationQuality" then
      for frame in pairs(connus) do
        local S = etats[frame]
        if S then S.tcible = 0 end
      end
      evaluerTout()
    end
  end)
end

if type(B.apply) == "function" then
  hooksecurefunc(B, "apply", evaluerTout)
end

local PA = EbonAPI.PrestigeAnimations
local original = PA and PA.coeur
if type(original) == "function" then
  PA.coeur = function(ring, countText)
    original(ring, countText)
    if ring then couronnes[ring] = true end
  end
end
