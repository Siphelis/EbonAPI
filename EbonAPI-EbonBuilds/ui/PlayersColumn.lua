local _, ns = ...

local Column = {}
ns.PlayersColumn = Column

local K = ns.K
local L = ns.L
local Widgets = ns.Widgets
local Put, Kit, OnLook, Color = Widgets.Put, Widgets.Kit, Widgets.OnLook, Widgets.Color
local floor, max, min = math.floor, math.max, math.min

local WIDTH = 170
local MIN_STEP = 16
local ERROR_HEIGHT = 24
local ROW_HEIGHT = 20
local CLASS_STEP = 24
local CLASS_ICON = 20
local ROLE_ICON = 18
local ROLE_STEP = 24
local ROLE_LEVEL = 6
local ROLE_X = 30
local COUNT_WIDTH = 28
local LINE_ALPHA = 0.6
local DIM_ALPHA = 0.35
local MINE_Y = 0
local FAVORITE_Y = 22
local WISH_Y = 44
local LINE_Y = 66
local CLASSES_Y = 72
local MARK_X, MARK_SIZE = 10, 17
local INPUT_HEIGHT = 48
local BUTTON_HEIGHT = 22
local IMPORT_HEIGHT = 28 + INPUT_HEIGHT + 4 + BUTTON_HEIGHT + 4 + ERROR_HEIGHT
local IMPORT_GAP = 6

local MINE = { kind = "mine" }
local FAVORITES = { kind = "favorites" }
local WISHES = { kind = "wishes" }

local column = {
    rows = {},
    roleKeys = {},
    roleIcons = {},
    importable = false,
    mineTotal = 0,
    favoritesTotal = 0,
    wishesTotal = 0,
}

local function line(frame, y)
    local tex = frame:CreateTexture(nil, "ARTWORK")
    tex:SetHeight(1)
    tex:SetWidth(WIDTH)
    Put(tex, frame, 0, y)
    OnLook(function()
        local r, g, b = Color("accent")
        tex:SetTexture(K.SOLID)
        tex:SetVertexColor(r, g, b, LINE_ALPHA)
    end)
end

local function label(frame, x, y, width, content, color)
    local piece = Kit("text", frame, { text = content, width = width, color = color })
    Put(piece, frame, x, y)
    return piece
end

local function counter(frame, y, getter)
    local piece = Kit("text", frame, { text = function() return tostring(getter() or 0) end, width = COUNT_WIDTH, color = "muted" })
    piece.text:SetJustifyH("RIGHT")
    Put(piece, frame, WIDTH - COUNT_WIDTH, y + 3)
    return piece
end

local function newRow(frame, y, height, onClick)
    local row = EbonAPI.Bricks.create("row", frame)
    row:SetWidth(WIDTH)
    row:SetHeight(height)
    row:SetLabel("")
    row.onClick = onClick
    Put(row, frame, 0, y)
    return row
end

local function framedIcon(parent, size)
    local button = Kit("icon", parent, { size = size })
    button.ring = Widgets.Ring(button)
    OnLook(function()
        local r, g, b = Color("accent")
        button.ring:SetVertexColor(r, g, b, 1)
    end)
    return button
end

local function roleIcon(parent, key, onClick)
    local button = Kit("icon", parent, {
        size = ROLE_ICON,
        onClick = onClick,
        tip = function(lines) lines:Add(ns.FamilyName(key), "text") end,
    })
    if type(button.SetBackdrop) == "function" then button:SetBackdrop(nil) end
    button.icon:ClearAllPoints()
    button.icon:SetAllPoints(button)
    button.icon:SetTexture(column.roleIcons[key])
    button:SetFrameLevel(parent:GetFrameLevel() + ROLE_LEVEL)
    button.ring = button:CreateTexture(nil, "BACKGROUND")
    button.ring:SetTexture(K.SOLID)
    button.ring:SetPoint("TOPLEFT", button, "TOPLEFT", -1, 1)
    button.ring:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 1, -1)
    button.ring:Hide()
    OnLook(function()
        local r, g, b = Color("accent")
        button.ring:SetVertexColor(r, g, b, 1)
    end)
    return button
end

