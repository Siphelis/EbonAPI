local _, ns = ...

local Delays = {}
ns.PrioritiesTabDelays = Delays

local type = type

local MIN, MAX, STEP = 0.1, 3, 0.1
local DEFAULTS = { evalDelay = 2, toastDuration = 3 }

local tx = ns.PrioritiesState.Text

local column

local function read(key)
    local value = ns.db.account.settings[key]
    if type(value) ~= "number" then return DEFAULTS[key] end
    return value
end

local function write(key, value)
    local store = ns.db.account.settings
    if type(value) ~= "number" or value < MIN or value > MAX or store[key] == value then return end
    store[key] = value
    ns.Changed("settings", key)
end

local function addRange(key, labelKey, width)
    column:Add("range", {
        width = width,
        text = function() return tx(labelKey) end,
        min = MIN,
        max = MAX,
        step = STEP,
        get = function() return read(key) end,
        onChange = function(_, value) write(key, value) end,
    })
end

local function refresh()
    column:Refresh()
end

function Delays.Build(parent, width, height)
    column = ns.api:Create("bar", parent, { layout = "VERTICAL", width = width, height = height })
    addRange("evalDelay", "prio.delay.action", width)
    addRange("toastDuration", "prio.delay.toast", width)
    return column, refresh
end
