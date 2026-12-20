local _, ns = ...

local PlayersList = {}
ns.PlayersList = PlayersList

local K = ns.K
local L = ns.L
local Widgets = ns.Widgets
local Stars = ns.Stars
local Favorites = ns.Favorites
local Target = ns.Target
local PlayerBuilds = ns.PlayerBuilds
local SetClassIcon, SetRing = Widgets.SetClassIcon, Widgets.SetRing
local floor, max, min, ceil = math.floor, math.max, math.min, math.ceil
local GetSpellInfo = GetSpellInfo

local MAX_POOL = 30
local ROW_HEIGHT = 44
local CLASS_X = 6
local CLASS_SIZE = 28
local ROLE_X = CLASS_X + CLASS_SIZE + 4
local ROLE_SIZE = 20
local ECHO_SIZE = 26
local ECHO_STEP = 32
local ECHO_X = ROLE_X + ROLE_SIZE + 6
local STAR_SIZE = 16
local STAR_GAP = 2
local STAR_LEAD = 12
local STAR_MARGIN = 8
local SLOTS = K.LOCKED_SLOTS

local scroll, content
local rows = {}
local current = {}
local owner
local listFrame
local height = 0
local rowWidth = 0
local overhead
local roleIcons

function PlayersList.FavoriteId(entry)
    if entry.kind == "favorite" then return entry.id end
    return entry.name and Favorites.IsFavorite(entry.name) or nil
end

function PlayersList.RoleIcon(key)
    if not roleIcons then
        roleIcons = {}
        local families = EbonAPI.ClientData.Families()
        for i = 1, #families do roleIcons[families[i].key] = families[i].icon end
    end
    return key and roleIcons[key] or nil
end

local function skinNumber(key, fallback)
    local value = EbonAPI.Skins.value(key)
    return tonumber(value) or fallback
end

function PlayersList.RowWidth()
    local echoesEnd = ECHO_X + (SLOTS - 1) * ECHO_STEP + ECHO_SIZE
    return echoesEnd + STAR_LEAD + Stars.Width(STAR_SIZE, STAR_GAP) + STAR_MARGIN
end

function PlayersList.BarRoom()
    return skinNumber("widgets.scroll.width", 8) + skinNumber("kit.gap", 2)
end

function PlayersList.Overhead()
    if overhead then return overhead end
    return 2 * skinNumber("widgets.group.padding", 0)
end

function PlayersList.Width()
    return PlayersList.RowWidth() + PlayersList.BarRoom() + PlayersList.Overhead()
end

local function placeStars(row)
    if rowWidth >= PlayersList.RowWidth() then
        Stars.Place(row._stars, "RIGHT", row, "RIGHT", -(STAR_MARGIN + Stars.Lead(STAR_SIZE, STAR_GAP)), 0)
    else
        local x = ECHO_X + (SLOTS - 1) * ECHO_STEP + ECHO_SIZE + STAR_LEAD + Stars.Lead(STAR_SIZE, STAR_GAP)
        Stars.Place(row._stars, "LEFT", row, "LEFT", x, 0)
    end
end

local function paintRow(row, entry)
    row._entry = entry
    row:SetSelected(owner.state.selection.entry == entry)
    SetClassIcon(row._class, entry.class)
    local path = PlayersList.RoleIcon(PlayerBuilds.Roles(entry))
    if path then
        row._role:SetTexture(path)
        row._role:Show()
    else
        row._role:Hide()
    end
    local echoes = entry.echoes
    local shown = 0
    if echoes then
        for i = 1, #echoes do
            local echo = echoes[i]
            if echo.locked ~= false then
                shown = shown + 1
                local icon = row._echoes[shown]
                icon._spellId = echo.spellId
                icon._quality = echo.quality
                icon:Refresh()
                SetRing(icon._ring, echo.quality or 0)
                icon:Show()
                if shown >= SLOTS then break end
            end
        end
    end
    for i = shown + 1, SLOTS do
        local icon = row._echoes[i]
        icon._spellId = nil
        icon._quality = nil
        icon:Refresh()
        icon._ring:Hide()
        icon:Hide()
    end
    Stars.Set(row._stars, PlayerBuilds.Stars(entry))
    local aim = Target.Get()
    local favorite = aim ~= nil and PlayersList.FavoriteId(entry) or nil
    local aimed = favorite ~= nil and favorite == aim
    for i = 1, 4 do
        if aimed then row._aimEdges[i]:Show() else row._aimEdges[i]:Hide() end
    end
end

local function paint()
    local offset = Widgets.ScrollOffset(scroll) or 0
    local first = max(0, floor(offset / ROW_HEIGHT))
    for i = 1, #rows do
        local row = rows[i]
        local index = first + i
        local entry = current[index]
        if entry then
            row:ClearAllPoints()
            row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, -(index - 1) * ROW_HEIGHT)
            paintRow(row, entry)
            row:Show()
        else
            row._entry = nil
            row:Hide()
        end
    end
end

local function choose(row)
    local entry = row._entry
    if not entry then return end
    owner.state.selection.entry = entry
    paint()
    owner.SelectEntry(entry)
end

local function onRowClick(self)
    choose(self)
end

local function echoIcon(self)
    return self._spellId and select(3, GetSpellInfo(self._spellId)) or nil
end

local function echoSpell(self)
    return self._spellId, self._quality
end

