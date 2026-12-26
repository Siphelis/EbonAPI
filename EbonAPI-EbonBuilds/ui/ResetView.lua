local _, ns = ...

local L, K = ns.L, ns.K
local Widgets, Reset, Column = ns.Widgets, ns.Reset, ns.FilterColumn
local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min
local format, gsub, sort = string.format, string.gsub, table.sort

local NO_BUILD = ""
local PAD, GAP = 8, 12
local BUILDS_WIDTH, FORGET_SHARE = 125, 190 / 468
local TITLE_TOP, NOTE_TOP, GRID_TOP = 10, 32, 62
local ROW_HEIGHT = 24
local COLUMNS = 5
local CELL_PAD = 8
local ORBS_MAX = 100
local HEADING_TOP, DIAL_TOP, SURE_TOP, SIDE_GAP = 6, 20, 149, 10
local SIGN, SIGN_X, SIGN_Y = 27, 19, 55
local GREY, DARK = 0.8, 0.4

local main, side
local builds, forget, keep, dial, sure, total, rest, parts
local orbs = 1
local plan

local function wishTip(add, wish)
    if wish.obstacle then
        add(L["RESET_WISHED_" .. wish.obstacle], "error", true)
    elseif Reset.IsFirst(wish.spellId) then
        add(L.RESET_WISHED_FIRST, "title", true)
    else
        add(L.RESET_WISHED_CLICK, "muted", true)
    end
end

local function cellTip(add, cell)
    local entry = cell.entry
    if not entry then return false end
    local quality = ns.Rail.EchoQuality(entry.spellId)
    add(Widgets.EchoName(entry.spellId, entry.owned and quality and quality.index))
    ns.Rail.EchoTip(entry.spellId)({ Add = function(_, line, tone, wrap)
        add(entry.owned and line or gsub(line, "^|cff%x%x%x%x%x%x(.*)|r$", "%1"), tone, wrap)
    end })
    if entry.wish then
        add(" ")
        wishTip(add, entry.wish)
    end
end

local function onCell(cell)
    local wish = cell.entry and cell.entry.wish
    if wish and not wish.obstacle then cell.gold(Reset.ToggleFirst(wish.spellId)) end
end

local function newCell(grid)
    local cell = Widgets.EchoHolder(grid.scroll.child, grid.side - CELL_PAD, cellTip)
    cell:SetWidth(grid.side)
    cell:SetHeight(grid.side)
    cell.gold = Widgets.GoldBox(cell, 0.15, 0.7)
    cell.tile:SetPoint("CENTER", cell, "CENTER", 0, 0)
    cell:SetScript("OnMouseUp", onCell)
    return cell
end

