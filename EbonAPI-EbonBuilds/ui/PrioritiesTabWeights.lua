local _, ns = ...

local Tab = {}
ns.PrioritiesTabWeights = Tab

local EbonAPI = EbonAPI
local GetSpellInfo, select = GetSpellInfo, select
local floor, max, min = math.floor, math.max, math.min
local concat, format = table.concat, string.format
local tostring, tonumber, type, ipairs, wipe = tostring, tonumber, type, ipairs, wipe

local WEIGHT_MAX = 116
local RARITY_KEYS = { [0] = "rarity.common", [1] = "rarity.uncommon", [2] = "rarity.rare", [3] = "rarity.epic" }
local FAMILY_FALLBACK = { "tank", "healer", "melee", "ranged", "caster", "survival" }

local State = ns.PrioritiesState
local tx = State.Text

local entry
local root, host, range, echoBox, bonusBox, page
local scores, names = {}, {}

local function rarityName(quality)
    local key = RARITY_KEYS[quality]
    if key then return tx(key) end
    local data = EbonAPI.ClientData
    local info = data and data.Quality and data.Quality(quality)
    return (info and info.name) or tostring(quality)
end

local function defaultWeight(echo, build)
    return ns.Weights.Default(echo, build.class or ns.Class(), build.spec or ns.Spec())
end

local function weightOf(echo, build)
    return ns.Weights.Get(echo.name, build) or 0
end

function Tab.ScoresText(echo, build)
    local settings = build and build.settings
    if not settings then return "" end
    local weight = weightOf(echo, build)
    local count = 0
    wipe(scores)
    for q = 0, 4 do
        if echo.qualities and echo.qualities[q] then
            count = count + 1
            scores[count] = floor((ns.Scoring.ScorePerQuality(echo, weight, settings, q) or 0) + 0.5)
        end
    end
    if count == 0 then return "" end
    return format(tx("prio.echo.score"), concat(scores, " / "))
end

local function noBuild() return State.Build() == nil end
local function showNoBuild() return State.Build() ~= nil end
local function showNoEcho() return State.Build() == nil or entry ~= nil end
local function noEcho() return entry == nil end
local function notWanted() return not (entry and ns.Wishes.Has(entry.spellId) == true) end

local function notBanned()
    local build = State.Build()
    local list = build and build.settings and build.settings.echoBanList
    if not entry or not list then return true end
    return not ns.Settings.IsBanned(entry, list)
end

local function textNoBuild() return tx("prio.panel.nobuild") end
local function textNoBuildGrid() return tx("prio.panel.nobuild.grid") end
local function textNoEcho() return tx("prio.panel.noecho") end

local function textHeader()
    local build = State.Build()
    if not build then return "" end
    local classToken, specToken = build.class, build.spec or ns.Spec()
    local data = EbonAPI.ClientData
    local card = classToken and data and data.Class and data.Class(classToken)
    local specCard = classToken and data and data.Spec and data.Spec(classToken, specToken)
    return format(
        tx("prio.build.header"),
        (card and card.name) or tostring(classToken or ""),
        (specCard and specCard.name) or tostring(specToken or ""),
        ""
    )
end

local function iconOf()
    return entry and select(3, GetSpellInfo(entry.spellId)) or nil
end

local function textName()
    return entry and entry.name or ""
end

local function textRole()
    if not entry then return "" end
    local families = entry.families
    local role
    if type(families) ~= "table" or #families == 0 then
        role = tx("prio.echo.role.damage")
    else
        wipe(names)
        for i = 1, #families do names[i] = tostring(ns.FamilyName(families[i])) end
        role = concat(names, ", ")
    end
    return format(tx("prio.echo.role"), role)
end

local function textScores()
    return entry and Tab.ScoresText(entry, State.Build()) or ""
end

local function textWeight() return tx("prio.echo.weight") end
local function textDefault() return tx("prio.echo.default") end
local function textWanted() return tx("prio.echo.wanted") end
local function textBanned() return tx("prio.echo.banned") end
local function textRarityHeading() return tx("prio.weights.rarity") end
local function textFamilyHeading() return tx("prio.weights.family") end

local function textFloor()
    if not entry then return "" end
    return format(tx("prio.pair"), tx("prio.echo.minrarity"), rarityName(ns.PrioritiesCard.WantedFloor(entry)))
end

local function getWeight()
    local build = State.Build()
    return entry and build and weightOf(entry, build) or 0
end

local function saveWeight(build, value)
    ns.Weights.Set(entry.name, value, build)
    ns.Builds.Save(build.id, { echoWeights = build.echoWeights })
    State.Changed()
end

local function setWeight(_, value)
    local build = State.Build()
    if not entry or not build or type(value) ~= "number" then return end
    value = floor(value + 0.5)
    if value == weightOf(entry, build) then return end
    saveWeight(build, value)
end

local function resetWeight()
    local build = State.Build()
    if not entry or not build then return end
    local default = defaultWeight(entry, build)
    if default == nil or weightOf(entry, build) == default then return end
    saveWeight(build, default)
end

local function bonusGet(element)
    local build = State.Build()
    local group = build and build.settings[element.spec.group]
    local value = group and group[element.spec.bonusKey]
    return tostring(value == nil and 0 or value)
