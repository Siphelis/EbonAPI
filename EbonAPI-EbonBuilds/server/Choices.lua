local _, ns = ...

local Choices = {}
ns.Choices = Choices

ns.Domain("choices")

local api = ns.api
local Codec = EbonAPI.Profile
local Digits, ReadDigits = Codec.Digits, Codec.ReadDigits
local ECHO_BASE = Codec.ECHO_BASE

local floor, min = math.floor, math.min
local tinsert, tremove = table.insert, table.remove
local sub = string.sub
local time, UnitLevel, wipe = time, UnitLevel, wipe

local RUNS_MAX = 20
local TEXT_MAX = 200000
local ID_LETTERS = 4
local COUNT_LETTERS = 2
local COUNT_MAX = 64 ^ COUNT_LETTERS - 1
local NONE = {}
local BY = { player = 0, addon = 1, ebonhold = 2 }
local REASONS = {
    ["Select"] = 1, ["Select (Target)"] = 2, ["Select (Locked)"] = 3, ["Select (Memory)"] = 4, ["Select (Spec)"] = 5,
}
local STATES = { pick = "picked", banish = "banished", freeze = "frozen" }
local CLOSING = { reroll = true, orbReroll = true, memory = true }

api:DB({ character = { choices = { number = 1, runs = {} } } })

local spends = {}
local views = setmetatable({}, { __mode = "k" })

local function activeSlot()
    local _, slot = EbonAPI.State.activeBuild()
    return tonumber(slot) or 0
end

local function current()
    local log = ns.db.char.choices
    local slot = activeSlot()
    for i = #log.runs, 1, -1 do
        local run = log.runs[i]
        if run.number == log.number and run.slot == slot then return run, i end
    end
end

local function step(value)
    return Digits(min(floor(value or 0), COUNT_MAX), COUNT_LETTERS)
end

local function spendText()
    local spend = spends[1] or NONE
    local place = spend.place and Digits(spend.place - ECHO_BASE + 1, ID_LETTERS) or Digits(0, ID_LETTERS)
    return place .. step(spend.orbs) .. step(spend.step) .. step(spend.total)
end

local function read(text, at)
    local record, reason
    record, at = ns.Draw.Decode(text, at)
    reason = record and ReadDigits(text, at, 1)
    if not reason then return nil end
    record.reason = reason
    at = at + 1
    if record.orb then
        local place = ReadDigits(text, at, ID_LETTERS)
        local orbs = ReadDigits(text, at + ID_LETTERS, COUNT_LETTERS)
        local n = ReadDigits(text, at + ID_LETTERS + COUNT_LETTERS, COUNT_LETTERS)
        local total = ReadDigits(text, at + ID_LETTERS + 2 * COUNT_LETTERS, COUNT_LETTERS)
        if not total then return nil end
        record.spend = { place = place > 0 and place + ECHO_BASE - 1 or nil, orbs = orbs, step = n, total = total }
        at = at + ID_LETTERS + 3 * COUNT_LETTERS
    end
    return record, at
end

local function bound(runs)
    while #runs > RUNS_MAX do tremove(runs, 1) end
    local size = 0
    for i = 1, #runs do size = size + #runs[i].text end
    while size > TEXT_MAX and #runs > 1 do size = size - #tremove(runs, 1).text end
    if size <= TEXT_MAX then return end
    local run, record, at = runs[1], true, 1
    while record and at < TEXT_MAX / 2 do record, at = read(run.text, at) end
    run.text = record and sub(run.text, at) or ""
    views[run] = nil
end

local function write(entry, level)
    local log = ns.db.char.choices
    local run, at = current()
    if run then
        tremove(log.runs, at)
    else
        run = { number = log.number, slot = activeSlot(), at = time(), text = "" }
    end
    tinsert(log.runs, run)
    run.text, run.level = run.text .. entry, level
    bound(log.runs)
end

