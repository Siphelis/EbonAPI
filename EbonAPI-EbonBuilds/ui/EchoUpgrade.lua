local _, ns = ...

local EchoUpgrade = {}
ns.EchoUpgrade = EchoUpgrade

local L = ns.L
local EbonAPI = EbonAPI
local BuildMark, Tip = EbonAPI.BuildMark, EbonAPI.Tip
local GetSpellInfo, IsModifierKeyDown = GetSpellInfo, IsModifierKeyDown
local format, max = string.format, math.max

local NAME = "EbonBuildsEchoUpgrade"
local HOLD, FLASH = 0.9, 0.4
local RING, RING_SHARE = 40, 1.18
local SIGN, SIGN_GAP, REACH, DROP = 15, 17, 5, 17
local BLACK, NIGHT = { 0, 0, 0 }, { 0.043, 0.039, 0.078 }
local GREEN = { tint = { 0.2, 1, 0.2 }, rim = { 0.18, 0.68, 0.11 } }
local RED = { tint = { 1, 0.25, 0.2 }, rim = { 0.76, 0.16, 0.11 } }

local spells = setmetatable({}, { __mode = "k" })
local shade, ring, duo
local owner, spellId, phase, since, took

local function offer(id)
    local Hunt = ns.Hunt
    if not id or Hunt.State().active or ns.Reset.Running() or not Hunt.ChargesKnown() then return nil end
    local target, cost = EbonAPI.EchoCatalog.Upgrade(id, ns.Class())
    if not target or Hunt.OwnedStacks(id) == 0 or Hunt.IsPermanent(target) then return nil end
    local stacks, maxStack = Hunt.OwnedStacks(target)
    if maxStack and maxStack > 0 and stacks >= maxStack then return nil end
    return target, cost, max(0, cost - Hunt.Reserve())
end

local function write(text, target, cost, short)
    local Widgets = ns.Widgets
    return format(text, Widgets.Rarity(EbonAPI.EchoCatalog.Entry(target).quality), Widgets.OrbText(cost), Widgets.OrbText(short))
end

function EchoUpgrade.Line(id)
    local target, cost, short = offer(id)
    return target and write(short > 0 and L.ECHO_UP_SHORT or L.ECHO_UP_HOLD, target, cost, short) or nil
end

function EchoUpgrade.Took(button)
    return took == button
end

local QUESTION = {
    anchor = "ANCHOR_RIGHT",
    fill = function(_, tip)
        local target, cost, short = offer(spellId)
        if not target then return false end
        local Rail, lines = ns.Rail, EbonAPI.Kit.lines(tip)
        tip:SetText(Rail.EchoTitle(spellId, GetSpellInfo(spellId), Rail.EchoQuality(spellId)))
        ns.HuntWindow.EchoTip(lines, spellId)
        lines:Add(" ")
        lines:Add(write(L.ECHO_UP_ASK, target, cost, short), "text", true)
    end,
}

local function question()
    Tip.show(ring, QUESTION)
end

local function settle()
    phase = "done"
    shade:EnableMouse(false)
    duo:Hide()
    Tip.hide()
end

local function close()
    shade:Hide()
end

local function onHide()
    if phase == "ask" then settle() end
    phase, owner, spellId = nil, nil, nil
    BuildMark.set(ring, false, false)
end

local function accept()
    local target, _, short = offer(spellId)
    if not target or short > 0 then return close() end
    settle()
    since = 0
    BuildMark.burst(ring)
    EbonAPI.Actions.UpgradeEcho(spellId)
end

local function ask()
    phase, took = "ask", owner
    shade:EnableMouse(true)
    duo:Show()
    question()
end

local function onUpdate(_, elapsed)
    since = since + elapsed
    if phase == "done" then
        if since >= FLASH then close() end
    elseif spells[owner](owner) ~= spellId or not offer(spellId) then
        close()
    elseif phase == "hold" and since >= HOLD then
        ask()
    end
end

local function tipOf(key)
    return function(add) add(L[key], "title") end
end

local function dress(button, color)
    for depth, coat in ipairs({ BLACK, color.rim, NIGHT }) do
        local disc = button:CreateTexture(nil, "BACKGROUND", nil, depth)
        local side = SIGN + 2 * (REACH + 3 - depth)
        disc:SetTexture(EbonAPI.Bricks.media("circle"))
        disc:SetVertexColor(coat[1], coat[2], coat[3])
        disc:SetWidth(side)
        disc:SetHeight(side)
        disc:SetPoint("CENTER", button, "CENTER", 0, 0)
    end
    button:SetHitRectInsets(-REACH, -REACH, -REACH, -REACH)
    button:HookScript("OnLeave", function()
        if phase == "ask" then question() end
    end)
end

local function build()
    shade = CreateFrame("Frame", NAME, UIParent)
    shade:Hide()
    shade:SetAllPoints(UIParent)
    shade:SetFrameStrata("FULLSCREEN_DIALOG")
    shade:EnableMouseWheel(true)
    shade:SetScript("OnMouseWheel", close)
    shade:SetScript("OnMouseDown", close)
    shade:SetScript("OnUpdate", onUpdate)
    shade:SetScript("OnHide", onHide)
    UIMenus[#UIMenus + 1] = NAME
    ring = CreateFrame("Frame", nil, shade)
    ring:SetWidth(RING)
    ring:SetHeight(RING)
    BuildMark.attach(ring, ring, RING, nil, nil, HOLD)
    local yes, no
    duo, yes, no = ns.EchoesView.Duo(shade,
        { icon = ns.K.MEDIA .. "Activate", size = SIGN, tint = GREEN.tint, onClick = accept }, tipOf("ECHO_UP_CONFIRM"),
        { icon = ns.K.MEDIA .. "Cross", tint = RED.tint, onClick = close }, tipOf("ECHO_UP_CANCEL"),
        SIGN_GAP, "ANCHOR_BOTTOMRIGHT")
    dress(yes, GREEN)
    dress(no, RED)
end

local function press(self, mouse)
    took = nil
    if mouse ~= "LeftButton" or IsModifierKeyDown() then return end
    local id = spells[self](self)
    local target, _, short = offer(id)
    if not target or short > 0 then return end
    if not shade then build() end
    owner, spellId, phase, since = self, id, "hold", 0
    local scale = self:GetEffectiveScale() / UIParent:GetEffectiveScale()
    ring:SetScale(scale * self.icon:GetWidth() * RING_SHARE / RING)
    ring:SetPoint("CENTER", self.icon, "CENTER", 0, 0)
    duo:SetScale(scale)
    duo:SetPoint("TOP", ring, "BOTTOM", 0, -DROP)
    duo:Hide()
    shade:EnableMouse(false)
    shade:Show()
    BuildMark.set(ring, true, true)
end

local function release(self)
    if self == owner and phase == "hold" then close() end
end

local function leave(self)
    release(self)
    if self == owner and phase == "ask" then question() end
end

local function vanish(self)
    if self == owner then close() end
end

function EchoUpgrade.Bind(button, spellOf)
    spells[button] = spellOf
    button:HookScript("OnMouseDown", press)
    button:HookScript("OnMouseUp", release)
    button:HookScript("OnLeave", leave)
    button:HookScript("OnHide", vanish)
end
