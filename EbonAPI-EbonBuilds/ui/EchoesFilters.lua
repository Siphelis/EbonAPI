local _, ns = ...

local Filters = {}
ns.EchoesFilters = Filters

local L, K = ns.L, ns.K
local Widgets, EchoFilter, Discovery = ns.Widgets, ns.EchoFilter, ns.Discovery
local Seat = ns.FilterColumn.Seat
local concat = table.concat
local cos, sin, rad = math.cos, math.sin, math.rad
local next, wipe = next, wipe

local WIDTH = ns.FilterColumn.WIDTH
local SEARCH_TOP, TITLE_TOP, SKY = 1, 71, 136
local HEART, HEART_INSET, ALL, TICKS = 86, 9, 70, 48
local CLASS, CLASS_RADIUS = 28, 54
local FAMILY, FAMILIES, STATE, STATES = 24, 221, 30, 279
local COUNT_TOP, COUNT_BOTTOM, CLEAR = ns.FilterColumn.COUNT_TOP, 383, 24
local TOME, TOME_GAP, TOME_TOP = 30, 8, 364

local CORNERS = { "TOPRIGHT", "BOTTOMRIGHT", "BOTTOMLEFT", "TOPLEFT" }
local STATES_OF = {
    { key = "marks", item = "wished", icon = K.MEDIA .. "Star", text = "RB_TAB_HUNT" },
    { key = "marks", item = "banned", icon = K.MEDIA .. "Banned", text = "RB_AUTO_BANNED" },
    { key = "tome", item = "all", icon = K.MEDIA .. "Book", text = "ECH_RA_TOMES" },
    { key = "discovery", item = "found", icon = K.SIGNS .. "Eye", text = "ECH_RA_DISC_FOUND" },
    { key = "discovery", item = "notFound", icon = K.SIGNS .. "EyeShut", text = "ECH_RA_DISC_NOT" },
}
local TOMES = {
    { item = "all", icon = "Tomes", text = "ECH_RA_TOMES_ALL" },
    { item = "enabled", icon = "TomesOn", text = "ECH_RA_TOMES_ON" },
    { item = "disabled", icon = "TomesOff", text = "ECH_RA_TOMES_OFF" },
}

local column, frame, dirty
local title, sky, heart, number, words, clear
local quarters, zones, classes, pictures, families, tomes = {}, {}, {}, {}, {}, {}
local asked = {}
local choosing, publishDue = false, false

local function passes(spellId)
    if asked[spellId] then
        wipe(asked)
        Discovery.Refresh()
    end
    asked[spellId] = true
    dirty()
    return EchoFilter.Matches(spellId)
end

local function publish()
    EbonAPI.JournalPilot.SetFilter(passes)
end

local function className(token)
    return token and EbonAPI.ClientData.Class(token).name or L.ECH_RA_CLASS_ALL
end

local function lit(key, item)
    local set = EchoFilter.Get(key)
    return set == nil or set[item] == true
end

local function chosen(state)
    local value = EchoFilter.Get(state.key)
    if state.key == "marks" then return value ~= nil and value[state.item] == true end
    if state.key == "tome" then return value ~= nil end
    return value == state.item
end

local function countText(change)
    return Widgets.Count("ECH_RA_COUNT", EchoFilter.Count(asked, change))
end

local function clickText(key, item)
    local set = EchoFilter.Get(key)
    if not set then return L.ECH_RA_CLICK_ONLY end
    if not set[item] then return L.ECH_RA_CLICK_ADD end
    return next(set, (next(set))) and L.ECH_RA_CLICK_REMOVE or L.ECH_RA_CLICK_ALL
end

local function describe(add, text, change, click)
    add(text, "title")
    add(countText(change))
    if click then add(click, "muted", true) end
end

local function itemTip(add, key, item, text)
    describe(add, text, { [key] = { [item] = true } }, clickText(key, item))
end

