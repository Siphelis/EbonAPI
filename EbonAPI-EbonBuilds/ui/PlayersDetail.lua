local _, ns = ...

local Detail = {}
ns.PlayersDetail = Detail

local L = ns.L
local Widgets = ns.Widgets
local Kit = Widgets.Kit
local Stars = ns.Stars
local Favorites = ns.Favorites
local Target = ns.Target
local PlayerBuilds = ns.PlayerBuilds
local format = string.format

local MARGIN = 10
local HEADER_BOTTOM = 56
local BAR_HEIGHT = 64
local BAND_HEIGHT = 40
local BAND_RESERVE = 64
local EXPORT_WIDTH = 90
local STAR_SIZE = 16
local STAR_GAP = 2

local panel, state, view
local classIcon, roleIcon, title, star, starIcon, origin, titleStars
local aimButton
local barFrame, bodyFrame
local bandTitle, codeBox, exportButton, message
local cancelButton, saveButton

local function contentOf(self)
    return self.content or ""
end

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
    if entry.kind == "recovered" then
        local date = receivedDate(entry)
        if date then return format(L.PLAYERS_RECEIVED_ON, date) end
    end
    return nil
end

local function showMessage(text)
    message.content = text
    message:Refresh()
    message:Show()
end

local function favoriteId(entry)
    return ns.PlayersList.FavoriteId(entry)
end

local function canAimEntry(entry, favorite)
    if favorite then return Target.CanAim(favorite) end
    return Target.CanAimBuild(entry)
end

local function aimLabel()
    local entry = current()
    local favorite = entry and state.view ~= "import" and favoriteId(entry) or nil
    if favorite ~= nil and Target.Get() == favorite then return ns.Text("PLAYERS_UNAIM") end
    return ns.Text("PLAYERS_AIM")
end

local function updateAim()
    local entry = current()
    if not entry or state.view == "import" then
        aimButton:Hide()
        return
    end
    local favorite = favoriteId(entry)
    local aimed = favorite ~= nil and Target.Get() == favorite
    local canAim = true
    if not aimed then canAim = canAimEntry(entry, favorite) end
    aimButton:Refresh()
    aimButton:SetDisabledState(canAim == false)
    aimButton:Show()
end

local function addFavorite(entry)
    if entry.source == "ebonbuilds" then
        return Favorites.AddFromBuild(entry.id)
    elseif entry.kind == "recovered" then
        return Favorites.AddFromRecovered(entry)
    end
    return nil
end

local function toggleStar()
    local entry = current()
    if not entry then return end
    local favorite = favoriteId(entry)
    if favorite then
        Favorites.Remove(favorite)
    else
        addFavorite(entry)
    end
end

local function onAimResult(ok, reason)
    if ok then return end
    if reason == "CLASS" then
        showMessage(ns.Text("PLAYERS_AIM_CLASS"))
    else
        showMessage(ns.Text("PLAYERS_AIM_FAILED"))
    end
end

local function toggleAim()
    local entry = current()
    if not entry then return end
    local favorite = favoriteId(entry)
    if favorite and Target.Get() == favorite then
        Target.Clear()
        return
    end
    local canAim, reason = canAimEntry(entry, favorite)
    if not canAim then
        onAimResult(false, reason)
        return
    end
    if not favorite then
        favorite = addFavorite(entry)
        if not favorite then
            onAimResult(false, "FAILED")
            return
        end
    end
    Target.Set(favorite, onAimResult)
end

local function aimTip(add)
    local entry = current()
    local favorite = entry and favoriteId(entry)
    if not entry or (favorite and Target.Get() == favorite) then return false end
    local canAim, reason = canAimEntry(entry, favorite)
    if canAim or reason ~= "CLASS" then return false end
    add(ns.Text("PLAYERS_AIM_CLASS"))
end

local function fillCode(entry, focus)
    message:Hide()
    local code, reason = ns.Codec.ExportEBH1(PlayerBuilds.ExportSource(entry))
    if type(code) == "string" and code ~= "" then
        codeBox:SetText(code)
        if focus then codeBox:SelectAll() end
        return
    end
    codeBox:SetText("")
    if reason == "EXPORT_EMPTY" then
        showMessage(L.SHARE_EXPORT_EMPTY)
    else
        showMessage(L.SHARE_EXPORT_FAILED)
    end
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

local function showEntry(entry)
    local roleKey = PlayerBuilds.Roles(entry)
    local class = entry.class
    local className = ""
    if class and class ~= "" then
        className = ns.ClassName(class)
        Widgets.SetClassIcon(classIcon, class)
        classIcon:Show()
    else
        classIcon:Hide()
    end
    local texture = ns.PlayersList.RoleIcon(roleKey)
    if texture then
        roleIcon:SetTexture(texture)
        roleIcon:Show()
    else
        roleIcon:Hide()
    end
    local roleName = roleKey and ns.FamilyName(roleKey) or ""
    title.content = format(L.PLAYERS_DETAIL_TITLE, className, roleName)
    title:Refresh()
    Stars.Set(titleStars, PlayerBuilds.Stars(entry))
    if state.view ~= "import" then
        EbonAPI.Bricks.glyph(starIcon, favoriteId(entry) ~= nil and "starOn" or "star")
        star:Show()
    else
        star:Hide()
    end
    updateAim()
    local line = originText(entry)
    origin.content = line or ""
    origin:Refresh()
    if line then origin:Show() else origin:Hide() end
    if state.view == "import" then
        codeBox:SetText("")
    else
        fillCode(entry, false)
    end
