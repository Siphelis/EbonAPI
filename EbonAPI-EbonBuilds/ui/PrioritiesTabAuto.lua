local _, ns = ...

local Tab = {}
ns.PrioritiesTabAuto = Tab

local GetSpellInfo = GetSpellInfo
local floor = math.floor
local format, sort = string.format, table.sort
local pairs, type, tostring = pairs, type, tostring

local WEIGHT_THRESHOLDS = {
    { key = "autoBanishPct", label = "prio.auto.banBelow", min = 0, max = 100, step = 1 },
    { key = "autoRerollPct", label = "prio.auto.rerollBelow", min = 0, max = 300, step = 1 },
    { key = "rerollGuardPct", label = "prio.auto.rerollGuard", min = 0, max = 100, step = 1 },
    { key = "autoFreezePct", label = "prio.auto.freezeAbove", min = 0, max = 100, step = 1 },
}
local MATRIX_THRESHOLDS = {
    { key = "matrixBanishBelow", label = "prio.auto.banBelow", absolute = true, stars = 2, min = -5, max = 8, step = 0.1 },
    { key = "matrixRerollBelow", label = "prio.auto.rerollBelow", absolute = true, stars = 3, min = -5, max = 8, step = 0.1 },
    { key = "matrixRerollGuard", label = "prio.auto.rerollGuard", absolute = true, stars = 3, min = -5, max = 8, step = 0.1 },
    { key = "matrixFreezeAbove", label = "prio.auto.freezeAbove", absolute = true, stars = 4, min = -5, max = 8, step = 0.1 },
    { key = "matrixWeightFactor", label = "prio.auto.weightFactor", absolute = true, min = 0, max = 3, step = 0.1 },
}
local FAMILIES = { "Tank", "Healer", "Melee", "Ranged", "Caster", "Survivability" }
local SOURCES = {
    { value = "matrix", label = "prio.auto.source.matrix" },
    { value = "weights", label = "prio.auto.source.weights" },
}

local State = ns.PrioritiesState
local tx = State.Text

local EMPTY = {}
local sources
local root, thresholds, shownKind, innerWidth
local items, itemsBuild, itemsGen = EMPTY, nil, -1

local function settings()
    local build = State.Build()
    return build and ns.Settings.Settings(build) or EMPTY
end

local function noBuild() return State.Build() == nil end
local function hasBuild() return State.Build() ~= nil end

local function source()
    return settings().scoreSource == "weights" and "weights" or "matrix"
end

local function bestMode()
    return (settings().echoBanAllMode or "highestScore") == "highestScore"
end

local function target()
    return State.Build() or ns.Builds.GetActive()
end

function Tab.SouvenirsAvailable()
    return target() ~= nil
end

function Tab.SouvenirsOn()
    local build = target()
    if not build then return false end
    return (ns.Settings.Settings(build) or EMPTY).manageSouvenirs ~= false
end

function Tab.SetSouvenirsOn(value)
    local build = target()
    if not build then return end
    build.settings.manageSouvenirs = value and true or false
    ns.Builds.Save(build.id, { settings = build.settings })
    State.Changed()
end

local function banLess(a, b)
    if a.text ~= b.text then return a.text < b.text end
    return a.spellId < b.spellId
end

local function removeBan(action)
    local build = State.Build()
    if build then ns.Settings.RemoveBan(action.spellId, build) end
    State.Changed()
end

local function banItems()
    local build = State.Build()
    if build == itemsBuild and itemsGen == ns.gen.builds then return items end
    itemsBuild, itemsGen = build, ns.gen.builds
    items = {}
    local list = settings().echoBanList or EMPTY
    for spellId, name in pairs(list) do
        items[#items + 1] = {
            spellId = spellId,
            text = type(name) == "string" and name or (GetSpellInfo(spellId) or tostring(spellId)),
        }
    end
    sort(items, banLess)
    for i = 1, #items do
        local item = items[i]
        item.value = item.spellId
        item.actions = { { text = tx("prio.remove"), spellId = item.spellId, onClick = removeBan } }
    end
    return items
end

local function sourceValues()
    if not sources then
        sources = {}
        for i = 1, #SOURCES do
            sources[i] = { value = SOURCES[i].value, text = tx(SOURCES[i].label) }
        end
    end
    return sources
end

local function thresholdGet(element)
    local entry = element.spec.entry
    local build = State.Build()
    if not build or not ns.Settings.Settings(build) then return entry.min end
    return ns.Settings.ThresholdValue(entry, build) or ns.Rating.Floor(build.class or ns.Class(), entry.stars) or entry.min
