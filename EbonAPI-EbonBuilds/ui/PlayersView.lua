local _, ns = ...

local View = {}
ns.PlayersView = View

local L = ns.L
local PlayerBuilds = ns.PlayerBuilds
local Recovered = ns.Recovered
local concat = table.concat

local WIDTH = 1150
local BOTTOM_MARGIN = 6
local COLUMN = { x = 20, w = 170 }
local GAP = 15
local LIST_X = COLUMN.x + COLUMN.w + GAP

local state = {
    view = "list",
    selection = { kind = "mine" },
    importText = "",
    importEntry = nil,
    importProblem = nil,
    previous = nil,
    pushed = nil,
}
View.state = state

local pendingId
local lists = { mine = nil, favorites = nil, received = nil }
local counts
local filtered = {}
local builtFrame
local scanningNote
local repaint

local function copySelection(selection)
    local copy = {}
    for key, value in pairs(selection) do
        copy[key] = value
    end
    return copy
end

local function isShown()
    return builtFrame ~= nil and builtFrame:IsShown()
end

local function zone(parent, x, width)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetPoint("TOPLEFT", parent, "TOPLEFT", x, 0)
    frame:SetPoint("BOTTOMLEFT", parent, "BOTTOMLEFT", x, BOTTOM_MARGIN)
    frame:SetWidth(width)
    return frame
end

local function detailZone(parent, list)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetPoint("TOPLEFT", list, "TOPRIGHT", GAP, 0)
    frame:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", 0, BOTTOM_MARGIN)
    frame:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)
    return frame
end

local function indexOfId(list, id)
    for i = 1, #list do
        if list[i].id == id then return i end
    end
    return nil
end

local function sameBuild(a, b)
    if a == b then return true end
    if a.kind ~= b.kind or a.source ~= b.source then return false end
    if a.id ~= nil then return a.id == b.id end
    return a.sig ~= nil and a.sig == b.sig
end

local function current(list, entry)
    for i = 1, entry and #list or 0 do
        if sameBuild(list[i], entry) then return list[i] end
    end
    return list[1]
end

local function clearImport()
    state.importEntry = nil
    state.importProblem = nil
end

local function computeFiltered()
    local selection = state.selection
    local kind = selection.kind
    if kind == "class" then
        filtered = PlayerBuilds.Filter(lists.received, selection.class, selection.role)
    elseif kind == "favorites" then
        filtered = lists.favorites
    else
        filtered = lists.mine
    end
    if pendingId then
        local at = indexOfId(filtered, pendingId)
        pendingId = nil
        selection.entry = at and filtered[at] or nil
        return
    end
    selection.entry = current(filtered, selection.entry)
end

local function pushPreview()
    local pilot = EbonAPI.JournalPilot
    if not (pilot and pilot.SetPreviewBuild) then return end
    local entry
    if state.view == "import" then
        entry = state.importEntry
    else
        entry = state.selection.entry
    end
    local list = entry and entry.echoes
    local shown = list ~= nil and #list > 0
    local echoes, parts = {}, {}
    for i = 1, shown and #list or 0 do
        local echo = list[i]
        if not echo.avoid then
            echoes[#echoes + 1] = { spellId = echo.spellId, quality = echo.quality, stacks = echo.stacks, locked = echo.locked }
            parts[#parts + 1] = concat({ echo.spellId, echo.quality or "", echo.stacks or "", echo.locked and 1 or 0 }, ".")
        end
    end
    local key = shown and concat(parts, ",")
    if state.pushed == key and (not pilot.GetPreviewBuild or pilot.GetPreviewBuild() == state.pushedBuild) then return end
    state.pushed = key
    state.pushedBuild = shown and { echoes = echoes } or nil
    pilot.SetPreviewBuild(state.pushedBuild)
end

function View.SetListWidth(width)
    local host = View.listHost
    if host and width and width > 0 and host:GetWidth() ~= width then
        host:SetWidth(width)
    end
end

function View.contentWidth()
    return WIDTH
end

local function onHide()
    local pilot = EbonAPI.JournalPilot
    if not (pilot and pilot.GetPreviewBuild) then
        state.pushed = nil
    end
end

function View.Refresh()
    if not View.columnFrame then return end
    lists.mine, lists.favorites, lists.received = PlayerBuilds.Lists()
    counts = PlayerBuilds.ClassCounts(lists.received)
    computeFiltered()
    ns.PlayersColumn.Refresh(lists, counts, View)
    ns.PlayersList.Refresh(filtered, View)
    ns.PlayersDetail.Refresh(View)
    pushPreview()
    if Recovered.IsScanning() then
        scanningNote:Show()
    else
        scanningNote:Hide()
    end
end

function View.Build(parent)
    local frame = CreateFrame("Frame", nil, parent)
    builtFrame = frame
    View.frame = frame
    frame:SetScript("OnHide", onHide)
    frame:SetScript("OnShow", View.Refresh)

    View.columnFrame = ns.PlayersColumn.Build(zone(frame, COLUMN.x, COLUMN.w), View)
    local listHost = zone(frame, LIST_X, ns.PlayersList.Width())
    View.listHost = listHost
    scanningNote = listHost:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    scanningNote:SetPoint("TOP", listHost, "TOP", 0, -24)
    scanningNote:SetText(L.PLAYERS_SCANNING)
    View.listFrame = ns.PlayersList.Build(listHost, View)
    View.detailFrame = ns.PlayersDetail.Build(detailZone(frame, listHost), View)

    repaint = ns.Painter("PlayersView.paint", isShown, View.Refresh)
    ns.Watch("recovered", repaint)
    ns.Watch("favorites", repaint)
    ns.Watch("target", repaint)
    ns.Watch("players", repaint)
    return frame
end

function View.SelectEntry(entry)
    state.selection.entry = entry
    ns.PlayersDetail.Refresh(View)
    pushPreview()
end

function View.Select(selection)
    state.selection = copySelection(selection)
    state.view = "list"
    clearImport()
    View.Refresh()
end

function View.Preview(text)
    state.importText = text or ""
    local entry, problem, code = PlayerBuilds.Preview(text)
    if entry then
        state.previous = copySelection(state.selection)
        state.view = "import"
        state.importEntry = entry
        state.importProblem = nil
    else
        state.importEntry = nil
        if problem or code then
            state.importProblem = PlayerBuilds.ProblemText(problem, code)
        else
            state.importProblem = nil
        end
    end
    View.Refresh()
end

function View.Save()
    local ok, id, problem, code = pcall(PlayerBuilds.Save, state.importText)
    if not ok then error(id, 0) end
    if id then
        pendingId = id
        state.view = "list"
        state.selection = { kind = "favorites" }
        clearImport()
        state.importText = ""
    else
        state.importProblem = PlayerBuilds.ProblemText(problem, code)
    end
    View.Refresh()
end

function View.Cancel()
    state.view = "list"
    state.selection = state.previous or { kind = "mine" }
    state.previous = nil
    clearImport()
    View.Refresh()
end

ns.Shell.Register("players", {
    tab = "SHELL_TAB_PLAYERS",
    contentWidth = View.contentWidth,
    build = View.Build,
    refresh = View.Refresh,
})
