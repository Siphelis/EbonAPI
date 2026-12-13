EbonAPI = EbonAPI or {}
EbonAPI.Perf = {}

local Perf = EbonAPI.Perf
local Log = EbonAPI.Log
local DB = EbonAPI.DB
local Handle = EbonAPI.Handle
local L = EbonAPI.L

local type, tostring, ipairs, pcall, tonumber, setmetatable = type, tostring, ipairs, pcall, tonumber, setmetatable
local sort, concat = table.sort, table.concat


local function now()
  return (GetTime and GetTime()) or 0
end

local tracked = {}
local functions = {}
local started = now()
local cpuSince = started

local function uiKB()
  local ok, kb = pcall(collectgarbage, "count")

  if not ok then
    geterrorhandler()(kb)
  end

  return ok and kb or 0
end

local function listFor(registry, owner)
  local list = registry[owner]

  if not list then
    list = {}
    registry[owner] = list
  end

  return list
end

local function register(registry, owner, name, field, target)
  local list = listFor(registry, owner)

  name = tostring(name)

  for i = 1, #list do
    if list[i][field] == target then
      list[i].name = name

      return true
    end
  end

  list[#list + 1] = { name = name, [field] = target }

  return true
end

function Perf.track(owner, name, frame)
  if type(frame) ~= "table" then return false end

  return register(tracked, owner, name, "frame", frame)
end

function Perf.trackFunction(owner, name, fn)
  if type(fn) ~= "function" then return false end

  return register(functions, owner, name, "fn", fn)
end

local function profiling()
  return GetCVar ~= nil and GetCVar("scriptProfile") == "1" and GetAddOnCPUUsage ~= nil
end

local clock = nil
local metered = false
local refreshCpuMs, refreshCpuCalls, refreshMemMs, refreshMemCalls, excludedAll = 0, 0, 0, 0, 0
local modEnd, modDt, modN = {}, {}, 0

local function exclude(at, dt)
  local began = at - dt
  local own = dt
  local n = modN

  while n > 0 and modEnd[n] >= began do
    own = own - modDt[n]
    n = n - 1
  end

  n = n + 1
  modEnd[n], modDt[n], modN = at, dt, n
  own = own > 0 and own or 0
  excludedAll = excludedAll + own

  return own
end

local timed = {}
local timedN = 0
local timing = false

local function timedDone(entry, t0, ...)
  entry.ms = entry.ms + (clock() - t0)
  entry.calls = entry.calls + 1

  return ...
end

local function timedWrapper(entry)
  return function(...)
    local t0 = clock()

    return timedDone(entry, t0, entry.orig(...))
  end
end

local function disarmTimed(entry)
  if not entry.on then return end

  entry.on = false

  if entry.tbl[entry.key] == entry.wrap then
    entry.tbl[entry.key] = entry.orig
  else
    entry.replaced, entry.lost = true, true
  end
end

local function armTimed(entry)
  disarmTimed(entry)

  entry.ms, entry.calls = 0, 0

  if entry.lost then
    entry.live, entry.replaced = true, true

    return
  end

  local current = entry.tbl[entry.key]

  entry.replaced, entry.live, entry.on = false, false, false

  if type(current) ~= "function" then return end

  entry.orig = current
  entry.wrap = entry.wrap or timedWrapper(entry)
  entry.tbl[entry.key] = entry.wrap
  entry.live, entry.on = true, true
end

local function armAllTimed()
  timing = true

  for i = 1, timedN do
    armTimed(timed[i])
  end
end

local function disarmAllTimed()
  timing = false

  for i = 1, timedN do
    disarmTimed(timed[i])
  end
end

local function timedList()
  local list = {}

  for i = 1, timedN do
    local entry = timed[i]

    if entry.live then
      list[#list + 1] = { owner = entry.owner, name = entry.name, ms = entry.ms, calls = entry.calls, replaced = entry.replaced }
    end
  end

  return list
end

function Perf.timeFunction(owner, name, tbl, key)
  if type(tbl) ~= "table" or type(tbl[key]) ~= "function" then return false end

  local entry = nil

  for i = 1, timedN do
    if timed[i].tbl == tbl and timed[i].key == key then
      entry = timed[i]
    end
  end

  if entry then
    entry.owner, entry.name = owner, tostring(name)
  else
    entry = { owner = owner, name = tostring(name), tbl = tbl, key = key, orig = tbl[key], ms = 0, calls = 0, replaced = false,
      live = false, on = false }
    timedN = timedN + 1
    timed[timedN] = entry
  end

  register(functions, owner, name, "fn", entry.on and entry.orig or tbl[key])

  if timing and not entry.on then
    armTimed(entry)
  end

  return true
end

local CPU_REUSE = 1
local lastCpuRefreshAt = nil

local function refreshCpu(force)
  local at = now()

  if not force and lastCpuRefreshAt and at >= lastCpuRefreshAt and at - lastCpuRefreshAt < CPU_REUSE then return 0 end

  lastCpuRefreshAt = at

  if not metered then return UpdateAddOnCPUUsage() end

  local t0 = clock()

  UpdateAddOnCPUUsage()

  local at = clock()
  local spent = at - t0

  refreshCpuMs, refreshCpuCalls = refreshCpuMs + spent, refreshCpuCalls + 1
  exclude(at, spent)

  return spent
end

local lastMemoryRefreshAt = nil

local function refreshMemory()
  if UpdateAddOnMemoryUsage and GetAddOnMemoryUsage then
    local at = now()

    if lastMemoryRefreshAt and at >= lastMemoryRefreshAt and at - lastMemoryRefreshAt < Perf.LIMITS.memoryEvery then return end

    lastMemoryRefreshAt = at

    if not metered then return UpdateAddOnMemoryUsage() end

    local t0 = clock()

    UpdateAddOnMemoryUsage()

    local done = clock()
    local spent = done - t0

    refreshMemMs, refreshMemCalls = refreshMemMs + spent, refreshMemCalls + 1
    exclude(done, spent)
  end
end

function Perf.addonFolder(owner)
  local loader = EbonAPI.ModuleLoader

  if loader and loader.list then
    for _, module in ipairs(loader.list()) do
      if module.key == owner then return module.name end
    end
  end

  return owner
end

function Perf.owners()
  local names = EbonAPI:AddonNames()

  names[#names + 1] = "EbonAPI"

  if not IsAddOnLoaded or not GetNumAddOns or not GetAddOnInfo then return names end

  local known = {}
  local others = {}

  for _, name in ipairs(names) do
    known[name] = true
  end

  for _, module in ipairs(EbonAPI.ModuleLoader and EbonAPI.ModuleLoader.list and EbonAPI.ModuleLoader.list() or {}) do
    known[module.name] = true
  end

  for index = 1, GetNumAddOns() do
    local folder = GetAddOnInfo(index)

    if folder and not known[folder] and IsAddOnLoaded(index) then
      known[folder] = true
      others[#others + 1] = folder
    end
  end

  sort(others)

  for _, folder in ipairs(others) do
    names[#names + 1] = folder
  end

  return names
end

function Handle:Track(name, frame)
  return Perf.track(self.addonName, name, frame)
end

function Handle:TrackFunction(name, fn)
  return Perf.trackFunction(self.addonName, name, fn)
end

function Handle:TimeFunction(name, tbl, key)
  return Perf.timeFunction(self.addonName, name, tbl, key)
end

local PerfData = EbonAPI.PerfData
local clear = PerfData.clear

local OWN_FOLDER = "EbonAPI"
local TOTAL_KEY = "@total"

local memRef = {}
local memRefAt = nil
local prevMem = {}
local prevMemAt = nil

do
local gsub = string.gsub
local watchers = {}
local commonOwner = {}
local lastMs = nil
local lastAt = nil
local peaks = {}
local lastGrowth = {}
local scratchCpu = {}
local scratchDeps = {}
local scratchAttach = {}
local depsPool = {}
local rowPool = {}
local depsKnown = {}
local function plain(text)
  text = gsub(text or "", "|c%x%x%x%x%x%x%x%x", "")

  return (gsub(text, "|r", ""))
end

local function fillAttach()
  clear(scratchAttach)

  local loader = EbonAPI.ModuleLoader

  if loader and loader.list then
    for _, module in ipairs(loader.list()) do
      if module.name and module.name ~= OWN_FOLDER then
        scratchAttach[module.name] = OWN_FOLDER
      end
    end
  end

  return scratchAttach
end

local function dependenciesOf(index, folder)
  if not GetAddOnDependencies then return nil end

  local list = depsPool[folder]

  if list and depsKnown[folder] then return list end

  if not list then
    list = {}
    depsPool[folder] = list
  end

  clear(list)

  local packed = { GetAddOnDependencies(index) }

  for i = 1, #packed do
    if type(packed[i]) == "string" and packed[i] ~= "" then
      list[#list + 1] = packed[i]
    end
  end

  if folder then
    depsKnown[folder] = true
  end

  return list
end

local function isWatching()
  return next(watchers) ~= nil
end

function Perf.watch(enabled, owner)
  if owner == nil then
    owner = commonOwner
  end

  if enabled then
    watchers[owner] = true
  elseif watchers[owner] then
    watchers[owner] = nil
  else
    return isWatching()
  end

  if enabled or not isWatching() then
    lastMs = nil
    lastAt = nil
    clear(peaks)
  end

  return isWatching()
end

local statusBuf = {}

function Perf.status()
  statusBuf.profiling = profiling() and true or false
  statusBuf.elapsed = now() - cpuSince

  return statusBuf
end

function Perf.resetAll(keepGrowth)
  if ResetCPUUsage then
    ResetCPUUsage()
  end

  lastCpuRefreshAt = nil

  cpuSince = now()
  lastMs = nil
  lastAt = nil
  clear(peaks)
  clear(memRef)

  if not keepGrowth then
    clear(prevMem)
    clear(lastGrowth)
    prevMemAt = nil
  end

  refreshMemory()

  if GetNumAddOns and GetAddOnInfo and GetAddOnMemoryUsage then
    for index = 1, GetNumAddOns() do
      local folder = GetAddOnInfo(index)

      if folder then
        memRef[folder] = GetAddOnMemoryUsage(index)
      end
    end
  end

  memRefAt = now()

  return true
end

function Perf.gcAll()
  local before = uiKB()

  local ok, err = pcall(collectgarbage, "collect")

  if not ok then
    geterrorhandler()(err)
  end

  return before, uiKB()
end

Perf.MEMORY_OPTS = { memory = true }

local EMPTY_OPTS = {}
local flatBuf = {}
local snapBuf = { totals = {} }

function Perf.snapshot(opts)
  opts = opts or EMPTY_OPTS

  local t = now()
  local prof = profiling() and true or false
  local window = t - cpuSince
  local flat = flatBuf
  local flatN = 0
  local totalMs, totalKB, ownMs, ownKB, loaded = 0, 0, 0, 0, 0

  if prof then
    refreshCpu()
  end

  local memBefore = lastMemoryRefreshAt

  if opts.memory then
    refreshMemory()
  end

  local seeding = prevMemAt == nil
  local realRefresh = GetAddOnMemoryUsage ~= nil and (seeding or lastMemoryRefreshAt ~= memBefore)
  local memDelta = (not seeding and realRefresh) and t - prevMemAt or 0

  local readMemory = GetAddOnMemoryUsage ~= nil
  local fresh = memRefAt == nil
  local memWindow = memRefAt and t - memRefAt or 0

  local attach = fillAttach()

  clear(scratchCpu)
  clear(scratchDeps)

  for index = 1, (GetNumAddOns and GetNumAddOns() or 0) do
    local folder, title = GetAddOnInfo(index)

    if folder and IsAddOnLoaded(index) then
      local ms = prof and (GetAddOnCPUUsage(index) or 0) or nil
      local kb = readMemory and (GetAddOnMemoryUsage(index) or 0) or 0
      local own = folder == OWN_FOLDER or attach[folder] ~= nil
      local growth = nil

      if fresh then
        memRef[folder] = kb
      end

      if realRefresh then
        if memDelta > 0 and prevMem[folder] then
          lastGrowth[folder] = (kb - prevMem[folder]) / memDelta
        end

        prevMem[folder] = kb
      end

      growth = lastGrowth[folder]

      loaded = loaded + 1
      totalKB = totalKB + kb

      if ms then
        totalMs = totalMs + ms
        scratchCpu[folder] = ms
      end

      scratchDeps[folder] = dependenciesOf(index, folder)
      flatN = flatN + 1
      local n = flatN
      local row = rowPool[n]

      if not row then
        row = {}
        rowPool[n] = row
      end

      row.id = folder
      row.title = plain(title ~= "" and title or folder)
      row.kind = "addon"
      row.core = false
      row.own = own
      row.ms = ms
      row.rate = (ms and window > 0) and ms / window or nil
      row.memKB = kb
      row.growth = growth
      row.count = 1
      row.share = nil
      row.peak = nil
      flat[n] = row
    end
  end

  if fresh then
    memRefAt = t
  end

  if realRefresh then
    prevMemAt = t
  end

  for i = flatN + 1, #flat do
    flat[i] = nil
  end

  local total = nil

  for i = 1, flatN do
    local row = flat[i]

    if row.ms then
      row.share = totalMs > 0 and row.ms / totalMs or 0
    end

    if row.own then
      ownKB = ownKB + row.memKB

      if row.ms then
        ownMs = ownMs + row.ms
      end
    end
  end

  if prof and isWatching() then
    scratchCpu[TOTAL_KEY] = totalMs
    lastMs, peaks = PerfData.fold(lastMs, scratchCpu, lastAt and t - lastAt or 0, peaks)
    lastAt = t

    for i = 1, flatN do
      flat[i].peak = peaks[flat[i].id]
    end

    total = peaks[TOTAL_KEY]
  end

  local fps, latency

  if type(GetFramerate) == "function" then
    fps = GetFramerate()
  end

  if type(GetNetStats) == "function" then
    local _, _, ping = GetNetStats()

    latency = ping
  end

  local totals = snapBuf.totals

  totals.ms = prof and totalMs or nil
  totals.rate = (prof and window > 0) and totalMs / window or nil
  totals.peak = total
  totals.memKB = totalKB
  totals.uiKB = uiKB()
  totals.loaded = loaded
  totals.ownMs = prof and ownMs or nil
  totals.ownRate = (prof and window > 0) and ownMs / window or nil
  totals.ownShare = (prof and totalMs > 0) and ownMs / totalMs or nil
  totals.ownKB = ownKB
  totals.msRaw, totals.ownMsRaw, totals.instrument = nil, nil, nil

  snapBuf.at = t
  snapBuf.window = window
  snapBuf.profiling = prof
  snapBuf.fps = fps
  snapBuf.latency = latency
  snapBuf.rows = PerfData.group(flat, flatN, scratchDeps, attach)

  return snapBuf
end
end

Perf.LIMITS = {
  sampleEvery = 5,
  liveEvery = 1,
  historySlices = 26,
  piecesKept = 25,
  unattributedKept = 25,
  instrumentSub = 32,
  instrumentUnitLoops = 2000,
  instrumentCalibrationLoops = 20000,
  recordEvery = 1,
  memoryEvery = 30,
  freezeMs = 100,
  freezesKept = 30,
  freezePieces = 5,
  freezeSlots = 64,
  freezeTickers = 128,
  freezeHandlers = 256,
  freezeHooks = 64,
  freezePassBudgetMs = 0.05,
  pieceWraps = 72,
  moduleSlots = 64,
}

local LIMITS = Perf.LIMITS

local function pieceCall(name, arg)
  local pieces = EbonAPI.PerfPieces

  if pieces then return pieces[name](arg) end
end

local SAMPLE_TICKER = "perf.sample"
local RECORD_TICKER = "perf.record"
local PHASE_ARMED, PHASE_RUNNING, PHASE_SCANNING, PHASE_DONE, PHASE_INTERRUPTED =
  "armed", "running", "scanning", "done", "interrupted"
local PIECE_REST = "rest"
local PIECE_ANALYSIS = "function"
local STATE_IDLE = "idle"
local CVAR = "scriptProfile"
local ON, OFF = "1", "0"

local memoryAccount = {}
local runStart = nil
local runLastMs = nil
local runLastAt = nil
local runPeaks = {}
local runGrowth = {}
local scratchRun = {}
local blocked = nil
local pending = nil
local hist = { slices = {}, prevCpu = {}, prevMem = {}, prevAt = nil }

function Perf.eachTracked(fn)
  for owner, list in pairs(tracked) do
    for i = 1, #list do
      fn(owner, list[i].name, "frame", list[i].frame)
    end
  end

  for owner, list in pairs(functions) do
    for i = 1, #list do
      fn(owner, list[i].name, "function", list[i].fn)
    end
  end
end

local function account()
  if DB.isAttached() then
    local store = DB.store("EbonAPI", { account = {} })

    return store.account
  end

  return memoryAccount
end

local function inCombat()
  return InCombatLockdown ~= nil and InCombatLockdown() and true or false
end

local function say(text)
  Log.trace("print", "EbonAPI", text)
end

local function writeProfiler(value)
  if inCombat() then return false end

  local ok, err = pcall(SetCVar, CVAR, value)

  if not ok then
    geterrorhandler()(err)
  end

  if ok and value == OFF then
    local acc = account()

    if acc.profilerTrace then
      acc.profilerTrace = nil
      acc.profilerZeroed = true
    end
  end

  return ok and true or false
end

local Instr = { active = false }
local Frz = { selfMs = 0 }

local Rec = { active = false, n = 0, count = 0, memCount = 0, cap = 0, memCap = 0, dropped = 0, index = {}, folder = {},
  at = {}, heap = {}, cpu = {}, sc = {}, fresh = {}, memAt = {}, mem = {} }

local function stopSampling()
  Rec.active = false
  disarmAllTimed()
  Instr.stop()
  if EbonAPI.Share and EbonAPI.Share.setTiming then
    EbonAPI.Share.setTiming(false)
  end

  EbonAPI.Bus.untick(SAMPLE_TICKER)
  EbonAPI.Bus.untick(RECORD_TICKER)
end

local function clearHistory()
  clear(hist.slices)
  clear(hist.prevCpu)
  clear(hist.prevMem)
  hist.prevAt = nil
end

local function clearRun()
  Perf.trapStop()
  stopSampling()
  Frz.clear()
  clearHistory()
  Rec.release()
  runStart = nil
  runLastMs = nil
  runLastAt = nil
  clear(runPeaks)
  clear(runGrowth)
end

local runBuf = {}

function Perf.run()
  local data = account().perfRun
  local state = STATE_IDLE

  if type(data) == "table" and data.phase then
    state = data.phase

    if state == PHASE_INTERRUPTED then
      state = STATE_IDLE
    end
  end

  local seen = type(data) == "table" and data or {}

  runBuf.state = state
  runBuf.interrupted = seen.phase == PHASE_INTERRUPTED
  runBuf.started = runStart
  runBuf.duration = seen.duration
  runBuf.profilerByAddon = seen.profilerByAddon and true or false
  runBuf.scan = seen.scan and true or false
  runBuf.restore = seen.restore and true or false
  runBuf.blocked = blocked
  runBuf.pending = pending
  runBuf.elapsed = runStart and now() - runStart or nil

  return runBuf
end

function Perf.last()
  local runs = account().perfRuns

  return type(runs) == "table" and runs[1] or nil
end

function Perf.runs()
  local runs = account().perfRuns

  return type(runs) == "table" and runs or {}
end

function Perf.weight(value, depth)
  local kind = type(value)

  if kind == "string" then
    return #string.format("%q", value)
  elseif kind == "number" or kind == "boolean" then
    return #tostring(value)
  elseif kind ~= "table" then
    return 0
  end

  depth = depth or 0

  local pad = depth + 1
  local sequence = #value
  local bytes = 3 + depth

  for index = 1, sequence do
    bytes = bytes + pad + Perf.weight(value[index], depth + 1) + 8 + #tostring(index)
  end

  for key, item in pairs(value) do
    if not (type(key) == "number" and key >= 1 and key <= sequence) then
      local name = type(key) == "string" and string.format("[%q]", key) or "[" .. tostring(key) .. "]"

      bytes = bytes + pad + #name + 3 + Perf.weight(item, depth + 1) + 2
    end
  end

  return bytes
end

Perf.MAX_RUNS = 3

function Perf.keepRun(entry)
  local acc = account()

  if type(acc.perfRuns) ~= "table" then
    acc.perfRuns = {}
  end

  table.insert(acc.perfRuns, 1, entry)

  while #acc.perfRuns > Perf.MAX_RUNS do
    table.remove(acc.perfRuns)
  end

  return entry
end

function Perf.remaining()
  local data = account().perfRun

  if not runStart or type(data) ~= "table" or data.phase ~= PHASE_RUNNING then return nil end

  local left = (data.duration or 0) - (now() - runStart)

  return left > 0 and left or 0
end

local function buildHistory(slices)
  local out = { step = LIMITS.sampleEvery, count = #slices, kbs = {}, cpu = {}, mem = {}, rate = {} }

  for i = 1, #slices do
    local slice = slices[i]

    out.kbs[i] = slice.kbs

    for _, field in ipairs({ "cpu", "mem", "rate" }) do
      for folder in pairs(slice[field]) do
        if out[field][folder] == nil then
          out[field][folder] = {}

          for k = 1, #slices do
            out[field][folder][k] = 0
          end
        end
      end
    end
  end

  for i = 1, #slices do
    for _, field in ipairs({ "cpu", "mem", "rate" }) do
      for folder, series in pairs(out[field]) do
        series[i] = slices[i][field][folder] or 0
      end
    end
  end

  return out
end

function Perf.history()
  if runStart then return buildHistory(hist.slices) end

  local last = Perf.last()

  return PerfData.entryHistory(last, LIMITS.sampleEvery, LIMITS.historySlices)
end

local function recordSlice(t)
  local dt = hist.prevAt and t - hist.prevAt or 0

  if dt > 0 then
    local slice = { cpu = {}, mem = {}, rate = {}, kbs = 0 }

    for folder, ms in pairs(scratchRun) do
      if folder ~= TOTAL_KEY then
        slice.cpu[folder] = math.max(0, ms - (hist.prevCpu[folder] or 0)) / dt
      end
    end

    for folder, kb in pairs(hist.nowMem) do
      local change = (kb - (hist.prevMem[folder] or kb)) / dt

      slice.mem[folder] = kb
      slice.rate[folder] = change
      slice.kbs = slice.kbs + change
    end

    hist.slices[#hist.slices + 1] = slice

    while #hist.slices > LIMITS.historySlices do
      table.remove(hist.slices, 1)
    end
  end

  clear(hist.prevCpu)
  clear(hist.prevMem)

  for folder, ms in pairs(scratchRun) do
    hist.prevCpu[folder] = ms
  end

  for folder, kb in pairs(hist.nowMem) do
    hist.prevMem[folder] = kb
  end

  hist.prevAt = t
end

local function sampleRun()
  if not profiling() then return end

  local t = now()

  refreshCpu()
  refreshMemory()
  clear(scratchRun)

  hist.nowMem = hist.nowMem or {}
  clear(hist.nowMem)

  local totalMs = 0
  local memWindow = memRefAt and t - memRefAt or 0

  for index = 1, (GetNumAddOns and GetNumAddOns() or 0) do
    local folder = GetAddOnInfo(index)

    if folder and IsAddOnLoaded(index) then
      local ms = GetAddOnCPUUsage(index) or 0

      totalMs = totalMs + ms
      scratchRun[folder] = ms

      if GetAddOnMemoryUsage then
        hist.nowMem[folder] = GetAddOnMemoryUsage(index) or 0
      end

      if GetAddOnMemoryUsage and memRef[folder] and memWindow > 0 then
        local rate = ((GetAddOnMemoryUsage(index) or 0) - memRef[folder]) / memWindow

        if runGrowth[folder] == nil or rate > runGrowth[folder] then
          runGrowth[folder] = rate
        end
      end
    end
  end

  scratchRun[TOTAL_KEY] = totalMs
  recordSlice(t)
  runLastMs, runPeaks = PerfData.fold(runLastMs, scratchRun, runLastAt and t - runLastAt or 0, runPeaks)
  runLastAt = t
end


local OVERFLOW_KEY = "?"
local NO_NUMBER_KEY, OPS_CAP_KEY, SAMPLE_LENGTH = "~nonumber", "~cap", 24
local EVENT_ADDON, EVENT_CHANNEL = "CHAT_MSG_ADDON", "CHAT_MSG_CHANNEL"
local PIECE_BUS_EVENT, PIECE_BUS_TICK, PIECE_COST, PIECE_REFRESH = "bus_event", "bus_tick", "instrument", "refresh"
local strbyte, select, strmatch, strsub = string.byte, select, string.match, string.sub

local depth, nested, leaks = 0, 0, 0
local wraps = 0
local origEvent, origUpdate = nil, nil
local instrEvents = {}
local tickSlot = { ms = 0, calls = 0, hookMs = 0 }
local channelSlot = { ms = 0, calls = 0 }
local otherChannelSlot = { ms = 0, calls = 0 }
local channelNumber = nil
local flowPrefix = nil
local bridgePrefix = false
local samplesOpen, samplesTotal = 0, 0
local queueAtStart = { server = 0, channel = 0, whisper = 0 }
local lastInstr = nil
local refusedReason = nil

local PIECE_FRAME, PIECE_HANDLER, PIECE_HOOK = "frame", "handler", "hook"
local WEAK_KEYS = { __mode = "k" }
local S = { stamp = 1, touchedN = 0, overflow = false, touched = {}, handTouched = {}, handTouchedN = 0, handSlots = {},
  handPool = {}, handUsed = 0, tickSlots = {}, tickN = 0, curTop = nil, probes = 0, frzActive = false, frzPrimed = false,
  frzCarry = 0, frzStartAt = 0, frzLastHeap = 0, keptList = {}, rootFrame = {}, rootName = {}, rootDelta = {}, rootBase = {},
  rootSeen = {}, rootN = 0, rootMode = "off", rootPassMs = 0, frzN = 0, frzSum = 0,
  pend = {}, pendFrom = {}, pendEnd = {}, pendN = 0, all = { n = 0, t = {}, d = {}, sc = {}, f = {}, gs = {}, pp = {} }, lastAll = nil,
  gsLast = 0, ppLast = 0,
  frzLastClock = 0, frzLastAt = 0,
  hookIndex = {}, hookList = {}, hookN = 0, hookNest = {}, hookNestN = 0, orph = {}, orphN = 0, clockMark = nil,
  evFrame = {}, evNames = {}, evN = 0, evCost = 0, evSess = { {}, {} }, evSecs = { 0, 0 }, evOut = {}, evPick = {}, evBest = {},
  evScratch = {}, frzFps = nil, modSlots = setmetatable({}, WEAK_KEYS), modList = {}, modIndex = {}, modOther = nil,
  scanFn = nil, scanOwner = nil, scanEvents = {}, scanN = 0 }

local function accumulate(slot, own)
  if slot.stamp ~= S.stamp then
    slot.stamp, slot.fms, slot.fc = S.stamp, own, 1

    if S.touchedN < LIMITS.freezeSlots then
      S.touchedN = S.touchedN + 1
      S.touched[S.touchedN] = slot
    else
      S.overflow = true
    end
  else
    slot.fms, slot.fc = slot.fms + own, slot.fc + 1
  end
end

local function prepareHandlers()
  clear(S.handSlots)
  S.handUsed, S.handTouchedN = 0, 0

  for i = #S.handPool + 1, LIMITS.freezeHandlers do
    S.handPool[i] = { ms = 0, calls = 0 }
  end
end

local function releaseHandlers()
  clear(S.handSlots)
  clear(S.handPool)
  S.handUsed, S.handTouchedN = 0, 0
end

local function ownerLabel(owner)
  if type(owner) == "string" then return owner end

  if type(owner) == "table" then return tostring(owner.addonName or owner.name or "?") end

  return "?"
end

local function scanLook(event, candidate, owner)
  if candidate ~= S.scanFn or owner ~= S.scanOwner then return end

  local list, n = S.scanEvents, S.scanN

  for i = 1, n do
    if list[i] == event then return end
  end

  n = n + 1
  list[n], S.scanN = event, n
end

local function eventOf(fn, owner)
  S.scanFn, S.scanOwner, S.scanN = fn, owner, 0

  local bus = EbonAPI.Bus

  if bus and bus.eachHandler then bus.eachHandler(scanLook) end

  if EbonAPI.eachSubscription then EbonAPI.eachSubscription(scanLook) end

  local list, n = S.scanEvents, S.scanN

  S.scanFn, S.scanOwner, S.scanN = nil, nil, 0

  if n == 0 then return "~callback" end

  for i = 1, n do
    list[i] = tostring(list[i])
  end

  sort(list)

  local label = concat(list, "+")

  clear(list)

  return label
end

local function moduleSlotFor(fn, owner)
  local byOwner = S.modSlots[owner]

  if not byOwner then
    byOwner = setmetatable({}, WEAK_KEYS)
    S.modSlots[owner] = byOwner
  end

  local who = ownerLabel(owner)

  if who == EbonAPI.name then
    byOwner[fn] = false

    return false
  end

  local label = tostring(eventOf(fn, owner)) .. " \226\134\146 " .. who
  local slot = S.modIndex[label]

  if not slot then
    if #S.modList >= LIMITS.moduleSlots then
      slot = S.modOther

      if not slot then
        slot = { label = "~callback \226\134\146 ~other", ms = 0, calls = 0 }
        S.modOther = slot
        S.modList[#S.modList + 1] = slot
      end
    else
      slot = { label = label, ms = 0, calls = 0 }
      S.modIndex[label] = slot
      S.modList[#S.modList + 1] = slot
    end
  end

  byOwner[fn] = slot

  return slot
end

local function noteModule(slot, dt)
  local own = exclude(clock(), dt)

  slot.ms, slot.calls = slot.ms + own, slot.calls + 1
end

local function resetModules()
  clear(S.modSlots)
  clear(S.modList)
  clear(S.modIndex)
  S.modOther, modN = nil, 0
end

local function noteHandler(fn, owner, dt)
  if owner ~= nil then
    local byOwner = S.modSlots[owner]
    local module = byOwner and byOwner[fn]

    if module == nil then module = moduleSlotFor(fn, owner) end

    if module then noteModule(module, dt) end
  end

  local slot = S.handSlots[fn]

  if not slot then
    if S.handUsed >= LIMITS.freezeHandlers then return end

    slot = S.handPool[S.handUsed + 1]

    if not slot then return end

    S.handUsed = S.handUsed + 1
    slot.fn, slot.owner, slot.stamp = fn, owner, nil
    S.handSlots[fn] = slot
  end

  S.probes = S.probes + 1
  dt = dt > 0 and dt or 0
  slot.parent = S.curTop

  if not S.curTop and S.orphN < LIMITS.freezeHandlers then
    S.orphN = S.orphN + 1
    S.orph[S.orphN] = slot
  end

  if slot.stamp ~= S.stamp then
    slot.stamp, slot.fms, slot.fc = S.stamp, dt, 1
    S.handTouchedN = S.handTouchedN + 1
    S.handTouched[S.handTouchedN] = slot
  else
    slot.fms, slot.fc = slot.fms + dt, slot.fc + 1
  end
end

local function resetHooks()
  clear(S.hookIndex)
  clear(S.hookList)
  clear(S.hookNest)
  S.hookN, S.hookNestN, S.orphN = 0, 0, 0
end

local function hookSlot(path, key, owner)
  local byPath = S.hookIndex[path]
  local byKey = byPath and byPath[key]
  local slot = byKey and byKey[owner]

  if slot then return slot end

  if S.hookN >= LIMITS.freezeHooks then return nil end

  if not byPath then
    byPath = {}
    S.hookIndex[path] = byPath
  end

  if not byKey then
    byKey = {}
    byPath[key] = byKey
  end

  local label = tostring(path) .. "." .. tostring(key) .. (owner and (" @" .. tostring(owner)) or "")

  slot = { ms = 0, calls = 0, hookLabel = label, nest = { hookLabel = label } }
  byKey[owner] = slot
  S.hookN = S.hookN + 1
  S.hookList[S.hookN] = slot

  return slot
end

local function hookClock()
  local at = clock()

  if not S.clockMark or S.clockMark > S.orphN then
    S.clockMark = S.orphN
  end

  return at
end

local function noteHook(path, key, owner, dt)
  local slot = hookSlot(path, key, owner or false)
  local from = S.clockMark or S.orphN

  S.clockMark = nil

  if not slot then
    S.overflow = true
    S.orphN = 0

    return
  end

  S.probes = S.probes + 1
  dt = dt > 0 and dt or 0
  slot.ms = slot.ms + dt
  slot.calls = slot.calls + 1

  local parent = S.curTop

  if parent then
    local nest = slot.nest

    nest.parent = parent

    if nest.stamp ~= S.stamp then
      nest.stamp, nest.fms, nest.fc = S.stamp, dt, 1
      S.hookNestN = S.hookNestN + 1
      S.hookNest[S.hookNestN] = nest
    else
      nest.fms, nest.fc = nest.fms + dt, nest.fc + 1
    end
  else
    for i = from + 1, S.orphN do
      S.orph[i].parent = slot
    end

    if depth > 0 then
      tickSlot.hookMs = tickSlot.hookMs + dt

      if tickSlot.hookStamp ~= S.stamp then
        tickSlot.hookStamp, tickSlot.hookFms = S.stamp, dt
      else
        tickSlot.hookFms = tickSlot.hookFms + dt
      end
    end

    accumulate(slot, dt)
  end

  S.orphN = 0
end

local function closeTick(slot, t0, refreshed, ...)
  local own = clock() - t0 - (excludedAll - refreshed)

  own = own > 0 and own or 0
  slot.ms = slot.ms + own
  slot.calls = slot.calls + 1
  S.probes = S.probes + 1
  S.curTop = nil
  S.orphN = 0
  modN = 0
  accumulate(slot, own)

  return ...
end

local function makeTicker(id, owner, raw)
  local slot = S.tickSlots[id]

  if not slot then
    if S.tickN >= LIMITS.freezeTickers then
      if not S.tickOther then
        S.tickOther = { id = OVERFLOW_KEY, owner = owner, ms = 0, calls = 0 }
      end

      slot = S.tickOther
    else
      S.tickN = S.tickN + 1
      slot = { id = id, owner = owner, ms = 0, calls = 0 }
      S.tickSlots[id] = slot
    end
  end

  return function(...)
    S.curTop = slot

    return closeTick(slot, clock(), excludedAll, raw(...))
  end
end

local function groupSlot(row, field, countField, key, capKey)
  local group = row[field]

  if not group then
    group = {}
    row[field] = group
    row[countField] = 0
  end

  key = key or OVERFLOW_KEY
  capKey = capKey or OVERFLOW_KEY

  local slot = group[key]

  if slot then return slot end

  if row[countField] >= LIMITS.instrumentSub then
    key = capKey
    slot = group[key]
  end

  if not slot then
    slot = { ms = 0, calls = 0, event = row.event, key = key, group = field }
    group[key] = slot
    row[countField] = row[countField] + 1
  end

  return slot
end

local function noNumberSlot(row, text)
  local group = row.ops

  if not group then
    group = {}
    row.ops = group
    row.opsN = 0
  end

  local slot = group[NO_NUMBER_KEY]

  if not slot then
    slot = { ms = 0, calls = 0, event = row.event, key = NO_NUMBER_KEY, group = "ops",
      sample = type(text) == "string" and strsub(text, 1, SAMPLE_LENGTH) or nil }
    group[NO_NUMBER_KEY] = slot
  end

  return slot
end

local function slotFor(event, ...)
  if event == EVENT_CHANNEL then
    local number = select(8, ...)

    if channelNumber ~= nil and number == channelNumber then return channelSlot end

    return otherChannelSlot
  end

  local row = instrEvents[event]

  if not row then
    row = { ms = 0, calls = 0, n = 0, event = event }
    instrEvents[event] = row
  end

  if event ~= EVENT_ADDON then return row end

  local key, text = ...

  if key == flowPrefix then return groupSlot(row, "flow", "flowN", type(text) == "string" and strbyte(text, 1) or nil) end

  if key == bridgePrefix then
    local number = type(text) == "string" and tonumber(strmatch(text, "^%d+")) or nil

    if number == nil then return noNumberSlot(row, text) end

    return groupSlot(row, "ops", "opsN", number, OPS_CAP_KEY)
  end

  local sub = row.sub

  if not sub then
    sub = {}
    row.sub = sub
  end

  local slot = sub[key]

  if slot then return slot end

  local kind = type(key)

  if kind ~= "string" or row.n >= LIMITS.instrumentSub then
    key = OVERFLOW_KEY
    slot = sub[key]
  end

  if not slot then
    slot = { ms = 0, calls = 0, event = event, key = key }
    sub[key] = slot
    row.n = row.n + 1
  end

  return slot
end

local function finish(slot, t0, refreshed, ...)
  local own = clock() - t0 - (excludedAll - refreshed)

  own = own > 0 and own or 0
  slot.ms = slot.ms + own
  slot.calls = slot.calls + 1
  wraps = wraps + 1
  depth = 0
  S.curTop = nil
  S.orphN = 0
  modN = 0
  accumulate(slot, own)

  return ...
end

local function wrapEvent(self, event, ...)
  if depth > 0 then
    nested = nested + 1

    return origEvent(self, event, ...)
  end

  depth = 1

  local slot = slotFor(event, ...)

  S.curTop = slot

  return finish(slot, clock(), excludedAll, origEvent(self, event, ...))
end

local function wrapUpdate(self, elapsed)
  if depth > 0 then
    depth = 0
    leaks = leaks + 1
  end

  depth = 1
  S.curTop = nil

  return finish(tickSlot, clock(), excludedAll, origUpdate(self, elapsed))
end

local function noop() end

local PROBE_OWNER = { name = "PERF_PROBE" }

local function measureUnit()
  local keep = origEvent
  local n = LIMITS.instrumentUnitLoops

  origEvent = noop

  local t0 = clock()

  for _ = 1, n do
    wrapEvent(nil, "PERF_PROBE")
  end

  local spent = clock() - t0

  origEvent = keep
  instrEvents.PERF_PROBE = nil

  prepareHandlers()

  t0 = clock()

  for _ = 1, n do
    local began = clock()

    noteHandler(noop, PROBE_OWNER, clock() - began)
  end

  local probeSpent = clock() - t0

  releaseHandlers()
  resetModules()
  wraps, depth, nested, leaks, S.probes, S.curTop, excludedAll = 0, 0, 0, 0, 0, nil, 0

  return spent / n, n, probeSpent / n
end

local function calibrate()
  if not (profiling() and UpdateAddOnCPUUsage and GetAddOnCPUUsage) then return { possible = false } end

  local n = LIMITS.instrumentCalibrationLoops

  local update = refreshCpu(true)
  local before = GetAddOnCPUUsage(OWN_FOLDER) or 0
  local t0 = clock()

  for _ = 1, n do
    clock()
  end

  local loop = clock() - t0

  refreshCpu(true)

  local delta = (GetAddOnCPUUsage(OWN_FOLDER) or 0) - before
  local verdict = nil

  if type(update) == "number" and update > 0 and update >= loop * 0.25 then
    local excess = delta - loop

    if excess >= update * 0.5 then
      verdict = true
    elseif excess <= update * 0.1 then
      verdict = false
    end
  end

  return { possible = true, loops = n, loopMs = loop, cpuDeltaMs = delta, updateMs = update,
    updateBilled = verdict }
end

local function queueSent(into)
  local sent = EbonAPI.Queue and EbonAPI.Queue.sent

  into.server, into.channel, into.whisper = sent and sent.server or 0, sent and sent.channel or 0,
    sent and sent.whisper or 0
end

local shareAtStart = {}

local function shareRead(into)
  local share = EbonAPI.Share

  into.keys, into.ms, into.ignored, into.players = nil, nil, nil, nil

  if share and share.receiveStats then
    local received = share.receiveStats()

    if type(received) == "table" then
      into.keys, into.ms = received.keys, received.ms
    end
  end

  if share and share.ignoredStats then
    into.ignored, into.players = share.ignoredStats()
  end
end

local function shareDelta(from, to)
  if type(from) == "number" and type(to) == "number" then return to - from end

  return nil
end

function Instr.start()
  Instr.stop()
  lastInstr = nil
  refusedReason = nil

  local frame = EbonAPI.Bus and EbonAPI.Bus.frame

  clock = debugprofilestop

  if type(clock) ~= "function" then
    refusedReason = "noClock"
  elseif type(frame) ~= "table" then
    refusedReason = "noFrame"
  elseif not frame.GetScript then
    refusedReason = "noGetScript"
  elseif not profiling() then
    refusedReason = "noProfiler"
  end

  if refusedReason then return false end

  origEvent, origUpdate = frame:GetScript("OnEvent"), frame:GetScript("OnUpdate")

  if not origEvent or not origUpdate then
    refusedReason = origEvent and "noOnUpdate" or "noOnEvent"
    origEvent, origUpdate = nil, nil

    return false
  end

  clear(instrEvents)
  resetModules()
  tickSlot.ms, tickSlot.calls, tickSlot.hookMs = 0, 0, 0
  channelSlot.ms, channelSlot.calls = 0, 0
  otherChannelSlot.ms, otherChannelSlot.calls = 0, 0
  wraps, depth, nested, leaks = 0, 0, 0, 0
  refreshCpuMs, refreshCpuCalls, refreshMemMs, refreshMemCalls, excludedAll = 0, 0, 0, 0, 0
  samplesOpen, samplesTotal = 0, 0
  Frz.reset()

  local unit, unitLoops, probeUnit = measureUnit()
  local channel = EbonAPI.Channel

  channelNumber = channel and channel.index and channel.index() or nil
  channelSlot.event, channelSlot.key = EVENT_CHANNEL, "~channel " .. tostring(channelNumber)
  otherChannelSlot.event, otherChannelSlot.key = EVENT_CHANNEL, "~channelOther"
  flowPrefix = EbonAPI.Share and EbonAPI.Share.PREFIX or "EbonAPI"
  bridgePrefix = EbonAPI.Bridge and EbonAPI.Bridge.PREFIX or false
  queueSent(queueAtStart)
  shareRead(shareAtStart)
  metered = true
  Instr.unit, Instr.unitLoops, Instr.calibration = unit, unitLoops, calibrate()
  Instr.probeUnit = probeUnit
  Instr.frame = frame
  frame:SetScript("OnEvent", wrapEvent)
  frame:SetScript("OnUpdate", wrapUpdate)
  EbonAPI.fanoutProbe(noteHandler, clock)
  resetHooks()

  if EbonAPI.Ebonhold and EbonAPI.Ebonhold.hookProbe then
    EbonAPI.Ebonhold.hookProbe(noteHook, hookClock)
  end

  EbonAPI.Bus.wrapTickers(makeTicker)
  EbonAPI.LivingPage.kit.wrapClocks(makeTicker)
  Frz.start()
  pieceCall("place")
  Instr.active = true

  return true
end

local function noteWindow()
  local window = EbonAPI.Window
  local main = window and window.frame and window.frame()

  samplesTotal = samplesTotal + 1

  if main and main:IsShown() then
    samplesOpen = samplesOpen + 1
  end

  Frz.roots()
end

local function flowLabel(byte)
  if type(byte) == "number" and byte >= 33 and byte <= 126 then return EVENT_ADDON .. " [" .. flowPrefix .. " " .. string.char(byte) .. "]" end

  return EVENT_ADDON .. " [" .. flowPrefix .. " " .. tostring(byte) .. "]"
end

local function opLabel(opcode, slot)
  local opcodes = EbonAPI.Opcodes

  if opcode == NO_NUMBER_KEY then
    local label = EVENT_ADDON .. " [" .. L.PERFPAGE_AAM0x9_NONUMBER .. "]"

    return slot and slot.sample and (label .. ' "' .. slot.sample .. '"') or label
  end

  if opcode == OPS_CAP_KEY then return EVENT_ADDON .. " [" .. L.PERFPAGE_AAM0x9_CAP .. "]" end

  if opcode == OVERFLOW_KEY or not opcodes then return EVENT_ADDON .. " [" .. bridgePrefix .. " " .. tostring(opcode) .. "]" end

  return EVENT_ADDON .. " [" .. bridgePrefix .. " " .. opcodes.describe(opcode) .. "]"
end

local function slotLabel(slot)
  if slot.hookLabel then return slot.hookLabel end

  if slot.id ~= nil then return tostring(slot.id) end

  if slot == tickSlot then return "~tickLoop" end

  local event = slot.event

  if event == nil then return "~unknown" end

  if slot.group == "ops" then return opLabel(slot.key, slot) end

  if slot.group == "flow" then return slot.key == OVERFLOW_KEY and (event .. " [" .. flowPrefix .. " " .. OVERFLOW_KEY .. "]") or flowLabel(slot.key) end

  if slot.key ~= nil then return event .. " [" .. tostring(slot.key) .. "]" end

  return event
end

local function resolveName(slot)
  local fn = slot.fn

  for _, list in pairs(functions) do
    for i = 1, #list do
      if list[i].fn == fn then return list[i].name end
    end
  end

  local found = nil

  local function look(event, candidate, owner, ranks)
    ranks[event] = (ranks[event] or 0) + 1

    if not found and candidate == fn then
      found = tostring(event) .. " @" .. ownerLabel(owner) .. " #" .. ranks[event]
    end
  end

  local busRanks, apiRanks = {}, {}

  if EbonAPI.Bus and EbonAPI.Bus.eachHandler then
    EbonAPI.Bus.eachHandler(function(event, candidate, owner)
      look(event, candidate, owner, busRanks)
    end)
  end

  if not found and EbonAPI.eachSubscription then
    EbonAPI.eachSubscription(function(event, candidate, owner)
      look(event, candidate, owner, apiRanks)
    end)
  end

  return found or ("? @" .. ownerLabel(slot.owner))
end

do
local function readRoots()
  for i = 1, S.rootN do
    local frame = S.rootFrame[i]
    local cpu = GetFrameCPUUsage(frame, true) or 0

    S.rootDelta[i] = cpu - S.rootBase[frame]
    S.rootBase[frame] = cpu
  end
end

local function addRoot(frame, name, onlyShown)
  if type(frame) ~= "table" or S.rootSeen[frame] then return end

  if onlyShown and not (frame.IsShown and frame:IsShown()) then return end

  S.rootSeen[frame] = true
  S.rootN = S.rootN + 1
  S.rootFrame[S.rootN], S.rootName[S.rootN] = frame, name or frame.id

  if S.rootBase[frame] == nil then
    S.rootBase[frame] = GetFrameCPUUsage(frame, true) or 0
  end
end

local function buildRoots(onlyShown)
  clear(S.rootSeen)
  S.rootN = 0

  local windows = EbonAPI.Windows and EbonAPI.Windows.all and EbonAPI.Windows.all()

  for i = 1, windows and #windows or 0 do
    addRoot(windows[i], nil, onlyShown)
  end

  for _, list in pairs(tracked) do
    for i = 1, #list do
      addRoot(list[i].frame, list[i].name, onlyShown)
    end
  end

  for i = 1, S.rootN do
    if type(S.rootName[i]) ~= "string" then
      S.rootName[i] = tostring(S.rootName[i] or "~unknown")
    end
  end
end

local function timeRoots()
  local t0 = clock()

  readRoots()

  return clock() - t0
end

function Frz.roots()
  if S.frzActive and S.rootMode ~= "off" then
    buildRoots(S.rootMode == "shown")
  end
end

local function byMs(a, b)
  return a.ms > b.ms
end

local function byFms(a, b)
  return a.fms > b.fms
end

local function syncFz()
  local fz = S.runFz

  if fz then
    fz.n, fz.sum, fz.kept, fz.self, fz.roots = S.frzN, S.frzSum, #S.keptList, Frz.selfMs, S.rootMode
    fz.pass = math.floor(S.rootPassMs * 1000 + 0.5)
    fz.all = PerfData.encodeFreezeAll(S.all)
  end
end

local function windowContext(g)
  local windows = EbonAPI.Windows and EbonAPI.Windows.all and EbonAPI.Windows.all()
  local shown = {}

  for i = 1, windows and #windows or 0 do
    local frame = windows[i]

    if type(frame) == "table" and frame.id and frame.IsShown and frame:IsShown() then
      shown[#shown + 1] = tostring(frame.id)
    end
  end

  g.wins = #shown > 0 and concat(shown, "+") or nil

  local window = EbonAPI.Window

  if window and window.selected then
    local owner, key = window.selected()

    g.page = (owner ~= nil and key ~= nil) and (tostring(owner) .. "/" .. tostring(key)) or nil
  end

  g.zone = GetRealZoneText and GetRealZoneText() or nil
end

local FREEZE_LOAD_GUARD = 2
local FREEZE_ALL_CAP = 4000

local function keptSlot(g)
  for i = 1, #S.keptList do
    if S.keptList[i] == g then return i end
  end

  return nil
end

local function reencode(g)
  local lines = S.runFz and S.runFz.list
  local slot = keptSlot(g)

  if slot and lines then
    lines[slot] = PerfData.encodeFreeze(g)
  end
end

local function completeGel(g, from, s)
  local n = Rec.n
  local row = nil

  for r = s - 1, 1, -1 do
    if Rec.fresh[r] == 1 and Rec.at[r] <= from then
      row = r

      break
    end
  end

  if not row or not keptSlot(g) then return end

  local list, total = {}, 0
  local cur, prev = (s - 1) * n, (row - 1) * n

  for a = 1, n do
    local delta = Rec.cpu[cur + a] - Rec.cpu[prev + a]

    total = total + delta

    if delta > 0 then
      list[#list + 1] = { id = Rec.folder[a], ms = delta }
    end
  end

  table.sort(list, byMs)

  for i = #list, LIMITS.freezePieces + 1, -1 do
    list[i] = nil
  end

  g.addons, g.addonsMs, g.addonsWindow = list, total, (Rec.at[s] - Rec.at[row]) * 1000

  if GetScriptCPUUsage then
    local outside = Rec.sc[s] - Rec.sc[row] - total

    g.outside = outside > 0 and outside or 0
  end

  reencode(g)
end

function Frz.settle(s)
  local waiting = S.pendN

  if waiting == 0 then return end

  local keep = 0

  for i = 1, waiting do
    local g, from, to = S.pend[i], S.pendFrom[i], S.pendEnd[i]

    if Rec.at[s] < to then
      keep = keep + 1
      S.pend[keep], S.pendFrom[keep], S.pendEnd[keep] = g, from, to
    else
      completeGel(g, from, s)
    end
  end

  for i = waiting, keep + 1, -1 do
    S.pend[i], S.pendFrom[i], S.pendEnd[i] = nil, nil, nil
  end

  S.pendN = keep
end

function Frz.topEvents(counts, names, n, limit)
  local out, pick, best = S.evOut, S.evPick, S.evBest

  if not names then
    names, n = S.evScratch, 0

    for key, count in pairs(counts) do
      if count > 0 then
        n = n + 1
        names[n] = key
      end
    end
  end

  local m = 0

  for _ = 1, limit do
    local pickKey, pickCount = nil, 0

    for i = 1, n do
      local key = names[i]
      local count = counts[key]

      if not pick[key] and count > 0 and (count > pickCount or (count == pickCount and key < pickKey)) then
        pickKey, pickCount = key, count
      end
    end

    if not pickKey then break end

    pick[pickKey] = true
    m = m + 1
    best[m] = pickKey
    out[m] = pickKey .. ":" .. pickCount
  end

  for i = 1, m do
    pick[best[i]] = nil
  end

  return concat(out, ",", 1, m)
end

function Frz.context(g)
  local total = 0

  for i = 1, S.evN do
    total = total + S.evFrame[S.evNames[i]]
  end

  g.ev, g.evTop = total, Frz.topEvents(S.evFrame, S.evNames, S.evN, 5)
  g.fps = GetFramerate and S.frzFps or nil

  g.gsMs, g.ppN = S.gsDelta, S.ppDelta

  local raid = GetNumRaidMembers and GetNumRaidMembers() or 0

  if raid <= 0 then
    raid = GetNumPartyMembers and GetNumPartyMembers() or 0
  end

  g.raid = raid

  if WorldFrame and WorldFrame.GetChildren then
    local plates = 0
    local kids = { WorldFrame:GetChildren() }

    for i = 1, #kids do
      local kid = kids[i]

      if kid.IsVisible and kid:IsVisible() and kid:GetName() == nil then
        plates = plates + 1
      end
    end

    g.plates = plates
  end
end

function Frz.record(d, sc, hd, jumped, from, at)
  local g = { t = at - S.frzStartAt, d = d, sc = sc, hd = hd, combat = inCombat(), overflow = S.overflow }
  local pieces = {}
  local loop = 0

  for i = 1, S.touchedN do
    local slot = S.touched[i]

    if slot.hookLabel then
      pieces[#pieces + 1] = { kind = PIECE_HOOK, ms = slot.fms, calls = slot.fc, count = 1, label = slot.hookLabel }
    elseif slot == tickSlot then
      loop = loop + slot.fms
    elseif slot.id ~= nil then
      loop = loop - slot.fms
      pieces[#pieces + 1] = { kind = PIECE_BUS_TICK, ms = slot.fms, calls = slot.fc, count = 1, label = slotLabel(slot) }
    else
      pieces[#pieces + 1] = { kind = PIECE_BUS_EVENT, ms = slot.fms, calls = slot.fc, count = 1, label = slotLabel(slot) }
    end
  end

  if tickSlot.hookStamp == S.stamp then
    loop = loop - tickSlot.hookFms
  end

  if loop > 0.0005 then
    pieces[#pieces + 1] = { kind = PIECE_BUS_TICK, ms = loop, calls = tickSlot.stamp == S.stamp and tickSlot.fc or 0,
      count = 1, label = "~tickLoop" }
  end

  for i = 1, S.rootN do
    if S.rootDelta[i] > 0 then
      pieces[#pieces + 1] = { kind = PIECE_FRAME, ms = S.rootDelta[i], calls = 0, count = 1, label = S.rootName[i] }
    end
  end

  local lua = 0

  for i = 1, #pieces do
    lua = lua + pieces[i].ms
  end

  table.sort(pieces, byMs)

  local top = {}

  for i = 1, math.min(#pieces, LIMITS.freezePieces) do
    top[i] = pieces[i]
  end

  local handlers = {}

  for i = 1, S.handTouchedN do
    handlers[i] = S.handTouched[i]
  end

  for i = 1, S.hookNestN do
    handlers[#handlers + 1] = S.hookNest[i]
  end

  table.sort(handlers, byFms)

  local inside = {}

  for i = 1, math.min(#handlers, LIMITS.freezePieces) do
    local slot = handlers[i]

    inside[i] = { kind = slot.hookLabel and PIECE_HOOK or PIECE_HANDLER, ms = slot.fms, calls = slot.fc, count = 1,
      label = (slot.parent and slotLabel(slot.parent) or "~unknown") .. " > " .. (slot.hookLabel or resolveName(slot)) }
  end

  local row = instrEvents.PLAYER_ENTERING_WORLD

  g.loading = (row ~= nil and row.stamp ~= nil and row.stamp >= S.stamp - 1)
    or (S.frzReload and g.t - d / 1000 < FREEZE_LOAD_GUARD) or false
  g.reset = jumped or lua > d * 1.02 + 1
  g.lua, g.top, g.inside = lua, top, inside

  local top = pieceCall("top", LIMITS.freezePieces)
  local parts = {}

  for i = 1, top and #top or 0 do
    parts[i] = string.format("%s:%d:%.2f", (string.gsub(top[i].label, ",", " ")), top[i].calls, top[i].net)
  end

  g.pcs = concat(parts, ",")
  windowContext(g)
  Frz.context(g)
  S.frzN, S.frzSum = S.frzN + 1, S.frzSum + d

  local all = S.all
  local n = all.n + 1

  if n <= FREEZE_ALL_CAP then
    all.n = n
    all.t[n], all.d[n], all.sc[n] = math.floor(g.t * 10 + 0.5), math.floor(d + 0.5), math.floor((sc or 0) + 0.5)
    all.f[n] = (g.combat and 1 or 0) + (g.loading and 2 or 0)
    all.gs[n], all.pp[n] = math.floor((g.gsMs or 0) * 10 + 0.5), g.ppN or 0
    S.lastAll = n
  else
    S.lastAll = nil
  end

  local line = PerfData.encodeFreeze(g)
  local lines = S.runFz and S.runFz.list
  local slotIndex = nil

  if #S.keptList < LIMITS.freezesKept then
    slotIndex = #S.keptList + 1
  else
    local shortest = 1

    for i = 2, #S.keptList do
      if S.keptList[i].d < S.keptList[shortest].d then
        shortest = i
      end
    end

    if d > S.keptList[shortest].d then
      slotIndex = shortest
    end
  end

  S.lastFz = g

  if slotIndex then
    S.keptList[slotIndex] = g

    if lines then
      lines[slotIndex] = line
    end

    if Rec.n > 0 then
      local p = S.pendN + 1

      S.pendN = p
      S.pend[p], S.pendFrom[p], S.pendEnd[p] = g, from, at
    end
  end

  syncFz()
end

local Tr = { on = false, posed = false, ppPosed = false, started = false, orig = nil, read = nil, ms0 = 0, calls0 = 0, msB = 0, callsB = 0,
  n = 0, ms = 0, missN = 0, missMs = 0, pp = 0, callers = {}, callerN = 0, others = nil }

Perf.TRAP_NOTABLE_MS = 2
Perf.TRAP_NOTABLE_BYTES = 4096
Perf.TRAP_MAX_CALLERS = 200
Perf.TRAP_PATTERN_CHARS = 48

local function noRead()
  return 0, 0
end

local function trapNote(stack, dms, size, pat)
  local who = "?"

  for line in string.gmatch(stack or "", "[^\n]+") do
    if strsub(line, 1, 3) ~= "[C]" then
      who = strsub(line, 1, 120)

      break
    end
  end

  pat = type(pat) == "string" and strsub(pat, 1, Perf.TRAP_PATTERN_CHARS) or nil

  local e = Tr.callers[who]

  if not e then
    if Tr.callerN >= Perf.TRAP_MAX_CALLERS then
      local o = Tr.others

      if not o then
        o = { n = 0, ms = 0, max = 0, size = 0 }
        Tr.others = o
      end

      o.n, o.ms = o.n + 1, o.ms + dms
      o.max = dms > o.max and dms or o.max
      o.size = size > o.size and size or o.size

      return
    end

    e = { who = who, n = 0, ms = 0, max = 0, size = -1 }
    Tr.callers[who] = e
    Tr.callerN = Tr.callerN + 1
  end

  e.n, e.ms = e.n + 1, e.ms + dms
  e.max = dms > e.max and dms or e.max

  if size > e.size then
    e.size, e.pat = size, pat
  end
end

function Perf.trapHook(subject, pattern)
  if not Tr.on then return end

  local ms, calls = Tr.read(Tr.orig, false)

  ms, calls = ms or 0, calls or 0

  local dc, dms = calls - Tr.calls0, ms - Tr.ms0

  Tr.ms0, Tr.calls0 = ms, calls

  if dc > 1 then
    Tr.missN, Tr.missMs = Tr.missN + dc, Tr.missMs + dms

    return
  end

  Tr.n, Tr.ms = Tr.n + 1, Tr.ms + dms

  local size = type(subject) == "string" and #subject or 0

  if dms < Perf.TRAP_NOTABLE_MS and size < Perf.TRAP_NOTABLE_BYTES then return end

  trapNote(debugstack(2, 4, 0), dms, size, pattern)
end

function Perf.ppHook()
  if Tr.on then
    Tr.pp = Tr.pp + 1
  end
end

function Perf.trapPose()
  if not Tr.posed then
    Tr.posed = true
    Tr.orig = string.gsub

    if _G.gsub then
      hooksecurefunc("gsub", Perf.trapHook)
    end

    hooksecurefunc(string, "gsub", Perf.trapHook)
  end

  if not Tr.ppPosed and type(PrimaryProfession_Update) == "function" then
    Tr.ppPosed = true
    hooksecurefunc("PrimaryProfession_Update", Perf.ppHook)
  end
end

function Perf.trapPrepare()
  local data = account().perfRun

  if type(data) == "table" and data.phase == PHASE_ARMED then
    Perf.trapPose()
  end
end

function Perf.trapStart()
  Perf.trapPose()

  Tr.read = GetFunctionCPUUsage or noRead
  Tr.ms0, Tr.calls0 = Tr.read(Tr.orig, false)
  Tr.ms0, Tr.calls0 = Tr.ms0 or 0, Tr.calls0 or 0
  Tr.msB, Tr.callsB = Tr.ms0, Tr.calls0
  Tr.n, Tr.ms, Tr.missN, Tr.missMs, Tr.pp = 0, 0, 0, 0, 0
  Tr.callers, Tr.callerN, Tr.others = {}, 0, nil
  Tr.started, Tr.on = true, true
end

function Perf.trapStop()
  Tr.on = false
end

function Perf.trapTotals()
  if not Tr.started then return nil end

  local ms, calls = Tr.read(Tr.orig, false)

  return (ms or 0) - Tr.msB, (calls or 0) - Tr.callsB
end

function Perf.ppCount()
  return Tr.pp
end

local function byTrapMs(a, b)
  if a.ms ~= b.ms then return a.ms > b.ms end

  return a.who < b.who
end

function Perf.trapReport()
  local list = {}

  for _, e in pairs(Tr.callers) do
    list[#list + 1] = e
  end

  table.sort(list, byTrapMs)

  local profMs, profCalls = Perf.trapTotals()

  return { profCalls = profCalls or 0, profMs = profMs or 0, calls = Tr.n, ms = Tr.ms, missMs = Tr.missMs, missN = Tr.missN,
    callers = list, others = Tr.others }
end

local function frzTick(_, elapsed)
  local t0, r0 = clock(), excludedAll
  local at = now()
  local heap = collectgarbage("count")
  local sc = GetScriptCPUUsage and GetScriptCPUUsage() or nil

  readRoots()
  pieceCall("retry")

  local late = S.lastFz

  if late then
    local event = instrEvents.PLAYER_ENTERING_WORLD

    S.lastFz = nil

    if not late.loading and event ~= nil and event.stamp == S.stamp then
      late.loading = true

      if S.lastAll then
        S.all.f[S.lastAll] = S.all.f[S.lastAll] + 2
      end

      reencode(late)
    end
  end

  local scDelta = (sc and S.frzLastSc) and sc - S.frzLastSc or nil

  local gsNow, ppNow = Perf.trapTotals(), Tr.pp

  if gsNow then
    local dg, dp = gsNow - S.gsLast, ppNow - S.ppLast

    S.gsDelta, S.ppDelta = dg > 0 and dg or 0, dp > 0 and dp or 0
    S.gsLast, S.ppLast = gsNow, ppNow
  end

  if S.frzPrimed then
    S.evCost = S.evCost + (pieceCall("takeCost") or 0)

    local gap = t0 - S.frzLastClock
    local jumped = gap < 0
    local d = (jumped and elapsed * 1000 or gap) - S.frzCarry - S.evCost

    if d >= LIMITS.freezeMs then
      Frz.record(d, scDelta, heap - S.frzLastHeap, jumped, S.frzLastAt, at)
    end
  end

  S.frzPrimed, S.frzLastHeap, S.frzLastSc, S.frzLastClock, S.frzLastAt = true, heap, sc, t0, at

  for i = 1, S.evN do
    S.evFrame[S.evNames[i]] = 0
  end

  local mode = inCombat() and 2 or 1

  S.evN, S.evSecs[mode] = 0, S.evSecs[mode] + elapsed
  S.frzFps = GetFramerate and GetFramerate() or nil
  S.stamp, S.touchedN, S.handTouchedN, S.overflow = S.stamp + 1, 0, 0, false
  S.hookNestN, S.orphN = 0, 0
  pieceCall("frame", elapsed)

  local refreshed = excludedAll - r0
  local own = clock() - t0 - refreshed

  own = own > 0 and own or 0
  Frz.selfMs = Frz.selfMs + own + S.evCost
  S.evCost = 0
  S.frzCarry = own + refreshed
end

function Frz.reset()
  clear(S.tickSlots)
  S.tickN, S.tickOther, S.probes, S.curTop = 0, nil, 0, nil
  tickSlot.stamp, tickSlot.fms, tickSlot.fc, tickSlot.hookStamp = nil, nil, nil, nil
  S.clockMark = nil
  S.stamp, S.touchedN, S.handTouchedN, S.overflow = S.stamp + 1, 0, 0, false
  S.hookNestN, S.orphN = 0, 0
end

function Frz.start()
  local frame = Frz.frame

  if not frame then
    frame = CreateFrame("Frame")
    Frz.frame = frame
  end

  local counter = Frz.evFrame

  if not counter then
    counter = CreateFrame("Frame")
    counter:Hide()
    counter:SetScript("OnEvent", function(_, event)
      local t0 = clock()
      local count = S.evFrame[event] or 0

      if count == 0 then
        S.evN = S.evN + 1
        S.evNames[S.evN] = event
      end

      S.evFrame[event] = count + 1

      local session = S.evSess[inCombat() and 2 or 1]

      session[event] = (session[event] or 0) + 1
      S.evCost = S.evCost + clock() - t0
    end)
    Frz.evFrame = counter
  end

  prepareHandlers()
  Frz.reset()

  for i = #S.keptList, 1, -1 do
    S.keptList[i] = nil
  end

  S.frzN, S.frzSum, Frz.selfMs = 0, 0, 0
  S.frzStartAt = now()
  S.frzReload, S.reloaded, S.lastFz = S.reloaded, nil, nil
  S.frzPrimed, S.frzCarry = false, 0
  clear(S.pend)
  clear(S.pendFrom)
  clear(S.pendEnd)
  clear(S.all.t)
  clear(S.all.d)
  clear(S.all.sc)
  clear(S.all.f)
  clear(S.all.gs)
  clear(S.all.pp)
  S.pendN, S.all.n, S.lastAll = 0, 0, nil
  S.gsLast, S.ppLast, S.gsDelta, S.ppDelta = Perf.trapTotals() or 0, Perf.ppCount(), nil, nil
  S.frzLastClock, S.frzLastAt = 0, 0
  clear(S.evFrame)
  clear(S.evSess[1])
  clear(S.evSess[2])
  S.evN, S.evCost, S.evSecs[1], S.evSecs[2], S.frzFps = 0, 0, 0, 0, nil
  counter:RegisterAllEvents()
  S.frzLastHeap = collectgarbage("count")
  S.frzLastSc = GetScriptCPUUsage and GetScriptCPUUsage() or nil
  S.rootMode, S.rootN, S.rootPassMs = "off", 0, 0
  clear(S.rootBase)

  if GetFrameCPUUsage then
    buildRoots(false)
    S.rootMode = "all"
    S.rootPassMs = timeRoots()

    if S.rootPassMs > LIMITS.freezePassBudgetMs then
      buildRoots(true)
      S.rootMode = "shown"
      S.rootPassMs = timeRoots()

      if S.rootPassMs > LIMITS.freezePassBudgetMs then
        S.rootMode, S.rootN = "off", 0
      end
    end
  end

  local data = account().perfRun

  S.runFz = nil

  if type(data) == "table" then
    S.runFz = { fmt = 2, th = LIMITS.freezeMs, n = 0, sum = 0, kept = 0, pass = 0, roots = S.rootMode, self = 0, list = {} }
    data.fz = S.runFz
    syncFz()
  end

  S.frzActive = true
  frame:SetScript("OnUpdate", frzTick)
  frame:Show()
end

function Frz.stop()
  if Frz.evFrame then
    Frz.evFrame:UnregisterAllEvents()
  end

  if not S.frzActive then return end

  S.frzActive = false

  local frame = Frz.frame

  if frame then
    frame:SetScript("OnUpdate", nil)
    frame:Hide()
  end

  syncFz()
  releaseHandlers()
end

function Frz.entry()
  if not S.runFz then return nil end

  return { fmt = 2, th = LIMITS.freezeMs, n = S.frzN, sum = S.frzSum, kept = #S.keptList, pass = math.floor(S.rootPassMs * 1000 + 0.5),
    roots = S.rootMode, self = Frz.selfMs, list = PerfData.encodeFreezes(S.keptList),
    evc = Frz.topEvents(S.evSess[2], nil, 0, 10), evo = Frz.topEvents(S.evSess[1], nil, 0, 10),
    evcs = math.floor(S.evSecs[2] * 10 + 0.5) / 10, evos = math.floor(S.evSecs[1] * 10 + 0.5) / 10,
    all = PerfData.encodeFreezeAll(S.all) }
end

function Frz.clear()
  Frz.stop()
  Frz.reset()

  for i = #S.keptList, 1, -1 do
    S.keptList[i] = nil
  end

  clear(S.rootBase)
  clear(S.rootSeen)
  S.rootN, S.rootMode, S.rootPassMs = 0, "off", 0
  S.frzN, S.frzSum, Frz.selfMs = 0, 0, 0
  S.runFz = nil
end
end

local function collect()
  local pieces, generic = {}, {}

  local function add(label, kind, slot, key)
    if slot.calls > 0 then
      pieces[#pieces + 1] = { label = label, kind = kind, ms = slot.ms, calls = slot.calls, count = 1 }

      if key == OVERFLOW_KEY or key == NO_NUMBER_KEY or key == OPS_CAP_KEY then
        generic[#generic + 1] = { label = label, calls = slot.calls }
      end
    end
  end

  for event, row in pairs(instrEvents) do
    if row.sub or row.flow or row.ops then
      for key, slot in pairs(row.sub or {}) do
        add(event .. " [" .. tostring(key) .. "]", PIECE_BUS_EVENT, slot, key)
      end

      for key, slot in pairs(row.flow or {}) do
        add(key == OVERFLOW_KEY and (event .. " [" .. flowPrefix .. " " .. OVERFLOW_KEY .. "]") or flowLabel(key),
          PIECE_BUS_EVENT, slot, key)
      end

      for key, slot in pairs(row.ops or {}) do
        add(opLabel(key, slot), PIECE_BUS_EVENT, slot, key)
      end
    else
      add(event, PIECE_BUS_EVENT, row)
    end
  end

  add(EVENT_CHANNEL .. " [~channel " .. tostring(channelNumber) .. "]", PIECE_BUS_EVENT,
    channelSlot)
  add(EVENT_CHANNEL .. " [~channelOther]", PIECE_BUS_EVENT, otherChannelSlot)
  local rest = tickSlot.ms - tickSlot.hookMs

  for _, slot in pairs(S.tickSlots) do
    rest = rest - slot.ms
    add(tostring(slot.id), PIECE_BUS_TICK, slot)
  end

  if S.tickOther then
    rest = rest - S.tickOther.ms
    add(tostring(S.tickOther.id), PIECE_BUS_TICK, S.tickOther)
  end

  if tickSlot.calls > 0 then
    pieces[#pieces + 1] = { label = "~tickLoop", kind = PIECE_BUS_TICK, ms = rest > 0 and rest or 0,
      calls = tickSlot.calls, count = 1 }
  end

  for i = 1, S.hookN do
    add(S.hookList[i].hookLabel, PIECE_HOOK, S.hookList[i])
  end

  for i = 1, #S.modList do
    add(S.modList[i].label, PIECE_BUS_EVENT, S.modList[i])
  end

  return pieces, generic
end

function Instr.stop()
  if not Instr.active then return end

  Instr.active = false
  metered = false
  EbonAPI.fanoutProbe(nil)

  if EbonAPI.Ebonhold and EbonAPI.Ebonhold.hookProbe then
    EbonAPI.Ebonhold.hookProbe(nil)
  end

  EbonAPI.Bus.wrapTickers(nil)
  EbonAPI.LivingPage.kit.wrapClocks(nil)
  Frz.stop()
  pieceCall("remove")

  local frame = Instr.frame

  if frame:GetScript("OnEvent") == wrapEvent then
    frame:SetScript("OnEvent", origEvent)
  end

  if frame:GetScript("OnUpdate") == wrapUpdate then
    frame:SetScript("OnUpdate", origUpdate)
  end

  local pieces, generic = collect()

  resetHooks()

  local sent = {}

  queueSent(sent)

  for field, value in pairs(sent) do
    sent[field] = value - queueAtStart[field]
  end

  local shareNow = {}

  shareRead(shareNow)

  lastInstr = { shareKeys = shareDelta(shareAtStart.keys, shareNow.keys), shareMs = shareDelta(shareAtStart.ms, shareNow.ms),
    shareIgnored = shareDelta(shareAtStart.ignored, shareNow.ignored),
    shareIgnoredPlayers = shareDelta(shareAtStart.players, shareNow.players), pieces = pieces, generic = generic, wraps = wraps, probes = S.probes, probeUnit = Instr.probeUnit, unitMs = Instr.unit, unitLoops = Instr.unitLoops,
    calibration = Instr.calibration, nested = nested, leaks = leaks, samplesOpen = samplesOpen,
    samplesTotal = samplesTotal, queueSent = sent,
    refresh = { cpuMs = refreshCpuMs, cpuCalls = refreshCpuCalls, memoryMs = refreshMemMs,
      memoryCalls = refreshMemCalls } }
  Instr.frame, origEvent, origUpdate = nil, nil, nil
  clear(instrEvents)
  resetModules()
end

local function familyCpu(rows, out)
  out = out or { own = 0, family = 0 }

  for i = 1, #rows do
    local row = rows[i]

    if row.kind == "addon" and type(row.id) == "string" and row.ms then
      if row.id == OWN_FOLDER then
        out.own = out.own + row.ms
        out.family = out.family + row.ms
      elseif string.sub(row.id, 1, #OWN_FOLDER + 1) == OWN_FOLDER .. "-" then
        out.family = out.family + row.ms
      end
    end

    if row.children then
      familyCpu(row.children, out)
    end
  end

  return out
end

local function instrumentExtra(rows)
  local data = lastInstr

  lastInstr = nil

  if not data then
    local refused = refusedReason

    refusedReason = nil

    return nil, refused and { instrumentRefused = refused } or nil
  end

  local cpu = familyCpu(rows)
  local cost = data.wraps * data.unitMs + data.probes * data.probeUnit + Frz.selfMs
  local refresh = data.refresh
  local refreshMs = refresh.cpuMs + refresh.memoryMs
  local sum = cost + refreshMs

  for i = 1, #data.pieces do
    sum = sum + data.pieces[i].ms
  end

  local scale = (sum > cpu.own and sum > 0) and cpu.own / sum or 1

  for i = 1, #data.pieces do
    data.pieces[i].ms = data.pieces[i].ms * scale
  end

  cost = cost * scale

  local costs = { { label = "~instrument", kind = PIECE_COST, ms = cost, calls = data.wraps, count = 1 } }

  if refresh.cpuCalls + refresh.memoryCalls > 0 then
    costs[2] = { label = "~refresh", kind = PIECE_REFRESH, ms = refreshMs * scale,
      calls = refresh.cpuCalls + refresh.memoryCalls, count = 1 }
  end

  local shown = sum * scale

  return { pieces = data.pieces, costs = costs },
    { inclusive = true, attributedMs = shown,
      cpuOwnMs = cpu.own, cpuFamilyMs = cpu.family, wraps = data.wraps, unitMs = data.unitMs,
      unitLoops = data.unitLoops, costMs = cost, scale = scale, calibration = data.calibration,
      generic = data.generic, nested = data.nested, leaks = data.leaks, samplesOpen = data.samplesOpen,
      samplesTotal = data.samplesTotal, queueSent = data.queueSent, refresh = refresh,
      shareKeys = data.shareKeys, shareMs = data.shareMs, shareIgnored = data.shareIgnored,
      shareIgnoredPlayers = data.shareIgnoredPlayers }
end

local function recordFill(t, size)
  for i = 1, size do
    t[i] = 0
  end
end

function Rec.start(duration)
  local n = 0

  clear(Rec.index)
  clear(Rec.folder)

  for index = 1, (GetNumAddOns and GetNumAddOns() or 0) do
    local folder = GetAddOnInfo(index)

    if folder and IsAddOnLoaded(index) then
      n = n + 1
      Rec.index[n], Rec.folder[n] = index, folder
    end
  end

  local span = type(duration) == "number" and duration > 0 and duration or 0

  Rec.n = n
  Rec.cap = math.floor(span / LIMITS.recordEvery) + 3
  Rec.memCap = math.floor(span / LIMITS.memoryEvery) + 3
  recordFill(Rec.at, Rec.cap)
  recordFill(Rec.heap, Rec.cap)
  recordFill(Rec.cpu, Rec.cap * n)
  recordFill(Rec.sc, Rec.cap)
  recordFill(Rec.fresh, Rec.cap)
  recordFill(Rec.memAt, Rec.memCap)
  recordFill(Rec.mem, Rec.memCap * n)
  Rec.count, Rec.memCount, Rec.dropped = 0, 0, 0
  Rec.startAt = now()
  Rec.nextMem = LIMITS.memoryEvery
  Rec.calibrated = Instr.calibration ~= nil
  Rec.active = true
end

function Rec.release()
  Rec.active = false
  Rec.n, Rec.count, Rec.memCount, Rec.cap, Rec.memCap, Rec.dropped = 0, 0, 0, 0, 0, 0
  Rec.startAt, Rec.nextMem, Rec.calibrated = nil, nil, nil
  clear(Rec.index)
  clear(Rec.folder)
  clear(Rec.at)
  clear(Rec.heap)
  clear(Rec.cpu)
  clear(Rec.sc)
  clear(Rec.fresh)
  clear(Rec.memAt)
  clear(Rec.mem)
end

function Rec.sample(withMemory)
  if not profiling() then return end

  local t = now()
  local n = Rec.n
  local s = Rec.count + 1

  if s > Rec.cap then
    Rec.dropped = Rec.dropped + 1

    return
  end

  refreshCpu()

  local base = (s - 1) * n
  local cpu, index = Rec.cpu, Rec.index

  for a = 1, n do
    cpu[base + a] = GetAddOnCPUUsage(index[a]) or 0
  end

  Rec.at[s], Rec.heap[s], Rec.count = t, collectgarbage("count"), s
  Rec.sc[s] = GetScriptCPUUsage and GetScriptCPUUsage() or 0

  if lastCpuRefreshAt == t then
    Rec.fresh[s] = 1
    Frz.settle(s)
  end

  local m = Rec.memCount + 1

  if withMemory and m <= Rec.memCap and GetAddOnMemoryUsage and UpdateAddOnMemoryUsage
    and (m == 1 or Rec.memAt[m - 1] ~= t) then
    refreshMemory()

    local mem = Rec.mem
    local mbase = (m - 1) * n

    for a = 1, n do
      mem[mbase + a] = GetAddOnMemoryUsage(index[a]) or 0
    end

    Rec.memAt[m], Rec.memCount = t, m
  end
end

local function recordTick()
  if not Rec.active then return end

  local elapsed = now() - Rec.startAt
  local due = elapsed >= Rec.nextMem

  if due then
    while Rec.nextMem <= elapsed do
      Rec.nextMem = Rec.nextMem + LIMITS.memoryEvery
    end
  end

  Rec.sample(due)
end

function Perf.recording()
  return Rec
end

local function startRun()
  Perf.trapStart()
  Perf.resetAll(true)
  clear(runPeaks)
  clear(runGrowth)
  runLastMs = nil
  runLastAt = nil
  runStart = now()
  clearHistory()
  hist.prevAt = runStart

  for folder, kb in pairs(memRef) do
    hist.prevMem[folder] = kb
  end

  EbonAPI.Bus.tick(SAMPLE_TICKER, LIMITS.sampleEvery, function()
    if metered then
      noteWindow()
    end

    sampleRun()

    local data = account().perfRun

    if runStart and type(data) == "table" and now() - runStart >= (data.duration or 0) then
      Perf.finish()
    end
  end, "EbonAPI")
  if EbonAPI.Share and EbonAPI.Share.setTiming then
    EbonAPI.Share.setTiming(true)
  end

  Instr.start()
  armAllTimed()
  Perf.snapshot(Perf.MEMORY_OPTS)
  Rec.start(account().perfRun and account().perfRun.duration)
  Rec.sample(true)
  EbonAPI.Bus.tick(RECORD_TICKER, LIMITS.recordEvery, recordTick, "EbonAPI")
end

function Perf.begin(seconds, opts)
  if not profiling() then return false end

  local data = account().perfRun

  if type(data) == "table" and (data.phase == PHASE_RUNNING or data.phase == PHASE_SCANNING) then return false end

  account().perfRun = { phase = PHASE_RUNNING, duration = seconds, profilerByAddon = account().profilerTrace and true or false,
    startedAt = time and time() or 0, scan = type(opts) == "table" and opts.scan and true or nil }
  startRun()

  return true
end

function Perf.enableProfiler(seconds, opts)
  if profiling() then return Perf.begin(seconds, opts) end

  local combat = inCombat()
  local ok, err = true, nil

  if not combat then
    ok, err = pcall(SetCVar, CVAR, ON)
  end

  if not ok then
    geterrorhandler()(err)
  end

  if combat or not ok then
    blocked = true
    pending = seconds

    return false
  end

  blocked = nil
  pending = nil
  account().profilerTrace = true
  account().perfRun = { phase = PHASE_ARMED, duration = seconds, profilerByAddon = true,
    scan = type(opts) == "table" and opts.scan and true or nil }
  ReloadUI()

  return true
end

function Perf.disableProfiler()
  if not writeProfiler(OFF) then
    blocked = true
    pending = nil

    return false
  end

  blocked = nil

  local data = account().perfRun

  if type(data) == "table" then
    data.restore = nil
  end

  ReloadUI()

  return true
end

Perf.PURGED_KEYS = { "perfLast", "perfReports" }

function Perf.purgeLegacy()
  local acc = account()
  local removed = 0

  for _, key in ipairs(Perf.PURGED_KEYS) do
    if acc[key] ~= nil then
      acc[key] = nil
      removed = removed + 1
    end
  end

  return removed
end

function Perf.restorePending()
  local acc = account()

  return (acc.profilerTrace or acc.profilerZeroed) and true or false
end

function Perf.settle()
  local acc = account()

  if not acc.profilerTrace then return end

  local data = acc.perfRun

  if type(data) == "table" and (data.phase == PHASE_ARMED or data.phase == PHASE_RUNNING or data.phase == PHASE_SCANNING) then return end

  if not profiling() then
    acc.profilerTrace = nil

    return
  end

  writeProfiler(OFF)
end

EbonAPI.Bus.on("PLAYER_REGEN_ENABLED", Perf.settle, "EbonAPI")

function Perf.resume()
  pieceCall("remove")
  account().profilerZeroed = nil

  local state = Perf.resumeRun()

  if state ~= PHASE_RUNNING then
    Perf.settle()
  end

  return state
end

function Perf.resumeRun()
  Perf.purgeLegacy()

  local data = account().perfRun

  if type(data) ~= "table" or not data.phase then return STATE_IDLE end

  if data.phase == PHASE_ARMED then
    if profiling() then
      data.phase = PHASE_RUNNING
      data.startedAt = time and time() or 0
      S.reloaded = true
      startRun()

      return PHASE_RUNNING
    end

    account().perfRun = nil
    say(L.PERFPAGE_RUN_INTERRUPTED)

    return STATE_IDLE
  end

  if data.phase == PHASE_RUNNING or data.phase == PHASE_SCANNING then
    data.phase = PHASE_INTERRUPTED
    data.restore = data.profilerByAddon and profiling() or nil
    say(L.PERFPAGE_RUN_INTERRUPTED)

    return PHASE_INTERRUPTED
  end

  return data.phase
end

do
local function scanResult()
  local scan = EbonAPI.PerfScan

  if scan and scan.result then return scan.result() or {} end

  return {}
end

local function byCost(a, b)
  return (a.ms or 0) > (b.ms or 0)
end

local function copyPiece(piece, window)
  local ms = piece.ms or 0

  return { label = piece.label, kind = piece.kind, ms = ms, calls = piece.calls or 0, count = piece.count or 1,
    rate = window > 0 and ms / window or nil }
end

local function trimPieces(list, limit, window)
  local out = {}

  for i = 1, #list do
    out[i] = copyPiece(list[i], window)
  end

  sort(out, byCost)

  while #out > limit do
    out[#out] = nil
  end

  return out
end

local function piecesFor(row, scanned, analysis, window, extra)
  local list = {}

  for i = 1, #(scanned and scanned.pieces or {}) do
    list[#list + 1] = scanned.pieces[i]
  end

  if analysis and row.id == OWN_FOLDER then
    list[#list + 1] = analysis
  end

  local costs = nil

  if extra and row.id == OWN_FOLDER then
    for i = 1, #extra.pieces do
      list[#list + 1] = extra.pieces[i]
    end

    costs = extra.costs
  end

  local pieces = trimPieces(list, LIMITS.piecesKept - (costs and #costs or 0), window)

  if costs then
    for i = 1, #costs do
      pieces[#pieces + 1] = copyPiece(costs[i], window)
    end

    sort(pieces, byCost)
  end

  local sum = 0

  for i = 1, #pieces do
    sum = sum + pieces[i].ms
  end

  local rest = row.ms and row.ms - sum or 0

  pieces[#pieces + 1] = { label = "~rest", kind = PIECE_REST, ms = rest > 0 and rest or 0, calls = 0,
    count = 0, rate = (window > 0 and rest > 0) and rest / window or nil }

  return pieces
end

local function decorate(row, result, analysis, window, extra)
  if row.kind == "addon" then
    row.pieces = piecesFor(row, result.byAddon and result.byAddon[row.id], analysis, window, extra)
    row.peak = runPeaks[row.id]
    row.growthPeak = runGrowth[row.id]
  end

  if row.children then
    local peak = nil

    for i = 1, #row.children do
      decorate(row.children[i], result, analysis, window, extra)

      if row.children[i].peak then
        peak = (peak or 0) + row.children[i].peak
      end
    end

    row.peak = peak
  end
end

local function correctRows(rows, ms, window)
  local found = false

  for i = 1, #rows do
    local row = rows[i]
    local inside = row.kind == "addon" and row.id == OWN_FOLDER

    if row.children and correctRows(row.children, ms, window) then
      inside = true
    end

    if inside and row.ms then
      row.msRaw = row.ms
      row.ms = math.max(0, row.ms - ms)
      row.rate = window > 0 and row.ms / window or row.rate
      found = true
    end
  end

  return found
end

local function reshare(rows, totalMs)
  for i = 1, #rows do
    local row = rows[i]

    if row.ms then
      row.share = totalMs > 0 and row.ms / totalMs or 0
    end

    if row.children then
      reshare(row.children, totalMs)
    end
  end
end

local function correctForInstrument(snap, extra, record)
  if not record or not extra then return end

  local calibration = record.calibration
  local billed = calibration and calibration.updateBilled
  local instrumentMs = 0

  for i = 1, #extra.costs do
    instrumentMs = instrumentMs + extra.costs[i].ms
  end

  record.instrumentMs = instrumentMs
  record.correctionApplied = false
  record.correctionMs = 0
  record.correctionReason = (not calibration or not calibration.possible) and "noCalibration"
    or billed == nil and "undecided" or billed == false and "notBilled" or "billed"

  if not snap.totals.ms then return end

  local totals = snap.totals

  if not correctRows(snap.rows, instrumentMs, snap.window) then return end

  totals.msRaw, totals.ownMsRaw = totals.ms, totals.ownMs
  totals.ms = math.max(0, totals.ms - instrumentMs)
  totals.ownMs = totals.ownMs and math.max(0, totals.ownMs - instrumentMs) or nil
  totals.rate = snap.window > 0 and totals.ms / snap.window or totals.rate
  totals.ownRate = (totals.ownMs and snap.window > 0) and totals.ownMs / snap.window or totals.ownRate
  totals.ownShare = (totals.ownMs and totals.ms > 0) and totals.ownMs / totals.ms or totals.ownShare
  reshare(snap.rows, totals.ms)
  record.correctionApplied = true
  record.correctionMs = instrumentMs
  record.cpuOwnCorrectedMs = math.max(0, record.cpuOwnMs - instrumentMs)
end

local function haltSampling()
  Rec.sample(true)
  stopSampling()
  sampleRun()
end

local function complete(startedMs, startedWall, scanned, interrupted)
  local data = account().perfRun
  local result = scanned and scanResult() or {}

  if profiling() then
    refreshCpu()
  end

  local snap = Perf.snapshot(Perf.MEMORY_OPTS)
  local window = snap.window
  local analysis = nil

  if scanned and profiling() and GetAddOnCPUUsage then
    local spent = (GetAddOnCPUUsage(OWN_FOLDER) or 0) - (startedMs or 0)

    analysis = { label = "~scanning", kind = PIECE_ANALYSIS, ms = spent > 0 and spent or 0, calls = 1,
      count = 1 }
  end

  local extra, record = instrumentExtra(snap.rows)

  for i = 1, #snap.rows do
    decorate(snap.rows[i], result, analysis, window, extra)
  end

  correctForInstrument(snap, extra, record)

  local stats = result.stats or {}
  local totals = {}

  for k, v in pairs(snap.totals) do
    totals[k] = v
  end

  totals.peak = runPeaks[TOTAL_KEY]
  totals.instrument = record

  Perf.keepRun({
    at = (date and date("%Y-%m-%d %H:%M:%S")) or "",
    duration = now() - (runStart or startedWall or now()),
    profilerByAddon = data.profilerByAddon and true or false,
    totals = totals,
    fz = Frz.entry(),
    win = math.floor(window * 1000 + 0.5),
    rc = PerfData.encodeRows(snap.rows),
    rec = PerfData.encodeRecording(Rec),
    ua = PerfData.encodePieces(trimPieces(result.unattributed or {}, LIMITS.unattributedKept, window)),
    pp = PerfData.encodePieceStats(pieceCall("stats")),
    ft = PerfData.encodeFunctionTimes(timedList()),
    gs = PerfData.encodeTrap(Perf.trapReport()),
    fc = PerfData.encodeFrames(result.frames),
    interrupted = interrupted and true or nil,
    scanMissed = (interrupted and data.scan) and true or nil,
    cards = pieceCall("cards"),
    stats = { frames = stats.frames, tables = stats.tables, functions = stats.functions, ms = stats.ms },
  })

  if data.profilerByAddon then
    data.restore = writeProfiler(OFF) or true
  end

  data.phase = PHASE_DONE
  data.fz = nil
  clearRun()

  if not interrupted then
    say(L.PERFPAGE_RUN_DONE)
  end
end

local function closeRun(...)
  local ok, err = pcall(complete, ...)

  if not ok then
    geterrorhandler()(err)
  end

  return ok
end

function Perf.finish()
  local data = account().perfRun

  if type(data) ~= "table" or data.phase ~= PHASE_RUNNING then return false end

  haltSampling()

  local startedMs = nil

  if profiling() and GetAddOnCPUUsage then
    refreshCpu()
    startedMs = GetAddOnCPUUsage(OWN_FOLDER) or 0
  end

  local scan = EbonAPI.PerfScan
  local startedWall = runStart

  local function abort()
    data.phase = PHASE_INTERRUPTED
    data.restore = data.profilerByAddon and (writeProfiler(OFF) or true) or nil
    clearRun()
    say(L.PERFPAGE_RUN_INTERRUPTED)
  end

  if data.scan and scan and scan.start then
    data.phase = PHASE_SCANNING

    local started = scan.start(function(_, cancelled)
      if data.phase ~= PHASE_SCANNING then return end

      if cancelled or not closeRun(startedMs, startedWall, true) then
        abort()
      end
    end)

    if not started and data.phase == PHASE_SCANNING then
      abort()
    end
  elseif not closeRun(startedMs, startedWall, false) then
    abort()
  end

  return true
end

function Perf.saveInterrupted()
  local data = account().perfRun

  if type(data) ~= "table" or (data.phase ~= PHASE_RUNNING and data.phase ~= PHASE_SCANNING) then return false end

  if data.phase == PHASE_RUNNING then
    haltSampling()
  end

  return closeRun(nil, runStart, false, true)
end

EbonAPI.Bus.on("PLAYER_LOGOUT", Perf.saveInterrupted, "EbonAPI")
end
