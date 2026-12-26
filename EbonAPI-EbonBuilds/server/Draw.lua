local _, ns = ...

local Draw = {}
ns.Draw = Draw

local api = ns.api
local Codec = EbonAPI.Profile
local Digits, ReadDigits = Codec.Digits, Codec.ReadDigits

local match, sub, format, concat = string.match, string.sub, string.format, table.concat
local floor = math.floor
local type, tonumber = type, tonumber
local time = time
local UnitLevel = UnitLevel

local GESTURES = { pick = 0, freeze = 1, banish = 2, reroll = 3, orbReroll = 4, memory = 5 }
local GESTURE_NAMES = {}
local GESTURE_MAX = 5
local FORMAT = "1"
local PREFIX = "d_"
local ECHO_BASE = Codec.ECHO_BASE
local ID_LETTERS = 4
local HEAD_LETTERS = 2
local RECORD_HEAD = HEAD_LETTERS + 1
local CARD_LETTERS = ID_LETTERS + 1
local CARDS_MAX = 4
local COUNTS = CARDS_MAX + 1
local SPECS = ns.K.SPECS + 1
local LEVEL_STEP = SPECS * COUNTS
local LEVEL_MAX = floor(64 ^ HEAD_LETTERS / LEVEL_STEP) - 1
local QUALITY_MAX = 4
local FLAGS = 4
local UNKNOWN_SPEC = 0
local OPENING_LEVEL = 10
local LOT_AGE = 7 * 86400

local takers = {}
local after = { Show = {}, Hide = {}, UpdateSinglePerk = {}, ResetSelection = {} }
local afterSteps = {
    Show = "Draw.After.Show",
    Hide = "Draw.After.Hide",
    UpdateSinglePerk = "Draw.After.UpdateSinglePerk",
    ResetSelection = "Draw.After.ResetSelection",
}
local nativeShow
local installed = false

local function runAfter(name, ...)
    local list, step = after[name], afterSteps[name]
    for i = 1, #list do
        api:Guard(step, list[i], ...)
    end
end

function Draw.ShowNative(...)
    api:Guard("PerkUI.Show", nativeShow, ...)
    runAfter("Show", ...)
end

function Draw.HideNative()
    local ui = EbonAPI.Ebonhold.PerkUI()
    if ui and ui.Hide then ui.Hide() end
end

local function show(original, ...)
    nativeShow = original
    local choices = ...
    for i = 1, #takers do
        if api:Guard("Draw.Take", takers[i], choices) then
            runAfter("Show", ...)
            return
        end
    end
    Draw.ShowNative(...)
end

local function wrap(name)
    local step = "PerkUI." .. name
    return function(original, ...)
        local a, b = api:Guard(step, original, ...)
        runAfter(name, ...)
        return a, b
    end
end

local wrappers = {
    Hide = wrap("Hide"),
    UpdateSinglePerk = wrap("UpdateSinglePerk"),
    ResetSelection = wrap("ResetSelection"),
}

function Draw.Install()
    if installed then return true end
    local ui = EbonAPI.Ebonhold.PerkUI()
    if not (ui and ui.Show) then return false end
    if not api:HookEbonhold("PerkUI", "Show", show) then return false end
    installed = true
    for name, wrapper in pairs(wrappers) do
        if ui[name] then api:HookEbonhold("PerkUI", name, wrapper) end
    end
    return true
end

