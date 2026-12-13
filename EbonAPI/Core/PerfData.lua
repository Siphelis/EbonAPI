EbonAPI = EbonAPI or {}
EbonAPI.PerfData = {}
local PerfData = EbonAPI.PerfData
local type, tostring, tonumber, pairs = type, tostring, tonumber, pairs
local lower, find, format, floor = string.lower, string.find, string.format, math.floor
local tsort = table.sort
local DEFAULT_COSTLY_RATE = 1
local DEFAULT_MEMORY_KB = 5120
local SUMMED = { "ms", "rate", "share", "memKB", "growth", "peak" }
local function num(v)
  if type(v) == "number" and v == v then return v end
  return nil
end
PerfData.num = num
local function key(text)
  return lower(tostring(text or ""))
end
local function sumField(list, field)
  local total
  for i = 1, #list do
    local v = num(list[i][field])
    if v then
      total = (total or 0) + v
    end
  end
  return total
end
local function copyRow(row)
  local out = {}
  for k, v in pairs(row) do
    out[k] = v
  end
  return out
end
local function leafCount(row)
  return num(row.count) or 1
end
local function parentOf(row, byKey, deps, attach)
  local id = row.id
  local declared = attach and attach[id]
  if declared and byKey[key(declared)] and key(declared) ~= key(id) then return key(declared) end
  local list = deps and deps[id]
  if type(list) ~= "table" then return nil end
  for i = 1, #list do
    local dep = key(list[i])
    if dep ~= key(id) and byKey[dep] then return dep end
  end
  return nil
end
local function clear(t)
  for k in pairs(t) do
    t[k] = nil
  end
