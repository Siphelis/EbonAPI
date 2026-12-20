local _, ns = ...

local Ebonhold = EbonAPI.Ebonhold

local Offer = {}
ns.Offer = Offer

local HIDE, CHOOSE = "PerkHideButton", "PerkChooseButton"
local unhooked = { [HIDE] = true, [CHOOSE] = true }
local listeners = {}

local function unfold()
    local panel = Ebonhold.PerkFrame()
    if not (panel and panel.perksHidden) then return end
    local button = Ebonhold.Frame(CHOOSE)
    if button and button:IsShown() then button:Click() end
end

local function onHunt(_, kind)
    if kind == "unfold" then ns.api:After("Offer.unfold", ns.K.FRAME, unfold) end
end

local function onClick()
    for fn in pairs(listeners) do fn() end
end

function Offer.FoldButton()
    local panel = Ebonhold.PerkFrame()
    local open = panel and panel:IsShown() and not panel.perksHidden
    return Ebonhold.Frame(HIDE), open and true or false
end

function Offer.OnToggle(fn)
    listeners[fn] = true
    for name in pairs(unhooked) do
        local button = Ebonhold.Frame(name)
        if button then
            unhooked[name] = nil
            button:HookScript("OnClick", onClick)
        end
    end
end

ns.Start("Offer", function()
    ns.Watch("hunt", onHunt)
end)