local function rowTip(add, self)
    local entry = self._entry
    local aim = Target.Get()
    if not (entry and aim ~= nil and PlayersList.FavoriteId(entry) == aim) then return false end
    add(L.PLAYERS_AIMED)
end


local function newRow()
    local row = EbonAPI.Bricks.create("row", content)
    row:SetWidth(rowWidth)
    row:SetHeight(ROW_HEIGHT - 2)
    row:RegisterForClicks("LeftButtonUp")
    row:SetScript("OnClick", onRowClick)
    row._class = row:CreateTexture(nil, "ARTWORK")
    row._class:SetWidth(CLASS_SIZE)
    row._class:SetHeight(CLASS_SIZE)
    row._class:SetPoint("LEFT", row, "LEFT", CLASS_X, 0)
    row._role = row:CreateTexture(nil, "ARTWORK")
    row._role:SetWidth(ROLE_SIZE)
    row._role:SetHeight(ROLE_SIZE)
    row._role:SetPoint("LEFT", row, "LEFT", ROLE_X, 0)
    row._stars = Stars.Create(row, STAR_SIZE, STAR_GAP, "OVERLAY")
    placeStars(row)
    local e = {}
    row._aimEdges = e
    for i = 1, 4 do
        local edge = row:CreateTexture(nil, "OVERLAY")
        edge:SetTexture(K.SOLID)
        edge:SetVertexColor(1, 1, 1, 0.9)
        edge:Hide()
        e[i] = edge
    end
    e[1]:SetPoint("TOPLEFT", row._class, "TOPLEFT", -1, 1)
    e[1]:SetPoint("TOPRIGHT", row._class, "TOPRIGHT", 1, 1)
    e[1]:SetHeight(1)
    e[2]:SetPoint("BOTTOMLEFT", row._class, "BOTTOMLEFT", -1, -1)
    e[2]:SetPoint("BOTTOMRIGHT", row._class, "BOTTOMRIGHT", 1, -1)
    e[2]:SetHeight(1)
    e[3]:SetPoint("TOPLEFT", row._class, "TOPLEFT", -1, 1)
    e[3]:SetPoint("BOTTOMLEFT", row._class, "BOTTOMLEFT", -1, -1)
    e[3]:SetWidth(1)
    e[4]:SetPoint("TOPRIGHT", row._class, "TOPRIGHT", 1, 1)
    e[4]:SetPoint("BOTTOMRIGHT", row._class, "BOTTOMRIGHT", 1, -1)
    e[4]:SetWidth(1)
    Widgets.Tip(row, rowTip, "ANCHOR_RIGHT")
    row._echoes = {}
    for i = 1, SLOTS do
        local icon = Widgets.Kit("icon", row, {
            size = ECHO_SIZE,
            icon = echoIcon,
            onClick = function() choose(row) end,
        })
        icon:SetPoint("LEFT", row, "LEFT", ECHO_X + (i - 1) * ECHO_STEP, 0)
        icon:SetFrameLevel(row:GetFrameLevel() + 2)
        icon._ring = Widgets.Ring(icon)
        Widgets.SpellTip(icon, echoSpell)
        row._echoes[i] = icon
    end
    row:Hide()
    return row
end

local function measure()
    local h = listFrame:GetHeight()
    if not h or h <= 0 then
        local parent = listFrame:GetParent()
        h = parent and parent:GetHeight() or 0
    end
    return floor((h or 0) + 0.5)
end

local function fit()
    local w = content:GetWidth() or 0
    if w <= 0 or w == rowWidth then return end
    rowWidth = w
    for i = 1, #rows do
        rows[i]:SetWidth(w)
        placeStars(rows[i])
    end
end

local function settle(h)
    for _ = 1, 3 do
        local wide = PlayersList.Width()
        Widgets.ScrollSize(scroll, wide, h)
        local view = scroll.kitScroll.child and scroll.kitScroll.child:GetWidth() or 0
        if view <= 0 then break end
        local found = max(0, wide - PlayersList.BarRoom() - view)
        if found == PlayersList.Overhead() then break end
        overhead = found
    end
    owner.SetListWidth(PlayersList.Width())
end

local layout = ns.Lowered(function()
    local h = measure()
    if h <= 0 then return false end
    local heightChanged = h ~= height
    height = h
    settle(h)
    fit()
    if not heightChanged then return false end
    local need = min(MAX_POOL, ceil(h / ROW_HEIGHT) + 2)
    for i = #rows + 1, need do
        rows[i] = newRow()
    end
    return true
end)

local function onSized()
    if layout() then PlayersList.Refresh(current, owner) end
end

function PlayersList.Build(parent, view)
    owner = view
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)
    listFrame = frame
    scroll = Widgets.Scroll(frame, { width = PlayersList.Width(), height = 1, onScroll = paint })
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    content = scroll._content
    frame:SetScript("OnSizeChanged", onSized)
    layout()
    PlayersList.frame = frame
    return frame
end

function PlayersList.Refresh(filtered, view)
    owner = view
    current = filtered
    if not scroll then return end
    layout()
    local shown = max(height, 1)
    Widgets.ScrollHeight(scroll, max(shown, #current * ROW_HEIGHT))
    local limit = max(0, #current * ROW_HEIGHT - shown)
    if (Widgets.ScrollOffset(scroll) or 0) > limit then Widgets.ScrollTo(scroll, limit) end
    paint()
end
