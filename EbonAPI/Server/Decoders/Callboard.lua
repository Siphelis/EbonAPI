local Decoders = EbonAPI.Decoders

local gmatch, tonumber, type = string.gmatch, tonumber, type

local split = Decoders.split

local function num(value, default)
  return tonumber(value) or default
end

local function flag(value)
  return (tonumber(value) or 0) == 1
end

local function quest(section)
  local f, count = split(section, "~")

  if count < 18 then return nil, count end

  local q = {
    questId = num(f[1], 0),
    category = num(f[2], 0),
    cadence = num(f[3], 0),
    done = num(f[4], 0),
    max = num(f[5], 1),
    state = num(f[6], 0),
    ashes = num(f[7], 0),
    xp = num(f[8], 0),
    copper = num(f[9], 0),
    artisan = num(f[10], 0),
    item = num(f[11], 0),
    itemCount = num(f[12], 0),
    orbs = num(f[13], 0),
    shards = num(f[14], 0),
    accountWide = flag(f[15]),
    featured = flag(f[16]),
    title = f[17] or "",
    objectives = f[18] or "",
    description = f[19] or "",
    outleveledAbove = num(f[20], 0),
    payPct = tonumber(f[21]),
    level = tonumber(f[22]),
    minLevel = tonumber(f[23]),
    maxLevel = tonumber(f[24]),
    poiArea = num(f[25], 0),
    poiX = num(f[26], 0),
    poiY = num(f[27], 0),
    cost = num(f[28], 0),
  }

  q.paysNothing = q.payPct == nil and q.outleveledAbove > 0
  q.payPct = q.payPct or (q.paysNothing and 0 or 100)

  if q.questId == 0 then return nil, count end

  return q, count
end

Decoders.register(1240, {
  name = "SEND_CALLBOARD_DATA",
  family = "Callboard",
  mode = "state",
  decode = function(body)
    if type(body) ~= "string" then return nil, "not_a_string" end

    if body == "" then
      return { enabled = false }
    end

    local sections, total = split(body, "|")
    local h = split(sections[1], ",")
    local board = {
      enabled = true,
      dailyResetIn = num(h[1], 0),
      weeklyResetIn = num(h[2], 0),
      highestIlvl = num(h[3], 0),
      equippedIlvl = num(h[4], 0),
      cacheProgress = num(h[5], 0),
      cacheRequired = num(h[6], 1),
      cachesOpened = num(h[7], 0),
      startValley = num(h[8], 0),
      elixirPending = tonumber(h[9]) == 1,
      elixirAshes = num(h[10], 0),
      elixirShards = num(h[11], 0),
      quests = {},
      byId = {},
      byCategory = {},
      claimable = 0,
      skipped = 0,
      fields = 0,
    }

    for i = 2, total do
      local q, count = quest(sections[i])

      if count > board.fields then
        board.fields = count
      end

      if q then
        board.quests[#board.quests + 1] = q

        if not board.byId[q.questId] then
          board.byId[q.questId] = q
        end

        local list = board.byCategory[q.category]

        if not list then
          list = {}
          board.byCategory[q.category] = list
        end

        list[#list + 1] = q

        if q.state == 2 and q.cost == 0 then
          board.claimable = board.claimable + 1
        end
      else
        board.skipped = board.skipped + 1
      end
    end

    return board
  end,
})

local RESULT_KEY = { accept = "questId", claim = "questId", startzone = "zone" }

Decoders.register(1241, {
  name = "SEND_CALLBOARD_RESULT",
  family = "Callboard",
  mode = "event",
  decode = function(body)
    if type(body) ~= "string" then return nil, "not_a_string" end

    local f = split(body, "~")
    local result = { ok = f[1] == "OK", op = f[2] or "" }
    local key = RESULT_KEY[result.op]

    if key and result.ok and result.op == "claim" then
      result.count = num(f[3], 0)
      result.ashes = num(f[4], 0)
      result.xp = num(f[5], 0)
      result.copper = num(f[6], 0)
      result.artisan = num(f[7], 0)
      result.caches = {}
      result.items = {}

      for entry in gmatch(f[8] or "", "%d+") do
        result.caches[#result.caches + 1] = tonumber(entry)
      end

      for entry, amount in gmatch(f[9] or "", "(%d+):(%d+)") do
        result.items[#result.items + 1] = { entry = tonumber(entry), count = tonumber(amount) }
      end

      result.orbs = num(f[10], 0)
      result.shards = num(f[11], 0)
      result.outleveled = num(f[12], 0)
    elseif key then
      if result.ok then
        result[key] = num(f[3], 0)
      else
        result.reason = f[3] or ""
        result[key] = num(f[4], 0)
      end
    end

    return result
  end,
})
