local _, ns = ...

local Widgets = {}
ns.Widgets = Widgets

local L = ns.L
local K = ns.K
local api = ns.api
local SOLID = K.SOLID
local NO_CLASS = { texture = K.UNKNOWN_ICON, coords = { 0, 1, 0, 1 } }
local RESIZE = { width = "SetWidth", height = "SetHeight" }
local TIP_COLORS = {
    title = { 1, 0.82, 0 },
    text = { 1, 1, 1 },
    muted = { 0.6, 0.6, 0.6 },
    faint = { 0.5, 0.5, 0.5 },
    error = { 1, 0.3, 0.3 },
    warning = { 1, 0.5, 0 },
}

local GOLD_R, GOLD_G, GOLD_B = 1, 0.82, 0
local TILE_PAD = 4
local ROW_INSET = 7
local TAB_HEIGHT = 22
Widgets.RARITIES = { "ECH_RA_RARITY_COMMON", "ECH_RA_RARITY_UNCOMMON", "ECH_RA_RARITY_RARE", "ECH_RA_RARITY_EPIC" }
local FILLET = { { 0.25, 0, 1 }, { 0.5, 1, 1 }, { 0.25, 1, 0 } }
local FILLET_R, FILLET_G, FILLET_B = 0.604, 0.455, 0.188

local floor, max, min = math.floor, math.max, math.min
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

function Widgets.SpellTip(element, spellOf, anchor)
    spells[element] = spellOf
    Widgets.Tip(element, describeSpell, anchor or "ANCHOR_RIGHT")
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

function Widgets.Size(element, width, height)
    local wider, taller = resize(element, "width", width), resize(element, "height", height)
    if wider or taller then element:Layout() end
end

function Widgets.ScrollSize(scroll, width, height)
    if (width or 0) <= 0 or (height or 0) <= 0 then return end
    Widgets.Size(scroll, width, height)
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

function Widgets.OrbText(n)
    return format(n == 1 and L.HUNT_ORB_ONE or L.HUNT_ORB_MANY, EbonAPI.Format.number(n))
end

function Widgets.Count(name, n)
    return format(L[name .. (n > 1 and "_MANY" or "_ONE")], n)
end

function Widgets.Rarity(quality)
    return format("|cff%s%s|r", ns.QualityHex(quality), L[Widgets.RARITIES[quality + 1]])
end

function Widgets.Hint(title, text)
    return function(add)
        add(L[title], "title")
        add(L[text], "text", true)
    end
end

function Widgets.Text(parent, role, color, justify)
    local text = EbonAPI.Bricks.text(parent, role, color)
    text:SetJustifyH(justify or "LEFT")
    return text
end

function Widgets.Picture(parent, spec, tip, anchor)
    local button = Widgets.Kit("picture", parent, spec)
    if tip then Widgets.Tip(button, tip, anchor) end
    return button
end

function Widgets.Fillet(parent, width)
    local fillet, x = CreateFrame("Frame", nil, parent), 0
    fillet:SetWidth(width)
    fillet:SetHeight(1)
    for i = 1, #FILLET do
        local share, from, to = unpack(FILLET[i])
        local line = fillet:CreateTexture(nil, "ARTWORK")
        line:SetTexture(SOLID)
        line:SetWidth(width * share)
        line:SetHeight(1)
        line:SetPoint("LEFT", fillet, "LEFT", x, 0)
        line:SetGradientAlpha("HORIZONTAL", FILLET_R, FILLET_G, FILLET_B, from, FILLET_R, FILLET_G, FILLET_B, to)
        x = x + width * share
    end
    return fillet
end

function Widgets.Tabs(parent, items, onPick, pad)
    local box, tabs, width = CreateFrame("Frame", nil, parent), {}, 0
    for i = 1, #items do
        local tab = EbonAPI.Bricks.create("tab", box)
        tab.value = items[i][1]
        tab.onClick = function() onPick(tab.value) end
        tab:SetLabel(L[items[i][2]])
        tab:SetHeight(TAB_HEIGHT)
        tab:Fit(tab.label:GetStringWidth() + pad)
        tab:SetPoint("LEFT", box, "LEFT", width, 0)
        width = width + tab:GetWidth()
        tabs[i] = tab
    end
    box:SetWidth(width)
    box:SetHeight(TAB_HEIGHT)
    function box:Select(value)
        for i = 1, #tabs do tabs[i]:SetSelected(tabs[i].value == value) end
    end
    return box
end

function Widgets.GoldBox(frame, fill, edge)
    frame:SetBackdrop({ bgFile = SOLID, edgeFile = SOLID, edgeSize = 1 })
    return function(shown)
        frame:SetBackdropColor(GOLD_R, GOLD_G, GOLD_B, shown and fill or 0)
        frame:SetBackdropBorderColor(GOLD_R, GOLD_G, GOLD_B, shown and edge or 0)
    end
