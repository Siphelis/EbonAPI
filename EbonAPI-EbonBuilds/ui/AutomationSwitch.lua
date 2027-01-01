local _, ns = ...

local Switch = {}
ns.AutomationSwitch = Switch

local L = ns.L
local format, ceil = string.format, math.ceil
local GAP = 26
local ICON, SPACING = 30, 8
local TITLE_PAD = 2

local sections = {}
local docked
local items

local function describe(add, on, name)
    add(L["AUTO_" .. name .. "_TIP"], "title")
    add(on and L.AUTO_ON or L.AUTO_OFF, "muted")
    add(L["AUTO_" .. name .. (on and "_TIP_TEXT" or "_TIP_OFF")], "text", true)
end

local function echoesTip(add)
    describe(add, ns.Settings.AutomationOn(), "ECHOES")
    local build = ns.Builds.GetActive()
    if build then add(format(L.AUTO_TIP_BUILD, build.title), "muted") end
    if ns.Hunt.HoldsDraw() then
        add(L.AUTO_PAUSED, "warning")
        add(L.AUTO_PAUSED_TEXT, "text", true)
    end
    add(L.AUTO_TIP_CHARACTER, "faint")
end

local function souvenirsTip(add)
    describe(add, ns.Settings.SouvenirsOn(), "SOUVENIRS")
    add(L.AUTO_SOUVENIRS_TIP_ALONE, "muted", true)
    add(L.AUTO_TIP_CHARACTER, "faint")
end

local function wishesTip(add)
    describe(add, ns.Settings.WishesOn(), "WISHES")
    local wished = ns.Target.Name(ns.Target.Get())
    add(wished and format(L.AUTO_WISHES_ACTIVE, wished) or L.AUTO_WISHES_NONE, wished and "muted" or "warning")
    add(L.AUTO_WISHES_TIP_ALONE, "muted", true)
    add(L.AUTO_TIP_CHARACTER, "faint")
end

local function list()
    if not items then
        items = {
            {
                icon = "Cards", play = ns.Marks.Cards,
                read = ns.Settings.AutomationOn,
                write = ns.Settings.SetAutomation,
                tip = echoesTip,
            },
            {
                icon = "Hourglass", play = ns.Marks.Hourglass,
                read = ns.Settings.SouvenirsOn,
                write = ns.Settings.SetSouvenirs,
                tip = souvenirsTip,
            },
            {
                icon = "Lamp", play = ns.Marks.Steam,
                read = ns.Settings.WishesOn,
                write = ns.Settings.SetWishes,
                tip = wishesTip,
            },
        }
    end
    return items
end

local function signs(bar)
    for _, item in ipairs(list()) do
        local sign = ns.Widgets.Picture(bar, {
            icon = ns.K.MEDIA .. item.icon, size = ICON, onClick = function() item.write(not item.read()) end,
        }, function(add)
            item.tip(add)
            add(item.read() and L.AUTO_CLICK_OFF or L.AUTO_CLICK_ON, "muted")
        end)
        local function play() sign:Set(item.read()) end
        item.play(sign, ICON)
        hooksecurefunc(sign, "kitRefresh", play)
        play()
    end
    sections[#sections + 1] = bar
end

function Switch.Create(parent, vertical)
    local section = ns.api:Create("bar", parent, { layout = vertical and "VERTICAL" or "HORIZONTAL" })
    local title = section:Add("text", { text = L.PRIO_BAR_AUTO, color = "heading" })
    if not vertical then
        title.spec.width, title.spec.height = ceil(title.text:GetStringWidth()) + TITLE_PAD, ICON
        title.text:ClearAllPoints()
        title.text:SetPoint("LEFT", title, "LEFT", 0, 0)
        title:Refresh()
    end
    signs(section:Add("bar", { spacing = SPACING }))
    return section
end

function Switch.Foot(parent)
    local foot = ns.api:Create("bar", parent, { spacing = SPACING })
    ns.FilterColumn.Seat(foot, parent, 6)
    signs(foot)
end

local function refresh()
    for i = 1, #sections do sections[i]:Refresh() end
end

local function onSetting(_, key)
    if ns.Settings.AUTOMATION[key] then refresh() end
end

local function dock()
    local button, open = ns.Offer.FoldButton()
    if not button then return end
    ns.Offer.OnToggle(dock)
    if not docked then
        if not open then return end
        docked = Switch.Create(button)
        docked:SetPoint("RIGHT", button, "LEFT", -GAP, 0)
    end
    if open then docked:Show() else docked:Hide() end
end

ns.Start("AutomationSwitch", function()
    ns.Watch("settings", onSetting)
    ns.Watch("hunt", refresh)
    ns.Draw.After("Show", dock)
end)
