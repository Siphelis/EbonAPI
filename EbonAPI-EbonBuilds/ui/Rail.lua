local _, ns = ...

local L = ns.L
local K = ns.K
local floor, ceil, min, max = math.floor, math.ceil, math.min, math.max
local format, concat = string.format, table.concat
local tonumber, tostring = tonumber, tostring
local GetSpellInfo = GetSpellInfo
local GameTooltip = GameTooltip

local Rail = {}
ns.Rail = Rail

ns.Domain("rail")

local BASE_SIZE = 60
local MAX_SCALE = 0.9
local MIN_SCALE = 0.5
local ROW_GAP = 2
local RESET_ICON = "Interface\\Icons\\Achievement_BG_returnXflags_def_WSG"
local ORB_ICON = "Interface\\Icons\\INV_Enchant_VoidSphere"
local ARROW_ICON = "Interface\\ChatFrame\\ChatFrameExpandArrow"
local PLUS_SHARE = 0.5
local ROWS_TOP = 4
local MARK_SIZE = 10
local TILE_GAP = 2
local TILE_MARGIN = 6
local GRID_ROWS = 5
local GRID_COLUMNS = 4
local COST_WIDTH = 170
local TILE_MAX = 48
local GOLD_R, GOLD_G, GOLD_B = 1, 0.82, 0

local frame
local addRow
local rows = {}
local live = {}
local subscribed = false
local resetOptions
local resetKey
local resetSubscribed = false

local function SKIP() end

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

local function showTip(self)
    if not self.tipText then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(self.tipText, 1, 1, 1)
    if self.hintText then
        GameTooltip:AddLine(self.hintText)
    end
    GameTooltip:Show()
end

local function hideTip()
    GameTooltip:Hide()
end

