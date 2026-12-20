local _, ns = ...

local Sel = {}
ns.GuildSelection = Sel

Sel.MAX = 6
Sel.PER_LINE = 3

function Sel.New()
    return {}
end

function Sel.Single(sel, tab)
    for i = #sel, 1, -1 do
        sel[i] = nil
    end
    sel[1] = tab
end

local function indexOf(sel, tab)
    for i = 1, #sel do
        if sel[i] == tab then
            return i
        end
    end
    return nil
end

function Sel.Has(sel, tab)
    return indexOf(sel, tab) ~= nil
end

function Sel.Count(sel)
    return #sel
end

function Sel.List(sel)
    local out = {}
    for i = 1, #sel do
        out[i] = sel[i]
    end
    table.sort(out)
    return out
end

function Sel.Toggle(sel, tab, max)
    local at = indexOf(sel, tab)
    if at then
        if #sel <= 1 then
            return "last"
        end
        table.remove(sel, at)
        return "removed"
    end
    if #sel >= (max or Sel.MAX) then
        return "full"
    end
    sel[#sel + 1] = tab
    return "added"
end

local function fitting(room, size, gap)
    return math.max(1, math.floor((room + gap) / (size + gap)))
end

function Sel.Layout(wanted)
    if wanted == "vertical" then
        return "vertical"
    end
    return "horizontal"
end

function Sel.Grid(layout, count, blockWidth, blockHeight, gap, roomWidth, roomHeight)
    local across = fitting(roomWidth, blockWidth, gap)
    if layout == "vertical" then
        local rows = math.min(Sel.PER_LINE, fitting(roomHeight, blockHeight, gap))
        rows = math.min(count, math.max(rows, math.ceil(count / across)))
        return math.ceil(count / rows), rows
    end
    local cols = math.min(Sel.PER_LINE, count, across)
    return cols, math.ceil(count / cols)
end

function Sel.Origin(layout, k, blockWidth, blockHeight, gap, cols, rows)
    local col, row
    if layout == "vertical" then
        col, row = math.floor((k - 1) / rows), (k - 1) % rows
    else
        col, row = (k - 1) % cols, math.floor((k - 1) / cols)
    end
    return col * (blockWidth + gap), row * (blockHeight + gap)
end

function Sel.Size(blockWidth, blockHeight, gap, cols, rows)
    return cols * blockWidth + (cols - 1) * gap, rows * blockHeight + (rows - 1) * gap
end
