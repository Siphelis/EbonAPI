local _, ns = ...

local FilterColumn = {}
ns.FilterColumn = FilterColumn

local api = ns.api
local K = ns.K
local SOLID = K.SOLID

FilterColumn.WIDTH = 180
FilterColumn.PAD = 5
FilterColumn.GAP = 10
FilterColumn.ROWS = { 27, 158, 294, 362, 434, 502 }
FilterColumn.FILLETS = { 54, 262, 326, 398, 470 }
FilterColumn.COUNT_TOP = 343

local WIDTH, PAD = FilterColumn.WIDTH, FilterColumn.PAD
local INNER = WIDTH - 2 * PAD
local HEIGHT = 480
local START_Y = 6
local ROWS, FILLETS = FilterColumn.ROWS, FilterColumn.FILLETS
local SEARCH_DELAY = 0.25
local SEARCH_INPUT = 10
local SEARCH_STEP = 41
local GAP = 2
local ROW = 15
local LABEL_STEP = 14
local BUTTON_HEIGHT = 20

local CLASS_ICON = 30
local CLASS_GAP = 4
local CLASS_PER_ROW = 5
local GRID_WIDTH = CLASS_PER_ROW * CLASS_ICON + (CLASS_PER_ROW - 1) * CLASS_GAP

local ICON = 24
local ICON_GAP = 4
local ICON_PER_ROW = 6

local floor, ceil, min = math.floor, math.ceil, math.min
local pairs = pairs

local searches = 0

function FilterColumn.Seat(object, parent, row, up)
    object:SetPoint("CENTER", parent, "TOP", 0, (up or 0) - ROWS[row])
end

function FilterColumn.Fillet(owner, view, index)
    local fillet = ns.Widgets.Fillet(owner, WIDTH)
    ns.Widgets.Put(fillet, view, 0, FILLETS[index])
    return fillet
end

local function kit(kind, parent, spec)
    return ns.Widgets.Kit(kind, parent, spec)
end

local function noLines() end

local function notify(column)
    if column.onChange then column.onChange() end
end

local function acted(column)
    column.Refresh()
    notify(column)
end

local function title(column, group, y)
    if not group.title then return 0 end
    local fontString = column.Frame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    fontString:SetPoint("TOPLEFT", column.Frame, "TOPLEFT", PAD, -y)
    fontString:SetText(group.title)
    return LABEL_STEP
end

local function mark(icon, selected)
    icon:SetCheckedState(selected)
    icon.icon:SetDesaturated(not selected)
    icon:SetAlpha(selected and 1 or EbonAPI.Bricks.value("widgets.disabledAlpha"))
end
FilterColumn.Mark = mark

