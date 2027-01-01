local _, ns = ...

local OrbLine = {}
ns.OrbLine = OrbLine

local L, K = ns.L, ns.K
local Widgets = ns.Widgets
local Server, BuildMark, Bricks = EbonAPI.Ebonhold, EbonAPI.BuildMark, EbonAPI.Bricks
local armed = ns.JournalMarks.OrbArmed
local max = math.max

local WIDTH = ns.FilterColumn.WIDTH
local ORB, GAP = 38, 14
local NUMBER_Y, LABEL_Y = 1, 5
local CEILING = 5000
local FLASH = 0.4

local line, orb, number, label, dirty
local held
local hovered, flashing = false, false

local function toggle()
    local orbs = Server.Orbs()
    if orbs then orbs.Toggle() end
end

local function tip(add)
    if armed() then return false end
    local text, count = Server.Text, ns.Hunt.Reserve()
    add(text("Orb of Lost Memories"), "title")
    add(Widgets.OrbText(count) .. " / " .. EbonAPI.Format.number(CEILING))
    add(text("Forget one stack of an Echo, and draw a new choice in its place."), "text", true)
    add(text("More from the |cffFFD100Hero's Call Board|r and the |cffFFD100Dungeon Finder|r."), "muted", true)
    if count > 0 then
        add(text("Click to choose an Echo to forget."), "muted", true)
    else
        add(text("You have no Orb to spend."), "error", true)
    end
end

local function tint()
    Bricks.paint(number, "SetTextColor", held == 0 and "muted" or hovered and "text" or "heading")
end

local function hover(on)
    return function()
        hovered = on
        tint()
    end
end

local function settle()
    flashing = false
    BuildMark.set(orb, false, false)
    dirty()
end

local function flash()
    flashing = true
    BuildMark.set(orb, true, true)
    BuildMark.burst(orb)
    ns.api:After("OrbLine.flash", FLASH, settle)
end

local function paint()
    local count = ns.Hunt.Reserve()
    if held and count < held then flash() end
    held = count
    number:SetText(Widgets.OrbText(count))
    tint()
    orb:Refresh()
    local x = (WIDTH - ORB - GAP - max(number:GetStringWidth(), label:GetStringWidth())) / 2
    orb:SetPoint("LEFT", line, "BOTTOMLEFT", x, ORB / 2)
    orb:SetHitRectInsets(-x, x + ORB - WIDTH, 0, 0)
    if not flashing then BuildMark.set(orb, armed(), armed()) end
end

local function onShow()
    held = nil
    paint()
end

local function onHide()
    if armed() then toggle() end
end

function OrbLine.Create(parent)
    line = CreateFrame("Frame", nil, parent)
    line:SetWidth(WIDTH)
    line:SetHeight(ORB)
    ns.FilterColumn.Seat(line, parent, 5)
    orb = Widgets.Picture(line, {
        icon = K.ORB_ICON, round = true, size = ORB, onClick = toggle,
        lit = function() return held ~= 0 end,
    }, tip, "ANCHOR_LEFT")
    orb:HookScript("OnEnter", hover(true))
    orb:HookScript("OnLeave", hover(false))
    Bricks.gameRing(orb:CreateTexture(nil, "OVERLAY"), orb, ORB)
    BuildMark.attach(orb, orb, ORB)
    number = Widgets.Text(line, "large", "heading")
    number:SetPoint("BOTTOMLEFT", orb, "RIGHT", GAP, -NUMBER_Y)
    label = Widgets.Text(line, "small", "muted")
    label:SetPoint("TOPLEFT", orb, "RIGHT", GAP, -LABEL_Y)
    label:SetText(L.ORBS_RESERVE)
    dirty = ns.Painter("OrbLine", function() return line:IsVisible() end, paint)
    ns.api:On("SERVER_ORBS", dirty)
    ns.Journal.SeatOrbs({ orb = orb, line = line, y = ORB / 2, changed = dirty })
    line:SetScript("OnShow", onShow)
    line:SetScript("OnHide", onHide)
    paint()
    return line
end
