local _, ns = ...

local Detail = {}
ns.PlayersDetail = Detail

local L, K = ns.L, ns.K
local Widgets, Column, Metrics = ns.Widgets, ns.FilterColumn, ns.Journal.Metrics
local Stars, Favorites, PlayerBuilds = ns.Stars, ns.Favorites, ns.PlayerBuilds
local ClientData, Bricks, setShown = EbonAPI.ClientData, EbonAPI.Bricks, EbonAPI.Lib.setShown
local Kit, ROWS = Widgets.Kit, Column.ROWS
local floor, format, sort = math.floor, string.format, table.sort
local wipe, GetSpellInfo = wipe, GetSpellInfo

local GAP, BORDER = 5, 2
local SLOTS_TOP, GRID_TOP = 6, 70
local STAR_SIZE, STAR_GAP = 16, 2
local TITLE = 78
local DIAL, ROLE, ROLE_Y = 146, 34, 51
local LAMP, FAVORITE, MARK_X = 36, 32, 30
local CODE_HEIGHT, BUTTON_WIDTH = 40, 100
local VEIL, FOOT, DARK = 48, 10, 0.69
local DARK_R, DARK_G, DARK_B = 0.043, 0.031, 0.027

local panel, state, view
local twin, column, barFrame, bodyFrame
local grade, title, dial, role, star, lamp, number, origin
local codeBox, message, lastFillet, exportButton, saveButton, cancelButton
local echoes, byName = {}, {}
local shownClass

local function current()
    if state.view == "import" then return state.importEntry end
    return state.selection.entry
end

local function receivedDate(entry)
    local stamp = entry.lastModified or (type(entry.raw) == "table" and entry.raw.lastModified) or nil
    if type(stamp) ~= "string" then return nil end
    local year, month, day = stamp:match("^(%d+)-(%d+)-(%d+)")
    if not year then return nil end
    return format("%02d/%02d/%s", tonumber(day), tonumber(month), year)
end

local function originText(entry)
    if state.view == "import" or entry.kind == "imported" then
        return L.PLAYERS_IMPORTED_UNSAVED
    end
    if entry.kind == "player" then
        return L.PLAYERS_MY_BUILD
    end
    if entry.kind == "wish" then
        return entry.name
    end
    if entry.kind == "recovered" then
        local date = receivedDate(entry)
        if date then return format(L.PLAYERS_RECEIVED_ON, date) end
    end
    return nil
end

local favoriteId = Favorites.IdOf

local function toggleStar()
    local entry = current()
    if not entry then return end
    local favorite = favoriteId(entry)
    if favorite then Favorites.Remove(favorite) else Favorites.AddEntry(entry) end
end

local function starTip(add)
    local entry = current()
    if not entry then return false end
    add(favoriteId(entry) and L.PLAYERS_FAVORITE_REMOVE or L.PLAYERS_FAVORITE_ADD, "title")
    add(L.PLAYERS_FAVORITE_TEXT, "text", true)
end

local function fillCode(entry, focus)
    local code, reason = ns.Codec.ExportEBH1(PlayerBuilds.ExportSource(entry))
    local exported = type(code) == "string" and code ~= ""
    setShown(codeBox, exported)
    setShown(message, not exported)
    if not exported then
        message:SetText(reason == "EXPORT_EMPTY" and L.SHARE_EXPORT_EMPTY or L.SHARE_EXPORT_FAILED)
        return
    end
    if codeBox:GetText() ~= code then codeBox:SetText(code) end
    if focus then codeBox:SelectAll() end
end

local function export()
    local entry = current()
    if entry then fillCode(entry, true) end
end

local function cancel()
    view.Cancel()
end

local function save()
    view.Save()
end

local function byRarity(a, b)
    if a.quality ~= b.quality then return a.quality > b.quality end
    return a.name < b.name
end

