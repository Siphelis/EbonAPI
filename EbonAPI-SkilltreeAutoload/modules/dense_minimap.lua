local NS = SkillTreeAutoLoad

NS.Dense = NS.Dense or {}
local Minimap = {}
NS.Dense.Minimap = Minimap

local function Dense(name) return EbonAPI.Skins.value("tree.dense." .. name) end
local SOLID_KEY = "media.solid"

local CHUNK = 400
local LEVEL_LINKS, LEVEL_NODES = "BACKGROUND", "ARTWORK"
local STATE_TOKEN = NS.Dense.STATE_TOKEN
local function StateKey(state) return Dense(STATE_TOKEN[state] or "stateUnknown") end
local LEVEL_HUBS = "OVERLAY"

local function BoundsOf(b)
    if type(b) ~= "table" then return nil end
    local x0, y0 = b.minX or b.x0, b.minY or b.y0
    local x1, y1 = b.maxX or b.x1, b.maxY or b.y1
    if x0 and y0 and x1 and y1 then return { x0 = x0, y0 = y0, x1 = x1, y1 = y1 } end
end

local function SolidTexture()
    return EbonAPI.Skins.value(SOLID_KEY)
end

local function NewTexture(frame, layer, token, solid)
    local tex = frame:CreateTexture(nil, layer)
    tex:SetTexture(solid)
    EbonAPI.Palette.paint(tex, "SetVertexColor", token)
    return tex
end

local function Project(mini, x, y)
    return mini.originX + (x - mini.x0) * mini.scale, mini.originY + (mini.y1 - y) * mini.scale
end

local function Unproject(mini, px, py)
    return mini.x0 + (px - mini.originX) / mini.scale, mini.y1 - (py - mini.originY) / mini.scale
end

local function BuildIndex(mini)
    local data = NS.Dense.Data
    local bounds = BoundsOf(data and data.Bounds)
    if not bounds then return false end

    local width, height = bounds.x1 - bounds.x0, bounds.y1 - bounds.y0
    if width <= 0 or height <= 0 then return false end

    mini.x0, mini.y1 = bounds.x0, bounds.y1
    mini.scale = math.min(mini.width / width, mini.height / height)
    mini.originX = (mini.width - width * mini.scale) / 2
    mini.originY = (mini.height - height * mini.scale) / 2
    return true
end

local function HubTint(tex, hub)
    if hub.token then
        pcall(EbonAPI.Palette.paint, tex, "SetVertexColor", hub.token)
    elseif type(hub.color) == "number" then
        tex:SetVertexColor(EbonAPI.Palette.unpackColor(hub.color))
    elseif type(hub.color) == "table" then
        tex:SetVertexColor(hub.color[1] or hub.color.r or 1, hub.color[2] or hub.color.g or 1, hub.color[3] or hub.color.b or 1)
    end
end

local function BuildHubs(mini)
    local solid = mini.solid
    local hubs = NS.Dense.Data.Hubs or {}
    mini.hubTex = {}
    for i = 1, #hubs do
        local px, py = Project(mini, hubs[i].x, hubs[i].y)
        local tex = NewTexture(mini.canvas, LEVEL_HUBS, Dense("hubKey"), solid)
        HubTint(tex, hubs[i])
        tex:SetSize(Dense("hubPx"), Dense("hubPx"))
        tex:SetPoint("CENTER", mini.canvas, "TOPLEFT", px, -py)
        mini.hubTex[i] = tex
    end
end

local function CurrencyPaint(texture, currency)
    local colors = NS.PresetsData and NS.PresetsData.currencyColor or {}
    local hex = colors[currency or "ash"]
    local r, g, b = tostring(hex or ""):match("^(%x%x)(%x%x)(%x%x)$")
    if not r then return false end
    texture:SetVertexColor(tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255)
    return true
end

local function Tint(texture, color, alpha)
    EbonAPI.Palette.unpaint(texture, "SetVertexColor")
    EbonAPI.Palette.unalpha(texture)
    texture:SetVertexColor(color[1], color[2], color[3], alpha or 1)
    texture:SetAlpha(alpha or 1)
end

