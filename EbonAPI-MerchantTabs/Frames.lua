local _, ns = ...

ns.Frames = {}

local parked = {}
local muted = {}

local function Place(frame)
    frame:SetAlpha(0)
    frame:EnableMouse(false)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMRIGHT", 1000, -1000)
end

function ns.Frames.Park(frame)
    if not frame then return end
    parked[frame] = true
    Place(frame)
end

function ns.Frames.Parked(frame)
    return parked[frame] == true
end

function ns.Frames.Restore(frame)
    if not frame then return end
    parked[frame] = nil
    frame:SetAlpha(1)
    frame:EnableMouse(true)
    if frame:IsShown() then
        if type(UpdateUIPanelPositions) == "function" then
            UpdateUIPanelPositions(frame)
        else
            frame:ClearAllPoints()
            frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
        end
    end
end

function ns.Frames.Mute(frame, event)
    if not frame or not event then return end
    local list = muted[frame]
    if list and list[event] then return end
    if frame.IsEventRegistered and not frame:IsEventRegistered(event) then return end
    frame:UnregisterEvent(event)
    if not list then
        list = {}
        muted[frame] = list
    end
    list[event] = true
end

function ns.Frames.Unmute(frame, event)
    if not frame or not event then return end
    local list = muted[frame]
    if not list or not list[event] then return end
    list[event] = nil
    if next(list) == nil then muted[frame] = nil end
    frame:RegisterEvent(event)
end

function ns.Frames.UnmuteAll()
    local old = muted
    muted = {}
    for frame, list in pairs(old) do
        for event in pairs(list) do
            frame:RegisterEvent(event)
        end
    end
end

if type(UpdateUIPanelPositions) == "function" then
    hooksecurefunc("UpdateUIPanelPositions", function()
        for frame in pairs(parked) do
            Place(frame)
        end
    end)
end