local function heard(_, gesture)
    local cards = gesture.cards
    if #cards == 0 then return end
    local level = UnitLevel("player") or 0
    local entry = ns.Draw.Encode(level, BY[gesture.by] or BY.player, gesture, cards)
    if entry then
        local reason = gesture.by == "addon" and REASONS[ns.Automation.Doing()] or 0
        write(entry .. Digits(reason, 1) .. (gesture.orb and spendText() or ""), level)
    end
    if gesture.gesture == "pick" and gesture.orb then tremove(spends, 1) end
    ns.Changed("choices")
end

local function onSpend(_, spend)
    if #EbonAPI.State.GetTable() == 0 then wipe(spends) end
    write("", UnitLevel("player"))
    for i = 1, #spend.spellIds do
        local place = spend.spellIds[i]
        local n, total = ns.Reset.Step(place)
        spends[#spends + 1] = { place = place, orbs = spend.orbs, step = n, total = total }
    end
    ns.Changed("choices")
end

local function shows(cards, seen)
    if not seen or #cards ~= #seen then return false end
    for i = 1, #cards do
        if cards[i].spellId ~= seen[i].spellId then return false end
    end
    return true
end

local function deal(view, cards)
    local block = view.open
    if not block then
        block = { hands = {} }
        view.open = block
    end
    local hand = block.hands[#block.hands]
    if not hand or hand.closed then
        hand = {}
        block.hands[#block.hands + 1] = hand
    end
    for i = 1, #cards do
        local column = hand[i] or {}
        hand[i] = column
        local card, last = cards[i], column[#column]
        if not last or last.spellId ~= card.spellId then
            if last and last.state ~= "banished" then column[#column] = nil end
            column[#column + 1] = {
                spellId = card.spellId, quality = card.quality,
                returned = (card.returned or card.frozen or card.carried) and view.frozen[card.spellId] or nil,
            }
        end
    end
    for i = #cards + 1, #hand do hand[i] = nil end
    return block, hand
end

local function apply(view, record)
    local block, hand = deal(view, record.cards)
    block.level, block.by, block.acted = record.level, record.spec, true
    block.spend = record.spend or block.spend
    view.seen = nil
    local column = hand[record.index]
    local card = column and column[#column]
    local state = STATES[record.gesture]
    if card and state then
        card.state, card.by, card.reason = state, record.spec, record.reason
        if state == "frozen" then view.frozen[card.spellId] = record.level end
    end
    if CLOSING[record.gesture] then
        hand.closed = record.gesture
        view.seen = record.cards
    elseif record.gesture == "pick" then
        view.seen = record.cards
        view.blocks[#view.blocks + 1] = block
        view.open = nil
    end
end

function Choices.IsCurrent(run)
    return run ~= nil and run == current()
end

function Choices.Read(run)
    local view = views[run]
    if not view then
        view = { at = 1, blocks = {}, frozen = {} }
        views[run] = view
    end
    local text = run.text
    while view.at <= #text do
        local record, at = read(text, view.at)
        if not record then break end
        apply(view, record)
        view.at = at
    end
    if view.open and not view.open.acted then view.open = nil end
    if run == current() then
        local cards = EbonAPI.State.GetTable()
        if #cards > 0 and not shows(cards, view.seen) then
            local block = deal(view, cards)
            block.level = UnitLevel("player")
            block.spend = EbonAPI.Ebonhold.IsOfferPending() and (spends[1] or NONE) or nil
        end
    end
    return view.blocks, view.open
end

function Choices.Runs(slot)
    local runs, list = ns.db.char.choices.runs, {}
    for i = #runs, 1, -1 do
        if runs[i].slot == slot then list[#list + 1] = runs[i] end
    end
    return list
end

local function onRun()
    local log = ns.db.char.choices
    log.number = log.number + 1
    wipe(spends)
    ns.Changed("choices")
end

local function onOffer()
    ns.Changed("choices")
end

ns.Start("Choices", function()
    api:On("CLIENT_ECHO_GESTURE", heard)
    api:On("CLIENT_ORB_SPEND", onSpend)
    api:On("SERVER_OFFER", onOffer)
    ns.Watch("run", onRun)
end)