local function collectLive()
    wipe(live)
    local sorted = EbonAPI.State.sortedBuilds()
    for i = 1, #sorted do
        if sorted[i].kind == "live" then
            live[#live + 1] = sorted[i]
        end
    end
    return live
end

local function slotName(slot)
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
    disc:HookScript("OnEnter", showTip)
    disc:HookScript("OnLeave", hideTip)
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

local function paint()
    local active = activeSlot()
    local preview = shownSlot(active)
    local builds = collectLive()
    local count = #builds + 1
    local room = frame:GetHeight() - ROWS_TOP
    local scale = min(MAX_SCALE, max(MIN_SCALE, (room / count - ROW_GAP) / BASE_SIZE))
    local pitch = BASE_SIZE * scale + ROW_GAP

    local shown = 0
    for i = 1, #builds do
        local build = builds[i]
        local slot = tonumber(build.slot)
        local row = rows[i]
        if not row then
            row = makeRow()
            row.spec.onClick = function(_, mouse)
                if mouse == "RightButton" then
                    ns.IconWindow.Open(row.slot, row.buildName)
                else
                    choose(row.slot)
                end
            end
            rows[i] = row
        end
        local name = buildName(build)
        row.slot = slot
        row.tipText = name
        row.hintText = L.RAIL_ICON_HINT
        row.buildName = name
        row.spec.icon = ns.IconWindow.Get(slot, name)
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

    addRow.spec.icon = nil
    addRow.spec.initials = ""
    addRow.spec.color = emptyColor
    addRow.tipText = L.RAIL_NEW_BUILD
    addRow.hintText = L.RAIL_NEW_BUILD_TIP
    place(addRow, count, scale, pitch)
    addRow:SetState("idle")
    addRow.mark:Hide()
end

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

function Rail.DisplayedName()
    local slot = previewSlot() or activeSlot()
    if not slot then return nil end
    return slotName(slot)
end

function Rail.CanActivate()
    local slot = previewSlot()
    return slot ~= nil and slot ~= activeSlot()
end

local activating

local function acceptActivate()
    EbonAPI.Actions.ActivatePerkLoadout(activating)
end

function Rail.Activate()
    if not Rail.CanActivate() then return end
    activating = previewSlot()
    ns.api:Dialog({
        text = format(L.RAIL_ACTIVATE_CONFIRM, slotName(activating)),
        acceptKey = "RAIL_ACTIVATE",
        cancelKey = "CANCEL",
        onAccept = acceptActivate,
    })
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

local function echoColumn(row, width, title, list)
    local column = row:Add("bar", { layout = "VERTICAL", width = width, spacing = 2 })
    local head = column:Add("bar", { layout = "NONE", width = width, height = 20 })
    local label = head:Add("text", { text = title, color = "muted", width = width })
    label:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", 0, 0)
    local count = head:Add("text", { text = tostring(#list), size = "large", color = "heading", width = 60 })
    count:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", ceil(label.text:GetStringWidth() or 0) + 6, 0)
    local side = floor((width - 40 - (GRID_COLUMNS - 1) * TILE_GAP) / GRID_COLUMNS)
    side = min(TILE_MAX, max(20, side))
    local grid = column:Add("group", {
        width = width,
        height = GRID_ROWS * (side + TILE_GAP) + 24,
        scroll = "VERTICAL",
        layout = "FLOW",
        spacing = TILE_GAP,
    })
    for i = 1, #list do
        local spellId = list[i]
        local name, _, icon = GetSpellInfo(spellId)
        local quality = echoQuality(spellId)
        local tile = grid:Add("echoTile", {
            icon = icon or K.UNKNOWN_ICON,
            quality = quality and quality.index + 1 or nil,
            width = side,
            size = side - TILE_MARGIN,
            tipTitle = echoTitle(spellId, name, quality),
            tipFill = echoTip(spellId),
        })
        tile:SetWidth(side)
        tile:SetHeight(side)
        tile.SetWidth = SKIP
        tile.SetHeight = SKIP
    end
    grid.spec.height = (grid.kitChrome or 0) + 2 * (grid.kitPad or 0) + GRID_ROWS * side + (GRID_ROWS - 1) * TILE_GAP
    grid:SetHeight(grid.spec.height)
    if EbonAPI.Kit.relayout then
        EbonAPI.Kit.relayout(grid, true)
    end
    return column
end

local function identityHead(box, name, icon, reserve)
    local inner = box.kitInner
    local head = box:Add("bar", { layout = "NONE", width = inner, height = BASE_SIZE })
    local disc = head:Add("railDisc", {
        icon = icon,
        classColor = classColor(),
        width = BASE_SIZE,
    })
    disc:SetState("idle")
    local headHeight = max(BASE_SIZE, disc:GetHeight() or 0)
    head.spec.height = headHeight
    head:SetHeight(headHeight)
    disc:SetPoint("TOPLEFT", head, "TOPLEFT", 0, 0)
    local title = head:Add("text", { text = name, size = "large", width = inner - BASE_SIZE - 12 - reserve })
    title:SetPoint("LEFT", disc.kitDisc, "RIGHT", 12, 0)
    return head
end

local function planKey(plan)
    if not plan then return "none" end
    return concat(plan.forget, ",") .. "|" .. concat(plan.keep, ",") .. "|" .. plan.cost .. "|" .. plan.orbs
end

local function acceptReset()
    local ok, reason = ns.Reset.Run()
    if not ok then
        ns.api:Notify(format(L.RESET_FAILED, tostring(reason)))
    end
end

local function showReset(plan)
    local slot = previewSlot() or activeSlot()
    local name, icon
    if slot == nil then
        name, icon = L.RAIL_FREE, K.UNKNOWN_ICON
    else
        name = slotName(slot)
        icon = ns.IconWindow.Get(slot, name) or K.UNKNOWN_ICON
    end
    local valid = plan ~= nil and plan.cost > 0 and plan.enough

    ns.api:Dialog({
        titleKey = "RESET_TITLE",
        acceptKey = "RESET_CONFIRM",
        cancelKey = "RESET_CANCEL",
        content = function(box)
            local inner = box.kitInner
            local head = identityHead(box, name, icon, COST_WIDTH)
            if not plan then
                box:Add("status", { text = format(L.RESET_FAILED, "UNKNOWN"), color = "danger" })
                return
            end
            if plan.cost == 0 then
                box:Add("status", { text = L.RESET_EMPTY, color = "caution" })
            elseif not plan.enough then
                box:Add("status", { text = format(L.RESET_SHORT, plan.cost - plan.orbs), color = "danger" })
            end
            local cost = head:Add("bar", { layout = "HORIZONTAL", width = COST_WIDTH })
            cost:SetPoint("RIGHT", head, "RIGHT", 0, 0)
            local orbSize = floor(BASE_SIZE / 2)
            local linesWidth = COST_WIDTH - orbSize - 6
            cost:Add("icon", { icon = ORB_ICON, width = orbSize, size = orbSize })
            local lines = cost:Add("bar", { layout = "VERTICAL", width = linesWidth, spacing = 0 })
            lines:Add("text", {
                text = format(L.RESET_COST, plan.cost),
                size = "large",
                color = "heading",
                width = linesWidth,
            })
            local balance = lines:Add("bar", { layout = "NONE", width = linesWidth, height = 16 })
            local before = balance:Add("text", { text = tostring(plan.orbs), color = "muted", width = 56 })
            before:SetPoint("LEFT", balance, "LEFT", 0, 0)
            local arrowX = ceil(before.text:GetStringWidth() or 0) + 4
            local arrow = balance:Add("icon", { icon = ARROW_ICON, width = 16, size = 16 })
            arrow:SetPoint("LEFT", balance, "LEFT", arrowX, 0)
            local after = balance:Add("text", { text = tostring(plan.orbs - plan.cost), color = "muted", width = 56 })
            after:SetPoint("LEFT", balance, "LEFT", arrowX + 16 + 4, 0)
            local columns = box:Add("bar", { layout = "HORIZONTAL", width = inner })
            local half = (inner - 12) / 2
            echoColumn(columns, half, L.RESET_FORGET, plan.forget)
            echoColumn(columns, half, L.RESET_KEEP, plan.keep or {})
        end,
        onAccept = acceptReset,
    })

    local dialog = EbonAPI.Kit.dialog()
    resetOptions = dialog and dialog.options
    resetKey = planKey(plan)
    if dialog and dialog.accept and not valid then
        dialog.accept:SetDisabledState(true)
    end
end

local function refreshReset()
    local dialog = EbonAPI.Kit.dialog()
    if not resetOptions or not dialog or dialog.options ~= resetOptions then return end
    local plan = ns.Reset.Plan()
    if planKey(plan) == resetKey then return end
    showReset(plan)
end

function Rail.OpenReset()
    if not resetSubscribed then
        resetSubscribed = true
        ns.api:On("SERVER_PERKS", refreshReset)
        ns.api:On("SERVER_ORBS", refreshReset)
        ns.Watch("target", refreshReset)
        ns.Watch("wishes", refreshReset)
        ns.Watch("builds", refreshReset)
        ns.Watch("active", refreshReset)
    end
    showReset(ns.Reset.Plan())
end

function Rail.ResetIcon()
    return RESET_ICON
end

local function requestLoadouts()
    local request = EbonAPI.Actions.RequestPerkLoadouts
    if request then request() end
end

local function onPerks()
    if frame and frame:IsVisible() then
        ns.api:After("rail-loadouts", 2, requestLoadouts)
    end
end

local function onAddClick(_, mouse)
    if mouse ~= "RightButton" then
        ns.NewBuildWindow.Open(nil)
    end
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
