local _, ns = ...

local api = ns.api

local WINDOW_ID = "main"
local CONTENT_H = 536
local COL_W = 444
local COL_X = 61
local CONTENT_W = COL_X + COL_W
local LINE_X = 48
local LINE_H = 502
local LINE_ALPHA = 0.5
local WAIT_ALPHA = 0.6
local ROW_H = 22
local ROW_GAP = 8
local MESSAGE_H = 16
local CELL_H = 48
local CELL_GAP = 8
local COLUMNS = 2
local HEADING_H = 18
local HEADING_GAP = 6
local KIND_DELAY = 0.3
local KIND_TRIES = 10
local JUMP_LIFT = 5
local GRID_BOTTOM = 502
local BAR_Y = 510
local BAR_H = 26
local MAX_TABS = 12
local RULE_Y = 505
local CHIP_ICON = 20
local COIN_ICON = 14
local CHIP_TEXT_GAP = 6
local CHIP_GAP = 16
local CHIP_GAP_MIN = 4

local win, content, left, row, line, group, message, note, footer
local cells = {}
local chips = {}
local headings = {}
local jumps
local marks = {}
local gridTop = 0
local waitTab
local waitCount = 0
local relist
local hotLeft, hotRow = false, false
local barDirty = false
local gridDirty = false
local drawn
local watcher

local function state()
    return ns.Session.Get()
end

local function live()
    local s = state()
    return s ~= nil and s.phase == "ready"
end

local function updateHot()
    ns.Session.Hot(hotLeft or hotRow)
end

local function messageText(s)
    if s.block == "combat" then return ns.L.MT_BLOCKED_COMBAT end
    if s.block == "target" then return ns.L.MT_BLOCKED_TARGET end
    if s.timeout then return ns.L.MT_BLOCKED_TIMEOUT end
    return nil
end

local function show(frame, on)
    if on then frame:Show() else frame:Hide() end
end

local function aligned(element, horizontal)
    element.text:SetJustifyH(horizontal)
    element.text:SetJustifyV("MIDDLE")
end

local function currencyDef(read)
    return {
        anchor = "ANCHOR_TOP",
        key = function(owner)
            local link, name, count = read(owner)
            return tostring(link or name) .. ":" .. tostring(count)
        end,
        fill = function(owner, tip)
            local link, name, count = read(owner)
            if link then
                tip:SetHyperlink(link)
            else
                tip:SetText(name or "")
            end
            tip:AddLine(format(ns.L.MT_OWNED, tostring(count)))
        end,
    }
end

local chipTip = currencyDef(function(chip)
    return chip.link, chip.title, chip.owned
end)

local function newChip()
    local chip = CreateFrame("Frame", nil, footer)
    chip:SetHeight(BAR_H)
    chip:EnableMouse(true)
    EbonAPI.Tip.bind(chip, chipTip)
    local edge = chip:CreateTexture(nil, "BORDER")
    edge:SetTexture(EbonAPI.Bricks.media("solid"))
    EbonAPI.Palette.paint(edge, "SetVertexColor", "borderDim")
    edge:SetWidth(CHIP_ICON + 2)
    edge:SetHeight(CHIP_ICON + 2)
    edge:SetPoint("RIGHT", chip, "RIGHT", 0, 0)
    chip.edge = edge
    chip.icon = chip:CreateTexture(nil, "ARTWORK")
    chip.icon:SetPoint("CENTER", edge, "CENTER", 0, 0)
    chip.count = EbonAPI.Bricks.text(chip, "normal", "text")
    chip.count:SetPoint("RIGHT", edge, "LEFT", -CHIP_TEXT_GAP, 0)
    return chip
end

