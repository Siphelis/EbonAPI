local NS = SkillTreeAutoLoad

-- STAL compact dense : la carte de l'arbre (W2).
-- Pools de boutons de noeuds et de textures de liens REUTILISES (jamais 1690), noeuds
-- choisis par la grille de NS.Dense.Data (aucune boucle sur tous les noeuds), zoom et
-- glisser sans AnimationGroup ni SetRotation. Les couleurs viennent de EbonAPI.Palette /
-- EbonAPI.Skins, les rappels passent par pcall.
--
-- HYPOTHESES sur NS.Dense.Data (formes non fixees au contrat, isolees dans les fonctions
-- d'acces LinkEnds, BoundsOf, LinksOf ; a corriger ICI si W1 en choisit d'autres) :
--   H1 un lien est {a=,b=} ou {from=,to=} ou {id1,id2} (ids de noeuds), ou un indice dans Data.Links ;
--   H2 Data.LinksIn(rect) prend UNE table {x0=,y0=,x1=,y1=} (aussi [1..4]) et rend une liste de liens ;
--   H3 Data.Bounds = {minX,minY,maxX,maxY} ou {x0,y0,x1,y1} ou {xmin,...} ou [1..4] ;
--   H4 Data.Grid:Query(x0,y0,x1,y1) en coordonnees de DONNEES (y vers le haut), rend une liste d'ids ;
--   H5 Data.ById[id] = {x=,y=,currency=} ; IconOf(id) rend un chemin de texture.
local Map = {}
NS.Dense = NS.Dense or {}
NS.Dense.Map = Map

-- Zoom, tailles, liens, couleurs : jetons tree.dense.* du skin (valeurs de PE, SK:2450-2453, pour les zooms) ; ordre, plafonds et seuils : EbonAPI.Common (stal.*).
-- Maquette : sous iconMinPx un noeud est un carre (plein = appris, contour = achetable, gris = verrouille) ;
-- l'icone du sort apparait des que le noeud mesure assez de pixels pour etre lisible : seuil sur la taille REELLE
-- (NODE_SIZE * zoom), pas sur un zoom : au zoom par defaut (0.6) un noeud fait 18 px, l'icone est donc visible.
-- Le seuil (jeton tree.dense.iconMinPx) est lu a l'usage, jamais a la charge : il suit le skin actif.
local Common = EbonAPI.Common
local function Dense(name) return EbonAPI.Skins.value("tree.dense." .. name) end
-- Mise en page (unites de donnees -> pixels : coordonnee * SPACING_SCALE * zoom)
-- Plafonds D8 (surplus non affiche, jamais cree au-dela)
-- Liens
-- Glisser, recentrage

-- Jetons de palette par etat (D12/D13)
-- Cles par etat : jetons tree.dense.state* (lus a l'usage ; "unknown" = adaptateur W5, dense_state.lua STATE_UNKNOWN)
local STATE_TOKEN = NS.Dense.STATE_TOKEN
local function StateKey(state) return Dense(STATE_TOKEN[state] or "stateUnknown") end
local DESATURATED = { locked = true, inconnu = true, unknown = true }

local floor, abs, sqrt, min, max = math.floor, math.abs, math.sqrt, math.min, math.max
local pcall, type, tostring = pcall, type, tostring

-- Acces tolerants aux donnees (hypotheses H1-H3)
local function LinkEnds(link)
    if type(link) ~= "table" then return nil end
    return link.a or link.from or link[1], link.b or link.to or link[2]
end

local function BoundsOf(b)
    if type(b) ~= "table" then return nil end
    local x0 = b.minX or b.x0 or b.xmin or b[1]
    local y0 = b.minY or b.y0 or b.ymin or b[2]
    local x1 = b.maxX or b.x1 or b.xmax or b[3]
    local y1 = b.maxY or b.y1 or b.ymax or b[4]
    if x0 and y0 and x1 and y1 then return x0, y0, x1, y1 end
end

local function LinksOf(Data, x0, y0, x1, y1)
    local list = Data.LinksIn({ x0, y0, x1, y1, x0 = x0, y0 = y0, x1 = x1, y1 = y1 })
    if type(list) ~= "table" then return {} end
    return list
end

local function Clamp(v, lo, hi)
    if v < lo then return lo elseif v > hi then return hi end
    return v
end

local function Fail(err)
    local handler = geterrorhandler and geterrorhandler()
    if handler then handler(err) end
end

local function Call(fn, ...)
    if not fn then return end
    local ok, err = pcall(fn, ...)
    if not ok then Fail(err) end
end

local function Cursor(frame)
    local x, y = GetCursorPosition()
    local scale = frame:GetEffectiveScale()
    return x / scale, y / scale
end

local function Abandon()
    if NS.View and NS.View.Abandon then NS.View.Abandon() end
end

local Methods = {}
local Meta = { __index = Methods }

local function ViewSize(self)
    local w, h = self.view:GetWidth(), self.view:GetHeight()
    if not w or w < 10 then w = Common.get("stal.defaultWidth") end
    if not h or h < 10 then h = Common.get("stal.defaultHeight") end
    return w, h
end

function Methods:Budget(value)
    local w, h = ViewSize(self)
    return floor(value * max(1, w * h / (Common.get("stal.defaultWidth") * Common.get("stal.defaultHeight"))))
end

local function ClampCenter(cx, cy)
    local x0, y0, x1, y1 = BoundsOf(NS.Dense.Data and NS.Dense.Data.Bounds)
    if not x0 then return cx, cy end
    return Clamp(cx, x0, x1), Clamp(cy, y0, y1)
end

local function Texture(owner, key, layer)
    local t = owner[key]
    if not t then
        t = owner:CreateTexture(nil, layer)
        t:SetTexture(Dense("linkTexStraight"))
        owner[key] = t
    end
    return t
end

local function PaintKey(tex, key)
    if tex.paintKey ~= key then
        tex.paintKey = key
        EbonAPI.Palette.paint(tex, "SetVertexColor", key)
    end
end

-- Police et ombre du skin actif : Bricks.font(fs, "small") (jeton fonts.small.*).
-- Jeton absent (nil) : repli sur la police du jeu, jamais de FontString sans police.
local function ApplyFont(fs)
    if not pcall(EbonAPI.Bricks.font, fs, "small") or not fs:GetFont() then
        fs:SetFont(STANDARD_TEXT_FONT, 10, "")
    end
end

local function NewButton(self)
    local btn = CreateFrame("Button", nil, self.layers.nodes)
    btn:RegisterForClicks("AnyUp")
    btn.border = btn:CreateTexture(nil, "BORDER")
    btn.border:SetTexture(Dense("linkTexStraight"))
    btn.border:SetAllPoints(btn)
    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    btn.icon:SetPoint("TOPLEFT", btn, "TOPLEFT", Dense("borderPx"), -Dense("borderPx"))
    btn.icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -Dense("borderPx"), Dense("borderPx"))
    btn.rank = btn:CreateFontString(nil, "OVERLAY")
    btn.rank:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", Common.get("stal.rankOffsetX"), Common.get("stal.rankOffsetY"))   -- PE : skillTree.lua:2972 (valeurs par defaut des jetons)
    ApplyFont(btn.rank)
    EbonAPI.Palette.paint(btn.rank, "SetTextColor", Dense("rankKey"))
    btn:SetScript("OnEnter", function(b)
        if NS.Dense.Jewels.Hidden() then return end
        self.hoverId = b.id
        NS.Overlay.NodeHalo(b, b.currency)   -- pièce de halo unique (overlay.lua), même qu'en vue standard
        if NS.Dense.Jewels.On() then NS.Dense.Jewels.Path(self, b.id, true) end
        Call(self.hoverFn, b.id, b)
    end)
    btn:SetScript("OnLeave", function(b)
        if self.hoverId == b.id then self.hoverId = nil end
        NS.Overlay.HideNodeHalo(b)
        NS.Dense.Jewels.Path(self)
        Call(self.hoverFn, nil)
    end)
    btn:SetScript("OnClick", function(b, button)
        if self.moved or NS.Dense.Jewels.Hidden() then return end
        Call(self.clickFn, b.id, button)
    end)
    btn:SetScript("OnMouseDown", function(_, button) self:BeginDrag(button) end)
    btn:SetScript("OnMouseUp", function(_, button) self:EndDrag(button) end)
    return btn
