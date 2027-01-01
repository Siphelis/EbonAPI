local _, ns = ...

local L = ns.L
local K = ns.K
local floor, min, max = math.floor, math.min, math.max
local format = string.format
local tonumber, tostring, type = tonumber, tostring, type

local Rail = {}
ns.Rail = Rail

ns.Domain("rail")

local BASE_SIZE = 60
local MAX_SCALE = 0.9
local MIN_SCALE = 0.5
local ROW_GAP = 2
local PLUS_SHARE = 0.5
local ROWS_TOP = 16
local MARK_SIZE = 10
local GOLD_R, GOLD_G, GOLD_B = 1, 0.82, 0

local frame
local addRow
local rows = {}
local live = {}
local empties = {}
local subscribed = false

local function railWidth()
    return ns.Shell.RailWidth() or 70
end

local JournalPilot = EbonAPI.JournalPilot

local function activeSlot()
    local _, slot = EbonAPI.State.activeBuild()
    return slot
end

local function previewSlot()
    return tonumber(JournalPilot.GetPreview())
end

local function buildName(build)
    local name = tostring(build.name or "")
    if name == "" then
        return format(L.SHARE_SLOT_NAME, tonumber(build.slot) or 0)
    end
    return name
end

local function classColor()
    local token = ns.Class()
    return token and RAID_CLASS_COLORS and RAID_CLASS_COLORS[token] or nil
end

local DISC_TIP = {
    anchor = "ANCHOR_RIGHT",
    key = function(self)
        return self.tipText and (self.tipText .. "\n" .. (self.hintText or ""))
    end,
    fill = function(self, tip)
        tip:SetText(self.tipText, 1, 1, 1)
        if self.hintText then
            tip:AddLine(self.hintText, GOLD_R, GOLD_G, GOLD_B, true)
        end
    end,
}

