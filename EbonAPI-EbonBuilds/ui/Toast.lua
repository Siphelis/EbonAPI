local _, ns = ...

local Toast = {}
ns.Toast = Toast

local L = ns.L
local api = ns.api

local TOAST_W = 520
local TOAST_PAD = 8
local TOAST_GAP = 4
local TOAST_TOP = 20
local TEXT_W = TOAST_W - TOAST_PAD * 2
local TIMER = "Toast"
local ROW_H = 22
local BUTTON_W = 110
local LINES = { "header", "echo" }
local LOOKS = { header = { size = "medium", color = "heading" } }
local NO_RUN = {}
local ACTION_COLORS = {
    Banish = "|cffff4444", Reroll = "|cff44aaff",
    Freeze = "|cff44ccff", Select = "|cff44ff44",
}

local format = string.format
local concat = table.concat
local wipe = wipe

local queue = {}
local parts = {}
local shown = { header = "", echo = "", footer = "" }
local off = false
local SECTION = {
    { on = "AutomationOn", set = "SetAutomation" },
    { on = "SouvenirsOn", set = "SetSouvenirs" },
    { on = "WishesOn", set = "SetWishes", chosen = true },
}
local switched = {}
local frame, showNext

local function left(run, granted, used)
    return (run[granted] or 0) - (run[used] or 0)
end

local function footer()
    local run = EbonAPI.State.GetRun() or NO_RUN
    return format(L.TOAST_CHARGES, run.remainingBanishes or 0,
        left(run, "totalRerolls", "usedRerolls"), left(run, "totalFreezes", "usedFreezes"))
end

local function duration()
    return ns.db.account.settings.toastDuration or 3
end

local function display()
    frame:Refresh()
    frame:Show()
    api:After(TIMER, duration(), showNext)
end

function showNext()
    if #queue == 0 then
        api:CancelAfter(TIMER)
        frame:Hide()
        return
    end
    off = false
    local entry = table.remove(queue, 1)
    local action, target, count = entry[1], entry[2], entry[3]
    local color = ACTION_COLORS[action:match("^(%a+)") or action] or "|cffffffff"
    wipe(parts)
    for i = 1, count do
        local base = 4 * i
        if i > 1 then parts[#parts + 1] = "    " end
        local marked = entry[base] == target
        if marked then parts[#parts + 1] = "|cffffff00>> |r" end
        parts[#parts + 1] = format("|cff%s%s (%s)|r", ns.QualityHex(entry[base + 2]) or "ffffff", entry[base + 1], ns.Widgets.FormatScore(entry[base + 3]))
        if marked then parts[#parts + 1] = " |cffffff00<<|r" end
    end
    shown.header = color .. format(L.TOAST_AUTOMATION, ns.ActionName(action)) .. "|r"
    shown.echo = concat(parts)
    shown.footer = footer()
    display()
end

local function showOff()
    off = true
    local panel = EbonAPI.Ebonhold.PerkFrame()
    shown.header = L.TOAST_OFF
    shown.echo = panel and panel:IsShown() and "" or L.TOAST_OFF_HINT
    shown.footer = ""
    display()
end

local function pause()
    api:CancelAfter(TIMER)
end

local function resume()
    api:After(TIMER, duration(), showNext)
end

local function lineText(element)
    return shown[element._line]
end

local function lineEmpty(element)
    return shown[element._line] == ""
end

local function hold(element)
    element:HookScript("OnEnter", pause)
    element:HookScript("OnLeave", resume)
end

local function buttonText()
    return off and L.TOAST_ENABLE or L.TOAST_DISABLE
end

local function sectionOn()
    for _, entry in ipairs(SECTION) do
        if ns.Settings[entry.on]() then return true end
    end
    return false
end

local function switch()
    local Settings = ns.Settings
    if off then
        local known = #switched > 0
        for _, entry in ipairs(known and switched or SECTION) do
            if known or not entry.chosen then Settings[entry.set](true) end
        end
        wipe(switched)
        return
    end
    wipe(switched)
    for _, entry in ipairs(SECTION) do
        if Settings[entry.on]() then switched[#switched + 1] = entry end
    end
    for _, entry in ipairs(switched) do Settings[entry.set](false) end
end

local function build()
    local f = ns.Widgets.Kit("bar", UIParent, {
        frame = "SMALL", layout = "VERTICAL", spacing = TOAST_GAP, padding = TOAST_PAD, width = TOAST_W,
    })
    api:Track("Toast", f)
    f:SetPoint("TOP", UIParent, "TOP", 0, -TOAST_TOP)
    f:SetFrameStrata("TOOLTIP")
    f:Hide()
    f:EnableMouse(true)
    f:SetScript("OnMouseDown", showNext)
    hold(f)
    for _, name in ipairs(LINES) do
        local look = LOOKS[name]
        local element = f:Add("text", {
            size = look and look.size, color = look and look.color, width = TEXT_W,
            text = lineText, hidden = lineEmpty,
        })
        element._line = name
        element.text:SetJustifyH("CENTER")
    end
    local row = f:Add("bar", { layout = "NONE", width = TEXT_W, height = ROW_H })
    local charges = row:Add("text", { width = TEXT_W - BUTTON_W - TOAST_PAD, text = lineText })
    charges._line = "footer"
    charges:SetPoint("LEFT", row, "LEFT", 0, 0)
    local button = ns.Widgets.Kit("button", row, { text = buttonText, height = ROW_H, minWidth = BUTTON_W, onClick = switch })
    button:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    hold(button)
    return f
end

local function onAuto(_, action, targetIndex)
    local scored = ns.Automation.Scored()
    local count = #scored
    local entry = { action, targetIndex, count }
    for i = 1, count do
        local s, base = scored[i], 4 * i
        entry[base] = s.index
        entry[base + 1] = s.name
        entry[base + 2] = s.quality
        entry[base + 3] = s.score
    end
    queue[#queue + 1] = entry
    if not frame then frame = build() end
    if not frame:IsShown() then showNext() end
end

local function onSetting(_, key)
    if not (ns.Settings.AUTOMATION[key] and frame and frame:IsShown()) then return end
    wipe(queue)
    if sectionOn() then showNext() else showOff() end
end

ns.Start("Toast", function()
    ns.Watch("auto", onAuto)
    ns.Watch("settings", onSetting)
end)
