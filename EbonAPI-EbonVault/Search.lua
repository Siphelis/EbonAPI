local _, ns = ...

local lower, find, sub, match, gmatch = string.lower, string.find, string.sub, string.match, string.gmatch
local tonumber, GetItemInfo = tonumber, GetItemInfo

local EN_QUALITY = { poor = 0, junk = 0, common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5, artifact = 6 }

local OPS = { "<=", ">=", "!=", "~=", "==", "<", ">", "=", ":" }
local COMPARE = {
    ["<"] = function(a, b) return a < b end,
    [">"] = function(a, b) return a > b end,
    ["<="] = function(a, b) return a <= b end,
    [">="] = function(a, b) return a >= b end,
    ["="] = function(a, b) return a == b end,
    ["=="] = function(a, b) return a == b end,
    [":"] = function(a, b) return a == b end,
    ["!="] = function(a, b) return a ~= b end,
    ["~="] = function(a, b) return a ~= b end,
}

local qualityByName
local scanner
local bindCache = {}
local bindCount = 0
local cache = {}
local cacheCount = 0
local parsed = {}
local parsedCount = 0
local MAX_CACHE = 3000

local function buildQualities()
    qualityByName = {}
    for name, q in pairs(EN_QUALITY) do qualityByName[name] = q end
    for q = 0, 6 do
        local desc = _G["ITEM_QUALITY" .. q .. "_DESC"]
        if desc then qualityByName[lower(desc)] = q end
    end
end

