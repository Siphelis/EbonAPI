local _, ns = ...

local Tab = {}
ns.PrioritiesTabAuto = Tab

local GetSpellInfo = GetSpellInfo
local format, sort = string.format, table.sort
local ipairs, pairs, type, tostring = ipairs, pairs, type, tostring

local WEIGHT_THRESHOLDS = {
    { key = "autoBanishPct", label = "PRIO_AUTO_BANBELOW", min = 0, max = 100, step = 1 },
    { key = "autoRerollPct", label = "PRIO_AUTO_REROLLBELOW", min = 0, max = 300, step = 1 },
    { key = "rerollGuardPct", label = "PRIO_AUTO_REROLLGUARD", min = 0, max = 100, step = 1 },
    { key = "autoFreezePct", label = "PRIO_AUTO_FREEZEABOVE", min = 0, max = 100, step = 1 },
}
local MATRIX_THRESHOLDS = {
    { key = "matrixBanishBelow", label = "PRIO_AUTO_BANBELOW", absolute = true, stars = 2, min = -5, max = 8, step = 0.1 },
    { key = "matrixRerollBelow", label = "PRIO_AUTO_REROLLBELOW", absolute = true, stars = 3, min = -5, max = 8, step = 0.1 },
    { key = "matrixRerollGuard", label = "PRIO_AUTO_REROLLGUARD", absolute = true, stars = 3, min = -5, max = 8, step = 0.1 },
    { key = "matrixFreezeAbove", label = "PRIO_AUTO_FREEZEABOVE", absolute = true, stars = 4, min = -5, max = 8, step = 0.1 },
    { key = "matrixWeightFactor", label = "PRIO_AUTO_WEIGHTFACTOR", absolute = true, min = 0, max = 3, step = 0.1 },
}
local FAMILIES = { "Tank", "Healer", "Melee", "Ranged", "Caster", "Survivability" }

local State = ns.PrioritiesState
local L = ns.L

local EMPTY = {}
local items, itemsBuild, itemsGen = EMPTY, nil, -1

local function settings()
    local build = State.Build()
    return build and ns.Settings.Settings(build) or EMPTY
end

local function source()
    return settings().scoreSource == "weights" and "weights" or "matrix"
end

local function bestMode()
    return (settings().echoBanAllMode or "highestScore") == "highestScore"
end

local function banLess(a, b)
    if a.text ~= b.text then return a.text < b.text end
    return a.spellId < b.spellId
end

local function removeBan(action)
    ns.Settings.RemoveBan(action.spellId, State.Build())
    State.Changed()
end

local function banItems()
    local build = State.Build()
    if build == itemsBuild and itemsGen == ns.gen.builds then return items end
    itemsBuild, itemsGen = build, ns.gen.builds
    items = {}
    for spellId, name in pairs(settings().echoBanList or EMPTY) do
        items[#items + 1] = {
            spellId = spellId,
            value = spellId,
            text = type(name) == "string" and name or (GetSpellInfo(spellId) or tostring(spellId)),
            actions = { { text = L.PRIO_REMOVE, spellId = spellId, onClick = removeBan } },
        }
    end
    sort(items, banLess)
    return items
end

local function addBan()
    local echoId = State.State().echoId
    ns.Settings.AddBan(echoId, GetSpellInfo(echoId) or tostring(echoId), State.Build())
    State.Changed()
end

local function advised()
    return not ns.Settings.ThresholdsSet(MATRIX_THRESHOLDS, State.Build())
end

local function thresholds()
    local args = {
        advised = {
            type = "execute", order = 20, name = State.Name("PRIO_AUTO_ADVISED"), width = "full", disabled = advised,
            hidden = function() return source() == "weights" end,
            func = function() ns.Settings.ClearThresholds(MATRIX_THRESHOLDS, State.Build()) end,
        },
    }
    for kind, list in pairs({ weights = WEIGHT_THRESHOLDS, matrix = MATRIX_THRESHOLDS }) do
        for i, entry in ipairs(list) do
            args[entry.key] = {
                type = "range", order = i, name = State.Name(entry.label), width = "full",
                min = entry.min, max = entry.max, step = entry.step,
                hidden = function() return source() ~= kind end,
                get = function()
                    local build = State.Build()
                    return ns.Settings.ThresholdValue(entry, build) or ns.Rating.Floor(build.class or ns.Class(), entry.stars) or entry.min
                end,
                set = function(_, value) ns.Settings.SetThreshold(entry, value, State.Build()) end,
            }
        end
    end
    return args
end

function Tab.Options(order)
    local families = {}
    for i, family in ipairs(FAMILIES) do
        families[family] = {
            type = "toggle", order = i, name = function() return ns.FamilyName(family) end,
            get = function()
                local list = settings().banishFamilyWhitelist
                return list and list[family] and true or false
            end,
            set = function(_, value) ns.Settings.SetFamilyProtected(family, value and true or false, State.Build()) end,
        }
    end

    return State.Section(order, "PRIO_TAB_AUTOMATION", State.Scored({
        source = State.Box(1, "PRIO_AUTO_SOURCE", {
            source = {
                type = "select", order = 1, name = State.Name("PRIO_AUTO_SOURCE"), width = "full", get = source,
                values = function() return { matrix = L.PRIO_AUTO_SOURCE_MATRIX, weights = L.PRIO_AUTO_SOURCE_WEIGHTS } end,
                sorting = { "matrix", "weights" },
                set = function(_, key) if key ~= source() then ns.Settings.ToggleScoreSource(State.Build()) end end,
            },
            mode = {
                type = "toggle", order = 2, width = "full", get = bestMode,
                name = function() return format(L.PRIO_PAIR, L.PRIO_AUTO_MODE, L.PRIO_AUTO_MODE_BEST) end,
                set = function() ns.Settings.ToggleBanAllMode(State.Build()) end,
            },
        }, "inv_misc_note_05"),
        families = State.Box(2, "PRIO_AUTO_FAMILIES", families, "spell_holy_devotionaura"),
        thresholds = State.Box(3, "PRIO_AUTO_THRESHOLDS", thresholds(), "inv_misc_enggizmos_19", function()
            return source() == "weights" and "" or advised() and L.PRIO_AUTO_THRESHOLDS_ADVISED or L.PRIO_BAR_SHOW_MODIFIED
        end),
        banned = State.Box(4, "PRIO_AUTO_BANNED", {
            ban = {
                type = "execute", order = 1, name = State.Name("PRIO_AUTO_BAN"), width = "full", func = addBan,
                disabled = function() return State.State().echoId == nil end,
            },
            list = State.List(2, banItems),
        }, "spell_shadow_sacrificialshield", function() return tostring(#banItems()) end),
    }))
end