function Draw.Take(fn)
    takers[#takers + 1] = fn
end

function Draw.After(name, fn)
    local list = after[name]
    if list then list[#list + 1] = fn end
end

local record, lot = {}, {}

local function cardFlag(card)
    if card.memory then return 3 end
    if card.carried then return 2 end
    if card.frozen then return 1 end
    return 0
end

local function specOf(head)
    return floor(head / COUNTS) % SPECS
end

for name, code in pairs(GESTURES) do GESTURE_NAMES[code] = name end

function Draw.Encode(level, spec, gesture, cards)
    local count, index = #cards, gesture.index or 0
    if count > CARDS_MAX or index > count then return nil end
    level = level < 0 and 0 or level > LEVEL_MAX and LEVEL_MAX or level
    record[1] = Digits(level * LEVEL_STEP + spec * COUNTS + count, HEAD_LETTERS)
    record[2] = Digits((GESTURES[gesture.gesture] * COUNTS + index) * 2 + (gesture.orb and 1 or 0), 1)
    for i = 1, count do
        local card = cards[i]
        local id = Digits((tonumber(card.spellId) or -1) - ECHO_BASE, ID_LETTERS)
        if not id then return nil end
        local quality = floor(tonumber(card.quality) or 0)
        quality = quality < 0 and 0 or quality > QUALITY_MAX and QUALITY_MAX or quality
        record[2 * i + 1] = id
        record[2 * i + 2] = Digits(quality * FLAGS + cardFlag(card), 1)
    end
    return concat(record, "", 1, 2 + 2 * count)
end

function Draw.Decode(text, at)
    local head, gesture = ReadDigits(text, at, HEAD_LETTERS), ReadDigits(text, at + HEAD_LETTERS, 1)
    if not head or not gesture then return nil end
    at = at + RECORD_HEAD
    local cards = {}
    for i = 1, head % COUNTS do
        local id, mark = ReadDigits(text, at, ID_LETTERS), ReadDigits(text, at + ID_LETTERS, 1)
        if not id or not mark then return nil end
        cards[i] = { spellId = ECHO_BASE + id, quality = floor(mark / FLAGS), returned = mark % FLAGS == 1 or mark % FLAGS == 2 }
        at = at + CARD_LETTERS
    end
    local code = floor(gesture / 2)
    return {
        level = floor(head / LEVEL_STEP), spec = specOf(head), cards = cards,
        gesture = GESTURE_NAMES[floor(code / COUNTS)], index = code % COUNTS, orb = gesture % 2 == 1,
    }, at
end

local function settle(list, spec)
    for i = #list, 1, -1 do
        local head = ReadDigits(list[i], 1, HEAD_LETTERS)
        if specOf(head) ~= UNKNOWN_SPEC then return end
        list[i] = Digits(head + spec * COUNTS, HEAD_LETTERS) .. sub(list[i], HEAD_LETTERS + 1)
    end
end

local function lotText(list, last)
    local head = ns.Sync.Head(FORMAT)
    if not head then return nil end
    local previous
    for i = 1, last do
        local entry = list[i]
        local cards = sub(entry, RECORD_HEAD + 1)
        if cards == previous then
            local head = ReadDigits(entry, 1, HEAD_LETTERS)
            lot[i] = Digits(head - head % COUNTS, HEAD_LETTERS) .. sub(entry, RECORD_HEAD, RECORD_HEAD)
        else
            lot[i] = entry
            previous = cards
        end
    end
    return head .. concat(lot, "", 1, last)
end

local function lotKey(id)
    return ns.Sync.KeyFor(ns.Sync.OwnName(), PREFIX) .. "_" .. format("%08x", id)
end

local function close(char, ended)
    local list = char.draws
    local size, ready, sent = #list, 0, 0
    while ready < size and specOf(ReadDigits(list[ready + 1], 1, HEAD_LETTERS)) ~= UNKNOWN_SPEC do
        ready = ready + 1
    end
    if ready > 0 then
        local text, id = lotText(list, ready), api:NextShareState(char.drawLot)
        if text and api:Guard("Draws.publish", api.Share, api, lotKey(id), id, text) then
            char.drawLot = id
            sent = ready
        end
    end
    local kept = ended and ready or size
    for i = 1, size do list[i] = i + sent <= kept and list[i + sent] or nil end
    char.drawsSince = list[1] and time() or nil
end

local function add(char, entry)
    local list = char.draws
    if not list then
        list = {}
        char.draws = list
    end
    if not list[1] then char.drawsSince = time() end
    list[#list + 1] = entry
    local text, id = lotText(list, #list), api:NextShareState(char.drawLot)
    if text and not api:ShareFits(lotKey(id), id, text) then
        list[#list] = nil
        close(char)
        list[#list + 1] = entry
    end
end

local function specFor(char, level)
    local spec = tonumber(char.drawSpec or level >= OPENING_LEVEL and ns.Weights.PlayedSpec())
    if not spec or spec < 0 or spec >= SPECS or spec ~= floor(spec) then return UNKNOWN_SPEC end
    return spec
end

local function ended()
    local char = ns.db.char
    char.drawSpec = nil
    if char.draws then close(char, true) end
end

local function heard(_, gesture)
    if type(gesture) ~= "table" or not GESTURES[gesture.gesture] then return end
    local char = ns.db.char
    local level = UnitLevel("player") or 0
    if gesture.gesture == "pick" and gesture.specDraw == 0 then
        char.drawSpec = ns.Weights.EchoSpec(gesture.spellId) or char.drawSpec
    end
    local spec = specFor(char, level)
    if spec ~= UNKNOWN_SPEC and char.draws then settle(char.draws, spec) end
    if gesture.by ~= "player" or ns.Hunt.HoldsDraw() then return end
    local cards = gesture.cards
    if type(cards) ~= "table" or #cards == 0 then return end
    local entry = Draw.Encode(level, spec, gesture, cards)
    if entry then add(char, entry) end
end

function Draw.Receive(key)
    if sub(key, 1, #PREFIX) ~= PREFIX then return false end
    local text = api:GetShared(key)
    local fault = text and text ~= "" and Draw.LotFault(key, text)
    if fault then api:Reject("SYNC.DRAWS_REJECTED", { reason = fault, sample = sub(text, 1, 60) }) end
    return true
end

function Draw.LotFault(key, text)
    local version, name, _, body = ns.Sync.ReadHead(text)
    if version ~= FORMAT then return "format" end
    if match(key, "^(.+)_%x%x%x%x%x%x%x%x$") ~= ns.Sync.KeyFor(name, PREFIX) then return "key" end
    local at, size, shown = 1, #body, nil
    if size == 0 then return "draw" end
    while at <= size do
        local head, gesture = ReadDigits(body, at, HEAD_LETTERS), ReadDigits(body, at + HEAD_LETTERS, 1)
        if not head or not gesture or specOf(head) == UNKNOWN_SPEC then return "draw" end
        local count = head % COUNTS
        local cards = count > 0 and count or shown
        if not cards or floor(gesture / (2 * COUNTS)) > GESTURE_MAX or floor(gesture / 2) % COUNTS > cards then return "draw" end
        at = at + RECORD_HEAD
        for _ = 1, count do
            local mark = ReadDigits(body, at + ID_LETTERS, 1)
            if not ReadDigits(body, at, ID_LETTERS) or not mark or mark >= (QUALITY_MAX + 1) * FLAGS then return "draw" end
            at = at + CARD_LETTERS
        end
        shown = cards
    end
end

ns.Start("Draws", function()
    api:On("CLIENT_ECHO_GESTURE", heard)
    ns.Watch("run", ended)
    local char = ns.db.char
    if char.draws and char.draws[1] and time() - (char.drawsSince or 0) >= LOT_AGE then close(char) end
end)
