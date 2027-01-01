EbonAPI = EbonAPI or {}
EbonAPI.PerfPage = {}

local PerfPage = EbonAPI.PerfPage

local ceil, floor, max, min = math.ceil, math.floor, math.max, math.min
local format = string.format
local ipairs, pairs, pcall, setmetatable, type = ipairs, pairs, pcall, setmetatable, type

local OWNER = EbonAPI.name
local GAP, PAD, PANEL, TABLE, SPLIT, LINE = 7, 9, 280, 440, 12, 16
local MAP, CHART, FOOT, SIGN, BARS = 260, 150, 40, 32, 60
local PROGRESS, DATA = "perf.page.progress", "perf.page.data"
local VIEWS = {
  { "dashboard", "PERFPAGE_VIEW_DASHBOARD" }, { "map", "PERFPAGE_VIEW_MAP" }, { "freezes", "PERFPAGE_VIEW_FREEZES" },
}
local MAP_TABS = {
  { "cpu", "PERFPAGE_MAP_TAB_CPU" }, { "mem", "PERFPAGE_MAP_TAB_MEMORY" }, { "growth", "PERFPAGE_MAP_TAB_GROWTH" },
}

PerfPage.instances = setmetatable({}, { __mode = "k" })

local function S(key) return EbonAPI.Bricks.value(key) end

local function makeZone(root)
  local zone = CreateFrame("Frame", nil, root)
  zone.contentHeight = 0
  function zone:SetContentHeight(height)
    if self.contentHeight == height then return end
    self.contentHeight = height
    self:SetHeight(height)
    PerfPage.relayout(root)
  end
  return zone
end

