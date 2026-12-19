local _, ns = ...

local L = ns.L

local SouvenirPrompt = {}
ns.SouvenirPrompt = SouvenirPrompt

local box, boxLabel

local function onClick(self)
    local build = ns.Builds.GetActive()
    if not build then return end
    local settings = {}
    for k, v in pairs(build.settings or {}) do
        settings[k] = v
    end
    settings.manageSouvenirs = self:GetChecked() and true or false
    ns.Builds.Save(build.id, { settings = settings })
end

local function create(frame)
    box = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
    boxLabel = box:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    boxLabel:SetPoint("LEFT", box, "RIGHT", 2, 0)
    boxLabel:SetText(L.DRAW_SOUVENIR_DONTASK)
    box:SetScript("OnClick", onClick)
end

function SouvenirPrompt.OnShow()
    local frame = EbonAPI.Ebonhold.PerkFrame()
    if not frame or not EbonAPI.Ebonhold.HasMemoryCard() or ns.Automation.ManagesSouvenirs() ~= false then
        if box then box:Hide() end
        return
    end
    if not box then create(frame) end
    box:SetParent(frame)
    box:ClearAllPoints()
    local half = (box:GetWidth() + 2 + boxLabel:GetStringWidth()) / 2
    box:SetPoint("TOP", frame, "CENTER", 363 - half, -106)
    box:SetChecked(false)
    box:Show()
end

function SouvenirPrompt.OnHide()
    if box then box:Hide() end
end

ns.Draw.After("Show", SouvenirPrompt.OnShow)
ns.Draw.After("Hide", SouvenirPrompt.OnHide)
