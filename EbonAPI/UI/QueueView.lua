EbonAPI = EbonAPI or {}
EbonAPI.QueueView = {}

local QueueView = EbonAPI.QueueView
local Cards = EbonAPI.Cards
local Queue = EbonAPI.Queue
local Share = EbonAPI.Share
local Bus = EbonAPI.Bus
local Handle = EbonAPI.Handle
local Palette = EbonAPI.Palette
local Bricks = EbonAPI.Bricks
local Skins = EbonAPI.Skins
local Ambience = EbonAPI.QueueAmbience
local Lib = EbonAPI.Lib
local L = EbonAPI.L
local Format = EbonAPI.Format

local format, floor, ceil, min, max, concat = string.format, math.floor, math.ceil, math.min, math.max, table.concat
local ipairs, pairs, pcall, tostring = ipairs, pairs, pcall, tostring

local OWNER, TICK = "EbonAPI", "EbonAPI:queueview"
local WIDTH, BODY, GAP, PAD, LINE, HEAD = 1000, 270, 7, 8, 24, 22
local BARS, BIN, PITCH = 100, 3, 3
local CHART_WIDTH, CHART_HEIGHT, CHART_BOX, EDGE, RISE = 308, 60, 106, 2, 28
local RATE_SCALE = 50

local data = {
  snap = nil, rows = {}, lanes = {}, dests = {}, recent = {}, history = nil, fetch = nil, holders = {}, flights = {},
}

local root
local frozen, tab = false, "content"

local function round1(value)
  return floor((value or 0) * 10 + 0.5) / 10
end

local function kindLabel(kind)
  return L["QUEUEVIEW_KIND_" .. tostring(kind)] or tostring(kind)
end

local function heldLabel(held, seconds)
  if not held then return "" end

  return format(L["QUEUEVIEW_HELD_" .. held] or held, seconds or 0)
end

local function ago(value)
  return value and round1(value) or ""
end

local function report(err)
  if Lib and Lib.report then
    Lib.report(err, OWNER)
  end
end

local function lineTotal()
  local snap = data.snap

  if not snap then return "" end

  return format(L.QUEUEVIEW_LINE_TOTAL, Format.number(snap.total), Format.number(snap.capacity), Format.number(snap.whispers), Format.number(snap.channel), Format.number(snap.server), Format.number(snap.parts))
end

local function lineRate()
  local snap = data.snap

  if not snap then return "" end

  local r = snap.rate

  return format(L.QUEUEVIEW_LINE_RATE, r.in10, r.out10, r.in10 - r.out10, r.in60, r.out60, r.in60 - r.out60)
end

local function lineWait()
  local snap = data.snap

  if not snap then return "" end

  local r = snap.rate

  return format(L.QUEUEVIEW_LINE_WAIT, r.wait10, r.peak10, r.wait60, r.peak60)
end

local function lineOldest()
  local snap = data.snap

  if not snap then return "" end

  return format(L.QUEUEVIEW_LINE_OLDEST, snap.oldest, snap.drain, 1 / snap.interval)
end

local function linePace()
  local interval = Queue.SEND_INTERVAL
  local rate = 1 / interval

  return format(L.QUEUEVIEW_PACE, rate == floor(rate) and Format.number(rate) or format("%.1f", rate), Format.number(floor(interval * 1000 + 0.5)))
end

local function lineTotals()
  local snap = data.snap

  if not snap then return "" end

  return format(L.QUEUEVIEW_LINE_TOTALS, Format.number(snap.sent.whisper), Format.number(snap.sent.channel), Format.number(snap.sent.server),
    Format.number(snap.dropped.full), Format.number(snap.dropped.offline), Format.number(snap.dropped.failed))
end

local function lineFetch()
  local fetch = data.fetch

  if not fetch then return "" end

  return format(L.QUEUEVIEW_FETCH_LINE, Format.number(fetch.live), Format.number(fetch.window), Format.number(fetch.perPeer), Format.number(fetch.waiting), Format.number(fetch.delayed),
    Format.number(fetch.late), fetch.timeout)
