local _, ns = ...

local Options = {}
ns.Options = Options

function Options.Register()
    ns.api:Options({
        type = "group",
        name = ns.NAME,
        around = ns.PrioritiesPage.Build,
        args = {
            weights = ns.PrioritiesTabWeights.Options(1),
            automation = ns.PrioritiesTabAuto.Options(2),
            wishes = ns.PrioritiesTabWishes.Options(3),
            delays = ns.PrioritiesTabDelays.Options(4),
        },
    })
end

ns.Start("Options", Options.Register)
