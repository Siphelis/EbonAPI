EbonAPI = EbonAPI or {}
EbonAPI.PerfModel = {}

local PerfModel, L = EbonAPI.PerfModel, EbonAPI.L

local type, ipairs, pairs = type, ipairs, pairs
local format, gsub = string.format, string.gsub
local abs, max, min = math.abs, math.max, math.min
local insert = table.insert

local LIMITS = {
  kbPerMb = 1024,
  percentScale = 100,
  cpuWarn = 100,
  cpuBad = 300,
  memWarnKB = 153600,
  memBadKB = 307200,
  fpsWarn = 30,
  fpsBad = 15,
  places = { tileRate = 1, rate = 2, percent = 1, mem = 1, kb = 0, growth = 1, fps = 0, latency = 0 },
  separator = " · ",
  none = "\226\128\148",
  tipPieces = 5,
}

PerfModel.LIMITS = LIMITS

local num = EbonAPI.PerfData.num

local function decimal(value, places)
  return (gsub(format("%." .. places .. "f", value), "%.", L.NUMBER_DECIMAL))
end

local function dec(value, places)
  value = num(value)

  if value == nil then return LIMITS.none end

  return decimal(value, places)
end

local function memory(kb)
  kb = num(kb)

  if kb == nil then return LIMITS.none end

  if abs(kb) >= LIMITS.kbPerMb then return decimal(kb / LIMITS.kbPerMb, LIMITS.places.mem) .. " " .. L.PERFPAGE_UNIT_MB end

  return decimal(kb, LIMITS.places.kb) .. " " .. L.PERFPAGE_UNIT_KB
end

local function unit(value)
  return format("%s %s", value, L.PERFPAGE_UNIT_MS)
end

local function clamp(value)
  value = num(value)

  if value == nil then return nil end

  return max(0, min(1, value))
end

local function levelHigh(value, warn, bad)
  value = num(value)

  if value == nil then return nil end

  if value >= bad then return "bad" end

  if value >= warn then return "warn" end

  return "ok"
end

local function levelLow(value, warn, bad)
  value = num(value)

  if value == nil then return nil end

  if value < bad then return "bad" end

  if value < warn then return "warn" end

  return "ok"
end

local function tableOf(snapshot, key)
  local value = type(snapshot) == "table" and snapshot[key]

  return type(value) == "table" and value or {}
end

local function totalsOf(snapshot)
  return tableOf(snapshot, "totals")
end

local function rowsOf(snapshot)
  return tableOf(snapshot, "rows")
end

local function profiling(snapshot)
  return type(snapshot) == "table" and snapshot.profiling == true
end

function PerfModel.tiles(snapshot)
  local totals = totalsOf(snapshot)
  local on = profiling(snapshot)
  local places = LIMITS.places
  local rate, peak = on and num(totals.rate) or nil, on and num(totals.peak) or nil
  local uiKB, ownKB = num(totals.uiKB), num(totals.ownKB)
  local fps = type(snapshot) == "table" and num(snapshot.fps) or nil
  local latency = type(snapshot) == "table" and num(snapshot.latency) or nil
  local made

  for _, row in ipairs(rowsOf(snapshot)) do
    if num(row.growth) then made = (made or 0) + row.growth end
  end

  return {
    {
      label = L.PERFPAGE_TILE_CPU_LABEL,
      value = rate and unit(decimal(rate, places.tileRate)) or LIMITS.none,
      sub = format(L.PERFPAGE_TILE_CPU_SUB, dec(peak, places.tileRate)),
      level = levelHigh(rate, LIMITS.cpuWarn, LIMITS.cpuBad),
      tip = L.PERFPAGE_TILE_CPU_TIP,
    },
    {
      label = L.PERFPAGE_TILE_MEM_LABEL,
      value = memory(uiKB),
      sub = format(L.PERFPAGE_TILE_MEM_SUB, memory(ownKB)),
      level = levelHigh(uiKB, LIMITS.memWarnKB, LIMITS.memBadKB),
      tip = L.PERFPAGE_TILE_MEM_TIP,
    },
    {
      label = L.PERFPAGE_TILE_FPS_LABEL,
      value = dec(fps, places.fps),
      sub = format(L.PERFPAGE_TILE_FPS_SUB, dec(latency, places.latency)),
      level = levelLow(fps, LIMITS.fpsWarn, LIMITS.fpsBad),
      tip = L.PERFPAGE_TILE_FPS_TIP,
    },
    {
      label = L.PERFPAGE_TILE_ALLOC_LABEL,
      value = dec(made, places.growth) .. " " .. L.PERFPAGE_COL_KBS,
      sub = L.PERFPAGE_TILE_ALLOC_SUB,
      tip = L.PERFPAGE_TILE_ALLOC_TIP,
    },
  }