end

local function skip() end

function Widgets.EchoTile(parent, spec)
    local tile = Widgets.Kit("echoTile", parent, spec)
    tile:SetWidth(spec.width)
    tile:SetHeight(spec.width)
    tile.SetWidth = skip
    tile.SetHeight = skip
    return tile
end

local function starOn(holder)
    local tile = holder.tile
    local quality = EbonAPI.ClientData.Quality(holder.quality or 0)
    tile.star = tile.star or EbonAPI.EchoSwirl.new(holder, tile.icon, tile.disc:GetWidth())
    EbonAPI.EchoSwirl.show(tile.star, quality)
end

local function starOff(holder)
    if holder.tile.star then holder.tile.star:Hide() end
end

function Widgets.EchoHolder(parent, across, fill)
    local holder = CreateFrame("Frame", nil, parent)
    local size = floor(across / EbonAPI.Bricks.number("widgets.echoTile.iconScale", 1) + 0.5)
    holder.tile = Widgets.EchoTile(holder, { icon = K.UNKNOWN_ICON, width = size + TILE_PAD, size = size })
    holder.tile:EnableMouse(false)
    holder:EnableMouse(true)
    Widgets.Tip(holder, fill, "ANCHOR_RIGHT")
    holder:HookScript("OnEnter", starOn)
    holder:HookScript("OnLeave", starOff)
    return holder
end

function Widgets.ShowEcho(holder, spellId, quality, shade)
    if holder.spellId == spellId and holder.quality == quality and holder.shade == shade then return end
    holder.spellId, holder.quality, holder.shade = spellId, quality, shade
    local tile, light = holder.tile, shade or 1
    starOff(holder)
    tile:SetData({ icon = select(3, GetSpellInfo(spellId)) or K.UNKNOWN_ICON, quality = quality and quality + 1 or 0 })
    tile.icon:SetDesaturated(shade ~= nil)
    tile.icon:SetVertexColor(light, light, light)
end

function Widgets.EchoName(spellId, quality)
    local name = GetSpellInfo(spellId) or tostring(spellId)
    return quality and format("|cff%s%s|r", ns.QualityHex(quality) or "ffffff", name) or name
end

function Widgets.ViewScroll(parent, width, height)
    local scroll = EbonAPI.Bricks.create("scroll", parent)
    scroll:SetMode("VERTICAL")
    scroll:SetWidth(width)
    scroll:SetHeight(height)
    scroll:SetView(width, height)
    return scroll
end

function Widgets.BarRoom()
    return EbonAPI.Bricks.number("widgets.scroll.width", 8)
end

local Rows = {}
Rows.__index = Rows

local function newRow(list)
    local row = EbonAPI.Bricks.create("row", list.scroll.child)
    row:SetHeight(list.height)
    row:RegisterForClicks("LeftButtonUp")
    row.onClick = list.pick
    row.title = Widgets.Text(row, "normal", "text")
    row.title:SetPoint("LEFT", row, "LEFT", ROW_INSET, 0)
    row.info = Widgets.Text(row, "normal", "muted", "RIGHT")
    row.info:SetPoint("RIGHT", row, "RIGHT", -ROW_INSET, 0)
    return row
end

function Widgets.Rows(parent, width, height, onPick)
    local list = { height = height, rows = {} }
    function list.pick(row) onPick(row.value) end
    list.scroll = Widgets.ViewScroll(parent, width, 1)
    list.width = width
    return setmetatable(list, Rows)
end

function Rows:Set(items, most)
    local total = #items * self.height
    local seen = max(1, min(total, most))
    local scroll, width = self.scroll, total > most and self.width - Widgets.BarRoom() or self.width
    scroll:SetHeight(seen)
    scroll:SetView(self.width, seen)
    scroll:SetContentHeight(total)
    for i = 1, #items do
        local item, row = items[i], self.rows[i]
        if not row then
            row = ns.Lowered(newRow)(self)
            self.rows[i] = row
            Widgets.Put(row, scroll.child, 0, (i - 1) * self.height)
        end
        row.value = item.value
        row:SetWidth(width)
        row.info:SetText(item.info or "")
        row.title:SetWidth(width - 2 * ROW_INSET - row.info:GetStringWidth())
        row.title:SetHeight(select(2, row.title:GetFont()))
        row.title:SetText(item.text)
        row:SetSelected(item.selected == true)
        row:SetDisabledState(item.disabled == true)
        row:SetAlpha(item.disabled and EbonAPI.Bricks.value("widgets.disabledAlpha") or 1)
        row:Show()
    end
    for i = #items + 1, #self.rows do self.rows[i]:Hide() end
end

function Widgets.FormatScore(v)
    v = v or 0
    if v > -10 and v < 10 then return format("%.2f", v) end
    return format("%.0f", v)
end
