local _, ns = ...

local Tab = {}
ns.PrioritiesTabWishes = Tab

local floor, max = math.floor, math.max
local format, tostring, tonumber, type = string.format, tostring, tonumber, type

local State = ns.PrioritiesState
local L = ns.L

local items, itemsGen = {}, -1

local function cost()
    local value = ns.Hunt.Cost()
    if type(value) ~= "number" or value < 1 then return 1 end
    return value
end

local function nextFloor(row)
    local qualities = row.qualities or { row.floor }
    local following = qualities[1]
    for i = 1, #qualities do
        if qualities[i] == row.floor then following = qualities[i + 1] or qualities[1] end
    end
    return following
end

local function cycleFloor(key, quality)
    ns.Wishes.SetFloor(key, quality)
    State.Changed()
end

local function removeWish(spellId)
    ns.Wishes.Remove(spellId)
    State.Changed()
end

local function wishItems()
    if itemsGen == ns.gen.wishes then return items end
    itemsGen = ns.gen.wishes
    items = {}
    local rows = ns.Wishes.Armed()
    for i = 1, #rows do
        local row = rows[i]
        items[i] = {
            text = row.name,
            actions = {
                {
                    text = ns.Hunt.QualityName(row.floor),
                    tip = L.PRIO_ECHO_MINRARITY,
                    onClick = function() cycleFloor(row.key, nextFloor(row)) end,
                },
                {
                    text = L.PRIO_REMOVE,
                    onClick = function() removeWish(row.sample) end,
                },
            },
        }
    end
    return items
end

local function setBudget(_, text)
    local number = tonumber(text)
    if not number then return end
    ns.Hunt.SetBudget(max(1, floor(number)) * cost())
    State.Changed()
end

local function addDisabled()
    local echoId = State.State().echoId
    return echoId == nil or ns.Wishes.Has(echoId)
end

local function addWish()
    ns.Wishes.Toggle(State.State().echoId)
    State.Changed()
end

function Tab.Options(order)
    return State.Section(order, "PRIO_TAB_WISHES", {
        summary = {
            type = "description", order = 1,
            name = function() return format(L.PRIO_WISH_SUMMARY, #ns.Wishes.Armed(), 0, ns.Hunt.DrawsPlanned()) end,
        },
        budget = {
            type = "input", order = 2, name = State.Name("PRIO_WISH_BUDGET"), width = "full",
            get = function() return tostring(floor(ns.Hunt.Remaining() / cost())) end,
            set = setBudget,
        },
        add = { type = "execute", order = 3, name = State.Name("PRIO_WISH_ADD"), width = "full", disabled = addDisabled, func = addWish },
        hunt = { type = "execute", order = 4, name = State.Name("PRIO_WISH_HUNT"), width = "full", func = function() ns.HuntWindow.Open() end },
        list = State.List(5, wishItems),
    }, "inv_valentinescard01", function() return tostring(#ns.Wishes.Armed()) end)
end
