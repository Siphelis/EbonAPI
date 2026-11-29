local _, ns = ...

local Stars = {}
ns.Stars = Stars

local TEXTURE = "Interface\\Common\\FavoritesIcon"
local LEFT, RIGHT, TOP, BOTTOM = 0.15625, 0.71875, 0.125, 0.6875
local COUNT = ns.Rating.TOP

Stars.COUNT = COUNT

local MIDDLE = math.ceil(COUNT / 2)

function Stars.Width(size, gap)
    return COUNT * size + (COUNT - 1) * gap
end

function Stars.Lead(size, gap)
    return (MIDDLE - 1) * (size + gap)
end

function Stars.Create(parent, size, gap, layer)
    local row = {}
    for i = 1, COUNT do
        local t = parent:CreateTexture(nil, layer or "OVERLAY")
        t:SetTexture(TEXTURE)
        t:SetTexCoord(LEFT, RIGHT, TOP, BOTTOM)
        t:SetWidth(size)
        t:SetHeight(size)
        t:Hide()
        row[i] = t
    end
    for i = MIDDLE - 1, 1, -1 do
        row[i]:SetPoint("RIGHT", row[i + 1], "LEFT", -gap, 0)
    end
    for i = MIDDLE + 1, COUNT do
        row[i]:SetPoint("LEFT", row[i - 1], "RIGHT", gap, 0)
    end
    return row
end

function Stars.Place(row, point, relative, relativePoint, x, y)
    local middle = row[MIDDLE]
    middle:ClearAllPoints()
    middle:SetPoint(point, relative, relativePoint, x, y)
end

function Stars.Set(row, count)
    if row.count == count then return end
    row.count = count
    for i = 1, COUNT do
        local t = row[i]
        if count then
            local lit = i <= count
            t:SetDesaturated(not lit)
            if lit then
                t:SetVertexColor(1, 1, 1, 1)
            else
                t:SetVertexColor(0.4, 0.4, 0.4, 0.85)
            end
            t:Show()
        else
            t:Hide()
        end
    end
end
