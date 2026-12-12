local EbonAPI = EbonAPI

local BagSort = {}
EbonAPI.BagSort = BagSort

local KEYS = { bags = "DRAGONUI_SORT", bank = "DRAGONUI_SORTBANK" }
local RECHECK_DELAY = 1

local states = {}

for kind, key in pairs(KEYS) do
  states[kind] = { key = key }
end

local function report(err)
  local handler = geterrorhandler and geterrorhandler()
  if handler then handler(err) end
end

BagSort.Report = report

function BagSort.Guard(fn, ...)
  local ok, err = pcall(fn, ...)
  if not ok then report(err) end
  return ok
end

local function makeWrapper(state)
  return function(...)
    local fn = state.fn
    if fn then
      local ok, result = pcall(fn)
      if ok then
        if result == true then return end
      else
        report(result)
      end
    end
    local origin = state.origin
    if origin then return origin(...) end
  end
end

local function eachCacheKey(state, visit)
  local cache = rawget(_G, "hash_SlashCmdList")
  if type(cache) ~= "table" then return end
  local index = 1
  local text = rawget(_G, "SLASH_" .. state.key .. index)
  while text do
    visit(cache, strupper(text))
    index = index + 1
    text = rawget(_G, "SLASH_" .. state.key .. index)
  end
end

local function takeOver(state)
  local wrapper = state.wrapper
  eachCacheKey(state, function(cache, command)
    if cache[command] ~= nil and cache[command] ~= wrapper then cache[command] = wrapper end
  end)
end

local function giveBack(state)
  local wrapper = state.wrapper
  local origin = state.origin
  if not wrapper then return end
  if SlashCmdList[state.key] == wrapper then SlashCmdList[state.key] = origin end
  eachCacheKey(state, function(cache, command)
    if cache[command] == wrapper then cache[command] = origin end
  end)
  state.wrapper = nil
  state.origin = nil
end

local function sync(state)
  if not state.fn then return end
  local current = SlashCmdList[state.key]
  if current == nil then return end
  if current ~= state.wrapper then
    state.origin = current
    state.wrapper = state.wrapper or makeWrapper(state)
    SlashCmdList[state.key] = state.wrapper
  end
  takeOver(state)
end

local function syncAll()
  for _, state in pairs(states) do sync(state) end
end

local function onEnteringWorld()
  syncAll()
  EbonAPI.Bus.after("EbonAPI.BagSort.recheck", RECHECK_DELAY, syncAll, "EbonAPI.BagSort")
end

function BagSort.Handle(kind, fn)
  local state = states[kind]
  if not state then return false end
  if fn ~= nil and type(fn) ~= "function" then return false end
  state.fn = fn
  if fn then
    sync(state)
  else
    giveBack(state)
  end
  return true
end

EbonAPI.Bus.onCore("PLAYER_ENTERING_WORLD", onEnteringWorld)
