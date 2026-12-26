local _, ns = ...

local Switch = {}
ns.AutomationSwitch = Switch

local L = ns.L
local format = string.format
local GAP = 26
local COMPASS, ICON, MARGIN = 86, 34, 5
local ORANGE = "|cffff8000%s|r"

local sections = {}
local docked
local items

local function echoesText()
    if ns.Hunt.HoldsDraw() then return format(ORANGE, L.SHELL_TAB_ECHOES) end
    return L.SHELL_TAB_ECHOES
end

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

local function list()
    if not items then
        items = {
            {
                icon = "inv_10_inscription_darkmooncards2_darkmoondecktoy_color1",
                text = echoesText,
                read = ns.Settings.AutomationOn,
                write = ns.Settings.SetAutomation,
                tip = echoesTip,
            },
            {
                icon = "ability_evoker_rewind2",
                text = L.AUTO_SOUVENIRS,
                read = ns.Settings.SouvenirsOn,
                write = ns.Settings.SetSouvenirs,
                tip = souvenirsTip,
            },
        }
    end
    return items
end

function Switch.Create(parent, vertical)
    local section = ns.api:Create("bar", parent, { layout = vertical and "VERTICAL" or "HORIZONTAL" })
    section:Add("text", { text = L.PRIO_BAR_AUTO, color = "heading" })
    local line = vertical and section:Add("bar") or section
    for _, item in ipairs(list()) do
        local box = line:Add("toggle", {
            text = item.text,
            get = item.read,
            onChange = function(_, value) item.write(value and true or false) end,
        })
        ns.Widgets.Tip(box, item.tip, "ANCHOR_TOP")
    end
    sections[#sections + 1] = section
    return section
end

local function compassTip(add)
    add(ns.Hunt.IsHunting() and L.HUNT_EMBLEM_ON or L.HUNT_EMBLEM_OFF, "text")
end

local function newCompass(foot)
    local hunt = ns.Hunt
    if not EbonAPI.Emblem.available("hunt") then
        return ns.Widgets.Kit("toggle", foot, {
            text = L.TOGGLE, get = hunt.GetArmed, onChange = function(_, value) hunt.SetArmed(value and true or false) end,
        })
    end
    return ns.Widgets.Kit("emblem", foot, {
        name = "hunt", size = COMPASS, get = hunt.IsHunting, onClick = function() hunt.SetArmed(not hunt.GetArmed()) end,
    })
end

function Switch.Foot(parent)
    local foot = CreateFrame("Frame", nil, parent)
    foot:SetWidth(ns.FilterColumn.WIDTH)
    foot:SetHeight(COMPASS)
    foot:SetPoint("BOTTOM", parent, "BOTTOM", 0, MARGIN)
    local compass = newCompass(foot)
    compass:SetPoint("CENTER", foot, "CENTER", 0, 0)
    ns.Widgets.Tip(compass, compassTip)
    local parts = { compass }
    for i, item in ipairs(list()) do
        local side = i == 1 and "LEFT" or "RIGHT"
        parts[i + 1] = ns.Widgets.Picture(foot, {
            icon = item.icon, round = true, size = ICON, lit = item.read, onClick = function() item.write(not item.read()) end,
        }, function(add)
            item.tip(add)
            add(item.read() and L.AUTO_CLICK_OFF or L.AUTO_CLICK_ON, "muted")
        end)
        parts[i + 1]:SetPoint(side, foot, side, 0, 0)
    end
    function foot:Refresh()
        for i = 1, #parts do parts[i]:Refresh() end
    end
    sections[#sections + 1] = foot
    return foot
end

local function onSetting(_, key)
    if key ~= "automation" and key ~= "souvenirs" then return end
    for i = 1, #sections do sections[i]:Refresh() end
end

local function onHunt()
    for i = 1, #sections do sections[i]:Refresh() end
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
    ns.Watch("hunt", onHunt)
    ns.Draw.After("Show", dock)
end)
