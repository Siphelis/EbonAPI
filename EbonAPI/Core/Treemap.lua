EbonAPI = EbonAPI or {}
local Treemap = {}
EbonAPI.Treemap = Treemap

local floor, min, max = math.floor, math.min, math.max
local type, tostring, sort = type, tostring, table.sort
local HUGE, QUANTUM = math.huge, 1000000

local function valid(v)
  return type(v) == "number" and v == v and v > 0 and v < HUGE
end

local function before(a, b)
  if a.value ~= b.value then return a.value > b.value end

  local ia, ib = a.id, b.id

  if type(ia) == type(ib) and (type(ia) == "number" or type(ia) == "string") then
    if ia ~= ib then return ia < ib end
  else
    ia, ib = tostring(ia), tostring(ib)

    if ia ~= ib then return ia < ib end
  end

  return a.order < b.order
end

local function sorted(items)
  local list = {}

  for i = 1, items and #items or 0 do
    local it = items[i]

    if type(it) == "table" and valid(it.value) then
      list[#list + 1] = { id = it.id, value = it.value, order = i }
    end
  end

  sort(list, before)

  return list
end

local function worst(sum, hi, lo, side)
  local s2 = side * side

  return max(s2 * hi / (sum * sum), (sum * sum) / (s2 * lo))
end

local function place(row, count, sum, rect, out)
  if rect.w >= rect.h then
    local cw = min(sum / rect.h, rect.w)
    local y = rect.y

    for i = 1, count do
      local ch = row[i].area / sum * rect.h

      out[#out + 1] = { id = row[i].id, x = rect.x, y = y, w = cw, h = ch }
      y = y + ch
    end

    rect.x = rect.x + cw
    rect.w = rect.w - cw
  else
    local ch = min(sum / rect.w, rect.h)
    local x = rect.x

    for i = 1, count do
      local cw = row[i].area / sum * rect.w

      out[#out + 1] = { id = row[i].id, x = x, y = rect.y, w = cw, h = ch }
      x = x + cw
    end

    rect.y = rect.y + ch
    rect.h = rect.h - ch
  end
end

local function inset(cells, gap)
  if not (type(gap) == "number" and gap > 0) then return cells end

  for i = 1, #cells do
    local c = cells[i]
    local dx, dy = min(gap / 2, c.w / 2), min(gap / 2, c.h / 2)

    c.x, c.y = c.x + dx, c.y + dy
    c.w, c.h = c.w - 2 * dx, c.h - 2 * dy
  end

  return cells
end

function Treemap.layout(items, w, h, gap)
  local out = {}

  if not (valid(w) and valid(h)) then return out end

  local list = sorted(items)
  local total = 0

  for i = 1, #list do total = total + list[i].value end

  if #list == 0 then return out end

  local scale = w * h / total

  for i = 1, #list do list[i].area = list[i].value * scale end

  local rect, row, i = { x = 0, y = 0, w = w, h = h }, {}, 1
  local count, sum, hi, lo = 0, 0, 0, HUGE

  while i <= #list do
    local item = list[i]

    if count == 0 then
      row[1] = item
      count, sum, hi, lo = 1, item.area, max(0, item.area), min(HUGE, item.area)
      i = i + 1
    else
      local side = min(rect.w, rect.h)
      local area = item.area
      local withSum, withHi, withLo = sum + area, max(hi, area), min(lo, area)

      if worst(withSum, withHi, withLo, side) <= worst(sum, hi, lo, side) then
        count = count + 1
        row[count] = item
        sum, hi, lo = withSum, withHi, withLo
        i = i + 1
      else
        place(row, count, sum, rect, out)
        count, sum, hi, lo = 0, 0, 0, HUGE
      end
    end
  end

  if count > 0 then place(row, count, sum, rect, out) end

  return inset(out, gap)
end

local function round(v)
  return floor(floor(v * QUANTUM + 0.5) / QUANTUM + 0.5)
end

function Treemap.snap(cells)
  local out = {}

  for i = 1, cells and #cells or 0 do
    local c = cells[i]
    local x1, y1 = round(c.x), round(c.y)
    local x2, y2 = round(c.x + c.w), round(c.y + c.h)

    out[i] = { id = c.id, x = x1, y = y1, w = x2 - x1, h = y2 - y1 }
  end

  return out
end
