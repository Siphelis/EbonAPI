local _, ns = ...

local L = ns.L
local EbonAPI = EbonAPI
local GetSpellInfo, wipe = GetSpellInfo, wipe
local format = string.format
local max, min, ceil = math.max, math.min, math.ceil
local sort = table.sort

local Hunt = ns.Hunt
local Wishes = ns.Wishes

local HuntWindow = {}
ns.HuntWindow = HuntWindow

ns.api:DB({ character = { huntCompact = false } })

local FALLBACK_ICON = ns.K.UNKNOWN_ICON
local RULE_TEXTURE = ns.K.SOLID
local PAD = 18
local RANGE_INSET = 16
local BUTTON_MIN = 110
local FOOTER_GAP = 8
local ENTRY_GAP = 8
local ORB_SIZE = 30
local ARROW_SIZE = 16
local BUILD_COLUMNS = 5
local BUILD_ROWS = 5
local COLUMN_GAP = 16
local SCROLL_ROOM = 40
local ASK = "HuntWindow.ask"
local ASK_DELAY = 0.05
local BALANCE_WIDTH = 140
local BALANCE_HEIGHT = 22
local WANTED_TITLE_WIDTH = 72
local NOT_REFRESHED = { root = true, range = true, rangeHold = true, costRange = true, costHold = true, buildGrid = true }
local CONFIG = {
    large = { inner = 250, side = 60, margin = 6, buildSide = 60, buildMargin = 6, buildGap = 2 },
    compact = { inner = 264, side = 36, margin = 4, buildSide = 21, buildMargin = 2, buildGap = 1 },
}

local frame, view
local views = {}
local wantedList = {}
local drawList = {}
local buildList, buildPool, buildCount = {}, {}, 0
local lockedSet, seenSet = {}, {}
local asking = false

local function modeOf(st)
    if st.active then return "running" end
    if st.endReason then return "ended" end
    return "ready"
end

local function statusText()
    local st = Hunt.State()
    if st.active then return Hunt.Waiting() and L.HUNT_WAITING or L.HUNT_RUNNING end
    local wanted = Hunt.Wanted()
    if st.endReason then
        local text = L[st.endReason] or st.endReason
        if st.endArg then text = format(text, st.endArg) end
        local blocked = Hunt.Blocked()
        if blocked and wanted > 0 then return text .. "\n" .. blocked end
        return text
    end
    if wanted == 0 then return L.HUNT_STATE_NONE end
    return Hunt.Blocked() or L.HUNT_STATE_READY_BODY
end

local function bigText()
    local remaining = Hunt.Remaining()
    return format(remaining == 1 and L.HUNT_SPEND_ONE or L.HUNT_SPEND_MANY, EbonAPI.Format.number(remaining))
end

local function bigTextCompact()
    return ns.Widgets.OrbText(Hunt.Remaining())
end

local function orbsText()
    local spent = Hunt.Spent()
    return format(L.HUNT_PROGRESS_ORBS, spent, spent + Hunt.Remaining(), Hunt.Reserve(), Hunt.Cost())
end

local function drawsLine()
    local planned = Hunt.DrawsPlanned()
    local one = planned == 1
    local text
    if view.compact then
        text = one and L.HUNT_DRAWS_SHORT_ONE or L.HUNT_DRAWS_SHORT_MANY
    else
        text = one and L.HUNT_DRAWS_ONE or L.HUNT_DRAWS_MANY
    end
    return format(text, planned, ns.Widgets.OrbText(Hunt.Cost()))
end

local function buttonText()
    return Hunt.State().active and L.HUNT_STOP_BTN or L.HUNT_START_BTN
end

local function reserveText()
    return tostring(Hunt.Reserve())
end

local function afterText()
    return tostring(max(0, Hunt.Reserve() - Hunt.Remaining()))
end

