local _, ns = ...

local Options = {}
ns.Options = Options

local L = ns.L

local function get(info)
    return ns.db.account.settings[info[#info]]
end

local function set(info, value)
    local key = info[#info]
    ns.db.account.settings[key] = value
    ns.Changed("settings", key)
end

local function title()
    return L.SHELL_TAB_PRIORITIES
end

local function build(parent, available, visibleHeight)
    return ns.PrioritiesPage.Build(parent, available, visibleHeight)
end

function Options.Register()
    ns.api:Options({
        type = "group",
        name = ns.NAME,
        get = get,
        set = set,
        args = {
            priorities = {
                type = "description", order = 0, view = "kit",
                name = title,
                build = build,
            },
        },
    })
end

ns.Start("Options", Options.Register)
