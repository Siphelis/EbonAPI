local NS = SkillTreeAutoLoad

NS.Dense = NS.Dense or {}
NS.Dense.STATE_TOKEN = { active = "stateActive", ready = "stateReady", nopoints = "stateNopoints", locked = "stateLocked",
    inconnu = "stateUnknown", unknown = "stateUnknown" }
local State = {}
NS.Dense.State = State

local REASON_UNAVAILABLE = NS.REASON_UNAVAILABLE
local SOURCE_PE, SOURCE_SERVER, SOURCE_NONE = "pe", "server", "none"
local STATE_UNKNOWN = "unknown"
local BUTTONS = { LeftButton = true, RightButton = true }
local byte, find = string.byte, string.find

local buttons = {}
local subscribers = {}
local hooked = false
local queued = false
local driver
local presetMarks = {}
local applyCache

local function Button(id)
    local btn = buttons[id]
    if btn then return btn end
    btn = NS.Core.NodeButton(id)
    if btn then buttons[id] = btn end
    return btn
end

local function ReadNumber(text, from)
    local value, i, b = 0, from, byte(text, from)
    if not (b and b >= 48 and b <= 57) then return nil, from end
    repeat
        value = value * 10 + (b - 48)
        i = i + 1
        b = byte(text, i)
    until not (b and b >= 48 and b <= 57)
    return value, i
end

local function ReadRank(node, btn)
    if node.infinite then return NS.Core.InfiniteRank(btn) end
    local text = btn.rankText and btn.rankText:GetText()
    if not text or text == "" then return 0 end
    local rank = ReadNumber(text, 1)
    if rank then return rank end
    return node.isMultipleChoice and 1 or 0
end

local function MaxRank(node)
    return node.spells and #node.spells or 0
end

local function NewSnap()
    return { rank = {}, max = {}, state = {}, pending = {}, infinite = {}, known = true, missing = 0 }
end

local function Clear(snap)
    wipe(snap.rank)
    wipe(snap.max)
    wipe(snap.state)
    wipe(snap.pending)
    wipe(snap.infinite)
    snap.known, snap.missing = true, 0
    snap.reason, snap.pendingKnown, snap.preset = nil, nil, nil
    return snap
end

local function Fill(snap)
    local Data = NS.Dense.Data
    local built, why = Data.Build()
    if not built then
        snap.known, snap.reason = false, why
        return snap
    end

    local server = NS.Bridge and NS.Bridge.GetServerNodes and NS.Bridge.GetServerNodes()
    snap.pendingKnown = server ~= nil
    local classTree = ProjectEbonhold and ProjectEbonhold.ClassTree
    local classPending = classTree and type(classTree.pending) == "table" and classTree.pending or nil

    local nodes = Data.Nodes
    for i = 1, #nodes do
        local node = nodes[i]
        local id = node.id
        local btn = Button(id)
        snap.max[id] = not node.infinite and MaxRank(node) or nil
        if node.infinite then snap.infinite[id] = true end
        if not btn then
            snap.missing = snap.missing + 1
            snap.rank[id], snap.state[id] = 0, STATE_UNKNOWN
        else
            local rank = ReadRank(node, btn)
            snap.rank[id] = rank
            snap.state[id] = btn.state or STATE_UNKNOWN
            if node.classId then
                if classPending and classPending[id] then snap.pending[id] = true end
            elseif server and rank > (server[id] or 0) then
                snap.pending[id] = true
            end
        end
    end

    if snap.missing > 0 then
        snap.known, snap.reason = false, REASON_UNAVAILABLE
    end
    return snap
end

function State.Snapshot()
    return Fill(NewSnap())
end

local function SameMap(a, b)
    for k, v in pairs(a) do if b[k] ~= v then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

local spare

function State.Read(previous)
    spare = spare and Clear(spare) or NewSnap()
    local snap = Fill(spare)
    if previous and previous.known == snap.known and previous.missing == snap.missing and previous.reason == snap.reason
        and previous.pendingKnown == snap.pendingKnown and SameMap(previous.rank, snap.rank)
        and SameMap(previous.state, snap.state) and SameMap(previous.pending, snap.pending)
        and SameMap(previous.max, snap.max) and SameMap(previous.infinite, snap.infinite) then
        return previous, true
    end
    spare = nil
    return snap, false