local function splitOp(s)
    for i = 1, #OPS do
        local op = OPS[i]
        if sub(s, 1, #op) == op then return op, sub(s, #op + 1) end
    end
    return "=", s
end

local function bindOf(link)
    local b = bindCache[link]
    if b ~= nil then return b end
    b = false
    if CreateFrame and GameTooltip then
        if not scanner then
            scanner = CreateFrame("GameTooltip", "EbonVaultSearchScanner", nil, "GameTooltipTemplate")
            scanner:SetOwner(WorldFrame or UIParent, "ANCHOR_NONE")
        end
        scanner:ClearLines()
        scanner:SetOwner(WorldFrame or UIParent, "ANCHOR_NONE")
        scanner:SetHyperlink(link)
        for i = 2, 6 do
            local fs = _G["EbonVaultSearchScannerTextLeft" .. i]
            local t = fs and fs:GetText()
            if t then
                if t == ITEM_BIND_ON_PICKUP then b = "bop" break
                elseif t == ITEM_BIND_ON_EQUIP then b = "boe" break
                elseif t == ITEM_BIND_ON_USE then b = "bou" break
                elseif t == ITEM_BIND_QUEST then b = "quest" break
                elseif t == ITEM_BIND_TO_ACCOUNT then b = "boa" break end
            end
        end
    end
    if bindCount >= MAX_CACHE then
        bindCache = {}
        bindCount = 0
    end
    bindCache[link] = b
    bindCount = bindCount + 1
    return b
end

local function inText(haystack, needle)
    return haystack ~= nil and find(lower(haystack), needle, 1, true) ~= nil
end

local function inSet(link, setName)
    if not (GetNumEquipmentSets and GetEquipmentSetInfo and GetEquipmentSetItemIDs) then return false end
    local found
    for i = 1, GetNumEquipmentSets() do
        local n = GetEquipmentSetInfo(i)
        if n then
            local ln = lower(n)
            if ln == setName then found = n break end
            if not found and find(ln, setName, 1, true) == 1 then found = n end
        end
    end
    if not found then return false end
    local ids = GetEquipmentSetItemIDs(found)
    local id = tonumber(match(link, "item:(%d+)"))
    if not ids or not id then return false end
    for _, v in pairs(ids) do
        if v == id then return true end
    end
    return false
end

local function compare(op, have, want)
    local fn = COMPARE[op]
    return want ~= nil and fn ~= nil and fn(have, want)
end

local function qualityMatch(info, op, rest)
    local want = tonumber(rest) or qualityByName[rest]
    if not want then
        for name, q in pairs(qualityByName) do
            if find(name, rest, 1, true) == 1 then want = q break end
        end
    end
    return compare(op, info.quality or 0, want)
end

local function typeMatch(info, value)
    return inText(info.class, value) or inText(info.subclass, value) or inText(info.equipLoc and _G[info.equipLoc], value)
end

local function atom(link, info, term)
    local qop, qval = match(term, "^q([~:<>=!]+)(%w+)$")
    if qop then return qualityMatch(info, qop, qval) end
    local iop, ival = match(term, "^ilvl([:<>=!]+)(%d+)$")
    if iop then
        return compare(iop, info.ilvl or 0, tonumber(ival))
    end
    local key, value = match(term, "^(%a+):(.+)$")
    if key then
        key = lower(key)
        if key == "quality" then
            local op, rest = splitOp(value)
            return qualityMatch(info, op, rest)
        elseif key == "l" or key == "lvl" or key == "level" then
            local op, rest = splitOp(value)
            return compare(op, info.level or 0, tonumber(rest))
        elseif key == "t" or key == "type" then
            return typeMatch(info, value)
        elseif key == "n" then
            return find(info.name, value, 1, true) ~= nil
        elseif key == "s" then
            return inSet(link, value)
        end
    end
    if term == "bop" or term == "boe" or term == "bou" or term == "boa" or term == "quest" then
        return bindOf(link) == term
    end
    return typeMatch(info, term) or find(info.name, term, 1, true) ~= nil
end

local function parse(text)
    local p = parsed[text]
    if p then return p end
    p = {}
    for orPart in gmatch(text .. "|", "([^|]*)|") do
        local group = {}
        for andPart in gmatch(orPart .. "&", "([^&]*)&") do
            local term = lower(match(andPart, "^%s*(.-)%s*$"))
            if term ~= "" then
                local neg = false
                while sub(term, 1, 1) == "!" do
                    neg = not neg
                    term = sub(term, 2)
                end
                if term ~= "" then group[#group + 1] = { term = term, neg = neg } end
            end
        end
        if #group > 0 then p[#p + 1] = group end
    end
    if parsedCount >= MAX_CACHE then
        parsed = {}
        parsedCount = 0
    end
    parsed[text] = p
    parsedCount = parsedCount + 1
    return p
end

local function evaluate(link, info, text)
    local p = parse(text)
    if #p == 0 then return true end
    for i = 1, #p do
        local group = p[i]
        local ok = true
        for j = 1, #group do
            local t = group[j]
            local r = atom(link, info, t.term) and true or false
            if r == t.neg then ok = false break end
        end
        if ok then return true end
    end
    return false
end

local info = {}

local function matches(link, text)
    if not link then return false end
    if text == nil or text == "" then return true end
    local number = match(text, "^%s*(%d+)%s*$")
    if number then return tonumber(match(link, "item:(%d+)")) == tonumber(number) end
    local byText = cache[text]
    if byText then
        local hit = byText[link]
        if hit ~= nil then return hit end
    end
    local name, _, quality, ilvl, minLevel, class, subclass, _, equipLoc = GetItemInfo(link)
    if not name then return false end
    if not qualityByName then buildQualities() end
    info.name = lower(name)
    info.quality = quality
    info.ilvl = ilvl
    info.level = (minLevel and minLevel > 0) and minLevel or ilvl
    info.class = class
    info.subclass = subclass
    info.equipLoc = equipLoc
    local result = evaluate(link, info, text)
    if cacheCount >= MAX_CACHE then
        cache = {}
        cacheCount = 0
        byText = nil
    end
    if not byText then
        byText = {}
        cache[text] = byText
    end
    byText[link] = result
    cacheCount = cacheCount + 1
    return result
end

ns.Search = { Matches = matches }