local function gather(list)
    wipe(echoes)
    wipe(byName)
    for i = 1, list and #list or 0 do
        local echo = list[i]
        local name = not echo.avoid and GetSpellInfo(echo.spellId)
        if name then
            local card, quality = byName[name], echo.quality or 0
            if not card then
                card = { name = name, quality = -1, stacks = 0 }
                byName[name] = card
                echoes[#echoes + 1] = card
            end
            if quality > card.quality then card.quality, card.spellId = quality, echo.spellId end
            card.stacks = card.stacks + (echo.stacks or 1)
            card.locked = card.locked or echo.locked
        end
    end
    sort(echoes, byRarity)
end

local function tick(_, index)
    local echo = echoes[index]
    local color = ClientData.Quality(echo.quality) or ClientData.Quality(0)
    return color.r, color.g, color.b, echo.locked
end

local function echoAt(self)
    local echo = echoes[self.at]
    if echo then return echo.spellId, echo.quality, echo.stacks end
end

local function ofClass(field)
    return function()
        return shownClass and shownClass[field]
    end
end

local function showEntry(entry)
    local importing, roleKey = state.view == "import", PlayerBuilds.Roles(entry)
    shownClass = ClientData.Class(entry.class)
    gather(entry.echoes)
    title:SetText(format(L.PLAYERS_DETAIL_TITLE, shownClass and shownClass.name or "", roleKey and ns.FamilyName(roleKey) or ""))
    Stars.Set(grade, PlayerBuilds.Stars(entry))
    dial:Refresh()
    role:SetTexture(ns.PlayersList.RoleIcon(roleKey))
    number:SetPoint("TOP", column, "TOP", 0, (importing and ROWS[4] - ROWS[3] or 0) - Column.COUNT_TOP)
    number:SetText(Widgets.Count("ECH_RA_COUNT", #echoes))
    origin:SetText(originText(entry) or "")
    setShown(star, not importing)
    setShown(lamp, not importing)
    setShown(lastFillet, not importing)
    setShown(exportButton, not importing)
    setShown(saveButton, importing)
    setShown(cancelButton, importing)
    if importing then
        codeBox:Hide()
        message:Hide()
        return
    end
    star:Set(favoriteId(entry) ~= nil)
    lamp:SetEntry(entry)
    fillCode(entry, false)
end

function Detail.Anchors()
    if not panel then return nil end
    return { panel = bodyFrame, bar = barFrame, frame = twin }
end

local function padding()
    return Bricks.number("widgets.group.padding", 0)
end

local function fit()
    local height = floor((panel:GetHeight() or 0) + 0.5)
    if height > 0 then Widgets.Size(twin, twin.spec.width, height) end
end

local function twinWidth(pad)
    return Metrics.myRun + Metrics.pad + Metrics.bar + 2 * pad
end

function Detail.Width()
    return twinWidth(padding()) + GAP + Column.WIDTH
end

local function buildTwin()
    local pad = padding()
    twin = Kit("group", panel, { width = twinWidth(pad), height = 1 })
    twin:SetPoint("TOPRIGHT", column, "TOPLEFT", -GAP, 0)
    barFrame = CreateFrame("Frame", nil, panel)
    barFrame:SetPoint("TOPLEFT", twin.box, "TOPLEFT", pad, -SLOTS_TOP)
    barFrame:SetWidth(Metrics.myRun)
    barFrame:SetHeight(1)
    bodyFrame = CreateFrame("Frame", nil, panel)
    bodyFrame:SetPoint("TOPLEFT", twin.box, "TOPLEFT", pad, -GRID_TOP)
    bodyFrame:SetPoint("BOTTOMLEFT", twin.box, "BOTTOMLEFT", pad, pad)
    bodyFrame:SetWidth(Metrics.myRun)
    panel:SetScript("OnSizeChanged", fit)
    fit()
end

local function buildGround()
    local veil, ground = column:CreateTexture(nil, "BACKGROUND"), column:CreateTexture(nil, "BACKGROUND")
    veil:SetTexture(K.SOLID)
    veil:SetPoint("TOPLEFT", column, "TOPLEFT", -GAP, 0)
    veil:SetPoint("TOPRIGHT", column, "TOPRIGHT", BORDER, 0)
    veil:SetHeight(VEIL)
    veil:SetGradientAlpha("VERTICAL", DARK_R, DARK_G, DARK_B, DARK, DARK_R, DARK_G, DARK_B, 0)
    ground:SetTexture(K.SOLID)
    ground:SetPoint("TOPLEFT", veil, "BOTTOMLEFT", 0, 0)
    ground:SetPoint("BOTTOMRIGHT", column, "BOTTOMRIGHT", BORDER, -FOOT)
    ground:SetVertexColor(DARK_R, DARK_G, DARK_B, DARK)
end

local function newText(size, color, width)
    local text = Widgets.Text(column, size, color, "CENTER")
    text:SetWidth(width or Column.WIDTH)
    return text
end

local function newButton(text, onClick, row)
    local button = Kit("button", column, { text = text, width = BUTTON_WIDTH, onClick = onClick })
    Column.Seat(button, column, row)
    return button
end

local function buildPortrait()
    grade = Stars.Create(column, STAR_SIZE, STAR_GAP, "OVERLAY")
    Stars.Place(grade, "CENTER", column, "TOP", 0, -ROWS[1])
    title = newText("normal", "heading")
    title:SetPoint("CENTER", column, "TOP", 0, -TITLE)
    dial = Kit("dial", column, {
        size = DIAL, icon = ofClass("texture"), coords = ofClass("coords"),
        count = function() return #echoes end, tick = tick,
    })
    Column.Seat(dial, column, 2, 5)
    Widgets.SpellTip(dial, echoAt, "ANCHOR_LEFT")
    role = dial:CreateTexture(nil, "OVERLAY")
    role:SetWidth(ROLE)
    role:SetHeight(ROLE)
    role:SetPoint("CENTER", dial, "CENTER", 0, -ROLE_Y)
end

local function buildMarks()
    lamp = ns.WishLamp.Create(column, LAMP)
    lamp:SetPoint("CENTER", column, "TOP", -MARK_X, -ROWS[3])
    star = ns.Marks.Star(column, FAVORITE)
    star:SetPoint("CENTER", column, "TOP", MARK_X, -ROWS[3])
    star:SetScript("OnClick", toggleStar)
    Widgets.Tip(star, starTip)
end

local function buildLower()
    local inner = Column.WIDTH - 2 * Column.PAD
    number = newText("large", "heading")
    origin = newText("small", "muted")
    origin:SetPoint("TOP", number, "BOTTOM", 0, -3)
    codeBox = Kit("codeBox", column, { readOnly = true, width = inner, height = CODE_HEIGHT, copyHint = L.PLAYERS_COPY_HINT })
    Column.Seat(codeBox, column, 5)
    message = newText("small", "danger", inner)
    Column.Seat(message, column, 5)
    exportButton = newButton(L.PLAYERS_EXPORT, export, 6)
    saveButton = newButton(L.PLAYERS_SAVE, save, 4)
    cancelButton = newButton(L.PLAYERS_CANCEL, cancel, 5)
end

function Detail.Build(parent, owner)
    view, state = owner, owner.state
    panel = CreateFrame("Frame", nil, parent)
    panel:SetAllPoints(parent)
    column = CreateFrame("Frame", nil, panel)
    column:SetPoint("TOPRIGHT", panel, "TOPRIGHT", 0, 0)
    column:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, 0)
    column:SetWidth(Column.WIDTH)
    column:Hide()
    buildTwin()
    buildGround()
    for index = 1, #Column.FILLETS do lastFillet = Column.Fillet(column, column, index) end
    buildPortrait()
    buildMarks()
    buildLower()
    return panel
end

function Detail.Refresh()
    if not panel then return end
    fit()
    local entry = current()
    setShown(column, entry ~= nil)
    if entry then showEntry(entry) end
end
