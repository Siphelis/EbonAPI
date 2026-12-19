local _, ns = ...

local Sel = {}
ns.GuildSelection = Sel

Sel.MAX = 6
Sel.PER_ROW = 3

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

function Sel.PerRow(count, blockWidth, gap, pad, screenWidth)
    local fit = math.floor((screenWidth - 2 * pad + gap) / (blockWidth + gap))
    return math.max(1, math.min(Sel.PER_ROW, count, fit))
end

function Sel.Layout(wanted)
    if wanted == "vertical" then
        return "vertical"
    end
    return "horizontal"
end

function Sel.Origin(layout, k, blockWidth, blockHeight, gap, perRow)
    if layout == "vertical" then
        return 0, (k - 1) * (blockHeight + gap)
    end
    perRow = perRow or Sel.PER_ROW
    local col = (k - 1) % perRow
    local row = math.floor((k - 1) / perRow)
    return col * (blockWidth + gap), row * (blockHeight + gap)
end

function Sel.Size(layout, count, blockWidth, blockHeight, gap, perRow)
    if layout == "vertical" then
        return blockWidth, count * blockHeight + (count - 1) * gap
    end
    perRow = perRow or Sel.PER_ROW
    local cols = math.min(count, perRow)
    local rows = math.ceil(count / perRow)
    return cols * blockWidth + (cols - 1) * gap, rows * blockHeight + (rows - 1) * gap
end