end

local function thresholdSet(element, value)
    local build = State.Build()
    if not build then return end
    ns.Settings.SetThreshold(element.spec.entry, value, build)
    root:Refresh()
end

local function advisedText() return tx("prio.auto.advised") end

local function advisedOff()
    local build = State.Build()
    return not build or not ns.Settings.ThresholdsSet(MATRIX_THRESHOLDS, build)
end

local function useAdvised()
    local build = State.Build()
    if not build then return end
    ns.Settings.ClearThresholds(MATRIX_THRESHOLDS, build)
    root:Refresh()
end

local function refresh()
    local kind = source()
    if shownKind ~= kind then
        shownKind = kind
        thresholds:Clear()
        local list = kind == "weights" and WEIGHT_THRESHOLDS or MATRIX_THRESHOLDS
        for i = 1, #list do
            local entry = list[i]
            thresholds:Add("range", {
                text = tx(entry.label),
                width = innerWidth,
                min = entry.min,
                max = entry.max,
                step = entry.step,
                entry = entry,
                get = thresholdGet,
                onChange = thresholdSet,
            })
        end
        if kind == "matrix" then
            thresholds:Add("button", { text = advisedText, width = innerWidth, disabled = advisedOff, onClick = useAdvised })
        end
    end
    root:Refresh()
end

local function textNoBuild() return tx("prio.panel.nobuild") end
local function textSource() return tx("prio.auto.source") end
local function textMode() return format(tx("prio.pair"), tx("prio.auto.mode"), tx("prio.auto.mode.best")) end
local function textFamilies() return tx("prio.auto.families") end
local function textThresholds() return tx("prio.auto.thresholds") end
local function textBanned() return tx("prio.auto.banned") end
local function textBan() return tx("prio.auto.ban") end
local function textFamily(element) return ns.FamilyName(element.spec.family) end

local function setSource(_, key)
    local build = State.Build()
    if build and key ~= source() then ns.Settings.ToggleScoreSource(build) end
    refresh()
end

local function setMode(_, value)
    local build = State.Build()
    if build and bestMode() ~= (value and true or false) then ns.Settings.ToggleBanAllMode(build) end
    refresh()
end

local function familyGet(element)
    local list = settings().banishFamilyWhitelist
    return list and list[element.spec.family] and true or false
end

local function familySet(element, value)
    local build = State.Build()
    if build then ns.Settings.SetFamilyProtected(element.spec.family, value and true or false, build) end
end

local function banDisabled()
    return State.State().echoId == nil or State.Build() == nil
end

local function addBan()
    local echoId = State.State().echoId
    local build = State.Build()
    if echoId == nil or not build then return end
    ns.Settings.AddBan(echoId, GetSpellInfo(echoId) or tostring(echoId), build)
    State.Changed()
end

function Tab.Build(parent, width, height)
    root = parent:Add("bar", { layout = "VERTICAL", width = width })
    shownKind = nil
    items, itemsBuild, itemsGen = EMPTY, nil, -1

    root:Add("text", { text = textNoBuild, width = width, hidden = hasBuild })

    local body = root:Add("bar", { layout = "VERTICAL", width = width, hidden = noBuild })
    local scroll = ns.Widgets.Scroll(body, { layout = "VERTICAL", width = width, height = height })
    ns.Widgets.ScrollSize(scroll, width, height)
    innerWidth = scroll.kitScroll.child:GetWidth()
    if not innerWidth or innerWidth <= 0 then innerWidth = width end
    local content = scroll._content

    content:Add("select", {
        text = textSource,
        width = innerWidth,
        values = sourceValues,
        get = source,
        onChange = setSource,
    })
    content:Add("toggle", { text = textMode, width = innerWidth, get = bestMode, onChange = setMode })

    content:Add("heading", { text = textFamilies, width = innerWidth })
    for i = 1, #FAMILIES do
        content:Add("toggle", {
            text = textFamily,
            family = FAMILIES[i],
            width = innerWidth,
            get = familyGet,
            onChange = familySet,
        })
    end

    content:Add("heading", { text = textThresholds, width = innerWidth })
    thresholds = content:Add("bar", { layout = "VERTICAL", width = innerWidth })

    content:Add("heading", { text = textBanned, width = innerWidth })
    content:Add("button", { text = textBan, width = innerWidth, disabled = banDisabled, onClick = addBan })
    content:Add("list", {
        frame = "FLAT",
        width = innerWidth,
        height = floor(height / 3),
        items = banItems,
    })

    refresh()
    return root, refresh
end
