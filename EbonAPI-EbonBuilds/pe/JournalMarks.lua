local _, ns = ...

local JournalMarks = {}
ns.JournalMarks = JournalMarks

local api = ns.api
local L = ns.L
local EbonAPI = EbonAPI
local IsControlKeyDown, IsModifierKeyDown = IsControlKeyDown, IsModifierKeyDown

local POLL = 0.15
local TICK = "JournalMarks.sweep"
local MARK_TEXTURE = "Interface\\Buttons\\CheckButtonHilight"
local MARK_CORNERS = { TOPLEFT = -2, BOTTOMRIGHT = 2 }
local PICKING = { "EchoJournalLockAlert", "EchoJournalBuilderAlert" }

ns.Domain("journal")

local grids = {
    { scroll = nil, child = nil, buttons = {}, n = 0, held = -1, skinned = nil },
    { scroll = nil, child = nil, buttons = {}, n = 0, held = -1, skinned = nil },
}

local token = 0
local running = false

local function skin()
    local mark = EbonAPI.EchoMark
    return mark and mark.available and mark.available() and mark or nil
end

local function orbArmed()
    local orb = EbonAPI.Ebonhold.Orbs()
    return (orb and orb.IsArmed and orb.IsArmed()) and true or false
end
JournalMarks.OrbArmed = orbArmed

local function wished(button, mouseButton)
    return mouseButton == "LeftButton" and IsControlKeyDown() and not orbArmed() and button.spellId
end

local function reopens(spellId)
    return ns.Wishes.Floor(spellId) and not ns.HuntWindow.IsOpen()
end

local function picking()
    for i = 1, #PICKING do
        local alert = EbonAPI.Ebonhold.Frame(PICKING[i])
        if alert and alert:IsShown() then return true end
    end
    return false
end

function JournalMarks.Tome(button)
    if not button.spellId or button:GetParent() ~= grids[2].child or picking() then return nil end
    if orbArmed() and (button.ownedStacks or 0) > 0 then return nil end
    return EbonAPI.AffixLoot.Tome(button.spellId)
end

function JournalMarks.Held(button)
    return not picking() and button.orbSpellId or nil
end

local function onClick(self, mouseButton, down)
    if ns.EchoUpgrade.Took(self) then return end
    local tome = mouseButton == "LeftButton" and not IsModifierKeyDown() and JournalMarks.Tome(self)
    local spellId = wished(self, mouseButton)
    if spellId then
        if reopens(spellId) then ns.HuntWindow.Open() else ns.Wishes.Toggle(spellId) end
        local hover = self:GetScript("OnEnter")
        if hover then hover(self) end
    elseif self._ebOriginal then
        self._ebOriginal(self, mouseButton, down)
    end
    ns.Changed("journal", "click", self)
    if tome then ns.AffixMap.Show(tome) end
end

local function onEnter(self)
    ns.Changed("journal", "enter", self)
end

local function adopt(button)
    if button._ebOriginal ~= nil then return end
    button._ebOriginal = button:GetScript("OnClick") or false
    button:SetScript("OnClick", onClick)
    button:HookScript("OnEnter", onEnter)
    ns.EchoUpgrade.Bind(button, JournalMarks.Held)
end

function JournalMarks.StyleMark(mark)
    mark:SetTexture(MARK_TEXTURE)
    mark:SetBlendMode("ADD")
    mark:SetVertexColor(1, 0.82, 0, 0.9)
end

function JournalMarks.Spell(button)
    return button.spellId
end

function JournalMarks.CardSpell(card)
    if card.inUse and card._spellId and card.iconFrame then
        return card._spellId, card.iconFrame
    end
    return nil
end

function JournalMarks.Hint(button)
    local id = button.spellId
    if not id or button._ebOriginal == nil or orbArmed() then return nil end
    return reopens(id) and L.HUNT_REOPEN or ns.Wishes.Floor(id) and L.HUNT_UNMARK or L.HUNT_MARK