local function Frame(mini, jewels)
    if mini.jewels == jewels then return end
    mini.jewels = jewels
    local box, value, spec = mini.element, EbonAPI.Skins.value, EbonAPI.Common.get("stal.jewels")
    local parts = { box.view, unpack(box.edges or {}) }
    for _, part in ipairs(parts) do
        if jewels then
            Tint(part, spec.path, part == box.view and spec.miniView or spec.miniEdge)
        else
            Tint(part, spec.white)
            EbonAPI.Palette.paint(part, "SetVertexColor", value("widgets.miniview." .. (part == box.view and "view" or "viewBorder")))
            if part == box.view then EbonAPI.Palette.alpha(part, value("widgets.miniview.viewAlpha") or 1) end
        end
    end
    for index, hub in ipairs(NS.Dense.Data.Hubs or {}) do
        local tex = mini.hubTex[index]
        local r, g, b = NS.HexToRGB(hub.color)
        if jewels and r then
            Tint(tex, { r * spec.miniHub, g * spec.miniHub, b * spec.miniHub })
        else
            HubTint(tex, hub)
        end
    end
end

local function Paint(mini)
    local snap = mini.snapshot
    if not (mini.nodeTex and snap and snap.state) then return end
    local state, data = snap.state, NS.Dense.Data
    local nodes, nodeTex, nodeLook = data.Nodes, mini.nodeTex, mini.nodeLook
    local jewels = NS.Dense.Jewels.On()
    Frame(mini, jewels)
    for i = 1, mini.nodesDone do
        local node, texture = nodes[i], nodeTex[i]
        local st = state[node.id] or "unknown"
        local tone = jewels and NS.Dense.Jewels.NodeTone(data.ById[node.id], snap)
        if tone then
            if tone ~= nodeLook[i] then
                nodeLook[i] = tone
                Tint(texture, tone)
            end
        elseif st ~= nodeLook[i] then
            nodeLook[i] = st
            if not CurrencyPaint(texture, node.currency) then
                EbonAPI.Palette.paint(texture, "SetVertexColor", StateKey(st))
            end
            texture:SetAlpha((st == "active" or st == "ready") and 1 or Dense("minimapIdleAlpha") or 1)
        end
    end
    local links, dots, linkEnd, linkLook = data.Links, mini.dots, mini.linkEnd, mini.linkLook
    local first = 1
    for i = 1, mini.linksDone do
        local a, b, last = links[i][1], links[i][2], linkEnd[i]
        if jewels then
            local tone = NS.Dense.Jewels.LinkTone(a, b, snap)
            if tone ~= linkLook[i] then
                linkLook[i] = tone
                for j = first, last do Tint(dots[j], tone) end
            end
        else
            local lit = state[a] == "active" and state[b] == "active"
            if lit ~= linkLook[i] then
                linkLook[i] = lit
                local key = lit and Dense("linkLitKey") or Dense("linkKey")
                for j = first, last do EbonAPI.Palette.paint(dots[j], "SetVertexColor", key) end
            end
        end
        first = last + 1
    end
end

