local _, ns = ...

local Page = {}
ns.PrioritiesPage = Page

local EbonAPI = EbonAPI

local AROUND = { filter = true, sort = true, search = true }

local root, watching

local function shown()
    return root ~= nil and root:IsVisible()
end

local function paint()
    local changed = ns.PrioritiesBar.Refresh()
    if ns.PrioritiesCount.Refresh() then changed = true end
    if ns.PrioritiesBuilds.Refresh() then changed = true end
    ns.PrioritiesGrid.Refresh()
    if changed then EbonAPI.Kit.relayout(root, true) end
end

local around = ns.Painter("PrioritiesPage", shown, paint)
local options = ns.Painter("PrioritiesOptions", shown, function() ns.api:RefreshOptions() end)

local function dirty(_, key)
    around()
    if not AROUND[key] then options() end
end

function Page.Build(parent, width, height)
    local spacing = EbonAPI.Skins.value("kit.spacing")

    root = ns.api:Create("bar", parent, { layout = "VERTICAL", width = width })

    local top = ns.PrioritiesBar.Build(root, width):GetHeight() + spacing
    local room = height - top
    local middle, rail = 4 * ns.PrioritiesGrid.Metrics(), ns.PrioritiesBuilds.Width()
    local row = ns.api:Create("bar", root, { layout = "HORIZONTAL", width = width, height = room })

    ns.PrioritiesBuilds.Build(row, rail, room)

    local column = ns.api:Create("bar", row, { layout = "VERTICAL", width = middle, height = room })
    local count = ns.PrioritiesCount.Build(column, middle):GetHeight()
    ns.PrioritiesGrid.Build(column, middle, room - count - spacing)

    if not watching then
        watching = true
        for _, domain in ipairs({ "prio", "builds", "active", "wishes", "hunt" }) do ns.Watch(domain, dirty) end
    end
    root:HookScript("OnShow", paint)

    column:Layout()
    row:Layout()
    root:Layout()
    root:SetHeight(height)
    return root, rail + middle + 2 * spacing, top
end