local function buildCountText()
    local owned = EbonAPI.State.GetOwned()
    return format(L.HUNT_BUILD_COUNT, owned and owned.perks and #owned.perks or 0)
end

local function setBudget(_, value)
    Hunt.SetBudget(value)
end

local function setCost(_, value)
    Hunt.SetCost(value)
end

local function skinned()
    local mark = EbonAPI.EchoMark
    return mark and mark.available and mark.available() and true or false
end

local function mark(tile, skin, role)
    local echoMark = EbonAPI.EchoMark
    if skin and role then
        echoMark.attach(tile, tile.icon, tile.icon:GetWidth(), tile.icon)
        echoMark.set(tile, role)
        tile._marked = true
    elseif tile._marked then
        echoMark.set(tile, nil)
        tile._marked = nil
    end
end

local function slot(list, i)
    local entry = list[i]
    if not entry then
        entry = {}
        list[i] = entry
    end
    return entry
end

local function onEntryClick(self, mouse)
    if mouse == "RightButton" and self._row and not Hunt.State().active then
        ns.HuntButtons.OpenFloorMenu(self._row)
    end
end

function HuntWindow.EchoTip(lines, id)
    ns.Rail.EchoTip(id)(lines)
    local stars = ns.Rating.Stars(id)
    if not stars then return end
    lines:Add(" ")
    lines:Add(format(L.CHOICES_NOTE, ns.Stars.Text(stars)), "title")
end

local function newEntry(row, wanted)
    local cfg = view.cfg
    local tile
    tile = ns.Widgets.EchoTile(row, {
        icon = FALLBACK_ICON,
        width = cfg.side,
        size = cfg.side - cfg.margin,
        onClick = onEntryClick,
        tipFill = function(lines)
            local id = tile._spellId
            if not id then return end
            HuntWindow.EchoTip(lines, id)
            local entryRow = tile._row
            if entryRow then
                if wanted and entryRow.floor ~= entryRow.qualities[1] then
                    lines:Add(" ")
                    lines:Add(format(L.RARITY_MIN, Hunt.QualityName(entryRow.floor)), "muted")
                end
                lines:Add(L.HUNT_FLOOR_HINT, "muted")
            end
        end,
    })
    return tile
end

local function fill(row, pool, list, n, wanted)
    local changed = false
    local rail = ns.Rail
    local skin = skinned()
    local quality = EbonAPI.ClientData.Quality
    for i = 1, n do
        local entry = list[i]
        local tile = pool[i]
        if not tile then
            tile = newEntry(row, wanted)
            pool[i] = tile
            changed = true
        end
        if not tile:IsShown() then
            tile:Show()
            changed = true
        end
        local id = entry.spellId
        local name, _, icon = GetSpellInfo(id)
        local card = quality(entry.quality) or rail.EchoQuality(id)
        local index = card and card.index
        if not tile._set or tile._id ~= id or tile._icon ~= icon or tile._found ~= entry.found
            or tile._sacrificed ~= entry.sacrificed or tile._index ~= index or tile._skin ~= skin then
            tile._set, tile._id, tile._icon, tile._found = true, id, icon, entry.found
            tile._sacrificed, tile._index, tile._skin = entry.sacrificed, index, skin
            tile:SetData({
                icon = icon or FALLBACK_ICON,
                quality = index and index + 1 or nil,
                tipTitle = rail.EchoTitle(id, name, card),
                ring = wanted,
                selected = entry.found == true,
            })
            tile:SetState(entry.sacrificed and "dim" or "normal")
        end
        tile._spellId, tile._row = id, entry.row
    end
    for i = n + 1, #pool do
        local tile = pool[i]
        if tile:IsShown() then
            tile._set = nil
            tile:Hide()
            changed = true
        end
    end
    if changed then row:Layout() end
end

local function byBuild(a, b)
    if a.locked ~= b.locked then return a.locked end
    if a.rank ~= b.rank then return a.rank > b.rank end
    return a.spellId < b.spellId
end

local function collectBuild()
    local n = 0
    local owned = EbonAPI.State.GetOwned()
    local perks = owned and owned.perks
    if perks then
        wipe(lockedSet)
        wipe(seenSet)
        local lockedState = EbonAPI.State.GetLocked()
        local lockedPerks = lockedState and lockedState.perks
        if lockedPerks then
            for i = 1, #lockedPerks do
                local id = lockedPerks[i].spellId
                if id then lockedSet[id] = true end
            end
        end
        local rail = ns.Rail
        for i = 1, #perks do
            local id = perks[i].spellId
            if id and not seenSet[id] then
                seenSet[id] = true
                n = n + 1
                local entry = slot(buildPool, n)
                local card = rail.EchoQuality(id)
                entry.spellId = id
                entry.locked = lockedSet[id] == true
                entry.can = Hunt.CanSacrifice(id) and not entry.locked
                entry.rank = card and card.index or 0
                buildList[n] = entry
            end
        end
    end
    for i = n + 1, buildCount do buildList[i] = nil end
    buildCount = n
    sort(buildList, byBuild)
    return n
end

local function onPick(self, button)
    if button ~= "LeftButton" or ns.EchoUpgrade.Took(self) then return end
    local st = Hunt.State()
    if st.active then return end
    local id = self._spellId
    if not id or not self._can then return end
    if st.pickId == id then
        Hunt.SetSacrifice(nil)
    else
        Hunt.SetSacrifice(id)
    end
end

local function newBuildTile()
    local tile
    tile = ns.Widgets.EchoTile(view.parts.buildGrid, {
        icon = FALLBACK_ICON,
        width = view.cfg.buildSide,
        size = view.cfg.buildSide - view.cfg.buildMargin,
        onClick = onPick,
        tipFill = function(lines)
            local id = tile._spellId
            if not id then return end
            HuntWindow.EchoTip(lines, id)
            local upgrade = ns.EchoUpgrade.Line(id)
            if upgrade or not tile._can then lines:Add(" ") end
            if upgrade then lines:Add(upgrade, "text", true) end
            if not tile._can then lines:Add(L.HUNT_PICK_LOCKED, "muted", true) end
        end,
    })
    ns.EchoUpgrade.Bind(tile, function() return tile._spellId end)
    return tile
end

local function fillBuild()
    local rail = ns.Rail
    local n = collectBuild()
    local pick = Hunt.State().pickId
    local skin = skinned()
    local v = view
    local ids, cans = v.buildIds, v.buildCans
    local same = v.buildCount == n and v.buildPick == pick and v.buildSkin == skin
    if same then
        for i = 1, n do
            local entry = buildList[i]
            if ids[i] ~= entry.spellId or cans[i] ~= entry.can then
                same = false
                break
            end
        end
    end
    if same then return end
    v.buildCount, v.buildPick, v.buildSkin = n, pick, skin
    local tiles = v.buildTiles
    for i = 1, n do
        local entry = buildList[i]
        ids[i], cans[i] = entry.spellId, entry.can
        local tile = tiles[i]
        if not tile then
            tile = newBuildTile()
            tiles[i] = tile
        end
        local id = entry.spellId
        local name, _, icon = GetSpellInfo(id)
        local card = rail.EchoQuality(id)
        local chosen = pick == id
        tile._spellId, tile._can = id, entry.can
        tile:SetData({
            icon = icon or FALLBACK_ICON,
            quality = card and card.index + 1 or nil,
            tipTitle = rail.EchoTitle(id, name, card),
            selected = chosen and not skin,
        })
        tile:SetState(entry.can and "normal" or "dim")
        mark(tile, skin, chosen and Hunt.RoleOf(id) or nil)
        tile:Show()
    end
    for i = n + 1, #tiles do
        local tile = tiles[i]
        mark(tile, false, nil)
        tile:Hide()
    end
    EbonAPI.Kit.relayout(v.parts.buildGrid, true)
end

local function placeBalance()
    local parts = view.parts
    local gap = 4
    local width = ceil(parts.before.text:GetStringWidth() or 0)
    view.arrow:ClearAllPoints()
    view.arrow:SetPoint("LEFT", parts.balance, "LEFT", width + gap, 0)
    parts.after:ClearAllPoints()
    parts.after:SetPoint("LEFT", parts.balance, "LEFT", width + gap + ARROW_SIZE + gap, 0)
end

local function rule(parent, width)
    local bar = ns.Widgets.Kit("bar", parent, { layout = "NONE", width = width, height = 1 })
    local line = bar:CreateTexture(nil, "ARTWORK")
    line:SetAllPoints(bar)
    line:SetTexture(RULE_TEXTURE)
    EbonAPI.Palette.paint(line, "SetVertexColor", "borderDim")
    return bar
end

local function buildBalance(parts, parent, width)
    local kit = ns.Widgets.Kit
    parts.balance = kit("bar", parent, { layout = "NONE", width = width, height = ARROW_SIZE })
    parts.before = kit("text", parts.balance, { text = reserveText, color = "muted", width = 56 })
    parts.before:SetPoint("LEFT", parts.balance, "LEFT", 0, 0)
    view.arrow = parts.balance:CreateTexture(nil, "OVERLAY")
    view.arrow:SetTexture(ns.K.ARROW_ICON)
    view.arrow:SetWidth(ARROW_SIZE)
    view.arrow:SetHeight(ARROW_SIZE)
    parts.after = kit("text", parts.balance, { text = afterText, color = "muted", width = 56 })
end

local function buildRange(parts, parent, name, holdName, inner, get, onChange)
    local kit = ns.Widgets.Kit
    local hold = kit("bar", parent, { layout = "NONE", width = inner, height = 56 })
    local range = kit("range", hold, {
        min = 1, max = 2,
        width = inner - RANGE_INSET * 2,
        get = get,
        onChange = onChange,
    })
    range:ClearAllPoints()
    range:SetPoint("TOP", hold, "TOP", 0, 0)
    local height = max(56, ceil(range:GetHeight() or 0))
    hold.spec.height = height
    hold:SetHeight(height)
    parts[name], parts[holdName] = range, hold
end

local function buildFooter(parts, parent, compact, inner)
    local kit = ns.Widgets.Kit
    parts.footer = kit("bar", parent, { layout = "NONE", width = inner, height = 24 })
    parts.draws = kit("text", parts.footer, {
        text = drawsLine,
        color = "muted",
        width = compact and (inner - BUTTON_MIN - FOOTER_GAP) or inner,
    })
    parts.button = kit("button", parts.footer, { text = buttonText, onClick = Hunt.ToggleHunt, minWidth = BUTTON_MIN })
    local buttonHeight = ceil(parts.button:GetHeight() or 0)
    local drawsHeight = ceil(parts.draws:GetHeight() or 0)
    local height = compact and max(drawsHeight, buttonHeight) or drawsHeight + FOOTER_GAP + buttonHeight
    parts.footer.spec.height = height
    parts.footer:SetHeight(height)
    parts.draws:SetPoint(compact and "LEFT" or "TOPLEFT", parts.footer, compact and "LEFT" or "TOPLEFT", 0, 0)
    parts.button:SetPoint("BOTTOMRIGHT", parts.footer, "BOTTOMRIGHT", 0, 0)
end

local function buildState(parts, left, inner)
    local kit = ns.Widgets.Kit
    parts.orbs = kit("text", left, { width = inner, text = orbsText })
    parts.drawTitle = kit("text", left, { key = "HUNT_LAST_DRAW", color = "muted", width = inner })
    parts.draw = kit("bar", left, { layout = "FLOW", width = inner, spacing = ENTRY_GAP })
end

local function buildLayout(compact)
    local kit = ns.Widgets.Kit
    local cfg = compact and CONFIG.compact or CONFIG.large
    local inner = cfg.inner
    local parts = {}
    view = {
        cfg = cfg, parts = parts, compact = compact,
        wanted = {}, draw = {}, buildTiles = {}, buildIds = {}, buildCans = {},
    }
    local left
    if compact then
        parts.root = kit("bar", frame, { layout = "VERTICAL", width = inner })
        left = parts.root
        parts.status = kit("status", left, { text = statusText, width = inner })
        parts.wantedRow = kit("bar", left, { layout = "HORIZONTAL", spacing = ENTRY_GAP })
        parts.wantedTitle = kit("text", parts.wantedRow, { key = "HUNT_RECHERCHE", color = "muted", width = WANTED_TITLE_WIDTH })
        parts.wanted = kit("bar", parts.wantedRow, {
            layout = "FLOW", width = inner - WANTED_TITLE_WIDTH - ENTRY_GAP, spacing = ENTRY_GAP,
        })
        parts.budget = kit("bar", left, { layout = "NONE", width = inner, height = BALANCE_HEIGHT })
        parts.big = kit("text", parts.budget, {
            text = bigTextCompact,
            size = "large", color = "heading", width = inner - BALANCE_WIDTH - ENTRY_GAP,
        })
        parts.big:SetPoint("LEFT", parts.budget, "LEFT", 0, 0)
        buildBalance(parts, parts.budget, BALANCE_WIDTH)
        parts.balance:SetPoint("RIGHT", parts.budget, "RIGHT", 0, 0)
        buildRange(parts, left, "range", "rangeHold", inner, Hunt.Remaining, setBudget)
        parts.costTitle = kit("text", left, { key = "HUNT_ORBS_PER_DRAW", color = "muted", width = inner })
        buildRange(parts, left, "costRange", "costHold", inner, Hunt.Cost, setCost)
        parts.rule1 = rule(left, inner)
        parts.buildTitle = kit("text", left, { text = buildCountText, color = "muted", width = inner })
        parts.buildGrid = kit("bar", left, { layout = "FLOW", width = inner, spacing = cfg.buildGap })
        buildState(parts, left, inner)
        parts.rule2 = rule(left, inner)
        buildFooter(parts, left, true, inner)
        return view
    end
    local textWidth = inner - ORB_SIZE - 6
    parts.root = kit("bar", frame, { layout = "HORIZONTAL", spacing = COLUMN_GAP })
    left = kit("bar", parts.root, { layout = "VERTICAL", width = inner })
    parts.status = kit("status", left, { text = statusText, width = inner })
    parts.wantedTitle = kit("text", left, { key = "HUNT_RECHERCHE", color = "muted", width = inner })
    parts.wanted = kit("bar", left, { layout = "FLOW", width = inner, spacing = ENTRY_GAP })
    parts.rule1 = rule(left, inner)
    parts.budget = kit("bar", left, { layout = "HORIZONTAL", width = inner })
    kit("icon", parts.budget, { icon = ns.K.ORB_ICON, width = ORB_SIZE, size = ORB_SIZE })
    local lines = kit("bar", parts.budget, { layout = "VERTICAL", width = textWidth, spacing = 0 })
    parts.big = kit("text", lines, { text = bigText, size = "large", color = "heading", width = textWidth })
    buildBalance(parts, lines, textWidth)
    buildRange(parts, left, "range", "rangeHold", inner, Hunt.Remaining, setBudget)
    parts.costTitle = kit("text", left, { key = "HUNT_ORBS_PER_DRAW", color = "muted", width = inner })
    buildRange(parts, left, "costRange", "costHold", inner, Hunt.Cost, setCost)
    buildState(parts, left, inner)
    parts.rule2 = rule(left, inner)
    buildFooter(parts, left, false, inner)
    local right = kit("bar", parts.root, { layout = "VERTICAL", spacing = EbonAPI.Skins.value("kit.spacing") })
    local grid = kit("group", right, {
        width = BUILD_COLUMNS * cfg.buildSide,
        height = 100,
        scroll = "VERTICAL",
        layout = "FLOW",
        spacing = cfg.buildGap,
    })
    parts.buildGrid = grid
    grid.box:SetBackdrop(nil)
    local frameHeight = (grid.kitChrome or 0) + 2 * EbonAPI.Skins.value("widgets.group.padding")
    local gridWidth = BUILD_COLUMNS * cfg.buildSide + (BUILD_COLUMNS - 1) * cfg.buildGap + SCROLL_ROOM
    grid.spec.width = gridWidth
    grid.spec.height = frameHeight + BUILD_ROWS * cfg.buildSide + (BUILD_ROWS - 1) * cfg.buildGap
    grid:SetWidth(gridWidth)
    grid:SetHeight(grid.spec.height)
    EbonAPI.Kit.relayout(grid, true)
    return view
end

local function paint()
    local parts = view.parts
    local st = Hunt.State()
    local mode = modeOf(st)
    local idle = mode ~= "running"
    local ready = mode == "ready"
    local reserve = Hunt.Reserve()
    if idle then frame.close:Show() else frame.close:Hide() end
    if idle and not view.compact then frame.headButtons[1]:Show() else frame.headButtons[1]:Hide() end
    if idle and view.compact then frame.headButtons[2]:Show() else frame.headButtons[2]:Hide() end
    frame:kitChain()
    parts.range:SetRange(1, max(2, reserve), 1)
    if not parts.range.dragging then parts.range:SetValue(Hunt.Remaining()) end
    parts.costRange:SetRange(1, max(2, min(100, reserve)), 1)
    if not parts.costRange.dragging then parts.costRange:SetValue(Hunt.Cost()) end
    if ready then
        parts.orbs:Hide()
        parts.drawTitle:Hide()
        parts.draw:Hide()
    else
        parts.orbs:Show()
        parts.drawTitle:Show()
        parts.draw:Show()
    end
    fillBuild()
    local rows = Wishes.Armed()
    local count = #rows
    for i = 1, count do
        local row = rows[i]
        local entry = slot(wantedList, i)
        entry.spellId, entry.quality, entry.row = row.sample, row.floor, row
        entry.found, entry.sacrificed = false, false
    end
    fill(parts.wanted, view.wanted, wantedList, count, true)
    local cards = st.drawCards
    count = cards and #cards or 0
    for i = 1, count do
        local card = cards[i]
        local entry = slot(drawList, i)
        local found = card.spellId == st.foundId
        entry.spellId, entry.quality, entry.row = card.spellId, card.quality, nil
        entry.found = found
        entry.sacrificed = not found and card.spellId == st.sacrificeId
    end
    fill(parts.draw, view.draw, drawList, count, nil)
    for name, part in pairs(parts) do
        if not NOT_REFRESHED[name] then part:Refresh() end
    end
    placeBalance()
end

local function isShown()
    return frame ~= nil and frame:IsShown()
end

local dirty = ns.Painter("HuntWindow.paint", isShown, paint)

local function layout()
    local compact = ns.db.char.huntCompact == true
    local key = compact and "compact" or "large"
    local current = views[key]
    if not current then
        current = buildLayout(compact)
        views[key] = current
    end
    view = current
    for name, other in pairs(views) do
        if name == key then other.parts.root:Show() else other.parts.root:Hide() end
    end
    view.buildCount = nil
    EbonAPI.Kit.relayout(frame, true)
end

local function setCompact(on)
    ns.db.char.huntCompact = on
    layout()
    dirty()
end

local function useCompact()
    setCompact(true)
end

local function useLarge()
    setCompact(false)
end

local function tipCompact(lines)
    lines:Add(L.HUNT_VIEW_COMPACT)
end

local function tipLarge(lines)
    lines:Add(L.HUNT_VIEW_LARGE)
end

local function keep()
    asking = false
end

local function forget()
    asking = false
    Wishes.Clear()
end

local function ask()
    local rows = Wishes.Armed()
    local count, first = #rows, rows[1]
    if count == 0 or isShown() then return end
    ns.api:Dialog({
        text = count == 1 and format(L.HUNT_FORGET_ONE, Hunt.ColoredName(first.sample, first.floor)) or format(L.HUNT_FORGET_MANY, count),
        acceptKey = "HUNT_FORGET",
        cancelKey = "HUNT_KEEP",
        onAccept = forget,
        onCancel = keep,
    })
    asking = true
end

local function onHide()
    if Hunt.State().active then Hunt.ToggleHunt() end
    ns.api:After(ASK, ASK_DELAY, ask)
end

local function build()
    frame = ns.api:Window("hunt", {
        key = "HUNT_TITLE",
        layout = "VERTICAL",
        padding = PAD,
        matter = "wood",
        buttons = {
            { glyph = "left", onClick = useCompact, tip = tipCompact },
            { glyph = "right", onClick = useLarge, tip = tipLarge },
        },
    })
    frame:HookScript("OnHide", onHide)
end

function HuntWindow.IsOpen()
    return isShown() and true or false
end

HuntWindow.Layout = layout
HuntWindow.Refresh = dirty

function HuntWindow.Open()
    if not frame then build() end
    if asking then EbonAPI.Kit.closeDialog(false) end
    frame:Show()
    layout()
    paint()
end

local function onHunt(_, nature)
    if nature == "open" then
        if isShown() then dirty() else HuntWindow.Open() end
    else
        dirty()
    end
end

local function start()
    ns.Watch("hunt", onHunt)
    ns.Watch("wishes", dirty)
end

ns.Start("HuntWindow", start)
