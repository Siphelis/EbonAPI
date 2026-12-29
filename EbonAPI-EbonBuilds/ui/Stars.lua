local _, ns = ...

local Stars = {}
ns.Stars = Stars

local COUNT = ns.Rating.TOP
local MIDDLE = math.ceil(COUNT / 2)
local ICON = "Interface\\Common\\FavoritesIcon"
local LIT = "|T" .. ICON .. ":22:22:0:0:32:32:5:23:4:22|t"
local rep = string.rep
local DIM, DIM_ALPHA = 0.4, 0.85

function Stars.Width(size, gap)
    return COUNT * (size + gap) - gap
end

function Stars.Lead(size, gap)
    return (MIDDLE - 1) * (size + gap)
end

local function tint(star, lit)
    local shade, alpha = DIM, DIM_ALPHA
    if lit then shade, alpha = 1, 1 end
    star:SetDesaturated(not lit)
    star:SetVertexColor(shade, shade, shade, alpha)
end

function Stars.Text(count)
    return count > 0 and rep(LIT, count) or tostring(count)
end

function Stars.Create(parent, size, gap, layer)
    local row = {}
    for rank = 1, COUNT do
        row[rank] = parent:CreateTexture(nil, layer or "OVERLAY")
    end
    for rank, star in ipairs(row) do
        star:SetTexture(ICON)
        star:SetTexCoord(5 / 32, 23 / 32, 4 / 32, 22 / 32)
        star:SetWidth(size)
        star:SetHeight(size)
        star:Hide()
        if rank ~= MIDDLE then
            star:SetPoint("CENTER", row[MIDDLE], "CENTER", (rank - MIDDLE) * (size + gap), 0)
        end
    end
    return row
end

function Stars.Place(row, ...)
    row[MIDDLE]:ClearAllPoints()
    row[MIDDLE]:SetPoint(...)
end

function Stars.Set(row, count)
    local before = row.count
    if before == count then return end
    row.count = count
    for rank = 1, COUNT do
        local star = row[rank]
        if not count then
            star:Hide()
        elseif not before then
            tint(star, rank <= count)
            star:Show()
        elseif (rank <= before) ~= (rank <= count) then
            tint(star, rank <= count)
        end
    end
end
