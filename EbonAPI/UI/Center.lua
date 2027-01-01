EbonAPI = EbonAPI or {}
EbonAPI.Center = {}

local Bricks, Cards, Center, Kit, L, Lib = EbonAPI.Bricks, EbonAPI.Cards, EbonAPI.Center, EbonAPI.Kit, EbonAPI.L, EbonAPI.Lib
local Palette, Problems, Tip, Window = EbonAPI.Palette, EbonAPI.Problems, EbonAPI.Tip, EbonAPI.Window

local api = setmetatable({ addonName = "EbonAPI" }, { __index = EbonAPI.Handle })

local pairs, ipairs, type, tostring = pairs, ipairs, type, tostring
local format, sub, gsub, match, date = string.format, string.sub, string.gsub, string.match, date
local ceil, floor, max, concat, sort = math.ceil, math.floor, math.max, table.concat, table.sort

local PAGE = "problems"
local ALL = "*"
local CURRENT = "current"
local SEP = "\031"
local UNCODED = "EBONAPI.UNCODED"
local CUT = 90
local PAD, GAP, SPLIT, LINE, ROW, SIGN = 9, 7, 12, 14, 23, 32
local COUNTS, CAPTION, INSET = 0.366, 19, 4
local COLUMNS = { { 108, "RIGHT" }, { 30, "RIGHT" }, { 66, "LEFT" } }
local CLASSES = { "refus", "rejet", "echec", "partiel", "panne", "bug", "reparation" }
local COLORS = { bug = "danger", echec = "danger", panne = "danger", partiel = "caution", reparation = "caution" }

Center.filter = { addon = ALL, class = ALL, version = CURRENT }
Center.current = nil
Center.details = false

local roots = {}

local function pick(count, one, many)
  return format(count == 1 and L[one] or L[many], count)
end

local function cut(text)
  if #text <= CUT then
    return text
  end

  return (gsub(sub(text, 1, CUT), "[\192-\255][\128-\191]*$", "")) .. "..."
end

local function className(class)
  return L["CENTER_CLASS_" .. string.upper(tostring(class))] or tostring(class)
end