local function collectSlots()
    wipe(live)
    local data = EbonAPI.State.GetBuilds()
    local slots = type(data) == "table" and data.slots
    if type(slots) ~= "table" then return live end
    for slot = 1, tonumber(data.unlocked) or 0 do
        local build = slots[slot]
        if type(build) == "table" and build.kind == "live" then
            live[#live + 1] = build
        else
            local empty = empties[slot]
            if not empty then
                empty = { slot = slot, empty = true }
                empties[slot] = empty
            end
            live[#live + 1] = empty
        end
    end
    return live
end

local function unlockOffer()
    local data = EbonAPI.State.GetBuilds()
    if type(data) ~= "table" then return nil end
    local unlocked = tonumber(data.unlocked) or 0
    if unlocked >= (tonumber(data.maxSlots) or 0) then return nil end
    local slot = unlocked + 1
    return slot, tostring(data.prices and data.prices[slot] or 0)
end

function Rail.SlotName(slot)
    local sorted = EbonAPI.State.sortedBuilds()
    for i = 1, #sorted do
        local build = sorted[i]
        if build.kind == "live" and tonumber(build.slot) == slot then
            return buildName(build)
        end
    end
    return format(L.SHARE_SLOT_NAME, slot)
end

local function shownSlot(active)
    local preview = previewSlot()
    if preview == nil and active ~= nil and JournalPilot.GetPreviewBuild() == nil then
        JournalPilot.SetPreview(active)
        preview = previewSlot()
    end
    return preview
end

local function emptyColor()
    local value = EbonAPI.Skins.value("widgets.railDisc.empty")
    return { EbonAPI.Palette.unpackColor(floor(tonumber(value) or 0)) }
end

local function choose(slot)
    if slot == previewSlot() then
        slot = activeSlot()
    end
    JournalPilot.SetPreview(slot)
    Rail.Refresh()
end

local function makeRow()
    local disc = ns.api:Create("railDisc", frame, {
        classColor = classColor(),
        initials = "",
    })
    EbonAPI.Tip.bind(disc, DISC_TIP)
    disc.mark = disc:CreateTexture(nil, "OVERLAY")
    disc.mark:SetTexture(K.SOLID)
    disc.mark:SetVertexColor(GOLD_R, GOLD_G, GOLD_B, 1)
    disc.mark:SetWidth(MARK_SIZE)
    disc.mark:SetHeight(MARK_SIZE)
    disc.mark:SetPoint("TOPRIGHT", disc, "TOPRIGHT", 0, 0)
    disc.mark:Hide()
    EbonAPI.BuildMark.attach(disc, disc.kitDisc, disc.kitDisc:GetWidth())
    return disc
end

local function place(disc, index, scale, pitch)
    disc:SetScale(scale)
    disc:ClearAllPoints()
    disc:SetPoint("TOP", frame, "TOP", 0, -(ROWS_TOP + (index - 1) * pitch) / scale)
end

local function paintRow(disc, selected, isActive)
    if EbonAPI.BuildMark.set(disc, selected, isActive) then
        disc:SetState("idle")
        disc.mark:Hide()
        return
    end
    disc:SetState(selected and "active" or "idle")
    if isActive then
        disc.mark:Show()
    else
        disc.mark:Hide()
    end
end

local activating

local function acceptActivate()
    EbonAPI.Actions.ActivatePerkLoadout(activating)
end

local function confirmActivate(slot, name)
    activating = slot
    ns.api:Dialog({
        text = format(L.RAIL_ACTIVATE_CONFIRM, name),
        acceptKey = "RAIL_ACTIVATE",
        cancelKey = "CANCEL",
        onAccept = acceptActivate,
    })
end

local paint = ns.Lowered(function()
    local active = activeSlot()
    local preview = shownSlot(active)
    local builds = collectSlots()
    local unlockSlot, price = unlockOffer()
    local count = #builds + (unlockSlot and 1 or 0)
    local room = frame:GetHeight() - ROWS_TOP
    local scale = min(MAX_SCALE, max(MIN_SCALE, (room / max(count, 1) - ROW_GAP) / BASE_SIZE))
    local pitch = BASE_SIZE * scale + ROW_GAP

    local shown = 0
    for i = 1, #builds do
        local build = builds[i]
        local slot = tonumber(build.slot)
        local row = rows[i]
        if not row then
            row = makeRow()
            row.spec.onClick = function(_, mouse)
                if row.empty then
                    if mouse ~= "RightButton" then confirmActivate(row.slot, row.buildName) end
                elseif mouse == "RightButton" then
                    ns.IconWindow.Open(row.slot, row.buildName)
                else
                    choose(row.slot)
                end
            end
            rows[i] = row
        end
        row.slot = slot
        row.empty = build.empty
        local reserved, reservedIcon = ns.IconWindow.Reserved(slot)
        if build.empty then
            local name = reserved or format(L.RAIL_EMPTY_SLOT, slot)
            row.tipText = name
            row.hintText = L.RAIL_EMPTY_TIP
            row.buildName = name
            row.spec.icon = reservedIcon
            row.spec.color = not reservedIcon and emptyColor or nil
        else
            local name = reserved or buildName(build)
            row.tipText = name
            row.hintText = L.RAIL_ICON_HINT
            row.buildName = name
            row.spec.icon = ns.IconWindow.Get(slot, name)
            row.spec.color = nil
        end
        row.spec.classColor = classColor()
        place(row, i, scale, pitch)
        paintRow(row, slot == preview, slot == active)
        row:Show()
        shown = i
    end
    for i = shown + 1, #rows do
        rows[i].slot = nil
        rows[i]:Hide()
    end

    if not unlockSlot then
        addRow:Hide()
        return
    end
    addRow.spec.icon = nil
    addRow.spec.initials = ""
    addRow.spec.color = emptyColor
    addRow.tipText = L.RAIL_UNLOCK_TITLE
    addRow.hintText = format(L.RAIL_UNLOCK_COST, price)
    place(addRow, count, scale, pitch)
    addRow:SetState("idle")
    addRow.mark:Hide()
    addRow:Show()
end)

local function isShown()
    return frame and frame:IsVisible()
end

local dirty = ns.Painter("rail", isShown, paint)

function Rail.Refresh()
    if frame and addRow then
        shownSlot(activeSlot())
        dirty()
    end
    ns.Changed("rail")
end

function Rail.ShownSlot()
    return previewSlot() or activeSlot()
end

function Rail.DisplayedName()
    local slot = Rail.ShownSlot()
    if not slot then return nil end
    return Rail.SlotName(slot)
end

function Rail.CanActivate()
    local slot = previewSlot()
    return slot ~= nil and slot ~= activeSlot()
end

function Rail.Activate()
    if not Rail.CanActivate() then return end
    local slot = previewSlot()
    confirmActivate(slot, Rail.SlotName(slot))
end

local function echoQuality(spellId)
    local entry = EbonAPI.EchoCatalog.Entry(spellId)
    local quality = entry and tonumber(entry.quality)
    return quality and EbonAPI.ClientData.Quality(quality) or nil
end

local function echoTitle(spellId, name, quality)
    local title = name or tostring(spellId)
    if quality then
        return "|cff" .. quality.hex .. title .. "|r"
    end
    return title
end

local function fillEchoTip(spellId, lines)
    local quality = echoQuality(spellId)
    local entry = EbonAPI.EchoCatalog.Entry(spellId)
    if quality then
        lines:Add("|cff" .. quality.hex .. quality.name .. "|r")
    end
    local desc = EbonAPI.EchoCatalog.Description(spellId, 1)
    if desc then
        lines:Add(" ")
        lines:Add(desc, "text", true)
    end
    local maxStack = entry and tonumber(entry.maxStack)
    if maxStack and maxStack > 1 then
        lines:Add(" ")
        lines:Add(format(L.PRIO_TIP_MAXSTACK, maxStack), "muted")
    end
end

local function echoTip(spellId)
    return function(lines)
        fillEchoTip(spellId, lines)
    end
end

Rail.EchoQuality = echoQuality
Rail.EchoTitle = echoTitle
Rail.EchoTip = echoTip

local function requestLoadouts()
    local request = EbonAPI.Actions.RequestPerkLoadouts
    if request then request() end
end

local function onPerks()
    if frame and frame:IsVisible() then
        ns.api:After("rail-loadouts", 2, requestLoadouts)
    end
end

local unlocking, unlockName, unlockIcon

local function acceptUnlock()
    ns.IconWindow.Reserve(unlocking, unlockName, unlockIcon)
    EbonAPI.Actions.UnlockPerkLoadoutSlot()
    Rail.Refresh()
end

local function confirmUnlock(name, icon)
    local slot, price = unlockOffer()
    if not slot then return end
    unlocking, unlockName, unlockIcon = slot, name, icon
    ns.api:Dialog({
        text = format(L.RAIL_UNLOCK_CONFIRM, slot, price),
        acceptKey = "RAIL_UNLOCK",
        cancelKey = "CANCEL",
        onAccept = acceptUnlock,
    })
end

local function onAddClick(_, mouse)
    if mouse == "RightButton" then return end
    local slot = unlockOffer()
    if not slot then return end
    ns.IconWindow.Open(slot, ns.IconWindow.Reserved(slot), confirmUnlock)
end

function Rail.Create(parent)
    if frame then return frame end

    frame = CreateFrame("Frame", nil, parent)
    frame:SetWidth(railWidth())
    frame:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    frame:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 0)

    addRow = makeRow()
    addRow.plus = addRow:CreateTexture(nil, "OVERLAY")
    EbonAPI.Bricks.glyph(addRow.plus, "plus")
    addRow.plus:SetVertexColor(GOLD_R, GOLD_G, GOLD_B, 1)
    addRow.plus:SetWidth(BASE_SIZE * PLUS_SHARE)
    addRow.plus:SetHeight(BASE_SIZE * PLUS_SHARE)
    addRow.plus:SetPoint("CENTER", addRow.kitDisc, "CENTER", 0, 0)
    addRow.spec.onClick = onAddClick

    frame:SetScript("OnSizeChanged", dirty)
    frame:SetScript("OnShow", paint)

    if not subscribed then
        subscribed = true
        ns.api:On("SERVER_BUILDS", Rail.Refresh)
        ns.api:On("SERVER_BUILD_ACTIVE", Rail.Refresh)
        ns.api:On("SERVER_PERKS", onPerks)
    end

    Rail.Refresh()
    return frame
end
