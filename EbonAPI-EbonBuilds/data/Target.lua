local _, ns = ...

local EbonAPI = EbonAPI
local State, Actions = EbonAPI.State, EbonAPI.Actions
local api = ns.api
local pairs, wipe, setmetatable = pairs, wipe, setmetatable
local concat, remove, sort, min = table.concat, table.remove, table.sort, math.min

local MAX_ECHOES = 79
local STEP = "Target.step"
local PAUSE, ANSWER, TRIES = 0.5, 2, 3

local Target = {}
ns.Target = Target

api:DB({ character = { targetFirst = {}, wishes = {} } })

local lists, bySlot, byContent, active = {}, {}, {}, nil
local index, groups = {}, {}
local stale, revision, indexAt, indexSource = true, 0, -1, nil
local contents = setmetatable({}, { __mode = "k" })
local request
local queue = {}

local function keyOf(spellId)
    return EbonAPI.EchoCatalog.GroupKey(spellId) or spellId
end

local function serverBuilds()
    local builds = State.GetBuilds()
    return builds and builds.enabled and builds or nil
end

local function wishlistEchoes(echoes)
    local out = {}
    for i = 1, min(#echoes, MAX_ECHOES) do
        local e = echoes[i]
        out[i] = { spellId = e.spellId, stacks = e.stacks or 1, avoid = e.avoid == true or nil }
    end
    return out
end

local function contentOf(echoes)
    local parts = {}
    for i = 1, min(#echoes, MAX_ECHOES) do
        local e = echoes[i]
        parts[i] = e.spellId .. "." .. (e.stacks or 1) .. (e.avoid == true and "-" or "")
    end
    sort(parts)
    return concat(parts, ",")
end

local function entryContent(entry)
    local content = contents[entry]
    if not content then
        content = contentOf(entry.echoes or {})
        contents[entry] = content
    end
    return content
end

local function read()
    if not stale then return end
    stale, revision = false, revision + 1
    local builds = serverBuilds()
    lists, active = builds and State.GetWishlists() or {}, nil
    wipe(bySlot)
    wipe(byContent)
    if not builds then return end
    for i = 1, #lists do
        local list = lists[i]
        list.content = contentOf(list.echoes)
        if (list.name or "") == "" then list.name = ns.L.PLAYERS_WISH_UNNAMED:format(list.slot) end
        bySlot[list.slot] = list
        byContent[list.content] = list.slot
    end
    local known = ns.db.char.wishes
    for slot, wish in pairs(known) do
        local list = bySlot[slot]
        if not list then
            if wish.served then known[slot] = nil end
        elseif wish.served and wish.served ~= list.content then
            known[slot] = nil
        else
            wish.served = list.content
            byContent[wish.content] = slot
        end
    end
    active = bySlot[builds.design]
    if active then
        local wish = known[active.slot]
        byContent[active.content] = active.slot
        if wish then byContent[wish.content] = active.slot end
    end
end

local function readIndex()
    local source = EbonAPI.EchoCatalog.Database()
    read()
    if indexAt ~= revision or indexSource ~= source then
        indexAt, indexSource = revision, source
        wipe(index)
        wipe(groups)
        local echoes = active and active.echoes or {}
        for i = 1, #echoes do
            local e = echoes[i]
            if index[e.spellId] == nil then
                index[e.spellId] = e
                if not e.avoid then
                    local key = keyOf(e.spellId)
                    groups[key] = groups[key] or {}
                    groups[key][#groups[key] + 1] = e
                end
            end
        end
    end
    return index, groups
end

local step

local function advance()
    request = remove(queue, 1)
    if request then step() end
end

local function finish(unanswered)
    api:CancelAfter(STEP)
    advance()
    ns.Changed("target")
    if unanswered then api:Notify(ns.L.PLAYERS_WISH_SILENT, { error = true }) end
end

local function reached()
    local builds = serverBuilds()
    if not builds then return false end
    if request.gone then return builds.slots[request.gone] == nil end
    return request.slot ~= nil and builds.design == request.slot
end

local function late()
    if reached() then return finish() end
    if request.tries < request.most then return step() end
    if request.asked then return finish(true) end
    request.asked = true
    Actions.RequestPerkLoadouts()
    api:After(STEP, ANSWER, late)
end

step = function()
    if Actions.busy() then
        api:After(STEP, PAUSE, step)
        return
    end
    request.tries = request.tries + 1
    request.send()
    if request and (request.slot or request.gone) then api:After(STEP, ANSWER, late) end
end

local function pending(content)
    if request and request.content == content then return true end
    for i = 1, #queue do
        if queue[i].content == content then return true end
    end
    return false
end

local function start(fields)
    if pending(fields.content) then return end
    fields.tries = 0
    queue[#queue + 1] = fields
    if not request then advance() end
    ns.Changed("target")
end

local function activation(fields, slot)
    fields.slot, fields.tries, fields.most = slot, 0, TRIES
    fields.send = function() Actions.ActivatePerkLoadout(slot) end
    return fields
end

local function locksOf(echoes)
    local locks = {}
    for i = 1, #echoes do
        if echoes[i].locked then locks[#locks + 1] = echoes[i].spellId end
    end
    return locks
end

local function upload(entry)
    local current = request
    local name = ns.Favorites.CleanName(entry.name)
    if name == "" then name = ns.ClassName(entry.class) end
    local sent = Actions.CreateWishlist(name, wishlistEchoes(entry.echoes), {
        slot = 0,
        onResult = function(result)
            if request ~= current then return end
            if not result.ok or not result.slot then return finish(result.status ~= "FAIL") end
            ns.db.char.wishes[result.slot] = { content = entryContent(entry), locks = locksOf(entry.echoes) }
            activation(current, result.slot)
            api:After(STEP, ns.K.FRAME, step)
        end,
    }).sent
    if not sent and request == current then finish(true) end
end

function Target.List()
    read()
    return lists
end

function Target.Get()
    read()
    return active and active.slot
end

function Target.Name(slot)
    read()
    return bySlot[slot] and bySlot[slot].name
end

function Target.SlotOf(entry)
    read()
    if entry.kind == "wish" then return bySlot[entry.id] and entry.id end
    if entry.class ~= ns.Class() then return nil end
    return byContent[entryContent(entry)]
end

function Target.Content(entry)
    return entryContent(entry)
end

function Target.Waiting(entry)
    return pending(entryContent(entry))
end

function Target.CanWish(entry)
    return entry.class == ns.Class()
end

function Target.Add(entry)
    if not Target.CanWish(entry) or Target.SlotOf(entry) then return end
    start({ content = entryContent(entry), most = 1, send = function() upload(entry) end })
end

function Target.Activate(slot, content)
    if not request and slot == (Target.Get() or 0) then return end
    start(activation({ content = content or bySlot[slot] and bySlot[slot].content }, slot))
end

function Target.Remove(slot, content)
    read()
    if not bySlot[slot] then return end
    start({
        content = content or bySlot[slot].content,
        gone = slot, most = 1, send = function() Actions.DeletePerkLoadout(slot) end,
    })
end

function Target.Locks(slot)
    read()
    local wish = ns.db.char.wishes[slot]
    return wish and wish.locks
end

function Target.Unknown()
    read()
    local unknown
    for i = 1, #lists do
        local echoes = lists[i].echoes
        if not ns.db.char.wishes[lists[i].slot] then
            local size, sum = #echoes, 0
            for j = 1, size do sum = sum + echoes[j].spellId end
            unknown = unknown or {}
            unknown[size] = unknown[size] or {}
            unknown[size][sum] = true
        end
    end
    return unknown
end

function Target.Learn(entry)
    local slot = Target.SlotOf(entry)
    if not slot or ns.db.char.wishes[slot] then return end
    local locks = locksOf(entry.echoes)
    if #locks == 0 then return end
    local content = entryContent(entry)
    ns.db.char.wishes[slot] = { content = content, served = content, locks = locks }
end

function Target.Aimed(spellId)
    local exact, byGroup = readIndex()
    return exact[spellId], byGroup[keyOf(spellId)]
end

function Target.Index()
    return (readIndex())
end

function Target.IsFirst(spellId)
    return ns.db.char.targetFirst[keyOf(spellId)] == true
end

function Target.SetFirst(spellId, on)
    ns.db.char.targetFirst[keyOf(spellId)] = on and true or nil
    ns.Changed("target")
end

function Target.Avoids(spellId)
    local e = readIndex()[spellId]
    return e ~= nil and e.avoid == true
end

local function onServer()
    local builds, char = serverBuilds(), ns.db.char
    if builds then
        local design = builds.design or 0
        if char.wishSlot ~= design then
            if char.wishSlot then wipe(char.targetFirst) end
            char.wishSlot = design
        end
    end
    stale = true
    if request and reached() then return finish() end
    ns.Changed("target")
end

local function onActive()
    local builds = serverBuilds()
    local design = builds and builds.design or 0
    if design > 0 and not builds.slots[design] then Actions.RequestPerkLoadouts() end
    onServer()
end

local function onResult(_, kind, ok)
    if kind == "build" and not ok and request and request.tries > 0 and (request.slot or request.gone) then finish() end
end

local function onPerks()
    ns.Changed("target")
end

ns.Start("Target", function()
    ns.db.char.targetBuild = nil
    api:On("SERVER_BUILDS", onServer)
    api:On("SERVER_BUILD_ACTIVE", onActive)
    api:On("SERVER_RESULT", onResult)
    api:On("SERVER_PERKS", onPerks)
end)
