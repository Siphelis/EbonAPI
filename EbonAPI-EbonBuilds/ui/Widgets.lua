local _, ns = ...

local Widgets = {}
ns.Widgets = Widgets

local L = ns.L
local K = ns.K
local api = ns.api
local SOLID = K.SOLID
local HINT_X, HINT_Y = 6, 4
local HINT_EVENTS = { "OnTextChanged", "OnEditFocusGained", "OnEditFocusLost" }
local NO_CLASS = { texture = K.UNKNOWN_ICON, coords = { 0, 1, 0, 1 } }
local RESIZE = { width = "SetWidth", height = "SetHeight" }
local TIP_COLORS = {
    title = { 1, 0.82, 0 },
    text = { 1, 1, 1 },
    muted = { 0.6, 0.6, 0.6 },
    faint = { 0.5, 0.5, 0.5 },
    error = { 1, 0.3, 0.3 },
}

local floor, max = math.floor, math.max
local format = string.format
local concat = table.concat
local wipe, unpack = wipe, unpack
local GameTooltip = GameTooltip

local looks = {}
local fills, spells, tokens = {}, {}, {}
local watching = false
local specs, classes, families = {}, {}, {}

local function onParameter()
    for i = 1, #looks do looks[i]() end
end

function Widgets.Color(name)
    local color = api:GetParameter(name)
    return floor(color / 65536) / 255, floor(color / 256) % 256 / 255, color % 256 / 255
end