end

local function buckets(list)
  local sum = 0

  for index = 1, #list do
    sum = sum + list[index]
  end

  if sum == 0 then return "" end

  local share = {}

  for index = 1, #list do
    share[index] = floor(list[index] * 100 / sum + 0.5)
  end

  return format(L.QUEUEVIEW_TIP_BUCKETS, share[1], share[2], share[3], share[4], share[5], share[6], share[7])
end

local function contentRows()
  local out = {}

  for index, row in ipairs(data.rows) do
    local parts = ""

    if row.parts and row.parts > 1 then
      parts = format("%s/%s", Format.number(row.left), Format.number(row.parts))
    end

    out[index] = {
      pos = row.pos, who = row.who, lane = row.lane, kind = kindLabel(row.kind), op = row.op, detail = row.detail,
      parts = parts, age = round1(row.age), eta = round1(row.eta), state = heldLabel(row.held, row.heldFor),
      tip = format("%s > %s: %s %s", row.lane, tostring(row.who), row.op, row.detail or ""),
    }
  end

  return out
end

local function recentRows()
  local out = {}

  for index, row in ipairs(data.recent) do
    out[index] = {
      ago = round1(row.ago), who = row.who, lane = row.lane, kind = kindLabel(row.kind), op = row.op,
      detail = row.detail, waited = round1(row.wait), result = row.ok and L.QUEUEVIEW_RESULT_OK or L.QUEUEVIEW_RESULT_FAILED,
    }
  end

  return out
end

local function destRows()
  local out = {}

  for index, row in ipairs(data.dests) do
    out[index] = {
      who = row.who, lane = row.lane, kind = kindLabel(row.kind), waiting = row.waiting, queued = row.queued,
      sent = row.sent, failed = row.failed, avg = round1(row.avg), max = round1(row.max), last = ago(row.last),
      state = heldLabel(row.held, row.heldFor),
    }
  end

  return out
end

local function laneRows()
  local out = {}

  for index, row in ipairs(data.lanes) do
    out[index] = {
      lane = row.lane, waiting = row.waiting, queued = row.queued, sent = row.sent, failed = row.failed,
      avg = round1(row.avg), max = round1(row.max), last = ago(row.last), tip = buckets(row.buckets),
    }
  end

  return out
end

local function holderRows()
  local out = {}

  for index, row in ipairs(data.holders) do
    out[index] = {
      peer = row.peer, inflight = row.inflight, keys = row.keys, answered = row.answered and L.QUEUEVIEW_YES or "",
      muted = row.muted and round1(row.muted) or "", slow = row.slow or "", limit = row.timeout,
      heard = ago(row.heard),
    }
  end

  return out
end

local function flightRows()
  local out = {}

  for index, row in ipairs(data.flights) do
    out[index] = {
      key = row.key, peer = row.peer, asked = row.queued and L.QUEUEVIEW_QUEUED or round1(row.age), limit = row.limit,
    }
  end

  return out
end

local function historyRows()
  local history = data.history
  local out = {}

  if not history then return out end

  for step = history.seconds, 1, -1 do
    out[#out + 1] = {
      time = step - history.seconds - 1, len = history.len[step], ins = history.ins[step], outs = history.outs[step],
      avg = round1(history.wait[step]), max = round1(history.peak[step]),
    }
  end

  return out
end

local SERIES = {
  { field = "len", mode = "max", title = "QUEUEVIEW_CHART_LEN" },
  { field = "ins", mode = "mean", title = "QUEUEVIEW_CHART_IN" },
  { field = "outs", mode = "mean", title = "QUEUEVIEW_CHART_OUT", follow = true },
}

local views = {}

local LADDER = { 1, 2, 3, 5, 7, 10, 15, 20, 25, 30, 40, 50, 60, 80, 100 }

