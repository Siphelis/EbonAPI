local _, ns = ...

local Tab = {}
ns.PrioritiesTabWishes = Tab

local EbonAPI = EbonAPI
local floor, max = math.floor, math.max
local format, tostring, tonumber, type = string.format, tostring, tonumber, type

local State = ns.PrioritiesState
local tx = State.Text

local ui
local items, itemsGen = {}, -1
local watching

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

local function summary()
    return format(tx("prio.wish.summary"), #ns.Wishes.Armed(), 0, ns.Hunt.DrawsPlanned())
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
                    tip = tx("prio.echo.minrarity"),
                    onClick = function() cycleFloor(row.key, nextFloor(row)) end,
                },
                {
                    text = tx("prio.remove"),
                    onClick = function() removeWish(row.sample) end,
                },
            },
        }
    end
    return items
end

local function summaryText()
    return summary()
end

local function budgetText()
    return tx("prio.wish.budget")
end

local function getBudget()
    return tostring(floor(ns.Hunt.Remaining() / cost()))
end

local function setBudget(_, text)
    local number = tonumber(text)
    if not number then return end
    ns.Hunt.SetBudget(max(1, floor(number)) * cost())
    State.Changed()
end

local function addText()
    return tx("prio.wish.add")
end

local function huntText()
    return tx("prio.wish.hunt")
end

local function addDisabled()
    local echoId = State.State().echoId
    return echoId == nil or ns.Wishes.Has(echoId)
end

local function addWish()
    local echoId = State.State().echoId
    if not echoId or ns.Wishes.Has(echoId) then return end
    ns.Wishes.Toggle(echoId)
    State.Changed()
end

local function openHunt()
    ns.HuntWindow.Open()
end

local function refresh()
    ui:Refresh()
end

local function shown()
    return ui ~= nil and ui:IsShown()
end

local dirty = ns.Painter("PrioritiesTabWishes", shown, refresh)

function Tab.Build(page, width, height)
    local pad = EbonAPI.Skins.value("kit.padding") or 0
    local inner = max(1, width - pad * 2)
    local root = page:Add("bar", { layout = "VERTICAL", width = inner })
    ui = root

    root:Add("text", { text = summaryText, width = inner })
    root:Add("input", { text = budgetText, width = inner, get = getBudget, onChange = setBudget })

    local actions = root:Add("bar", { layout = "VERTICAL", width = inner })
    actions:Add("button", { text = addText, width = inner, disabled = addDisabled, onClick = addWish })
    actions:Add("button", { text = huntText, width = inner, onClick = openHunt })

    local scroll = ns.Widgets.Scroll(root, { width = inner, height = 1, layout = "VERTICAL" })
    local list = scroll._content:Add("list", { items = wishItems, width = inner, height = 1, frame = "FLAT" })

    local room = max(1, height - (root:GetHeight() - 1))
    ns.Widgets.ScrollSize(scroll, inner, room)
    list:SetHeight(room)
    EbonAPI.Kit.relayout(root, true)

    if not watching then
        watching = true
        ns.Watch("hunt", dirty)
    end
    return root, refresh
end
