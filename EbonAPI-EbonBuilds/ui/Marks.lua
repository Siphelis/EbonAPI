local _, ns = ...

local Marks = {}
ns.Marks = Marks

local kit = EbonAPI.LivingPage.kit
local CreateFrame, GetTime = CreateFrame, GetTime
local floor, max, min, sin, pi = math.floor, math.max, math.min, math.sin, math.pi

local MEDIA = ns.K.MEDIA
local VIEW, EDGE, MIDDLE, SHEET = 68, 2, 32, 256
local STRIP_W, STRIP_H = 512, 256
local RATE = 0.04
local LONG_AGO = 4.2

local TURN, RISE, FADE, REACH = 2.6, 0.9, 1.3, 54
local PUFFS, PUFF_COLUMNS, PUFF_W, PUFF_H = 32, 7, 36, 48
local STAGGER = 0.382
local STEAM_X, STEAM_FOOT, STEAM_W, STEAM_H = 14, 28, 48, 64
local BANDS = 8

local DESCENT, WAKING, FOLDING, ASCENT = 0.24, 0.55, 0.65, 0.95
local WING_COLUMNS, WING_W, WING_H, WING_STEPS = 6, 40, 57, 12
local WING_SIDE, WING_TOP, WING_WIDE, WING_TALL = 1, -16, 160 / 3, 76
local BEAT, BOB, MOTES = 2.2, 3.1, { -19, 12, -8, 21, 3 }

local FAN, DEAL, DROP, FANS, LIFTS = 0.45, 1.9, 0.15, 11, 8
local FLIP, POUR, FLIPS, POURS = 0.7, 2.3, 14, 22
local HASTE = 3
local BOOKS, SLIDE, SLIDES = 3, 0.95, 24
local LEAF, LEAVES, LANDINGS = 0.95, 16, 10
local LOCK, CLASP, CLASPS = 3.6, 2.48, 62

local function bound(value)
    return max(0, min(1, value))
end

local function smooth(value)
    value = bound(value)
    return value * value * (3 - 2 * value)
end

local function wave(value)
    return sin(2 * pi * value)
end

local function place(mark, texture, point, x, y)
    local unit = mark.unit
    texture:SetPoint(point, mark, "TOPLEFT", (x + EDGE) * unit, -(y + EDGE) * unit)
end

local function layer(mark, name, file, left, right, top, bottom)
    local texture = mark:CreateTexture(nil, name)
    texture:SetTexture(MEDIA .. file)
    texture:SetTexCoord(left, right, top, bottom)
    return texture
end

local function settled(on)
    return on and { start = -LONG_AGO } or nil
end

local function over(jet, now, length)
    return jet == nil or (jet.stop ~= nil and now - jet.stop >= length)
end

local function draw(mark)
    local now = GetTime()
    if not kit.animating() then now, mark.jet, mark.before = 0, settled(mark.on), nil end
    if over(mark.before, now, mark.length) then mark.before = nil end
    if over(mark.jet, now, mark.length) then mark.jet = nil end
    mark.paint(mark, now)
    if not mark.jet and not mark.before then mark.clock:Hide() end
end

local function set(mark, on)
    if mark.on == on then return end
    local now, first = GetTime(), mark.on == nil
    mark.on = on
    if first then
        mark.jet = settled(on)
    elseif on then
        mark.before, mark.jet = mark.jet, { start = now }
    elseif mark.jet then
        mark.jet.stop = now
    end
    if not mark.clock then
        if not on then return end
        if mark.build then mark.build(mark) end
        mark.clock = kit.clock(mark, function() draw(mark) end, RATE, "marks")
    end
    mark.clock:Show()
    draw(mark)
end

local function animate(mark, size, look)
    mark.unit = size / VIEW
    mark.build, mark.paint, mark.length = look.build, look.paint, look.length
    mark.Set = set
    return mark
end

local function newMark(parent, size, look)
    local mark = CreateFrame("Button", nil, parent)
    mark:SetWidth(size)
    mark:SetHeight(size)
    mark.icon = layer(mark, "ARTWORK", look.file, 0, look.share, 0, 1)
    mark.icon:SetPoint("CENTER", mark, "CENTER", 0, 0)
    mark.icon:SetWidth(size)
    mark.icon:SetHeight(size)
    return animate(mark, size, look)
end

local lamp = { file = "Lamp", share = 1, length = FADE }
local star = { file = "Favorite", share = 0.5, length = ASCENT }

local lamps = 0

function lamp.build(mark)
    lamps = lamps + 1
    mark.bands, mark.phase = {}, lamps * STAGGER
    for i = 1, BANDS do
        local band = layer(mark, "BACKGROUND", "Vapour", 0, 1, 0, 1)
        band:SetWidth(STEAM_W * mark.unit)
        band:SetHeight(STEAM_H / BANDS * mark.unit)
        if i > 1 then band:SetPoint("BOTTOM", mark.bands[i - 1], "TOP", 0, 0) end
        mark.bands[i] = band
    end
