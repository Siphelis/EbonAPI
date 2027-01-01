local _, ns = ...

local ChoicesView = {}
ns.ChoicesView = ChoicesView

local L = ns.L
local K = ns.K
local Widgets, Choices, Column = ns.Widgets, ns.Choices, ns.FilterColumn
local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local format, concat, date, wipe = string.format, table.concat, date, wipe
local pairs = pairs

local NUMBERS_TOP, NUMBER, RUNS_TOP, RUNS_HEIGHT, RUNS_BOTTOM = 64, 27, 279, 132, 453
local ROW_HEIGHT, SIDE_GAP, DUO_GAP = 22, 4, 20
local STAR, LIFT, FADE, RATE = 104, 9, 0.5, 0.03
local SHRINK = { title = 0.71, caption = 0.85 }
local QUALITIES = 4
local EDGE = 12
local PAD = 8
local SUMMARY_HEIGHT = 28
local SPACES = "      "
local TAB_PAD = 18
local LABEL_WIDTH = 72
local COLUMN_GAP = 7
local BLOCK_PAD = 7
local ICON_SIZE = 32
local CARD_HEIGHT, CARD_PAD = 42, 4
local MARK_STEP, MARK_ROW, CROSS = 38, 38, 15
local BREAK_HEIGHT, BREAK_GAP = 20, 8
local FADED, FADED_NAME = 0.55, 0.62
local ICE_R, ICE_G, ICE_B = 0.5, 0.84, 1
local STEEL_R, STEEL_G, STEEL_B = 0.56, 0.71, 1
local CROSS_ICON = "Interface\\RaidFrame\\ReadyCheck-NotReady"
local REASONS = { "NOTE", "WISH", "LOCKED", "MEMORY", "SPEC" }
local COUNTS = { "picked", "banished", "frozen", "reroll", "search" }
local FILTERS = { { "all", "CHOICES_ALL" }, { "hand", "CHOICES_HAND" }, { "auto", "CHOICES_AUTO" } }

local main, side
local title, detail, tabs, summary, orderButton, orderText, empty, scroll
local heading, dial, star, runs, search, duo
local starShare = 0
local numbers = {}
local selected, painted, steps
local ahead = {}
local filter, newest = "all", true
local items, counts, tops = {}, {}, {}
local links, places = {}, {}
local first, last
local fullWidth, cardWidth, across
local GOLD = "|cffffd100%s|r"
local BALANCE = "%d |T" .. K.ARROW_ICON .. ":12|t %d"
local POOLS = { "block", "card", "mark", "break" }
local pools = { block = {}, card = {}, mark = {}, ["break"] = {} }

local function runTitle(run)
    return Choices.IsCurrent(run) and L.CHOICES_RUN or date(L.CHOICES_DATE, run.at)
end

local function byAddon(block)
    return block.by ~= nil and block.by > 0
end

local function kept(block)
    if filter == "all" then return true end
    return block.by ~= nil and byAddon(block) == (filter == "auto")
end

local function marksOf(column)
    local marks = 0
    for i = 1, #column do
        if column[i].state == "banished" then marks = marks + 1 end
    end
    return marks
end

local function handHeight(hand)
    local rows = 0
    for i = 1, #hand do rows = max(rows, ceil(marksOf(hand[i]) / across)) end
    return CARD_HEIGHT + rows * MARK_ROW
end

local function count(name)
    counts[name] = (counts[name] or 0) + 1
end

local function tally(block)
    if block.spend then count("search") end
    for h = 1, #block.hands do
        local hand = block.hands[h]
        if hand.closed then count("reroll") end
        for c = 1, #hand do
            for i = 1, #hand[c] do
                if hand[c][i].state then count(hand[c][i].state) end
            end
        end
    end
end

