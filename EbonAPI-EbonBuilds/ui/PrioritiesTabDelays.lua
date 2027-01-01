local _, ns = ...

local Tab = {}
ns.PrioritiesTabDelays = Tab

local State = ns.PrioritiesState

local function delay(order, key, label)
    return {
        type = "range", order = order, name = State.Name(label), width = "full", min = 0.1, max = 3, step = 0.1,
        get = function() return ns.db.account.settings[key] end,
        set = function(_, value)
            ns.db.account.settings[key] = value
            ns.Changed("settings", key)
        end,
    }
end

function Tab.Options(order)
    return State.Section(order, "PRIO_TAB_DELAYS", {
        action = delay(1, "evalDelay", "PRIO_DELAY_ACTION"),
        toast = delay(2, "toastDuration", "PRIO_DELAY_TOAST"),
    }, "spell_nature_timestop")
end