end

-- Fond du noeud : icone (zoom proche) ou carre uni (zoom lointain, aspect de la maquette).
local function PaintFill(btn, state, iconMode, iconPath)
    local kind = iconMode and "icon" or ("sq:" .. state)
    if btn.fillKind ~= kind then
        btn.fillKind = kind
        btn.iconPath = nil
        btn.icon.paintKey = nil
        if iconMode then
            local tint, trim = Common.get("stal.iconTint"), Common.get("stal.iconTrim")
            btn.icon:SetVertexColor(tint[1], tint[2], tint[3])
            btn.icon:SetTexCoord(trim, 1 - trim, trim, 1 - trim)   -- PE : skillTree.lua:3910 (valeur par defaut du jeton)
        else
            btn.icon:SetTexCoord(0, 1, 0, 1)
            btn.icon:SetTexture(Dense("linkTexStraight"))
            btn.icon:SetDesaturated(false)
            if state == "active" then
                PaintKey(btn.icon, StateKey("active"))
            elseif state == "ready" then
                PaintKey(btn.icon, Dense("fillKey"))
            else
                PaintKey(btn.icon, StateKey("locked"))
            end
        end
    end
    if iconMode then
        if btn.iconPath ~= iconPath then
            btn.iconPath = iconPath
            btn.icon:SetTexture(iconPath)
        end
        btn.icon:SetDesaturated(DESATURATED[state] and true or false)
        btn.icon:SetAlpha(state == "locked" and Dense("lockedAlpha") or 1)
    else
        btn.icon:SetAlpha((state == "locked" or state == "inconnu" or state == "unknown") and Dense("fillLockedAlpha") or 1)
    end
end

local function ConfigureButton(self, btn, id, node, sx, sy, snap, size, showText)
    local state = snap.state and snap.state[id] or "inconnu"
    btn.id = id
    btn.currency = node.currency
    btn:ClearAllPoints()
    btn:SetPoint("CENTER", self.content, "TOPLEFT", sx, -sy)
    local jewels = NS.Dense.Jewels.On()
    if jewels then
        if not (btn.styled == id and btn.styledRev == self.rev and btn.styledZoom == self.zoom and btn.jewel.on) then
            NS.Dense.Jewels.Button(btn, id, node, snap, self.zoom)
            btn.styled, btn.styledRev, btn.styledZoom = id, self.rev, self.zoom
        end
    else
        NS.Dense.Jewels.Undress(btn)
        btn:SetSize(size, size)
        local iconMode = size >= Dense("iconMinPx")
        PaintFill(btn, state, iconMode, iconMode and NS.Dense.Data.IconOf(id) or nil)
        PaintKey(btn.border, StateKey(state))
    end

    if jewels then
    elseif showText and snap.max and (snap.max[id] or 0) > 0 then
        btn.rank:SetText(tostring(snap.rank and snap.rank[id] or 0) .. "/" .. tostring(snap.max[id]))
        btn.rank:Show()
    else
        btn.rank:Hide()
    end

    if not jewels and snap.pending and snap.pending[id] then
        local t = Texture(btn, "pendingTex", "OVERLAY")
        t:SetAllPoints(btn.icon)
        PaintKey(t, Dense("pendingKey"))
        EbonAPI.Palette.alpha(t, Dense("pendingAlpha"))
        t:Show()
    elseif btn.pendingTex then
        btn.pendingTex:Hide()
    end

    if self.hoverId == id or (self.marks and self.marks[id]) then
        NS.Overlay.NodeHalo(btn, btn.currency)
    else
        NS.Overlay.HideNodeHalo(btn)
    end
    btn:Show()
end

local function Edge(a, b) return a * 100000 + b end

