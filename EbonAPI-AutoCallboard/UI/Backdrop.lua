local RT = AutoCallboardRuntime

local floor, min, max, abs, exp, sin, sqrt = math.floor, math.min, math.max, math.abs, math.exp, math.sin, math.sqrt

local RATE = 1 / 30
local SLICES = 8
local UNSEEN = 5.3
local REACH = sqrt(UNSEEN)
local RUNE_SLICES = 6
local WHITE = "Interface\\Buttons\\WHITE8X8"

local PATHS = {
  { { 10.6, 52 }, { 20, 43 }, { 74, 42.6 } },
  { { 23, 44 }, { 23, 89 } },
  { { 14.6, 85.5 }, { 14.6, 111 } },
  { { 503, 52 }, { 490, 43 }, { 443, 42.6 } },
  { { 490, 44 }, { 490, 85.5 } },
}

local NAILS = { { 10.6, 52 }, { 503, 52 } }
local RUNE_BOXES = { { 0, 56, 12, 89 }, { 494, 61, 510, 94 } }

local function quantize(value)
  return floor(value * 100 + 0.5) / 100
end

local function clamp(value)
  return max(0, min(1, value))
end

local function sideOf(x)
  return x < 256 and 0 or 1
end

local function texU(x)
  return (x < 256 and x or 128 + x - 432) / 256
end

local function texV(y)
  return (y - 34) / 128
end

