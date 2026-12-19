local _, ns = ...

local Ebonhold = EbonAPI.Ebonhold

local Offer = {}
ns.Offer = Offer

local HIDE, CHOOSE = "PerkHideButton", "PerkChooseButton"
local unhooked = { [HIDE] = true, [CHOOSE] = true }

local function unfold()
    local panel = Ebonhold.PerkFrame()
    if not (panel and panel.perksHidden) then return end
    local button = Ebonhold.Frame(CHOOSE)
    if button and button:IsShown() then button:Click() end
end

local function onHunt(_, kind)
    if kind == "unfold" then ns.api:After("Offer.unfold", ns.K.FRAME, unfold) end
end

function Offer.OnToggle(fn)
    for name in pairs(unhooked) do
        local button = Ebonhold.Frame(name)
        if button then
            unhooked[name] = nil
            button:HookScript("OnClick", fn)
        end
    end
end

ns.Start("Offer", function()
    ns.Watch("hunt", onHunt)
end)
