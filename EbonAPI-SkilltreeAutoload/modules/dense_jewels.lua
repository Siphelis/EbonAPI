local NS = SkillTreeAutoLoad
local Jewels = {}
NS.Dense.Jewels = Jewels

local EbonAPI = EbonAPI
local Common = EbonAPI.Common
local floor, min, max, sqrt, log, exp, sin = math.floor, math.min, math.max, math.sqrt, math.log, math.exp, math.sin
local ipairs, pairs, random = ipairs, pairs, math.random
local CreateFrame, GetCursorPosition = CreateFrame, GetCursorPosition

local CELL = 1 / 8
local RANK_START = { [3] = 0, [4] = 4, [5] = 9, [6] = 15, [8] = 22 }
local METAL = { ash = 0, shard = 1, essence = 2, artisan = 3 }
local LIGHT, VIVID, IRON = 4, 5, 6
local GEM, RING, DISC, PLAQUE = 0, 1, 2, 3
local ROUND, KEPT, POINTS = 0, 1, 2
local LIT = { active = true }
local READY = { ready = true, nopoints = true }

local function Spec() return Common.get("stal.jewels") end

local base

function Jewels.On()
    local tree = EbonAPI.DressTree
    base = NS.Dense.Chrome.OnArt() and tree.artPath("living") or base
    return base ~= nil and NS.Dense.Chrome.OnArt()
end

local function Cell(texture, column, row)
    texture:SetTexCoord(column * CELL, (column + 1) * CELL, row * CELL, (row + 1) * CELL)
end

local function Atlas(owner, layer)
    local texture = owner:CreateTexture(nil, layer)
    texture:SetTexture(base .. "TreeNodes")
    return texture
end

local graph