local function followScale(serie, list)
  local need = 1 / Queue.SEND_INTERVAL

  for index = 1, list and #list or 0 do
    if list[index] > need then
      need = list[index]
    end
  end

  local want = need > LADDER[#LADDER] and ceil(need / 10) * 10 or LADDER[#LADDER]

  for _, step in ipairs(LADDER) do
    if step >= need - 0.001 then
      want = step

      break
    end
  end

  if not serie.scaled or want > serie.scaled or need < serie.scaled * 0.7 then
    serie.scaled = want
  end

  return serie.scaled
end

local function scaleOf(serie, list)
  if serie.field == "len" then return data.snap and data.snap.capacity or 500 end

  if serie.follow then
    if list then return followScale(serie, list) end

    return serie.scaled or max(1, ceil(1 / Queue.SEND_INTERVAL - 0.001))
  end

  return RATE_SCALE
end

local function scaleText(serie)
  if serie.field == "len" then return format("0-%s", Format.number(scaleOf(serie))) end

  return format("0-%s/s", Format.number(scaleOf(serie)))
end

local function seriesBars(serie, list)
  local history = data.history

  if not history or not history.last then return nil end

  local last, seconds = history.last, history.seconds
  local newest = floor((last - BIN) / BIN)
  local cells = history[serie.field]
  list = list or {}

  for index = 1, BARS do
    local bin = newest - BARS + index
    local sum, top = 0, 0

    for second = bin * BIN, bin * BIN + BIN - 1 do
      local step = second - last + seconds
      local value = step >= 1 and cells[step] or 0

      sum = sum + value

      if value > top then
        top = value
      end
    end

    list[index] = serie.mode == "max" and top or sum / BIN
  end

  return list, newest
end

local function seriesScale(serie)
  local history = data.history

  if not history or not history.last then return "" end

  local cells = history[serie.field]
  local last, seconds = history.last, history.seconds
  local top, current = 0, 0

  for second = (floor((last - BIN) / BIN) - BARS + 1) * BIN, last - 1 do
    local step = second - last + seconds
    local value = step >= 1 and cells[step] or 0

    if value > top then
      top = value
    end

    current = value
  end

  if serie.field == "len" and data.snap then
    current = data.snap.total
  end

  if serie.noteText and serie.noteTop == top and serie.noteCurrent == current then return serie.noteText end

  local function number(value)
    return serie.field == "len" and Format.number(value) or format("%.1f", value)
  end

  serie.noteTop, serie.noteCurrent = top, current
  serie.noteText = format(L.QUEUEVIEW_CHART_SCALE, number(top), number(current), BIN)

  return serie.noteText
end

local TIPS, TIP_SPACE = 4, 9

local function drawTips(view, over)
  table.sort(over, function(x, y)
    return x.value > y.value
  end)

  local used = 0
  local chosen = {}

  for _, spike in ipairs(over) do
    local clear = true

    for _, other in ipairs(chosen) do
      if math.abs(other.index - spike.index) < TIP_SPACE then
        clear = false
      end
    end

    if clear and used < TIPS then
      used = used + 1
      chosen[used] = spike
    end
  end

  for index = 1, TIPS do
    local tip = view.tips[index]

    if not tip then
      tip = Bricks.text(view.frame, "small", "danger")
      view.tips[index] = tip
    end

    local spike = chosen[index]

    if spike then
      tip:ClearAllPoints()
      tip:SetPoint("BOTTOM", view.frame, "BOTTOMLEFT", EDGE + (spike.index - 1) * PITCH + PITCH / 2,
        EDGE + spike.drawn + 1)
      tip:SetText(Format.number(spike.value))
      tip:Show()
    else
      tip:Hide()
    end
  end
end

local function drawSeries(view)
  local history = data.history

  if not history or not history.last then return end

  local newest = floor((history.last - BIN) / BIN)
  local list, rebuilt = view.list, false

  if not list or view.drawn ~= newest or view.dirty then
    list, rebuilt = seriesBars(view.serie, list or {}), true
    view.list = list
  end

  local top = scaleOf(view.serie, list)

  if not rebuilt and view.scale == top then return end

  if view.dirty then
    view.heights, view.colors = {}, {}
  end

  view.drawn, view.dirty, view.scale = newest, false, top

  local frame = view.frame
  local ceiling = view.serie.follow and math.huge or top
  local height = CHART_HEIGHT - EDGE * 2
  local over = {}
  local normal = Skins.value("kit.chart.color") or "accent"
  local heights, colors = view.heights, view.colors

  view.label:SetText(scaleText(view.serie))

  for index = 1, BARS do
    local bar = view.bars[index]

    if not bar then
      bar = frame:CreateTexture(nil, "ARTWORK")
      bar:SetTexture(Bricks.media("solid"))
      bar:SetWidth(PITCH - 1)
      bar:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", EDGE + (index - 1) * PITCH, EDGE)
      view.bars[index] = bar
    end

    local value = list[index]
    local color = value > ceiling and "danger" or normal

    if colors[index] ~= color then
      Palette.paint(bar, "SetVertexColor", color)
      colors[index] = color
    end

    local shown = value > 0 and min(height * value / top, value > ceiling and height + RISE or height) or 0
    local want = max(1, shown)

    if heights[index] ~= want then
      bar:SetHeight(want)

      if not heights[index] then
        bar:Show()
      end

      heights[index] = want
    end

    if value > ceiling then
      over[#over + 1] = { index = index, value = value, drawn = shown }
    end
  end

  drawTips(view, over)
end

local function invalidate()
  for _, view in ipairs(views) do
    view.dirty = true
  end
end

local parts, pages = {}, {}
local focus, picked

local function guard(fn, ...)
  local ok, err = pcall(fn, ...)

  if not ok then
    report(err)
  end

  return ok
end

local function collect()
  data.snap, data.rows, data.lanes, data.dests = Queue.view()
  data.history = Queue.history(360)

  if Share and Share.view then
    data.fetch, data.holders, data.flights = Share.view()
  end
end

local PAINT = {
  content = { { "groups", function(piece) piece:SetRows(data.rows, data.snap) end } },
  recent = { { "activity", function(piece) piece:SetDests(data.dests) end } },
  people = { { "people", function(piece) piece:SetDests(data.dests) end } },
  lanes = { { "lanes", function(piece) piece:SetLanes(data.lanes) end } },
  fetch = {
    { "fetch", function(piece) piece:SetFetch(data.fetch, data.holders, data.flights) end },
    { "holders", function(piece) piece:SetHolders(data.holders) end },
  },
  history = { { "history", function(piece) piece:SetHistory(Queue.history(300)) end } },
}

local function refreshTab()
  for _, source in ipairs(PAINT[tab]) do
    local piece = parts[source[1]]

    if piece then
      guard(source[2], piece)
    end
  end
end

local function refreshAll()
  if parts.cells then
    guard(parts.cells.SetRows, parts.cells, data.rows, data.snap)
  end

  if parts.band then
    guard(parts.band.Refresh, parts.band, data.snap)
  end

  for _, view in ipairs(views) do
    guard(drawSeries, view)
    view.note:SetText(seriesScale(view.serie))
  end

  refreshTab()
end

local function dump()
  local out = {}
  local function add(text)
    out[#out + 1] = text
  end

  collect()
  data.recent = Queue.recent(150)
  add(lineTotal())
  add(lineRate())
  add(lineWait())
  add(lineOldest())
  add(linePace())
  add(lineTotals())
  add("")
  add(L.QUEUEVIEW_TAB_CONTENT)

  for _, row in ipairs(contentRows()) do
    add(format("%s | %s | %s | %s | %s | %s | %s | %s | %s | %s", Format.number(row.pos), tostring(row.who), row.lane, row.kind,
      row.op, row.detail or "", row.parts, row.age, row.eta, row.state))
  end

  add("")
  add(L.QUEUEVIEW_TAB_RECENT)

  for _, row in ipairs(recentRows()) do
    add(format("%s | %s | %s | %s | %s | %s | %s", row.ago, tostring(row.who), row.lane, row.kind, row.op,
      row.detail or "", row.waited .. " " .. row.result))
  end

  add("")
  add(L.QUEUEVIEW_TAB_PEOPLE)

  for _, row in ipairs(destRows()) do
    add(format("%s | %s | %s | waiting %s queued %s sent %s failed %s mean %s max %s last %s %s", tostring(row.who),
      row.lane, row.kind, Format.number(row.waiting), Format.number(row.queued), Format.number(row.sent), Format.number(row.failed), row.avg, row.max, row.last, row.state))
  end

  add("")
  add(L.QUEUEVIEW_TAB_LANES)

  for _, row in ipairs(laneRows()) do
    add(format("%s | waiting %s queued %s sent %s failed %s mean %s max %s last %s | %s", row.lane, Format.number(row.waiting),
      Format.number(row.queued), Format.number(row.sent), Format.number(row.failed), row.avg, row.max, row.last, row.tip))
  end

  add("")
  add(L.QUEUEVIEW_TAB_FETCH)
  add(lineFetch())

  for _, row in ipairs(holderRows()) do
    add(format("%s | in flight %s keys %s answered %s muted %s slow %s limit %s heard %s", tostring(row.peer),
      Format.number(row.inflight), Format.number(row.keys), Format.number(row.answered), Format.number(row.muted), Format.number(row.slow), row.limit, Format.number(row.heard)))
  end

  for _, row in ipairs(flightRows()) do
    add(format("%s | %s | asked %s limit %s", row.key, tostring(row.peer), Format.number(row.asked), row.limit))
  end

  add("")
  add(L.QUEUEVIEW_TAB_HISTORY)

  for _, row in ipairs(historyRows()) do
    add(format("%s s | length %s in %s out %s mean %s max %s", row.time, Format.number(row.len), Format.number(row.ins), Format.number(row.outs), row.avg, Format.number(row.max)))
  end

  return concat(out, "\n")
end

local function feedAmbience()
  local sent = Queue.sent

  Ambience.feed(sent.server + sent.channel + sent.whisper, Share and Share.received or 0, data.snap and data.snap.parts and data.snap.parts > 0)
end

local function tick()
  if frozen then return end

  guard(function()
    collect()
    feedAmbience()
    refreshAll()
  end)
end

local function link(fid, who)
  if parts.cells then
    guard(parts.cells.SetHover, parts.cells, fid, who)
  end
end

local function setFocus(who)
  focus = who

  if parts.cells then
    guard(parts.cells.SetFocus, parts.cells, who)
  end
end

local function pick(who)
  picked = true

  if parts.cells and parts.cells.GetFocus then
    focus = parts.cells:GetFocus()
  end

  if who == nil or focus == who then
    setFocus(nil)

    return
  end

  setFocus(who)

  QueueView.select("content")

  if parts.groups then
    guard(parts.groups.Open, parts.groups, who, true)
  end
end

local function lightOn(info)
  if info and parts.groups then
    guard(parts.groups.Highlight, parts.groups, info.who, info.fid)
  end
end

local function lightOff()
  if parts.groups then
    guard(parts.groups.Highlight, parts.groups, nil)
  end
end

local function place(piece, frame)
  local target = piece.Frame and piece:Frame() or piece

  target:ClearAllPoints()
  target:SetAllPoints(frame)
end

local function whoOptions(onLane)
  return {
    width = WIDTH - 2 * PAD, height = BODY, onEnter = function(who) link(nil, who) end,
    onLeave = function() link(nil, nil) end, onLane = onLane,
  }
end

local function make(name, builder)
  local ok, result = pcall(builder)

  if ok then
    parts[name] = result
  else
    report(result)
  end
end

local TABS = {
  { "content", "QUEUEVIEW_TAB_CONTENT" }, { "recent", "QUEUEVIEW_TAB_RECENT" }, { "people", "QUEUEVIEW_TAB_PEOPLE" },
  { "lanes", "QUEUEVIEW_TAB_LANES" }, { "fetch", "QUEUEVIEW_TAB_FETCH" }, { "history", "QUEUEVIEW_TAB_HISTORY" },
}

local function chartOf(parent, serie, index, top)
  local box, wide = Cards.box(parent), (WIDTH - 2 * GAP) / 3
  local frame = CreateFrame("Frame", nil, box)
  local title, note = Bricks.text(box, "normal", "heading"), Bricks.text(box, "small", "muted")
  local label, rule = Bricks.text(frame, "small", "muted"), Cards.picture(frame, "ARTWORK", 1, Bricks.media("solid"))

  box:SetWidth(wide)
  box:SetHeight(CHART_BOX)
  box:SetPoint("TOPLEFT", parent, "TOPLEFT", (index - 1) * (wide + GAP), -top)
  title:SetText(L[serie.title])
  title:SetPoint("LEFT", box, "TOPLEFT", 10, -20)
  note:SetJustifyH("RIGHT")
  note:SetPoint("LEFT", title, "RIGHT", 8, 0)
  note:SetPoint("RIGHT", box, "TOPRIGHT", -10, -20)
  frame:SetWidth(CHART_WIDTH)
  frame:SetHeight(CHART_HEIGHT)
  frame:SetPoint("BOTTOM", box, "BOTTOM", 0, 8)
  label:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
  rule:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
  rule:SetWidth(CHART_WIDTH)
  Palette.paint(rule, "SetVertexColor", "borderDim")
  views[index] = {
    serie = serie, frame = frame, label = label, note = note, bars = {}, tips = {}, heights = {}, colors = {}, dirty = true,
  }
end

local function start()
  Ambience.show(EbonAPI.Window.frame())
  invalidate()
  collect()
  feedAmbience()
  refreshAll()
  Bus.tick(TICK, 1, tick)
end

local function stop()
  Bus.untick(TICK)
  Ambience.hide()
end

local function signsOf(line)
  local copy = Cards.sign(line, "Copy", L.QUEUEVIEW_COPY, function() Handle.Copy(nil, dump(), L.QUEUEVIEW_TITLE) end)
  local reset = Cards.sign(line, "Reset", L.QUEUEVIEW_RESET, function()
    Queue.resetStats()
    invalidate()
    collect()
    refreshAll()
  end)

  parts.pause = Cards.sign(line, "Pause", L.QUEUEVIEW_FREEZE, function() QueueView.freeze(not frozen) end)

  for index, sign in ipairs({ parts.pause, reset, copy }) do sign:SetPoint("RIGHT", line, "RIGHT", 40 - 40 * index, 0) end
end

local function onLane(lane)
  if parts.cells then
    guard(parts.cells.SetLane, parts.cells, lane)
  end
end

local function fillPages()
  local size = { width = WIDTH - 2 * PAD, height = BODY }
  local slot = CreateFrame("Frame", nil, pages.fetch)

  make("groups", function()
    local groups = EbonAPI.QueueGroups.build(pages.content, {
      width = size.width, height = BODY, onEnter = function(who, fid) link(fid, who) end,
      onLeave = function() link(nil, nil) end,
    })

    place(groups, pages.content)

    return groups
  end)
  make("activity", function()
    local activity = EbonAPI.QueueStrips.activity(pages.recent, whoOptions(onLane))

    place(activity, pages.recent)

    return activity
  end)
  make("people", function()
    local registry = EbonAPI.QueueTable.people(pages.people, whoOptions(onLane))

    place(registry, pages.people)

    return registry
  end)
  make("lanes", function() return EbonAPI.QueueCards.lanes(pages.lanes, size) end)
  make("fetch", function()
    return EbonAPI.QueueCards.fetch(pages.fetch, { width = size.width, height = BODY, holdersSlot = slot })
  end)
  make("holders", function()
    local options = whoOptions()

    options.width, options.height = 0, 0

    local holders = EbonAPI.QueueTable.holders(slot, options)

    place(holders, slot)

    return holders
  end)
  make("history", function() return EbonAPI.QueueStrips.history(pages.history, size) end)
end

function QueueView.build(parent, width)
  if root then return root end

  root = CreateFrame("Frame", nil, parent)

  local sheet, line = CreateFrame("Frame", nil, root), nil
  local head, top = EbonAPI.Pages.hold(root, HEAD)
  local scale, left = min(1, width / WIDTH), EbonAPI.QueueCells.WIDTH + GAP

  make("legend", function()
    local legend = EbonAPI.QueueCells.legend(head)

    legend:SetPoint("RIGHT", head, "RIGHT", 0, 0)

    return legend
  end)
  make("cells", function()
    local cells = EbonAPI.QueueCells.build(sheet, {
      capacity = 500, onEnter = lightOn, onLeave = lightOff, onPick = pick,
    })

    cells:SetPoint("TOPLEFT", sheet, "TOPLEFT", 0, 0)
    cells.zone:HookScript("OnMouseUp", function()
      if not picked then
        setFocus(nil)
      end

      picked = nil
    end)

    return cells
  end)

  local y = parts.cells:GetHeight()

  make("band", function()
    local band = EbonAPI.QueueBand.build(sheet, {})

    band.frame:SetPoint("TOPLEFT", sheet, "TOPLEFT", left, 0)
    band:SetWidth(WIDTH - left)
    band:SetHeight(y)

    return band
  end)
  y = y + GAP

  for index, serie in ipairs(SERIES) do chartOf(sheet, serie, index, y) end

  y = y + CHART_BOX + GAP
  line = CreateFrame("Frame", nil, sheet)
  line:SetPoint("TOPLEFT", sheet, "TOPLEFT", 1, -y)
  line:SetWidth(WIDTH - 1)
  line:SetHeight(LINE)
  parts.tabs = Cards.switch(line, TABS, tab, QueueView.select)
  parts.tabs:SetPoint("LEFT", line, "LEFT", 0, 0)
  signsOf(line)
  y = y + LINE + GAP

  local box = Cards.box(sheet)

  box:SetPoint("TOPLEFT", sheet, "TOPLEFT", 0, -y)
  box:SetWidth(WIDTH)
  box:SetHeight(BODY + 2 * PAD)
  y = y + BODY + 2 * PAD

  for _, each in ipairs(TABS) do
    local page = CreateFrame("Frame", nil, box)

    page:SetPoint("TOPLEFT", box, "TOPLEFT", PAD, -PAD)
    page:SetWidth(WIDTH - 2 * PAD)
    page:SetHeight(BODY)
    pages[each[1]] = page
  end

  fillPages()
  QueueView.select(tab)
  sheet:SetScale(scale)
  sheet:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -top / scale)
  sheet:SetWidth(WIDTH)
  sheet:SetHeight(y)
  root:SetWidth(width)
  root:SetHeight(y * scale + top)
  root:SetScript("OnShow", start)
  root:SetScript("OnHide", stop)

  if root:IsVisible() then start() end

  EbonAPI.Window.frame():HookScript("OnSizeChanged", Ambience.resize)

  return root
end

function QueueView.select(id)
  if not root or not PAINT[id] then return end

  tab = id
  parts.tabs:SetValue(id)

  for name, page in pairs(pages) do Lib.setShown(page, name == id) end

  if data.snap then refreshTab() end
end

function QueueView.freeze(state)
  frozen = state and true or false

  if parts.pause then parts.pause:Set(frozen and "Play" or "Pause", frozen and L.QUEUEVIEW_UNFREEZE or L.QUEUEVIEW_FREEZE) end
end