end

local function toggleMark(button, on)
    local mark = button._ebMark
    if on and not mark then
        mark = button:CreateTexture(nil, "OVERLAY")
        JournalMarks.StyleMark(mark)
        for corner, shift in pairs(MARK_CORNERS) do
            mark:SetPoint(corner, button.icon or button, corner, shift, -shift)
        end
        button._ebMark = mark
    end
    if on then
        mark:Show()
    elseif mark then
        mark:Hide()
    end
end

local function tilesOf(child)
    local tiles = { child:GetChildren() }
    local kept = 0
    for i = 1, #tiles do
        local tile = tiles[i]
        tiles[i] = nil
        if tile.GetObjectType and tile:GetObjectType() == "Button" then
            kept = kept + 1
            tiles[kept] = tile
        end
    end
    return tiles, kept
end

local function rebuild(grid)
    local child = grid.scroll:GetScrollChild()
    local held = child and child:GetNumChildren() or -1
    if grid.child == child and grid.held == held then return end
    grid.child, grid.held = child, held
    if child then
        grid.buttons, grid.n = tilesOf(child)
    else
        grid.n = 0
    end
end

local function paint(grid)
    local buttons, n = grid.buttons, grid.n
    if n == 0 then return end
    local mark = skin()
    local skinned = mark and true or false
    if grid.skinned ~= skinned then
        grid.skinned = skinned
        token = token + 1
    end
    local Hunt = ns.Hunt
    local Wishes = ns.Wishes
    for i = 1, n do
        local b = buttons[i]
        local id = b.spellId
        if b._ebId ~= id then
            b._ebId = id
            adopt(b)
            b._ebGen = nil
        end
        if b._ebGen ~= token then
            b._ebGen = token
            if mark then
                local anchor = b.icon or b
                mark.attach(b, anchor, anchor:GetWidth(), b.icon)
                mark.set(b, Hunt.RoleOf(id))
                toggleMark(b, false)
                b._ebRole = true
            else
                if b._ebRole then
                    if EbonAPI.EchoMark then EbonAPI.EchoMark.set(b, nil) end
                    b._ebRole = nil
                end
                toggleMark(b, id and Wishes.Has(id))
            end
        end
    end
end

local function sweepGrid(grid)
    rebuild(grid)
    paint(grid)
end

local function sweep()
    for i = 1, 2 do
        local grid = grids[i]
        local scroll = grid.scroll
        if scroll and scroll:IsVisible() then
            api:Guard("WISHLIST.JOURNAL_SWEEP", sweepGrid, grid)
        end
    end
end

local function anyShown()
    for i = 1, 2 do
        local scroll = grids[i].scroll
        if scroll and scroll:IsVisible() then return true end
    end
    return false
end

local function sync()
    local on = anyShown()
    if on == running then return end
    running = on
    if on then
        api:Tick(TICK, POLL, sweep)
        sweep()
    else
        api:Untick(TICK)
    end
end

local function onVisibility()
    sync()
end

local function wire(grid, scroll)
    if not scroll or grid.scroll == scroll then return end
    grid.scroll = scroll
    grid.child, grid.n, grid.held = nil, 0, -1
    scroll:HookScript("OnShow", onVisibility)
    scroll:HookScript("OnHide", onVisibility)
end

local function discover()
    local run, catalog = ns.Journal.Grids()
    wire(grids[1], run)
    wire(grids[2], catalog)
end

local function onJournal(_, kind)
    if kind == "enter" or kind == "click" then return end
    if kind == "found" then discover() end
    sync()
end

local function onData()
    token = token + 1
    if running then sweep() end
end

local function start()
    ns.Watch("wishes", onData)
    ns.Watch("hunt", onData)
    ns.Watch("journal", onJournal)
    discover()
    sync()
end

ns.Start("JournalMarks", start)
