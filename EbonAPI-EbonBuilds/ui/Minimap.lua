local _, ns = ...

local Minimap = {}
ns.Minimap = Minimap

ns.api:DB({ account = { minimapAngle = 220 } })

function Minimap.ToggleEchos()
    local window = ns.Journal.Window()
    if window and window:IsShown() and PanelTemplates_GetSelectedTab(window) == 1 then
        HideUIPanel(window)
    else
        EbonAPI.Ebonhold.ShowEchoes(true)
    end
end

local function onClick(_, mouseButton)
    if mouseButton == "LeftButton" then
        Minimap.ToggleEchos()
    end
end

ns.Start("Minimap", function()
    ns.api:MinimapButton({
        angle = ns.db.account.minimapAngle,
        text = ns.NAME,
        tipKey = "MINIMAP_TIP",
        onClick = onClick,
    })
end)
