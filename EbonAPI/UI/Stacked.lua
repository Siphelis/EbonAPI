EbonAPI = EbonAPI or {}
EbonAPI.Stacked = EbonAPI.Stacked or {}

local Bricks, Kit, Palette, Lib, Format = EbonAPI.Bricks, EbonAPI.Kit, EbonAPI.Palette, EbonAPI.Lib, EbonAPI.Format

local format, max, min = string.format, math.max, math.min
local ipairs, pcall, type, tostring, tonumber = ipairs, pcall, type, tostring, tonumber
local S, MAX_SERIES = Bricks.value, 5

Bricks.CONTRACT.stacked = { "SetSeries", "Modules", "ColorOf" }

local function seriesCount()
  local count = 0

  for index = 1, MAX_SERIES do
    if S("kit.chart.series.s" .. index) then
      count = index
    end
  end

  return count
end

local function colorOf(index)
  local value = index and S("kit.chart.series.s" .. index) or S("kit.chart.others")

  if type(value) ~= "number" then
    return 0.5, 0.5, 0.5
  end

  return Palette.unpackColor(value)
end

local function number(value)
  value = tonumber(value) or 0

  return value > 0 and value or 0
end

local function shown(value)
  if value >= 10 or value == 0 then
    return Format.number(value)
  end

  return format("%.1f", value)
end

