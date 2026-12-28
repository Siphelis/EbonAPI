local _, ns = ...

local AffixMap = {}
ns.AffixMap = AffixMap

local api = ns.api
local L = ns.L

local sin, cos, asin, pi = math.sin, math.cos, math.asin, math.pi
local floor, min, max, abs = math.floor, math.min, math.max, math.abs
local sort, concat, format, wipe = table.sort, table.concat, string.format, wipe
local GameTooltip, GetSpellInfo = GameTooltip, GetSpellInfo

local PIN_SIZE = 34
local K = PIN_SIZE / 31
local HALF = PIN_SIZE / 2
local GAP = 2
local SPACE = PIN_SIZE + GAP
local GROW = 2 * GAP
local REACH = 4 * PIN_SIZE
local RING_MAX = 8
local TURNS = 32
local SWEEP = 0.4
local BEATS, BEAT, SWELL = 3, 0.6, 0.35
local DOWN = pi / 2
local STONE, WAYSTONE, PORTAL = 23, 18, 13
local HUB_LEVEL, FAN_LEVEL, BADGE_LEVEL = 22, 26, 2
local BOOK, BOOK_SIZE = "Interface\\Icons\\INV_Misc_Book_09", 14
local STONES = { MEETINGSTONE = true, MEETINGSTONE_RAID = true }
local RING = "Interface\\Minimap\\MiniMap-TrackingBorder"
local DISC = "Interface\\Minimap\\UI-Minimap-Background"

local AFFIXES = { key = "ebonapiAffixes", hidden = "hidden", text = "AFF_MAP_FILTER", groups = {}, spots = {} }
local TOMES = { key = "ebonapiTomes", hidden = "hiddenTomes", text = "TOME_MAP_FILTER", groups = {}, spots = {} }
local KINDS = { AFFIXES, TOMES }
local BY_KEY = { [AFFIXES.key] = AFFIXES, [TOMES.key] = TOMES }

api:DB({ account = { affixMap = {} } })

local hubs, fans, missing, blocks, taken, near, xs, ys = {}, {}, {}, {}, {}, {}, {}, {}
local slots, takes, radii, listed, marks = {}, {}, {}, {}, {}
local settings, hooked, dirty, lastKey, lastWidth, lastBlocks, lastSign, opened, openedPin
local motion, progress, heading, travel, bend, pace
local focus, beat, pulse, pulsed
local blockCount = 0

function AFFIXES.list(Loot)
    return Loot.All()
end