local function add(block, y)
    if not kept(block) then return y end
    tally(block)
    local height = 2 * BLOCK_PAD
    for h = 1, #block.hands do height = height + handHeight(block.hands[h]) end
    height = height + (#block.hands - 1) * BREAK_HEIGHT
    items[#items + 1] = { block = block, y = y, height = height }
    tops[block] = y
    return y + height
end

local function collect(blocks, open)
    wipe(items)
    wipe(counts)
    wipe(tops)
    local y = 0
    if newest then
        if open then y = add(open, y) end
        for i = #blocks, 1, -1 do y = add(blocks[i], y) end
    else
        for i = 1, #blocks do y = add(blocks[i], y) end
        if open then y = add(open, y) end
    end
    return y
end

local function stateText(card, block, hand)
    if card.state then
        return L["CHOICES_" .. card.state:upper() .. (card.by and card.by > 0 and "_AUTO" or "_HAND")]
    end
    if hand.closed then return L.CHOICES_REROLLED end
    return block.by and L.CHOICES_LEFT or L.CHOICES_PENDING
end

local function cardTip(put, holder)
    local card, block = holder.card, holder.block
    if not card then return false end
    put(Widgets.EchoName(card.spellId, card.quality))
    ns.Rail.EchoTip(card.spellId)({ Add = function(_, ...) put(...) end })
    put(" ")
    local stars = ns.Rating.Stars(card.spellId)
    if stars and stars > 0 then put(format(L.CHOICES_NOTE, ns.Stars.Text(stars)), "title") end
    put(stateText(card, block, holder.hand))
    local reason = card.reason and REASONS[card.reason]
    if reason then put(L["CHOICES_REASON_" .. reason], "muted", true) end
    local place = card.state == "picked" and block.spend and block.spend.place
    if place then put(format(L.CHOICES_PLACE, Widgets.EchoName(place)), "muted", true) end
    if card.returned then put(format(L.CHOICES_RETURNED, card.returned), "muted", true) end
end

local function newCard()
    local holder = Widgets.EchoHolder(scroll.child, ICON_SIZE, cardTip)
    holder:SetWidth(cardWidth)
    holder:SetHeight(CARD_HEIGHT)
    holder.gold = Widgets.GoldBox(holder, 0.1, 0.55)
    holder.tile:SetPoint("CENTER", holder, "LEFT", CARD_PAD + ICON_SIZE / 2, 0)
    holder.name = Widgets.Text(holder, "normal")
    holder.name:SetWidth(cardWidth - ICON_SIZE - 3 * CARD_PAD)
    holder.mark = Widgets.Text(holder, "small")
    holder.mark:SetPoint("TOPLEFT", holder.name, "BOTTOMLEFT", 0, -1)
    holder.mark:SetTextColor(ICE_R, ICE_G, ICE_B)
    return holder
end

local function newMark()
    local holder = Widgets.EchoHolder(scroll.child, ICON_SIZE, cardTip)
    holder:SetWidth(ICON_SIZE)
    holder:SetHeight(ICON_SIZE)
    holder.tile:SetPoint("CENTER", holder, "CENTER", 0, 0)
    local over = CreateFrame("Frame", nil, holder.tile)
    over:SetAllPoints(holder.tile)
    local cross = over:CreateTexture(nil, "OVERLAY")
    cross:SetTexture(CROSS_ICON)
    cross:SetWidth(CROSS)
    cross:SetHeight(CROSS)
    cross:SetPoint("BOTTOMRIGHT", holder.tile.icon, "BOTTOMRIGHT", 4, -4)
    return holder
end

local function newBlock()
    local block = CreateFrame("Frame", nil, scroll.child)
    block:SetWidth(fullWidth)
    block.level = Widgets.Text(block, "large", "heading")
    block.level:SetPoint("TOPLEFT", block, "TOPLEFT", PAD, -BLOCK_PAD - 3)
    block.who = Widgets.Text(block, "small", "muted")
    block.who:SetPoint("TOPLEFT", block.level, "BOTTOMLEFT", 0, -3)
    block.who:SetWidth(LABEL_WIDTH)
    ns.EchoesView.Line(block, block, "BOTTOM", 0)
    return block
end

local function rule(row, from, fromSide, to, toSide, left, right)
    local line = row:CreateTexture(nil, "ARTWORK")
    line:SetTexture(K.SOLID)
    line:SetVertexColor(STEEL_R, STEEL_G, STEEL_B, 0.33)
    line:SetHeight(1)
    line:SetPoint("LEFT", from, fromSide, left, 0)
    line:SetPoint("RIGHT", to, toSide, right, 0)
end

local function newBreak()
    local row = CreateFrame("Frame", nil, scroll.child)
    row:SetWidth(3 * cardWidth + 2 * COLUMN_GAP)
    row:SetHeight(BREAK_HEIGHT)
    local text = Widgets.Text(row, "small")
    text:SetTextColor(STEEL_R, STEEL_G, STEEL_B)
    text:SetText(L.CHOICES_REROLL)
    text:SetPoint("CENTER", row, "CENTER", 0, 0)
    rule(row, row, "LEFT", text, "LEFT", 0, -BREAK_GAP)
    rule(row, text, "RIGHT", row, "RIGHT", BREAK_GAP, 0)
    return row
end

local function take(name, create)
    local pool = pools[name]
    pool.used = pool.used + 1
    local object = pool[pool.used]
    if not object then
        object = ns.Lowered(create)()
        pool[pool.used] = object
    end
    object:Show()
    return object
end

local function place(object, x, y)
    object:ClearAllPoints()
    object:SetPoint("TOPLEFT", scroll.child, "TOPLEFT", x, -y)
end

local function show(holder, card, block, hand)
    holder.card, holder.block, holder.hand = card, block, hand
    Widgets.ShowEcho(holder, card.spellId, card.quality)
end

local function paintCard(card, block, hand, x, y)
    local holder = take("card", newCard)
    show(holder, card, block, hand)
    local frozen = card.state == "frozen"
    local bright = card.state ~= nil or block.by == nil and not hand.closed
    holder.gold(card.state == "picked")
    holder.tile:SetAlpha(bright and 1 or FADED)
    holder.name:SetAlpha(bright and 1 or FADED_NAME)
    holder.name:SetText(Widgets.EchoName(card.spellId, card.quality))
    holder.name:SetPoint("LEFT", holder, "LEFT", 2 * CARD_PAD + ICON_SIZE, frozen and 6 or 0)
    holder.mark:SetText(frozen and L.CHOICES_FROZEN or "")
    place(holder, x, y)
end

local function paintHand(hand, block, y)
    local height = handHeight(hand)
    for c = 1, #hand do
        local column = hand[c]
        local x = PAD + LABEL_WIDTH + COLUMN_GAP + (c - 1) * (cardWidth + COLUMN_GAP)
        local marks, rows = 0, ceil(marksOf(column) / across)
        local top = newest and y + CARD_HEIGHT + 3 or y + height - CARD_HEIGHT - rows * MARK_ROW
        for i = 1, #column do
            local card = column[i]
            if card.state == "banished" then
                local mark = take("mark", newMark)
                show(mark, card, block, hand)
                place(mark, x + CARD_PAD + marks % across * MARK_STEP, top + floor(marks / across) * MARK_ROW)
                marks = marks + 1
            else
                paintCard(card, block, hand, x, newest and y or y + height - CARD_HEIGHT)
            end
        end
    end
    return y + height
end

local function author(block)
    return block.by == nil and L.CHOICES_PENDING or byAddon(block) and L.CHOICES_AUTO or L.CHOICES_HAND
end

local function whoText(block)
    local text, spend = author(block), block.spend
    if not spend then return text end
    if (spend.total or 0) == 0 then return text .. "\n" .. L.CHOICES_ORB end
    return text .. "\n" .. format(L.CHOICES_ORB_STEP, spend.step, spend.total)
end

local function paintBlock(item)
    local block = item.block
    local row = take("block", newBlock)
    row:SetHeight(item.height)
    row.level:SetText(block.level)
    row.who:SetText(whoText(block))
    place(row, 0, item.y)
    local y, hands = item.y + BLOCK_PAD, #block.hands
    for i = 1, hands do
        if i > 1 then
            place(take("break", newBreak), PAD + LABEL_WIDTH + COLUMN_GAP, y)
            y = y + BREAK_HEIGHT
        end
        y = paintHand(block.hands[newest and hands - i + 1 or i], block, y)
    end
end

local function paintItems()
    local from = scroll:Offset()
    local to = from + scroll:GetHeight()
    local a, b
    for i = 1, #items do
        local item = items[i]
        if item.y + item.height > from and item.y < to then
            a = a or i
            b = i
        end
    end
    if a == first and b == last then return end
    first, last = a, b
    for i = 1, #POOLS do pools[POOLS[i]].used = 0 end
    for i = a or 1, b or 0 do paintBlock(items[i]) end
    for p = 1, #POOLS do
        local pool = pools[POOLS[p]]
        for i = pool.used + 1, #pool do pool[i]:Hide() end
    end
end

local function countText(name, n)
    return Widgets.Count("CHOICES_COUNT_" .. name:upper(), n)
end

local function summaryText()
    local parts = {}
    for i = 1, #COUNTS do
        local n = counts[COUNTS[i]] or 0
        if n > 0 or COUNTS[i] ~= "search" then parts[#parts + 1] = countText(COUNTS[i], n) end
    end
    return concat(parts, SPACES)
end

local function emptyText(run)
    if not run or filter == "all" then return L.CHOICES_EMPTY end
    return filter == "auto" and L.CHOICES_EMPTY_AUTO or L.CHOICES_EMPTY_HAND
end

local function link(index, block)
    links[index], places[block] = links[index] or block, index
end

local function linkAll(blocks, open)
    wipe(links)
    wipe(places)
    ahead = steps and ns.Reset.Ahead() or {}
    if steps then
        if open and open.spend then link(steps.list[steps.at], open) end
        local done = #steps.trail
        for i = #blocks, 1, -1 do
            if done > 0 and blocks[i].spend then
                link(steps.trail[done], blocks[i])
                done = done - 1
            end
        end
        return
    end
    local count, level = open and #blocks + 1 or #blocks, K.MAX_LEVEL
    for i = count, 1, -1 do
        local block = blocks[i] or open
        if not block.spend then
            level = min(level, block.level)
            link(level, block)
            level = level - 1
        end
    end
    for i = 1, count do
        local block = blocks[i] or open
        if block.spend then link(block.level, block) end
    end
end

local function picked(block)
    local hand = block.hands[#block.hands]
    for c = 1, #hand do
        local card = hand[c][#hand[c]]
        if card.state == "picked" then return card end
    end
end

local function tick(_, index)
    local block = links[index]
    if not block then return 0.23, 0.17, 0.14 end
    local card = picked(block)
    local color = card and EbonAPI.ClientData.Quality(card.quality or 0)
    if not color then return 0.42, 0.34, 0.28 end
    if kept(block) and not ahead[index] then return color.r, color.g, color.b end
    return 0.07 + 0.26 * color.r, 0.05 + 0.26 * color.g, 0.04 + 0.26 * color.b
end

local function topmost()
    local from = scroll:Offset() + EDGE
    for i = 1, #items do
        if items[i].y + items[i].height > from then return places[items[i].block] end
    end
end

local function scrolled()
    paintItems()
    dial:SetMark(topmost())
end

local function reach(index)
    for distance = 0, dial.count do
        for at = index - distance, index + distance, max(1, 2 * distance) do
            local y = links[at] and tops[links[at]]
            if y then
                scroll:SetOffset(y)
                dial:SetMark(at)
                return
            end
        end
    end
end

local function dialTip(put)
    local index = dial.at
    local block = links[index]
    if not block then return false end
    local card = picked(block)
    put(steps and format(L.CHOICES_SEARCH, block.spend.step) or format(L.CHOICES_LEVEL, block.level), "title")
    if card then put(Widgets.EchoName(card.spellId, card.quality)) end
    put(author(block))
    put(L.CHOICES_GO, "muted")
end

local function paintRun(run, hold)
    local blocks, open
    if run then blocks, open = Choices.Read(run) else blocks = {} end
    steps = Choices.IsCurrent(run) and ns.Reset.Search() or nil
    linkAll(blocks, open)
    local height = collect(blocks, open)
    title:SetText(run and runTitle(run) or L.CHOICES_TITLE)
    detail:SetText(run and format(L.CHOICES_LEVEL, run.level) or "")
    tabs:Select(filter)
    summary:SetText(#items > 0 and summaryText() or "")
    orderText:SetText(newest and L.CHOICES_NEWEST or L.CHOICES_OLDEST)
    orderButton:SetWidth(max(1, orderText:GetStringWidth()))
    empty:SetText(#items == 0 and emptyText(run) or "")
    local offset, before = scroll:Offset(), scroll.contentHeight or 0
    scroll:SetContentHeight(height)
    if not hold then
        scroll:SetOffset(0)
    elseif offset > 0 and newest then
        scroll:SetOffset(offset + height - before)
    end
    first, last = nil, 0
    paintItems()
end

local function countPicked(quality)
    local n = 0
    for index, block in pairs(links) do
        local card = kept(block) and not ahead[index] and picked(block)
        if card and (card.quality or 0) == quality then n = n + 1 end
    end
    return n
end

local function headingText(run)
    if not run then return L.CHOICES_NONE end
    return steps and L[steps.finished or "SEARCH_RUNNING"] or runTitle(run)
end

local function searchText(state)
    if not state then return "" end
    local each = Widgets.OrbText(state.orbs)
    return (steps and "" or format(GOLD, format(L.SEARCH_STEP, ns.Reset.Progress())) .. "\n")
        .. (state.finished and countText("search", state.done) .. " × " .. each
            or (state.tour > 1 or ns.Reset.Looping()) and format(L.LOOP_PRICE, state.tour, Widgets.OrbText(#state.list * state.orbs))
            or format(L.RESET_PER_SEARCH, each)) .. "\n"
        .. format(BALANCE, state.reserve, ns.Hunt.Reserve())
end

local function searching()
    return steps ~= nil and not steps.finished
end

local function blend(dt)
    local goal = searching() and 1 or 0
    starShare = max(0, min(1, starShare + (2 * goal - 1) * dt / FADE))
    star:SetAlpha(starShare)
    dial.disc:SetAlpha(1 - starShare)
    dial.ring:SetAlpha(1 - starShare)
    if starShare == 0 then star:Hide() end
    if starShare == goal then star.fade:Hide() end
end

local newStar = ns.Lowered(function()
    star = Widgets.Kit("emblem", side, { name = "hunt", size = STAR, get = function() return star ~= nil and searching() end })
    star:SetPoint("CENTER", dial, "CENTER", 0, 0)
    star.fade = EbonAPI.LivingPage.kit.clock(dial, blend, RATE, "choices")
end)

local function paintStar()
    local on = searching() and EbonAPI.Emblem.available("hunt")
    if on and not star then newStar() end
    if not star then return end
    for part, share in pairs(SHRINK) do
        local text = dial[part]
        text.look = text.look or { text:GetFont() }
        text:SetFont(text.look[1], text.look[2] * (on and share or 1), text.look[3])
    end
    if on then
        star.pace = 1.6 - 0.6 * ns.Reset.Slowness()
        star:Show()
    end
    star:Refresh()
    star.fade:Show()
end

local function paintSide(list, run)
    local rows = {}
    for i = 1, #list do
        rows[i] = { value = list[i], text = runTitle(list[i]), info = list[i].level, selected = list[i] == run }
    end
    heading:SetText(headingText(run))
    dial:Refresh()
    for quality = 0, QUALITIES - 1 do
        local number = numbers[quality]
        number.count = countPicked(quality)
        number.text:SetText(run and number.count or "")
    end
    duo:Refresh()
    paintStar()
    local state = ns.Reset.Search()
    search:SetText(searchText(state))
    local room = state and search:GetStringHeight() + SIDE_GAP or 0
    Widgets.Put(runs.scroll, side, 0, RUNS_TOP + room)
    runs:Set(rows, RUNS_HEIGHT - room)
end

local function paint(hold)
    local list = Choices.Runs(ns.Rail.ShownSlot())
    local run = list[1]
    for i = 1, #list do
        if list[i] == selected then run = selected end
    end
    paintRun(run, hold and run == painted)
    painted = run
    paintSide(list, run)
end

local function choose(run)
    selected = run
    paint()
end

local function setFilter(value)
    filter = value
    paint()
end

local function turn()
    newest = not newest
    paint()
end

local function stopTip(put)
    local state = ns.Reset.Search()
    put(state and state.stopping and L.SEARCH_STOPPING or L.SEARCH_STOP, "title")
    put(L.SEARCH_STOP_TIP, "text", true)
end

local function buildHeader()
    local height = ns.Shell.HeaderHeight()
    title = Widgets.Text(main, "normal", "text")
    title:SetPoint("LEFT", main, "TOPLEFT", PAD, -height / 2)
    detail = Widgets.Text(main, "small", "muted")
    detail:SetPoint("LEFT", title, "RIGHT", PAD, 0)
    tabs = Widgets.Tabs(main, FILTERS, setFilter, TAB_PAD)
    tabs:SetPoint("RIGHT", main, "TOPRIGHT", -PAD, -height / 2)
    summary = Widgets.Text(main, "small", "text")
    summary:SetPoint("LEFT", main, "TOPLEFT", PAD, -height - SUMMARY_HEIGHT / 2)
    orderButton = CreateFrame("Button", nil, main)
    orderButton:SetHeight(SUMMARY_HEIGHT)
    orderButton:SetPoint("RIGHT", main, "TOPRIGHT", -PAD, -height - SUMMARY_HEIGHT / 2)
    orderButton:SetScript("OnClick", turn)
    orderButton:SetScript("OnEnter", function() orderText:SetTextColor(1, 1, 1) end)
    orderButton:SetScript("OnLeave", function() orderText:SetTextColor(1, 0.82, 0) end)
    orderText = Widgets.Text(orderButton, "small", "heading", "RIGHT")
    orderText:SetPoint("RIGHT", orderButton, "RIGHT", 0, 0)
end

local function newNumber(quality)
    local color = EbonAPI.ClientData.Quality(quality)
    local number = CreateFrame("Frame", nil, dial)
    number:SetWidth(NUMBER)
    number:SetHeight(ROW_HEIGHT)
    number:SetPoint("CENTER", dial, "CENTER", (quality - (QUALITIES - 1) / 2) * NUMBER, -NUMBERS_TOP)
    number:EnableMouse(true)
    number.text = Widgets.Text(number, "large", "text", "CENTER")
    number.text:SetPoint("CENTER", number, "CENTER", 0, 0)
    number.text:SetTextColor(color.r, color.g, color.b)
    Widgets.Tip(number, function(put)
        put(Widgets.Rarity(quality))
        put(Widgets.Count("ECH_RA_COUNT", number.count))
    end, "ANCHOR_LEFT")
    numbers[quality] = number
end

local function buildDial()
    dial = Widgets.Kit("dial", side, {
        count = function() return steps and #steps.cells or K.MAX_LEVEL end,
        tick = tick,
        mark = topmost,
        icon = function()
            local slot = ns.Rail.ShownSlot()
            return slot and ns.IconWindow.Get(slot, ns.Rail.SlotName(slot))
        end,
        title = function() return steps and (ns.Reset.Progress()) or painted and painted.level end,
        caption = function()
            return steps and format(L.CHOICES_OUT_OF, #steps.cells) or painted and L.CHOICES_LEVEL_WORD
        end,
        onPick = reach,
        onWheel = function(delta) scroll:Wheel(delta) end,
    })
    Column.Seat(dial, side, 2, 8)
    dial:SetFrameLevel(dial:GetFrameLevel() + LIFT)
    Widgets.Tip(dial, dialTip, "ANCHOR_LEFT")
    for quality = 0, QUALITIES - 1 do newNumber(quality) end
end

local function buildSide()
    heading = Widgets.Text(side, "normal", "heading", "CENTER")
    Column.Seat(heading, side, 1)
    buildDial()
    runs = Widgets.Rows(side, Column.WIDTH, ROW_HEIGHT, choose)
    local function idle() return not ns.Reset.Running() end
    duo = ns.EchoesView.Duo(side, {
        icon = K.MEDIA .. "Stop", onClick = ns.Reset.Stop,
        hidden = idle,
        disabled = function() return ns.Reset.Search() and ns.Reset.Search().stopping end,
    }, stopTip, { icon = K.SIGNS .. "Back", onClick = ns.EchoesView.Back }, Widgets.Hint("CHOICES_BACK", "CHOICES_BACK_TIP"), DUO_GAP)
    ns.EchoesView.Loop(duo, idle)
    duo:SetPoint("BOTTOM", side, "TOP", 0, -RUNS_BOTTOM)
    search = Widgets.Text(side, "small", "muted", "CENTER")
    search:SetPoint("TOP", side, "TOP", 0, -RUNS_TOP)
end

local function resize()
    local width, height = main:GetWidth(), main:GetHeight() - ns.Shell.HeaderHeight() - SUMMARY_HEIGHT
    if height <= 0 then return end
    scroll:SetWidth(width)
    scroll:SetHeight(height)
    scroll:SetView(width, height)
    first, last = nil, 0
    paintItems()
end

local function build(mainFrame, sideFrame)
    main, side = mainFrame, sideFrame
    buildHeader()
    fullWidth = main:GetWidth() - Widgets.BarRoom() - 2
    cardWidth = floor((fullWidth - PAD - LABEL_WIDTH - 3 * COLUMN_GAP - CARD_PAD) / 3)
    across = max(1, floor(cardWidth / MARK_STEP))
    scroll = Widgets.ViewScroll(main, 1, 1)
    scroll:SetPoint("TOPLEFT", main, "TOPLEFT", 0, -ns.Shell.HeaderHeight() - SUMMARY_HEIGHT)
    buildSide()
    scroll.bar:HookScript("OnValueChanged", scrolled)
    empty = Widgets.Text(main, "normal", "muted", "CENTER")
    empty:SetPoint("TOP", scroll, "TOP", 0, -30)
    main:SetScript("OnSizeChanged", resize)
    resize()
    local dirty = ns.Painter("ChoicesView", function() return ns.EchoesView.Shown("choices") end, function() paint(true) end)
    ns.Watch("choices", dirty)
    ns.Watch("reset", dirty)
    ns.api:On("SERVER_ORBS", dirty)
end

function ChoicesView.Follow()
    filter, newest, selected, painted = "all", true, nil, nil
    ns.EchoesView.Open("choices")
end

ns.EchoesView.Register("choices", {
    icon = K.MEDIA .. "Choices",
    title = "CHOICES_TITLE",
    tip = "CHOICES_TIP",
    build = build,
    open = function() paint() end,
    refresh = function() paint(true) end,
})
