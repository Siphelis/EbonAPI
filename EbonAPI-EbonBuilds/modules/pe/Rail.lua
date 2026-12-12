EbonBuilds = EbonBuilds or {}
EbonBuilds.Pe = EbonBuilds.Pe or {}
EbonBuilds.Pe.Rail = EbonBuilds.Pe.Rail or {}

local Rail = EbonBuilds.Pe.Rail

local SOLID = "Interface\\Buttons\\WHITE8X8"
local BASE_SIZE = 60
local MAX_SCALE = 0.9
local MIN_SCALE = 0.5
local ROW_GAP = 2
local RESET_ICON = "Interface\\Icons\\Achievement_BG_returnXflags_def_WSG"
local PLUS_SHARE = 0.5
local ROWS_TOP = 4
local MARK_SIZE = 10
local GOLD = { 1, 0.82, 0, 1 }

local frame
local addRow
local rows = {}
local listeners = {}
local subscribed = false
local stale = false

local function railWidth()
    local Shell = EbonBuilds.Pe.Shell
    return Shell and Shell.RailWidth and Shell.RailWidth() or 70
end

local function pilot()
    local api = EbonAPI and EbonAPI.JournalPilot
    if api and api.SetPreview and api.GetPreview then
        return api
    end
    return nil
end

local function liveBuilds()
    local live = {}
    local sorted = EbonAPI and EbonAPI.State and EbonAPI.State.sortedBuilds and EbonAPI.State.sortedBuilds() or {}
    for i = 1, #sorted do
        if sorted[i].kind == "live" then
            live[#live + 1] = sorted[i]
        end
    end
    return live
end

local function activeSlot()
    local _, slot = EbonAPI.State.activeBuild()
    return slot
end

local function previewSlot()
    local api = pilot()
    return api and tonumber(api.GetPreview()) or nil
end

local function buildName(build)
    local name = tostring(build.name or "")
    if name == "" then
        return string.format(EbonBuilds.L.SHARE_SLOT_NAME, tonumber(build.slot) or 0)
    end
    return name
end

local function classColor()
    local _, token = UnitClass("player")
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

local function findBuild(slot)
    local builds = liveBuilds()
    for i = 1, #builds do
        if tonumber(builds[i].slot) == slot then
            return builds[i]
        end
    end
    return nil
end

local function slotName(slot)
    local build = findBuild(slot)
    if build then
        return buildName(build)
    end
    return string.format(EbonBuilds.L.SHARE_SLOT_NAME, slot)
end

local function notify()
    for i = 1, #listeners do
        listeners[i]()
    end
end

local function choose(slot)
    local api = pilot()
    if api then
        if slot == previewSlot() then
            slot = activeSlot()
        end
        api.SetPreview(slot)
    end
    Rail.Refresh()
end

local function shownSlot(active)
    local api = pilot()
    local preview = previewSlot()
    if preview == nil and active ~= nil and api and api.GetPreviewBuild() == nil then
        api.SetPreview(active)
        preview = previewSlot()
    end
    return preview
end

local function emptyColor()
    local value = EbonAPI.Skins.value("widgets.railDisc.empty")
    return { EbonAPI.Palette.unpackColor(math.floor(tonumber(value) or 0)) }
end

local function makeRow()
    local disc = EbonBuilds.api:Create("railDisc", frame, {
        classColor = classColor(),
        initials = "",
    })
    disc:HookScript("OnEnter", function() showTip(disc) end)
    disc:HookScript("OnLeave", hideTip)
    disc.mark = disc:CreateTexture(nil, "OVERLAY")
    disc.mark:SetTexture(SOLID)
    disc.mark:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], GOLD[4])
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

local function layout(count)
    local room = frame:GetHeight() - ROWS_TOP
    local scale = (room / count - ROW_GAP) / BASE_SIZE
    scale = math.min(MAX_SCALE, math.max(MIN_SCALE, scale))
    return scale, BASE_SIZE * scale + ROW_GAP
end

