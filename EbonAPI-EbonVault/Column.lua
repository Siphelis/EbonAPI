local _, ns = ...

local BagPieces = EbonAPI.BagPieces

local Column = {}
ns.Column = Column

local function hover(f, bag)
    local glow = EbonAPI.Kit.glow
    for _, cell in pairs(f.cells) do
        if cell:IsShown() then glow[bag and cell.bag == bag and "on" or "off"](cell) end
    end
end

local function wanted(f)
    return f.column ~= nil and (f.needsColumn or ns.Get(f.id, "showBags")) and true or false
end

function Column.Attach(f, spec)
    spec.hidden = function(bag) return f.hidden()[bag] == true end
    spec.onHover = function(bag) hover(f, bag) end
    spec.onToggle = function(bag)
        local copy = {}
        for key, value in pairs(f.hidden()) do copy[key] = value end
        copy[bag] = not copy[bag] or nil
        PlaySound(copy[bag] and "igMainMenuOptionCheckBoxOff" or "igMainMenuOptionCheckBoxOn")
        ns.Set(f.id, "hiddenBags", copy)
    end
    spec.onClosed = function() f.arrange() end
    f.column = BagPieces.Column(f.grid.body, spec)
end

function Column.Fill(f, ids)
    if f.column then f.column:Fill(ids) end
end

function Column.Light(f, light)
    if f.column then f.column:SetLight(light) end
end

function Column.Place(f, height)
    local column = f.column
    local wide, high = 0, 0
    if column and (wanted(f) or column:Closing()) then wide, high = column:Place(height) end
    if wide > 0 then
        column:ClearAllPoints()
        column:SetPoint("TOPRIGHT", f.grid, "TOPRIGHT", 0, 0)
        column:Show()
        wide = wide + ns.Gap()
    elseif column then
        column:Hide()
    end
    f.columnWidth = wide
    return wide, high
end

function Column.Room(f, height)
    return wanted(f) and f.column:Span(height) + ns.Gap() or 0
end

function Column.Toggle(f)
    if not f.column then return end
    if wanted(f) then
        f.arrange()
        f.column:Slide(true)
    elseif f.column:IsShown() then
        f.column:Slide(false)
    end
end
