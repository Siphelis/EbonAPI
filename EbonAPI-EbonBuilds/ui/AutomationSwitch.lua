local _, ns = ...

local Switch = {}
ns.AutomationSwitch = Switch

local L = ns.L
local GAP = 26

local boxes = {}
local docked

local function isOn()
    return ns.Settings.AutomationOn()
end

local function set(_, value)
    ns.Settings.SetAutomation(value)
end

function Switch.Create(parent)
    local box = ns.api:Create("toggle", parent, { text = L.PRIO_BAR_AUTO, get = isOn, onChange = set })
    boxes[#boxes + 1] = box
    return box
end

local function onSetting(_, key)
    if key ~= "automation" then return end
    for i = 1, #boxes do boxes[i]:Refresh() end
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
    ns.Draw.After("Show", dock)
end)