function Widgets.OnLook(fn)
    if not watching then
        watching = true
        api:On("PARAMETER_CHANGED", onParameter)
    end
    looks[#looks + 1] = fn
    fn()
end

local function leftOnly(button)
    button:RegisterForClicks("LeftButtonUp")
    return button
end

function Widgets.Kit(kind, parent, spec)
    local element = api:Create(kind, parent, spec)
    return kind == "button" and leftOnly(element) or element
end

function Widgets.Put(object, parent, x, y)
    object:ClearAllPoints()
    object:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
end

function Widgets.Ring(element)
    local ring = element:CreateTexture(nil, "BACKGROUND")
    ring:SetAllPoints(element)
    ring:SetTexture(SOLID)
    ring:Hide()
    return ring
end

function Widgets.SetRing(ring, quality)
    if quality == nil then
        ring:Hide()
        return
    end
    local data = EbonAPI.ClientData
    local c = data.Quality(quality) or data.Quality(0)
    ring:SetVertexColor(c.r, c.g, c.b, 1)
    ring:Show()
end

function Widgets.Field(parent, spec, hintKey)
    local field = Widgets.Kit("input", parent, spec)
    local edit, box = field.edit, field.field
    local hint = api:Create("status", box, { key = hintKey, width = field:GetWidth() - 2 * HINT_X })
    hint:SetPoint("TOPLEFT", box, "TOPLEFT", HINT_X, -HINT_Y)
    local function follow()
        if edit:GetText() == "" and not edit:HasFocus() then hint:Show() else hint:Hide() end
    end
    edit:SetScript("OnEscapePressed", edit.ClearFocus)
    for _, event in ipairs(HINT_EVENTS) do edit:HookScript(event, follow) end
    hooksecurefunc(field, "SetValue", follow)
    follow()
    return field
end

local function write(text, tone, wrap)
    local red, green, blue = unpack(TIP_COLORS[tone or "text"])
    GameTooltip:AddLine(text, red, green, blue, wrap)
end

local function signature(element)
    local parts = {}
    local function collect(text, tone, wrap)
        parts[#parts + 1] = tostring(text) .. "|" .. (tone or "") .. "|" .. tostring(wrap)
    end
    if fills[element](collect, element) == false then return nil end
    return table.concat(parts, "\n")
end

local function fillTip(element)
    return fills[element](write, element)
end

function Widgets.Tip(element, fill, anchor)
    fills[element] = fill
    EbonAPI.Tip.bind(element, { key = signature, fill = fillTip, anchor = anchor or "ANCHOR_TOP" })
end

local function describeSpell(add, element)
    local spellId, quality, stacks = spells[element](element)
    if not spellId then return false end
    local name = GetSpellInfo(spellId)
    if name then add(format("|cff%s%s|r", ns.QualityHex(quality or 0) or "ffffff", name)) end
    local effect = EbonAPI.EchoCatalog.Description(spellId, stacks)
    if effect then add(effect, "text", true) end
end

function Widgets.SpellTip(element, spellOf)
    spells[element] = spellOf
    Widgets.Tip(element, describeSpell, "ANCHOR_RIGHT")
end

local function classColored(card)
    return format("|cff%02x%02x%02x%s|r", floor(card.r * 255 + 0.5), floor(card.g * 255 + 0.5), floor(card.b * 255 + 0.5), card.name)
end

local function fillSpecs(entry)
    wipe(specs)
    local list = entry.families
    if not list then return end
    local data = EbonAPI.ClientData
    for i = 1, #list do
        local spec = data.SpecByKey(list[i])
        local card = spec and data.Class(spec.class)
        if card then specs[#specs + 1] = classColored(card) .. " - " .. spec.name end
    end
end

local function fillClasses(entry)
    wipe(classes)
    local mask = tonumber(entry.classMask) or 0
    if mask == 0 then return end
    local all = EbonAPI.ClientData.Classes()
    for i = 1, #all do
        local card = all[i]
        if card.bit and floor(mask / card.bit) % 2 == 1 then classes[#classes + 1] = classColored(card) end
    end
    if #classes >= #all then wipe(classes) end
end

function Widgets.EchoTip(add, info)
    local entry = info.entry
    local data = EbonAPI.ClientData
    local catalog = EbonAPI.EchoCatalog
    local quality = data.Quality(entry.quality)
    if quality then add("|cff" .. quality.hex .. quality.name .. "|r") end
    local desc = catalog.Description(entry.spellId, 1)
    if desc then
        add(" ")
        add(desc, "text", true)
    end
    add(" ")
    if info.weight then
        if info.modified and info.default then
            add(format(L.PRIO_TIP_WEIGHT_MODIFIED, info.weight, info.default))
        else
            add(format(L.PRIO_TIP_WEIGHT, info.weight))
        end
    end
    local scores = info.build and ns.PrioritiesTabWeights.ScoresText(entry, info.build)
    if scores and scores ~= "" then add(scores) end
    fillSpecs(entry)
    if #specs > 0 then
        add(format(L.PRIO_TIP_SPEC, concat(specs, ", ")))
    else
        fillClasses(entry)
        if #classes > 0 then add(format(L.PRIO_TIP_CLASS, concat(classes, ", "))) end
        local list = entry.families
        if type(list) == "table" and #list > 0 then
            wipe(families)
            for i = 1, #list do families[i] = tostring(ns.FamilyName(list[i])) end
            add(format(L.PRIO_TIP_FAMILY, concat(families, ", ")))
        end
    end
    local record = catalog.Entry(entry.spellId)
    local maxStack = record and tonumber(record.maxStack)
    if maxStack and maxStack > 1 then add(format(L.PRIO_TIP_MAXSTACK, maxStack)) end
    if info.wanted then add(L.PRIO_ECHO_WANTED, "success") end
    if info.banned then add(L.PRIO_ECHO_BANNED, "danger") end
end

function Widgets.SetClassIcon(texture, token)
    local class = token and EbonAPI.ClientData.Class(token) or NO_CLASS
    texture:SetTexture(class.texture)
    texture:SetTexCoord(unpack(class.coords, 1, 4))
end

local function paintClass(element)
    Widgets.SetClassIcon(element.icon, tokens[element])
end

function Widgets.ClassIcon(element, token)
    tokens[element] = token
    hooksecurefunc(element, "Refresh", paintClass)
    paintClass(element)
end

function Widgets.Scroll(parent, spec)
    local flow = spec.layout
    local scroll = Widgets.Kit("group", parent, { scroll = "VERTICAL", width = spec.width, height = spec.height })
    scroll._content = scroll:Add("bar", { layout = flow or "NONE", width = 1, height = not flow and 1 or nil })
    if spec.onScroll then
        scroll.kitScroll.bar:HookScript("OnValueChanged", function() spec.onScroll(scroll) end)
    end
    return scroll
end

local function resize(element, side, value)
    if element.spec[side] == value then return false end
    element.spec[side] = value
    element[RESIZE[side]](element, value)
    return true
end

function Widgets.ScrollSize(scroll, width, height)
    if (width or 0) <= 0 or (height or 0) <= 0 then return end
    local wider, taller = resize(scroll, "width", width), resize(scroll, "height", height)
    if wider or taller then scroll:Layout() end
    if resize(scroll._content, "width", scroll.kitScroll.child:GetWidth()) then scroll:Layout() end
end

function Widgets.ScrollHeight(scroll, height)
    if resize(scroll._content, "height", max(height, 1)) then scroll:Layout() end
end

function Widgets.ScrollOffset(scroll)
    return scroll.kitScroll:Offset()
end

function Widgets.ScrollTo(scroll, value)
    scroll.kitScroll:SetOffset(value)
end

function Widgets.FormatScore(v)
    v = v or 0
    if v > -10 and v < 10 then return format("%.2f", v) end
    return format("%.0f", v)
end
