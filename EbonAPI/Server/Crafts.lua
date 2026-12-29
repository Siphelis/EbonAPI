EbonAPI = EbonAPI or {}
EbonAPI.Crafts = { missing = {} }

local Crafts, Data, Bus = EbonAPI.Crafts, EbonAPI.CraftData, EbonAPI.Bus

local ipairs, pairs, select, tonumber, floor, match, min = ipairs, pairs, select, tonumber, math.floor, string.match, math.min

local SHOW, WATCH, QUIET = "TRADE_SKILL_SHOW", "EbonAPI.Crafts", 3
local events, silent = {}, false

function Crafts.Of(questID)
  return Data[questID]
end

function Crafts.Can(recipe, craft)
  if Crafts.missing[recipe.spell] or not GetSpellInfo(craft) then return 0 end

  local least = math.huge

  for _, part in ipairs(recipe.parts) do least = min(least, floor(GetItemCount(part[1]) / part[2])) end

  return least
end

local function finish()
  Crafts.run = nil
  Bus.untick(WATCH)

  for event, fn in pairs(events) do Bus.offCore(event, fn) end

  if silent then
    silent = false
    CloseTradeSkill()
  end

  EbonAPI:Emit("CRAFT_CHANGED")
end

local function watch()
  Bus.after(WATCH, QUIET, function()
    if UnitCastingInfo("player") then watch() else finish() end
  end)
end

local function isOurs(unit, name)
  return unit == "player" and name == GetSpellInfo(Crafts.run.recipe.spell)
end

local function failed(unit, name)
  if isOurs(unit, name) then finish() end
end

events.TRADE_SKILL_CLOSE = finish
events.UNIT_SPELLCAST_FAILED = failed
events.UNIT_SPELLCAST_INTERRUPTED = failed

function events.UNIT_SPELLCAST_SUCCEEDED(unit, name)
  local run = Crafts.run

  if not isOurs(unit, name) then return end

  run.done = run.done + 1

  if run.done >= run.total then return finish() end

  watch()
  EbonAPI:Emit("CRAFT_CHANGED")
end

local function indexOf(spell)
  for index = 1, GetNumTradeSkills() do
    if tonumber(match(GetTradeSkillRecipeLink(index) or "", "enchant:(%d+)")) == spell then return index end
  end
end

local function open(craft)
  local frames = TradeSkillFrame and TradeSkillFrame:IsShown() and {} or { GetFramesRegisteredForEvent(SHOW) }

  silent = #frames > 0

  for _, frame in ipairs(frames) do frame:UnregisterEvent(SHOW) end

  CastSpellByName(craft)

  for _, frame in ipairs(frames) do frame:RegisterEvent(SHOW) end
end

local function find(spell, craft)
  if IsTradeSkillLinked() or GetTradeSkillLine() ~= craft then open(craft) end

  local index = indexOf(spell)

  if index then return index end

  SetTradeSkillSubClassFilter(0, 1, 1)
  SetTradeSkillInvSlotFilter(0, 1, 1)
  SetTradeSkillItemLevelFilter(0, 0)
  SetTradeSkillItemNameFilter("")
  TradeSkillOnlyShowMakeable(false)
  ExpandTradeSkillSubClass(0)

  return indexOf(spell)
end

function Crafts.Start(recipe, craft, times)
  if Crafts.run then return false end

  local index = find(recipe.spell, craft)

  Crafts.missing[recipe.spell] = not index or nil

  if not index then
    finish()

    return false
  end

  Crafts.run = { recipe = recipe, total = times, done = 0 }

  for event, fn in pairs(events) do Bus.onCore(event, fn) end

  watch()
  DoTradeSkill(index, times)
  EbonAPI:Emit("CRAFT_CHANGED")

  return Crafts.run ~= nil
end

function Crafts.Stop()
  local run = Crafts.run

  if not run then return end

  run.total = run.done + 1
  StopTradeSkillRepeat()
  EbonAPI:Emit("CRAFT_CHANGED")
end

function Crafts.Share()
  local run, from, to = Crafts.run, select(5, UnitCastingInfo("player"))

  return min(1, (run.done + (from and (GetTime() * 1000 - from) / (to - from) or 0)) / run.total)
end
