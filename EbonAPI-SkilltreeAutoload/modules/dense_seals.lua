local NS = SkillTreeAutoLoad
local Seals = {}
NS.Dense.Seals = Seals

local L = NS.L
local EbonAPI = EbonAPI
local Common = EbonAPI.Common
local Faces = NS.Dense.Faces
local floor, ceil, min, max, abs, exp = math.floor, math.ceil, math.min, math.max, math.abs, math.exp
local ipairs, unpack = ipairs, unpack
local CreateFrame, GetCursorPosition = CreateFrame, GetCursorPosition

local host, handle, lister, chrome, catch, bead
local pool, dots, entries = {}, {}, {}
local shown, offset, target = 0, 0, 0
local opened, eligible = false, false

local function Spec() return Common.get("stal.seals") end

local KEYS = { face = 0, down = 1, glow = 2, left = 4, right = 5, list = 6 }

local function Cut(texture, name)
    local art = EbonAPI.DressTree.artPath("living")
    local column, row = KEYS[name] % 4, floor(KEYS[name] / 4)
    texture:SetTexture(art and art .. "TreeKeys")
    texture:SetTexCoord(column / 4, (column + 1) / 4, row / 2, (row + 1) / 2)
end

local function Wear(button, sign)
    Cut(button.face, button.held and "down" or "face")
    Cut(button.glow, "glow")
    Cut(button.mark, sign)
    button.sign = sign
end

function Seals.Wide() return eligible end

function Seals.Closed() return eligible and not opened end

function Seals.Spread() return opened or not NS.Data.IsCompact() end

function Seals.Close() opened = false end

function Seals.Near() return Seals.Closed() and host and host.hovered or false end

function Seals.Decide(inside, side)
    eligible = inside and side ~= "LEFT" and NS.Dense.Jewels.On() and EbonAPI.LivingTree.frame() ~= nil and host ~= nil
    NS.Dense.Want()
end

local function Curve()
    local spec = Spec()
    local grow = EbonAPI.DressTree.artGrowth()
    local width, height = host:GetWidth(), host:GetHeight()
    local mini, top = chrome.miniDocked, host:GetTop()
    local last = height * spec.floor
    if mini and mini:GetTop() and top then
        last = min(last, top - mini:GetTop() * mini:GetEffectiveScale() / host:GetEffectiveScale() - spec.size * grow)
    end
    local first = height * spec.roof
    local rows = max(2, floor((last - first) / (spec.pitch * grow)) + 1)
    return { first = first, last = last, rows = rows, pitch = (last - first) / (rows - 1), scale = width / spec.width, height = height, grow = grow }
end

