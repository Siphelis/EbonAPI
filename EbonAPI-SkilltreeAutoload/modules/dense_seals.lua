local NS = SkillTreeAutoLoad
local Seals = {}
NS.Dense.Seals = Seals

local EbonAPI = EbonAPI
local Common = EbonAPI.Common
local floor, ceil, min, max, abs, exp = math.floor, math.ceil, math.min, math.max, math.abs, math.exp
local ipairs, unpack, table = ipairs, unpack, table
local CreateFrame, GetCursorPosition = CreateFrame, GetCursorPosition

local host, handle, chrome, catch, bead
local pool, dots, entries = {}, {}, {}
local shown, offset, target = 0, 0, 0
local opened, eligible = false, false

local function Spec() return Common.get("stal.seals") end

function Seals.Wide() return eligible end

function Seals.Closed() return eligible and not opened end

function Seals.Near() return Seals.Closed() and host and host.hovered or false end

function Seals.Decide(inside, side)
    eligible = inside and side ~= "LEFT" and NS.Dense.Jewels.On() and EbonAPI.LivingTree.frame() ~= nil and host ~= nil
    NS.Dense.Want()
end

local function Axis(y, height)
    local spec = Spec()
    local path, at = spec.axis, y / height * spec.height
    at = max(path[1][2], min(path[#path][2], at))
    for index = 2, #path do
        local from, to = path[index - 1], path[index]
        if at <= to[2] then return from[1] + (to[1] - from[1]) * (at - from[2]) / (to[2] - from[2]) end
    end
    return path[#path][1]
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
    region:SetPoint("CENTER", host, "TOPLEFT", (Axis(y, curve.height) * curve.scale + dx) / own, -y / own)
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

local function Letters(name)
    local first, parts = nil, {}
    for word in name:gmatch("%S+") do
        local letter = word:match("^[%z\1-\127\194-\244][\128-\191]*")
        if letter and #parts < 2 then parts[#parts + 1] = letter end
        first = first or word
    end
    if #parts > 1 then return table.concat(parts) end
    local text = ""
    for letter in (first or ""):gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        text = text .. letter
        if select(2, text:gsub("[%z\1-\127\194-\244]", "")) == 2 then break end
    end
    return text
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
        if item.text and item.text ~= "" then tip:AddLine(item.text, 1, 1, 1) end
    end,
}

local function NewSeal()
    local spec, views = Spec(), EbonAPI.SavesViews
    local path = EbonAPI.DressTree.artPath("living") .. "TreeNodes"
    local seal = CreateFrame("Button", nil, host)
    seal:SetWidth(spec.size)
    seal:SetHeight(spec.size)
    seal:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    seal.disc = seal:CreateTexture(nil, "BACKGROUND")
    seal.disc:SetTexture(path)
    seal.disc:SetTexCoord(7 / 8, 1, 2 / 8, 3 / 8)
    seal.disc:SetPoint("CENTER", seal, "CENTER", 0, 0)
    seal.disc:SetWidth((spec.ring - 2) * 64 / 58)
    seal.disc:SetHeight((spec.ring - 2) * 64 / 58)
    seal.icon = seal:CreateTexture(nil, "BORDER")
    seal.icon:SetPoint("CENTER", seal, "CENTER", 0, 0)
    seal.icon:SetWidth(spec.icon)
    seal.icon:SetHeight(spec.icon)
    seal.ring = views.newRing(seal, spec.ring)
    seal.ring:SetPoint("CENTER", seal, "CENTER", 0, 0)
    seal.text = seal:CreateFontString(nil, "OVERLAY")
    EbonAPI.Bricks.font(seal.text, "small")
    seal.text:SetPoint("CENTER", seal, "CENTER", 0, 0)
    seal.bolt = views.iconTexture(seal, "bolt", EbonAPI.Skins.value("widgets.saves.later"))
    seal.bolt:SetWidth(spec.mark)
    seal.bolt:SetHeight(spec.mark)
    seal.bolt:SetPoint("CENTER", seal, "BOTTOMRIGHT", -2, 3)
    seal.check = views.iconTexture(seal, "check", "success")
    seal.check:SetWidth(spec.mark)
    seal.check:SetHeight(spec.mark)
    seal.check:SetPoint("CENTER", seal, "TOPRIGHT", -2, -3)
    seal.chosen = seal:CreateTexture(nil, "OVERLAY")
    seal.chosen:SetTexture(path)
    seal.chosen:SetTexCoord(7 / 8, 1, 1 / 8, 2 / 8)
    seal.chosen:SetPoint("CENTER", seal, "CENTER", 0, 0)
    seal.chosen:SetWidth(spec.size * 64 / 50)
    seal.chosen:SetHeight(spec.size * 64 / 50)
    seal:SetScript("OnEnter", function(self)
        host.hovered = true
        self.entry.box:Hover(self.entry.item.id, self)
    end)
    seal:SetScript("OnLeave", function(self)
        host.hovered = nil
        self.entry.box:Unhover()
    end)
    EbonAPI.Tip.bind(seal, sealTip)
    seal:SetScript("OnClick", function(self, button)
        local box, item = self.entry.box, self.entry.item
        if button == "RightButton" then
            if not item.readonly then box:OpenMenu(item.id, self) end
            return
        end
        Seals.Toggle(true)
        NS.UI.OpenSave(box, item.id)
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
    local item = entry.item
    local token = tostring(item.id):match("^preset:classe_(%u+)$")
    local coords = token and _G.CLASS_BUTTONS and _G.CLASS_BUTTONS[token]
    seal.entry = entry
    local tones = Spec().tones
    seal.ring:Set(item)
    Tone(seal.ring.track, tones.track, 0.9)
    Tone(seal.ring.owned, item.state == "active" and tones.now or tones.owned)
    Tone(seal.ring.now, tones.now)
    Tone(seal.bolt, tones.owned)
    Tone(seal.check, tones.now)
    Tone(seal.chosen, tones.text)
    if coords then
        seal.icon:SetTexture(EbonAPI.Skins.value("tree.dense.hubIcon"))
        seal.icon:SetTexCoord(unpack(coords))
        seal.icon:SetVertexColor(tones.icon, tones.icon, tones.icon)
        seal.icon:Show()
        seal.text:SetText("")
    else
        local red, green, blue = EbonAPI.SavesViews.hexColor(item.dot)
        seal.icon:Hide()
        seal.text:SetText(Letters(item.name or ""))
        local ink, share = tones.text, red and tones.share or 0
        red, green, blue = red or 0, green or 0, blue or 0
        seal.text:SetTextColor(ink[1] + (red - ink[1]) * share, ink[2] + (green - ink[2]) * share, ink[3] + (blue - ink[3]) * share)
    end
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
            seal:SetFrameLevel(host:GetFrameLevel() + 2)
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
    EbonAPI.Lib.setShown(chrome.plate, eligible and opened)
    if not (eligible and level and frame) then
        host:Hide()
        handle:Hide()
        return
    end
    for _, frame in ipairs({ host, handle }) do
        if strata and frame:GetFrameStrata() ~= strata then frame:SetFrameStrata(strata) end
    end
    EbonAPI.Kit.relevel(chrome.slot, level + 4)
    EbonAPI.Kit.relevel(handle, level + 30)
    host:ClearAllPoints()
    host:SetAllPoints(frame)
    host:SetFrameLevel(level + 5)
    catch:SetFrameLevel(level + 5)
    for _, seal in ipairs(pool) do seal:SetFrameLevel(level + 7) end
    bead:SetFrameLevel(level + 8)
    EbonAPI.Bricks.glyph(handle.mark, opened and "right" or "left")
    handle:ClearAllPoints()
    if opened then
        handle:SetPoint("TOPRIGHT", chrome.slot, "TOPLEFT", -2, -4)
    else
        handle:SetPoint("TOPRIGHT", chrome.slot, "TOPRIGHT", -12, -6)
    end
    handle:Show()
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

function Seals.Create(root, owner)
    local spec = Spec()
    chrome = owner
    host = CreateFrame("Frame", "STALTreeSeals", root)
    host:Hide()
    host:EnableMouse(false)
    host:SetScript("OnSizeChanged", function() if host:IsShown() then Seals.Layout() end end)
    host:SetScript("OnHide", function()
        host.hovered, bead.held = nil, nil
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
    chrome.plate = chrome.slot:CreateTexture(nil, "BACKGROUND")
    chrome.plate:SetTexture(EbonAPI.Bricks.media("solid"))
    chrome.plate:SetAllPoints(chrome.slot)
    chrome.plate:SetVertexColor(unpack(spec.plate))
    chrome.plate:Hide()
    EbonAPI.LivingTree.ready = function()
        host.late = host.late or CreateFrame("Frame", nil, root)
        host.late:SetScript("OnUpdate", function(frame)
            frame:SetScript("OnUpdate", nil)
            NS.UI.Relayout()
        end)
    end
    handle = NS.api:Create("button", root, { text = "", width = spec.handle, onClick = function() Seals.Toggle(not opened) end })
    handle.mark = handle:CreateTexture(nil, "OVERLAY")
    handle.mark:SetPoint("CENTER", handle, "CENTER", 0, 0)
    handle.mark:SetWidth(spec.arrow)
    handle.mark:SetHeight(spec.arrow)
    EbonAPI.Bricks.paint(handle.mark, "SetVertexColor", "heading")
    handle:Hide()
end
