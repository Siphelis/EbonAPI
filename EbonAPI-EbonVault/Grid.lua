local _, ns = ...

local api = ns.api
local L = ns.L
local Toolbelt = EbonAPI.Toolbelt

local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local wipe = wipe

local Grid = {}
ns.Grid = Grid

Grid.LEAST, Grid.WIDEST, Grid.TALLEST = 4, 100, 60

local FREE = "free"
local GROUPS = {}
local frames = {}
for i, family in ipairs(Toolbelt.Families()) do GROUPS[i] = family end
GROUPS[#GROUPS + 1] = FREE

function Grid.Settings(id)
    return ns.Get(id, "spacing") or 2, ns.Get(id, "columns") or 8
end

function Grid.Look(f)
    f.win:SetAlpha(ns.Get(f.id, "alpha") or 1)
    f.win:SetScale(ns.Get(f.id, "scale") or 1)
end

function Grid.GroupOf(itemID)
    if not itemID then return FREE end
    return Toolbelt.Family(itemID)
end

local function groupName(key)
    if key == FREE then return L.EV_FAMILY_FREE end
    return Toolbelt.ClassName(key)
end

local function screenLimit(win, grid)
    local unit = UIParent:GetEffectiveScale() / max(win:GetEffectiveScale(), 0.01)
    local bottom = win:GetBottom() or 0
    local below = 0
    for i = 1, win:GetNumChildren() do
        local child = select(i, win:GetChildren())
        if child:IsShown() and child:GetBottom() then
            below = max(below, bottom - child:GetBottom())
        end
    end
    local chrome = win:GetHeight() - grid:GetHeight()
    return max(1, floor(UIParent:GetHeight() * unit - chrome - below))
end

local function readBlocks(f, count)
    local blocks, at = wipe(f.blocks), wipe(f.blockAt)
    local bagBreak = not f.grouped and ns.Get(f.id, "bagBreak")
    for i = 1, count do
        local cell = f.cells[i]
        local key = f.grouped and f.groupAt[cell.bag][cell.slot] or bagBreak and cell.bag or FREE
        local index = at[key]
        if not index then
            index = #blocks + 1
            at[key], blocks[index] = index, 0
        end
        blocks[index] = blocks[index] + 1
    end
end

local function rowsAt(blocks, columns)
    local rows = 0
    for i = 1, #blocks do rows = rows + ceil(blocks[i] / columns) end
    return rows
end

local function columnsFor(blocks, rows, most)
    local columns = min(Grid.LEAST, most)
    rows = max(rows, rowsAt(blocks, most))
    while columns < most and rowsAt(blocks, columns) > rows do columns = columns + 1 end
    return columns
end

local function blocksOf(id)
    local blocks = ns.Get(id, "blocks")
    if blocks and #blocks > 0 then return blocks end
    if id ~= "inventory" then return nil end
    local count, bags = 0, ns.Bags.For(id)
    for i = 1, #bags do count = count + (GetContainerNumSlots(bags[i]) or 0) end
    return count > 0 and { count } or nil
end

function Grid.Columns(id)
    local f = frames[id]
    if f and f.count > 0 and f.win:IsShown() then return f.perRow end
    local _, columns = Grid.Settings(id)
    return columns
end

function Grid.Rows(id)
    local blocks = blocksOf(id)
    return blocks and rowsAt(blocks, Grid.Columns(id))
end

function Grid.Choose(id, key, value)
    ns.Put(id, "chosen", true)
    ns.Set(id, "columns", key == "rows" and columnsFor(blocksOf(id), value, Grid.WIDEST) or value)
end

local function columnsIn(f, width)
    local spacing = Grid.Settings(f.id)
    local room = width / max(f.win:GetEffectiveScale(), 0.01) - 2 * ns.SkinValue("kit.padding", 8)
        - f.scroll.bar:GetWidth() - ns.Column.Room(f, screenLimit(f.win, f.grid))
    return max(1, min(Grid.WIDEST, floor((room + spacing) / (ns.CellSize() + spacing))))
end

local function widest(f)
    return max(f.perRow or 1, columnsIn(f, ns.Vault.Room(f.id)))
end

local function headingAt(f, index)
    local heading = f.headings[index]
    if not heading then
        heading = api:Create("heading", f.host, {
            width = 1,
            text = function() return groupName(f.headingKeys[index]) end,
        })
        f.headings[index] = heading
    end
    return heading
end

local function placeFamilies(f, count, size, spacing, perRow)
    local width = perRow * size + (perRow - 1) * spacing
    local step = size + spacing
    local gap = ns.Gap()
    local y, used = 0, 0
    for g = 1, #GROUPS do
        local key = GROUPS[g]
        local n = 0
        for i = 1, count do
            local cell = f.cells[i]
            if f.groupAt[cell.bag][cell.slot] == key then
                if n == 0 then
                    if used > 0 then y = y + gap end
                    used = used + 1
                    f.headingKeys[used] = key
                    local heading = headingAt(f, used)
                    heading.spec.width = width
                    heading:Refresh()
                    heading:ClearAllPoints()
                    heading.vY = -y
                    heading:SetPoint("TOPLEFT", f.host, "TOPLEFT", 0, -y)
                    heading:Show()
                    y = y + heading:GetHeight() + gap
                end
                cell:ClearAllPoints()
                cell.vX, cell.vY = (n % perRow) * step, -(y + floor(n / perRow) * step)
                cell:SetPoint("TOPLEFT", f.host, "TOPLEFT", cell.vX, cell.vY)
                cell:Show()
                n = n + 1
            end
        end
        if n > 0 then y = y + (floor((n - 1) / perRow) + 1) * step - spacing end
    end
    return width, max(1, y), used
end

local function placeCells(f, count, size, spacing, perRow, bagBreak)
    local col, row, last = 0, 0, nil
    for i = 1, count do
        local cell = f.cells[i]
        local bag = cell.bag
        if bagBreak and last ~= nil and bag ~= last and col > 0 then
            col = 0
            row = row + 1
        end
        last = bag
        cell:ClearAllPoints()
        cell.vX, cell.vY = col * (size + spacing), -row * (size + spacing)
        cell:SetPoint("TOPLEFT", f.host, "TOPLEFT", cell.vX, cell.vY)
        cell:Show()
        col = col + 1
        if col >= perRow then
            col = 0
            row = row + 1
        end
    end
    local rows = row + (col > 0 and 1 or 0)
    return perRow * size + (perRow - 1) * spacing, max(1, rows * (size + spacing) - spacing)
end

local function lay(f, perRow)
    local size, spacing = ns.CellSize(), (Grid.Settings(f.id))
    local count, used = f.count, 0
    f.perRow = perRow
    if f.grouped then
        f.contentW, f.contentH, used = placeFamilies(f, count, size, spacing, perRow)
    else
        f.contentW, f.contentH = placeCells(f, count, size, spacing, perRow, ns.Get(f.id, "bagBreak"))
    end
    for i = used + 1, #f.headings do f.headings[i]:Hide() end
end

function Grid.Place(f, count)
    f.count = count
    readBlocks(f, count)
    if count == 0 then
        for i = 1, #f.headings do f.headings[i]:Hide() end
        f.contentW, f.contentH = 1, 1
        return
    end
    local _, columns = Grid.Settings(f.id)
    local chosen = ns.Get(f.id, "chosen")
    f.most = min(count, chosen and widest(f) or columnsIn(f, UIParent:GetWidth() * UIParent:GetEffectiveScale()))
    lay(f, chosen and columns > f.most and columnsFor(f.blocks, 1, f.most) or max(1, min(columns, f.most)))
end

local function rehost(f, host)
    if host == f.host then return end
    f.host = host
    for i = 1, #f.cells do
        local cell = f.cells[i]
        f.adopt(cell, host)
        cell:ClearAllPoints()
        cell:SetPoint("TOPLEFT", host, "TOPLEFT", cell.vX or 0, cell.vY or 0)
    end
    for i = 1, #f.headings do
        local heading = f.headings[i]
        heading:SetParent(host)
        heading:ClearAllPoints()
        heading:SetPoint("TOPLEFT", host, "TOPLEFT", 0, heading.vY or 0)
    end
end

local function fit(f, width, height)
    local wide, high = ns.Column.Place(f, height)
    local need = max(width + wide, 5 * ns.CellSize())
    ns.SizeOf(f.grid, need, max(height, high))
    f.bands(need)
    f.win:Layout()
    local inner = f.win:GetWidth() - 2 * ns.SkinValue("kit.padding", 8)
    if inner > need then
        ns.SizeOf(f.grid, inner)
        f.bands(inner)
        f.win:Layout()
    end
end

local function widen(f, limit)
    if f.count == 0 or f.perRow >= f.most then return false end
    local step = ns.CellSize() + Grid.Settings(f.id)
    local extra = f.contentH - rowsAt(f.blocks, f.perRow) * step
    lay(f, max(f.perRow, columnsFor(f.blocks, floor((limit - extra) / step), f.most)))
    return true
end

local function note(f)
    if f.count == 0 then return end
    local rows = rowsAt(f.blocks, f.perRow)
    ns.Put(f.id, "blocks", f.blocks)
    if ns.Get(f.id, "chosen") then
        ns.Put(f.id, "chosen", nil)
        ns.Put(f.id, "columns", f.perRow)
    end
    if f.perRow ~= f.toldColumns or rows ~= f.toldRows then
        f.toldColumns, f.toldRows = f.perRow, rows
        api:RefreshOptions()
    end
end

function Grid.Arrange(f)
    local scroll, win = f.scroll, f.win
    local offset = scroll:Offset()
    fit(f, f.contentW, f.contentH)
    local limit = screenLimit(win, f.grid)
    if f.contentH > limit and widen(f, limit) then
        fit(f, f.contentW, f.contentH)
        limit = screenLimit(win, f.grid)
    end
    note(f)
    local width, height = f.contentW, f.contentH
    local scrolling = height > limit
    f.shownH = min(height, limit)
    if scrolling then
        width = width + scroll.bar:GetWidth()
        fit(f, width, limit)
    end
    rehost(f, scrolling and scroll.child or f.grid.body)
    scroll:SetWidth(width)
    scroll:SetHeight(f.shownH)
    scroll:SetView(f.contentW, f.shownH)
    scroll:SetContentHeight(height)
    scroll:SetOffset(scrolling and offset or 0)
    if scrolling then scroll:Show() else scroll:Hide() end
    local scale, tall = win:GetEffectiveScale(), win:GetHeight()
    if f.shapeHeight ~= tall or f.shapeScale ~= scale then
        f.shapeHeight, f.shapeScale = tall, scale
        if win:IsShown() and not f.pull then ns.Vault.Place() end
    end
end

local function resize(f, dx, dy)
    if f.count == 0 then return end
    local step = ns.CellSize() + Grid.Settings(f.id)
    local pull = f.pull
    if not pull then
        pull = { columns = f.perRow, rows = rowsAt(f.blocks, f.perRow), most = min(f.count, widest(f)), steps = 0 }
        f.pull = pull
    end
    local key, steps = "columns", floor(dx / step + 0.5)
    local least, most = Grid.LEAST, pull.most
    if dy ~= 0 then
        key, steps = "rows", floor(dy / step + 0.5)
        least, most = 1, rowsAt(f.blocks, Grid.LEAST)
    end
    if steps == pull.steps then return end
    pull.steps = steps
    Grid.Choose(f.id, key, max(least, min(most, pull[key] + steps)))
end

local function resized(f)
    if not f.pull then return end
    f.pull = nil
    ns.Vault.Place()
end

function Grid.Window(f, spec)
    spec.portrait = true
    spec.shown = false
    spec.groundAlpha = function() return ns.Get("global", "groundAlpha") end
    spec.onResize = function(_, dx, dy) resize(f, dx, dy) end
    spec.onResized = function() resized(f) end
    local win = api:Window(f.id, spec)
    if win.close then
        win.close.onClick = function() win:Close() end
    end
    f.win = win
    frames[f.id] = f
    ns.Filters.Attach(f, win)
    f.grid = win:Add("bar", { layout = "NONE", width = 1, height = 1 })
    f.host = f.grid.body
    f.scroll = EbonAPI.Bricks.create("scroll", f.grid.body)
    f.scroll:SetMode("VERTICAL")
    f.scroll:SetPoint("TOPLEFT", f.grid.body, "TOPLEFT", 0, 0)
    f.scroll:Hide()
    f.cells, f.headings, f.headingKeys, f.groupAt, f.blocks, f.blockAt = {}, {}, {}, {}, {}, {}
    f.count = 0
    f.contentW, f.contentH, f.shownH = 1, 1, 1
    return win
end
