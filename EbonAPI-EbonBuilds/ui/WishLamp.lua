local _, ns = ...

local WishLamp = {}
ns.WishLamp = WishLamp

local L, Target = ns.L, ns.Target
local format = string.format
local DIM = 0.45

local function onClick(lamp, button)
    local entry, activate = lamp.entry, button == "RightButton"
    if Target.Waiting(entry) then return end
    local slot, content = Target.SlotOf(entry), Target.Content(entry)
    if not slot then
        if not activate then Target.Add(entry) end
    elseif activate then
        Target.Activate(slot == Target.Get() and 0 or slot, content)
    else
        ns.api:Confirm(format(L.PLAYERS_WISH_REMOVE_ASK, Target.Name(slot)), function() Target.Remove(slot, content) end)
    end
end

local function fill(add, lamp)
    local entry = lamp.entry
    if not entry then return false end
    local slot = Target.SlotOf(entry)
    if not Target.CanWish(entry) then
        add(L.PLAYERS_WISH_ADD, "title")
        add(L.PLAYERS_WISH_CLASS, "error")
    elseif Target.Waiting(entry) then
        add(L.PLAYERS_WISH_WAITING, "muted")
    elseif not slot then
        add(L.PLAYERS_WISH_ADD, "title")
        add(L.PLAYERS_WISH_TEXT, "text", true)
    else
        local active = slot == Target.Get()
        add(active and L.PLAYERS_WISH_ON or L.PLAYERS_WISH_OFF, "title")
        add(L.PLAYERS_WISH_REMOVE, "muted")
        add(active and L.PLAYERS_WISH_CLICK_OFF or L.PLAYERS_WISH_CLICK_ON, "muted")
    end
end

local function setEntry(lamp, entry)
    lamp.entry = entry
    lamp:Set(Target.SlotOf(entry) ~= nil)
    lamp:SetAlpha(Target.CanWish(entry) and not Target.Waiting(entry) and 1 or DIM)
end

function WishLamp.Create(parent, size)
    local lamp = ns.Marks.Lamp(parent, size)
    lamp:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    lamp:SetScript("OnClick", onClick)
    lamp.SetEntry = setEntry
    ns.Widgets.Tip(lamp, fill)
    return lamp
end