local function factsText(facts)
  local keys = {}

  for key in pairs(facts or {}) do
    keys[#keys + 1] = tostring(key)
  end

  sort(keys)

  for index, key in ipairs(keys) do
    keys[index] = key .. "=" .. tostring(facts[key])
  end

  return concat(keys, ", ")
end

local function isCurrent(entry)
  local seen = entry.versions and entry.versions.addon
  local now = rawget(_G, "GetAddOnMetadata") and EbonAPI.ModuleLoader.versionOf(entry.addon)

  return seen == nil or now == nil or seen == now
end

function Center.entries()
  local journal = Problems.journal()
  local filter = Center.filter
  local list = {}

  if journal then
    for _, entry in pairs(journal.entries) do
      if Problems.option(entry.addon, "center")
        and (filter.addon == ALL or entry.addon == filter.addon)
        and (filter.class == ALL or entry.class == filter.class)
        and (filter.version ~= CURRENT or isCurrent(entry)) then
        list[#list + 1] = entry
      end
    end
  end

  sort(list, function(a, b)
    local x, y = a.last or 0, b.last or 0

    if a.addon ~= b.addon then
      return a.addon < b.addon
    end

    if x ~= y then
      return x > y
    end

    return Problems.keyOf(a) < Problems.keyOf(b)
  end)

  return list
end

function Center.copyAllText()
  local parts = {}

  for index, entry in ipairs(Center.entries()) do
    parts[index] = Problems.copyText(entry)
  end

  return concat(parts, "\n\n")
end

function Center.copy(text)
  api:Copy(text, L.CENTER_TITLE)
end

local function counters()
  local journal = Problems.journal()

  if not journal then
    return nil
  end

  local muted = Palette.code("muted")
  local refusals, rejects, foreign, uncoded = 0, 0, 0, 0
  local example, latest = nil, -1
  local lines, names = {}, {}

  for key, item in pairs(journal.refusals) do
    if Problems.option(Problems.addonOf(key), "center") then
      refusals = refusals + item.n
    end
  end

  for key, item in pairs(journal.rejects) do
    if Problems.option(Problems.addonOf(key), "center") then
      rejects = rejects + item.n

      if (item.last or 0) > latest then
        local addon, code = match(key, "^(.-)" .. SEP .. "(.-)" .. SEP)

        latest = item.last or 0
        example = format("%s %s %s", tostring(addon), tostring(code), factsText(item.example))
      end
    end
  end

  for _, entry in pairs(journal.entries) do
    if entry.code == UNCODED and Problems.option(entry.addon, "center") then
      uncoded = uncoded + 1
    end
  end

  for name, item in pairs(journal.foreign) do
    foreign = foreign + item.n
    names[#names + 1] = name
  end

  if refusals + rejects + foreign == 0 and not next(journal.entries) then
    return nil
  end

  sort(names)
  lines[1] = pick(refusals, "CENTER_REFUSALS_ONE", "CENTER_REFUSALS")
  lines[2] = pick(rejects, "CENTER_REJECTS_ONE", "CENTER_REJECTS")

  if example then
    lines[#lines + 1] = muted .. format(L.CENTER_REJECT_LAST, (gsub(cut(example), "|", "||"))) .. "|r"
  end

  lines[#lines + 1] = pick(foreign, "CENTER_FOREIGN_ONE", "CENTER_FOREIGN")

  for _, name in ipairs(names) do
    lines[#lines + 1] = format("%s%s: %d|r", muted, name, journal.foreign[name].n)
  end

  if uncoded > 0 then
    lines[#lines + 1] = pick(uncoded, "CENTER_UNCODED_ONE", "CENTER_UNCODED")
  end

  return concat(lines, "\n")
end

local FILTERS = {
  { "addon", "CENTER_FILTER_ADDON", function()
    local journal, seen, values = Problems.journal(), {}, {}

    for _, entry in pairs(journal and journal.entries or {}) do
      if not seen[entry.addon] and Problems.option(entry.addon, "center") then
        seen[entry.addon] = true
        values[#values + 1] = { value = entry.addon, text = entry.addon }
      end
    end

    sort(values, function(a, b) return a.text < b.text end)
    table.insert(values, 1, { value = ALL, text = L.CENTER_ALL })

    return values
  end },
  { "class", "CENTER_FILTER_CLASS", function()
    local values = { { value = ALL, text = L.CENTER_ALL } }

    for _, class in ipairs(CLASSES) do
      values[#values + 1] = { value = class, text = className(class) }
    end

    return values
  end },
  { "version", "CENTER_FILTER_VERSION", function()
    return { { value = CURRENT, text = L.CENTER_VERSION_CURRENT }, { value = ALL, text = L.CENTER_VERSION_ALL } }
  end },
}

local OPTIONS = {
  { "UI_DIAG_SHOWN", "UI_DIAG_SHOWN_HINT", function() return Problems.errorsShown() end, function(value)
    Problems.setErrorsShown(value)
    Center.refresh()
  end },
  { "UI_DIAG_ERRORS", "UI_DIAG_ERRORS_HINT", function() return Problems.networkShown() end, function(value) Problems.setNetworkShown(value) end },
  { "UI_DIAG_DEBUG", "UI_DIAG_DEBUG_HINT", function() return EbonAPI.Log.isDebug(nil) end, function(value) EbonAPI.Log.setDebug(nil, value) end },
}

local function sheetEntry()
  local current = Center.current
  local journal = current and Problems.journal()

  return journal and journal.entries[current.key]
end

local function stamp(time)
  return time and date("%Y-%m-%d %H:%M:%S", time) or "?"
end

local function detailsText(entry)
  local lines = { format("%s (%s)", tostring(entry.code), tostring(entry.class)) }

  if entry.facts and next(entry.facts) then
    lines[#lines + 1] = L.CENTER_SHEET_FACTS .. ": " .. factsText(entry.facts)
  end

  if entry.cause and entry.cause.facts and next(entry.cause.facts) then
    lines[#lines + 1] = tostring(entry.cause.code) .. ": " .. factsText(entry.cause.facts)
  end

  if entry.stack and entry.stack ~= "" then
    lines[#lines + 1] = L.CENTER_SHEET_STACK .. ":\n" .. tostring(entry.stack)
  end

  return (gsub(concat(lines, "\n"), "|", "||"))
end

local function bodyText(entry)
  local parts = {}

  if entry.cause then
    parts[#parts + 1] = format(L.CENTER_SHEET_CAUSE, Problems.text(entry.cause))
  end

  local origin = format(L.CENTER_SHEET_ORIGIN, tostring(entry.addon), tostring(EbonAPI.ModuleLoader.owns(entry.addon) and EbonAPI.version
    or entry.versions and entry.versions.addon or "?"))

  if entry.where then
    origin = origin .. "\n" .. format(L.CENTER_SHEET_WHERE, tostring(entry.where))
  end

  parts[#parts + 1] = origin

  local first, last = entry.first or entry.at, entry.last or entry.at

  if (entry.count or 1) == 1 then
    parts[#parts + 1] = format(L.CENTER_SHEET_ONCE, stamp(last))
  else
    parts[#parts + 1] = format(L.CENTER_SHEET_COUNT, entry.count, stamp(first), stamp(last))
  end

  if entry.neighbors and #entry.neighbors > 0 then
    local names = {}

    for index, name in ipairs(entry.neighbors) do
      names[index] = "  " .. tostring(name)
    end

    parts[#parts + 1] = L.CENTER_SHEET_NEIGHBORS .. ":\n" .. gsub(concat(names, "\n"), "|", "||")
  end

  return concat(parts, "\n")
end

local function write(parent, width, role, key)
  local text = Bricks.text(parent, role or "small", key)

  text:SetJustifyH("LEFT")
  text:SetSpacing(3)
  text:SetWidth(width)

  return text
end

local function tall(text)
  return ceil(text:GetHeight() or 0)
end

local function buildSheet(root, width)
  local box, room = Cards.box(root), width - PAD * 2
  local head, body = write(box, room - SIGN * 3 - GAP, "normal"), write(box, room)
  local dark = Bricks.frame(CreateFrame("Frame", nil, box), "flat", "bg", "borderDim")
  local trace = write(dark, room - PAD * 2)
  local close = CreateFrame("Button", nil, box, "UIPanelCloseButton")
  local copy = Cards.sign(box, "Copy", L.CENTER_SHEET_COPY, function() Center.copy(Problems.copyText(sheetEntry())) end)
  local eye = Cards.sign(box, "Eye", L.CENTER_SHEET_DETAILS, function()
    Center.details = not Center.details
    Center.refresh()
  end)

  box:SetPoint("TOPLEFT", root, "TOPLEFT", 0, 0)
  box:SetWidth(width)
  close:SetPoint("TOPRIGHT", box, "TOPRIGHT", -3, -3)
  close:SetScript("OnClick", function() Center.select() end)
  Tip.bind(close, Bricks.tipOf(function() return L.CENTER_SHEET_CLOSE end))
  copy:SetPoint("RIGHT", close, "LEFT", 0, 0)
  eye:SetPoint("RIGHT", copy, "LEFT", 0, 0)
  head:SetPoint("TOPLEFT", box, "TOPLEFT", PAD, -PAD)
  body:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -GAP)
  dark:SetPoint("TOPLEFT", body, "BOTTOMLEFT", 0, -GAP)
  dark:SetWidth(room)
  trace:SetPoint("TOPLEFT", dark, "TOPLEFT", PAD, -GAP)

  return function(y)
    local entry, open = sheetEntry(), Center.details

    Lib.setShown(box, entry)

    if not entry then
      return y
    end

    head:SetText(Problems.text(entry))
    Bricks.paint(head, "SetTextColor", COLORS[entry.class] or "text")
    body:SetText(bodyText(entry))
    trace:SetText(open and detailsText(entry) or "")
    dark:SetHeight(tall(trace) + GAP * 2)
    Lib.setShown(dark, open)
    eye:Set(open and "EyeShut" or "Eye", open and L.CENTER_SHEET_HIDE or L.CENTER_SHEET_DETAILS)
    box:SetHeight(tall(head) + tall(body) + PAD * 2 + GAP + (open and dark:GetHeight() + GAP or 0))

    return y + box:GetHeight() + GAP
  end
end

local function buildFilters(root, width)
  local counts, box, none = Cards.box(root), Cards.box(root), write(root, width, "small", "muted")
  local side, title = floor(width * COUNTS), Bricks.text(box, "normal", "heading")
  local text, room, selects = write(counts, side - PAD * 2), width - side - SPLIT, {}
  local clear = Cards.sign(box, "Broom", L.CENTER_CLEAR, function()
    api:Confirm(L.CENTER_CLEAR_CONFIRM, function()
      Problems.clear()
      Center.refresh()
    end)
  end)
  local copy = Cards.sign(box, "Copy", L.CENTER_COPY_ALL, function() Center.copy(Center.copyAllText()) end)

  none:SetJustifyH("CENTER")
  none:SetText(L.CENTER_NONE)
  text:SetPoint("TOPLEFT", counts, "TOPLEFT", PAD, -PAD)
  counts:SetWidth(side)
  box:SetWidth(room)
  title:SetPoint("BOTTOMLEFT", box, "TOPLEFT", 0, 3)
  title:SetText(L.CENTER_FILTERS)
  clear:SetPoint("RIGHT", box, "RIGHT", -GAP, -GAP)
  copy:SetPoint("RIGHT", clear, "LEFT", 0, 0)
  room = (room - PAD - GAP - SIGN * 2) / #FILTERS

  for index, each in ipairs(FILTERS) do
    local field = each[1]

    selects[index] = Kit.create(EbonAPI.name, "select", box, {
      width = room - SPLIT, text = L[each[2]], values = each[3],
      get = function() return Center.filter[field] end,
      onChange = function(_, value)
        Center.filter[field] = value
        Center.refresh()
      end,
    })
    selects[index]:SetPoint("LEFT", box, "LEFT", PAD + (index - 1) * room, 0)
  end

  return function(y)
    local found = counters()

    for _, frame in ipairs({ counts, box }) do Lib.setShown(frame, found) end

    Lib.setShown(none, not found)

    if not found then
      none:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -y - PAD)

      return y + PAD * 2 + LINE
    end

    text:SetText(found)

    for _, each in ipairs(selects) do each:Refresh() end

    y = y + CAPTION

    local high = max(tall(text) + PAD * 2, selects[1]:GetHeight() + PAD * 2)

    counts:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -y)
    box:SetPoint("TOPRIGHT", root, "TOPRIGHT", 0, -y)
    counts:SetHeight(high)
    box:SetHeight(high)

    return y + high + GAP
  end
end

local function shade(row)
  Lib.setShown(row.fill, row.over or Center.current and Center.current.key == row.key)
end

local function buildLists(root, width)
  local none = write(root, width, "small", "muted")
  local boxes = Cards.reel(function()
    local box = Cards.box(root)

    box:SetWidth(width)
    box.title = Bricks.text(box, "normal", "heading")
    box.title:SetPoint("BOTTOMLEFT", box, "TOPLEFT", 0, 3)

    return box
  end)
  local rows = Cards.reel(function()
    local row, right = CreateFrame("Button", nil, root), -PAD

    row:SetFrameLevel(root:GetFrameLevel() + 3)
    row:SetWidth(width - INSET * 2)
    row:SetHeight(ROW)
    row.fill = row:CreateTexture(nil, "BACKGROUND")
    row.fill:SetTexture(Bricks.media("solid"))
    row.fill:SetAllPoints(row)
    Bricks.paint(row.fill, "SetVertexColor", Bricks.value("kit.table.hover"))
    row.rule = Cards.rule(row, 0.35)

    for index, each in ipairs(COLUMNS) do
      row[index] = write(row, each[1])
      row[index]:SetJustifyH(each[2])
      row[index]:SetPoint("RIGHT", row, "RIGHT", right, 0)
      right = right - each[1] - GAP
    end

    row.text = write(row, width - INSET * 2 + right - PAD)
    row.text:SetHeight(LINE)
    row.text:SetPoint("LEFT", row, "LEFT", PAD, 0)
    row:SetScript("OnEnter", function(self)
      self.over = true
      shade(self)
    end)
    row:SetScript("OnLeave", function(self)
      self.over = false
      shade(self)
    end)
    row:SetScript("OnClick", function(self)
      PlaySound("igMainMenuOptionCheckBoxOn")
      Center.select(self.addon, self.key)
    end)

    return row
  end)

  none:SetJustifyH("CENTER")
  none:SetText(L.CENTER_EMPTY)

  return function(y)
    local list, journal, box = Center.entries(), Problems.journal(), nil

    boxes:Start()
    rows:Start()

    for _, entry in ipairs(list) do
      local first = not box or box.addon ~= entry.addon

      if first then
        y = y + CAPTION + (box and GAP or 0)
        box = boxes:Take()
        box.addon, box.lines = entry.addon, 0
        box.title:SetText(entry.addon)
        box:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -y)
        y = y + 2
      end

      local row = rows:Take()

      row.addon, row.key = entry.addon, Problems.keyOf(entry)
      row.text:SetText((gsub(Problems.text(entry), "%s+", " ")))
      Bricks.paint(row.text, "SetTextColor", COLORS[entry.class] or "text")
      row[1]:SetText(entry.last and date("%Y-%m-%d %H:%M", entry.last) or "?")
      row[2]:SetText("x" .. (entry.count or 1))
      row[3]:SetText(className(entry.class))
      row:SetPoint("TOPLEFT", root, "TOPLEFT", INSET, -y)
      Lib.setShown(row.rule, not first)
      shade(row)
      y = y + ROW
      box.lines = box.lines + 1
      box:SetHeight(box.lines * ROW + 4)
    end

    boxes:Finish()
    rows:Finish()

    local empty = #list == 0 and journal and next(journal.entries)

    Lib.setShown(none, empty)

    if empty then
      none:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -y - PAD)
      y = y + PAD * 2 + LINE
    end

    return y + PAD
  end
end

local function buildOptions(root, width)
  local foot, lines, left = CreateFrame("Frame", nil, root), {}, 0

  foot:SetWidth(width)
  Cards.rule(foot)

  for index, each in ipairs(OPTIONS) do
    local box = Kit.create(EbonAPI.name, "toggle", foot, {
      text = L[each[1]], get = each[3], onChange = function(_, value) each[4](value) end,
    })

    lines[index] = { box = box }
    left = max(left, box:GetWidth() + SPLIT * 2)
  end

  for index, each in ipairs(OPTIONS) do
    lines[index].note = write(foot, width - left, "small", "muted")
    lines[index].note:SetText(L[each[2]])
  end

  return function(y)
    local down = GAP

    foot:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -y)

    for _, line in ipairs(lines) do
      local high = max(line.box:GetHeight(), tall(line.note)) + 6

      line.box:Refresh()
      line.box:SetPoint("LEFT", foot, "TOPLEFT", 0, -down - high / 2)
      line.note:SetPoint("LEFT", foot, "TOPLEFT", left, -down - high / 2)
      down = down + high
    end

    lines[2].box:SetDisabledState(not Problems.errorsShown())
    foot:SetHeight(down)

    return y + down
  end
end

local function paint(root)
  local y = 0

  for _, part in ipairs(root.parts) do y = part(y) end

  root:SetHeight(y)
end

function Center.build(parent, width)
  local root = CreateFrame("Frame", nil, parent)

  root:SetWidth(width)
  root.parts = { buildSheet(root, width), buildFilters(root, width), buildLists(root, width), buildOptions(root, width) }
  roots[#roots + 1] = root
  root:SetScript("OnShow", paint)
  paint(root)

  return root
end

local function repaint()
  local seen = false

  for _, root in ipairs(roots) do
    if root:IsVisible() then
      paint(root)
      seen = true
    end
  end

  return seen
end

function Center.refresh()
  if repaint() then
    Window.refresh()
  end
end

function Center.select(addon, key)
  local current = Center.current

  Center.current = key and not (current and current.key == key) and { addon = addon, key = key } or nil
  Center.details = false
  repaint()
  Window.select("EbonAPI", PAGE)
end

function Center.request(addon, key)
  Center.details = false
  Center.current = key and { addon = addon, key = key } or nil

  if not key then
    Center.filter.addon = addon or ALL
  end
end

function Center.onOpen(_, addon, key)
  Center.request(addon, key)
  repaint()
  Window.open("EbonAPI", PAGE)
end

if Problems.opened then
  Center.request(Problems.opened.addon, Problems.opened.key)
end

EbonAPI:On("PROBLEM", Center.refresh)
EbonAPI:On("PROBLEM_CLOSED", Center.refresh)
EbonAPI:On("PROBLEM_OPEN", Center.onOpen)