local function build(frame, kit)
  local holder = CreateFrame("Frame", nil, frame)
  holder:EnableMouse(false)

  local rects = {}

  local function rect(texture, x0, y0, x1, y1)
    rects[#rects + 1] = { texture = texture, x0 = x0, y0 = y0, x1 = x1, y1 = y1, side = sideOf(x0) }
    texture:SetTexCoord(texU(x0), texU(x1), texV(y0), texV(y1))
    return texture
  end

  local function slice(name, sublevel, x0, y0, x1, y1, vertical, count, twin)
    local group = {}

    for index = 1, count do
      local texture = kit.draw(holder, name, "OVERLAY", sublevel, "ADD")
      local a, b, c, d

      if vertical then
        a, b, c, d = x0, y0 + (y1 - y0) * (index - 1) / count, x1, y0 + (y1 - y0) * index / count
      else
        a, b, c, d = x0 + (x1 - x0) * (index - 1) / count, y0, x0 + (x1 - x0) * index / count, y1
      end

      rect(texture, a, b, c, d)
      texture:SetGradientAlpha(vertical and "VERTICAL" or "HORIZONTAL", 1, 1, 1, 0, 1, 1, 1, 0)
      local second

      if twin then
        second = kit.draw(holder, name, "OVERLAY", sublevel, "ADD")
        rect(second, a, b, c, d)
        second:SetGradientAlpha(vertical and "VERTICAL" or "HORIZONTAL", 1, 1, 1, 0, 1, 1, 1, 0)
      end

      group[index] = { texture = texture, second = second, dir = vertical and "VERTICAL" or "HORIZONTAL", a0 = 0, a1 = 0 }
    end

    return group
  end

  local wall = kit.draw(holder, "AcbWall", "BACKGROUND", nil, "BLEND")
  wall:SetAllPoints(holder)

  local veil = holder:CreateTexture(nil, "BORDER")
  veil:SetTexture(WHITE)
  veil:SetBlendMode("BLEND")
  veil:SetAllPoints(holder)
  veil:SetGradientAlpha("VERTICAL", 0, 0, 0, 0.35, 0, 0, 0, 0.10)

  for _, x in ipairs({ 0, 432 }) do
    rect(kit.draw(holder, "AcbOrnaments", "ARTWORK", nil, "BLEND"), x, 34, x + 80, 122)
  end

  local parch = {}
  for index, x in ipairs({ 0, 432 }) do
    local texture = kit.draw(holder, "AcbParch", "OVERLAY", 0, "ADD")
    parch[index] = rect(texture, x, 34, x + 80, 122)
    texture:SetAlpha(0)
  end

  local paths = {}
  for index, points in ipairs(PATHS) do
    local path = { segments = {}, length = 0, offset = ((index - 1) % 3) * 0.09, cycle = nil }

    for step = 1, #points - 1 do
      local p, q = points[step], points[step + 1]
      local dx, dy = q[1] - p[1], q[2] - p[2]
      local len = sqrt(dx * dx + dy * dy)
      local vertical = abs(dx) < 0.5
      local horizontal = not vertical and abs(dy) <= 1
      local x0, x1 = min(p[1], q[1]), max(p[1], q[1])
      local y0, y1 = min(p[2], q[2]), max(p[2], q[2])

      if horizontal then
        local y = (p[2] + q[2]) / 2
        y0, y1 = y - 5, y + 5
      elseif vertical then
        x0, x1 = p[1] - 4, p[1] + 4
      end

      local group = slice("AcbIron", 1, x0, y0, x1, y1, vertical, SLICES, true)

      path.segments[step] = { group = group, start = path.length, length = len, reverse = vertical and dy < 0 or (not vertical and dx < 0) }
      path.length = path.length + len
    end

    paths[index] = path
  end

  local nails = {}
  for index, point in ipairs(NAILS) do
    local texture = kit.draw(holder, "AcbIron", "OVERLAY", 1, "ADD")
    local second = kit.draw(holder, "AcbIron", "OVERLAY", 1, "ADD")
    nails[index] = { texture = texture, second = second, alpha = -1 }
    rect(texture, point[1] - 5, point[2] - 5, point[1] + 5, point[2] + 5)
    rect(second, point[1] - 5, point[2] - 5, point[1] + 5, point[2] + 5)
    texture:SetAlpha(0)
    second:SetAlpha(0)
  end

  local runes = {}
  for index, box in ipairs(RUNE_BOXES) do
    runes[index] = slice("AcbRunes", 2, box[1], box[2], box[3], box[4], true, RUNE_SLICES)
  end

  local function layout(width, height)
    local inset = EbonAPI.Bricks.insetOf(frame)
    local inner, tall = max(1, width - inset * 2), max(1, height - inset * 2)
    local k = min(inner / 512, tall / 100)

    holder:ClearAllPoints()
    holder:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -inset)
    holder:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -inset, inset)
    holder:SetFrameLevel(frame:GetFrameLevel() + 1)

    local center = tall / 2 - 44 * k

    for _, item in ipairs(rects) do
      local left = item.side == 0 and item.x0 * k or inner - (512 - item.x0) * k
      local top = center + (item.y0 - 34) * k

      item.texture:ClearAllPoints()
      item.texture:SetPoint("TOPLEFT", holder, "TOPLEFT", left, -top)
      item.texture:SetSize(max(1, (item.x1 - item.x0) * k), max(1, (item.y1 - item.y0) * k))
    end

    local aspect, span = inner / tall, 128 / 43
    local v = 43 / 64

    if aspect > span then
      local cut = v * span / aspect
      wall:SetTexCoord(0, 1, (v - cut) / 2, (v + cut) / 2)
    else
      local cut = aspect / span
      wall:SetTexCoord((1 - cut) / 2, (1 + cut) / 2, 0, v)
    end
  end

  local function grade(entry, first, second)
    if entry.a0 ~= first or entry.a1 ~= second then
      entry.a0, entry.a1 = first, second
      entry.texture:SetGradientAlpha(entry.dir, 1, 1, 1, first, 1, 1, 1, second)
      if entry.second then entry.second:SetGradientAlpha(entry.dir, 1, 1, 1, first, 1, 1, 1, second) end
    end
  end

  local edges = {}

  local function quench(seg)
    if not seg.lit then return end

    seg.lit = nil

    for _, entry in ipairs(seg.group) do grade(entry, 0, 0) end
  end

  local function lightSegment(seg, amp, head, radius)
    local reach = radius * REACH

    if head + reach < seg.start or head - reach > seg.start + seg.length then return quench(seg) end

    seg.lit = true

    for edge = 0, SLICES do
      local f = edge / SLICES

      if seg.reverse then f = 1 - f end

      local d = (seg.start + f * seg.length - head) / radius
      local square = d * d

      edges[edge] = square < UNSEEN and quantize(amp * exp(-square)) or 0
    end

    local group = seg.group
    local vertical = group[1].dir == "VERTICAL"

    for number = 1, SLICES do
      if vertical then
        grade(group[number], edges[number], edges[number - 1])
      else
        grade(group[number], edges[number - 1], edges[number])
      end
    end
  end

  local clock, flash, inscribe = 0, 0, 0
  local parchAlpha = { -1, -1 }

  local function shine(dt)
    clock = clock + dt
    flash = max(0, flash - 1.1 * dt)

    for _, path in ipairs(paths) do
      local local_t = clock - path.offset
      local amp, head, radius = 0, 0, 8

      if local_t >= 0 then
        local cycle = floor(local_t / 3.2)
        local tt = local_t - cycle * 3.2

        if path.cycle ~= cycle then
          path.cycle = cycle
          flash = 1
        end

        local u = tt / 1.1

        if u <= 1 then
          amp, head = 1, path.length * u
        elseif u < 1.364 then
          amp, head, radius = max(0, 1 - (u - 1) * 2.5), path.length, 8 * (1 + 3 * (u - 1))
        end
      end

      if amp > 0 then
        path.lit = true

        for _, seg in ipairs(path.segments) do lightSegment(seg, amp, head, radius) end
      elseif path.lit then
        path.lit = nil

        for _, seg in ipairs(path.segments) do quench(seg) end
      end
    end

    local nail = quantize(flash)
    for _, entry in ipairs(nails) do
      if entry.alpha ~= nail then
        entry.alpha = nail
        entry.texture:SetAlpha(nail)
        entry.second:SetAlpha(nail)
      end
    end

    local started = RT.IsStarted and RT.IsStarted()
    local writing = started and inscribe < 1

    if started then
      inscribe = min(1, inscribe + dt / 1.8)
    else
      inscribe = max(0, inscribe - dt / 1.2)
    end

    local breathe = 0.7 + 0.3 * sin(clock * 1.9)
    local runeA = min(1, inscribe * ((inscribe >= 1) and breathe or 1) + flash * 0.8)

    for _, group in ipairs(runes) do
      if writing then
        group.level = nil

        for number, entry in ipairs(group) do
          local top = clamp(inscribe * (RUNE_SLICES + 1) - (number - 1))
          local bottom = clamp(inscribe * (RUNE_SLICES + 1) - number)
          grade(entry, quantize(bottom), quantize(top))
        end
      else
        local uniform = quantize(min(1, runeA * 1.1))

        if group.level ~= uniform then
          group.level = uniform

          for _, entry in ipairs(group) do grade(entry, uniform, uniform) end
        end
      end
    end

    local pa = quantize(runeA * 0.55)
    for index, texture in ipairs(parch) do
      if parchAlpha[index] ~= pa then
        parchAlpha[index] = pa
        texture:SetAlpha(pa)
      end
    end
  end

  kit.clock(holder, function(elapsed)
    shine(min(elapsed, 0.05))
  end, RATE)

  layout(frame:GetWidth() or 0, frame:GetHeight() or 0)

  return layout
end

function RT.DressBackdrop(frame)
  local kit = EbonAPI and EbonAPI.LivingPage and EbonAPI.LivingPage.kit
  local layout

  local function try()
    if layout or not kit or not kit.media("") then return end

    layout = build(frame, kit)
  end

  try()

  frame:HookScript("OnShow", try)
  frame:HookScript("OnSizeChanged", function(_, width, height)
    if layout then layout(width, height) end
  end)
end