local function digest(data, count)
  local order, index = {}, {}

  local function note(name)
    if name ~= nil and not index[name] and #order < count then
      order[#order + 1] = name
      index[name] = #order
    end
  end

  for _, name in ipairs(data.modules or {}) do
    note(name)
  end

  for _, slice in ipairs(data.slices or {}) do
    for _, part in ipairs(slice) do
      if not part.others then
        note(part.module)
      end
    end
  end

  local rows, top = {}, 0

  for position, slice in ipairs(data.slices or {}) do
    local row = { parts = {}, others = 0, total = 0 }

    for _, part in ipairs(slice) do
      local value = number(part.value)
      local slot = (not part.others) and index[part.module] or nil

      if slot then
        row.parts[slot] = (row.parts[slot] or 0) + value
      else
        row.others = row.others + value
      end

      row.total = row.total + value
    end

    rows[position] = row
    top = max(top, row.total)
  end

  return order, rows, top
end

local function build(parent)
  local frame = CreateFrame("Frame", nil, parent)

  frame:SetWidth(S("page.unit") * 2)
  frame:SetHeight(S("kit.chart.height"))
  Bricks.frame(frame, "flat", S("kit.chart.background"), S("kit.chart.border"))
  frame.bars = {}
  frame.data = { slices = {} }
  frame.order = {}
  frame.top = Bricks.text(frame, S("kit.chart.font"), S("kit.chart.value"))
  frame.first = Bricks.text(frame, S("kit.chart.font"), S("kit.chart.label"))
  frame.last = Bricks.text(frame, S("kit.chart.font"), S("kit.chart.label"))

  function frame:SetSeries(data)
    self.data = type(data) == "table" and data or { slices = {} }
    self:kitDraw()

    return self
  end

  function frame:Modules()
    local list = {}

    for position, name in ipairs(self.order) do
      list[position] = name
    end

    return list
  end

  function frame:ColorOf(module)
    for position, name in ipairs(self.order) do
      if name == module then
        return colorOf(position)
      end
    end

    return colorOf(nil)
  end

  function frame:kitBar(position)
    local bar = self.bars[position]

    if not bar then
      bar = CreateFrame("Frame", nil, self)
      bar:EnableMouse(true)
      bar:SetScript("OnEnter", Bricks.enterTip)
      bar:SetScript("OnLeave", Bricks.hideTip)
      bar.segs = {}
      self.bars[position] = bar
    end

    return bar
  end

  function frame:kitDraw()
    local data = self.data
    local count = seriesCount()
    local order, rows, top = digest(data, count)
    local inset, gap = S("border.size") + 1, 1
    local line = S("kit.chart.line")
    local width, height = self:GetWidth() - inset * 2, self:GetHeight() - inset * 2
    local track = max(1, height - line * 2)
    local labels = data.labels or {}
    local ceiling = tonumber(data.ceiling)
    local scale = (ceiling and ceiling > 0) and ceiling or top
    local barWidth = #rows > 0 and max(1, (width - gap * (#rows - 1)) / #rows) or 0

    self.order = order
    self.scale = scale

    local function write(text, point, x, y, value)
      text:ClearAllPoints()
      text:SetPoint(point, self, point, x, y)
      text:SetText(value)
    end

    write(self.top, "TOPLEFT", inset + 2, -inset, scale > 0 and (shown(scale) .. (labels.unit and (" " .. labels.unit) or "")) or "")
    write(self.first, "BOTTOMLEFT", inset + 2, inset, labels.first or "")
    write(self.last, "BOTTOMRIGHT", -inset - 2, inset, labels.last or "")

    for position, row in ipairs(rows) do
      local bar = self:kitBar(position)
      local ratio = scale > 0 and min(1, row.total / scale) or 0
      local barHeight = track * ratio
      local base, segment = 0, 0

      bar:ClearAllPoints()
      bar:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", inset + (position - 1) * (barWidth + gap), inset + line)
      bar:SetWidth(barWidth)
      bar:SetHeight(max(1, barHeight))
      bar.total = barHeight
      bar.sum = row.total

      local function put(color, value)
        segment = segment + 1

        local texture = bar.segs[segment]

        if not texture then
          texture = bar:CreateTexture(nil, "ARTWORK")
          texture:SetTexture(Bricks.media("solid"))
          bar.segs[segment] = texture
        end

        local size = row.total > 0 and barHeight * value / row.total or 0

        texture:ClearAllPoints()
        texture:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", 0, base)
        texture:SetWidth(barWidth)
        texture:SetHeight(size)
        texture:SetVertexColor(colorOf(color))
        texture.module = color and order[color] or nil
        texture.others = color == nil
        base = base + size

        if size > 0 then
          texture:Show()
        else
          texture:Hide()
        end
      end

      for slot = 1, #order do
        local value = row.parts[slot]

        if value and value > 0 then
          put(slot, value)
        end
      end

      if row.others > 0 then
        put(nil, row.others)
      end

      for extra = segment + 1, #bar.segs do
        bar.segs[extra]:Hide()
      end

      local tip, title, body = data.tips, nil, nil

      if type(tip) == "function" then
        local ok, one, two = pcall(tip, position, data.slices[position])

        if ok then
          title, body = one, two
        else
          Lib.report(one, "EbonAPI")
        end
      elseif type(tip) == "table" and type(tip[position]) == "table" then
        title, body = tip[position].title, tip[position].body
      end

      bar.tipTitle, bar.tipBody = title, body
      bar:Show()
    end

    for position = #rows + 1, #self.bars do
      self.bars[position]:Hide()
    end
  end

  function frame:kitRefresh()
    local source = self.spec and self.spec.series

    if type(source) == "function" then
      local ok, result = pcall(source, self)

      if ok then
        source = result
      else
        Lib.report(result, self.owner or "EbonAPI")
        source = nil
      end
    end

    if type(source) == "table" then
      self.data = source
    end

    self:kitDraw()
  end

  return frame
end

Bricks.register("stacked", "default", build)

local function checkStacked(owner, spec, level)
  local series = spec.series

  if series ~= nil and type(series) ~= "table" and type(series) ~= "function" then
    error(format("EbonAPI: %s: stacked series expects a table or a function, got %s", owner, tostring(series)),
      level + 1)
  end
end

local function newStacked(owner, parent, spec)
  local frame = Bricks.create("stacked", parent)

  frame.owner, frame.spec = owner, spec

  if spec.width then
    frame:SetWidth(spec.width)
  end

  if spec.height then
    frame:SetHeight(spec.height)
  end

  if spec.series ~= nil then
    frame:kitRefresh()
  end

  return frame
end

Kit.addKind("stacked", newStacked, checkStacked)