end

local function density(jet, now, height)
    if not jet then return 0 end
    local out = bound((now - jet.start) / RISE)
    local lost = jet.stop and bound((now - jet.stop) / FADE) or 0
    local alpha = bound((1.3 * (1 - (1 - out) ^ 2.2) - height) / 0.24) ^ 0.6 * (1 - lost * lost)
    if lost > 0 then alpha = alpha * bound((height - 1.2 * lost ^ 1.25) / 0.22) ^ 0.6 end
    return alpha
end

local function thickness(mark, now, step)
    local height = (26.5 - STEAM_FOOT + step * STEAM_H / BANDS) / REACH
    return max(density(mark.jet, now, height), density(mark.before, now, height))
end

function lamp.paint(mark, now)
    local bands, puff = mark.bands, floor((now / TURN + mark.phase) % 1 * PUFFS)
    local left, bottom = puff % PUFF_COLUMNS * PUFF_W / SHEET, (floor(puff / PUFF_COLUMNS) + 1) * PUFF_H / SHEET
    local right, tall = left + PUFF_W / SHEET, PUFF_H / BANDS / SHEET
    local stop = mark.jet and mark.jet.stop
    place(mark, bands[1], "BOTTOM", STEAM_X, STEAM_FOOT - (stop and 5 * bound((now - stop) / FADE) or 0))
    local low = thickness(mark, now, 0)
    for i = 1, BANDS do
        local high = thickness(mark, now, i)
        bands[i]:SetTexCoord(left, right, bottom - i * tall, bottom - (i - 1) * tall)
        bands[i]:SetGradientAlpha("VERTICAL", 1, 1, 1, low, 1, 1, 1, high)
        low = high
    end
end

function star.build(mark)
    local unit = mark.unit
    mark.beam = layer(mark, "BACKGROUND", "Wings", 240 / SHEET, 1, 0, 0.5)
    mark.wings = {}
    for i = 1, 2 do
        local wing = layer(mark, "BORDER", "Wings", 0, 1, 0, 1)
        wing:SetWidth(WING_WIDE * unit)
        wing:SetHeight(WING_TALL * unit)
        mark.wings[i] = wing
    end
    place(mark, mark.wings[1], "TOPLEFT", MIDDLE - WING_SIDE, WING_TOP)
    place(mark, mark.wings[2], "TOPRIGHT", MIDDLE + WING_SIDE, WING_TOP)
    mark.white = layer(mark, "OVERLAY", "Favorite", 0.5, 1, 0, 1)
    mark.white:SetAllPoints(mark.icon)
    mark.motes = {}
    for i = 1, #MOTES do
        mark.motes[i] = layer(mark, "OVERLAY", "Wings", 243 / SHEET, 253 / SHEET, 138 / SHEET, 154 / SHEET)
    end
end

local function light(jet, now)
    if not jet then return 0, 0 end
    local age = now - jet.start - DESCENT
    local force = 1 - (1 - bound(age / WAKING)) ^ 3
    if jet.stop then
        force = force * (1 - smooth((now - jet.stop) / FOLDING))
    end
    local shock = bound(age / 0.4)
    return force, shock < 1 and sin(pi * shock ^ 0.6) or 0
end

local function paintBeam(mark, now)
    local jet, beam = mark.jet, mark.beam
    local head, foot, half = -44, MIDDLE, 0
    if jet and jet.stop then
        local gone = now - jet.stop
        local rise = bound(gone / ASCENT)
        foot, head = MIDDLE - 76 * rise ^ 1.8, MIDDLE - 76 * bound(gone / 0.3)
        half = 7.5 * (1 - rise) ^ 0.6 * bound(gone / 0.12)
    elseif jet then
        local age = now - jet.start
        foot, half = -44 + 76 * bound(age / 0.3) ^ 1.6, 8.5 * (1 - bound((age - 0.3) / 0.6)) ^ 1.3
    end
    if half < 0.3 or foot - head < 2 then return beam:Hide() end
    beam:SetWidth(2 * half * 16 / 14 * mark.unit)
    beam:SetHeight((foot - head) * mark.unit)
    place(mark, beam, "BOTTOM", MIDDLE, foot)
    beam:Show()
end

local function paintWings(mark, now, force)
    local cell = floor(force * (WING_STEPS + 1) + 0.5) - 1
    if cell >= WING_STEPS then
        cell = WING_STEPS + floor((wave(now / BEAT) + 1) / 2 * (WING_STEPS - 1) + 0.5)
    end
    local left, right, top, bottom = kit.cell(cell, WING_COLUMNS, WING_W, WING_H, SHEET, SHEET)
    for i = 1, 2 do
        local wing = mark.wings[i]
        if cell < 0 then
            wing:Hide()
        else
            wing:SetTexCoord(i == 1 and left or right, i == 1 and right or left, top, bottom)
            wing:Show()
        end
    end