local function Dot(mini, x, y, w, h)
    local t = mini.canvas:CreateTexture(nil, LEVEL_LINKS)
    t:SetTexture(mini.solid)
    EbonAPI.Palette.paint(t, "SetVertexColor", Dense("linkKey"))
    t:SetSize(math.max(w, Dense("dotSize")), math.max(h, Dense("dotSize")))
    t:SetPoint("CENTER", mini.canvas, "TOPLEFT", x, -y)
    mini.dots[#mini.dots + 1] = t
end

local function DrawLink(mini, link)
    local a, b = NS.Dense.Data.ById[link[1]], NS.Dense.Data.ById[link[2]]
    local ax, ay = Project(mini, a.x, a.y)
    local bx, by = Project(mini, b.x, b.y)
    local dx, dy = bx - ax, by - ay
    local adx, ady = math.abs(dx), math.abs(dy)
    if adx < Dense("dotMin") or ady < Dense("dotMin") then
        Dot(mini, (ax + bx) / 2, (ay + by) / 2, adx, ady)
    else
        local n = math.min(Dense("maxDots"), math.ceil(math.max(adx, ady) / Dense("dotStep")))
        for k = 0, n - 1 do
            local f = (k + EbonAPI.Common.get("stal.minimapMiddle")) / n
            Dot(mini, ax + dx * f, ay + dy * f, Dense("dotSize"), Dense("dotSize"))
        end
    end
end

local function Step(mini)
    local data = NS.Dense.Data
    local list, links = data.Nodes or {}, data.Links or {}
    local budget = CHUNK
    while budget > 0 and mini.nodesDone < #list do
        local node = list[mini.nodesDone + 1]
        mini.nodesDone = mini.nodesDone + 1
        budget = budget - 1
        local tex = mini.canvas:CreateTexture(nil, LEVEL_NODES)
        tex:SetTexture(mini.solid)
        local px, py = Project(mini, node.x or 0, node.y or 0)
        tex:SetSize(Dense("nodePx"), Dense("nodePx"))
        tex:SetPoint("CENTER", mini.canvas, "TOPLEFT", px, -py)
        mini.nodeTex[mini.nodesDone] = tex
        EbonAPI.Palette.paint(tex, "SetVertexColor", StateKey("unknown"))
        mini.nodeLook[mini.nodesDone] = "unknown"
    end
    while budget > 0 and mini.linksDone < #links do
        mini.linksDone = mini.linksDone + 1
        budget = budget - 1
        DrawLink(mini, links[mini.linksDone])
        mini.linkEnd[mini.linksDone] = #mini.dots
    end
    Paint(mini)
    if mini.nodesDone >= #list and mini.linksDone >= #links then
        mini.driver:SetScript("OnUpdate", nil)
        mini.driver:Hide()
    end
end

local function BuildArbre(mini)
    mini.nodeTex, mini.nodeLook, mini.dots, mini.linkEnd, mini.linkLook = {}, {}, {}, {}, {}
    mini.nodesDone, mini.linksDone = 0, 0
    mini.driver = mini.driver or CreateFrame("Frame")
    mini.driver:Show()
    mini.driver:SetScript("OnUpdate", function() Step(mini) end)
end

local function EnsureBuilt(mini)
    if mini.built then return true end
    if not mini.canvas then return false end
    mini.width, mini.height = mini.element:GetWidth(), mini.element:GetHeight()
    if not (mini.width and mini.height and mini.width > 0 and mini.height > 0) then return false end
    if not BuildIndex(mini) then return false end
    BuildHubs(mini)
    BuildArbre(mini)
    mini.built = true
    return true
end

function Minimap.Create(parent)
    local mini = { recalcs = 0, solid = SolidTexture() }
    mini.tick = function() end
    mini.Refresh = Minimap.Refresh
    mini.SetViewRect = Minimap.SetViewRect
    mini.OnPan = Minimap.OnPan
    mini.Stats = Minimap.Stats
    mini.PixelToMap = Minimap.PixelToMap

    mini.element = NS.api:Create("miniview", parent, {
        draw = function(canvas, element)
            mini.canvas, mini.element = canvas, element
            EnsureBuilt(mini)
        end,
        onPan = function(xn, yn)
            if not (mini.built and mini.panFn) then return end
            local x, y = mini:PixelToMap(xn * mini.width, yn * mini.height)
            pcall(mini.panFn, x, y)
        end,
    })
    mini.canvas = mini.element:Canvas()
    EnsureBuilt(mini)
    return mini
end

function Minimap.PixelToMap(mini, px, py)
    if not mini.built then return nil end
    return Unproject(mini, px, py)
end

function Minimap.OnPan(mini, fn)
    mini.panFn = fn
end

function Minimap.Refresh(mini, snapshot)
    mini.snapshot = snapshot
    if EnsureBuilt(mini) then Paint(mini) end
end

function Minimap.SetViewRect(mini, cx, cy, w, h)
    if not mini.built then return end
    local l, t = Project(mini, cx - w / 2, cy + h / 2)
    local r, b = Project(mini, cx + w / 2, cy - h / 2)
    mini.element:SetViewport(l / mini.width, t / mini.height, (r - l) / mini.width, (b - t) / mini.height)
end

function Minimap.Stats(mini)
    return { cells = mini.nodesDone or 0, links = mini.linksDone or 0, hubs = mini.hubTex and #mini.hubTex or 0, recalcs = mini.recalcs }
end