end

local function bonusSet(element, text)
    local number = tonumber(text)
    local build = State.Build()
    if not number or not build then return end
    local settings = build.settings
    local group = settings[element.spec.group]
    if not group then
        group = {}
        settings[element.spec.group] = group
    end
    if group[element.spec.bonusKey] == number then return end
    group[element.spec.bonusKey] = number
    ns.Builds.Save(build.id, { settings = settings })
    State.Changed()
end

local function modeGet(element)
    local build = State.Build()
    local group = build and build.settings[element.spec.group]
    return group and group[element.spec.bonusKey] and true or false
end

local function modeSet(element, value)
    local build = State.Build()
    if not build then return end
    local settings = build.settings
    local group = settings[element.spec.group]
    if not group then
        group = {}
        settings[element.spec.group] = group
    end
    value = value and true or false
    if (group[element.spec.bonusKey] and true or false) == value then return end
    group[element.spec.bonusKey] = value
    ns.Builds.Save(build.id, { settings = settings })
    State.Changed()
end

local function bonusRow(width, label, group, modeGroup, key)
    bonusBox:Add("input", {
        width = width,
        text = label,
        group = group,
        bonusKey = key,
        get = bonusGet,
        onChange = bonusSet,
    })
    bonusBox:Add("toggle", {
        width = width,
        text = function() return format(tx("rb.opt.mode"), label()) end,
        group = modeGroup,
        bonusKey = key,
        get = modeGet,
        onChange = modeSet,
    })
end

local function familyKeys()
    local data = EbonAPI.ClientData
    local list = data and data.Families and data.Families()
    local out = {}
    if type(list) == "table" then
        for _, family in ipairs(list) do
            if family.key then out[#out + 1] = tostring(family.key) end
        end
    end
    if #out == 0 then
        for i, key in ipairs(FAMILY_FALLBACK) do out[i] = key end
    end
    return out
end

local function buildEchoBox(width, gap)
    echoBox = host:Add("bar", { layout = "VERTICAL", width = width, spacing = gap, hidden = noEcho })

    local head = echoBox:Add("bar", { layout = "HORIZONTAL", width = width, spacing = gap })
    local icon = head:Add("icon", { icon = iconOf })
    local titleWidth = max(1, width - icon:GetWidth() - gap)
    local titles = head:Add("bar", { layout = "VERTICAL", width = titleWidth })
    titles:Add("text", { width = titleWidth, text = textName })
    titles:Add("text", { width = titleWidth, text = textRole })

    echoBox:Add("text", { width = width, text = textScores })
    range = echoBox:Add("range", {
        width = width,
        min = 0,
        max = WEIGHT_MAX,
        step = 1,
        text = textWeight,
        get = getWeight,
        onChange = setWeight,
    })
    echoBox:Add("button", { width = width, text = textDefault, onClick = resetWeight })
    echoBox:Add("text", { width = width, hidden = notWanted, text = textWanted })
    echoBox:Add("text", { width = width, hidden = notWanted, text = textFloor })
    echoBox:Add("text", { width = width, hidden = notBanned, text = textBanned })
end

local function buildBonusBox(width, gap)
    bonusBox = host:Add("bar", { layout = "VERTICAL", width = width, spacing = gap, hidden = noBuild })
    bonusBox:Add("heading", { width = width, text = textRarityHeading })
    for q = 0, 3 do
        bonusRow(width, function() return rarityName(q) end, "qualityBonus", "qualityBonusMode", q)
    end
    bonusBox:Add("heading", { width = width, text = textFamilyHeading })
    local keys = familyKeys()
    for i = 1, #keys do
        local key = keys[i]
        bonusRow(width, function() return ns.FamilyName(key) end, "familyBonus", "familyBonusMode", key)
    end
end

local function refresh()
    local build = State.Build()
    entry = build and ns.PrioritiesCard.Lookup(State.State().echoId) or nil
    if entry then
        range.spec.max = max(WEIGHT_MAX, weightOf(entry, build), defaultWeight(entry, build) or 0)
    end
    local Kit = EbonAPI.Kit
    root:Refresh()
    Kit.relayout(echoBox, true)
    Kit.relayout(bonusBox, true)
    Kit.relayout(host, true)
    Kit.relayout(page, true)
end

function Tab.Build(parent, width, height)
    page = parent
    root = ns.Widgets.Scroll(parent, { width = width, height = height, layout = "VERTICAL" })
    ns.Widgets.ScrollSize(root, width, height)
    host = root._content
    local view = root.kitScroll and root.kitScroll.child and root.kitScroll.child:GetWidth() or 0
    local inner = view > 0 and min(view, width) or width
    local gap = tonumber(EbonAPI.Skins.value("kit.spacing")) or 0

    host:Add("text", { width = inner, hidden = showNoBuild, text = textNoBuild })
    host:Add("text", { width = inner, hidden = showNoBuild, text = textNoBuildGrid })
    host:Add("text", { width = inner, hidden = showNoEcho, text = textNoEcho })
    host:Add("text", { width = inner, hidden = noBuild, text = textHeader })
    buildEchoBox(inner, gap)
    buildBonusBox(inner, gap)

    refresh()
    return root, refresh
end