end

local function paintMotes(mark, now, force)
    local unit = mark.unit
    for i = 1, #MOTES do
        local mote, step = mark.motes[i], (now / TURN + (i - 1) * 0.2) % 1
        local size = 3.4 * force * sin(pi * step) ^ 0.7
        if size < 0.2 then
            mote:Hide()
        else
            mote:SetWidth(1.75 * size * unit)
            mote:SetHeight(3.7 * size * unit)
            place(mark, mote, "CENTER", MIDDLE + MOTES[i] + 2.5 * wave(step + (i - 1) * 0.3), 30 - 58 * step)
            mote:Show()
        end
    end
end

function star.paint(mark, now)
    local force, shock = light(mark.jet, now)
    local other, burst = light(mark.before, now)
    force, shock = max(force, other), max(shock, burst)
    local across = VIEW * mark.unit * (1 - 0.22 * force + 0.24 * shock)
    mark.icon:SetWidth(across)
    mark.icon:SetHeight(across)
    mark.icon:SetPoint("CENTER", mark, "CENTER", 0, 1.6 * force * (1 + wave(now / BOB)) * mark.unit)
    mark.white:SetAlpha(0.25 * force + 0.75 * shock)
    paintBeam(mark, now)
    paintWings(mark, now, force)
    paintMotes(mark, now, force)
end

local function cards(age, gone)
    local deal = max(0, age - FAN) / DEAL
    local lift = floor(sin(pi * bound(deal % 1 / 0.75)) ^ 1.4 * bound(1 - gone / DROP) * LIFTS + 0.5)
    if lift > 0 then return FANS + floor(deal) % 3 * LIFTS + lift - 1 end
    return floor(smooth(bound(age / FAN) - max(0, gone - DROP) / FAN) * (FANS - 1) + 0.5)
end

local function hourglass(age, gone)
    local step, rest = age % (FLIP + POUR), 1 - smooth(gone / FLIP)
    if step < FLIP then return floor(smooth(step / FLIP) * rest * FLIPS + 0.5) end
    return (FLIPS + floor((1 - (1 - (step - FLIP) / POUR) * rest) * POURS)) % (FLIPS + POURS)
end

local function stack(age, gone)
    local book, step = floor(age / SLIDE), age % SLIDE + gone * HASTE
    return step < SLIDE and (book % BOOKS + step / SLIDE) * SLIDES or 0
end

local function leaves(age, gone)
    local leaf = floor(age / LEAF)
    local step = floor((age % LEAF + gone * HASTE) / LEAF * LEAVES)
    if step < LEAVES then return leaf > 0 and (2 - leaf % 2) * LEAVES + step or step end
    return step < LEAVES + LANDINGS and 2 * LEAVES + leaf % 2 * LANDINGS + step or 0
end

local function padlock(age, gone)
    local step = age % LOCK + gone * HASTE
    return step < CLASP and step / CLASP * CLASPS or 0
end

local function film(cell, length, columns, wide, tall, scale, x, y)
    local look = { length = length }

    local function show(mark, index)
        if index == mark.cell then return end
        mark.cell = index
        local left, right, top, bottom = kit.cell(index, columns, wide, tall, STRIP_W, STRIP_H)
        mark.picture:SetTexCoord(left, right, top, bottom)
        mark.glow:SetTexCoord(left, right, top, bottom)
    end

    function look.paint(mark, now)
        local jet, before = mark.jet, mark.before
        if before and jet and not jet.stop then jet.start = now end
        jet = before or jet
        local stop = jet and jet.stop or now
        show(mark, jet and floor(cell(stop - jet.start, now - stop)) or 0)
    end

    return function(mark, size)
        animate(mark, size, look)
        for _, texture in ipairs({ mark.picture, mark.glow }) do
            texture:ClearAllPoints()
            texture:SetWidth(wide / scale * mark.unit)
            texture:SetHeight(tall / scale * mark.unit)
            place(mark, texture, "TOPLEFT", x, y)
        end
        show(mark, 0)
    end
end

Marks.Cards = film(cards, DROP + FAN, 7, 72, 48, 0.75, -16, 0)
Marks.Hourglass = film(hourglass, FLIP, 9, 56, 56, 56 / 76, -6, -6)
Marks.Tomes = film(stack, SLIDE / HASTE, 12, 42, 42, 0.6, -4, -6.5)
Marks.TomesOn = film(leaves, 2 * LEAF / HASTE, 12, 42, 42, 0.6, -4, -6.5)
Marks.TomesOff = film(padlock, CLASP / HASTE, 12, 42, 42, 0.6, -4, -6.5)

function Marks.Steam(button, size)
    return animate(button, size, lamp)
end

function Marks.Lamp(parent, size)
    return newMark(parent, size, lamp)
end

function Marks.Star(parent, size)
    return newMark(parent, size, star)
end