function TOMES.list(Loot)
    local discovered = EbonAPI.Ebonhold.ServiceFunction("PerkService", "GetDiscoveredEchoes")
    local known = discovered and discovered() or {}
    local list = Loot.Tomes()
    wipe(missing)
    for i = 1, #list do
        if not known[list[i].echo] then missing[#missing + 1] = list[i] end
    end
    return missing
end

local function shown()
    return hooked and (focus or not (settings.hidden and settings.hiddenTomes))
end

local function isFocus(r)
    return focus ~= nil and (r == focus or (r.familyId ~= nil and r.familyId == focus.familyId))
end

local function focusKind()
    return focus and (focus.tome and TOMES or AFFIXES)
end

local PIN_TIP = {
    anchor = "ANCHOR_RIGHT",
    key = function(pin)
        local loot = pin.loot
        if not loot then return nil end
        if loot.tome then return "t" .. loot.tome .. ":" .. loot.file .. ":" .. tostring(ns.ItemName(loot.tome)) end
        return "a" .. tostring(loot.familyId) .. ":" .. tostring(loot.zone) .. ":" .. ns.AffixesView.TipSign(loot.familyId)
    end,
    fill = function(pin, tip)
        return ns.AffixesView.FillLootTip(tip, pin.loot) and true or false
    end,
}

local function lift(pin, level)
    pin:SetFrameLevel(level)
    pin.badge:SetFrameLevel(level + BADGE_LEVEL)
end

local function rest(pin)
    lift(pin, WorldMapDetailFrame:GetFrameLevel() + HUB_LEVEL)
end

local function close()
    if motion then motion:Hide() end
    if openedPin then rest(openedPin) end
    opened, openedPin = nil, nil
    for i = 1, #fans do fans[i]:Hide() end
end

local function makePin()
    local pin = CreateFrame("Button", nil, WorldMapButton or WorldMapDetailFrame)
    pin:SetSize(PIN_SIZE, PIN_SIZE)
    pin:SetFrameStrata("FULLSCREEN_DIALOG")
    pin.disc = pin:CreateTexture(nil, "BACKGROUND")
    pin.disc:SetSize(20 * K, 20 * K)
    pin.disc:SetPoint("TOPLEFT", 7 * K, -5 * K)
    pin.disc:SetTexture(DISC)
    pin.icon = pin:CreateTexture(nil, "BORDER")
    pin.icon:SetSize(20 * K, 20 * K)
    pin.icon:SetPoint("TOPLEFT", 7 * K, -5 * K)
    pin.ring = pin:CreateTexture(nil, "ARTWORK")
    pin.ring:SetSize(53 * K, 53 * K)
    pin.ring:SetPoint("TOPLEFT", 0, 0)
    pin.ring:SetTexture(RING)
    pin.glow = pin:CreateTexture(nil, "HIGHLIGHT")
    pin.glow:SetSize(53 * K, 53 * K)
    pin.glow:SetPoint("TOPLEFT", 0, 0)
    pin.glow:SetTexture(RING)
    pin.glow:SetBlendMode("ADD")
    EbonAPI.Tip.bind(pin, PIN_TIP)
    return pin
end

local function iconOf(loot, families)
    if loot.tome then return (select(3, GetSpellInfo(loot.echo))) end
    local family = families and families[loot.familyId]
    return family and family.icon
end

local function dress(pin, loot, families)
    pin.loot = loot
    local icon = iconOf(loot, families) or ns.K.UNKNOWN_ICON
    if pin.path ~= icon then
        pin.path = icon
        SetPortraitToTexture(pin.icon, icon)
    end
    if loot.tome then ns.ItemName(loot.tome) end
    if loot.tome and not pin.book then
        pin.book = pin:CreateTexture(nil, "OVERLAY")
        pin.book:SetSize(BOOK_SIZE, BOOK_SIZE)
        pin.book:SetPoint("BOTTOMLEFT", pin.icon, "BOTTOMLEFT", -4, -3)
        pin.book:SetTexture(BOOK)
        pin.book:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    if pin.book then
        if loot.tome then pin.book:Show() else pin.book:Hide() end
    end
end

local function move(pin, x, y)
    local scale = pin:GetScale()
    pin.x, pin.y = x, y
    pin:ClearAllPoints()
    pin:SetPoint("CENTER", WorldMapDetailFrame, "TOPLEFT", x / scale, -y / scale)
end

local function swell(scale)
    pulsed:SetScale(scale)
    move(pulsed, pulsed.x, pulsed.y)
end

local function still()
    if not pulsed then return end
    pulse:Hide()
    swell(1)
    pulsed = nil
end

local function calm()
    local pin = pulsed
    still()
    beat = nil
    if pin and pin ~= openedPin then rest(pin) end
end

local function throb(dt)
    beat = beat + dt
    if beat >= BEATS * BEAT then return calm() end
    if EbonAPI.Parameters.animating() then swell(1 + SWELL * sin(pi * beat / BEAT) ^ 2) end
end

local function capacity(radius)
    if 2 * radius < SPACE then return 1 end
    return floor(pi / asin(SPACE / (2 * radius)) + 1e-6)
end

local function layout(count, radius, turn)
    local done = 0
    while done < count do
        local take = min(count - done, capacity(radius))
        for i = 0, take - 1 do
            local angle = turn + i * 2 * pi / take
            done = done + 1
            xs[done], ys[done] = radius * cos(angle), radius * sin(angle)
            slots[done], takes[done], radii[done] = i, take, radius
        end
        radius = radius + SPACE
    end
end

local function pose()
    local group, frame = opened, WorldMapDetailFrame
    local width, height = frame:GetWidth(), frame:GetHeight()
    local late = max(0, progress - bend)
    local reached = pace * (progress - late * late / (2 * (1 - bend))) * travel
    for i = 1, #group.members - 1 do
        local pin = fans[i]
        local run, radius, angle = reached - pin.from, pin.radius, group.turn
        if run < pin.rise then
            radius = group.radius + max(0, run)
        else
            angle = angle + pin.side * min((run - pin.rise) / radius, pin.stop)
        end
        move(pin, max(HALF, min(width - HALF, group.cx + radius * cos(angle))),
            max(HALF, min(height - HALF, group.cy + radius * sin(angle))))
    end
end

local function step(dt)
    progress = progress + heading * dt / SWEEP
    if progress <= 0 then return close() end
    if progress >= 1 then
        progress = 1
        motion:Hide()
    end
    pose()
end

local function animate()
    if not EbonAPI.Parameters.animating() then return false end
    motion = motion or EbonAPI.LivingPage.kit.clock(WorldMapButton or WorldMapDetailFrame, step, 0, "affixMap")
    motion:Show()
    return true
end

local function open(group, hub)
    close()
    opened, openedPin = group, hub
    local families = EbonAPI.Affixes.GetFamilies()
    local members = group.members
    local count = #members
    layout(count, group.radius, group.turn)
    local from, rise, sweep, rank, total, piece = 0, 0, 0, 0, 0, 0
    for i = 1, count do
        local take, slot, radius = takes[i], slots[i], radii[i]
        local half, angle = floor(take / 2), 2 * pi / take
        if slot == 0 then
            from, rise, sweep = from + rise + sweep, radius - group.radius, radius * angle * half
            rank, total = total, total + half + 1
            piece = half > 0 and radius * angle or rise
        end
        if i > 1 then
            local pin = fans[i - 1] or makePin()
            fans[i - 1] = pin
            local side, j = 1, slot
            if slot > half then side, j = -1, take - slot end
            pin.from, pin.rise, pin.radius, pin.side, pin.stop, pin.rank = from, rise, radius, side, j * angle, rank + j
            dress(pin, members[i], families)
            pin:Show()
        end
    end
    travel = from + rise + sweep
    local share = piece / travel
    bend = (1 - share) / (1 + share)
    pace = 2 / (1 + bend)
    local top = WorldMapDetailFrame:GetFrameLevel() + FAN_LEVEL + total
    for i = 1, count - 1 do fans[i]:SetFrameLevel(top - fans[i].rank) end
    lift(hub, top)
    progress, heading = 0, 1
    if not animate() then progress = 1 end
    pose()
end

local function onHubClick(pin)
    local group = pin.group
    calm()
    if opened ~= group then
        if #group.members > 1 then open(group, pin) end
    else
        heading = -heading
        if not animate() then close() end
    end
end

local function makeHub()
    local pin = makePin()
    pin:SetScript("OnClick", onHubClick)
    pin.badge = CreateFrame("Frame", nil, pin)
    pin.badge:SetAllPoints(pin)
    pin.count = pin.badge:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
    pin.count:SetPoint("BOTTOMRIGHT", pin.icon, "BOTTOMRIGHT", 4, -3)
    return pin
end

local function hideAll()
    still()
    close()
    for i = 1, #hubs do hubs[i]:Hide() end
    lastKey = nil
end

local function block(count, x, y, r)
    local b = blocks[count] or {}
    blocks[count] = b
    b.x, b.y, b.r = x, y, r
end

local function readBlocks(width, height)
    local portals = EbonAPI.PortalMap.Marks()
    local count = #portals
    for i = 1, count do block(i, portals[i].x * width, portals[i].y * height, PORTAL) end
    local service = EbonAPI.Ebonhold.Service("CheckpointService")
    local nodes = service and service.GetCheckpoints and service.GetCheckpoints()
    local area = GetCurrentMapAreaID()
    if type(nodes) == "table" and area then
        local filters = EbonAPI.Ebonhold.Service("MapFilters")
        local waystones = not filters or filters.IsShown("waystones")
        local stones = not filters or filters.IsShown("meetingStones")
        for i = 1, #nodes do
            local node = nodes[i]
            local stone = STONES[node.kind]
            if node.mapId == area and type(node.x) == "number" and type(node.y) == "number"
                and ((stone and stones) or (not stone and waystones)) then
                count = count + 1
                block(count, node.x * width, node.y * height, stone and STONE or WAYSTONE)
            end
        end
    end
    blockCount = count
    return count
end

local function weight(r)
    return r.total or r.chance or 0
end

local function heavier(a, b)
    if isFocus(a) ~= isFocus(b) then return isFocus(a) end
    local left, right = weight(a), weight(b)
    if left ~= right then return left > right end
    return (a.tome or a.familyId) < (b.tome or b.familyId)
end

local function byWeight(a, b)
    return heavier(a.r, b.r)
end

local function join(members, r)
    if r.tome then
        for i = 1, #members do
            if members[i].tome == r.tome then
                if isFocus(r) then members[i] = r end
                return
            end
        end
    end
    members[#members + 1] = r
end

local function gather(kind)
    local spots, groups, count = kind.spots, kind.groups, 0
    for i = 1, #spots do
        local spot = spots[i]
        local group
        for j = 1, count do
            local other = groups[j]
            local dx, dy = other.x - spot.x, other.y - spot.y
            if dx * dx + dy * dy < SPACE * SPACE then
                group = other
                break
            end
        end
        if not group then
            count = count + 1
            group = groups[count] or { members = {}, kind = kind }
            groups[count] = group
            wipe(group.members)
            group.x, group.y = spot.x, spot.y
        end
        join(group.members, spot.r)
    end
    for j = count + 1, #groups do groups[j] = nil end
    return count
end

local function collect(obstacles, total, x, y, reach)
    for i = 1, total do
        local o = obstacles[i]
        if abs(o.x - x) < reach and abs(o.y - y) < reach then near[#near + 1] = o end
    end
end

local function conflicts(kind, x0, y0, count, width, height)
    local head, out, cover, hub = 0, 0, 0, nil
    for i = 1, count do
        local x, y = x0 + xs[i], y0 + ys[i]
        if x < HALF or x > width - HALF or y < HALF or y > height - HALF then
            out = out + 1
            if i == 1 then head = 2 end
        else
            local hit = false
            for j = 1, #near do
                local o = near[j]
                local dx, dy, reach = x - o.x, y - o.y, o.r + HALF + GAP
                if dx * dx + dy * dy < reach * reach then
                    if not o.kind then
                        hit = true
                    elseif i == 1 then
                        if o.kind == kind then hub = hub or o else hit = true end
                    end
                end
            end
            if hit then
                if i == 1 then head = 2 else cover = cover + 1 end
            end
        end
    end
    if hub then head = 1 end
    return head, out, cover, hub
end

local function slide(center, offsets, count, limit)
    local low, high = 0, 0
    for i = 1, count do low, high = min(low, offsets[i]), max(high, offsets[i]) end
    return max(HALF - low, min(limit - HALF - high, center))
end

local function crown(group, placed, width, height, anchor)
    local count = #group.members
    local start = count > 1 and SPACE / (2 * sin(pi / min(count, RING_MAX))) or 0
    local reach = 2 * (start + REACH + count * SPACE)
    wipe(near)
    collect(blocks, blockCount, group.x, group.y, reach)
    collect(taken, placed, group.x, group.y, reach)
    local bestHead, bestOut, bestCover, into
    for radius = start, start + REACH, GROW do
        for k = 0, TURNS - 1 do
            local turn = DOWN + floor((k + 1) / 2) * (k % 2 == 1 and 1 or -1) * 2 * pi / TURNS
            layout(count, radius, turn)
            local x0, y0
            if anchor then
                x0, y0 = anchor.x - xs[1], anchor.y - ys[1]
            else
                x0, y0 = slide(group.x, xs, count, width), slide(group.y, ys, count, height)
            end
            local head, out, cover, hub = conflicts(group.kind, x0, y0, count, width, height)
            if not bestHead or head < bestHead or (head == bestHead and (out < bestOut
                or (out == bestOut and cover < bestCover))) then
                group.radius, group.turn, group.cx, group.cy = radius, turn, x0, y0
                bestHead, bestOut, bestCover, into = head, out, cover, hub
            end
            if (anchor or bestHead == 0) and bestOut == 0 and bestCover == 0 then break end
        end
        if (anchor or bestHead == 0) and bestOut == 0 then break end
    end
    layout(count, group.radius, group.turn)
    return bestHead == 1 and into or nil
end

local function listOf(kind, Loot)
    wipe(listed)
    if focusKind() == kind then listed[1] = focus end
    if settings[kind.hidden] then return listed end
    local list = kind.list(Loot)
    for i = 1, #list do
        if not isFocus(list[i]) then listed[#listed + 1] = list[i] end
    end
    return listed
end

local function locate(kind, Loot, file, continent, width, height)
    local list, spots = listOf(kind, Loot), kind.spots
    wipe(spots)
    for i = 1, #list do
        local r = list[i]
        local x, y = Loot.Point(r, file, continent)
        if x then spots[#spots + 1] = { x = x * width, y = y * height, r = r } end
    end
    sort(spots, byWeight)
end

local function sign()
    wipe(marks)
    for i = 1, #KINDS do
        local spots = KINDS[i].spots
        for j = 1, #spots do
            local spot = spots[j]
            marks[#marks + 1] = format("%d:%s:%.0f:%.0f", i, spot.r.tome or spot.r.familyId, spot.x, spot.y)
        end
    end
    return concat(marks, ";")
end

local function settle(kind, placed, width, height)
    local first = placed + 1
    for i = 1, gather(kind) do
        local group = kind.groups[i]
        local into = crown(group, placed, width, height)
        if into then
            local members = into.group.members
            for j = 1, #group.members do join(members, group.members[j]) end
            sort(members, heavier)
            into.grown = true
        else
            placed = placed + 1
            local mark = taken[placed] or { r = HALF }
            taken[placed] = mark
            mark.group, mark.kind, mark.grown = group, kind, nil
            mark.x = max(HALF, min(width - HALF, group.cx + xs[1]))
            mark.y = max(HALF, min(height - HALF, group.cy + ys[1]))
        end
    end
    for i = first, placed do
        local mark = taken[i]
        if mark.grown then crown(mark.group, placed, width, height, mark) end
    end
    return placed
end

local function reveal(placed)
    for i = 1, placed do
        local members = taken[i].group.members
        if isFocus(members[1]) and members[1].zone == lastKey then
            local pin = hubs[i]
            if #members > 1 then
                open(taken[i].group, pin)
            else
                lift(pin, WorldMapDetailFrame:GetFrameLevel() + FAN_LEVEL)
            end
            pulsed = pin
            pulse = pulse or EbonAPI.LivingPage.kit.clock(WorldMapButton or WorldMapDetailFrame, throb, 0, "affixMapPulse")
            pulse:Show()
            return
        end
    end
end

local function reopen(placed, kind, loot, at, way)
    for i = 1, placed do
        local group = taken[i].group
        local members = group.members
        if group.kind == kind and #members > 1 then
            for j = 1, #members do
                if members[j].tome == loot.tome and members[j].familyId == loot.familyId then
                    open(group, hubs[i])
                    progress, heading = at, way
                    if progress >= 1 and motion then motion:Hide() end
                    return pose()
                end
            end
        end
    end
end

local function refresh()
    local frame = WorldMapDetailFrame
    local Loot = EbonAPI.AffixLoot
    if not (frame and frame:IsVisible() and shown() and Loot) then return hideAll() end
    local file = GetMapInfo()
    if not file then return hideAll() end
    local level = GetCurrentMapDungeonLevel()
    if level and level > 0 then file = file .. level end
    local width, height = frame:GetWidth(), frame:GetHeight()
    local found = readBlocks(width, height)
    local same = file == lastKey and width == lastWidth and found == lastBlocks
    if not dirty and same then return end
    local continent = GetCurrentMapZone() == 0 and GetCurrentMapContinent() > 0
    for i = 1, #KINDS do locate(KINDS[i], Loot, file, continent, width, height) end
    local signed = sign()
    if dirty == "data" and same and signed == lastSign then
        dirty = false
        return
    end
    local kind, loot, at, way
    if opened and file == lastKey then
        kind, loot, at, way = opened.kind, opened.members[1], progress, heading
    end
    dirty, lastKey, lastWidth, lastBlocks, lastSign = false, file, width, found, signed
    still()
    close()
    local placed = 0
    for i = 1, #KINDS do placed = settle(KINDS[i], placed, width, height) end
    local families = EbonAPI.Affixes.GetFamilies()
    local hubLevel = frame:GetFrameLevel() + HUB_LEVEL
    for i = 1, placed do
        local mark = taken[i]
        local members = mark.group.members
        local pin = hubs[i]
        if not pin then
            pin = makeHub()
            hubs[i] = pin
        end
        pin.group = mark.group
        dress(pin, members[1], families)
        lift(pin, hubLevel)
        move(pin, mark.x, mark.y)
        pin:Show()
        if #members > 1 then
            pin.count:SetText(#members)
            pin.badge:Show()
        else
            pin.badge:Hide()
        end
    end
    for i = placed + 1, #hubs do hubs[i]:Hide() end
    if beat then
        reveal(placed)
    elseif loot then
        reopen(placed, kind, loot, at, way)
    end
end

local function redraw()
    dirty = true
    refresh()
end

local function update()
    dirty = dirty or "data"
    refresh()
end

local function forget()
    calm()
    focus = nil
end

local function onHide()
    forget()
    hideAll()
end

function AffixMap.Show(loot)
    forget()
    focus, beat = loot, 0
    local ok, why = EbonAPI.ClientData.OpenMap(loot.zone)
    if not ok then
        forget()
        if why then EbonAPI.Lib.errorLine(why) end
        return
    end
    GameTooltip:Hide()
    redraw()
end

local function entries(original, ...)
    local list = original(...)
    if type(list) == "table" then
        for i = 1, #KINDS do list[#list + 1] = { key = KINDS[i].key, text = L[KINDS[i].text] } end
    end
    return list
end

local function isChecked(original, key, ...)
    local kind = BY_KEY[key]
    if kind then return not settings[kind.hidden] end
    return original(key, ...)
end

local function toggle(original, key, ...)
    local kind = BY_KEY[key]
    if kind then
        if focusKind() == kind then forget() end
        settings[kind.hidden] = not settings[kind.hidden] or nil
    else
        original(key, ...)
    end
    redraw()
end

ns.Start("AffixMap", function()
    settings = ns.db.account.affixMap
    hooked = api:HookEbonhold("MapFilters", "Entries", entries)
        and api:HookEbonhold("MapFilters", "IsChecked", isChecked)
        and api:HookEbonhold("MapFilters", "Toggle", toggle)
    if not hooked or not WorldMapDetailFrame then return end
    api:OnEvent("WORLD_MAP_UPDATE", refresh)
    api:On("AFFIX_LOOT_CHANGED", update)
    api:On("SERVER_CATALOG", update)
    api:On("SERVER_PORTALS", redraw)
    WorldMapDetailFrame:HookScript("OnShow", redraw)
    WorldMapDetailFrame:HookScript("OnHide", onHide)
end)
