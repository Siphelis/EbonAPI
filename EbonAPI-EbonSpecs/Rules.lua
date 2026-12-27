local _, ns = ...
local T = ns.T

local Rules = {}
ns.Rules = Rules

local NEAR = 5
local KEPT, SUPPORT = 2e7, 1e7
local MAIN = {
  WARRIOR = { tank = 3 }, PALADIN = { healer = 1, tank = 2, dps = 3 }, PRIEST = { dps = 3 },
  SHAMAN = { healer = 3 }, DRUID = { tank = 2, healer = 3 },
}
local groups = {}

local function near(a, b)
  local moved = 0
  for i = 1, #a do
    local d = a[i] - b[i]
    moved = d < 0 and moved - d or moved + d
    if moved > NEAR * 2 then return false end
  end
  return true
end

local function mostUsed(a, b)
  if a.n ~= b.n then return a.n > b.n end
  return a.order < b.order
end

local function sorted(list)
  for i, item in ipairs(list) do item.order = i end
  table.sort(list, mostUsed)
  return list
end

local function add(pop, tree)
  for i, v in ipairs(tree.ranks) do pop[i] = (pop[i] or 0) + v * tree.n end
end

function Rules.Forget()
  groups = {}
end

function Rules.Glyphs(role)
  local key = "glyphs-" .. role
  if groups[key] then return groups[key] end
  local list = {}
  for _, set in ipairs(sorted(T.GlyphSets())) do
    if set.role == role then list[#list + 1] = set end
  end
  groups[key] = list
  return list
end

function Rules.Groups(role)
  if groups[role] then return groups[role] end
  local list = {}
  for _, tree in ipairs(sorted(T.Trees())) do
    if tree.role == role then
      local home
      for _, g in ipairs(list) do
        if near(g.rep, tree.ranks) then home = g; break end
      end
      if not home then
        home = { rep = tree.ranks, n = 0, pop = {} }
        list[#list + 1] = home
      end
      home.n = home.n + tree.n
      add(home.pop, tree)
    end
  end
  groups[role] = sorted(list)
  for rank, g in ipairs(list) do g.rank = rank end
  return list
end

function Rules.Popularity()
  local pop = {}
  for _, tree in ipairs(T.Trees()) do add(pop, tree) end
  return pop
end

local function treeWeights(target, keep, role)
  local main = (MAIN[select(2, UnitClass("player"))] or {})[role]
  local aim, own = T.Totals(target), T.Totals(keep)
  for tab, points in ipairs(aim) do
    aim[tab] = (points + own[tab] + (tab == main and 1000 or 0) - tab / 10) * 1000
  end
  return aim, own
end

function Rules.Plan(target, pop, role)
  local layout, cur, keep, depth, spent = T.Layout(), {}, {}, {}, {}
  if not layout then return cur end
  local learned = T.Learned()
  for i, e in ipairs(layout) do
    cur[i], keep[i], depth[i] = 0, math.min(learned[i], target[i] or 0), e.tier
    spent[e.tab] = spent[e.tab] or {}
    spent[e.tab][e.tier] = 0
  end
  for i, e in ipairs(layout) do
    local req = (target[i] or 0) > 0 and e.req
    while req do
      depth[req] = math.max(depth[req], e.tier)
      req = layout[req].req
    end
  end
  local weight, pending = treeWeights(target, keep, role)
  local function above(e)
    local n = 0
    for tier = 1, e.tier - 1 do n = n + (spent[e.tab][tier] or 0) end
    return n
  end
  local function value(i, e)
    return depth[i] + (cur[i] < keep[i] and KEPT or pending[e.tab] > 0 and SUPPORT or weight[e.tab])
  end
  for _ = 1, T.Points() do
    local best, bestValue, bestPop
    for i, e in ipairs(layout) do
      if cur[i] < (target[i] or 0)
        and (not e.req or cur[e.req] >= layout[e.req].max)
        and above(e) >= (e.tier - 1) * 5 then
        local v, p = value(i, e), (pop[i] or 0) / e.max
        if not best or v > bestValue or v == bestValue and p > bestPop then best, bestValue, bestPop = i, v, p end
      end
    end
    if not best then break end
    local e = layout[best]
    if cur[best] < keep[best] then pending[e.tab] = pending[e.tab] - 1 end
    cur[best] = cur[best] + 1
    spent[e.tab][e.tier] = spent[e.tab][e.tier] + 1
  end
  return cur
end

function Rules.Grow(goal, learned, role)
  local target = {}
  for i, rank in ipairs(learned) do target[i] = math.max(rank, goal[i]) end
  return Rules.Plan(target, Rules.Popularity(), role)
end

function Rules.Diff(plan)
  local learned, added, removed = T.Learned(), 0, 0
  local n = math.max(#plan, #learned)
  for i = 1, n do
    local d = (plan[i] or 0) - (learned[i] or 0)
    if d > 0 then added = added + d else removed = removed - d end
  end
  return added, removed
end