end

local function Digits(text)
    if type(text) ~= "string" then return nil end
    local value, any, i, n = 0, false, 1, #text
    while i <= n do
        local b = byte(text, i)
        if b == 124 then
            local e = byte(text, i + 1)
            if e == 84 then
                local _, close = find(text, "|t", i + 2, true)
                i = close and close + 1 or i + 1
            elseif e == 99 and find(text, "^%x%x%x%x%x%x%x%x", i + 2) then
                i = i + 10
            elseif e == 114 then
                i = i + 2
            else
                i = i + 1
            end
        else
            if b >= 48 and b <= 57 then value, any = value * 10 + (b - 48), true end
            i = i + 1
        end
    end
    return any and value or nil
end

local balancesOut, EMPTY = {}, {}
local RUN_GAIN = { ash = "soulPoints", shard = "soulShards" }

function State.Balances()
    local out = balancesOut
    local order = NS.Cost and NS.Cost.CURRENCIES or EMPTY
    for i = #out, #order + 1, -1 do out[i] = nil end
    local frame = EbonAPI.Ebonhold.Frame("skillTreeFrame")
    local texts = frame and frame.poolTexts
    local budgets
    local run = EbonAPI.State.snapshot("run")
    for i = 1, #order do
        local key = order[i].key
        local entry = out[i]
        if not entry then
            entry = {}
            out[i] = entry
        end
        entry.currency, entry.source, entry.amount = key, SOURCE_NONE, nil
        local field = RUN_GAIN[key]
        entry.gain = run and field and tonumber(run[field]) or nil
        local amount = texts and texts[i] and Digits(texts[i]:GetText())
        if amount then
            entry.amount, entry.source = amount, SOURCE_PE
        else
            budgets = budgets or (NS.Cost.Budgets and NS.Cost.Budgets())
            if budgets and budgets[key] then entry.amount, entry.source = budgets[key], SOURCE_SERVER end
        end
    end
    return out
end

function State.PresetMarks()
    return presetMarks
end

function State.SetPresetMarks(nodeRanks)
    local marks = {}
    for id in pairs(nodeRanks or {}) do marks[id] = true end
    presetMarks = marks
end

function State.ClearPresetMarks()
    presetMarks = {}
end

local function Flush()
    queued = false
    if driver then driver:Hide() end
    for i = 1, #subscribers do
        local ok, err = pcall(subscribers[i])
        if not ok and NS.api and NS.api.Debug then NS.api:Debug("dense_state subscriber: " .. tostring(err)) end
    end
end

local function Queue()
    if queued then return end
    queued = true
    if driver then driver:Show() else Flush() end
end

local function InstallHook()
    if hooked or type(_G.refreshAccessibility) ~= "function" then return end
    hooked = true
    driver = CreateFrame("Frame")
    driver:Hide()
    driver:SetScript("OnUpdate", Flush)
    hooksecurefunc("refreshAccessibility", Queue)
end

function State.Subscribe(fn)
    if type(fn) ~= "function" then return function() end end
    subscribers[#subscribers + 1] = fn
    InstallHook()
    return function()
        for i = #subscribers, 1, -1 do
            if subscribers[i] == fn then table.remove(subscribers, i) end
        end
    end
end

function State.ClickNode(id, button)
    if not BUTTONS[button] then return false end
    local btn = Button(id)
    local onClick = btn and btn:GetScript("OnClick")
    if not onClick then return false end
    onClick(btn, button)
    return true
end

function State.ApplyButton()
    if applyCache then return applyCache end
    local bar = EbonAPI.Ebonhold.Frame("skillTreeBottomBar")
    if not (bar and bar.GetChildren) then return nil end
    local children = { bar:GetChildren() }
    for i = 1, #children do
        local child = children[i]
        if child.__anchorToSearch and child.GetScript and child:GetScript("OnClick") then
            applyCache = child
            return child
        end
    end
    return nil
end

function State.Apply()
    local btn = State.ApplyButton()
    local onClick = btn and btn:GetScript("OnClick")
    if not onClick then return false end
    onClick(btn, "LeftButton")
    return true
end