local function Most(curve) return max(0, ceil(#entries / 2) - curve.rows) end

local function Grow(region, grow)
    if region.grow == grow then return end
    region.grow = grow
    region:SetScale(grow)
end

local function Place(region, curve, y, dx)
    local own = region.grow or 1
    region:SetPoint("CENTER", host, "TOPLEFT", (EbonAPI.LivingTree.axis(y / curve.height * Spec().height) * curve.scale + dx) / own, -y / own)
end

local function Arrange()
    if not (host and host:IsShown()) then return end
    local spec, curve = Spec(), Curve()
    local most = Most(curve)
    offset, target = max(0, min(most, offset)), max(0, min(most, target))
    for index = 1, shown do
        local seal = pool[index]
        local row = floor((index - 1) / 2) - offset
        local out = row < 0 and -row or row > curve.rows - 1 and row - curve.rows + 1 or 0
        local alpha = max(0, 1 - out * spec.fade)
        if alpha < 0.05 then
            seal:Hide()
        else
            Grow(seal, curve.grow)
            Place(seal, curve, curve.first + row * curve.pitch, (index % 2 == 1 and -spec.side or spec.side) * curve.grow)
            seal:SetAlpha(alpha)
            seal:Show()
        end
    end
    for index, dot in ipairs(dots) do
        if most > 0 then
            if dot.size ~= spec.dot * curve.grow then
                dot.size = spec.dot * curve.grow
                dot:SetWidth(dot.size)
                dot:SetHeight(dot.size)
            end
            Place(dot, curve, curve.first + (curve.last - curve.first) * (index - 1) / (#dots - 1), spec.rail * curve.grow)
            dot:Show()
        else
            dot:Hide()
        end
    end
    if most > 0 then
        Grow(bead, curve.grow)
        Place(bead, curve, curve.first + (curve.last - curve.first) * offset / most, spec.rail * curve.grow)
        bead:Show()
    else
        bead:Hide()
    end
    catch:EnableMouseWheel(most > 0 and true or false)
end

local function Step(_, elapsed)
    if bead.held then
        local curve = Curve()
        local _, y = GetCursorPosition()
        target = (host:GetTop() - y / host:GetEffectiveScale() - curve.first) / (curve.last - curve.first) * Most(curve)
        target = max(0, min(Most(curve), target))
    end
    offset = offset + (target - offset) * (1 - exp(-elapsed * Spec().glide))
    if abs(target - offset) < 0.01 then
        offset = target
        if not bead.held then host:SetScript("OnUpdate", nil) end
    end
    Arrange()
end

local function Go(to)
    target = max(0, min(Most(Curve()), to))
    host:SetScript("OnUpdate", Step)
end

local sealTip = {
    anchor = "ANCHOR_LEFT",
    key = function(seal)
        local item = seal.entry and seal.entry.item
        if not item then return nil end
        local nodes = item.nodes
        return (item.name or "") .. "|" .. (nodes and (nodes.owned .. "/" .. nodes.total) or "") .. "|" .. (item.text or "")
    end,
    fill = function(seal, tip)
        local item = seal.entry.item
        tip:SetText(item.name or "")
        if item.nodes then
            tip:AddLine(item.nodes.owned .. " / " .. item.nodes.total, 1, 1, 1)
        end
        if item.text and item.text ~= "" then tip:AddLine(item.text, 1, 1, 1, item.locked) end
    end,
}

local function NewSeal()
    local spec, views = Spec(), EbonAPI.SavesViews
    local path = EbonAPI.DressTree.artPath("living") .. "TreeNodes"
    local seal = CreateFrame("Button", nil, host)
    seal:SetWidth(spec.size)
    seal:SetHeight(spec.size)
    seal:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    seal.ring = views.newRing(seal, spec.ring)
    seal.ring:SetPoint("CENTER", seal, "CENTER", 0, 0)
    seal.face = Faces.New(seal)
    seal.bolt = views.iconTexture(seal.face, "bolt", EbonAPI.Skins.value("widgets.saves.later"))
    seal.bolt:SetWidth(spec.mark)
    seal.bolt:SetHeight(spec.mark)
    seal.bolt:SetPoint("CENTER", seal, "BOTTOMRIGHT", -2, 3)
    seal.check = views.iconTexture(seal.face, "check", "success")
    seal.check:SetWidth(spec.mark)
    seal.check:SetHeight(spec.mark)
    seal.check:SetPoint("CENTER", seal, "TOPRIGHT", -2, -3)
    seal.chosen = seal.ring:CreateTexture(nil, "ARTWORK")
    seal.chosen:SetTexture(path)
    seal.chosen:SetTexCoord(7 / 8, 1, 1 / 8, 2 / 8)
    seal.chosen:SetPoint("CENTER", seal, "CENTER", 0, 0)
    seal.chosen:SetWidth(spec.size * 64 / 50)
    seal.chosen:SetHeight(spec.size * 64 / 50)
    seal:SetScript("OnEnter", function(self)
        host.hovered = true
        Faces.Hover(self.face, true)
        self.entry.box:Hover(self.entry.item.id, self)
    end)
    seal:SetScript("OnLeave", function(self)
        host.hovered = nil
        Faces.Hover(self.face, nil)
        self.entry.box:Unhover()
    end)
    EbonAPI.Tip.bind(seal, sealTip)
    seal:SetScript("OnClick", function(self, button)
        local box, item = self.entry.box, self.entry.item
        if button == "RightButton" then
            if not item.readonly then box:OpenMenu(item.id, self) end
            return
        end
        box:Use(item.id)
    end)
    return seal
end

local function Tone(texture, color, alpha)
    EbonAPI.Palette.unpaint(texture, "SetVertexColor")
    EbonAPI.Palette.unalpha(texture)
    texture:SetVertexColor(color[1], color[2], color[3], alpha or 1)
    texture:SetAlpha(alpha or 1)
end

local function Mark(seal)
    EbonAPI.Lib.setShown(seal.chosen, seal.entry.box:OpenId() == seal.entry.item.id)
end

function Seals.Choose()
    for index = 1, shown do Mark(pool[index]) end
end

local function Fill(seal, entry)
    local item, tones = entry.item, Spec().tones
    seal.entry = entry
    seal.ring:Set(item)
    Tone(seal.ring.track, tones.track, 0.9)
    Tone(seal.ring.owned, tones.owned)
    Tone(seal.ring.now, tones.now)
    Tone(seal.bolt, tones.bolt)
    Tone(seal.check, tones.owned)
    Tone(seal.chosen, tones.text)
    Faces.Fill(seal.face, item)
    local show = EbonAPI.Lib.setShown
    show(seal.bolt, item.progressive and true or false)
    show(seal.check, item.state == "active")
    Mark(seal)
end

function Seals.Feed(lists)
    if not host then return end
    local count = 0
    for _, list in ipairs(lists) do
        for _, group in ipairs(list.groups) do
            for _, item in ipairs(group.items) do
                count = count + 1
                local entry = entries[count] or {}
                entry.item, entry.box = item, list.box
                entries[count] = entry
            end
        end
    end
    for index = #entries, count + 1, -1 do entries[index] = nil end
    if eligible then Seals.Paint() end
    NS.Dense.Want()
end

function Seals.Paint()
    for index, entry in ipairs(entries) do
        local seal = pool[index]
        if not seal then
            seal = NewSeal()
            pool[index] = seal
            EbonAPI.Kit.relevel(seal, host:GetFrameLevel() + 2)
        end
        Fill(seal, entry)
    end
    for index = #entries + 1, #pool do pool[index]:Hide() end
    shown = #entries
    Arrange()
end

function Seals.Steady()
    local level = EbonAPI.LivingTree.raised()
    return not (host and host:IsShown() and level) or host:GetFrameLevel() == level + 5
        and (not pool[1] or pool[1]:GetFrameLevel() == level + 7)
end

function Seals.Layout(strata)
    if not host then return end
    local level = EbonAPI.LivingTree.raised()
    local frame = EbonAPI.LivingTree.frame()
    for _, texture in ipairs(chrome.plate) do EbonAPI.Lib.setShown(texture, eligible and opened) end
    if not (eligible and level and frame) then
        host:Hide()
        handle:Hide()
        lister:Hide()
        return
    end
    for _, frame in ipairs({ host, handle, lister }) do
        if strata and frame:GetFrameStrata() ~= strata then frame:SetFrameStrata(strata) end
    end
    EbonAPI.Kit.relevel(chrome.slot, level + 4)
    EbonAPI.Kit.relevel(handle, level + 30)
    EbonAPI.Kit.relevel(lister, level + 30)
    host:ClearAllPoints()
    host:SetAllPoints(frame)
    host:SetFrameLevel(level + 5)
    catch:SetFrameLevel(level + 5)
    for _, seal in ipairs(pool) do EbonAPI.Kit.relevel(seal, level + 7) end
    bead:SetFrameLevel(level + 10)
    Wear(handle, Seals.Spread() and "left" or "right")
    Wear(lister, "list")
    handle:ClearAllPoints()
    if opened then
        handle:SetPoint("TOPRIGHT", chrome.slot, "TOPLEFT", -2, -4)
    else
        handle:SetPoint("TOPRIGHT", chrome.slot, "TOPRIGHT", -10, -6)
    end
    handle:Show()
    lister:Show()
    if opened then
        host:Hide()
        return
    end
    host:Show()
    local spec, curve = Spec(), Curve()
    catch:ClearAllPoints()
    catch:SetPoint("TOPLEFT", host, "TOPLEFT", spec.left * curve.scale, -(curve.first - spec.size * curve.grow))
    catch:SetPoint("BOTTOMRIGHT", host, "TOPLEFT", spec.right * curve.scale, -(curve.last + spec.size * curve.grow))
    Seals.Paint()
end

function Seals.Toggle(on)
    if not eligible or opened == on then return end
    opened = on
    GameTooltip:Hide()
    NS.UI.Relayout()
end

local modeTip = {
    anchor = "ANCHOR_LEFT",
    key = function() return Seals.Spread() and L.MENU_COMPACT or L.MODE_EXPANDED end,
    fill = function(_, tip) tip:SetText(Seals.Spread() and L.MENU_COMPACT or L.MODE_EXPANDED) end,
}

local listTip = {
    anchor = "ANCHOR_LEFT",
    key = function() return L.TAB_SAVES .. " · " .. L.TAB_PRESETS end,
    fill = function(_, tip) tip:SetText(L.TAB_SAVES .. " · " .. L.TAB_PRESETS) end,
}

local function Press(button, held)
    button.held = held
    button.mark:SetPoint("CENTER", button, "CENTER", held and 1 or 0, held and -1 or 0)
    Wear(button, button.sign)
end

local function NewHandle(root, sign, tip, onClick)
    local side = Spec().handle
    local button = CreateFrame("Button", nil, root)
    button:SetWidth(side)
    button:SetHeight(side)
    button.face, button.glow = button:CreateTexture(nil, "ARTWORK"), button:CreateTexture(nil, "HIGHLIGHT")
    button.mark = button:CreateTexture(nil, "OVERLAY")
    button.face:SetAllPoints(button)
    button.glow:SetAllPoints(button)
    button.glow:SetBlendMode("ADD")
    button.mark:SetWidth(side)
    button.mark:SetHeight(side)
    button.sign = sign
    Press(button, false)
    button:SetScript("OnMouseDown", function(self) Press(self, true) end)
    button:SetScript("OnMouseUp", function(self) Press(self, false) end)
    button:SetScript("OnHide", function(self) Press(self, false) end)
    button:SetScript("OnClick", onClick)
    EbonAPI.Tip.bind(button, tip)
    button:Hide()
    return button
end

function Seals.Create(root, owner)
    local spec = Spec()
    chrome = owner
    host = CreateFrame("Frame", "STALTreeSeals", root)
    host:Hide()
    host:EnableMouse(false)
    host:SetScript("OnSizeChanged", function() if host:IsShown() then Seals.Layout() end end)
    host:SetScript("OnHide", function()
        host.hovered, bead.held = nil, nil
        Faces.Still()
        host:SetScript("OnUpdate", nil)
        offset = target
    end)
    catch = CreateFrame("Frame", "STALTreeSealsWheel", host)
    catch:EnableMouse(false)
    catch:SetScript("OnMouseWheel", function(_, delta) Go(floor(target + 0.5) - delta) end)
    for index = 1, spec.dots do
        local dot = host:CreateTexture(nil, "ARTWORK")
        dot:SetTexture(EbonAPI.Bricks.media("solid"))
        dot:SetWidth(spec.dot)
        dot:SetHeight(spec.dot)
        dot:SetVertexColor(unpack(spec.dotTone))
        dot:Hide()
        dots[index] = dot
    end
    bead = CreateFrame("Button", "STALTreeSealsBead", host)
    bead:SetWidth(spec.bead * 2)
    bead:SetHeight(spec.bead * 2)
    bead.gem = bead:CreateTexture(nil, "OVERLAY")
    bead.gem:SetTexture(EbonAPI.DressTree.artPath("living") and EbonAPI.DressTree.artPath("living") .. "TreeNodes")
    bead.gem:SetTexCoord(7 / 8, 1, 0, 1 / 8)
    bead.gem:SetPoint("CENTER", bead, "CENTER", 0, 0)
    bead.gem:SetWidth(spec.bead * 64 / 40)
    bead.gem:SetHeight(spec.bead * 64 / 40)
    bead.gem:SetVertexColor(unpack(spec.beadTone))
    bead:SetScript("OnMouseDown", function(self)
        self.held = true
        host:SetScript("OnUpdate", Step)
    end)
    bead:SetScript("OnMouseUp", function(self) self.held = nil end)
    local red, green, blue, alpha = unpack(spec.plate)
    local plate, shade = chrome.slot:CreateTexture(nil, "BACKGROUND"), chrome.slot:CreateTexture(nil, "BACKGROUND")
    chrome.plate = { plate, shade }
    for _, texture in ipairs(chrome.plate) do
        texture:SetTexture(EbonAPI.Bricks.media("solid"))
        texture:Hide()
    end
    plate:SetAllPoints(chrome.slot)
    plate:SetVertexColor(red, green, blue, alpha)
    shade:SetPoint("TOPRIGHT", chrome.slot, "TOPLEFT", 0, 0)
    shade:SetPoint("BOTTOMRIGHT", chrome.slot, "BOTTOMLEFT", 0, 0)
    shade:SetWidth(spec.shade)
    shade:SetGradientAlpha("HORIZONTAL", red, green, blue, 0, red, green, blue, alpha)
    EbonAPI.LivingTree.ready = function()
        host.late = host.late or CreateFrame("Frame", nil, root)
        host.late:SetScript("OnUpdate", function(frame)
            frame:SetScript("OnUpdate", nil)
            NS.UI.Relayout()
        end)
    end
    handle = NewHandle(root, "right", modeTip, function()
        GameTooltip:Hide()
        NS.UI.SetCompact(Seals.Spread())
        NS.api:RefreshOptions()
    end)
    lister = NewHandle(root, "list", listTip, function() Seals.Toggle(not opened) end)
    lister:SetPoint("TOPRIGHT", handle, "BOTTOMRIGHT", 0, -spec.handleGap)
end