local function buildSearch(column, group, y)
    local frame = column.Frame
    local offset = title(column, group, y) > 0 and SEARCH_INPUT or 0
    searches = searches + 1
    local id = "FilterColumn.search" .. searches
    local pending

    local function fire()
        local value = pending
        pending = nil
        if value ~= nil then
            group.write(value)
            notify(column)
        end
    end

    local function schedule(_, value)
        pending = value or ""
        api:After(id, SEARCH_DELAY, fire)
    end

    local box = kit("input", frame, {
        width = INNER,
        hint = group.hint,
        onInput = schedule,
        onChange = schedule,
    })
    box:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -(y + offset))

    column.cancels[#column.cancels + 1] = function()
        pending = nil
        api:CancelAfter(id)
    end
    column.clears[#column.clears + 1] = function()
        if box.SetValue then box:SetValue("") end
    end
    column.refreshers[#column.refreshers + 1] = function()
        if pending == nil and box.edit then
            local value = group.read() or ""
            if (box.edit:GetText() or ""):lower() ~= value:lower() then
                box:SetValue(value)
            end
        end
    end
    return y + offset + SEARCH_STEP
end

local function buildClasses(column, group, y)
    local frame = column.Frame
    local top = y + title(column, group, y)
    local icons = {}
    local items = group.items
    for i = 1, #items do
        local item = items[i]
        local token = item.token
        local icon = kit("icon", frame, {
            size = CLASS_ICON,
            icon = function() return EbonAPI.ClientData.Class(token).texture end,
            text = item.name,
            tip = noLines,
            onClick = function()
                if group.read() == token then
                    group.write(nil)
                else
                    group.write(token)
                end
                acted(column)
            end,
        })
        ns.Widgets.ClassIcon(icon, token)
        local c, r = (i - 1) % CLASS_PER_ROW, floor((i - 1) / CLASS_PER_ROW)
        icon:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + 2 + c * (CLASS_ICON + CLASS_GAP),
            -(top + r * (CLASS_ICON + CLASS_GAP)))
        icons[token] = icon
    end

    local cursor = top + ceil(#items / CLASS_PER_ROW) * (CLASS_ICON + CLASS_GAP)
    local mine = group.mine
    local box = kit("checkBox", frame, {
        text = mine.text,
        width = INNER - 2,
        onChange = function(checked)
            mine.write(checked and true or false)
            acted(column)
        end,
    })
    box:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + 2, -cursor)

    column.refreshers[#column.refreshers + 1] = function()
        box:SetChecked(mine.read() == true)
        local current = group.read()
        for token, icon in pairs(icons) do
            mark(icon, token == current)
        end
    end
    return cursor + ROW + GAP
end

local function border(icon, side, color)
    local line = icon:CreateTexture(nil, "OVERLAY")
    line:SetTexture(SOLID)
    line:SetVertexColor(color[1], color[2], color[3])
    if side == 1 then
        line:SetPoint("TOPLEFT", icon, "TOPLEFT", 0, 0)
        line:SetPoint("TOPRIGHT", icon, "TOPRIGHT", 0, 0)
        line:SetHeight(1)
    elseif side == 2 then
        line:SetPoint("BOTTOMLEFT", icon, "BOTTOMLEFT", 0, 0)
        line:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 0, 0)
        line:SetHeight(1)
    elseif side == 3 then
        line:SetPoint("TOPLEFT", icon, "TOPLEFT", 0, 0)
        line:SetPoint("BOTTOMLEFT", icon, "BOTTOMLEFT", 0, 0)
        line:SetWidth(1)
    else
        line:SetPoint("TOPRIGHT", icon, "TOPRIGHT", 0, 0)
        line:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 0, 0)
        line:SetWidth(1)
    end
end

local function buildIcons(column, group, y)
    local frame = column.Frame
    local top = y + title(column, group, y)
    local items = group.items
    local count = #items
    for i = 1, count do
        local item = items[i]
        local icon = kit("icon", frame, {
            size = ICON,
            icon = item.icon,
            text = item.name,
            tip = noLines,
            onClick = function()
                item.write(not (item.read() == true))
                acted(column)
            end,
        })
        for side = 1, 4 do border(icon, side, item.border) end
        local c, r = (i - 1) % ICON_PER_ROW, floor((i - 1) / ICON_PER_ROW)
        local inRow = min(ICON_PER_ROW, count - r * ICON_PER_ROW)
        local left = PAD + 2 + (GRID_WIDTH - (inRow * ICON + (inRow - 1) * ICON_GAP)) / 2
        icon:SetPoint("TOPLEFT", frame, "TOPLEFT", left + c * (ICON + ICON_GAP), -(top + r * (ICON + ICON_GAP)))
        column.refreshers[#column.refreshers + 1] = function()
            mark(icon, item.read() == true)
        end
    end
    local rows = ceil(count / ICON_PER_ROW)
    return top + rows * (ICON + ICON_GAP) - ICON_GAP + GAP
end

local function buildReset(column, group, y)
    local button = kit("button", column.Frame, {
        text = group.text,
        width = INNER,
        height = BUTTON_HEIGHT,
        onClick = column.Reset,
    })
    button:SetPoint("TOPLEFT", column.Frame, "TOPLEFT", PAD, -y)
    column.resetClick = group.onClick
    return y + BUTTON_HEIGHT + GAP
end

local BUILDERS = {
    search = buildSearch,
    classes = buildClasses,
    icons = buildIcons,
    reset = buildReset,
}

function FilterColumn.Create(parent, groups, onChange, side)
    local column = { onChange = onChange, refreshers = {}, cancels = {}, clears = {} }
    local refreshers, cancels, clears = column.refreshers, column.cancels, column.clears

    local frame = CreateFrame("Frame", nil, parent)
    local zoneHeight = parent:GetHeight()
    if not zoneHeight or zoneHeight < 100 then zoneHeight = HEIGHT end
    frame:SetSize(WIDTH, zoneHeight)
    if side == "left" then
        frame:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
    else
        frame:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
    end
    column.Frame = frame

    local function cancelAll()
        for i = 1, #cancels do cancels[i]() end
    end

    column.Refresh = ns.Lowered(function()
        for i = 1, #refreshers do refreshers[i]() end
    end)

    function column.Reset()
        cancelAll()
        if column.resetClick then column.resetClick() end
        for i = 1, #clears do clears[i]() end
        column.Refresh()
        notify(column)
    end

    local y = groups.top or START_Y
    for i = 1, #groups do
        local build = BUILDERS[groups[i].kind]
        if not build then
            error("FilterColumn: unknown group kind " .. tostring(groups[i].kind), 2)
        end
        y = build(column, groups[i], y)
    end
    column.Bottom = y

    frame:SetScript("OnHide", cancelAll)
    column.Refresh()
    return column
end
