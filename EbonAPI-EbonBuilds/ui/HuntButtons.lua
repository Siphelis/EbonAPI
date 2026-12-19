local _, ns = ...

local L = ns.L
local EbonAPI = EbonAPI
local Hunt, Wishes = ns.Hunt, ns.Wishes
local format, floor, min, select = string.format, math.floor, math.min, select

local HuntButtons = {}
ns.HuntButtons = HuntButtons

local HEIGHT, GAP, DROP = 32, 8, -8
local NO_FLOOR = 0.55

local bar, dockedTo
local buttons = {}

local function number(n)
    return EbonAPI.Format.number(n)
end

function HuntButtons.OpenFloorMenu(row)
    local menu = { { text = row.name, title = true } }
    for rank, quality in ipairs(row.qualities) do
        local label = L.RARITY_ANY
        if rank > 1 then label = format(L.RARITY_MIN, Hunt.QualityName(quality)) end
        menu[rank + 1] = {
            text = label,
            checked = quality == row.floor,
            onClick = function() Wishes.SetFloor(row.key, quality) end,
        }
    end
    ns.api:OpenMenu(menu)
end

local function pickWish()
    local menu = {}
    for rank, row in ipairs(Wishes.Armed()) do
        menu[rank] = { text = row.name, onClick = function() HuntButtons.OpenFloorMenu(row) end }
    end
    menu[1] = menu[1] or { key = "NOTHING_ARMED", disabled = true }
    ns.api:OpenMenu(menu)
end

local function differs(button, ...)
    local seen, changed = button._seen, false
    for i = 1, select("#", ...) do
        local value = select(i, ...)
        if seen[i] ~= value then
            seen[i] = value
            changed = true
        end
    end
    return changed
end

local function enable(button, ready)
    if button._ready == ready then return end
    button._ready = ready
    button:SetDisabledState(not ready)
end

local function relabel(button, text, ...)
    button._label = format(text, ...)
    button:SetLabel(button._label)
end

local reroll = { width = 190, onClick = Hunt.Reroll }

function reroll.title()
    return L.REROLL_TITLE
end

function reroll.describe(add)
    local pick, code, _, a, b = Hunt.CanReroll()
    if not pick then return add(Hunt.Why(code, a, b), "error", true) end
    local cost = Hunt.Cost()
    add(format(L.REROLL_BODY, Hunt.ColoredName(pick.spellId, pick.quality)), "text", true)
    add(format(L.REROLL_COST, number(cost), cost == 1 and "" or L.PLURAL, number(Hunt.Reserve())))
end

function reroll.paint(button)
    local state = Hunt.State()
    local ready = not state.active and Hunt.CanReroll() ~= nil
    local orbs = Hunt.ChargesKnown() and Hunt.Reserve() or "?"
    enable(button, ready)
    if differs(button, ready, state.phase, orbs) then
        relabel(button, state.phase == "idle" and L.REROLL or L.REROLL_BUSY, orbs)
    end
end

local hunt = { width = 150, onClick = Hunt.ToggleHunt }

function hunt.title()
    return Hunt.State().active and L.HUNT_RUNNING or L.HUNT_TITLE
end

function hunt.describe(add)
    local state, cost = Hunt.State(), Hunt.Cost()
    if state.active then
        add(format(L.HUNT_PROGRESS, number(state.spent), number(state.budget), number(cost)))
        return add(L.HUNT_CLICK_STOP, "muted")
    end
    local ready, code, a, b = Hunt.CanHunt()
    if not ready then return add(Hunt.Why(code, a, b), "error", true) end
    local budget = min(Hunt.Budget(), Hunt.Reserve())
    add(format(L.HUNT_BODY, Hunt.Wanted()), "text", true)
    add(format(L.HUNT_BODY_COST, number(cost), floor(budget / cost), number(budget)), "text", true)
    add(L.HUNT_BODY_MANUAL, "muted", true)
    if cost == 1 then add(L.HUNT_BODY_HINT, "faint", true) end
end

function hunt.paint(button)
    local state, cost, wishes = Hunt.State(), Hunt.Cost(), Hunt.Wanted()
    local ready = state.active or Hunt.CanHunt() ~= nil
    enable(button, ready)
    if not differs(button, ready, state.active, state.spent, state.budget, wishes, cost) then return end
    if state.active then
        relabel(button, L.HUNT_STOP, state.spent, state.budget)
    else
        relabel(button, cost > 1 and L.HUNT_MULT or L.HUNT, wishes, cost)
    end
end

local rarity = { width = 28, onClick = pickWish }

function rarity.title()
    return L.RARITY_TITLE
end

function rarity.describe(add)
    if Hunt.Wanted() == 0 then return add(L.NOTHING_ARMED, "error", true) end
    add(L.RARITY_BODY, "text", true)
    add(L.RARITY_HINT, "muted", true)
end

function rarity.dress(button)
    button.swatch = button:CreateTexture(nil, "OVERLAY")
    button.swatch:SetTexture("Interface\\Tooltips\\UI-Tooltip-Background")
    button.swatch:SetPoint("CENTER")
    button.swatch:SetWidth(rarity.width - 14)
    button.swatch:SetHeight(HEIGHT - 18)
end

function rarity.paint(button)
    local wishes = Hunt.Wanted()
    local shared = wishes > 0 and Wishes.CommonFloor() or nil
    enable(button, wishes > 0)
    if not differs(button, wishes, shared) then return end
    local r, g, b = NO_FLOOR, NO_FLOOR, NO_FLOOR
    if shared then r, g, b = Hunt.QualityRGB(shared) end
    button.swatch:SetVertexColor(r, g, b)
end

local ROLES = { reroll, hunt, rarity }

local function labelOf(button)
    return button._label or ""
end

local function explain(add, button)
    Hunt.Refresh()
    add(button._role.title(), "title")
    button._role.describe(add)
end

local function dock(parent)
    if dockedTo == parent then return end
    dockedTo = parent
    bar:SetParent(parent)
    bar:SetFrameLevel(parent:GetFrameLevel() + 20)
    bar:ClearAllPoints()
    bar:SetPoint("TOP", parent, "BOTTOM", 0, DROP)
end

local function build(parent)
    local Widgets = ns.Widgets
    bar = Widgets.Kit("bar", parent, { spacing = GAP })
    for i, role in ipairs(ROLES) do
        local button = Widgets.Kit("button", bar, {
            text = labelOf, width = role.width, height = HEIGHT, onClick = role.onClick,
        })
        button._role, button._seen = role, {}
        if role.dress then role.dress(button) end
        Widgets.Tip(button, explain)
        buttons[i] = button
    end
end

local function reveal(on)
    if not bar or bar._shown == on then return end
    bar._shown = on
    if on then bar:Show() else bar:Hide() end
end

local function update()
    local state = Hunt.State()
    local parent = state.parent
    if not parent then return reveal(false) end
    ns.Offer.OnToggle(Hunt.Refresh)
    if not state.relevant then return reveal(false) end
    if not bar then build(parent) end
    dock(parent)
    if state.impossible then return reveal(false) end
    for i = 1, #buttons do
        buttons[i]._role.paint(buttons[i])
    end
    reveal(true)
end

local function onHunt(_, nature)
    if nature == "refresh" or nature == "state" then update() end
end

ns.Start("HuntButtons", function()
    ns.Draw.After("Show", update)
    ns.Watch("hunt", onHunt)
    ns.Watch("wishes", update)
end)