end

function Detail.Anchors()
    if not panel then return nil end
    return { panel = bodyFrame, bar = barFrame }
end

function Detail.Build(parent, owner)
    view = owner
    state = view.state

    panel = CreateFrame("Frame", nil, parent)
    panel:SetAllPoints(parent)

    classIcon = panel:CreateTexture(nil, "ARTWORK")
    classIcon:SetWidth(24)
    classIcon:SetHeight(24)
    classIcon:SetPoint("TOPLEFT", panel, "TOPLEFT", MARGIN, -8)
    roleIcon = panel:CreateTexture(nil, "ARTWORK")
    roleIcon:SetWidth(16)
    roleIcon:SetHeight(16)
    roleIcon:SetPoint("LEFT", classIcon, "RIGHT", 6, 0)

    title = Kit("text", panel, { size = "medium", color = "heading", width = 236, text = contentOf })
    title:SetPoint("TOPLEFT", panel, "TOPLEFT", 62, -10)
    titleStars = Stars.Create(panel, STAR_SIZE, STAR_GAP, "OVERLAY")
    star = CreateFrame("Button", nil, panel)
    star:SetWidth(18)
    star:SetHeight(18)
    star:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -MARGIN, -8)
    star:SetScript("OnClick", toggleStar)
    starIcon = star:CreateTexture(nil, "OVERLAY")
    starIcon:SetAllPoints(star)
    EbonAPI.Bricks.glyph(starIcon, "star")
    starIcon:SetVertexColor(1, 0.82, 0, 1)

    aimButton = Kit("button", panel, { text = aimLabel, onClick = toggleAim })
    aimButton:SetPoint("RIGHT", star, "LEFT", -8, 0)
    Stars.Place(titleStars, "RIGHT", aimButton, "LEFT", -(8 + Stars.Lead(STAR_SIZE, STAR_GAP)), 0)
    Widgets.Tip(aimButton, aimTip)
    aimButton:Hide()

    origin = Kit("text", panel, { size = "small", color = "muted", width = 400, text = contentOf })
    origin:SetPoint("TOPLEFT", panel, "TOPLEFT", MARGIN, -34)

    barFrame = CreateFrame("Frame", nil, panel)
    barFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", MARGIN, -HEADER_BOTTOM)
    barFrame:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -MARGIN, -HEADER_BOTTOM)
    barFrame:SetHeight(BAR_HEIGHT)
    bodyFrame = CreateFrame("Frame", nil, panel)
    bodyFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", MARGIN, -(HEADER_BOTTOM + BAR_HEIGHT))
    bodyFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -MARGIN, BAND_RESERVE)

    bandTitle = Kit("text", panel, { size = "small", color = "muted", width = 90, key = "PLAYERS_CODE_TITLE" })
    bandTitle:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", MARGIN, 14)
    exportButton = Kit("button", panel, { text = L.PLAYERS_EXPORT, width = EXPORT_WIDTH, onClick = export })
    exportButton:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -MARGIN, 8)
    codeBox = Kit("codeBox", panel, { readOnly = true, height = BAND_HEIGHT, copyHint = L.PLAYERS_COPY_HINT })
    codeBox:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 104, 6)
    codeBox:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -(MARGIN + EXPORT_WIDTH + 8), 6)
    message = Kit("text", panel, { size = "small", color = "danger", text = contentOf })
    message:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 104, 50)
    message:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -MARGIN, 50)
    message:Hide()

    cancelButton = Kit("button", panel, { text = L.PLAYERS_CANCEL, width = 110, onClick = cancel })
    cancelButton:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -130, 8)
    saveButton = Kit("button", panel, { text = L.PLAYERS_SAVE, width = 110, onClick = save })
    saveButton:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -MARGIN, 8)
    cancelButton:Hide()
    saveButton:Hide()

    return panel
end

function Detail.Refresh(owner)
    if not panel then return end
    view = owner
    state = view.state
    message:Hide()
    if state.view == "import" then
        bandTitle:Hide()
        codeBox:Hide()
        exportButton:Hide()
        cancelButton:Show()
        saveButton:Show()
    else
        cancelButton:Hide()
        saveButton:Hide()
        bandTitle:Show()
        codeBox:Show()
        exportButton:Show()
    end
    local entry = current()
    if not entry then
        panel:Hide()
        return
    end
    panel:Show()
    showEntry(entry)
end