local function updateBar()
    barDirty = false
    if not footer or not live() then return end
    local room, right = COL_W, 0
    local list = ns.Merchant.Currencies()
    if ns.Merchant.UsesMoney() then
        local coins = ns.Merchant.Coins(GetMoney())
        for i = 1, #coins do
            list[#list + 1] = { texture = coins[i].texture, owned = coins[i].amount, plain = true }
        end
    end
    for i = 1, #list do
        local c = list[i]
        local chip = chips[i] or newChip()
        chips[i] = chip
        chip.link = c.link
        chip.title = c.name
        chip.owned = c.owned or 0
        chip:EnableMouse(not c.plain)
        local size, crop = c.plain and COIN_ICON or CHIP_ICON, c.plain and 0 or 0.08
        chip.icon:SetTexture(c.texture)
        chip.icon:SetWidth(size)
        chip.icon:SetHeight(size)
        chip.icon:SetTexCoord(crop, 1 - crop, crop, 1 - crop)
        chip.edge:SetWidth(size + 2)
        chip.edge:SetHeight(size + 2)
        EbonAPI.Palette.alpha(chip.edge, c.plain and 0 or 1)
        chip.count:SetText(tostring(chip.owned))
        EbonAPI.Palette.paint(chip.count, "SetTextColor", chip.owned > 0 and "text" or "muted")
        local width = size + 2 + CHIP_TEXT_GAP + chip.count:GetStringWidth()
        chip:SetWidth(width)
        room = room - width
    end
    local gap = math.max(CHIP_GAP_MIN, math.min(CHIP_GAP, room / math.max(1, #list - 1)))
    for i = #list, 1, -1 do
        local chip = chips[i]
        chip:ClearAllPoints()
        chip:SetPoint("RIGHT", footer, "RIGHT", -right, 0)
        chip:Show()
        right = right + chip:GetWidth() + gap
    end
    for i = #list + 1, #chips do
        chips[i]:Hide()
    end
end

local function separator(parent)
    local texture = parent:CreateTexture(nil, "ARTWORK")
    texture:SetTexture(EbonAPI.Bricks.media("solid"))
    EbonAPI.Palette.paint(texture, "SetVertexColor", "borderDim")
    EbonAPI.Palette.alpha(texture, LINE_ALPHA)
    return texture
end

local function placeJumps(list)
    marks = list
    local tabs = {}
    for i = 1, #list do
        tabs[i] = { id = i, icon = list[i].icon, tip = list[i].title }
    end
    jumps:ClearAllPoints()
    jumps:SetPoint("TOPLEFT", content.body, "TOPLEFT", COL_X, -gridTop)
    jumps:SetRoom(GRID_BOTTOM - gridTop)
    jumps:SetTabs(tabs)
    jumps:Select(nil)
    show(jumps, #list > 0)
end

local function newCell()
    return api:Create("itemCell", group.body, {
        onClick = function(self, button)
            if live() then ns.Merchant.Click(self, button) end
        end,
        onDrag = function(self)
            if live() then ns.Merchant.Drag(self) end
        end,
        onEnter = function(self)
            if live() then
                ns.Merchant.Enter(self)
            else
                ns.Merchant.Preview(self, self.shownLink)
            end
        end,
        onLeave = function(self) ns.Merchant.Leave(self) end,
        onCostEnter = function(_, hit, cost)
            EbonAPI.Tip.show(hit, currencyDef(function()
                return cost.link, cost.name, cost:owned()
            end))
        end,
        onCostLeave = function(self) ns.Merchant.Leave(self) end,
    })
end

local function newHeading()
    local heading = EbonAPI.Bricks.text(group.body, "normal", "heading")
    heading.rule = separator(group.body)
    heading.rule:SetHeight(1)
    heading.rule:SetPoint("LEFT", heading, "RIGHT", HEADING_GAP, 0)
    return heading
end

local function placeHeading(index, title, x, y, width)
    local heading = headings[index] or newHeading()
    headings[index] = heading
    heading:SetText(title)
    heading:ClearAllPoints()
    heading:SetPoint("LEFT", group.body, "TOPLEFT", x, -y - HEADING_H / 2)
    heading.rule:SetWidth(math.max(1, width - heading:GetStringWidth() - HEADING_GAP))
    heading:Show()
    heading.rule:Show()
end

local function placeCell(index, item, x, y, width)
    local cell = cells[index] or newCell()
    cells[index] = cell
    cell.shownLink = item.link
    cell:ClearAllPoints()
    cell:SetWidth(width)
    cell:SetHeight(CELL_H)
    cell:SetPoint("TOPLEFT", group.body, "TOPLEFT", x, -y)
    if live() then
        ns.Merchant.Bind(cell, item.index)
    else
        cell.UpdateTooltip = nil
    end
    cell:SetItem({
        texture = item.texture,
        name = item.name,
        color = item.color,
        costs = item.costs,
        count = item.quantity,
        stock = (item.stock and item.stock >= 0) and item.stock or nil,
        dimmed = not item.usable,
    })
    cell:Show()
end

local function awaitKinds(complete)
    api:CancelAfter("kinds")
    local s = state()
    local tab = s and (s.left .. ":" .. (s.sub or 0))
    if tab ~= waitTab then waitTab, waitCount = tab, 0 end
    if complete or not live() or waitCount >= KIND_TRIES then return end
    waitCount = waitCount + 1
    api:After("kinds", KIND_DELAY, function()
        if win:IsShown() and live() then relist() end
    end)
end

local function fillGrid(list)
    local groups, complete = ns.Merchant.Groups(list)
    awaitKinds(complete)
    if not complete and live() and waitCount < KIND_TRIES then groups = { { items = list } } end
    local width = group.kitScroll and group.kitScroll.viewWidth or 0
    if width <= 1 then width = COL_W end
    local list = {}
    for g = 1, #groups do
        if groups[g].title then list[#list + 1] = { title = groups[g].title, icon = groups[g].icon } end
    end
    placeJumps(list)
    local x0 = #list > 0 and jumps:GetWidth() + CELL_GAP or 0
    width = width - x0
    local cellW = math.floor((width - (COLUMNS - 1) * CELL_GAP) / COLUMNS)
    local used, titled, y = 0, 0, 0
    for g = 1, #groups do
        local items = groups[g].items
        if groups[g].title then
            titled = titled + 1
            list[titled].offset = y
            placeHeading(titled, groups[g].title, x0, y, width)
            y = y + HEADING_H + HEADING_GAP
        end
        for i = 1, #items do
            used = used + 1
            placeCell(used, items[i], x0 + ((i - 1) % COLUMNS) * (cellW + CELL_GAP),
                y + math.floor((i - 1) / COLUMNS) * (CELL_H + CELL_GAP), cellW)
        end
        y = y + math.ceil(#items / COLUMNS) * (CELL_H + CELL_GAP)
    end
    for i = used + 1, #cells do
        cells[i]:Clear()
        cells[i]:Hide()
    end
    for i = titled + 1, #headings do
        headings[i]:Hide()
        headings[i].rule:Hide()
    end
    local height = math.max(1, y - CELL_GAP)
    group.body:SetHeight(height)
    if group.kitScroll then group.kitScroll:SetContentHeight(height) end
end

local function layout(s)
    local y = 0
    local hasRow = #s.subs > 0
    show(row, hasRow)
    if hasRow then
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", content.body, "TOPLEFT", COL_X, 0)
        y = ROW_H + ROW_GAP
    end
    local text = messageText(s)
    message.shown = text
    message:Refresh()
    show(message, text ~= nil)
    if text then
        message:ClearAllPoints()
        message:SetPoint("TOPLEFT", content.body, "TOPLEFT", COL_X, -y)
        y = y + MESSAGE_H + ROW_GAP
    end
    group.spec.height = GRID_BOTTOM - y
    gridTop = y
    group:ClearAllPoints()
    group:SetPoint("TOPLEFT", content.body, "TOPLEFT", COL_X, -y)
    group:Layout()
    local ready = s.phase == "ready"
    local list
    if ready then
        list = ns.Merchant.List()
        ns.Session.Keep(list)
    else
        list = ns.Session.Kept()
    end
    local filled = list ~= nil and #list > 0
    if filled and list ~= drawn then fillGrid(list) end
    drawn = filled and list or nil
    group:SetAlpha(ready and 1 or WAIT_ALPHA)
    local noteText
    if ready and not filled then
        noteText = ns.L.MT_EMPTY
    elseif s.phase == "loading" and not filled then
        noteText = ns.L.MT_LOADING
    end
    show(group, filled)
    if not filled then placeJumps({}) end
    note.shown = noteText
    note:Refresh()
    note:ClearAllPoints()
    note:SetPoint("TOPLEFT", content.body, "TOPLEFT", COL_X, -y)
    note.spec.height = GRID_BOTTOM - y
    note:SetHeight(GRID_BOTTOM - y)
    show(note, noteText ~= nil)
end

relist = function()
    layout(state())
end

local function onWatch(self)
    self:SetScript("OnUpdate", nil)
    if not (win and win:IsShown() and live()) then
        gridDirty = false
        return
    end
    if gridDirty then
        gridDirty = false
        layout(state())
    end
    if barDirty then updateBar() end
end

local function shortNames(subs)
    local short, full, seen, twice = {}, {}, {}, false
    for i = 1, #subs do
        local label = subs[i].label
        local name = label:match("^(.-%S)%s*%(.+%)$") or label
        full[i], short[i] = label, name
        twice = twice or seen[name] ~= nil
        seen[name] = true
    end
    return twice and full or short
end

local function fillTabs(s)
    local list = {}
    for i = 1, #s.tabs do
        local t = s.tabs[i]
        list[i] = { id = t.index, icon = t.icon, tip = t.label }
    end
    left:SetTabs(list)
    left:Select(s.left)
    local subs, names = {}, shortNames(s.subs)
    for i = 1, #s.subs do
        local t = s.subs[i]
        subs[i] = { id = t.index, text = names[i], tip = t.label }
    end
    row:SetTabs(subs)
    row:Select(s.sub)
    local blocked = s.block ~= nil
    left:SetDisabled(blocked)
    row:SetDisabled(blocked)
end

local function build()
    if win then return end
    win = api:Window(WINDOW_ID, {
        matter = "portrait",
        text = function()
            local s = state()
            return s and s.name or ""
        end,
        subtitle = function()
            local s = state()
            return s and s.greeting or ""
        end,
        shown = false,
        point = { "CENTER", UIParent, "CENTER", 0, 0 },
    })
    content = win:Add("bar", { layout = "NONE", width = CONTENT_W, height = CONTENT_H })
    local body = content.body
    left = api:Create("iconTabs", body, {
        passive = true,
        onSelect = function(_, id) ns.Session.Go(id) end,
        onHot = function(_, id)
            hotLeft = id ~= nil
            updateHot()
        end,
    })
    left:SetPoint("TOPLEFT", body, "TOPLEFT", 0, 0)
    row = api:Create("tabRow", body, {
        passive = true,
        width = COL_W,
        onSelect = function(_, id)
            local s = state()
            if s then ns.Session.Go(s.left, id) end
        end,
        onHot = function(_, id)
            hotRow = id ~= nil
            updateHot()
        end,
    })
    row:SetWidth(COL_W)
    row:SetPoint("TOPLEFT", body, "TOPLEFT", COL_X, 0)
    line = separator(body)
    line:SetWidth(1)
    line:SetHeight(LINE_H)
    line:SetPoint("TOPLEFT", body, "TOPLEFT", LINE_X, 0)
    message = api:Create("text", body, {
        width = COL_W,
        height = MESSAGE_H,
        color = "heading",
        text = function(self) return self.shown or "" end,
    })
    message:Hide()
    group = api:Create("bar", body, { layout = "NONE", scroll = "VERTICAL", width = COL_W, height = GRID_BOTTOM })
    group:SetPoint("TOPLEFT", body, "TOPLEFT", COL_X, 0)
    note = api:Create("text", body, {
        width = COL_W,
        height = GRID_BOTTOM,
        color = "muted",
        text = function(self) return self.shown or "" end,
    })
    aligned(note, "CENTER")
    note:Hide()
    footer = CreateFrame("Frame", nil, body)
    footer:SetWidth(COL_W)
    footer:SetHeight(BAR_H)
    footer:SetPoint("TOPLEFT", body, "TOPLEFT", COL_X, -BAR_Y)
    local rule = separator(body)
    rule:SetWidth(COL_W)
    rule:SetHeight(1)
    rule:SetPoint("TOPLEFT", body, "TOPLEFT", COL_X, -RULE_Y)
    jumps = api:Create("iconTabs", body, {
        size = "small",
        onSelect = function(self, id)
            self:Select(nil)
            local mark = marks[id]
            if mark and group.kitScroll then group.kitScroll:SetOffset(mark.offset) end
        end,
    })
    jumps:SetFrameLevel(group:GetFrameLevel() + JUMP_LIFT)
    jumps:Hide()
    win:SetHoles({ left, row })
    watcher = CreateFrame("Frame")
    watcher:SetScript("OnEvent", function(self, event)
        if event == "MERCHANT_UPDATE" then gridDirty = true end
        barDirty = true
        self:SetScript("OnUpdate", onWatch)
    end)
    win:HookScript("OnShow", function()
        watcher:RegisterEvent("MERCHANT_UPDATE")
        watcher:RegisterEvent("BAG_UPDATE")
        watcher:RegisterEvent("PLAYER_MONEY")
    end)
    win:HookScript("OnHide", function()
        watcher:UnregisterAllEvents()
        watcher:SetScript("OnUpdate", nil)
        hotLeft, hotRow = false, false
        if state() then ns.Session.Close() end
    end)
end

local function update()
    local s = state()
    if not s then
        if win and win:IsShown() then win:Hide() end
        return
    end
    if #s.tabs > MAX_TABS then
        ns.Session.Original()
        return
    end
    build()
    win:SetPortraitUnit("npc")
    win:Refresh()
    fillTabs(s)
    layout(s)
    updateBar()
    if not win:IsShown() then win:Show() end
end

ns.Session.OnChange(update)
