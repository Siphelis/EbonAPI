local _, ns = ...

local Tab = {}
ns.PrioritiesTabWeights = Tab

local EbonAPI = EbonAPI
local ceil, floor, max = math.ceil, math.floor, math.max
local concat, format = table.concat, string.format
local tostring, tonumber, type, ipairs, wipe = tostring, tonumber, type, ipairs, wipe

local WEIGHT_MAX = 116
local FACE, GAP = 43, 10
local RARITIES = { [0] = "RARITY_COMMON", "RARITY_UNCOMMON", "RARITY_RARE", "RARITY_EPIC" }

local State = ns.PrioritiesState
local L = ns.L

local scores = {}
local weight, card

local function defaultWeight(echo, build)
    return ns.Weights.Default(echo, build.class or ns.Class(), build.spec or ns.Spec())
end

local function weightOf(echo, build)
    return ns.Weights.Get(echo.name, build) or 0
end

function Tab.ScoresText(echo, build)
    local settings = build and build.settings
    if not settings then return "" end
    local value = weightOf(echo, build)
    local count = 0
    wipe(scores)
    for q = 0, 4 do
        if echo.qualities and echo.qualities[q] then
            count = count + 1
            scores[count] = floor((ns.Scoring.ScorePerQuality(echo, value, settings, q) or 0) + 0.5)
        end
    end
    if count == 0 then return "" end
    return format(L.PRIO_ECHO_SCORE, concat(scores, " / "))
end

local function current()
    local build = State.Build()
    local echo = build and ns.PrioritiesCard.Lookup(State.State().echoId) or nil
    return echo, build
end

local function noEcho()
    local echo, build = current()
    if echo then weight.max = max(WEIGHT_MAX, weightOf(echo, build), defaultWeight(echo, build) or 0) end
    return echo == nil
end

local function describe(echo, build)
    local families = {}
    for i, family in ipairs(echo.families or {}) do families[i] = tostring(ns.FamilyName(family)) end

    local lines = {
        ns.Widgets.EchoName(echo.spellId, echo.quality),
        format(L.PRIO_ECHO_ROLE, #families > 0 and concat(families, ", ") or L.PRIO_ECHO_ROLE_DAMAGE),
        Tab.ScoresText(echo, build),
    }
    if ns.Wishes.Has(echo.spellId) then
        local quality = ns.Hunt.QualityName(ns.PrioritiesCard.WantedFloor(echo))
        lines[#lines + 1] = L.PRIO_ECHO_WANTED .. " · " .. format(L.PRIO_PAIR, L.PRIO_ECHO_MINRARITY, quality)
    end
    local bans = build.settings.echoBanList
    if bans and ns.Settings.IsBanned(echo, bans) then lines[#lines + 1] = L.PRIO_ECHO_BANNED end
    return concat(lines, "\n")
end

local function show(width)
    if not card then
        card = CreateFrame("Frame")
        card.face = ns.api:Create("icon", card, { size = FACE, point = { "TOPLEFT", card, "TOPLEFT", 0, 0 } })
        card.text = ns.Widgets.Text(card, "normal", "text")
        card.text:SetPoint("TOPLEFT", card, "TOPLEFT", FACE + GAP, 0)
    end
    local echo, build = current()
    card.face.icon:SetTexture(select(3, GetSpellInfo(echo.spellId)))
    card.text:SetWidth(width - FACE - GAP)
    card.text:SetText(describe(echo, build))
    return card
end

local function setWeight(_, value)
    local echo, build = current()
    if not echo or type(value) ~= "number" then return end
    value = floor(value + 0.5)
    if value == weightOf(echo, build) then return end
    ns.Weights.Set(echo.name, value, build)
    ns.Builds.Save(build.id, { echoWeights = build.echoWeights })
    State.Changed()
end

local function read(group, key)
    local build = State.Build()
    local values = build and build.settings[group]
    return values and values[key]
end

local function write(group, key, value)
    local build = State.Build()
    if not build or value == nil or read(group, key) == value then return end
    local settings = build.settings
    settings[group] = settings[group] or {}
    settings[group][key] = value
    ns.Builds.Save(build.id, { settings = settings })
    State.Changed()
end

local function bonuses(order, title, icon, group, mode, list, sum)
    local args = {}
    for i, bonus in ipairs(list) do
        local key, name = bonus[1], bonus[2]
        args["bonus" .. i] = {
            type = "input", order = 2 * i, name = name, width = "full",
            get = function() return tostring(read(group, key) or 0) end,
            set = function(_, text) write(group, key, tonumber(text)) end,
        }
        args["mode" .. i] = {
            type = "toggle", order = 2 * i + 1, width = "full",
            name = function() return format(L.RB_OPT_MODE, name()) end,
            get = function() return read(mode, key) and true or false end,
            set = function(_, value) write(mode, key, value and true or false) end,
        }
    end
    return State.Box(order, title, args, icon, function()
        local values, set = {}, 0
        for i, bonus in ipairs(list) do
            values[i] = tostring(read(group, bonus[1]) or 0)
            if values[i] ~= "0" then set = set + 1 end
        end
        return sum(values, set)
    end)
end

function Tab.Options(order)
    local rarities, families = {}, {}
    for quality = 0, 3 do rarities[quality + 1] = { quality, State.Name(RARITIES[quality]) } end
    for i, family in ipairs(EbonAPI.ClientData.Families()) do
        families[i] = { tostring(family.key), function() return ns.FamilyName(family.key) end }
    end

    weight = {
        type = "range", order = 3, name = State.Name("PRIO_ECHO_WEIGHT"), width = "full", hidden = noEcho,
        min = 0, max = WEIGHT_MAX, step = 1, set = setWeight,
        get = function()
            local echo, build = current()
            return weightOf(echo, build)
        end,
    }

    return State.Section(order, "PRIO_TAB_WEIGHTS", State.Scored({
        echo = State.Box(1, "PRIO_ECHO_BOX", {
            none = {
                type = "description", order = 1, name = State.Name("PRIO_PANEL_NOECHO"),
                hidden = function() return not noEcho() end,
            },
            card = {
                type = "frame", order = 2, hidden = noEcho,
                height = function(width) return max(FACE, ceil(show(width).text:GetStringHeight())) end,
                build = function(_, width) return show(width) end,
            },
            weight = weight,
            default = {
                type = "execute", order = 4, name = State.Name("PRIO_ECHO_DEFAULT"), width = "full", hidden = noEcho,
                func = function() setWeight(nil, defaultWeight(current())) end,
            },
        }, "spell_arcane_mindmastery", function()
            local echo = current()
            return echo and (GetSpellInfo(echo.spellId) or echo.name) or ""
        end),
        rarity = bonuses(2, "PRIO_WEIGHTS_RARITY", "inv_misc_gem_variety_01", "qualityBonus", "qualityBonusMode", rarities,
            function(values) return concat(values, " / ") end),
        family = bonuses(3, "PRIO_WEIGHTS_FAMILY", "inv_misc_groupneedmore", "familyBonus", "familyBonusMode", families,
            function(values, set) return format("%d / %d", set, #values) end),
    }))
end