local function Keep(list, shown, count, keyOf, wanted)
    local held, taken, free = {}, {}, {}
    for i = 1, shown do
        local key = list[i] and list[i][keyOf]
        if key then held[key] = list[i] end
    end
    local first = {}
    for i = 1, count do
        local piece = held[wanted(i)]
        if piece and not taken[piece] then first[i], taken[piece] = piece, true end
    end
    for i = 1, #list do
        if not taken[list[i]] then free[#free + 1] = list[i] end
    end
    local at = 0
    for i = 1, count do
        local piece = first[i]
        if not piece then
            at = at + 1
            piece = free[at]
        end
        if not piece then
            count = i - 1
            break
        end
        list[i] = piece
    end
    local i = count
    for rest = at + 1, #free do
        i = i + 1
        list[i] = free[rest]
    end
end

local function Segment(self, tex, x1, y1, x2, y2, w, path, factor)
    local dx, dy = x2 - x1, -(y2 - y1)
    local len = sqrt(dx * dx + dy * dy)
    local tolerance = Common.get("stal.linkAxisTolerance")
    if len < Common.get("stal.linkMinLength") then return false end
    if not path and (abs(dy) < tolerance or abs(dx) < tolerance) then
        tex:SetTexture(Dense("linkTexStraight"))
        tex:SetTexCoord(0, 1, 0, 1)
        if abs(dy) < tolerance then tex:SetSize(len, w) else tex:SetSize(w, len) end
        return true
    end
    if self.tiltedMissing and not path then return false end
    local c, s = dx / len, dy / len
    local hw = (len * abs(c) + w * abs(s)) / 2
    local hh = (len * abs(s) + w * abs(c)) / 2
    factor = factor or Dense("linkTexFactor")
    local ku, kv = 1 / (len * factor), 1 / (w * factor)
    local function uv(qx, qy)
        return 0.5 + (qx * c + qy * s) * ku, 0.5 - (qy * c - qx * s) * kv
    end
    local ulx, uly = uv(-hw, hh)
    local llx, lly = uv(-hw, -hh)
    local urx, ury = uv(hw, hh)
    local lrx, lry = uv(hw, -hh)
    tex:SetTexture(path or Dense("linkTexTilted"))
    tex:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
    tex:SetSize(hw * 2, hh * 2)
    return true
end

local function PlaceLink(self, tex, x1, y1, x2, y2, lit, a, b)
    local dx, dy = x2 - x1, y2 - y1
    if sqrt(dx * dx + dy * dy) < Common.get("stal.linkMinLength") then return false end
    local w = lit and Dense("linkLitPx") or Dense("linkPx")
    local path, factor
    tex:ClearAllPoints()
    tex:SetPoint("CENTER", self.content, "TOPLEFT", (x1 + x2) / 2, -(y1 + y2) / 2)
    if a and tex.key == Edge(a, b) and tex.keyRev == self.rev and tex.keyZoom == self.zoom then
        tex.ends = { x1, y1, x2, y2 }
        return true
    end
    tex.key = a and Edge(a, b) or nil
    tex.keyRev, tex.keyZoom = self.rev, self.zoom
    if a then
        w, path, factor = NS.Dense.Jewels.Link(tex, a, b, self.snap or {}, self.zoom)
        tex.ends = { x1, y1, x2, y2 }
    else
        tex.child, tex.lit, tex.tone = nil, nil, nil
        PaintKey(tex, lit and Dense("mapLinkLitKey") or Dense("linkKey"))
    end
    return Segment(self, tex, x1, y1, x2, y2, w, path, factor)
end

local function Turn(tex, rect, angle)
    local cu, cv, hu, hv = (rect[1] + rect[2]) / 2, (rect[3] + rect[4]) / 2, (rect[2] - rect[1]) / 2, (rect[4] - rect[3]) / 2
    local c, s = math.cos(angle), math.sin(angle)
    tex:SetTexCoord(cu + (s - c) * hu, cv - (s + c) * hv, cu - (c + s) * hu, cv + (c - s) * hv,
        cu + (c + s) * hu, cv + (s - c) * hv, cu + (c - s) * hu, cv + (s + c) * hv)
end

local function Tint(tex, tone, alpha)
    tex:SetVertexColor(tone[1], tone[2], tone[3], alpha or tone[4] or 1)
end

local function WellPoint(well, x, y)
    return well.halfW + (x - well.lx) * well.k, well.halfH - (y - well.ly) * well.k
end

local function WellTrace(self, spec)
    local tex = self.content:CreateTexture(nil, "BACKGROUND")
    tex:SetDrawLayer("BACKGROUND", spec.sublevel)
    tex:Hide()
    return tex
end

local function WellGlow(self, path)
    local tex = self.layers.hubs:CreateTexture(nil, "BORDER")
    tex:SetTexture(path)
    tex:SetBlendMode("ADD")
    tex:Hide()
    return tex
end

local function AnimateWell(self)
    local well, spec, now = self.well, Common.get("stal.well"), GetTime()
    if not (well and well.full) then return end
    Turn(well.sigil, spec.sigilRect, now / spec.sigilTurn % 1 * 2 * math.pi)
    for _, t in ipairs(well.threads) do
        local p = (now / (t.lit and spec.periodLit or spec.periodDim) + t.phase) % 1
        local sx, sy = WellPoint(well, t.x1 + (t.x2 - t.x1) * p, t.y1 + (t.y2 - t.y1) * p)
        t.light:ClearAllPoints()
        t.light:SetPoint("CENTER", self.content, "TOPLEFT", sx, -sy)
        t.light:SetAlpha((t.lit and spec.alphaLit or spec.alphaDim) * math.sin(math.pi * p))
        t.light:Show()
    end
end

local function Stretch(self, spec, count, step, span)
    local list = {}
    for i = 1, count do
        list[i] = { from = min(1, step * (i - 1) / span), to = min(1, step * i / span), tex = WellTrace(self, spec) }
    end
    return list
end

local function BuildWell(self)
    local x, y, radius, inner = EbonAPI.Ebonhold.SoulAshWell()
    if not x then return nil end
    local unit = EbonAPI.Ebonhold.SkillTreeUnit()
    local spec, Data = Common.get("stal.well"), NS.Dense.Data
    local well = { x = x, y = y, radius = radius, unit = unit, beams = {}, threads = {} }
    for _, id in ipairs(inner) do
        local node = Data.ById[id]
        local len = node and sqrt((node.x - x) ^ 2 + (node.y - y) ^ 2) or 0
        if len > radius then
            well.beams[#well.beams + 1] = { x1 = x + (node.x - x) / len * radius, y1 = y + (node.y - y) / len * radius,
                x2 = node.x, y2 = node.y, glow = WellTrace(self, spec), core = WellTrace(self, spec) }
        end
    end
    for _, hub in ipairs(Data.Hubs or {}) do
        local len = sqrt((hub.x - x) ^ 2 + (hub.y - y) ^ 2)
        if len > radius then
            local span, r, g, b = len - radius, NS.HexToRGB(hub.color)
            local t = { classId = hub.classId, x1 = x + (hub.x - x) / len * radius, y1 = y + (hub.y - y) / len * radius,
                x2 = hub.x, y2 = hub.y, tone = { r or 1, g or 1, b or 1 }, phase = hub.classId * spec.phase % 1,
                light = WellGlow(self, spec.light) }
            local count = max(1, math.ceil(span * unit / spec.piece))
            t.pieces = Stretch(self, spec, count, span / count, span)
            t.stub = Stretch(self, spec, spec.stubSteps, spec.stub / spec.stubSteps, span)
            well.threads[#well.threads + 1] = t
        end
    end
    well.sigil = WellGlow(self, spec.sigil)
    well.sigil:SetTexCoord(unpack(spec.sigilRect))
    Tint(well.sigil, spec.sigilTone)
    well.sigil:SetAlpha(spec.sigilAlpha)
    well.clock = EbonAPI.LivingPage.kit.clock(self.layers.hubs, function() AnimateWell(self) end, spec.rate, "STALTreeWellClock")
    well.clock:Hide()
    self.well = well
    return well
end

local function PaintWell(well, spec)
    local Ebonhold = EbonAPI.Ebonhold
    local full = Ebonhold.SoulAshWellFull()
    if full ~= well.full then
        well.full = full
        for _, beam in ipairs(well.beams) do
            Tint(beam.glow, spec.gold)
            Tint(beam.core, full and spec.coreFull or spec.coreDim)
        end
        if full then
            well.sigil:Show()
            well.clock:Show()
        else
            well.sigil:Hide()
            well.clock:Hide()
        end
    end
    for _, t in ipairs(well.threads) do
        local lit = full and Ebonhold.ClassMaxed(t.classId)
        if lit ~= t.lit then
            t.lit = lit
            for _, part in ipairs(t.pieces) do Tint(part.tex, lit and spec.threadLit or spec.threadDim) end
            for i, part in ipairs(t.stub) do
                Tint(part.tex, t.tone, (lit and spec.stubLit or spec.stubDim) * (1 - (i - 1) / #t.stub) ^ spec.stubFade)
            end
            Tint(t.light, lit and spec.lightToneLit or spec.lightToneDim)
        end
        if not full then t.light:Hide() end
    end
end

local function PlaceTrace(self, well, tex, ax, ay, bx, by, w, shown)
    if not shown or max(ax, bx) < well.x0 or min(ax, bx) > well.x1 or max(ay, by) < well.y0 or min(ay, by) > well.y1 then
        tex:Hide()
        return
    end
    local x1, y1 = WellPoint(well, ax, ay)
    local x2, y2 = WellPoint(well, bx, by)
    tex:ClearAllPoints()
    tex:SetPoint("CENTER", self.content, "TOPLEFT", (x1 + x2) / 2, -(y1 + y2) / 2)
    if Segment(self, tex, x1, y1, x2, y2, w) then tex:Show() else tex:Hide() end
end

local function PlaceParts(self, well, t, list, w)
    local dx, dy = t.x2 - t.x1, t.y2 - t.y1
    for _, part in ipairs(list) do
        PlaceTrace(self, well, part.tex, t.x1 + dx * part.from, t.y1 + dy * part.from, t.x1 + dx * part.to, t.y1 + dy * part.to, w, true)
    end
end

function Methods:LayoutWell(halfW, halfH, k, lx, ly, x0, y0, x1, y1)
    local well = self.well or BuildWell(self)
    if not well then return end
    local spec, scale = Common.get("stal.well"), k / well.unit
    well.halfW, well.halfH, well.lx, well.ly, well.k = halfW, halfH, lx, ly, k
    well.x0, well.y0, well.x1, well.y1 = x0, y0, x1, y1
    PaintWell(well, spec)
    local wx, wy = WellPoint(well, well.x, well.y)
    EbonAPI.Ebonhold.LendSoulAshWell(self.layers.hubs, wx, wy, scale, self.content:GetFrameLevel() + 2, self.press, self.release)
    local size = well.radius * 2 * spec.sigilSize * k
    well.sigil:ClearAllPoints()
    well.sigil:SetPoint("CENTER", self.content, "TOPLEFT", wx, -wy)
    well.sigil:SetSize(size, size)
    for _, beam in ipairs(well.beams) do
        PlaceTrace(self, well, beam.glow, beam.x1, beam.y1, beam.x2, beam.y2, spec.beamGlow * scale, well.full)
        PlaceTrace(self, well, beam.core, beam.x1, beam.y1, beam.x2, beam.y2, spec.beamCore * scale, true)
    end
    local thread = max(1, spec.thread * scale)
    for _, t in ipairs(well.threads) do
        PlaceParts(self, well, t, t.pieces, thread)
        PlaceParts(self, well, t, t.stub, thread)
        local light = (t.lit and spec.lightLit or spec.lightDim) * scale
        t.light:SetSize(light, light)
    end
end

-- Selection plafonnee : si n depasse cap, un element sur n/cap (repartition uniforme)
local function Pick(list, i, n, cap)
    if n <= cap then return list[i] end
    return list[floor((i - 1) * n / cap) + 1]
end

local function LayoutCenter(self)
    local pan = self.pan
    if pan then return pan.x, pan.y, pan.spanX, pan.spanY end
    return self.cx, self.cy, 0, 0
end

local function PanCovers(pan, x, y)
    return pan and math.abs(x - pan.x) <= pan.spanX and math.abs(y - pan.y) <= pan.spanY
end

function Methods:Bound(x, y) return ClampCenter(x, y) end

function Methods:LayoutHubs(vw, vh, k)
    local Ebonhold, pool = EbonAPI.Ebonhold, self.hubPieces
    local unit, jewels = Ebonhold.SkillTreeUnit(), NS.Dense.Jewels.On()
    local lx, ly = LayoutCenter(self)
    local base = self.content:GetFrameLevel() + 2
    for i, hub in ipairs(NS.Dense.Data and NS.Dense.Data.Hubs or {}) do
        local sx, sy = vw / 2 + (hub.x - lx) * k, vh / 2 - (hub.y - ly) * k
        local piece = pool[i] or {}
        pool[i] = piece
        if unit then Ebonhold.LendClassHub(hub.classId, self.layers.hubs, sx, sy, k / unit, base, self.press, self.release) end
        if jewels then
            NS.Dense.Jewels.Hub(self, piece, hub, sx, sy, Common.get("stal.jewels").hubRadius * k)
        elseif piece.halo then
            piece.halo:Hide()
        end
    end
end

local function NodeText(node)
    if node._searchText then return node._searchText end
    local names, complete = {}, true
    for _, spell in ipairs(node.spells or {}) do
        local name = GetSpellInfo(spell)
        if name then names[#names + 1] = string.lower(name) else complete = false end
    end
    local text = table.concat(names, "\n")
    if complete then node._searchText = text end
    return text
end

local function HasFilter(self)
    return self.filter ~= nil and self.filter ~= ""
end

local function Matches(self, node)
    if not HasFilter(self) then return true end
    return string.find(NodeText(node), self.filter, 1, true) ~= nil
end

function Methods:Layout()
    if self.destroyed then return end
    local Data = NS.Dense.Data
    local snap = self.snap or {}
    local vw, vh = ViewSize(self)
    local z = self.zoom
    local k = Common.get("stal.spacingScale") * z
    self.content:SetSize(vw, vh)
    local cx, cy, spanX, spanY = LayoutCenter(self)
    local hx, hy = (vw / 2 + Dense("viewMargin")) / k + spanX, (vh / 2 + Dense("viewMargin")) / k + spanY
    local x0, y0, x1, y1 = cx - hx, cy - hy, cx + hx, cy + hy
    local halfW, halfH = vw / 2, vh / 2
    self:LayoutHubs(vw, vh, k)
    self:LayoutWell(halfW, halfH, k, cx, cy, x0, y0, x1, y1)

    -- noeuds en vue (grille)
    local ids = Data.Grid:Query(x0, y0, x1, y1) or {}
    if HasFilter(self) then
        local kept = self.filtered or {}
        self.filtered = kept
        for i = #kept, 1, -1 do kept[i] = nil end
        for _, id in ipairs(ids) do
            local node = Data.ById[id]
            if node and Matches(self, node) then kept[#kept + 1] = id end
        end
        ids = kept
    end
    local jewels = NS.Dense.Jewels.On()
    local far = jewels and NS.Dense.Jewels.Far(z)
    if jewels then NS.Dense.Jewels.Attach(self, NewButton) end
    if far then
        NS.Dense.Jewels.Gems(self, ids, function(node) return halfW + (node.x - cx) * k, halfH - (node.y - cy) * k end, z)
        ids = {}
    else
        NS.Dense.Jewels.NoGems(self)
    end
    local n = #ids
    local cap = self:Budget(jewels and Common.get("stal.jewels").buttons or Common.get("stal.maxButtons"))
    local count = min(n, cap)
    local size = max(Dense("nodeMinPx"), Dense("nodeSize") * z)
    local showText = z >= Dense("textMinZoom")
    local pool = self.buttons
    for i = #pool + 1, count do
        local btn = NewButton(self)
        btn:Hide()
        pool[i] = btn
    end
    if jewels then Keep(pool, self.nodesShown, count, "styled", function(i) return Pick(ids, i, n, cap) end) end
    for i = 1, count do
        local id = Pick(ids, i, n, cap)
        local node = Data.ById[id]
        if node then
            local btn = pool[i]
            ConfigureButton(self, btn, id, node, halfW + (node.x - cx) * k, halfH - (node.y - cy) * k,
                snap, size, showText)
        else
            count = i - 1
            break
        end
    end
    for i = count + 1, self.nodesShown do
        if pool[i] then pool[i]:Hide() end
    end
    self.nodesShown = count
    self:SyncButtonLevels()
    if HasFilter(self) and self.hoverId ~= nil then
        local hovered = false
        for i = 1, count do
            if pool[i].id == self.hoverId then hovered = true break end
        end
        if not hovered then
            for _, b in ipairs(pool) do
                if b.id == self.hoverId and b.halo then b.halo:Hide() end
            end
            self.hoverId = nil
            Call(self.hoverFn, nil)
        end
    end
    -- liens en vue
    local links = LinksOf(Data, x0, y0, x1, y1)
    local ln = #links
    local tex, used = self.linkTex, 0
    local rank = snap.rank or {}
    local most = self:Budget(jewels and Common.get("stal.jewels").links or Common.get("stal.maxLinks"))
    if jewels then
        local total = min(ln, most)
        for i = #tex + 1, total do
            tex[i] = NS.Dense.Jewels.LinkOwner(self, i):CreateTexture(nil, "BACKGROUND")
            tex[i]:Hide()
        end
        Keep(tex, self.linksShown, total, "key", function(i)
            local link = Pick(links, i, ln, most)
            if type(link) == "number" then link = Data.Links[link] end
            local a, b = LinkEnds(link)
            return a and b and Edge(a, b)
        end)
    end
    for i = 1, min(ln, most) do
        local link = Pick(links, i, ln, most)
        if type(link) == "number" then link = Data.Links[link] end
        local a, b = LinkEnds(link)
        local na, nb = a and Data.ById[a], b and Data.ById[b]
        if na and nb and Matches(self, na) and Matches(self, nb) then
            local t = tex[used + 1]
            if not t then
                t = NS.Dense.Jewels.LinkOwner(self, used + 1):CreateTexture(nil, "BACKGROUND")
                tex[used + 1] = t
            end
            local lit = (rank[a] or 0) > 0 and (rank[b] or 0) > 0
            if PlaceLink(self, t, halfW + (na.x - cx) * k, halfH - (na.y - cy) * k,
                halfW + (nb.x - cx) * k, halfH - (nb.y - cy) * k, lit, jewels and a, b) then
                used = used + 1
                t:Show()
            end
        end
    end
    for i = used + 1, self.linksShown do
        if tex[i] then tex[i]:Hide() end
    end
    self.linksShown = used
    if not self.pan then self.calm = count end
    self.laid = { snap = self.snap, cx = self.cx, cy = self.cy, zoom = z, vw = vw, vh = vh, pan = self.pan }
end

function Methods:SetFilter(text)
    local value = string.lower(text or "")
    if value == (self.filter or "") then return end
    self.filter = value
    self.laid = nil
    self:Layout()
end

function Methods:SyncButtonLevels()
    local level = self.content:GetFrameLevel() + 2
    local first = self.buttons[1]
    if not first or first:GetFrameLevel() == level then return end
    for _, btn in ipairs(self.buttons) do btn:SetFrameLevel(level) end
end

function Methods:SetView(cx, cy, zoom, defer)
    local newZoom = Clamp(zoom or self.zoom, NS.View.ZoomLimits())
    local nx, ny = ClampCenter(cx or self.cx, cy or self.cy)
    local pan = self.pan
    if pan and newZoom == self.zoom and not defer and PanCovers(pan, nx, ny) then
        self.cx, self.cy = nx, ny
        local k = Common.get("stal.spacingScale") * self.zoom
        self.view:SetHorizontalScroll((nx - pan.x) * k)
        self.view:SetVerticalScroll(-(ny - pan.y) * k)
        for _, fn in ipairs(self.viewFns) do Call(fn, self.cx, self.cy, self.zoom) end
        return
    end
    self.zoom = newZoom
    self.cx, self.cy = nx, ny
    self:UpdateZoomText()
    if self.pan then
        self.pan = nil
        self.view:SetHorizontalScroll(0)
        self.view:SetVerticalScroll(0)
    end
    if not defer then self:Layout() end
    for _, fn in ipairs(self.viewFns) do Call(fn, self.cx, self.cy, self.zoom) end
end

-- Controle « - 60 % + » dans la barre du bas, a droite : l'element Kit « zoom » ; chaque + ou - avance d'un cran
-- de la molette (NS.View.WheelZoom) ; cree seulement a la demande (jamais dans Create, que les essais de la carte appellent
-- sans Kit) ; la molette met l'element a jour (SetValue ne rappelle pas onChange).
function Methods:UpdateZoomText()
    if self.zoomControl then self.zoomControl:SetValue(self.zoom) end
end

function Methods:ZoomBy(notches)
    self:SetView(self.cx, self.cy, (NS.View.WheelZoom(self.zoom, notches)))
end

local function ApplyZoomLevel(self)
    local control = self.zoomControl
    local level = self.zoomBottom:GetFrameLevel() + 1
    -- SetFrameLevel ne touche pas les enfants : les boutons - et + (crees au niveau d'origine) resteraient SOUS le fond du
    -- controle. Chaque descendant suit donc le decalage de niveau du controle.
    local shift = level - control:GetFrameLevel()
    local function Follow(frame)
        for _, child in ipairs({ frame:GetChildren() }) do
            child:SetFrameLevel(child:GetFrameLevel() + shift)
            Follow(child)
        end
    end
    Follow(control)
    control:SetFrameLevel(level)
end

-- Le controle de zoom est toujours dans la barre du bas, a droite, quel que soit le skin.
function Methods:PlaceZoomControl()
    local control = self.zoomControl
    if not control then return end
    local dock = self.zoomBottom
    if dock ~= control:GetParent() then
        control:SetParent(dock)
        self.zoomAnchor = nil
        ApplyZoomLevel(self)
    end
    local x = -Dense("pad")
    local last = self.zoomAnchor
    if last and last[1] == dock and last[2] == x then return end
    self.zoomAnchor = { dock, x }
    control:ClearAllPoints()
    control:SetPoint("RIGHT", dock, "RIGHT", x, 0)
end

function Methods:AttachZoomControl(api, bottom)
    if self.zoomControl then return self.zoomControl end
    local view = self.view
    self.zoomBottom = bottom
    local zoomMin, zoomMax, zoomRatio = NS.View.ZoomLimits()
    local button, gap = EbonAPI.Bricks.value("widgets.zoom.height"), EbonAPI.Bricks.value("widgets.zoom.gap")
    local control = api:Create("zoom", view, {
        width = 2 * button + 2 * gap + Common.get("stal.zoomReadout"),
        value = self.zoom, min = zoomMin, max = zoomMax, step = zoomRatio,
        onChange = function(value)
            Abandon()
            local notches = value > self.zoom and 1 or (value < self.zoom and -1 or 0)
            if notches ~= 0 then Call(self.ZoomBy, self, notches) end
        end,
    })
    self.zoomControl = control
    self:PlaceZoomControl()
    ApplyZoomLevel(self)
    return control
end

function Methods:PanTo(cx, cy, toX, toY, zoom)
    local pan = self.pan
    local covered = pan and math.abs(toX - pan.x) <= pan.spanX and math.abs(toY - pan.y) <= pan.spanY
    if not covered or (zoom and zoom ~= self.zoom) then
        self.zoom = Clamp(zoom or self.zoom, NS.View.ZoomLimits())
        self:UpdateZoomText()
        self.pan = {
            x = (self.cx + toX) / 2, y = (self.cy + toY) / 2, toX = toX, toY = toY,
            spanX = math.abs(toX - self.cx) / 2, spanY = math.abs(toY - self.cy) / 2,
        }
        self:Layout()
    end
    local k = Common.get("stal.spacingScale") * self.zoom
    self.cx, self.cy = ClampCenter(cx, cy)
    self.view:SetHorizontalScroll((self.cx - self.pan.x) * k)
    self.view:SetVerticalScroll(-(self.cy - self.pan.y) * k)
    for _, fn in ipairs(self.viewFns) do Call(fn, self.cx, self.cy, self.zoom) end
end

function Methods:GetView() return self.cx, self.cy, self.zoom end

local function SameSnap(a, b)
    if a == b then return true end
    if type(a) ~= "table" or type(b) ~= "table" then return false end
    for key, va in pairs(a) do
        if key ~= "preset" then
            local vb = b[key]
            if va ~= vb then
                if type(va) ~= "table" or type(vb) ~= "table" then return false end
                for k, v in pairs(va) do if vb[k] ~= v then return false end end
                for k in pairs(vb) do if va[k] == nil then return false end end
            end
        end
    end
    for key in pairs(b) do if key ~= "preset" and a[key] == nil then return false end end
    return true
end

function Methods:Refresh(snapshot)
    local laid = self.laid
    if snapshot and laid and SameSnap(laid.snap, snapshot) and laid.zoom == self.zoom and laid.pan == self.pan
        and ((self.pan and PanCovers(self.pan, self.cx, self.cy)) or (laid.cx == self.cx and laid.cy == self.cy)) then
        local vw, vh = ViewSize(self)
        if laid.vw == vw and laid.vh == vh then return end
    end
    if snapshot then self.snap = snapshot end
    self.rev = self.rev + 1
    self:Layout()
end

function Methods:SetHighlight(marks)
    local before = self.marks
    self.marks = marks
    local pool = self.buttons
    for i = 1, self.nodesShown do
        local btn = pool[i]
        local id = btn and btn.id
        if id and ((before and before[id]) or (marks and marks[id])) then
            if self.hoverId == id or (marks and marks[id]) then
                NS.Overlay.NodeHalo(btn, btn.currency)
            else
                NS.Overlay.HideNodeHalo(btn)
            end
        end
    end
end

local SAFETY_MIN_ZOOM = 0.1

local function NodesBox(ids)
    local x0, y0, x1, y1
    for id in pairs(ids or {}) do
        local node = NS.Dense.Data.ById[id]
        if node then
            x0, x1 = min(x0 or node.x, node.x), max(x1 or node.x, node.x)
            y0, y1 = min(y0 or node.y, node.y), max(y1 or node.y, node.y)
        end
    end
    return x0, y0, x1, y1
end

function Methods:Surface()
    local map = self
    local surface = {}

    function surface.visible() return not map.destroyed and map.view:IsVisible() and true or false end
    function surface.ready() return not map.destroyed end
    function surface.get() return map.zoom, map.cx, map.cy end

    surface.geometry = {
        frame = function() return map.content end,
        rect = function()
            local vw, vh = ViewSize(map)
            local hs, vs = map.view:GetHorizontalScroll(), map.view:GetVerticalScroll()
            return hs, vs, hs + vw, vs + vh
        end,
        point = function(id)
            local node = NS.Dense.Data.ById[id]
            if not node then return nil end
            local vw, vh = ViewSize(map)
            local k = Common.get("stal.spacingScale") * map.zoom
            local hs, vs = map.view:GetHorizontalScroll(), map.view:GetVerticalScroll()
            return vw / 2 + (node.x - map.cx) * k + hs, vh / 2 - (node.y - map.cy) * k + vs
        end,
    }

    function surface.place(zoom, cx, cy, defer)
        map.anim:SetScript("OnUpdate", nil)
        map:SetView(cx, cy, zoom, defer)
    end

    function surface.pan(cx, cy, toX, toY, zoom)
        map:PanTo(cx, cy, toX, toY, zoom)
    end

    function surface.plan(missing, affordable, originZoom)
        local x0, y0, x1, y1 = NodesBox(missing)
        if not x0 then return nil end
        local vw, vh = ViewSize(map)
        local spacing = Common.get("stal.spacingScale")
        local margin = Dense("viewMargin")
        local fit = NS.View.FitBox(max(x1 - x0, 1) * spacing, max(y1 - y0, 1) * spacing, vw, vh, margin)
        if fit < SAFETY_MIN_ZOOM then
            local f0, g0, f1, g1
            if affordable and next(affordable) then f0, g0, f1, g1 = NodesBox(affordable) end
            if not f0 then f0, g0, f1, g1 = NodesBox(NS.Plan.LargestGroup(missing)) end
            if f0 then
                x0, y0, x1, y1 = f0, g0, f1, g1
                fit = NS.View.FitBox(max(x1 - x0, 1) * spacing, max(y1 - y0, 1) * spacing, vw, vh, margin)
            end
        end
        return max(SAFETY_MIN_ZOOM, min(originZoom, fit)), (x0 + x1) / 2, (y0 + y1) / 2
    end

    return surface
end

function Methods:OnHover(fn) self.hoverFn = fn end
function Methods:OnNodeClick(fn) self.clickFn = fn end
-- Ajout hors contrat : suivre les changements de vue (minimap) ; appelee sous pcall.
function Methods:OnView(fn) self.viewFns[#self.viewFns + 1] = fn end
-- Ajout hors contrat : l'asset link_line de PE est absent -> liens inclines non dessines.
function Methods:SetTiltedMissing(flag) self.tiltedMissing = flag and true or false; self.laid = nil; self:Layout() end
-- Molette : meme echelle de crans, meme cale et meme point fixe que la vue normale (NS.View.WheelZoom) ; le point de
-- donnees sous le curseur reste dessous, en avant comme en arriere.
function Methods:Wheel(delta)
    Abandon()
    self.wheelNotches = self.wheelNotches + (delta > 0 and 1 or -1)
    self.wheelFrame:SetScript("OnUpdate", self.onWheel)
end

function Methods:WheelStep()
    local notches = self.wheelNotches
    self.wheelNotches = 0
    self.wheelFrame:SetScript("OnUpdate", nil)
    if notches == 0 then return end
    local vw, vh = ViewSize(self)
    local z = self.zoom
    local zn = NS.View.WheelZoom(self.zoomTo or z, notches)
    if zn == z then return end
    local mx, my = Cursor(self.view)
    local ax, ay = mx - self.view:GetLeft(), self.view:GetTop() - my
    local k, kn = Common.get("stal.spacingScale") * z, Common.get("stal.spacingScale") * zn
    local px, py = self.cx + (ax - vw / 2) / k, self.cy - (ay - vh / 2) / k
    if NS.Dense.Jewels.On() and not (NS.Dense.Jewels.Far(z) or NS.Dense.Jewels.Far(zn)) then
        NS.Dense.Jewels.Glide(self, px, py, ax, ay, zn)
        return
    end
    self.anim:SetScript("OnUpdate", nil)
    self.zoomTo = nil
    self:SetView(px - (ax - vw / 2) / kn, py + (ay - vh / 2) / kn, zn)
end

function Methods:BeginDrag(button)
    if button ~= "LeftButton" and button ~= "RightButton" then return end
    Abandon()
    self.dragging = true
    self.moved = false
    self.anim:SetScript("OnUpdate", nil)
    self.zoomTo, self.speedX, self.speedY, self.speedAt = nil, nil, nil, nil
    self.dragX, self.dragY = Cursor(self.view)
    self.dragCx, self.dragCy = self.cx, self.cy
    self.view:SetScript("OnUpdate", function(_, elapsed) self:DragStep(elapsed) end)
end

function Methods:DragStep(elapsed)
    if not self.dragging then return end
    -- comme PE : au plus un pas par DRAG_INTERVAL (elapsed plafonne a 0,1 s) ; sans argument = un pas immediat
    if elapsed then
        self.dragTimer = (self.dragTimer or 0) + math.min(elapsed, 0.1)
        if self.dragTimer < Common.get("stal.dragInterval") - 1e-9 then return end
        self.dragTimer = 0
    end
    local mx, my = Cursor(self.view)
    local dx, dy = mx - self.dragX, my - self.dragY
    if not self.moved and abs(dx) < Common.get("stal.dragThreshold") and abs(dy) < Common.get("stal.dragThreshold") then return end
    self.moved = true
    local k = Common.get("stal.spacingScale") * self.zoom
    local now = GetTime()
    local gap = now - (self.speedAt or 0)
    local tx, ty = ClampCenter(self.dragCx - dx / k, self.dragCy - dy / k)
    if gap > 0 and gap < 0.2 then
        self.speedX = 0.5 * (self.speedX or 0) + 0.5 * (tx - self.cx) / gap
        self.speedY = 0.5 * (self.speedY or 0) + 0.5 * (ty - self.cy) / gap
    end
    self.speedAt = now
    NS.Dense.Jewels.Slide(self, tx, ty)
    self:SetView(tx, ty, self.zoom)
end

function Methods:EndDrag(button)
    if button ~= "LeftButton" and button ~= "RightButton" then return end
    local coast = self.dragging and self.moved
    self.dragging = false
    self.view:SetScript("OnUpdate", nil)
    if coast and not NS.Dense.Jewels.Coast(self) then NS.Dense.Jewels.Settle(self) end
end

-- Recentrage court par OnUpdate (frame creee une fois a Create, script pose seulement pendant le mouvement)
function Methods:CenterOn(x, y, animated)
    Abandon()
    local tx, ty = ClampCenter(x, y)
    if not animated then
        self.anim:SetScript("OnUpdate", nil)
        self:SetView(tx, ty, self.zoom)
        return
    end
    local sx, sy, t = self.cx, self.cy, 0
    self.anim:SetScript("OnUpdate", function(frame, elapsed)
        t = t + (elapsed or 0)
        local p = Clamp(t / Common.get("stal.centerSeconds"), 0, 1)
        local e = p * p * (3 - 2 * p)
        self:SetView(sx + (tx - sx) * e, sy + (ty - sy) * e, self.zoom)
        if p >= 1 then frame:SetScript("OnUpdate", nil) end
    end)
end

function Methods:Destroy()
    self.destroyed = true
    self.dragging = false
    self.view:SetScript("OnUpdate", nil)
    self.anim:SetScript("OnUpdate", nil)
    self.wheelFrame:SetScript("OnUpdate", nil)
    self.view:Hide()
    self.hoverFn, self.clickFn, self.snap, self.marks, self.viewFns = nil, nil, nil, nil, {}
    if self.well then self.well.clock:Hide() end
    EbonAPI.Ebonhold.ReturnSkillTreePieces()
end

local LAYERS = { "linkShelves", "hubs", "gems", "nodes", "effects" }

function Map.Create(parent)
    local self = setmetatable({}, Meta)
    local view = CreateFrame("ScrollFrame", nil, parent)
    local content = CreateFrame("Frame", nil, view)
    view:SetScrollChild(content)
    view:EnableMouse(true)
    view:EnableMouseWheel(true)
    self.view, self.content = view, content
    self.anim = CreateFrame("Frame", nil, view)
    self.wheelFrame, self.wheelNotches = CreateFrame("Frame", nil, view), 0
    self.onWheel = function() self:WheelStep() end
    self.press = function(button) self:BeginDrag(button) end
    self.release = function(button) self:EndDrag(button) end
    self.hubPieces = {}
    self.layers = {}
    for _, name in ipairs(LAYERS) do
        local layer = CreateFrame("Frame", nil, content)
        layer:SetAllPoints(content)
        self.layers[name] = layer
    end
    self.buttons, self.linkTex, self.viewFns = {}, {}, {}
    self.nodesShown, self.linksShown, self.rev = 0, 0, 0
    self.zoom, self.cx, self.cy = Dense("defaultZoom"), 0, 0
    view:SetScript("OnMouseWheel", function(_, delta) self:Wheel(delta) end)
    view:SetScript("OnMouseDown", function(_, button) self.press(button) end)
    view:SetScript("OnMouseUp", function(_, button) self.release(button) end)
    view:SetScript("OnSizeChanged", function() self:Layout() end)
    -- Entree de la souris sur la vue : la surface a pu etre remontee depuis le dernier Layout.
    view:HookScript("OnEnter", function() self:SyncButtonLevels() end)
    return self
end

-- Valeurs exposees, lues a l'usage (jeton du skin ou EbonAPI.Common), jamais recopiees.
Map.LinkTexTilted = function() return Dense("linkTexTilted") end
-- Ajout W5 : le controleur en deduit le rectangle de vue de la minimap et teste l'asset des liens inclines.
