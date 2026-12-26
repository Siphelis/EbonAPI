local _, ns = ...
local T = ns.T

local Rules = {}
ns.Rules = Rules

local NEAR = 5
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
  return list
end

function Rules.Popularity()
  local pop = {}
  for _, tree in ipairs(T.Trees()) do add(pop, tree) end
  return pop
end

function Rules.Plan(target, pop)
  local layout, cur, spent = T.Layout(), {}, {}
  if not layout then return cur end
  for i, e in ipairs(layout) do
    cur[i] = 0
    spent[e.tab] = spent[e.tab] or {}
    spent[e.tab][e.tier] = 0
  end
  local function above(e)
    local n = 0
    for tier = 1, e.tier - 1 do n = n + (spent[e.tab][tier] or 0) end
    return n
  end
  for _ = 1, T.Points() do
    local best, bestPop
    for i, e in ipairs(layout) do
      if cur[i] < (target[i] or 0)
        and (not best or (pop[i] or 0) > bestPop)
        and (not e.req or cur[e.req] >= layout[e.req].max)
        and above(e) >= (e.tier - 1) * 5 then
        best, bestPop = i, pop[i] or 0
      end
    end
    if not best then break end
    local e = layout[best]
    cur[best] = cur[best] + 1
    spent[e.tab][e.tier] = spent[e.tab][e.tier] + 1
  end
  return cur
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