local function fill(grid, entries, reset)
    for i = 1, #entries do
        local entry, cell = entries[i], grid.cells[i]
        if not cell then
            cell = ns.Lowered(newCell)(grid)
            grid.cells[i] = cell
            Widgets.Put(cell, grid.scroll.child, (i - 1) % COLUMNS * grid.side, floor((i - 1) / COLUMNS) * grid.side)
        end
        cell.entry = entry
        local wish, quality = entry.wish, ns.Rail.EchoQuality(entry.spellId)
        Widgets.ShowEcho(cell, entry.spellId, entry.owned and quality and quality.index or nil,
            not entry.owned and (wish.obstacle and DARK or GREY) or nil)
        cell.gold(wish ~= nil and not wish.obstacle and Reset.IsFirst(entry.spellId))
        cell:Show()
    end
    for i = #entries + 1, #grid.cells do grid.cells[i]:Hide() end
    grid.scroll:SetContentHeight(ceil(#entries / COLUMNS) * grid.side)
    if reset then grid.scroll:SetOffset(0) end
end

local function rank(entry)
    if entry.owned then return 0 end
    return entry.wish.obstacle and 2 or 1
end

local function before(a, b)
    local x, y = rank(a), rank(b)
    if x ~= y then return x < y end
    if a.quality ~= b.quality then return a.quality > b.quality end
    if a.name ~= b.name then return a.name < b.name end
    return a.spellId < b.spellId
end

local function entryOf(spellId, wish)
    local quality = ns.Rail.EchoQuality(spellId)
    return {
        spellId = spellId, wish = wish, owned = true,
        quality = quality and quality.index or 0, name = GetSpellInfo(spellId) or tostring(spellId),
    }
end

local function forgotten()
    local entries = {}
    if plan then
        for i = 1, #plan.forget do entries[i] = entryOf(plan.forget[i]) end
    end
    sort(entries, before)
    return entries
end

local function wanted()
    local entries, wishes, greys = {}, {}, 0
    local list = Reset.Wished()
    for i = 1, #list do wishes[list[i].spellId] = list[i] end
    for i = 1, plan and #plan.keep or 0 do
        local spellId = plan.keep[i]
        entries[i] = entryOf(spellId, wishes[spellId])
        wishes[spellId] = nil
    end
    local owned = #entries
    for i = 1, #list do
        if wishes[list[i].spellId] then
            local entry = entryOf(list[i].spellId, list[i])
            entry.owned = false
            entries[#entries + 1] = entry
            greys = greys + 1
        end
    end
    sort(entries, before)
    return entries, owned, greys
end

local function aimedBuild()
    return ns.Target.Get() or NO_BUILD
end

local function onAimed(ok)
    if not ok then ns.api:Notify(L.PLAYERS_AIM_FAILED, { error = true }) end
end

local function aim(id)
    if id == aimedBuild() then return end
    if id == NO_BUILD then ns.Target.Clear() else ns.Target.Set(id, onAimed) end
end

local function paintBuilds(running)
    local aimed, class, favorites = aimedBuild(), ns.Class(), ns.Favorites.List()
    local rows = { { value = NO_BUILD, text = L.RESET_WISHED_NONE } }
    for i = 1, #favorites do
        if favorites[i].class == class then rows[#rows + 1] = { value = favorites[i].id, text = favorites[i].name } end
    end
    for i = 1, #rows do
        rows[i].selected = rows[i].value == aimed
        rows[i].disabled = running and not rows[i].selected
    end
    builds:Set(rows, main:GetHeight() - ns.Shell.HeaderHeight() - NOTE_TOP)
end

local function problem()
    if not plan then return format(L.RESET_FAILED, "UNKNOWN") end
    if plan.cost == 0 then return L.RESET_EMPTY end
    local short = plan.cost * orbs - plan.orbs
    if short > 0 then return format(L.RESET_SHORT, Widgets.OrbText(short)) end
    if ns.Hunt.State().active then return L.RESET_HUNT_FIRST end
end

local function paintCost()
    local many, held = plan and plan.cost or 0, plan and plan.orbs or 0
    local left = held - many * orbs
    sure:SetText(orbs < ORBS_MAX and format(L.RESET_CHANCE, orbs) or L.RESET_SURE)
    total:SetText(Widgets.OrbText(many * orbs))
    rest:SetText(left < 0 and format(L.RESET_SHORT, Widgets.OrbText(-left)) or format(L.RESET_LEFT, left))
    EbonAPI.Bricks.paint(rest, "SetTextColor", left < 0 and "danger" or "muted")
    forget.note:SetText(many == 0 and problem() or format(L.RESET_PER_ECHO, Widgets.OrbText(orbs)))
    for i = 1, #parts do parts[i]:Refresh() end
end

local function paint(reset)
    local running = Reset.Running()
    if running then orbs = Reset.Search().orbs end
    plan = Reset.Plan()
    paintBuilds(running)
    local entries = forgotten()
    fill(forget, entries, reset)
    forget.count:SetText(#entries)
    local owned, greys
    entries, owned, greys = wanted()
    fill(keep, entries, reset)
    keep.count:SetText(greys > 0 and owned .. " / " .. #entries or owned)
    keep.note:SetText(greys > 0 and L.RESET_HINT or not ns.Target.Get() and L.RESET_WISHED_EMPTY or "")
    paintCost()
end

local function setOrbs(value)
    orbs = max(1, min(ORBS_MAX, value))
    paintCost()
end

local function tick(_, index)
    local beyond = plan and plan.cost > 0 and index > floor(plan.orbs / plan.cost)
    local long = index == 1 or index % 10 == 0
    if index <= orbs then
        if beyond then return 1, 0.42, 0.36, long end
        return 1, 0.79, 0.15, long
    end
    if beyond then return 0.36, 0.15, 0.13, long end
    return 0.35, 0.27, 0.22, long
end

local function confirmTip(add)
    if Reset.Running() then return Widgets.Hint("SEARCH_VIEW", "RESET_VIEW_TIP")(add) end
    add(L.RESET_CONFIRM, "title")
    local trouble = problem()
    if trouble then return add(trouble, "error", true) end
    add(format(L.RESET_CONFIRM_TIP, Widgets.Count("CHOICES_COUNT_SEARCH", plan.cost), Widgets.OrbText(plan.cost * orbs)), "text", true)
    add(ns.Settings.AutomationOn() and L.RESET_CONFIRM_AUTO or L.RESET_CONFIRM_HAND, "text", true)
end

local function cancelTip(add)
    if Reset.Running() then return Widgets.Hint("CHOICES_BACK", "RESET_BACK_TIP")(add) end
    Widgets.Hint("CANCEL", "RESET_CANCEL_TIP")(add)
end

local function accept()
    if Reset.Running() then
        ns.EchoesView.Open("choices")
        return
    end
    local ok, reason = Reset.Run(orbs)
    if ok then ns.ChoicesView.Follow() elseif reason then ns.api:Notify(reason) end
end

local function heading(text, x, width)
    local label = Widgets.Text(main, "normal", "muted")
    label:SetText(text)
    label:SetPoint("TOPLEFT", main, "TOPLEFT", x, -ns.Shell.HeaderHeight() - TITLE_TOP)
    if not width then return end
    local grid = { cells = {}, side = floor(width / COLUMNS) }
    grid.count = Widgets.Text(main, "large", "heading")
    grid.count:SetPoint("LEFT", label, "RIGHT", 6, 0)
    grid.note = Widgets.Text(main, "small", "muted")
    grid.note:SetWidth(width)
    grid.note:SetPoint("TOPLEFT", main, "TOPLEFT", x, -ns.Shell.HeaderHeight() - NOTE_TOP)
    grid.scroll = Widgets.ViewScroll(main, width + Widgets.BarRoom(), 1)
    grid.scroll:SetPoint("TOPLEFT", main, "TOPLEFT", x, -ns.Shell.HeaderHeight() - GRID_TOP)
    return grid
end

local function resize()
    local height = main:GetHeight() - ns.Shell.HeaderHeight() - GRID_TOP
    if height <= 0 then return end
    for _, grid in ipairs({ forget, keep }) do
        grid.scroll:SetHeight(height)
        grid.scroll:SetView(grid.scroll:GetWidth(), height)
    end
end

local function newSign(icon, step)
    local sign = Widgets.Picture(dial, {
        icon = K.MEDIA .. icon, size = SIGN, disabled = Reset.Running, onClick = function() setOrbs(orbs + step) end,
    })
    sign:SetPoint("CENTER", dial, "CENTER", step * SIGN_X, -SIGN_Y)
    return sign
end

local function below(object, above, gap)
    object:SetPoint("TOP", above, "BOTTOM", 0, -(gap or SIDE_GAP))
    return object
end

local function buildSide()
    local title = Widgets.Text(side, "normal", "heading", "CENTER")
    title:SetPoint("TOP", side, "TOP", 0, -HEADING_TOP)
    title:SetText(L.RESET_ORBS)
    dial = Widgets.Kit("dial", side, {
        count = ORBS_MAX, tick = tick, icon = K.ORB_ICON, disabled = Reset.Running,
        title = function() return orbs end,
        onPick = setOrbs,
        onWheel = function(delta) setOrbs(orbs + delta) end,
    })
    dial:SetPoint("TOP", side, "TOP", 0, -DIAL_TOP)
    sure = Widgets.Text(side, "normal", "text", "CENTER")
    sure:SetPoint("TOP", dial, "TOP", 0, -SURE_TOP)
    local epic = EbonAPI.ClientData.Quality(3)
    sure:SetTextColor(epic.r, epic.g, epic.b)
    total = below(Widgets.Text(side, "large", "heading", "CENTER"), below(Widgets.Fillet(side, Column.WIDTH), sure))
    rest = below(Widgets.Text(side, "normal", "muted", "CENTER"), total, 3)
    local duo = ns.EchoesView.Duo(side, {
        icon = function() return K.MEDIA .. (Reset.Running() and "Choices" or "Activate") end,
        onClick = accept,
        disabled = function() return not Reset.Running() and problem() ~= nil end,
    }, confirmTip, {
        icon = function() return K.MEDIA .. (Reset.Running() and "Back" or "Cross") end,
        onClick = ns.EchoesView.Back,
    }, cancelTip)
    below(duo, below(Widgets.Fillet(side, Column.WIDTH), rest))
    parts = { dial, newSign("Minus", -1), newSign("Plus", 1), duo }
end

local function build(mainFrame, sideFrame)
    main, side = mainFrame, sideFrame
    local title = Widgets.Text(main, "normal", "text")
    title:SetText(L.RESET_TIP_TITLE)
    title:SetPoint("LEFT", main, "TOPLEFT", PAD, -ns.Shell.HeaderHeight() / 2)
    heading(L.RESET_WISHED_BUILD, PAD)
    builds = Widgets.Rows(main, BUILDS_WIDTH, ROW_HEIGHT, aim)
    Widgets.Put(builds.scroll, main, PAD, ns.Shell.HeaderHeight() + NOTE_TOP)
    local room = main:GetWidth() - PAD - BUILDS_WIDTH - 2 * GAP - 2 * Widgets.BarRoom()
    local left = PAD + BUILDS_WIDTH + GAP
    forget = heading(L.RESET_FORGET, left, floor(room * FORGET_SHARE))
    keep = heading(L.RESET_KEEP, left + floor(room * FORGET_SHARE) + Widgets.BarRoom() + GAP, floor(room * (1 - FORGET_SHARE)))
    buildSide()
    main:SetScript("OnSizeChanged", resize)
    resize()
    local dirty = ns.Painter("ResetView", function() return ns.EchoesView.Shown("reset") end, paint)
    for _, name in ipairs({ "target", "wishes", "builds", "active", "favorites", "reset", "hunt" }) do ns.Watch(name, dirty) end
    ns.api:On("SERVER_PERKS", dirty)
    ns.api:On("SERVER_ORBS", dirty)
end

ns.EchoesView.Register("reset", {
    icon = "Reset",
    title = "RESET_TIP_TITLE",
    tip = "RESET_TIP_TEXT",
    active = true,
    build = build,
    open = function() paint(true) end,
    refresh = function() paint() end,
})