function PerfPage.relayout(root)
  local state = root.perf
  local width, y = state.width, state.top
  local tileWidth = floor((width - GAP * (#state.tiles - 1)) / #state.tiles)
  local function place(frame, x, wide)
    frame:SetWidth(wide)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", root, "TOPLEFT", x, -y)
  end
  for index, tile in ipairs(state.tiles) do place(tile, (index - 1) * (tileWidth + GAP), tileWidth) end
  y = y + state.tiles[1]:GetHeight() + GAP
  local shown = state.detail and state.zones.detail or state.zones[state.view]
  for _, zone in pairs(state.zones) do
    place(zone, 0, width)
    EbonAPI.Lib.setShown(zone, zone == shown)
  end
  y = y + shown.contentHeight + GAP
  place(state.foot, 0, width)
  root:SetWidth(width)
  root:SetHeight(y + state.foot:GetHeight())
end

local function draw(root)
  for _, paint in ipairs(root.perf.paints) do paint() end
end

function PerfPage.setView(root, view)
  root.perf.view, root.perf.detail = view, nil
  draw(root)
  PerfPage.relayout(root)
end

local viewBuf = {}

function PerfPage.view(last)
  if type(last) ~= "table" then return nil end
  local fps, latency
  if type(GetFramerate) == "function" then fps = GetFramerate() end
  if type(GetNetStats) == "function" then
    local _, _, ping = GetNetStats()
    latency = ping
  end
  local profiling = last.profiling
  if profiling == nil then profiling = true end
  local view = viewBuf
  view.at = last.at
  view.window = last.duration or last.window
  view.profiling = profiling
  view.fps = fps
  view.latency = latency
  view.totals = last.totals
  view.rows = EbonAPI.PerfData.entryRows(last)
  view.unattributed = EbonAPI.PerfData.entryUnattributed(last)
  view.stats = last.stats
  view.freezes = EbonAPI.PerfData.entryFreezes(last)
  view.freezeInfo = last.fz
  view.pieceStats = EbonAPI.PerfData.entryPieceStats(last)
  view.functionTimes = EbonAPI.PerfData.entryFunctionTimes(last)
  return view
end

local function showPill(state)
  local pill = EbonAPI.PerfModel.pill(EbonAPI.Perf.status())
  state.pill:SetState(pill.level, pill.text)
end

function PerfPage.refresh(root)
  local state = root.perf
  local ok, live = pcall(EbonAPI.Perf.snapshot, EbonAPI.Perf.MEMORY_OPTS)
  state.snapshot = PerfPage.view(ok and live or nil)
  local items = EbonAPI.PerfModel.tiles(state.snapshot)
  for index, tile in ipairs(state.tiles) do tile:SetItem(items[index]) end
  showPill(state)
  draw(root)
  PerfPage.status(root)
end

local function runInfo()
  local ok, run = pcall(EbonAPI.Perf.run)
  return ok and type(run) == "table" and run or { state = "idle" }
end

local function active(run) return run.state == "running" or run.state == "scanning" end

function PerfPage.status(root)
  local state, L, run = root.perf, EbonAPI.L, runInfo()
  local clock, busy, text = EbonAPI.PerfData.clock, active(run), nil
  if not busy then
    state.stopping = false
    text = EbonAPI.PerfModel.runNote(EbonAPI.Perf.last())
  elseif run.state == "scanning" then
    text = L.PERFPAGE_RUN_SCANNING
  elseif state.stopping then
    text = L.PERFPAGE_RUN_STOPPING
  else
    text = format(L.PERFPAGE_RUN_PROGRESS, clock(run.elapsed or 0), clock(run.duration or 0))
  end
  if busy then state.scan = run.scan end
  state.text:SetText(text or "")
  state.run:Set(busy and "Stop" or "Play", busy and L.PERFPAGE_STOP_TIP or L.PERFPAGE_RUN_BUTTON)
  state.run:SetAlpha(busy and (state.stopping or run.state == "scanning") and 0.4 or 1)
  local height = max(FOOT, ceil(state.text:GetStringHeight() or 0) + PAD * 2)
  if state.foot:GetHeight() ~= height then
    state.foot:SetHeight(height)
    PerfPage.relayout(root)
  end
  return run
end

local function ask(text, accept)
  EbonAPI.Kit.openDialog({
    owner = OWNER, text = EbonAPI.L[text], accept = EbonAPI.L.UI_YES, cancel = EbonAPI.L.UI_NO, onAccept = accept,
  })
end

local function profilerOff() EbonAPI.Perf.disableProfiler() end

local function askRestore(run)
  if active(run) or not EbonAPI.Perf.restorePending() then
    PerfPage.asked = nil
    return
  end
  if PerfPage.asked then return end
  PerfPage.asked = true
  ask("PERFPAGE_PROFILER_RESTORE", profilerOff)
end

function PerfPage.progress()
  local run = nil
  for _, root in pairs(PerfPage.instances) do
    if root:IsVisible() then
      local state = root.perf
      local previous = state.runState
      run = PerfPage.status(root)
      state.runState = run.state
      if previous ~= nil and previous ~= run.state and not active(run) then PerfPage.refresh(root) else showPill(state) end
    end
  end
  if run then askRestore(run) else PerfPage.sync() end
end

function PerfPage.data()
  for _, root in pairs(PerfPage.instances) do
    if root:IsVisible() then
      local state = root.perf
      PerfPage.refresh(root)
      local totals = state.snapshot and state.snapshot.profiling and state.snapshot.totals
      table.remove(state.rates, 1)
      state.rates[BARS] = totals and totals.rate or 0
      state.chart:SetValues(state.rates)
    end
  end
end

function PerfPage.sync()
  local wanted = false
  for _, root in pairs(PerfPage.instances) do
    if root:IsVisible() then
      local run = PerfPage.status(root)
      root.perf.runState = run.state
      wanted = true
    end
  end
  if wanted then
    EbonAPI.Bus.tick(PROGRESS, 0.5, PerfPage.progress, OWNER)
    EbonAPI.Bus.tick(DATA, EbonAPI.Perf.LIMITS.liveEvery, PerfPage.data, OWNER)
    if not PerfPage.watching then
      PerfPage.watching = true
      EbonAPI.Perf.watch(true, OWNER)
    end
  else
    EbonAPI.Bus.untick(PROGRESS)
    EbonAPI.Bus.untick(DATA)
    if PerfPage.watching then
      PerfPage.watching = false
      EbonAPI.Perf.watch(false, OWNER)
    end
  end
end

function PerfPage.shown(root)
  PerfPage.sync()
  PerfPage.refresh(root)
  PerfPage.asked = nil
  askRestore(runInfo())
end

local function levelColor(row)
  return row.level and row.level ~= "ok" and S("widgets.pill." .. row.level) or nil
end

local function ownsFunction(row, owner)
  return owner == row.id or owner == row.title or EbonAPI.Perf.addonFolder(owner) == row.id
end

local function buildBoard(root, state)
  local Kit, Bricks, Cards, L = EbonAPI.Kit, EbonAPI.Bricks, EbonAPI.Cards, EbonAPI.L
  local model = EbonAPI.PerfModel
  local zone, side = state.zones.dashboard, min(PANEL, state.width - TABLE)
  local wide = side - PAD * 2
  local left, panel = Cards.box(zone), Cards.box(zone)
  local bars, lines, items = {}, {}, {}
  local columns = { { id = "title", text = L.PERFPAGE_COL_ADDON } }
  local grid, message, name
  panel:SetPoint("TOPRIGHT", zone, "TOPRIGHT", 0, 0)
  panel:SetWidth(side)
  left:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, 0)
  left:SetPoint("TOPRIGHT", panel, "TOPLEFT", -SPLIT, 0)
  local function write(y, style)
    local text = Bricks.text(panel, "small", style)
    text:SetJustifyH("LEFT")
    text:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, -y)
    text:SetWidth(wide)
    return text
  end
  local function moduleRow(index)
    local row = bars[index]
    if not row then
      row = { name = write(0, "text"), track = Kit.create(OWNER, "progress", panel, { width = floor(wide * 0.38), height = S("kit.table.bar.height") }), value = write(0, "text") }
      row.name:SetWidth(floor(wide * 0.43))
      row.value:SetJustifyH("RIGHT")
      row.track:SetPoint("LEFT", row.name, "RIGHT", GAP, 0)
      bars[index] = row
    end
    return row
  end
  local function functions(item, y)
    local list, used = state.snapshot and state.snapshot.functionTimes, 0
    local function add(style, text)
      used = used + 1
      lines[used] = lines[used] or write(0, style)
      Bricks.paint(lines[used], "SetTextColor", style)
      lines[used]:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, -(y + (used - 1) * LINE))
      lines[used]:SetText(text)
      lines[used]:Show()
    end
    for _, row in ipairs(list and item and model.members(item.row) or {}) do
      local first = true
      for _, fn in ipairs(list) do
        if ownsFunction(row, fn.owner) then
          if first then add("muted", row.title or row.id) end
          first = false
          local text = format("%s  %s  %s", fn.name, format(L.PERFPAGE_FREEZE_MS, format("%.1f", fn.ms)),
            format(L.PERFPAGE_PIECE_CALLS, fn.calls))
          if fn.inc then
            text = text .. "  " .. L.PERFPAGE_COST_WITH_CALLEES .. " " .. format(L.PERFPAGE_FREEZE_MS, format("%.1f", fn.inc))
          end
          if fn.replaced then text = text .. "  " .. L.PERFPAGE_FUNC_REPLACED end
          add("text", text)
        end
      end
    end
    for index = used + 1, #lines do lines[index]:Hide() end
    return y + used * LINE
  end
  local function detail()
    local item = items[state.selected]
    local list, column = {}, nil
    if item then list, column = model.modules(state.snapshot, item.row, grid.sortId) end
    name:SetText(item and item.title or "")
    local y = 103
    for index, entry in ipairs(list) do
      local row = moduleRow(index)
      row.name:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, -y)
      row.value:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, -y)
      row.name:SetText(entry.title)
      row.track:SetValue(entry.share, 1)
      row.value:SetText(column.show(entry[column.id]))
      for _, part in pairs(row) do part:Show() end
      y = y + LINE
    end
    for index = #list + 1, #bars do
      for _, part in pairs(bars[index]) do part:Hide() end
    end
    local height = max(functions(item, y) + PAD, grid:GetHeight() + PAD)
    left:SetHeight(height)
    panel:SetHeight(height)
    zone:SetContentHeight(height)
  end
  local function select(key)
    state.selected = key
    grid.selected = items[key]
    grid:kitDraw()
    detail()
  end
  local function refresh()
    if state.view ~= "dashboard" or state.detail then return end
    local rows, field, down = model.ranking(state.snapshot, state.sort, state.down)
    items = {}
    for _, item in ipairs(rows) do items[item.id] = item end
    grid.sortId, grid.sortDesc = field, down
    grid:SetHeight((max(#rows, 4) + 1) * S("kit.table.row") + 1)
    grid:SetRows(rows)
    EbonAPI.Lib.setShown(message, #rows == 0)
    select(items[state.selected] and state.selected or rows[1] and rows[1].id)
  end
  for _, column in ipairs(model.COLUMNS) do
    columns[#columns + 1] = {
      id = column.id, text = L[column.text], width = column.width, align = "RIGHT", format = column.show,
      color = column.id == "rate" and levelColor or nil,
    }
  end
  grid = Kit.create(OWNER, "table", left, {
    width = state.width - side - SPLIT - 6, columns = columns, rows = {}, onSelect = function(_, row) select(row.id) end,
    onActivate = function(_, row) PerfPage.openDetail(row.id, root) end,
  })
  grid:SetPoint("TOPLEFT", left, "TOPLEFT", 4, -4)
  grid:SetPoint("TOPRIGHT", left, "TOPRIGHT", -2, -4)
  function grid:SortBy(id)
    if self.sortId == id then state.down = not self.sortDesc else state.down = id ~= "title" end
    state.sort = id
    refresh()
  end
  write(PAD, "heading"):SetText(L.PERFPAGE_TILE_TIME_LABEL)
  state.chart = Kit.create(OWNER, "chart", panel, { width = wide, height = 54, gap = 1 })
  Bricks.unframe(state.chart):SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, -26)
  state.rates = {}
  for index = 1, BARS do state.rates[index] = 0 end
  state.chart:SetValues(state.rates)
  name = write(87, "heading")
  message = Bricks.text(left, "small", "muted")
  message:SetPoint("CENTER", left, "CENTER", 0, 0)
  message:SetText(L.PERFPAGE_EMPTY_NODATA)
  state.paints[#state.paints + 1] = refresh
end

function PerfPage.openDetail(key, root)
  root.perf.detail = key
  draw(root)
  PerfPage.relayout(root)
end

local function buildDetail(root, state)
  local Kit, Bricks, L = EbonAPI.Kit, EbonAPI.Bricks, EbonAPI.L
  local zone, rows = state.zones.detail, {}
  local back = EbonAPI.Cards.sign(zone, "Back", L.PERFPAGE_DETAIL_BACK, function()
    state.detail = nil
    draw(root)
    PerfPage.relayout(root)
  end)
  back:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, 0)
  local title = Bricks.text(zone, S("page.title.font"), "heading")
  title:SetPoint("LEFT", back, "RIGHT", GAP, 0)
  local axis = Bricks.text(zone, "small", "muted")
  axis:SetPoint("TOPLEFT", back, "BOTTOMLEFT", 0, -GAP)
  local stacked = Kit.create(OWNER, "stacked", zone, { width = state.width, height = CHART })
  Bricks.frame(stacked, "flat", "card", "borderDim")
  stacked:SetPoint("TOPLEFT", axis, "BOTTOMLEFT", 0, -GAP)
  local empty = Bricks.text(stacked, "small", "muted")
  empty:SetPoint("CENTER", stacked, "CENTER", 0, 0)
  empty:SetWidth(state.width - PAD * 4)
  empty:SetText(L.PERFPAGE_DETAIL_EMPTY)
  local function legendRow(index, width)
    local row = rows[index]
    if not row then
      row = { swatch = zone:CreateTexture(nil, "ARTWORK") }
      row.name = Bricks.text(zone, "small", "text")
      row.value = Bricks.text(zone, "small", "text")
      row.swatch:SetWidth(10)
      row.swatch:SetHeight(10)
      row.swatch:SetPoint("TOPLEFT", stacked, "BOTTOMLEFT", (index - 1) % 3 * (width + 26), -(GAP + floor((index - 1) / 3) * LINE))
      row.name:SetPoint("LEFT", row.swatch, "RIGHT", GAP, 0)
      row.value:SetPoint("RIGHT", row.swatch, "LEFT", width, 0)
      rows[index] = row
    end
    return row
  end
  state.paints[#state.paints + 1] = function()
    if not state.detail then return end
    local info = EbonAPI.PerfModel.detail(state.detail, state.snapshot)
    if not info then
      state.detail = nil
      PerfPage.relayout(root)
      return
    end
    local ok, history = pcall(EbonAPI.Perf.history)
    title:SetText(info.title)
    axis:SetText(format(L.PERFPAGE_DETAIL_AXIS, ok and type(history) == "table" and tonumber(history.step) or 5))
    stacked:SetSeries(info.data)
    EbonAPI.Lib.setShown(empty, #info.data.slices == 0)
    for index, entry in ipairs(info.legend) do
      local row = legendRow(index, floor((state.width - 52) / 3))
      local r, g, b = stacked:ColorOf(entry.colored and entry.module or nil)
      row.swatch:SetTexture(r, g, b, 1)
      row.name:SetText(entry.module .. (entry.folder and entry.folder ~= entry.module and (" (" .. entry.folder .. ")") or ""))
      row.value:SetText(entry.cpuText)
      for _, part in pairs(row) do part:Show() end
    end
    for index = #info.legend + 1, #rows do
      for _, part in pairs(rows[index]) do part:Hide() end
    end
    zone:SetContentHeight(back:GetHeight() + axis:GetHeight() + stacked:GetHeight() + GAP * 3 + ceil(#info.legend / 3) * LINE)
  end
end

local function buildMap(_, state)
  local Bricks, L = EbonAPI.Bricks, EbonAPI.L
  local zone, swatch, metric = state.zones.map, S("fonts.small.size"), MAP_TABS[1][1]
  local map = EbonAPI.Kit.create(OWNER, "treemap", zone, { width = state.width, height = MAP })
  local legend = Bricks.text(zone, "small", "muted")
  local function paint()
    if state.view ~= "map" then return end
    map:SetItems(EbonAPI.PerfModel.mapItems(state.snapshot, metric))
    for _, each in ipairs(MAP_TABS) do
      if each[1] == metric then legend:SetText(format(L.PERFPAGE_MAP_LEGEND, L[each[2]])) end
    end
    zone:SetContentHeight(22 + MAP + GAP * 2 + max(swatch, ceil(legend:GetStringHeight() or 0)))
  end
  local switch = EbonAPI.Cards.switch(zone, MAP_TABS, metric, function(id)
    metric = id
    paint()
  end)
  switch:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, 0)
  map:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, -(22 + GAP))
  for index, key in ipairs({ "accent.fill", "gray.low", "gray.high" }) do
    local mark = zone:CreateTexture(nil, "ARTWORK")
    mark:SetTexture(Bricks.media("solid"))
    Bricks.paint(mark, "SetVertexColor", S("widgets.map." .. key))
    mark:SetWidth(swatch)
    mark:SetHeight(swatch)
    mark:SetPoint("TOPLEFT", map, "BOTTOMLEFT", (index - 1) * (swatch + 4), -GAP)
  end
  legend:SetJustifyH("LEFT")
  legend:SetPoint("TOPLEFT", map, "BOTTOMLEFT", (swatch + 4) * 3, -GAP)
  legend:SetWidth(state.width - (swatch + 4) * 3)
  state.paints[#state.paints + 1] = paint
end

function PerfPage.arm(seconds, opts)
  local Perf = EbonAPI.Perf
  if Perf.enableProfiler(seconds, opts) then return true end
  PerfPage.waitingOpts = opts
  if not PerfPage.waiting then
    PerfPage.waiting = function()
      EbonAPI.Bus.off("PLAYER_REGEN_ENABLED", PerfPage.waiting, OWNER)
      PerfPage.waiting = nil
      local pending = Perf.run().pending
      if pending then Perf.enableProfiler(pending, PerfPage.waitingOpts) end
    end
    EbonAPI.Bus.on("PLAYER_REGEN_ENABLED", PerfPage.waiting, OWNER)
  end
  return false
end

local function startRun(state, seconds)
  local opts = { scan = state.scan }
  if EbonAPI.Perf.status().profiling then
    EbonAPI.Perf.begin(seconds, opts)
    PerfPage.sync()
    return
  end
  ask("PERFPAGE_PROFILER_ASK", function() PerfPage.arm(seconds, opts) end)
end

local function runMenu(state, anchor)
  local L = EbonAPI.L
  local items = { { title = true, text = L.PERFPAGE_RUN_BUTTON } }
  for _, seconds in ipairs(EbonAPI.PerfModel.durations) do
    items[#items + 1] = { text = format(L.PERFPAGE_RUN_MINUTES, seconds / 60), onClick = function() startRun(state, seconds) end }
  end
  items[#items + 1] = { separator = true }
  items[#items + 1] = {
    text = L.PERFPAGE_SCAN_LABEL, tip = L.PERFPAGE_SCAN_TIP, checked = state.scan,
    onClick = function()
      state.scan = not state.scan
      runMenu(state, anchor)
    end,
  }
  if EbonAPI.Perf.status().profiling then
    items[#items + 1] = { separator = true }
    items[#items + 1] = { text = L.PERFPAGE_PROFILER_OFF, onClick = function() ask("PERFPAGE_PROFILER_OFF_ASK", profilerOff) end }
  end
  EbonAPI.Kit.openMenu(OWNER, items, anchor)
end

local function buildFoot(root, state)
  local Bricks, L, sign = EbonAPI.Bricks, EbonAPI.L, EbonAPI.Cards.sign
  local foot = CreateFrame("Frame", nil, root)
  local function kb(value) return floor(value + 0.5) .. " " .. L.PERFPAGE_UNIT_KB end
  local function tell(text) EbonAPI.Kit.notify(OWNER, text) end
  foot:SetHeight(FOOT)
  EbonAPI.Cards.rule(foot)
  state.foot, state.text = foot, Bricks.text(foot, "small", "text")
  state.text:SetJustifyH("LEFT")
  state.text:SetPoint("LEFT", foot, "LEFT", 0, 0)
  state.text:SetWidth(state.width - (SIGN + GAP) * 3)
  state.run = sign(foot, "Play", L.PERFPAGE_RUN_BUTTON, function(self)
    if not active(runInfo()) then return runMenu(state, self) end
    if not state.stopping then EbonAPI.Perf.finish() end
    state.stopping = true
    PerfPage.status(root)
  end)
  state.run:SetPoint("RIGHT", foot, "RIGHT", 0, 0)
  local reset = sign(foot, "Reset", L.UI_PERF_RESET, function()
    EbonAPI.Perf.resetAll()
    tell(L.PERFPAGE_RESET_DONE)
    PerfPage.refresh(root)
  end)
  reset:SetPoint("RIGHT", state.run, "LEFT", -GAP, 0)
  sign(foot, "Broom", L.UI_PERF_GC, function()
    local before, after = EbonAPI.Perf.gcAll()
    before, after = before or 0, after or 0
    tell(format(L.PERFPAGE_GC_DONE, kb(before), kb(after), kb(after - before)))
  end):SetPoint("RIGHT", reset, "LEFT", -GAP, 0)
end

local FREEZE_KINDS = {
  handler = "PERFPAGE_PIECE_KIND_HANDLER",
  frame = "PERFPAGE_PIECE_KIND_FRAME",
  bus_event = "PERFPAGE_PIECE_KIND_EVENT",
  bus_tick = "PERFPAGE_PIECE_KIND_TIMER",
  hook = "PERFPAGE_PIECE_KIND_HOOK",
}

local FREEZE_PIECE_LINES = 5
local NO_ROWS = {}
local FREEZE_TOP_LINES = 3
local FREEZE_ADDON_NAMES = 3

local SUMMARY_BANDS = {
  "PERFPAGE_SUMMARY_BAND_1", "PERFPAGE_SUMMARY_BAND_2", "PERFPAGE_SUMMARY_BAND_3",
  "PERFPAGE_SUMMARY_BAND_4", "PERFPAGE_SUMMARY_BAND_5",
}

local PE_PIECE_LINES = 12
local PE_ADDON = "ProjectEbonhold"

local function findRow(rows, id)
  for _, row in ipairs(rows or NO_ROWS) do
    if row.id == id then return row end
    local found = findRow(row.children, id)
    if found then return found end
  end
  return nil
end

local function freezePiece(L, piece)
  local kind = FREEZE_KINDS[piece.kind]
  local label = piece.label
  local text
  if label == nil or label == "" then label = L.PERFPAGE_PIECE_UNKNOWN end
  text = format("%s  %s", label, format(L.PERFPAGE_FREEZE_MS, format("%.1f", piece.ms or 0)))
  if kind then text = L[kind] .. "  " .. text end
  if (piece.calls or 0) > 0 then text = text .. "  " .. format(L.PERFPAGE_PIECE_CALLS, piece.calls) end
  if piece.inc then
    text = text .. "  " .. L.PERFPAGE_COST_WITH_CALLEES .. " " .. format(L.PERFPAGE_FREEZE_MS, format("%.1f", piece.inc))
  end
  return text
end

local function buildFreezes(_, state)
  local Bricks, L = EbonAPI.Bricks, EbonAPI.L
  local zone = state.zones.freezes
  local ui = nil
  local drawn = nil
  local drawnStats = nil
  local function makeBlock()
    local block = EbonAPI.Cards.box(zone)
    block.head = Bricks.text(block, "small", "text")
    block.flags = Bricks.text(block, "small", "muted")
    block.flags:SetJustifyH("RIGHT")
    block.pieces = {}
    block.peLines = {}
    block.others = Bricks.text(block, "small", "muted")
    block.heap = Bricks.text(block, "small", "muted")
    block.events = Bricks.text(block, "small", "muted")
    block.scene = Bricks.text(block, "small", "muted")
    block.sheet = Bricks.text(block, "small", "muted")
    block.trap = Bricks.text(block, "small", "muted")
    block.outside = Bricks.text(block, "small", "muted")
    return block
  end
  local function pieceLine(block, index)
    local line = block.pieces[index]
    if not line then
      line = Bricks.text(block, "small", "text")
      block.pieces[index] = line
    end
    return line
  end
  local function peLine(index)
    ui.pe[index] = ui.pe[index] or Bricks.text(zone, "small", index == 1 and "muted" or "text")
    ui.pe[index]:ClearAllPoints()
    ui.pe[index]:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, -(index * LINE))
    ui.pe[index]:SetWidth(state.width)
    ui.pe[index]:SetJustifyH("LEFT")
    return ui.pe[index]
  end
  local function pieceBlock(stats, rows, first)
    local count = 0
    if type(stats) == "table" and #stats > 0 then
      local sum = 0
      for index = 1, #stats do sum = sum + (stats[index].net or 0) end
      local row = findRow(rows, PE_ADDON)
      local cpu = row and row.ms or 0
      local head = peLine(1)
      head:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, -(first * LINE))
      head:SetText(cpu > 0 and format(L.PERFPAGE_PE_HEAD, sum, cpu, sum / cpu * 100) or format(L.PERFPAGE_PE_HEAD_NOCPU, sum))
      head:Show()
      count = 1
      for index = 1, min(#stats, PE_PIECE_LINES) do
        local p = stats[index]
        local line = peLine(index + 1)
        line:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, -((first + index) * LINE))
        line:SetText(format("%s  %s  %s", p.label or L.PERFPAGE_PIECE_UNKNOWN, format(L.PERFPAGE_PIECE_CALLS, p.calls or 0),
          format(L.PERFPAGE_PE_LINE, p.total or 0, p.net or 0)))
        line:Show()
        count = count + 1
      end
    end
    for index = count + 1, #ui.pe do ui.pe[index]:Hide() end
    return count
  end
  local function passageBlock(first)
    local texts = {}
    local ok, entry = pcall(EbonAPI.Perf.last)
    if not ok then
      geterrorhandler()(entry)
      entry = nil
    end
    local info = EbonAPI.PerfModel.trapBlock(entry)
    if info then
      if info.title then
        texts[#texts + 1] = info.title
        for _, line in ipairs(info.lines) do texts[#texts + 1] = line end
        for _, caller in ipairs(info.callers) do texts[#texts + 1] = caller.text end
        if info.others then texts[#texts + 1] = info.others.text end
      end
      if #info.frames > 0 then
        texts[#texts + 1] = info.framesTitle
        for _, frame in ipairs(info.frames) do
          texts[#texts + 1] = format("%s  %s  %s  %s", frame.name or "", frame.addon or "", frame.msText,
            format(L.PERFPAGE_PIECE_CALLS, frame.calls or 0))
        end
      end
    end
    for index = 1, #texts do
      local line = ui.pass[index]
      if not line then
        line = Bricks.text(zone, "small", "text")
        line:SetJustifyH("LEFT")
        ui.pass[index] = line
      end
      line:ClearAllPoints()
      line:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, -((first + index) * LINE))
      line:SetWidth(state.width)
      line:SetText(texts[index])
      line:Show()
    end
    for index = #texts + 1, #ui.pass do ui.pass[index]:Hide() end
    return #texts
  end
  local function place(text, block, row)
    text:ClearAllPoints()
    text:SetPoint("TOPLEFT", block, "TOPLEFT", PAD, -(PAD + row * LINE))
    text:SetWidth(state.width - PAD * 2)
    text:SetJustifyH("LEFT")
  end
  local function fillBlock(block, gel, y)
    local pieces = 0
    local row = 0
    block:ClearAllPoints()
    block:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, -y)
    block:SetWidth(state.width)
    local d = gel.d or 0
    local t = floor(gel.t or 0)
    place(block.head, block, row)
    block.head:SetText(format("%02d:%02d  %s  %s %s (%.0f %%)", floor(t / 60), t % 60,
      format(L.PERFPAGE_FREEZE_MS, format("%.0f", d)), L.PERFPAGE_FREEZE_LUA,
      format(L.PERFPAGE_FREEZE_MS, format("%.0f", gel.lua or 0)), d > 0 and (gel.lua or 0) / d * 100 or 0))
    local sheet = EbonAPI.PerfModel.freezeSheet(gel)
    local flags = ""
    if gel.combat then flags = L.PERFPAGE_FREEZE_COMBAT end
    if gel.loading then
      flags = flags == "" and L.PERFPAGE_FREEZE_LOADING or (flags .. "  " .. L.PERFPAGE_FREEZE_LOADING)
    else
      local verdict = L[sheet.verdict]
      flags = flags == "" and verdict or (flags .. "  " .. verdict)
    end
    block.flags:ClearAllPoints()
    block.flags:SetPoint("TOPRIGHT", block, "TOPRIGHT", -PAD, -PAD)
    block.flags:SetText(flags)
    Bricks.paint(block.flags, "SetTextColor", d > 250 and "danger" or "caution")
    row = row + 1
    place(block.sheet, block, row)
    block.sheet:SetText(format("%s  %s   %s  %s", L.PERFPAGE_FREEZE_SCRIPTS,
      format(L.PERFPAGE_FREEZE_MS, format("%.0f", sheet.scripts)), L.PERFPAGE_FREEZE_CLIENT_ONLY,
      format(L.PERFPAGE_FREEZE_MS, format("%.0f", sheet.client))))
    row = row + 1
    if sheet.gsText or sheet.ppText then
      place(block.trap, block, row)
      block.trap:SetText(sheet.gsText and sheet.ppText and (sheet.gsText .. "   " .. sheet.ppText) or sheet.gsText or sheet.ppText)
      block.trap:Show()
      row = row + 1
    else
      block.trap:Hide()
    end
    if sheet.outside ~= nil then
      place(block.outside, block, row)
      block.outside:SetText(format("%s  %s", L.PERFPAGE_FREEZE_OUTSIDE, format(L.PERFPAGE_FREEZE_MS, format("%.0f", sheet.outside))))
      block.outside:Show()
      row = row + 1
    else
      block.outside:Hide()
    end
    local top = gel.top or NO_ROWS
    local inside = gel.inside or NO_ROWS
    for index = 1, min(#top, FREEZE_TOP_LINES) do
      pieces = pieces + 1
      local line = pieceLine(block, pieces)
      place(line, block, row)
      line:SetText(freezePiece(L, top[index]))
      line:Show()
      row = row + 1
    end
    for index = 1, #inside do
      if pieces >= FREEZE_PIECE_LINES then break end
      pieces = pieces + 1
      local line = pieceLine(block, pieces)
      place(line, block, row)
      line:SetText(freezePiece(L, inside[index]))
      line:Show()
      row = row + 1
    end
    for index = pieces + 1, #block.pieces do block.pieces[index]:Hide() end
    local kept = gel.pcs or NO_ROWS
    for index = 1, min(#kept, FREEZE_PIECE_LINES) do
      local line = block.peLines[index]
      if not line then
        line = Bricks.text(block, "small", "muted")
        block.peLines[index] = line
      end
      place(line, block, row)
      line:SetText(format("%s  %s  %s  %s", L.PERFPAGE_PE_FREEZE, kept[index].label,
        format(L.PERFPAGE_FREEZE_MS, format("%.1f", kept[index].net or 0)), format(L.PERFPAGE_PIECE_CALLS, kept[index].calls or 0)))
      line:Show()
      row = row + 1
    end
    for index = min(#kept, FREEZE_PIECE_LINES) + 1, #block.peLines do block.peLines[index]:Hide() end
    local names = ""
    for index = 1, min(#(gel.addons or NO_ROWS), FREEZE_ADDON_NAMES) do
      local addon = gel.addons[index]
      names = names .. "  " .. format("%s %s", addon.id, format(L.PERFPAGE_FREEZE_MS, format("%.0f", addon.ms or 0)))
    end
    place(block.others, block, row)
    block.others:SetText(format("%s  %s / %s%s", L.PERFPAGE_FREEZE_OTHERS,
      format(L.PERFPAGE_FREEZE_MS, format("%.0f", gel.addonsMs or 0)),
      format(L.PERFPAGE_FREEZE_MS, format("%.0f", gel.addonsWindow or 0)), names))
    row = row + 1
    place(block.heap, block, row)
    block.heap:SetText(format("%s  %.1f %s  %s  %s %s %s", L.PERFPAGE_FREEZE_HEAP, gel.hd or 0, L.PERFPAGE_UNIT_KB,
      L.PERFPAGE_FREEZE_CONTEXT, gel.zone or "", gel.wins or "", gel.page or ""))
    row = row + 1
    if gel.ev ~= nil then
      place(block.events, block, row)
      block.events:SetText(format("%s  %d  %s", L.PERFPAGE_FREEZE_EVENTS, gel.ev, gel.evTop or ""))
      block.events:Show()
      row = row + 1
    else
      block.events:Hide()
    end
    local scene = ""
    if gel.plates ~= nil then scene = format("%s  %d", L.PERFPAGE_FREEZE_PLATES, gel.plates) end
    if gel.raid ~= nil then
      scene = (scene == "" and "" or (scene .. "   ")) .. format("%s  %d", L.PERFPAGE_FREEZE_RAID, gel.raid)
    end
    if gel.fps ~= nil then
      scene = (scene == "" and "" or (scene .. "   ")) .. format("%s  %.1f", L.PERFPAGE_FREEZE_FPS, gel.fps)
    end
    if scene ~= "" then
      place(block.scene, block, row)
      block.scene:SetText(scene)
      block.scene:Show()
      row = row + 1
    else
      block.scene:Hide()
    end
    block:SetHeight(row * LINE + PAD * 2)
    return block:GetHeight() + GAP
  end
  local function summaryRows(csv, secs, title, row)
    if csv == nil then return row end
    row = row + 1
    ui.sum[row] = ui.sum[row] or Bricks.text(zone, "small", "muted")
    ui.sum[row]:ClearAllPoints()
    ui.sum[row]:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, -(row * LINE))
    ui.sum[row]:SetText(format(title, secs or 0))
    ui.sum[row]:Show()
    local items = {}
    for name, n in string.gmatch(csv, "([^,:]+):(%d+)") do
      items[#items + 1] = format(L.PERFPAGE_FREEZE_RATE, name, (secs or 0) > 0 and n / secs or n)
    end
    for first = 1, #items, 5 do
      row = row + 1
      ui.sum[row] = ui.sum[row] or Bricks.text(zone, "small", "text")
      ui.sum[row]:ClearAllPoints()
      ui.sum[row]:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, -(row * LINE))
      ui.sum[row]:SetWidth(state.width)
      ui.sum[row]:SetJustifyH("LEFT")
      ui.sum[row]:SetText(table.concat(items, "   ", first, min(first + 4, #items)))
      ui.sum[row]:Show()
    end
    return row
  end
  local function totalLine(row, text)
    ui.tot[row] = ui.tot[row] or Bricks.text(zone, "small", "text")
    ui.tot[row]:ClearAllPoints()
    ui.tot[row]:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, -(row * LINE))
    ui.tot[row]:SetWidth(state.width)
    ui.tot[row]:SetJustifyH("LEFT")
    ui.tot[row]:SetText(text)
    ui.tot[row]:Show()
  end
  local function sharePart(label, share)
    if share == nil then return "" end
    return format("   %s  %.0f %%", label, share * 100)
  end
  local function totalRows(all, first)
    local row = 0
    if type(all) == "table" then
      local summary = EbonAPI.PerfModel.freezeSummary(EbonAPI.PerfData.decodeFreezeAll(all))
      for _, group in ipairs(summary.groups) do
        row = row + 1
        totalLine(first + row, format("%s  %d %s  %s  %s%s%s", L[group.key], group.count, L.PERFPAGE_SUMMARY_COUNT,
          L.PERFPAGE_SUMMARY_TOTAL_MS, format(L.PERFPAGE_FREEZE_MS, format("%.0f", group.ms)),
          sharePart(L.PERFPAGE_SUMMARY_SCRIPTS_SHARE, group.scriptsShare),
          sharePart(L.PERFPAGE_SUMMARY_CLIENT_SHARE, group.clientShare)))
      end
      for index, band in ipairs(summary.bands) do
        row = row + 1
        totalLine(first + row, format("%s  %d %s", L[SUMMARY_BANDS[index]], band.count, L.PERFPAGE_SUMMARY_COUNT))
      end
      for _, extra in ipairs({ summary.gsText or false, summary.ppText or false }) do
        if extra then
          row = row + 1
          totalLine(first + row, extra)
        end
      end
    end
    for index = first + row + 1, #ui.tot do ui.tot[index]:Hide() end
    return row
  end
  local function paint()
    if state.view ~= "freezes" then return end
    if not ui then
      ui = { blocks = {}, sum = {}, tot = {}, pe = {}, pass = {} }
      ui.head = Bricks.text(zone, "small", "muted")
      ui.head:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, 0)
      ui.head:SetText(L.PERFPAGE_FREEZE_HEAD)
      ui.empty = Bricks.text(zone, "small", "muted")
      ui.empty:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, 0)
      ui.empty:SetWidth(state.width)
      ui.more = Bricks.text(zone, "small", "muted")
      ui.more:SetWidth(state.width)
    end
    local snapshot = state.snapshot
    if type(snapshot) ~= "table" or (drawn == (snapshot.freezes or NO_ROWS) and drawnStats == snapshot.pieceStats) then
      return
    end
    local list = snapshot.freezes or NO_ROWS
    local info = snapshot.freezeInfo or NO_ROWS
    drawn = list
    drawnStats = snapshot.pieceStats
    local y = LINE
    local last = summaryRows(info.evc, info.evcs, L.PERFPAGE_FREEZE_SUM_COMBAT, 0)
    last = summaryRows(info.evo, info.evos, L.PERFPAGE_FREEZE_SUM_OUT, last)
    for index = last + 1, #ui.sum do ui.sum[index]:Hide() end
    last = last + totalRows(info.all, last)
    local pieceLines = pieceBlock(snapshot.pieceStats, snapshot.rows, last + 1)
    last = last + pieceLines
    last = last + passageBlock(last)
    y = y + last * LINE
    if #list == 0 then
      ui.head:Hide()
      ui.empty:SetText(format(L.PERFPAGE_FREEZE_NONE, floor(info.th or 0)))
      ui.empty:Show()
    else
      ui.empty:Hide()
      ui.head:Show()
    end
    for index, gel in ipairs(list) do
      local block = ui.blocks[index]
      if not block then
        block = makeBlock()
        ui.blocks[index] = block
      end
      y = y + fillBlock(block, gel, y)
      block:Show()
    end
    for index = #list + 1, #ui.blocks do ui.blocks[index]:Hide() end
    local missing = (info.n or 0) - (info.kept or #list)
    if missing > 0 then
      ui.more:ClearAllPoints()
      ui.more:SetPoint("TOPLEFT", zone, "TOPLEFT", 0, -y)
      ui.more:SetText(format(L.PERFPAGE_FREEZE_MORE, missing))
      ui.more:Show()
      y = y + LINE
    else
      ui.more:Hide()
    end
    zone:SetContentHeight(y)
  end
  state.paints[#state.paints + 1] = paint
end

function PerfPage.build(parent, width)
  local Kit, model = EbonAPI.Kit, EbonAPI.PerfModel
  local root = CreateFrame("Frame", nil, parent)
  local head, top = EbonAPI.Pages.hold(root, 22)
  local pill = model.pill(EbonAPI.Perf.status())
  local state = { view = "dashboard", width = width, top = top, tiles = {}, zones = {}, paints = {}, scan = false }
  root.perf = state
  state.pill = Kit.create(OWNER, "pill", head, { level = pill.level, text = pill.text, tip = pill.tip })
  state.pill:SetPoint("RIGHT", head, "RIGHT", 0, 0)
  EbonAPI.Cards.switch(head, VIEWS, state.view, function(id) PerfPage.setView(root, id) end)
    :SetPoint("RIGHT", state.pill, "LEFT", -12, 0)
  for index, item in ipairs(model.tiles(nil)) do state.tiles[index] = Kit.create(OWNER, "tile", root, item) end
  for _, name in ipairs({ "dashboard", "map", "freezes", "detail" }) do state.zones[name] = makeZone(root) end
  buildFoot(root, state)
  buildBoard(root, state)
  buildDetail(root, state)
  buildFreezes(root, state)
  buildMap(root, state)
  PerfPage.instances[parent] = root
  root:SetScript("OnShow", PerfPage.shown)
  root:SetScript("OnHide", PerfPage.sync)
  PerfPage.relayout(root)
  if root:IsVisible() then PerfPage.shown(root) end
  return root
end