local function Graph()
    if graph then return graph end
    local data = NS.Dense.Data
    local near, depth, parent, size, kind = {}, {}, {}, {}, {}
    local marked = {}
    for from, to in Spec().milestones:gmatch("(%d+)%-?(%d*)") do
        for id = tonumber(from), tonumber(to) or tonumber(from) do marked[id] = true end
    end
    for _, link in ipairs(data.Links) do
        near[link[1]] = near[link[1]] or {}
        near[link[2]] = near[link[2]] or {}
        table.insert(near[link[1]], link[2])
        table.insert(near[link[2]], link[1])
    end
    local queue, head = {}, 1
    local function Walk()
        while queue[head] do
            local id = queue[head]
            head = head + 1
            for _, other in ipairs(near[id] or {}) do
                if not depth[other] then
                    depth[other], parent[other] = depth[id] + 1, id
                    queue[#queue + 1] = other
                end
            end
        end
    end
    for _, node in ipairs(data.Nodes) do
        if node.isStart then
            depth[node.id] = 0
            queue[#queue + 1] = node.id
        end
    end
    Walk()
    for _, node in ipairs(data.Nodes) do
        if not depth[node.id] then
            depth[node.id] = 0
            queue[#queue + 1] = node.id
            Walk()
        end
        kind[node.id] = node.infinite and 5 or node.isStart and 4 or marked[node.id] and 3 or #(near[node.id] or {}) > 2 and 2 or 1
    end
    for index = #queue, 1, -1 do
        local id = queue[index]
        size[id] = size[id] or 1
        local up = parent[id]
        if up then size[up] = (size[up] or 1) + size[id] end
    end
    graph = { parent = parent, depth = depth, size = size, kind = kind }
    return graph
end

local function Metal(node, snap)
    local id = node.id
    if snap.pending and snap.pending[id] then return VIVID end
    local state = snap.state and snap.state[id]
    if LIT[state] or (snap.rank and snap.rank[id] or 0) > 0 then return METAL[node.currency or "ash"] or 0 end
    return READY[state] and LIGHT or IRON
end

function Jewels.Far(zoom) return zoom < Spec().farZoom end

local function Dress(btn)
    local jewel = btn.jewel
    if not jewel then
        jewel = { back = Atlas(btn, "BACKGROUND"), ring = Atlas(btn, "ARTWORK"), ranks = Atlas(btn, "ARTWORK"),
            mark = Atlas(btn, "OVERLAY"), plaque = Atlas(btn, "OVERLAY") }
        for _, name in ipairs({ "back", "ring", "ranks", "mark" }) do jewel[name]:SetPoint("CENTER", btn, "CENTER", 0, 0) end
        Cell(jewel.back, 7, DISC)
        Cell(jewel.mark, 7, RING)
        Cell(jewel.plaque, 7, PLAQUE)
        jewel.mark:Hide()
        btn.jewel = jewel
    end
    if not jewel.on then
        jewel.on = true
        btn.fillKind, btn.iconPath = "jewel", nil
        btn.border:Hide()
        btn.icon:SetDrawLayer("BORDER")
        btn.icon:ClearAllPoints()
        btn.icon:SetPoint("CENTER", btn, "CENTER", 0, 0)
        btn.icon.paintKey = nil
        EbonAPI.Bricks.unpaint(btn.icon, "SetVertexColor")
        btn.rank:ClearAllPoints()
        btn.rank:SetPoint("CENTER", btn, "BOTTOM", 0, -2)
        jewel.plaque:ClearAllPoints()
        jewel.plaque:SetPoint("CENTER", btn.rank, "CENTER", 0, 0)
        jewel.back:Show()
        jewel.ring:Show()
    end
    return jewel
end

function Jewels.Undress(btn)
    local jewel = btn.jewel
    if not (jewel and jewel.on) then return end
    jewel.on = nil
    for _, name in ipairs({ "back", "ring", "ranks", "mark", "plaque" }) do jewel[name]:Hide() end
    if jewel.points then jewel.points:Hide() end
    local edge = EbonAPI.Skins.value("tree.dense.borderPx")
    btn.fillKind, btn.iconPath = nil, nil
    btn.border:Show()
    btn.icon:SetDrawLayer("ARTWORK")
    btn.icon:ClearAllPoints()
    btn.icon:SetPoint("TOPLEFT", btn, "TOPLEFT", edge, -edge)
    btn.icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -edge, edge)
    btn.icon:Show()
    btn.rank:ClearAllPoints()
    btn.rank:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", Common.get("stal.rankOffsetX"), Common.get("stal.rankOffsetY"))
end

local function Square(region, size)
    region:SetWidth(size)
    region:SetHeight(size)
end

local function Points(btn, jewel, column, size, tone)
    if not column then
        if jewel.points then jewel.points:Hide() end
        return
    end
    if not jewel.points then
        jewel.points = Atlas(btn, "BACKGROUND")
        jewel.points:SetPoint("CENTER", btn, "CENTER", 0, 0)
    end
    Cell(jewel.points, column, POINTS)
    Square(jewel.points, size)
    jewel.points:SetVertexColor(tone[1], tone[2], tone[3])
    jewel.points:Show()
end

function Jewels.Button(btn, id, node, snap, zoom)
    local spec = Spec()
    local jewel = Dress(btn)
    local kind = Graph().kind[id] or 1
    local shape = spec.shapes[kind]
    local radius = shape.radius * zoom
    local reach = node.permanent and radius * spec.keptReach or radius
    local metal = Metal(node, snap)
    local unit = radius / spec.ringCell
    Square(btn, 2 * radius)
    Square(jewel.ring, 64 * unit)
    Square(jewel.back, 2 * radius * 32 / 29)
    Square(btn.icon, 2 * (spec.ringCell - spec.ringEdge) * unit)
    Cell(jewel.ring, metal, node.permanent and KEPT or ROUND)
    Points(btn, jewel, shape.points, 64 * radius / spec.pointsCell, spec.light[metal])
    local path = NS.Dense.Data.IconOf(id)
    if path ~= btn.iconPath then
        btn.iconPath = path
        if path then
            SetPortraitToTexture(btn.icon, path)
            btn.icon:SetTexCoord(0, 1, 0, 1)
            btn.icon:Show()
        else
            btn.icon:Hide()
        end
    end
    local tone = spec.iconTone[metal] or 1
    btn.icon:SetDesaturated(metal == IRON)
    btn.icon:SetVertexColor(tone, tone, tone)
    btn.icon:SetAlpha(1)

    local rank = snap.rank and snap.rank[id] or 0
    local most = snap.max and snap.max[id] or 0
    local start = not node.infinite and RANK_START[most]
    if start then
        local at = start + min(rank, most)
        local color = spec.light[metal == VIVID and VIVID or METAL[node.currency or "ash"] or 0]
        Cell(jewel.ranks, at % 8, 4 + floor(at / 8))
        jewel.ranks:SetVertexColor(color[1], color[2], color[3])
        Square(jewel.ranks, (2 * reach + spec.rankGap * zoom) * 64 / 56)
        jewel.ranks:Show()
    else
        jewel.ranks:Hide()
    end

    local text = node.infinite and rank > 0 and tostring(rank)
        or not node.infinite and most > 1 and rank > 0 and rank < most and (rank .. "/" .. most) or nil
    if text and zoom >= EbonAPI.Skins.value("tree.dense.textMinZoom") then
        btn.rank:SetText(text)
        btn.rank:Show()
        jewel.plaque:SetWidth(((btn.rank:GetStringWidth() or 0) + 8) * 64 / 60)
        jewel.plaque:SetHeight(64 / 28 * 13)
        jewel.plaque:Show()
    else
        btn.rank:Hide()
        jewel.plaque:Hide()
    end
    jewel.radius, jewel.metal, jewel.ready = radius, metal, metal == LIGHT and snap.state and snap.state[id] == "ready"
    Square(jewel.mark, (2 * reach + spec.markGap) * 64 / 58)
    if not jewel.breath then jewel.mark:SetAlpha(1) end
end

function Jewels.Mark(btn, on, color)
    local jewel = btn.jewel
    if not (jewel and jewel.on) then return false end
    if not on and not jewel.held then return true end
    local tone = color or Spec().white
    jewel.mark:SetVertexColor(tone[1], tone[2], tone[3])
    jewel.mark:SetAlpha(1)
    jewel.breath = nil
    jewel.held = on or nil
    if on then jewel.mark:Show() else jewel.mark:Hide() end
    return true
end

function Jewels.Child(a, b) return Graph().parent[b] == a and b or a end

function Jewels.NodeTone(node, snap) return Spec().mid[Metal(node, snap)] end

function Jewels.LinkTone(a, b, snap)
    local spec, rank, pending = Spec(), snap.rank or {}, snap.pending or {}
    local ownA, ownB = (rank[a] or 0) > 0 or pending[a], (rank[b] or 0) > 0 or pending[b]
    if not (ownA and ownB) then return (ownA or ownB) and spec.near or spec.shut end
    if pending[a] or pending[b] then return spec.mid[VIVID] end
    return spec.mid[METAL[NS.Dense.Data.ById[Jewels.Child(a, b)].currency or "ash"] or 0]
end

function Jewels.Link(texture, a, b, snap, zoom)
    local spec, tree = Spec(), Graph()
    local child = Jewels.Child(a, b)
    local rank, pending = snap.rank or {}, snap.pending or {}
    local ownA, ownB = (rank[a] or 0) > 0 or pending[a], (rank[b] or 0) > 0 or pending[b]
    local color = Jewels.LinkTone(a, b, snap)
    local width = min(spec.linkMost, spec.linkLeast + log(1 + (tree.size[child] or 1)) / log(2) * spec.linkStep)
    if not (ownA and ownB) then width = width * spec.shutWidth end
    EbonAPI.Bricks.unpaint(texture, "SetVertexColor")
    texture.paintKey = nil
    texture.child, texture.lit, texture.tone = child, ownA and ownB or nil, color
    texture:SetVertexColor(color[1], color[2], color[3])
    if Jewels.Far(zoom) then return max(1, width * zoom / spec.baseZoom), nil end
    return max(spec.linkThin, width * min(1.5, zoom / spec.baseZoom)) / spec.linkCore, base .. "TreeLink", 64 / 60
end

local function Holder(self, kind, index)
    local list = self[kind]
    if not list then
        list = {}
        self[kind] = list
    end
    local at = floor((index - 1) / Spec().shelf) + 1
    local holder = list[at]
    if not holder then
        holder = CreateFrame("Frame", "STALTree" .. kind .. at, self.layers[kind])
        holder:SetAllPoints(self.content)
        holder:EnableMouse(false)
        list[at] = holder
    end
    return holder
end

function Jewels.LinkOwner(self, index)
    if not Jewels.On() then return self.content end
    return Holder(self, "linkShelves", index)
end

function Jewels.Top(self)
    local top = max(self.view:GetFrameLevel(), self.content:GetFrameLevel())
    for _, btn in ipairs(self.buttons) do top = max(top, btn:GetFrameLevel()) end
    if self.proxy then top = max(top, self.proxy:GetFrameLevel()) end
    return top, (self.buttons[1] or self.content):GetFrameStrata()
end

function Jewels.MarkGems(self)
    local spec, marks, shown = Spec(), self.marks or {}, self.gemsShown or 0
    local crowns = self.gemCrowns or {}
    self.gemCrowns = crowns
    for index = 1, shown do
        local entry = self.gemSeen[index]
        if marks[entry.id] then
            local crown = crowns[index]
            if not crown then
                crown = Atlas(Holder(self, "gems", index), "BACKGROUND")
                Cell(crown, 7, GEM)
                crowns[index] = crown
            end
            local tone = NS.Overlay.Tone(NS.Dense.Data.ById[entry.id].currency) or spec.white
            Square(crown, (entry.radius + spec.gemCrown) * 64 / 20)
            crown:SetVertexColor(tone[1], tone[2], tone[3])
            crown:SetPoint("CENTER", self.content, "TOPLEFT", entry.x, -entry.y)
            crown:Show()
        elseif crowns[index] then
            crowns[index]:Hide()
        end
    end
    for index, crown in pairs(crowns) do
        if index > shown then crown:Hide() end
    end
end

function Jewels.Gems(self, ids, place, zoom)
    local spec, snap = Spec(), self.snap or {}
    local pool = self.gemPool or {}
    local seen = self.gemSeen or {}
    self.gemPool, self.gemSeen = pool, seen
    local count = 0
    for _, id in ipairs(ids) do
        local node = NS.Dense.Data.ById[id]
        if node then
            count = count + 1
            local gem = pool[count]
            if not gem then
                gem = Atlas(Holder(self, "gems", count), "ARTWORK")
                Cell(gem, 7, GEM)
                pool[count] = gem
            end
            local metal = Metal(node, snap)
            local tone = spec.mid[metal]
            local size = max(spec.gemLeast, min(spec.shapes[Graph().kind[id] or 1].radius * zoom * spec.gemPart, spec.gemRoom * zoom))
            local x, y = place(node)
            Square(gem, size * 64 / 20)
            gem:SetVertexColor(tone[1], tone[2], tone[3])
            gem:SetPoint("CENTER", self.content, "TOPLEFT", x, -y)
            gem:Show()
            local entry = seen[count] or {}
            entry.id, entry.x, entry.y, entry.radius = id, x, y, size
            seen[count] = entry
        end
    end
    for index = count + 1, self.gemsShown or 0 do pool[index]:Hide() end
    self.gemsShown = count
    Jewels.MarkGems(self)
end

function Jewels.NoGems(self)
    if (self.gemsShown or 0) > 0 then
        for index = 1, self.gemsShown do self.gemPool[index]:Hide() end
        self.gemsShown = 0
        Jewels.MarkGems(self)
    end
    if self.proxy then self.proxy:Hide() end
end

function Jewels.Path(self, id, on)
    local tree, tone = Graph(), Spec().path
    if self.pathOn then
        for texture in pairs(self.pathOn) do
            if texture.tone then texture:SetVertexColor(texture.tone[1], texture.tone[2], texture.tone[3]) end
        end
        self.pathOn = nil
    end
    if not (on and id) then return end
    local chain = {}
    while id and tree.parent[id] do
        chain[id] = true
        id = tree.parent[id]
    end
    self.pathOn = {}
    for index = 1, self.linksShown do
        local texture = self.linkTex[index]
        if texture.child and chain[texture.child] then
            self.pathOn[texture] = true
            texture:SetVertexColor(tone[1], tone[2], tone[3])
        end
    end
end

function Jewels.Hidden()
    local tree = EbonAPI.LivingTree
    return tree and tree.covers(GetCursorPosition()) or false
end

local function Moving() return EbonAPI.Parameters.animating() end

local function Aim(self, make)
    local view = self.view
    local scale = view:GetEffectiveScale()
    local left, top = view:GetLeft(), view:GetTop()
    if not (left and top and view:IsMouseOver()) then return end
    local x, y = GetCursorPosition()
    x = x / scale - left + (view:GetHorizontalScroll() or 0)
    y = top - y / scale + (view:GetVerticalScroll() or 0)
    local best, gap = nil, Spec().gemReach
    for index = 1, self.gemsShown do
        local entry = self.gemSeen[index]
        local dx, dy = entry.x - x, entry.y - y
        local far = sqrt(dx * dx + dy * dy)
        if far < gap then best, gap = entry, far end
    end
    local proxy = self.proxy
    if not best or Jewels.Hidden() then
        if proxy then proxy:Hide() end
        return
    end
    if not proxy then
        proxy = make(self)
        self.proxy = proxy
        proxy:SetAlpha(0)
    end
    if proxy.id ~= best.id or not proxy:IsShown() then
        proxy:Hide()
        proxy.id = best.id
        proxy.currency = NS.Dense.Data.ById[best.id].currency
        proxy:ClearAllPoints()
        proxy:SetPoint("CENTER", self.content, "TOPLEFT", best.x, -best.y)
        Square(proxy, 2 * Spec().gemReach)
        proxy:Show()
    end
end

local function Breathe(self, now)
    local spec = Spec()
    for index = 1, self.nodesShown do
        local btn = self.buttons[index]
        local jewel = btn and btn.jewel
        if jewel and jewel.on and not jewel.held then
            if jewel.ready then
                local tone = spec.mid[LIGHT]
                jewel.breath = true
                jewel.mark:SetVertexColor(tone[1], tone[2], tone[3])
                jewel.mark:SetAlpha(0.28 + 0.22 * sin(now * 2.2 + (btn.id or 0)))
                jewel.mark:Show()
            elseif jewel.breath then
                jewel.breath = nil
                jewel.mark:Hide()
            end
        end
    end
end

local function Flow(self, elapsed)
    local spec, pool = Spec(), self.drops
    for _, drop in ipairs(pool) do
        if not drop.link then
            local texture = self.linksShown > 0 and self.linkTex[random(self.linksShown)]
            if texture and texture.lit and texture.ends and random() < spec.dropChance * EbonAPI.Parameters.animationDensity() then
                drop.link, drop.at, drop.ends = texture, 0, texture.ends
                local tone = spec.light[METAL[NS.Dense.Data.ById[texture.child].currency or "ash"] or 0]
                drop.texture:SetVertexColor(tone[1], tone[2], tone[3])
                drop.texture:Show()
            end
        end
        if drop.link then
            drop.at = drop.at + elapsed / spec.dropTime
            local ends = drop.ends
            if drop.at >= 1 or drop.link.ends ~= ends then
                drop.link = nil
                drop.texture:Hide()
            else
                drop.texture:SetPoint("CENTER", self.content, "TOPLEFT", ends[1] + (ends[3] - ends[1]) * drop.at, -(ends[2] + (ends[4] - ends[2]) * drop.at))
            end
        end
    end
end

local function Quiet(self)
    if self.still then return end
    self.still = true
    for _, drop in ipairs(self.drops) do
        drop.link = nil
        drop.texture:Hide()
    end
    for index = 1, self.nodesShown do
        local jewel = self.buttons[index].jewel
        if jewel and jewel.breath then
            jewel.breath = nil
            if not jewel.held then jewel.mark:Hide() end
        end
    end
end

local function Burst(self, elapsed)
    local burst = self.burst
    if not (burst and burst.age) then return end
    burst.age = burst.age + elapsed
    local part = burst.age / Spec().burstTime
    local node = NS.Dense.Data.ById[burst.id]
    if part >= 1 or not node then
        burst.age = nil
        burst.texture:Hide()
        return
    end
    for index = 1, self.nodesShown do
        local btn = self.buttons[index]
        if btn.id == burst.id and btn.jewel then
            burst.texture:ClearAllPoints()
            burst.texture:SetPoint("CENTER", btn, "CENTER", 0, 0)
            Square(burst.texture, (2 * btn.jewel.radius + 4 + part * Spec().burstGrow) * 64 / 58)
            burst.texture:SetAlpha(1 - part)
            burst.texture:Show()
            return
        end
    end
    burst.texture:Hide()
end

function Jewels.Pulse(self, id)
    local node = self and NS.Dense.Data.ById[id]
    if not (node and Jewels.On() and self.fx and Moving()) then return end
    local burst = self.burst
    if not burst then
        burst = { texture = Atlas(self.fx, "OVERLAY") }
        Cell(burst.texture, 7, RING)
        self.burst = burst
    end
    local tone = Spec().light[METAL[node.currency or "ash"] or 0]
    burst.texture:SetVertexColor(tone[1], tone[2], tone[3])
    burst.id, burst.age = id, 0
end

function Jewels.Attach(self, make)
    if self.fx then return end
    self.fx = CreateFrame("Frame", "STALTreeEffects", self.layers.effects)
    self.fx:SetAllPoints(self.content)
    self.fx:EnableMouse(false)
    self.drops = {}
    for index = 1, Spec().drops do
        local texture = Atlas(self.fx, "ARTWORK")
        Cell(texture, 7, GEM)
        Square(texture, Spec().dropSize * 64 / 40)
        texture:Hide()
        self.drops[index] = { texture = texture }
    end
    local wait = 0
    self.fx:SetScript("OnUpdate", function(_, elapsed)
        wait = wait + elapsed
        if wait < Spec().rate then return end
        wait = 0
        if not Jewels.On() then return end
        if (self.gemsShown or 0) > 0 then Aim(self, make) end
        if not Moving() then Quiet(self) end
    end)
    EbonAPI.LivingPage.kit.clock(self.fx, function(step)
        if not Jewels.On() then return end
        if not Moving() or (self.gemsShown or 0) > 0 then
            Quiet(self)
            return
        end
        step = min(step, 0.1)
        self.still = nil
        Breathe(self, GetTime())
        Flow(self, step)
        Burst(self, step)
    end, Spec().rate, "STALTreeEffectsClock")
end

function Jewels.Hub(self, piece, hub, sx, sy, radius)
    if not piece.halo then
        piece.halo = self.content:CreateTexture(nil, "BACKGROUND")
        piece.halo:SetTexture(base .. "TreeHub")
        local r, g, b = NS.HexToRGB(hub.color)
        piece.halo:SetVertexColor(r or 1, g or 1, b or 1, Spec().hubAlpha)
    end
    piece.halo:ClearAllPoints()
    piece.halo:SetPoint("CENTER", self.content, "TOPLEFT", sx, -sy)
    Square(piece.halo, 2 * radius * 256 / 248)
    piece.halo:Show()
end

function Jewels.Glide(self, px, py, ax, ay, to)
    local spacing, time = Common.get("stal.spacingScale"), 0
    local from = self.zoom
    local vw, vh = self.view:GetWidth(), self.view:GetHeight()
    self.zoomTo = to
    self.anim:SetScript("OnUpdate", function(frame, elapsed)
        time = time + elapsed
        local part = min(1, time / Spec().glide)
        local zoom = part >= 1 and to or from * exp(log(to / from) * part * (2 - part))
        local k = spacing * zoom
        self:SetView(px - (ax - vw / 2) / k, py + (ay - vh / 2) / k, zoom)
        if part >= 1 then
            frame:SetScript("OnUpdate", nil)
            self.zoomTo = nil
        end
    end)
end

function Jewels.Slide(self, x, y)
    if not Jewels.On() then return end
    local part = 1
    if not Jewels.Far(self.zoom) then
        part = min(1, (sqrt(0.9 * self:Budget(Spec().buttons) / max(1, self.calm or self.nodesShown)) - 1))
        if part < Spec().slideLeast then return end
    end
    local pan = self.pan
    if pan and math.abs(x - pan.x) <= pan.spanX and math.abs(y - pan.y) <= pan.spanY then return end
    local k = 2 * Common.get("stal.spacingScale") * self.zoom
    self.pan = { slide = true, x = x, y = y, toX = x, toY = y, spanX = part * self.view:GetWidth() / k, spanY = part * self.view:GetHeight() / k }
    self:Layout()
end

function Jewels.Settle(self)
    if not self.pan or (Jewels.On() and Jewels.Far(self.zoom)) then return end
    self.pan = nil
    self.view:SetHorizontalScroll(0)
    self.view:SetVerticalScroll(0)
    self:Layout()
end

function Jewels.Coast(self)
    local vx, vy = self.speedX or 0, self.speedY or 0
    self.speedX, self.speedY = nil, nil
    local spec = Spec()
    if not Jewels.On() or Jewels.Far(self.zoom) or GetTime() - (self.speedAt or 0) > spec.coastHold then return end
    local k = Common.get("stal.spacingScale") * self.zoom
    if (vx * vx + vy * vy) * k * k < spec.coastLeast * spec.coastLeast then return end
    local wait = 0
    self.anim:SetScript("OnUpdate", function(frame, elapsed)
        wait = wait + elapsed
        if wait < Common.get("stal.dragInterval") then return end
        local step = min(wait, 0.1)
        wait = 0
        local x, y = self:Bound(self.cx + vx * step, self.cy + vy * step)
        Jewels.Slide(self, x, y)
        self:SetView(x, y, self.zoom)
        local fade = exp(-step * spec.coastFade)
        vx, vy = vx * fade, vy * fade
        if (vx * vx + vy * vy) * k * k < spec.coastLeast * spec.coastLeast / 16 then
            frame:SetScript("OnUpdate", nil)
            Jewels.Settle(self)
        end
    end)
    return true
end