end
PerfData.clear = clear
local walkBuf, seenBuf = {}, {}
local NO_ROW = {}
local groupByKey, groupOrder, groupParents, groupMembers, groupTops = {}, {}, {}, {}, {}
local function cutCycles(parents, order)
  local walk, seen = walkBuf, seenBuf
  for i = 1, #order do
    clear(walk)
    clear(seen)
    local at = order[i]
    while at and not seen[at] do
      seen[at] = #walk + 1
      walk[#walk + 1] = at
      at = parents[at]
    end
    if at then
      local first = at
      for j = seen[at], #walk do
        if walk[j] < first then
          first = walk[j]
        end
      end
      parents[first] = nil
    end
  end
end
local function rootOf(id, parents)
  local at = id
  local up = parents[at]
  while up do
    at = up
    up = parents[at]
  end
  return at
end
local groupOut, groupRowPool, groupListPool, groupRowN, groupListN = {}, {}, {}, 0, 0
local function pooledCopy(row)
  groupRowN = groupRowN + 1
  local out = groupRowPool[groupRowN]
  if not out then
    out = {}
    groupRowPool[groupRowN] = out
  else
    clear(out)
  end
  for k, v in pairs(row) do
    out[k] = v
  end
  return out
end
local function pooledList()
  groupListN = groupListN + 1
  local list = groupListPool[groupListN]
  if not list then
    list = {}
    groupListPool[groupListN] = list
  end
  for i = #list, 1, -1 do
    list[i] = nil
  end
  return list
end
function PerfData.group(rows, count, deps, attach)
  local out = groupOut
  groupRowN, groupListN = 0, 0
  if type(rows) ~= "table" then return out end
  local byKey, order, parents = groupByKey, groupOrder, groupParents
  clear(byKey)
  clear(order)
  clear(parents)
  for i = 1, count do
    local k = key(rows[i].id)
    if not byKey[k] then
      byKey[k] = rows[i]
      order[#order + 1] = k
    end
  end
  for i = 1, #order do
    parents[order[i]] = parentOf(byKey[order[i]], byKey, deps, attach)
  end
  cutCycles(parents, order)
  local members, tops = groupMembers, groupTops
  clear(members)
  clear(tops)
  for i = 1, #order do
    local k = order[i]
    local root = rootOf(k, parents)
    if root == k then
      tops[#tops + 1] = k
      members[k] = members[k] or pooledList()
    else
      members[root] = members[root] or pooledList()
      members[root][#members[root] + 1] = byKey[k]
    end
  end
  local outN = 0
  for i = 1, #tops do
    local k = tops[i]
    local row = byKey[k]
    local kids = members[k]
    outN = outN + 1
    if #kids == 0 then
      local single = pooledCopy(row)
      single.kind = single.kind or "addon"
      single.count = single.count or 1
      out[outN] = single
    else
      local core = pooledCopy(row)
      core.kind = "addon"
      core.core = true
      core.count = core.count or 1
      local children = pooledList()
      children[1] = core
      for j = 1, #kids do
        local child = pooledCopy(kids[j])
        child.kind = child.kind or "addon"
        child.core = false
        child.count = child.count or 1
        children[#children + 1] = child
      end
      local own = false
      for j = 1, #children do
        if children[j].own then
          own = true
        end
      end
      local parent = pooledCopy(NO_ROW)
      parent.id = row.id
      parent.title = row.title
      parent.kind = "group"
      parent.core = false
      parent.own = own
      parent.count = #children
      parent.children = children
      for j = 1, #SUMMED do
        parent[SUMMED[j]] = sumField(children, SUMMED[j])
      end
      out[outN] = parent
    end
  end
  for i = #out, outN + 1, -1 do
    out[i] = nil
  end
  return out
end
local function byCost(field)
  return function(a, b)
    local va, vb = num(a.row[field]) or -1, num(b.row[field]) or -1
    if va ~= vb then return va > vb end
    return a.index < b.index
  end
end
function PerfData.aggregate(rows, opts)
  local out = {}
  if type(rows) ~= "table" then return out end
  opts = opts or {}
  local keep = floor(num(opts.keep) or #rows)
  local by = opts.by or "ms"
  local pin = opts.pin or "own"
  local ranked = {}
  for i = 1, #rows do
    ranked[i] = { row = rows[i], index = i }
  end
  tsort(ranked, byCost(by))
  local chosen = {}
  for i = 1, #ranked do
    if i <= keep or ranked[i].row[pin] then
      chosen[ranked[i].index] = true
    end
  end
  local rest = {}
  for i = 1, #rows do
    if chosen[i] then
      out[#out + 1] = rows[i]
    else
      rest[#rest + 1] = rows[i]
    end
  end
  if #rest > 0 then
    local others = {
      id = "others",
      kind = "others",
      core = false,
      own = false,
      peak = nil,
      children = {},
      count = 0,
    }
    for i = 1, #rest do
      others.count = others.count + leafCount(rest[i])
    end
    for j = 1, #SUMMED do
      if SUMMED[j] ~= "peak" then
        others[SUMMED[j]] = sumField(rest, SUMMED[j])
      end
    end
    out[#out + 1] = others
  end
  return out
end
local function sortValue(row, field)
  if field == "title" then return key(row.title or row.id) end
  return num(row[field])
end
local function before(field, descending)
  return function(a, b)
    local va, vb = sortValue(a.row, field), sortValue(b.row, field)
    if va ~= vb then
      if va == nil then return false end
      if vb == nil then
        return true
      end
      if descending then return va > vb end
      return va < vb
    end
    return a.index < b.index
  end
end
local function sortList(rows, field, descending)
  local ranked, tail = {}, {}
  for i = 1, #rows do
    if rows[i].kind == "others" then
      tail[#tail + 1] = rows[i]
    else
      ranked[#ranked + 1] = { row = rows[i], index = i }
    end
  end
  tsort(ranked, before(field, descending))
  local out = {}
  for i = 1, #ranked do
    local row = ranked[i].row
    if type(row.children) == "table" and #row.children > 0 then
      row = copyRow(row)
      row.children = sortList(row.children, field, descending)
    end
    out[#out + 1] = row
  end
  for i = 1, #tail do
    out[#out + 1] = tail[i]
  end
  return out
end
function PerfData.sort(rows, field, descending)
  if type(rows) ~= "table" then return {} end
  local out = sortList(rows, field or "ms", descending and true or false)
  local core
  for i = 1, #out do
    local children = out[i].children
    if out[i].kind == "group" and type(children) == "table" then
      core = nil
      for j = 1, #children do
        if children[j].core then
          core = j
        end
      end
      if core and core > 1 then
        local copy = copyRow(out[i])
        local list = { children[core] }
        for j = 1, #children do
          if j ~= core then
            list[#list + 1] = children[j]
          end
        end
        copy.children = list
        out[i] = copy
      end
    end
  end
  return out
end
local function passes(row, mode, costlyRate, memoryKB)
  if mode == "own" then return row.own and true or false end
  if mode == "costly" then
    return (num(row.rate) or 0) >= costlyRate
  end
  if mode == "memory" then return (num(row.memKB) or 0) >= memoryKB end
  return true
end
local function matches(row, query)
  if query == "" then return true end
  return find(key(row.title), query, 1, true) ~= nil or find(key(row.id), query, 1, true) ~= nil
end
function PerfData.filter(rows, mode, query, opts)
  local out = {}
  if type(rows) ~= "table" then return out end
  opts = opts or {}
  local costlyRate = num(opts.costlyRate) or DEFAULT_COSTLY_RATE
  local memoryKB = num(opts.memoryKB) or DEFAULT_MEMORY_KB
  local text = key(query)
  for i = 1, #rows do
    local row = rows[i]
    if row.kind ~= "others" then
      local children = row.children
      if type(children) == "table" and #children > 0 then
        local whole = matches(row, text)
        local kept = {}
        for j = 1, #children do
          local child = children[j]
          if passes(child, mode, costlyRate, memoryKB) and (whole or matches(child, text)) then
            kept[#kept + 1] = child
          end
        end
        if #kept > 0 then
          if #kept == #children then
            out[#out + 1] = row
          else
            local copy = copyRow(row)
            copy.children = kept
            out[#out + 1] = copy
          end
        end
      elseif passes(row, mode, costlyRate, memoryKB) and matches(row, text) then
        out[#out + 1] = row
      end
    end
  end
  return out
end
function PerfData.fold(last, current, dt, peaks)
  last = type(last) == "table" and last or {}
  peaks = type(peaks) == "table" and peaks or {}
  if type(current) ~= "table" then
    clear(last)
    return last, peaks
  end
  dt = num(dt) or 0
  for id, ms in pairs(current) do
    ms = num(ms)
    if ms then
      local before = num(last[id])
      last[id] = ms
      if before and ms >= before and dt > 0 then
        local rate = (ms - before) / dt
        if rate > (peaks[id] or 0) or peaks[id] == nil then
          peaks[id] = rate
        end
      end
    end
  end
  for id in pairs(last) do
    if num(current[id]) == nil then
      last[id] = nil
    end
  end
  return last, peaks
end
function PerfData.clock(seconds)
  seconds = num(seconds)
  if not seconds then return nil end
  if seconds < 0 then
    seconds = 0
  end
  seconds = floor(seconds)
  return format("%d:%02d", floor(seconds / 60), seconds % 60)
end
PerfData.FULL_TOP = 10
PerfData.REC_FORMAT = 2
local concat = table.concat
local function tenths(v)
  v = num(v) or 0
  return floor(v * 10 + 0.5)
end
local function isOwn(folder)
  return folder == "EbonAPI" or string.sub(folder, 1, 8) == "EbonAPI-"
end
local ALPHABET = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz-_"
local CHAR_OF, VALUE_OF = {}, {}
for i = 1, 64 do
  local c = string.sub(ALPHABET, i, i)
  CHAR_OF[i - 1], VALUE_OF[c] = c, i - 1
end
local function put(out, v)
  local z = v >= 0 and v * 2 or -v * 2 - 1
  repeat
    local low = z % 32
    z = (z - low) / 32
    out[#out + 1] = CHAR_OF[z > 0 and low + 32 or low]
  until z == 0
end
function PerfData.encodeInts(list, count, delta)
  local out, prev = {}, 0
  for i = 1, count or #list do
    local v = list[i] or prev
    put(out, delta == false and v or v - prev)
    prev = v
  end
  return concat(out)
end
function PerfData.decodeInts(text, count, delta)
  local out, prev, i, acc, scale = {}, 0, 0, 0, 1
  for k = 1, #(text or "") do
    local c = VALUE_OF[string.sub(text, k, k)] or 0
    if c >= 32 then
      acc, scale = acc + (c - 32) * scale, scale * 32
    else
      local z = acc + c * scale
      local v = z % 2 == 0 and z / 2 or -(z + 1) / 2
      i = i + 1
      prev = delta == false and v or prev + v
      out[i] = prev
      acc, scale = 0, 1
    end
  end
  for j = i + 1, count or 0 do
    out[j] = prev
  end
  while count and #out > count do
    out[#out] = nil
  end
  return out
end
local function secondDiff(list, count)
  local out, prev = {}, 0
  for i = 1, count do
    local v = list[i] or 0
    out[i], prev = v - prev, v
  end
  return out
end
local function secondSum(deltas, count)
  local out, sum = {}, 0
  for i = 1, count do
    sum = sum + (deltas[i] or 0)
    out[i] = sum
  end
  return out
end
local function plainList(list, count)
  return PerfData.encodeInts(list, count, false)
end
local function plainDecode(text, count)
  return PerfData.decodeInts(text, count, false)
end
function PerfData.encodeRecording(buf, opts)
  local n, count = buf and buf.n or 0, buf and buf.count or 0
  if n < 1 or count < 1 then return nil end
  local top = opts and opts.top or PerfData.FULL_TOP
  local cpu, at, heap, folders = buf.cpu, buf.at, buf.heap, buf.folder
  local atMs, heapT, totalT, scT = {}, {}, {}, {}
  local sums, peaks, actives, cums = {}, {}, {}, {}
  local sc = buf.sc
  for s = 1, count do
    atMs[s] = floor((at[s] - at[1]) * 1000 + 0.5)
    heapT[s] = tenths(heap[s])
    totalT[s] = 0
    if sc then
      scT[s] = tenths(sc[s])
    end
  end
  for a = 1, n do
    local cum, prev, peak, active = {}, nil, 0, 0
    for s = 1, count do
      local v = tenths(cpu[(s - 1) * n + a])
      cum[s] = v
      totalT[s] = totalT[s] + v
      if prev then
        local d = v - prev
        if d > peak then
          peak = d
        end
        if d > 0 then
          active = active + 1
        end
      end
      prev = v
    end
    cums[a], sums[a], peaks[a], actives[a] = cum, cum[count] - cum[1], peak, active
  end
  local rank = {}
  for a = 1, n do
    if not isOwn(folders[a]) then
      rank[#rank + 1] = a
    end
  end
  tsort(rank, function(x, y)
    if sums[x] ~= sums[y] then return sums[x] > sums[y] end
    return folders[x] < folders[y]
  end)
  local series = {}
  for a = 1, n do
    if isOwn(folders[a]) then
      series[folders[a]] = PerfData.encodeInts(cums[a], count)
    end
  end
  for r = 1, math.min(top, #rank) do
    series[folders[rank[r]]] = PerfData.encodeInts(cums[rank[r]], count)
  end
  local memCount = buf.memCount or 0
  local memAt, rows, prevRow = {}, {}, {}
  for m = 1, memCount do
    local row = {}
    memAt[m] = floor((buf.memAt[m] - at[1]) * 1000 + 0.5)
    for a = 1, n do
      local v = tenths(buf.mem[(m - 1) * n + a])
      row[a] = v - (prevRow[a] or 0)
      prevRow[a] = v
    end
    rows[m] = plainList(row, n)
  end
  local names = {}
  for a = 1, n do
    names[a] = folders[a]
  end
  return {
    fmt = PerfData.REC_FORMAT,
    count = count,
    at = PerfData.encodeInts(secondDiff(atMs, count), count),
    heap = PerfData.encodeInts(heapT, count),
    total = PerfData.encodeInts(totalT, count),
    sc = sc and PerfData.encodeInts(scT, count) or nil,
    names = concat(names, "|"),
    sum = plainList(sums, n),
    peak = plainList(peaks, n),
    active = plainList(actives, n),
    series = series,
    memCount = memCount,
    memAt = PerfData.encodeInts(memAt, memCount),
    mem = concat(rows),
    dropped = (buf.dropped or 0) > 0 and buf.dropped or nil,
  }
end
function PerfData.decodeRecording(rec)
  if type(rec) ~= "table" or rec.fmt ~= PerfData.REC_FORMAT then return nil end
  local count = rec.count or 0
  local out = { count = count, at = {}, heap = {}, total = {}, names = {}, sum = {}, peak = {}, active = {},
    series = {}, full = {}, memAt = {}, mem = {}, dropped = rec.dropped or 0 }
  local atMs = secondSum(PerfData.decodeInts(rec.at, count), count)
  local heapT = PerfData.decodeInts(rec.heap, count)
  local totalT = PerfData.decodeInts(rec.total, count)
  for s = 1, count do
    out.at[s], out.heap[s], out.total[s] = atMs[s] / 1000, heapT[s] / 10, totalT[s] / 10
  end
  for name in string.gmatch((rec.names or "") .. "|", "([^|]*)|") do
    out.names[#out.names + 1] = name
  end
  local nn = #out.names
  local sum, peak, active = plainDecode(rec.sum, nn), plainDecode(rec.peak, nn), plainDecode(rec.active, nn)
  for a = 1, #out.names do
    out.sum[a], out.peak[a], out.active[a] = (sum[a] or 0) / 10, (peak[a] or 0) / 10, active[a] or 0
  end
  for folder, text in pairs(rec.series or {}) do
    local t = PerfData.decodeInts(text, count)
    for s = 1, count do
      t[s] = t[s] / 10
    end
    out.series[folder], out.full[folder] = t, true
  end
  local memCount, n = rec.memCount or 0, #out.names
  local memAtMs = PerfData.decodeInts(rec.memAt, memCount)
  local prev = {}
  for a = 1, n do
    out.mem[out.names[a]] = {}
    prev[a] = 0
  end
  for m2 = 1, memCount do
    out.memAt[m2] = memAtMs[m2] / 1000
  end
  local steps = plainDecode(rec.mem, memCount * n)
  for m = 1, memCount do
    for a = 1, n do
      prev[a] = prev[a] + (steps[(m - 1) * n + a] or 0)
      out.mem[out.names[a]][m] = prev[a] / 10
    end
  end
  return out
end
PerfData.PIECE_CODES = {
  rest = "PERFPAGE_PIECE_REST", scanning = "PERFPAGE_RUN_SCANNING", instrument = "PERFPAGE_PIECE_INSTRUMENT",
  refresh = "PERFPAGE_PIECE_REFRESH", channel = "PERFPAGE_PIECE_CHANNEL", channelOther = "PERFPAGE_PIECE_CHANNEL_OTHER",
  tickLoop = "PERFPAGE_PIECE_TICKLOOP", unknown = "PERFPAGE_PIECE_UNKNOWN",
}
local function clean(text)
  return (string.gsub(tostring(text or ""), "[;|,\r\n]", " "))
end
local function cleanLabel(text)
  return (string.gsub(clean(text), ":", " "))
end
local function scaled(v, unit)
  v = num(v)
  return v and format("%d", floor(v * unit + 0.5)) or ""
end
local function hundredths(v)
  local s = scaled(v, 100)
  return s == "" and "0" or s
end
local function addonTitle(id)
  local _, title = GetAddOnInfo(id)
  if type(title) ~= "string" or title == "" then return id end
  return (string.gsub(string.gsub(title, "|c%x%x%x%x%x%x%x%x", ""), "|r", ""))
end
local function encodePieces(list)
  local out = {}
  for i = 1, #(list or {}) do
    local p = list[i]
    out[i] = format("%s:%s:%d:%s:%s", clean(p.kind), hundredths(p.ms),
      p.calls or 0, (p.count or 1) .. (num(p.inc) and ("~" .. scaled(p.inc, 100)) or ""), cleanLabel(p.label))
  end
  return table.concat(out, ",")
end
local function encodeRow(row, kind, out)
  local group = type(row.children) == "table" and #row.children > 0
  out[#out + 1] = table.concat({
    group and ("G" .. #row.children) or kind, clean(row.id),
    (row.title == nil or row.title == addonTitle(row.id)) and "" or clean(row.title), row.own and "1" or "0",
    scaled(row.ms, 10), scaled(row.memKB, 10), scaled(row.growth, 100), scaled(row.peak, 10),
    scaled(row.growthPeak, 100), scaled(row.msRaw, 10), encodePieces(row.pieces),
  }, "|")
  if group then
    for i = 1, #row.children do
      encodeRow(row.children[i], row.children[i].core and "c" or "k", out)
    end
  end
end
function PerfData.encodeRows(rows)
  local out = {}
  for i = 1, #(rows or {}) do
    encodeRow(rows[i], "a", out)
  end
  return table.concat(out, ";")
end
function PerfData.encodePieces(list)
  return encodePieces(list)
end
function PerfData.encodeFreeze(g)
  local flags = (g.combat and "c" or "") .. (g.loading and "l" or "") .. (g.overflow and "o" or "") .. (g.reset and "r" or "")
  local addons = {}
  for i = 1, #(g.addons or {}) do
    addons[i] = clean(g.addons[i].id) .. ":" .. scaled(g.addons[i].ms, 10)
  end
  local fields = {
    scaled(num(g.t) and g.t * 1000, 1), scaled(g.d, 10), scaled(g.lua, 10), scaled(g.sc, 10), scaled(g.hd, 10), flags,
    g.zone and clean(g.zone) or "", g.wins and clean(g.wins) or "", g.page and clean(g.page) or "",
    encodePieces(g.top), encodePieces(g.inside), table.concat(addons, ","), scaled(g.addonsMs, 10),
    scaled(g.addonsWindow, 1), scaled(g.ev, 1), g.evTop and string.gsub(g.evTop, "[;|\r\n]", " ") or "", scaled(g.plates, 1),
    scaled(g.raid, 1), scaled(g.fps, 10), type(g.pcs) == "string" and string.gsub(g.pcs, "[;|\r\n]", " ") or "",
    "", "", scaled(g.outside, 10),
    scaled(g.gsMs, 10), scaled(g.ppN, 1),
  }
  local count = 14
  for i = 15, 25 do
    if fields[i] ~= "" then
      count = i <= 20 and math.max(count, 20) or (i <= 23 and 23 or 25)
    end
  end
  return table.concat(fields, "|", 1, count)
end
function PerfData.encodeFreezeAll(all)
  local n = math.min(all.n or 0, #(all.t or {}))
  return { n = n, t = PerfData.encodeInts(all.t, n), d = PerfData.encodeInts(all.d, n, false),
    sc = PerfData.encodeInts(all.sc, n, false), f = PerfData.encodeInts(all.f, n, false),
    gs = all.gs and PerfData.encodeInts(all.gs, n, false) or nil, pp = all.pp and PerfData.encodeInts(all.pp, n, false) or nil }
end
function PerfData.decodeFreezeAll(enc)
  if type(enc) ~= "table" then return nil end
  return { n = enc.n or 0, t = PerfData.decodeInts(enc.t), d = PerfData.decodeInts(enc.d, nil, false),
    sc = PerfData.decodeInts(enc.sc, nil, false), f = PerfData.decodeInts(enc.f, nil, false),
    gs = PerfData.decodeInts(enc.gs, nil, false), pp = PerfData.decodeInts(enc.pp, nil, false) }
end
local function statsList(stats)
  local list = {}
  for name, st in pairs(stats or {}) do
    if type(st) == "table" then
      list[#list + 1] = { label = name, calls = st.calls, total = st.total, net = st.net, ev = st.ev }
    end
  end
  table.sort(list, function(a, b)
    local x, y = num(a.net) or 0, num(b.net) or 0
    if x ~= y then return x > y end
    return tostring(a.label) < tostring(b.label)
  end)
  return list
end
function PerfData.encodePieceStats(stats)
  local out = {}
  local list = statsList(stats)
  for i = 1, #list do
    local p = list[i]
    local events = {}
    for name, e in pairs(type(p.ev) == "table" and p.ev or {}) do
      if type(e) == "table" then
        events[#events + 1] = format("%s=%d=%s=%s", (string.gsub(cleanLabel(name), "[=/]", " ")), num(e.calls) or 0,
          hundredths(e.total), hundredths(e.net))
      end
    end
    table.sort(events)
    out[i] = format("%s:%d:%s:%s:%s", cleanLabel(p.label), num(p.calls) or 0, hundredths(p.total),
      hundredths(p.net), table.concat(events, "/"))
  end
  return table.concat(out, ",")
end
function PerfData.encodeFunctionTimes(list)
  local out = {}
  for i = 1, #(list or {}) do
    local f = list[i]
    out[i] = format("%s:%s:%d:%s:%d", cleanLabel(f.owner), cleanLabel(f.name), num(f.calls) or 0,
      hundredths(f.ms), f.replaced and 1 or 0)
  end
  return table.concat(out, ",")
end
function PerfData.encodeFreezes(list)
  local sorted, out = {}, {}
  for i = 1, #(list or {}) do
    sorted[i] = list[i]
  end
  table.sort(sorted, function(a, b)
    return (num(a.t) or 0) < (num(b.t) or 0)
  end)
  for i = 1, #sorted do
    out[i] = PerfData.encodeFreeze(sorted[i])
  end
  return table.concat(out, ";")
end
local function cleanTrap(text)
  return (string.gsub(tostring(text or ""), "[|\r\n]", " "))
end
function PerfData.encodeTrap(report)
  if type(report) ~= "table" then return "" end
  local o = report.others
  local lines = { table.concat({
    num(report.profCalls) or 0, num(report.calls) or 0, hundredths(report.ms), hundredths(report.missMs), num(report.missN) or 0,
    o and (num(o.n) or 0) or "", o and hundredths(o.ms) or "", o and hundredths(o.max) or "", o and (num(o.size) or 0) or "",
    hundredths(report.profMs),
  }, "|") }
  for i = 1, #(report.callers or {}) do
    local c = report.callers[i]
    lines[#lines + 1] = table.concat({
      cleanTrap(c.who), num(c.n) or 0, hundredths(c.ms), hundredths(c.max), num(c.size) or 0, c.pat and cleanTrap(c.pat) or "",
    }, "|")
  end
  return table.concat(lines, "\n")
end
function PerfData.encodeFrames(list)
  local out = {}
  for i = 1, #(list or {}) do
    local c = list[i]
    out[i] = format("%s:%s:%s:%d", cleanLabel(c.name), cleanLabel(c.addon), hundredths(c.ms), num(c.calls) or 0)
  end
  return table.concat(out, ",")
end
local function label(raw)
  local L = EbonAPI.L or {}
  return (string.gsub(raw, "~(%a+)", function(code)
    local name = PerfData.PIECE_CODES[code]
    return name and L[name] or ("~" .. code)
  end))
end
local function unit(text, divisor)
  local v = tonumber(text)
  return v and v / divisor or nil
end
local function decodePieces(text, window)
  local out = {}
  for item in string.gmatch(text or "", "[^,]+") do
    local kind, ms, calls, count, raw = string.match(item, "^([^:]*):([^:]*):([^:]*):([^:]*):(.*)$")
    if kind then
      local base, inc = string.match(count, "^([^~]*)~(.*)$")
      if base then count = base end
      local v = (tonumber(ms) or 0) / 100
      out[#out + 1] = { label = label(raw), kind = kind, ms = v, calls = tonumber(calls) or 0, count = tonumber(count) or 1,
        inc = unit(inc, 100),
        rate = (window > 0 and (v > 0 or kind ~= "rest")) and v / window or nil }
    end
  end
  return out
end
local function fields(line)
  local f = {}
  for field in string.gmatch(line .. "|", "([^|]*)|") do
    f[#f + 1] = field
  end
  return f
end
local function decodeRow(lines, at, window, totalMs)
  local f = fields(lines[at])
  local ms = unit(f[5], 10)
  local row = { id = f[2], title = f[3] ~= "" and f[3] or addonTitle(f[2]), own = f[4] == "1", ms = ms, memKB = unit(f[6], 10), growth = unit(f[7], 100),
    peak = unit(f[8], 10), growthPeak = unit(f[9], 100), msRaw = unit(f[10], 10), kind = "addon", core = f[1] == "c",
    count = 1, rate = (ms and window > 0) and ms / window or nil,
    share = ms and (totalMs > 0 and ms / totalMs or 0) or nil }
  local pieces = decodePieces(f[11], window)
  local size = 1
  if #pieces > 0 then
    row.pieces = pieces
  end
  local kids = tonumber(string.match(f[1], "^G(%d+)$"))
  if kids then
    row.kind, row.count, row.children = "group", kids, {}
    for _ = 1, kids do
      local child, span = decodeRow(lines, at + size, window, totalMs)
      row.children[#row.children + 1] = child
      size = size + span
    end
  end
  return row, size
end
function PerfData.decodeRows(text, window, totalMs)
  local lines = {}
  for line in string.gmatch(text or "", "[^;]+") do
    lines[#lines + 1] = line
  end
  local out, at = {}, 1
  while at <= #lines do
    local row, size = decodeRow(lines, at, window or 0, totalMs or 0)
    out[#out + 1] = row
    at = at + size
  end
  return out
end
function PerfData.decodePieces(text, window)
  return decodePieces(text, window or 0)
end
function PerfData.decodePieceStats(text)
  local list = {}
  for item in string.gmatch(text or "", "[^,]+") do
    local name, calls, total, net, events = string.match(item, "^(.*):(%d+):(%-?%d+):(%-?%d+):(.*)$")
    if name then
      local ev = {}
      for ename, ecalls, etotal, enet in string.gmatch(events, "([^/=]+)=(%d+)=(%-?%d+)=(%-?%d+)") do
        ev[ename] = { calls = tonumber(ecalls), total = tonumber(etotal) / 100, net = tonumber(enet) / 100 }
      end
      list[#list + 1] = { label = name, calls = tonumber(calls), total = tonumber(total) / 100, net = tonumber(net) / 100, ev = ev }
    end
  end
  return list
end
function PerfData.decodeFunctionTimes(text)
  local list = {}
  for item in string.gmatch(text or "", "[^,]+") do
    local owner, name, calls, ms, replaced = string.match(item, "^([^:]*):([^:]*):(%d+):(%-?%d+):([01])$")
    if owner then
      list[#list + 1] = { owner = owner, name = name, calls = tonumber(calls), ms = tonumber(ms) / 100, replaced = replaced == "1" }
    end
  end
  return list
end
local function decodeFreezePieces(text)
  local out = {}
  for item in string.gmatch(text or "", "[^,]+") do
    local name, calls, net = string.match(item, "^(.*):(%d+):(%-?[%d%.]+)$")
    if name then
      out[#out + 1] = { label = name, calls = tonumber(calls), net = tonumber(net) }
    end
  end
  return out
end
local function decodeFreeze(line)
  local f = fields(line)
  local flags = f[6] or ""
  local addons = {}
  for item in string.gmatch(f[12] or "", "[^,]+") do
    local id, ms = string.match(item, "^(.-):([^:]*)$")
    if id then
      addons[#addons + 1] = { id = id, ms = unit(ms, 10) }
    end
  end
  local t = unit(f[1], 1000)
  return {
    t = t, d = unit(f[2], 10), lua = unit(f[3], 10), sc = unit(f[4], 10), hd = unit(f[5], 10),
    combat = string.find(flags, "c", 1, true) ~= nil, loading = string.find(flags, "l", 1, true) ~= nil,
    overflow = string.find(flags, "o", 1, true) ~= nil, reset = string.find(flags, "r", 1, true) ~= nil,
    zone = (f[7] or "") ~= "" and f[7] or nil, wins = (f[8] or "") ~= "" and f[8] or nil,
    page = (f[9] or "") ~= "" and f[9] or nil,
    top = decodePieces(f[10], 0), inside = decodePieces(f[11], 0), addons = addons,
    addonsMs = unit(f[13], 10), addonsWindow = unit(f[14], 1),
    ev = unit(f[15], 1), evTop = (f[16] or "") ~= "" and f[16] or nil, plates = unit(f[17], 1), raid = unit(f[18], 1),
    fps = unit(f[19], 10), pcs = decodeFreezePieces(f[20]),
    outside = unit(f[23], 10),
    gsMs = unit(f[24], 10), ppN = unit(f[25], 1),
  }
end
function PerfData.decodeFreezes(text)
  local out = {}
  for line in string.gmatch(text or "", "[^;]+") do
    out[#out + 1] = decodeFreeze(line)
  end
  return out
end
function PerfData.decodeTrap(text)
  if type(text) ~= "string" or text == "" then return nil end
  local lines = {}
  for line in string.gmatch(text .. "\n", "([^\n]*)\n") do
    lines[#lines + 1] = line
  end
  local h = fields(lines[1])
  local out = { profCalls = tonumber(h[1]) or 0, calls = tonumber(h[2]) or 0, ms = (tonumber(h[3]) or 0) / 100,
    missMs = (tonumber(h[4]) or 0) / 100, missN = tonumber(h[5]) or 0, profMs = (h[10] or "") ~= "" and (tonumber(h[10]) or 0) / 100 or nil, callers = {} }
  if (h[6] or "") ~= "" then
    out.others = { n = tonumber(h[6]) or 0, ms = (tonumber(h[7]) or 0) / 100, max = (tonumber(h[8]) or 0) / 100, size = tonumber(h[9]) or 0 }
  end
  for i = 2, #lines do
    local f = fields(lines[i])
    if f[1] and f[2] then
      out.callers[#out.callers + 1] = { who = f[1], n = tonumber(f[2]) or 0, ms = (tonumber(f[3]) or 0) / 100,
        max = (tonumber(f[4]) or 0) / 100, size = tonumber(f[5]) or 0, pat = (f[6] or "") ~= "" and f[6] or nil }
    end
  end
  return out
end
function PerfData.decodeFrames(text)
  local out = {}
  for item in string.gmatch(text or "", "[^,]+") do
    local name, addon, ms, calls = string.match(item, "^([^:]*):([^:]*):(%-?%d+):(%d+)$")
    if name then
      out[#out + 1] = { name = name, addon = addon, ms = tonumber(ms) / 100, calls = tonumber(calls) }
    end
  end
  return out
end
local decoded = setmetatable({}, { __mode = "k" })
local function cached(entry, name, build)
  if type(entry) ~= "table" then return nil end
  decoded[entry] = decoded[entry] or {}
  if decoded[entry][name] == nil then
    decoded[entry][name] = build() or false
  end
  return decoded[entry][name] or nil
end
function PerfData.entryRows(entry)
  if type(entry) == "table" and type(entry.rows) == "table" then return entry.rows end
  return cached(entry, "rows", function()
    if type(entry.rc) ~= "string" then return nil end
    local totals = type(entry.totals) == "table" and entry.totals or {}
    return PerfData.decodeRows(entry.rc, (entry.win or 0) / 1000, totals.ms or 0)
  end)
end
function PerfData.entryUnattributed(entry)
  if type(entry) == "table" and type(entry.unattributed) == "table" then return entry.unattributed end
  return cached(entry, "ua", function()
    return type(entry.ua) == "string" and PerfData.decodePieces(entry.ua, (entry.win or 0) / 1000) or nil
  end)
end
function PerfData.entryFreezes(entry)
  return cached(entry, "fz", function()
    local fz = entry.fz
    if type(fz) ~= "table" then return nil end
    local text = type(fz.list) == "table" and table.concat(fz.list, ";") or fz.list
    if type(text) ~= "string" then return nil end
    return PerfData.decodeFreezes(text)
  end)
end
function PerfData.entryPieceStats(entry)
  if type(entry) ~= "table" then return nil end
  if type(entry.pp) == "table" then
    return statsList(entry.pp)
  end
  return cached(entry, "pp", function()
    return type(entry.pp) == "string" and PerfData.decodePieceStats(entry.pp) or nil
  end)
end
function PerfData.entryFunctionTimes(entry)
  return cached(entry, "ft", function()
    return type(entry.ft) == "string" and PerfData.decodeFunctionTimes(entry.ft) or nil
  end)
end
function PerfData.entryHistory(entry, step, slices)
  if type(entry) == "table" and type(entry.history) == "table" then return entry.history end
  return cached(entry, "history", function()
    local rec = PerfData.decodeRecording(entry.rec)
    if not rec or rec.count < 2 then return nil end
    local function at(list, times, t)
      local best = 1
      for i = 1, #times do
        if times[i] <= t + 1e-9 then
          best = i
        else
          break
        end
      end
      return list[best] or 0
    end
    local last = rec.at[rec.count]
    local count = math.min(slices, math.max(1, floor(last / step)))
    local out = { step = step, count = count, kbs = {}, cpu = {}, mem = {}, rate = {} }
    for folder in pairs(rec.series) do
      out.cpu[folder] = {}
    end
    for folder in pairs(rec.mem) do
      out.mem[folder], out.rate[folder] = {}, {}
    end
    for i = 1, count do
      local te = last - (count - i) * step
      local tb = te - step
      out.kbs[i] = (at(rec.heap, rec.at, te) - at(rec.heap, rec.at, tb)) / step
      for folder, series in pairs(rec.series) do
        out.cpu[folder][i] = math.max(0, at(series, rec.at, te) - at(series, rec.at, tb)) / step
      end
      for folder, series in pairs(rec.mem) do
        local now = at(series, rec.memAt, te)
        out.mem[folder][i] = now
        out.rate[folder][i] = (now - at(series, rec.memAt, tb)) / step
      end
    end
    return out
  end)
end