local function newZone(q)
    local card = EbonAPI.ClientData.Quality(q - 1)
    local quarter = { color = { card.r, card.g, card.b } }
    local zone = CreateFrame("Button", nil, sky)
    local function hover(on)
        return function()
            quarter.hover = on
            EbonAPI.BuildMark.set(heart, not choosing, not choosing)
        end
    end
    zone:SetWidth(WIDTH / 2)
    zone:SetHeight(SKY / 2)
    zone:SetPoint(CORNERS[q], sky, "CENTER", 0, 0)
    zone:SetScript("OnEnter", hover(true))
    zone:SetScript("OnLeave", hover(false))
    zone:SetScript("OnClick", function()
        local set = EchoFilter.Get("qualities")
        quarter.replay = not (set and set[q - 1])
        EchoFilter.Toggle("qualities", q - 1, #CORNERS)
    end)
    Widgets.Tip(zone, function(add)
        itemTip(add, "qualities", q - 1, Widgets.Rarity(q - 1))
    end, "ANCHOR_LEFT")
    quarters[q], zones[q] = quarter, zone
end

local function setClass(token)
    choosing = false
    EchoFilter.Set("class", token)
end

local function classTip(add, token)
    describe(add, className(token), { class = token or false }, L.ECH_RA_CLICK_SHOW)
end

local function newClass(index, token)
    local class = EbonAPI.ClientData.Class(token)
    local angle = rad(90 - (index - 1) * 360 / #EbonAPI.ClientData.Classes())
    local button = Widgets.Picture(sky, {
        icon = class.texture, coords = class.coords, size = CLASS,
        lit = function() return EchoFilter.Get("class") == token end,
        onClick = function() setClass(token) end,
    }, function(add) classTip(add, token) end, "ANCHOR_LEFT")
    button:SetPoint("CENTER", heart, "CENTER", cos(angle) * CLASS_RADIUS, sin(angle) * CLASS_RADIUS)
    classes[index] = button
end

local function heartClass(field)
    return function()
        local token = not choosing and EchoFilter.Get("class")
        return token and EbonAPI.ClientData.Class(token)[field] or nil
    end
end

local function onHeart()
    if choosing then return setClass(nil) end
    choosing = true
    dirty()
end

local function heartTip(add)
    if choosing then return classTip(add, nil) end
    add(className(EchoFilter.Get("class")), "title")
    add(L.ECH_RA_CLICK_CLASS, "muted", true)
end

local function buildSky()
    title = Widgets.Text(frame, "normal", "heading", "CENTER")
    title:SetPoint("TOP", frame, "TOP", 0, -TITLE_TOP)
    sky = CreateFrame("Frame", nil, frame)
    sky:SetWidth(WIDTH)
    sky:SetHeight(SKY)
    Seat(sky, frame, 2, 5)
    for q = 1, #CORNERS do newZone(q) end
    heart = Widgets.Picture(sky, {
        icon = heartClass("texture"), coords = heartClass("coords"), size = HEART, onClick = onHeart,
    }, heartTip, "ANCHOR_LEFT")
    heart:SetPoint("CENTER", sky, "CENTER", 0, 0)
    heart:SetHitRectInsets(HEART_INSET, HEART_INSET, HEART_INSET, HEART_INSET)
    heart.ground = heart:CreateTexture(nil, "BACKGROUND")
    heart.ground:SetTexture(EbonAPI.Bricks.media("circle"))
    heart.ground:SetVertexColor(0.07, 0.04, 0.035)
    heart.ground:SetPoint("CENTER", heart, "CENTER", 0, 0)
    heart.ring = heart:CreateTexture(nil, "BORDER")
    EbonAPI.Bricks.gameRing(heart.ring, heart, ALL)
    heart.all = Widgets.Text(heart, "normal", "heading", "CENTER")
    heart.all:SetPoint("CENTER", heart, "CENTER", 0, 0)
    heart.all:SetText(L.ECH_RA_CLASS_EVERY)
    EbonAPI.BuildMark.attach(heart, heart, HEART, TICKS, quarters)
    local cards = EbonAPI.ClientData.Classes()
    for index = 1, #cards do newClass(index, cards[index].token) end
end

local function newPicture(index, total, y, size, icon, isLit, onClick, tip)
    local button = Widgets.Picture(frame, { icon = icon, size = size, lit = isLit, onClick = onClick }, tip, "ANCHOR_LEFT")
    Widgets.Put(button, frame, (index - 1) * (WIDTH - size) / (total - 1), y)
    pictures[#pictures + 1] = button
end

local function newFamily(index, card, total)
    local key = card.key
    families[index] = key
    newPicture(index, total, FAMILIES, FAMILY,
        card.icon or K.MEDIA .. "NoFamily",
        function() return lit("families", key) end,
        function() EchoFilter.Toggle("families", key, total) end,
        function(add) itemTip(add, "families", key, ns.FamilyName(key)) end)
end

local function newState(index, state)
    newPicture(index, #STATES_OF, STATES, STATE, state.icon,
        function() return chosen(state) end,
        function()
            if state.key == "marks" then return EchoFilter.Toggle("marks", state.item) end
            EchoFilter.Set(state.key, not chosen(state) and state.item or nil)
        end,
        function(add)
            if state.key == "marks" then return itemTip(add, "marks", state.item, L[state.text]) end
            describe(add, L[state.text], { [state.key] = state.item }, chosen(state) and L.ECH_RA_CLICK_ALL or L.ECH_RA_CLICK_ONLY)
            if Discovery.State() == "unknown" then add(L.ECH_RA_DISC_UNKNOWN, "warning") end
        end)
end

local function newTome(index, tome)
    local button = Widgets.Picture(frame, {
        icon = K.MEDIA .. tome.icon, size = TOME, onClick = function() EchoFilter.Set("tome", tome.item) end,
    }, function(add)
        describe(add, L[tome.text], { tome = tome.item }, EchoFilter.Get("tome") ~= tome.item and L.ECH_RA_CLICK_ONLY)
    end, "ANCHOR_LEFT")
    Widgets.Put(button, frame, WIDTH / 2 + (index - 2) * (TOME + TOME_GAP) - TOME / 2, TOME_TOP)
    ns.Marks[tome.icon](button, TOME)
    tomes[index] = button
end

local function buildLower()
    local cards = EbonAPI.ClientData.Families()
    for index = 1, #cards do newFamily(index, cards[index], #cards) end
    for index = 1, #STATES_OF do newState(index, STATES_OF[index]) end
    number = Widgets.Text(frame, "large", "heading", "CENTER")
    number:SetPoint("TOP", frame, "TOP", 0, -COUNT_TOP)
    for index = 1, #TOMES do newTome(index, TOMES[index]) end
    words = Widgets.Text(frame, "small", "muted", "CENTER")
    words:SetWidth(WIDTH - 2 * CLEAR)
    words:SetJustifyV("TOP")
    words:SetPoint("TOP", number, "BOTTOM", 0, -3)
    words:SetPoint("BOTTOM", frame, "TOP", 0, -COUNT_BOTTOM)
    clear = Widgets.Picture(frame, { icon = K.MEDIA .. "Cross", size = CLEAR, onClick = column.Reset },
        Widgets.Hint("ECH_RA_CLEAR", "ECH_RA_CLEAR_TIP"), "ANCHOR_LEFT")
    Widgets.Put(clear, frame, WIDTH - CLEAR, COUNT_TOP - 1)
end

local function activeWords()
    local list = { className(EchoFilter.Get("class")) }
    local qualities, own = EchoFilter.Get("qualities"), EchoFilter.Get("families")
    for q = 1, #CORNERS do
        if qualities and qualities[q - 1] then list[#list + 1] = L[Widgets.RARITIES[q]] end
    end
    for index = 1, #families do
        if own and own[families[index]] then list[#list + 1] = ns.FamilyName(families[index]) end
    end
    for index = 1, #STATES_OF do
        local state = STATES_OF[index]
        if chosen(state) then
            list[#list + 1] = L[state.text]
        end
    end
    return list
end

local function show(element, shown)
    if shown then element:Show() else element:Hide() end
end

local function refresh()
    column.Refresh()
    local class, tome, list = EchoFilter.Get("class"), EchoFilter.Get("tome"), activeWords()
    title:SetText(choosing and L.ECH_RA_CLASS_CHOOSE or className(class))
    heart:Refresh()
    heart.ground:SetWidth(choosing and ALL or HEART)
    heart.ground:SetHeight(choosing and ALL or HEART)
    show(heart.ring, choosing)
    show(heart.all, choosing or not class)
    for q = 1, #zones do
        quarters[q].lit = lit("qualities", q - 1)
        show(zones[q], not choosing)
    end
    EbonAPI.BuildMark.set(heart, not choosing, not choosing)
    for index = 1, #classes do
        classes[index]:Refresh()
        show(classes[index], choosing)
    end
    for index = 1, #pictures do pictures[index]:Refresh() end
    for index = 1, #tomes do
        show(tomes[index], tome ~= nil)
        tomes[index]:Set(tome == TOMES[index].item)
    end
    show(words, tome == nil)
    number:SetText(countText())
    words:SetText(concat(list, ", "))
    show(clear, #list > 1 or class ~= ns.Class() or EchoFilter.Get("text") ~= nil)
end

local function paint()
    if publishDue then
        publishDue = false
        publish()
    end
    refresh()
end

local function onFilter()
    publishDue = true
    dirty()
end

function Filters.SetShown(shown)
    show(frame, shown)
end

function Filters.Refresh()
    dirty()
end

function Filters.Create(parent)
    if frame then return end
    column = ns.FilterColumn.Create(parent, { top = SEARCH_TOP, {
        kind = "search",
        hint = L.ECH_RA_SEARCH,
        read = function() return EchoFilter.Get("text") end,
        write = function(value) EchoFilter.Set("text", value ~= "" and value:lower() or nil) end,
    } })
    frame = column.Frame
    column.resetClick = function()
        choosing = false
        EchoFilter.Reset()
    end
    buildSky()
    buildLower()
    dirty = ns.Painter("EchoesFilters", function() return frame:IsVisible() end, paint)
    EchoFilter.Reset()
    refresh()
    frame:SetScript("OnShow", publish)
    ns.Watch("filter", onFilter)
    onFilter()
end