local function buildClassRow(frame, class, y)
    local token = class.token
    local view = column.view
    local row = newRow(frame, y, CLASS_STEP - 2, function()
        view.Select({ kind = "class", class = token })
    end)
    local entry = { token = token, row = row, roles = {}, y = y, total = 0 }

    entry.icon = framedIcon(row, CLASS_ICON)
    entry.icon:EnableMouse(false)
    Put(entry.icon, row, 2, 1)
    Widgets.SetClassIcon(entry.icon.icon, token)
    entry.count = counter(frame, y, function() return entry.total end)

    for i = 1, #column.roleKeys do
        local key = column.roleKeys[i]
        local button = roleIcon(frame, key, function()
            local sel = view.state.selection
            if sel.kind == "class" and sel.class == token and sel.role == key then
                view.Select({ kind = "class", class = token })
            else
                view.Select({ kind = "class", class = token, role = key })
            end
        end)
        button:Hide()
        entry.roles[key] = button
    end
    return entry
end

local function problemOf(typed)
    local entry, problem, code = ns.PlayerBuilds.Preview(typed)
    if entry then return true, nil end
    if problem or code then return false, ns.PlayerBuilds.ProblemText(problem, code) end
    return false, nil
end

local function onTyped(typed)
    local state = column.view.state
    state.importText = typed
    local ok, message = problemOf(typed)
    column.importable = ok
    state.importProblem = message
    column.error:Refresh()
    if message then column.error:Show() else column.error:Hide() end
    column.button:Refresh()
end

local function importDisabled()
    return not column.importable
end

local function importClick()
    if column.importable then column.view.Preview(column.view.state.importText) end
end

local function errorText()
    return column.view.state.importProblem or ""
end

local function selectMine()
    column.view.Select(MINE)
end

local function selectFavorites()
    column.view.Select(FAVORITES)
end

local function selectWishes()
    column.view.Select(WISHES)
end

local function mineTotal()
    return column.mineTotal
end

local function favoritesTotal()
    return column.favoritesTotal
end

local function wishesTotal()
    return column.wishesTotal
end

local function markRow(frame, y, onClick, mark, title, text)
    local row = newRow(frame, y, ROW_HEIGHT, onClick)
    local icon = mark(row, MARK_SIZE)
    icon:EnableMouse(false)
    icon:SetPoint("LEFT", row, "LEFT", MARK_X, 0)
    icon:Set(true)
    Widgets.Tip(row, Widgets.Hint(title, text), "ANCHOR_RIGHT")
    return row
end

local function buildImport(parent)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetWidth(WIDTH)
    frame:SetHeight(IMPORT_HEIGHT)
    frame:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", 0, 0)
    line(frame, 0)
    label(frame, 0, 4, WIDTH, L.PLAYERS_IMPORT, "heading")

    column.input = Kit("codeBox", frame, {
        width = WIDTH,
        height = INPUT_HEIGHT,
        hint = L.PLAYERS_PASTE,
        onChange = onTyped,
    })
    Put(column.input, frame, 0, 28)

    column.button = Kit("button", frame, {
        text = L.PLAYERS_IMPORT,
        width = WIDTH,
        height = BUTTON_HEIGHT,
        disabled = importDisabled,
        onClick = importClick,
    })
    Put(column.button, frame, 0, 28 + INPUT_HEIGHT + 4)

    column.error = Kit("text", frame, { text = errorText, width = WIDTH, color = "danger" })
    Put(column.error, frame, 0, 28 + INPUT_HEIGHT + 4 + BUTTON_HEIGHT + 4)
    column.error:Hide()
end

function Column.Layout()
    local frame = column.frame
    local h = frame:GetHeight()
    if not h or h <= 0 then
        local parent = frame:GetParent()
        h = parent and parent:GetHeight() or 0
    end
    h = floor((h or 0) + 0.5)
    if h <= 0 or h == column.height then return false end
    column.height = h
    local count = #column.rows
    local step = CLASS_STEP
    if count > 0 then
        local room = h - CLASSES_Y - IMPORT_HEIGHT - IMPORT_GAP
        step = max(MIN_STEP, min(CLASS_STEP, floor(room / count)))
    end
    column.step = step
    for i = 1, count do
        local entry = column.rows[i]
        entry.y = CLASSES_Y + (i - 1) * step
        Put(entry.row, frame, 0, entry.y)
        entry.row:SetHeight(step - 2)
        local size = min(CLASS_ICON, step - 2)
        entry.icon:SetWidth(size)
        entry.icon:SetHeight(size)
        Put(entry.count, frame, WIDTH - COUNT_WIDTH, entry.y + 3)
    end
    return true
