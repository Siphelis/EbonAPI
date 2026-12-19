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
local LINES = { "header", "echo", "footer" }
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
local frame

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

local function showNext()
    if #queue == 0 then
        api:CancelAfter(TIMER)
        frame:Hide()
        return
    end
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
    frame:Refresh()
    frame:Show()
    api:After(TIMER, duration(), showNext)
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
    f:SetScript("OnEnter", pause)
    f:SetScript("OnLeave", resume)
    for _, name in ipairs(LINES) do
        local look = LOOKS[name]
        local element = f:Add("text", {
            size = look and look.size, color = look and look.color, width = TEXT_W,
            text = lineText, hidden = lineEmpty,
        })
        element._line = name
        element.text:SetJustifyH("CENTER")
    end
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

ns.Start("Toast", function()
    ns.Watch("auto", onAuto)
end)