end

local function leaves(list, into)
  for _, row in ipairs(list) do
    if type(row.children) == "table" and #row.children > 0 then
      leaves(row.children, into)
    elseif row.kind ~= "others" and row.kind ~= "piece" then
      insert(into, row)
    end
  end

  return into
end

local METRICS = {
  cpu = function(row) return num(row.rate) end,
  mem = function(row) return num(row.memKB) end,
  growth = function(row) return num(row.growth) end,
}

local function mapTip(metric, row)
  local places = LIMITS.places

  if metric == "mem" then return format(L.PERFPAGE_MAP_TIP_MEMORY, memory(row.memKB)) end

  if metric == "growth" then return format(L.PERFPAGE_MAP_TIP_GROWTH, dec(row.growth, places.growth) .. " " .. L.PERFPAGE_COL_KBS) end

  local share = num(row.share)
  local text = format(L.PERFPAGE_MAP_TIP_CPU, dec(row.rate, places.rate),
    share and decimal(share * LIMITS.percentScale, places.percent) or LIMITS.none)

  if num(row.peak) then text = text .. LIMITS.separator .. format(L.PERFPAGE_MAP_TIP_PEAK, decimal(row.peak, places.rate)) end

  local lines = {}

  for _, piece in ipairs(type(row.pieces) == "table" and row.pieces or {}) do
    if #lines >= LIMITS.tipPieces then break end

    if piece.kind ~= "rest" then
      lines[#lines + 1] = (piece.label or "") .. LIMITS.separator .. dec(piece.rate, places.rate) .. " "
        .. L.PERFPAGE_UNIT_MS
    end
  end

  if #lines > 0 then text = text .. "\n" .. L.PERFPAGE_MAP_TIP_PIECES .. "\n" .. table.concat(lines, "\n") end

  return text
end

function PerfModel.mapItems(snapshot, metric)
  local read = METRICS[metric] or METRICS.cpu
  local kind = METRICS[metric] and metric or "cpu"
  local flat = leaves(rowsOf(snapshot), {})
  local top, items = 0, {}

  for _, row in ipairs(flat) do
    local value = max(0, read(row) or 0)

    if not row.own then top = max(top, value) end

    insert(items, { row = row, value = value })
  end

  local out = {}

  for _, entry in ipairs(items) do
    local row = entry.row
    local item = {
      id = row.id,
      label = row.title or row.id,
      value = entry.value,
      tone = row.own and "accent" or "gray",
      tip = mapTip(kind, row),
    }

    if not row.own then item.heat = top > 0 and clamp(entry.value / top) or 0 end

    insert(out, item)
  end

  return out
end

function PerfModel.pill(status)
  if type(status) == "table" and status.profiling == true then
    local clock = EbonAPI.PerfData.clock(status.elapsed) or EbonAPI.PerfData.clock(0)

    return { level = "ok", text = format(L.PERFPAGE_PILL_ON, clock), tip = L.PERFPAGE_PILL_TIP }
  end

  return { level = "warn", text = L.PERFPAGE_PILL_OFF, tip = L.PERFPAGE_PILL_TIP }
end

PerfModel.RANKING = { count = 11, modules = 8, detailSeries = 5, slices = 26 }

PerfModel.durations = { 60, 300, 900, 1800 }

local function text(key)
  return L[key] or key
end

local function historyOf(history)
  if type(history) == "table" then return history end

  local perf = EbonAPI.Perf

  if perf and type(perf.history) == "function" then
    local ok, value = pcall(perf.history)

    if ok and type(value) == "table" then return value end
  end

  return nil
end

local function rateText(value)
  return dec(value, LIMITS.places.rate)
end

PerfModel.COLUMNS = {
  { id = "rate", text = "PERFPAGE_UNIT_MS", width = 74, cpu = true, show = rateText },
  { id = "peak", text = "PERFPAGE_COL_PEAK", width = 74, cpu = true, show = rateText },
  { id = "memKB", text = "PERFPAGE_COL_MEM", width = 84, show = memory },
  { id = "growth", text = "PERFPAGE_COL_KBS", width = 66, show = function(value) return dec(value, LIMITS.places.growth) end },
}

local function figures(row, on)
  local out = {
    id = row.id, title = row.title or row.id, row = row,
    level = on and levelHigh(row.rate, LIMITS.cpuWarn, LIMITS.cpuBad) or nil,
  }

  for _, column in ipairs(PerfModel.COLUMNS) do
    if on or not column.cpu then out[column.id] = num(row[column.id]) end
  end

  return out
end

function PerfModel.ranking(snapshot, field, descending)
  local on, out = profiling(snapshot), {}

  if not field then field, descending = on and "rate" or "memKB", true end

  for _, row in ipairs(EbonAPI.PerfData.sort(rowsOf(snapshot), field, descending)) do
    if row.kind ~= "others" and #out < PerfModel.RANKING.count then insert(out, figures(row, on)) end
  end

  return out, field, descending
end

function PerfModel.members(row)
  return type(row.children) == "table" and #row.children > 0 and row.children or { row }
end

function PerfModel.modules(snapshot, row, field)
  local list, top, column = {}, 0, PerfModel.COLUMNS[1]

  for _, each in ipairs(PerfModel.COLUMNS) do
    if each.id == field then column = each end
  end

  for index, child in ipairs(PerfModel.members(row)) do
    list[index] = figures(child, profiling(snapshot))
    list[index].weight = abs(list[index][column.id] or 0)
    top = max(top, list[index].weight)
  end

  table.sort(list, function(a, b)
    if a.weight ~= b.weight then return a.weight > b.weight end

    return a.title < b.title
  end)

  for index = #list, PerfModel.RANKING.modules + 1, -1 do list[index] = nil end

  for _, each in ipairs(list) do each.share = top > 0 and each.weight / top or 0 end

  return list, column
end

local function findRow(list, key)
  for _, row in ipairs(list) do
    if row.id == key then return row end

    if type(row.children) == "table" then
      local found = findRow(row.children, key)

      if found then return found end
    end
  end
end

local function agoText(seconds)
  return format(text("PERFPAGE_DETAIL_AGO"), EbonAPI.PerfData.clock(seconds) or "0:00")
end

function PerfModel.detail(key, snapshot, history)
  local row = findRow(rowsOf(snapshot), key)

  if not row then return nil end

  history = historyOf(history)

  local cpu = history and type(history.cpu) == "table" and history.cpu or {}
  local step = history and num(history.step) or 5
  local members = {}

  for _, child in ipairs(PerfModel.members(row)) do
    insert(members, { folder = child.id, name = child.title or child.id, rate = num(child.rate) or 0 })
  end

  local function total(member)
    local sum = 0

    for _, value in ipairs(cpu[member.folder] or {}) do
      sum = sum + (num(value) or 0)
    end

    return sum
  end

  for _, member in ipairs(members) do
    member.sum = total(member)
  end

  table.sort(members, function(a, b)
    if (a.folder == key) ~= (b.folder == key) then return a.folder == key end

    if a.sum ~= b.sum then return a.sum > b.sum end

    return a.name < b.name
  end)

  local series, modules = PerfModel.RANKING.detailSeries, {}

  for index = 1, min(series, #members) do
    modules[index] = members[index].name
  end

  local count = history and num(history.count) or 0
  local first = max(1, count - PerfModel.RANKING.slices + 1)
  local slices, tips = {}, {}
  local unit = L.PERFPAGE_UNIT_MS

  for i = first, count do
    local slice, lines, sum, rest = {}, {}, 0, 0

    for index, member in ipairs(members) do
      local value = num(cpu[member.folder] and cpu[member.folder][i]) or 0

      if index <= series then
        insert(slice, { module = member.name, value = value })
        insert(lines, member.name .. LIMITS.separator .. dec(value, LIMITS.places.rate) .. " " .. unit)
      else
        rest = rest + value
      end

      sum = sum + value
    end

    if #members > series then
      insert(slice, { others = true, value = rest })
      insert(lines, text("PERFPAGE_DETAIL_OTHERS") .. LIMITS.separator .. dec(rest, LIMITS.places.rate) .. " " .. unit)
    end

    insert(slices, slice)
    insert(tips, { title = agoText((count - i) * step), body = table.concat(lines, "\n") })
  end

  local legend = {}

  for index, member in ipairs(members) do
    local series1 = cpu[member.folder]
    local last = series1 and num(series1[count]) or member.rate

    insert(legend, {
      module = member.name,
      folder = member.folder,
      cpu = last,
      cpuText = dec(last, LIMITS.places.rate) .. " " .. unit,
      colored = index <= series,
    })
  end

  return {
    key = key,
    title = row.title or row.id,
    data = {
      slices = slices,
      modules = modules,
      tips = tips,
      labels = #slices > 0 and { unit = unit, first = agoText((count - first) * step), last = text("PERFPAGE_DETAIL_NOW") }
        or nil,
    },
    legend = legend,
  }
end

local FREEZE_BANDS = { 150, 250, 500, 1000 }
local FREEZE_BITS = { 0, 1, 2 }
local FREEZE_GROUPS = {
  { key = "PERFPAGE_SUMMARY_OUT" },
  { key = "PERFPAGE_SUMMARY_COMBAT" },
  { key = "PERFPAGE_SUMMARY_LOADING" },
}

local function freezeVerdictKey(gel, clientMs)
  if gel.loading then return "PERFPAGE_FREEZE_LOADING" end

  if (gel.lua or 0) >= (gel.d or 0) / 2 then return "PERFPAGE_FREEZE_VERDICT_OWN" end

  if (gel.sc or 0) >= clientMs then return "PERFPAGE_FREEZE_VERDICT_LUA" end

  return "PERFPAGE_FREEZE_VERDICT_CLIENT"
end

local function gsText(ms, key)
  ms = num(ms)

  if ms == nil then return nil end

  return format(text(key), decimal(ms, 1))
end

local function ppText(count, key)
  count = num(count)

  if count == nil then return nil end

  return format(text(key), format("%d", count))
end

function PerfModel.freezeSheet(gel)
  local d, sc = num(gel.d) or 0, num(gel.sc) or 0
  local clientMs = max(0, d - sc)

  return {
    scripts = sc,
    client = clientMs,
    outside = num(gel.outside),
    gsMs = num(gel.gsMs),
    ppN = num(gel.ppN),
    gsText = gsText(gel.gsMs, "PERFPAGE_FREEZE_GSUB"),
    ppText = ppText(gel.ppN, "PERFPAGE_FREEZE_PRIMARY"),
    verdict = freezeVerdictKey(gel, clientMs),
  }
end

function PerfModel.freezeSummary(all)
  local groups = {}
  local bands = {}
  local n = min(all.n or 0, #(all.d or {}))
  local gsTenths, ppTotal = 0, 0

  for i, group in ipairs(FREEZE_GROUPS) do
    groups[i] = { key = group.key, count = 0, ms = 0, scripts = 0, client = 0 }
  end

  for i = 1, #FREEZE_BANDS + 1 do
    bands[i] = { from = FREEZE_BANDS[i - 1] or 100, to = FREEZE_BANDS[i], count = 0 }
  end

  for i = 1, n do
    local d = all.d[i] or 0
    local sc = min(d, all.sc and all.sc[i] or 0)
    local f = all.f and all.f[i] or 0
    local band = 1

    gsTenths = gsTenths + (num(all.gs and all.gs[i]) or 0)
    ppTotal = ppTotal + (num(all.pp and all.pp[i]) or 0)

    while band <= #FREEZE_BANDS and d >= FREEZE_BANDS[band] do band = band + 1 end

    bands[band].count = bands[band].count + 1

    for g = 1, #FREEZE_GROUPS do
      local bit = FREEZE_BITS[g]
      local hit
      if bit == 0 then hit = f == 0 else hit = f % (bit * 2) >= bit end

      if hit then
        local row = groups[g]

        row.count, row.ms = row.count + 1, row.ms + d
        row.scripts, row.client = row.scripts + sc, row.client + d - sc
      end
    end
  end

  for _, row in ipairs(groups) do
    if row.ms > 0 then row.scriptsShare, row.clientShare = row.scripts / row.ms, row.client / row.ms end
  end

  local gsMs = gsTenths / 10

  return {
    groups = groups,
    bands = bands,
    gsMs = gsMs,
    ppN = ppTotal,
    gsText = gsText(gsMs, "PERFPAGE_SUMMARY_GSUB"),
    ppText = ppText(ppTotal, "PERFPAGE_SUMMARY_PRIMARY"),
  }
end

local function bytesText(size)
  size = num(size)

  if size == nil then return LIMITS.none end

  return memory(size / 1024)
end

local function callerText(row)
  return format(
    text("PERFPAGE_TRAP_CALLER"),
    row.who or LIMITS.none,
    format("%d", row.n or 0),
    decimal(row.ms or 0, 2),
    decimal(row.max or 0, 2),
    bytesText(row.size),
    row.pat or LIMITS.none
  )
end

local function othersText(row)
  return format(
    text("PERFPAGE_TRAP_OTHERS"),
    format("%d", row.n or 0),
    decimal(row.ms or 0, 2),
    decimal(row.max or 0, 2),
    bytesText(row.size)
  )
end

function PerfModel.trapBlock(entry)
  if type(entry) ~= "table" then return nil end

  local data = EbonAPI.PerfData
  local report = data.decodeTrap(entry.gs)
  local frames = data.decodeFrames(entry.fc)
  local block = { callers = {}, frames = {}, framesTitle = text("PERFPAGE_FRAMES_TITLE") }

  for i, frame in ipairs(frames or {}) do
    block.frames[i] = {
      name = frame.name,
      addon = frame.addon,
      ms = frame.ms,
      calls = frame.calls,
      msText = format(text("PERFPAGE_FREEZE_MS"), decimal(num(frame.ms) or 0, 2)),
    }
  end

  if type(report) ~= "table" then return block end

  block.title = text("PERFPAGE_TRAP_TITLE")
  block.lines = {
    format(text("PERFPAGE_TRAP_PROF_CALLS"), format("%d", report.profCalls or 0), decimal(report.profMs or 0, 2)),
    format(text("PERFPAGE_TRAP_CAUGHT"), format("%d", report.calls or 0)),
    format(text("PERFPAGE_TRAP_CAUGHT_MS"), decimal(report.ms or 0, 2)),
    format(text("PERFPAGE_TRAP_MISSED"), format("%d", report.missN or 0), decimal(report.missMs or 0, 2)),
  }

  for i, row in ipairs(report.callers or {}) do
    block.callers[i] = {
      who = row.who,
      n = row.n,
      ms = row.ms,
      max = row.max,
      size = row.size,
      pat = row.pat,
      text = callerText(row),
    }
  end

  if report.others then block.others = { n = report.others.n, text = othersText(report.others) } end

  return block
end

function PerfModel.runNote(entry)
  if type(entry) ~= "table" then return nil end

  local parts = {}

  if entry.interrupted == true then
    parts[1] = entry.scanMissed == true and text("PERFPAGE_NO_FUNCTIONS") or text("PERFPAGE_RUN_INTERRUPTED")
  end

  local block = PerfModel.trapBlock(entry)

  if block and block.lines then
    for _, line in ipairs(block.lines) do parts[#parts + 1] = line end
  end

  if #parts == 0 then return nil end

  return table.concat(parts, "\n")
end