local function paint(active, preview)
    local builds = liveBuilds()
    local scale, pitch = layout(#builds + 1)

    local shown = 0
    for i = 1, #builds do
        local build = builds[i]
        local slot = tonumber(build.slot)
        local row = rows[i]
        if not row then
            row = makeRow()
            row.spec.onClick = function(mouse)
                if mouse == "RightButton" then
                    EbonBuilds.Pe.IconWindow.Open(row.slot, row.buildName)
                else
                    choose(row.slot)
                end
            end
            rows[i] = row
        end
        local name = buildName(build)
        row.slot = slot
        row.tipText = name
        row.hintText = EbonBuilds.L.RAIL_ICON_HINT
        row.buildName = name
        row.spec.icon = EbonBuilds.Pe.IconWindow.Get(slot, name)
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

    if addRow then
        addRow.spec.icon = nil
        addRow.spec.initials = ""
        addRow.spec.color = emptyColor
        addRow.tipText = EbonBuilds.L.RAIL_NEW_BUILD
        addRow.hintText = EbonBuilds.L.RAIL_NEW_BUILD_TIP
        place(addRow, #builds + 1, scale, pitch)
        addRow:SetState("idle")
        addRow.mark:Hide()
    end
end

function Rail.Refresh()
    if frame and addRow then
        local active = activeSlot()
        local preview = shownSlot(active)
        if frame:IsVisible() then
            stale = false
            paint(active, preview)
        else
            stale = true
        end
    end
    notify()
end

function Rail.OnChange(fn)
    listeners[#listeners + 1] = fn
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

local function activate(slot)
    local perks = EbonAPI.Ebonhold and EbonAPI.Ebonhold.Service and EbonAPI.Ebonhold.Service("PerkService")
    if perks and type(perks.ActivateServerBuildSlot) == "function" then
        return perks.ActivateServerBuildSlot(slot)
    end
    return EbonBuilds.api:SendServer(EbonAPI.CS.REQUEST_PERK_LOADOUT_ACTIVATE, tostring(slot))
end

function Rail.Activate()
    if not Rail.CanActivate() then return end
    local slot = previewSlot()
    EbonBuilds.api:Dialog({
        text = string.format(EbonBuilds.L.RAIL_ACTIVATE_CONFIRM, slotName(slot)),
        acceptKey = "RAIL_ACTIVATE",
        cancelKey = "CANCEL",
        onAccept = function()
            activate(slot)
        end,
    })
end

local ORB_ICON = "Interface\\Icons\\INV_Enchant_VoidSphere"
local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local ARROW_ICON = "Interface\\ChatFrame\\ChatFrameExpandArrow"
local TILE_GAP = 2
local TILE_MARGIN = 6
local function SKIP() end
local GRID_ROWS = 5
local COST_WIDTH = 170
local GRID_COLUMNS = 4
local TILE_MAX = 48

local function railIdentity(slot)
    if slot == nil then
        return { slot = nil, name = EbonBuilds.L.RAIL_FREE, initials = EbonBuilds.L.RAIL_FREE_SHORT, icon = FALLBACK_ICON }
    end
    local name = slotName(slot)
    return {
        slot = slot,
        name = name,
        initials = string.upper(string.sub(name, 1, 2)),
        icon = EbonBuilds.Pe.IconWindow.Get(slot, name) or FALLBACK_ICON,
    }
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

local function echoTip(spellId)
    return function(lines)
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
            lines:Add(string.format(EbonBuilds.L["prio.tip.maxstack"], maxStack), "muted")
        end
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
    count:SetPoint("BOTTOMLEFT", head, "BOTTOMLEFT", math.ceil(label.text:GetStringWidth() or 0) + 6, 0)
    local side = math.floor((width - 40 - (GRID_COLUMNS - 1) * TILE_GAP) / GRID_COLUMNS)
    side = math.min(TILE_MAX, math.max(20, side))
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
            icon = icon or FALLBACK_ICON,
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

local function identityHead(box, who, reserve)
    local inner = box.kitInner
    local head = box:Add("bar", { layout = "NONE", width = inner, height = BASE_SIZE })
    local disc = head:Add("railDisc", {
        icon = who.icon,
        classColor = classColor(),
        width = BASE_SIZE,
    })
    disc:SetState("idle")
    local headHeight = math.max(BASE_SIZE, disc:GetHeight() or 0)
    head.spec.height = headHeight
    head:SetHeight(headHeight)
    disc:SetPoint("TOPLEFT", head, "TOPLEFT", 0, 0)
    local name = head:Add("text", { text = who.name, size = "large", width = inner - BASE_SIZE - 12 - (reserve or 0) })
    name:SetPoint("LEFT", disc.kitDisc, "RIGHT", 12, 0)
    return head
end

local resetOptions
local resetKey
local resetSubscribed = false

local function planKey(plan)
    if not plan then return "none" end
    return table.concat(plan.forget, ",") .. "|" .. table.concat(plan.keep, ",") .. "|" .. plan.cost .. "|" .. plan.orbs
end

local function showReset(plan)
    local L = EbonBuilds.L
    local who = railIdentity(previewSlot() or activeSlot())
    local valid = plan ~= nil and plan.cost > 0 and plan.enough

    EbonBuilds.api:Dialog({
        titleKey = "RESET_TITLE",
        acceptKey = "RESET_CONFIRM",
        cancelKey = "RESET_CANCEL",
        content = function(box)
            local inner = box.kitInner
            local head = identityHead(box, who, COST_WIDTH)
            if not plan then
                box:Add("status", { text = string.format(L.RESET_FAILED, "UNKNOWN"), color = "danger" })
                return
            end
            if plan.cost == 0 then
                box:Add("status", { text = L.RESET_EMPTY, color = "caution" })
            elseif not plan.enough then
                box:Add("status", { text = string.format(L.RESET_SHORT, plan.cost - plan.orbs), color = "danger" })
            end
            local cost = head:Add("bar", { layout = "HORIZONTAL", width = COST_WIDTH })
            cost:SetPoint("RIGHT", head, "RIGHT", 0, 0)
            local orbSize = math.floor(BASE_SIZE / 2)
            local linesWidth = COST_WIDTH - orbSize - 6
            cost:Add("icon", { icon = ORB_ICON, width = orbSize, size = orbSize })
            local lines = cost:Add("bar", { layout = "VERTICAL", width = linesWidth, spacing = 0 })
            lines:Add("text", {
                text = string.format(L.RESET_COST, plan.cost),
                size = "large",
                color = "heading",
                width = linesWidth,
            })
            local balance = lines:Add("bar", { layout = "NONE", width = linesWidth, height = 16 })
            local before = balance:Add("text", { text = tostring(plan.orbs), color = "muted", width = 56 })
            before:SetPoint("LEFT", balance, "LEFT", 0, 0)
            local arrowX = math.ceil(before.text:GetStringWidth() or 0) + 4
            local arrow = balance:Add("icon", { icon = ARROW_ICON, width = 16, size = 16 })
            arrow:SetPoint("LEFT", balance, "LEFT", arrowX, 0)
            local after = balance:Add("text", { text = tostring(plan.orbs - plan.cost), color = "muted", width = 56 })
            after:SetPoint("LEFT", balance, "LEFT", arrowX + 16 + 4, 0)
            local columns = box:Add("bar", { layout = "HORIZONTAL", width = inner })
            local half = (inner - 12) / 2
            echoColumn(columns, half, L.RESET_FORGET, plan.forget)
            echoColumn(columns, half, L.RESET_KEEP, plan.keep or {})
        end,
        onAccept = function()
            local ok, reason = EbonBuilds.Reset.Run()
            if not ok then
                EbonBuilds.api:Notify(string.format(L.RESET_FAILED, tostring(reason)))
            end
        end,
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
    local plan = EbonBuilds.Reset and EbonBuilds.Reset.Plan()
    if planKey(plan) == resetKey then return end
    showReset(plan)
end

local function openReset()
    if not resetSubscribed then
        resetSubscribed = true
        EbonBuilds.api:On("SERVER_PERKS", refreshReset)
        EbonBuilds.api:On("SERVER_ORBS", refreshReset)
        EbonBuilds.Target.OnChanged(refreshReset)
        EbonBuilds.Reroll.OnWishChange(refreshReset)
    end
    showReset(EbonBuilds.Reset and EbonBuilds.Reset.Plan())
end

function Rail.ResetIcon()
    return RESET_ICON
end

function Rail.OpenReset()
    openReset()
end


function Rail.Create(parent)
    if frame then return frame end
    local width = railWidth()

    frame = CreateFrame("Frame", nil, parent)
    frame:SetWidth(width)
    frame:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    frame:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 0)

    frame:SetScript("OnSizeChanged", function()
        Rail.Refresh()
    end)
    frame:SetScript("OnShow", function()
        if stale then
            Rail.Refresh()
        end
    end)

    addRow = makeRow()
    addRow.plus = addRow:CreateTexture(nil, "OVERLAY")
    EbonAPI.Bricks.glyph(addRow.plus, "plus")
    addRow.plus:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], GOLD[4])
    addRow.plus:SetWidth(BASE_SIZE * PLUS_SHARE)
    addRow.plus:SetHeight(BASE_SIZE * PLUS_SHARE)
    addRow.plus:SetPoint("CENTER", addRow.kitDisc, "CENTER", 0, 0)
    addRow.spec.onClick = function(mouse)
        if mouse ~= "RightButton" then
            EbonBuilds.Pe.NewBuildWindow.Open(nil)
        end
    end

    if not subscribed then
        subscribed = true
        EbonBuilds.api:On("SERVER_BUILDS", Rail.Refresh)
        EbonBuilds.api:On("SERVER_BUILD_ACTIVE", Rail.Refresh)
        EbonBuilds.api:On("SERVER_PERKS", function()
            local request = EbonAPI.Actions.RequestPerkLoadouts
            if request and frame and frame:IsVisible() then
                EbonBuilds.api:After("rail-loadouts", 2, request)
            end
        end)
    end

    Rail.Refresh()
    return frame
end
