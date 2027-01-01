local _, ns = ...

local Draw = {}
ns.Draw = Draw

local api = ns.api
local Codec = EbonAPI.Profile
local Digits, ReadDigits = Codec.Digits, Codec.ReadDigits

local floor, concat = math.floor, table.concat
local tonumber = tonumber

local GESTURES = { pick = 0, freeze = 1, banish = 2, reroll = 3, orbReroll = 4, memory = 5 }
local GESTURE_NAMES = {}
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

local record = {}

local function cardFlag(card)
    if card.memory then return 3 end
    if card.carried then return 2 end
    if card.frozen then return 1 end
    return 0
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
        level = floor(head / LEVEL_STEP), spec = floor(head / COUNTS) % SPECS, cards = cards,
        gesture = GESTURE_NAMES[floor(code / COUNTS)], index = code % COUNTS, orb = gesture % 2 == 1,
    }, at
end
