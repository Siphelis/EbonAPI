local _, ns = ...

local Page = {}
ns.PrioritiesPage = Page

local EbonAPI = EbonAPI
local floor, max = math.floor, math.max

local root, row, watching

local function shown()
    return root ~= nil and root:IsShown()
end

local function paintAll()
    local changed = ns.PrioritiesBar.Refresh()
    if ns.PrioritiesCount.Refresh() then changed = true end
    if ns.PrioritiesBuilds.Refresh() then changed = true end
    ns.PrioritiesGrid.Refresh()
    if changed then
        local kit = EbonAPI.Kit
        if kit.relayout then kit.relayout(root, true) end
    end
end

local dirty = ns.Painter("PrioritiesPage", shown, paintAll)

local function onPrio(_, key)
    if key ~= "tab" then dirty() end
end

local function onShow()
    paintAll()
    ns.PrioritiesPanel.Refresh()
end

function Page.Build(parent, available, visibleHeight)
    local spacing = EbonAPI.Skins.value("kit.spacing")

    root = ns.api:Create("bar", parent, { layout = "VERTICAL", width = available })

    local top = ns.PrioritiesBar.Build(root, available)
    local topHeight = top:GetHeight() or 0

    local room = (visibleHeight or floor(available * 0.6)) - topHeight - spacing
    room = max(room, topHeight * 4)

    local tileWidth = ns.PrioritiesGrid.Metrics()
    local widthBuilds = ns.PrioritiesBuilds.Width()
    local widthMiddle = 4 * tileWidth
    local widthPanel = available - widthBuilds - widthMiddle - 2 * spacing

    row = ns.api:Create("bar", root, { layout = "HORIZONTAL", width = available, height = room })

    ns.PrioritiesBuilds.Build(row, widthBuilds, room)

    local middle = ns.api:Create("bar", row, { layout = "VERTICAL", width = widthMiddle, height = room })
    local countHeight = ns.PrioritiesCount.Build(middle, widthMiddle):GetHeight() or 0
    ns.PrioritiesGrid.Build(middle, widthMiddle, room - countHeight - spacing)

    ns.PrioritiesPanel.Build(row, widthPanel, room)

    if not watching then
        watching = true
        ns.Watch("prio", onPrio)
        ns.Watch("builds", dirty)
        ns.Watch("active", dirty)
        ns.Watch("wishes", dirty)
    end
    root:HookScript("OnShow", onShow)

    middle:Layout()
    row:Layout()
    root:Layout()
    root:SetHeight(topHeight + spacing + room)
    return root
end