end

local function onSized()
    if Column.Layout() and column.lists then
        Column.Refresh(column.lists, column.counts, column.view)
    end
end

function Column.Build(parent, view)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)
    column.frame = frame
    column.view = view
    column.step = CLASS_STEP

    local families = EbonAPI.ClientData.Families()
    for i = 1, #families do
        column.roleKeys[i] = families[i].key
        column.roleIcons[families[i].key] = families[i].icon
    end

    column.mine = newRow(frame, MINE_Y, ROW_HEIGHT, selectMine)
    label(column.mine, 12, 3, WIDTH - COUNT_WIDTH - 12, L.PLAYERS_MINE, "text")
    column.mineCount = counter(frame, MINE_Y, mineTotal)

    column.favorites = markRow(frame, FAVORITE_Y, selectFavorites, ns.Marks.Star, "PLAYERS_FAVORITES", "PLAYERS_FAVORITES_TEXT")
    column.favoritesCount = counter(frame, FAVORITE_Y, favoritesTotal)

    column.wishes = markRow(frame, WISH_Y, selectWishes, ns.Marks.Lamp, "PLAYERS_WISHES", "PLAYERS_WISHES_TEXT")
    column.wishesCount = counter(frame, WISH_Y, wishesTotal)

    line(frame, LINE_Y)

    local classes = EbonAPI.ClientData.Classes()
    for i = 1, #classes do
        column.rows[i] = buildClassRow(frame, classes[i], CLASSES_Y + (i - 1) * CLASS_STEP)
    end

    buildImport(frame)
    frame:SetScript("OnSizeChanged", onSized)
    Column.Layout()
    return frame
end

local function refreshRoles(entry, roleCounts, sel)
    local x = ROLE_X
    local offset = floor((column.step - ROLE_ICON) / 2)
    for i = 1, #column.roleKeys do
        local key = column.roleKeys[i]
        local button = entry.roles[key]
        if roleCounts and (roleCounts[key] or 0) > 0 then
            Put(button, column.frame, x, entry.y + offset)
            button:Show()
            x = x + ROLE_STEP
            if sel.kind == "class" and sel.class == entry.token and sel.role == key then
                button.ring:Show()
            else
                button.ring:Hide()
            end
        else
            button:Hide()
        end
    end
end

function Column.Refresh(lists, counts, view)
    column.lists, column.counts, column.view = lists, counts, view
    Column.Layout()
    local state = view.state
    local sel = state.selection

    column.mineTotal = #lists.mine
    column.favoritesTotal = #lists.favorites
    column.wishesTotal = #lists.wishes
    column.mineCount:Refresh()
    column.favoritesCount:Refresh()
    column.wishesCount:Refresh()

    column.mine:SetSelected(sel.kind == "mine")
    column.favorites:SetSelected(sel.kind == "favorites")
    column.wishes:SetSelected(sel.kind == "wishes")

    for i = 1, #column.rows do
        local entry = column.rows[i]
        local data = counts[entry.token]
        entry.total = data and data.total or 0
        entry.count:Refresh()
        local alpha = entry.total > 0 and 1 or DIM_ALPHA
        entry.icon.icon:SetAlpha(alpha)
        entry.count:SetAlpha(alpha)
        local own = sel.kind == "class" and sel.class == entry.token
        entry.row:SetSelected(own and sel.role == nil)
        if own then entry.icon.ring:Show() else entry.icon.ring:Hide() end
        refreshRoles(entry, data and data.roles, sel)
    end

    local current = state.importText or ""
    if column.input:GetText() ~= current then
        column.input:SetText(current)
        column.importable = problemOf(current)
    end
    column.button:Refresh()
    column.error:Refresh()
    if state.importProblem then column.error:Show() else column.error:Hide() end
end
