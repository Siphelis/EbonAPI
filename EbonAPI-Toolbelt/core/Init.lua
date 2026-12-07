local folder, ns = ...

ns.NAME = "Toolbelt"
ns.FOLDER = folder
ns.Strings = {}
ns.api = EbonAPI and EbonAPI:NewAddon(ns.NAME, 2, 1, { icon = "INV_Misc_Bag_08" }) or nil

function ns.Present()
    local eh = EbonAPI and EbonAPI.Ebonhold
    return (eh and eh.IsPresent and eh.IsPresent()) and true or false
end

function ns.Owned(tool)
    local tb = EbonAPI and EbonAPI.Toolbelt
    if not (tb and tb.Owned) then return false end
    return tb.Owned(tool) == true
end

function ns.Send(fields)
    local actions = EbonAPI and EbonAPI.Actions
    if actions and actions.SetToolbeltLoot then
        return actions.SetToolbeltLoot(fields)
    end
    return nil
end

function ns.Loot()
    local decoders = EbonAPI and EbonAPI.Decoders
    local card = decoders and decoders.get and decoders.get(1270)
    return card and card.loot or nil
end

local SELL_QUIET = 0.5

local function AutoSell()
    if ns.Vendor and ns.Vendor.AutoSell then
        ns.Vendor.AutoSell()
    end
end

local seller = CreateFrame("Frame")
seller:Hide()
seller:SetScript("OnUpdate", function(self, elapsed)
    self.wait = self.wait - elapsed
    if self.wait > 0 then return end
    self:Hide()
    if not UnitAffectingCombat("player") then
        AutoSell()
    end
end)

function ns.SellSoon()
    seller.wait = SELL_QUIET
    seller:Show()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, event, addonName)
    if event == "PLAYER_REGEN_ENABLED" then
        AutoSell()
        return
    end

    if event == "BAG_UPDATE" or event == "MERCHANT_SHOW" then
        ns.SellSoon()
        return
    end

    if addonName ~= ns.FOLDER then return end
    self:UnregisterEvent("ADDON_LOADED")
    self:RegisterEvent("PLAYER_REGEN_ENABLED")
    self:RegisterEvent("BAG_UPDATE")
    self:RegisterEvent("MERCHANT_SHOW")

    local lang = ns.Strings[GetLocale()] or ns.Strings.enUS
    setmetatable(lang, { __index = ns.Strings.enUS })
    ns.L = setmetatable({}, { __index = lang })

    EbonAPIToolbeltCharDB = EbonAPIToolbeltCharDB or {}

    local tb = EbonAPI and EbonAPI.Toolbelt
    if tb and tb.SetOpener then
        local function Toggler(key)
            return function()
                local m = ns[key]
                if m.IsShown() then
                    m.Close()
                else
                    m.Open()
                end
            end
        end
        tb.SetOpener("vendor", Toggler("Vendor"))
        tb.SetOpener("loot", Toggler("Eye"))
    end

    SLASH_EBTROUSSE1 = "/ebtrousse"
    SlashCmdList["EBTROUSSE"] = function(msg)
        local cmd = string.lower((string.gsub(msg or "", "^%s*(.-)%s*$", "%1")))
        if cmd == "oeil" then
            if ns.Eye and ns.Eye.Open then
                ns.Eye.Open()
            end
        elseif cmd == "marchand" then
            if ns.Vendor and ns.Vendor.Open then
                ns.Vendor.Open()
            end
        else
            DEFAULT_CHAT_FRAME:AddMessage(ns.L.TB_HELP)
        end
    end
end)
