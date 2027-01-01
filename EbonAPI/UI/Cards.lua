EbonAPI = EbonAPI or {}
EbonAPI.Cards = {}

local Bricks, Cards, Kit, L, Lib, Tip = EbonAPI.Bricks, EbonAPI.Cards, EbonAPI.Kit, EbonAPI.L, EbonAPI.Lib, EbonAPI.Tip

local ipairs, find, max, min = ipairs, string.find, math.max, math.min

local ASSETS = [[Interface\AddOns\ProjectEbonhold\assets\]]
local STOCK, RIM, RING = ASSETS .. "cache_card_stock", ASSETS .. "cache_card_rim", ASSETS .. "cache_card_ring"
local MORPHEUS = [[Fonts\MORPHEUS.ttf]]
local OWN = [[AddOns\EbonAPI]]
local GOLD = { 0.86, 0.68, 0.36 }
local TURN, GAP, LAP = 0.22, 5, 16
local PLAIN = { Copy = true, Play = true, Stop = true }

local function named(id, sign, key)
  return { id = id, sign = sign, tip = function() return L[key] end }
end

Cards.LAYOUTS = {
  named("list", "List", "CARDS_LIST"), named("mosaic", "Mosaic", "CARDS_MOSAIC"),
  named("deck", "Deck", "CARDS_DECK"), named("flip", "Flip", "CARDS_FLIP"),
}

function Cards.ease(host, guard)
  return function(id, duration, act)
    local start = GetTime()

    local function step()
      local part = min(1, (GetTime() - start) / duration)

      if part == 1 then host:Untick(id) end

      guard(act, 1 - (1 - part) ^ 3, part)
    end

    step()
    host:Tick(id, 0.01, step)
  end
end

function Cards.hue(pieces, r, g, b)
  for _, piece in ipairs(pieces) do piece:SetVertexColor(r, g, b) end
end

function Cards.nine(parent, layer, file, wide, high, left, top, right, bottom, cut, size)
  local xs, ys, pieces = { left, left + cut, right - cut, right }, { top, top + cut, bottom - cut, bottom }, {}

  for line = 0, 2 do
    for column = 0, 2 do
      local piece = parent:CreateTexture(nil, layer)

      piece:SetTexture(file)
      piece:SetTexCoord(xs[column + 1] / wide, xs[column + 2] / wide, ys[line + 1] / high, ys[line + 2] / high)
      piece:SetPoint("TOPLEFT", parent, (line < 2 and "TOP" or "BOTTOM") .. (column < 2 and "LEFT" or "RIGHT"),
        column < 2 and column * size or -size, line < 2 and -line * size or size)
      piece:SetPoint("BOTTOMRIGHT", parent, (line < 1 and "TOP" or "BOTTOM") .. (column < 1 and "LEFT" or "RIGHT"),
        column < 1 and size or (column - 2) * size, line < 1 and -size or (2 - line) * size)
      pieces[#pieces + 1] = piece
    end
  end

  return pieces
end

local function sheetOf(parent, layer, file)
  return Cards.nine(parent, layer, file, 256, 512, 0, 0, 256, 512, 44, 20)
end

function Cards.resize(text, size, file)
  local font, _, flags = text:GetFont()

  text:SetFont(file or font, size, flags)
end

function Cards.box(parent)
  return Bricks.frame(CreateFrame("Frame", nil, parent), "small", "card", "borderDim")
end

function Cards.rule(parent, alpha)
  local rule = parent:CreateTexture(nil, "ARTWORK")

  rule:SetTexture(Bricks.media("solid"))
  Bricks.paint(rule, "SetVertexColor", "borderDim")
  rule:SetAlpha(alpha or 1)
  rule:SetHeight(1)
  rule:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, 0)
  rule:SetPoint("TOPRIGHT", parent, "TOPRIGHT", 0, 0)

  return rule
end

function Cards.write(parent, font, size)
  local text = parent:CreateFontString(nil, "OVERLAY", font)

  text:SetJustifyH("LEFT")

  if size then Cards.resize(text, size) end

  return text
end

function Cards.picture(parent, layer, size, file)
  local texture = parent:CreateTexture(nil, layer)

  texture:SetWidth(size)
  texture:SetHeight(size)
  texture:SetTexture(file)

  return texture
end

function Cards.warm(button, text)
  button:SetScript("OnEnter", function() text:SetTextColor(1, 1, 1) end)
  button:SetScript("OnLeave", function() text:SetTextColor(1, 0.82, 0) end)
end

function Cards.face(owner, parent, size)
  local face = Kit.create(owner, "portrait", parent, { size = size, ringInset = 4 })
  local show = face.SetIcon

  function face:SetArt(path, dim)
    if path ~= self.path then
      show(self, path)
      if find(path, OWN, 1, true) then self.icon:SetTexture(path) end
    end

    local light = dim and 0.6 or 1

    self.icon:SetDesaturated(dim and true or false)
    self.icon:SetVertexColor(light, light, light)
  end

  return face
end

function Cards.press(face, size, read, onClick)
  local button = CreateFrame("Button", nil, face)

  button:SetAllPoints(face)
  Tip.bind(button, Bricks.tipOf(read))

  if onClick then
    local light = Cards.picture(button, "HIGHLIGHT", size, Bricks.media("circle"))

    light:SetVertexColor(1, 1, 1, 0.25)
    light:SetPoint("CENTER", button, "CENTER", 0, 0)
    button:SetScript("OnClick", onClick)
  end

  return button
end

function Cards.sign(parent, sign, tip, onClick)
  local button = CreateFrame("Button", nil, parent)
  local art = Cards.picture(button, "ARTWORK", 26)

  local function light(over)
    local part = over and 1 or 0.88

    if PLAIN[button.sign] then art:SetVertexColor(part, 0.82 * part, over and 0.3 or 0) else art:SetVertexColor(part, part, part) end
  end

  button:SetWidth(32)
  button:SetHeight(30)
  art:SetPoint("CENTER", button, "CENTER", 0, 0)
  Tip.bind(button, Bricks.tipOf(function(self) return self.tip end))
  button:HookScript("OnEnter", function() light(true) end)
  button:HookScript("OnLeave", function() light() end)
  button:SetScript("OnClick", function(self)
    PlaySound("igMainMenuOptionCheckBoxOn")
    onClick(self)
  end)

  function button:Set(name, text)
    self.sign, self.tip = name, text
    art:SetTexture(Bricks.media("signs") .. name)
    light(self:IsMouseOver())
    Tip.refresh(self)
  end

  button:Set(sign, tip)

  return button
end

function Cards.fold(texture, open)
  texture:SetTexture(open and [[Interface\Buttons\UI-MinusButton-Up]] or [[Interface\Buttons\UI-PlusButton-Up]])
end

function Cards.switch(parent, list, value, pick)
  local items = {}

  for i, each in ipairs(list) do items[i] = { id = each[1], text = L[each[2]] } end

  return Kit.create("EbonAPI", "choice", parent, { shape = "switch", items = items, value = value, onChange = pick })
end

function Cards.reel(build, parent)
  local reel = { count = 0 }

  function reel:Start()
    self.count = 0
  end

  function reel:Take()
    self.count = self.count + 1
    self[self.count] = self[self.count] or build(parent)
    self[self.count]:Show()

    return self[self.count]
  end

  function reel:Finish()
    for i = self.count + 1, #self do self[i]:Hide() end
  end

  return reel
end

function Cards.tabs(owner, parent, read, pick)
  local tabs = Cards.reel(function()
    local tab = Kit.create(owner, "boardtab", parent, { onClick = function(self) pick(self.each) end })

    Tip.bind(tab, Bricks.tipOf(function(self) return read(self.each) end))

    return tab
  end)

  function tabs:Fill(entries, room, x, y)
    local wide, tight = 0, 0

    self:Start()

    for i, each in ipairs(entries) do
      local tab = self:Take()

      tab.each = each
      tab:SetScale(1)
      tab:SetLabel(each.label, each.on)
      tab:SetPoint("TOPLEFT", self[i - 1] or parent, i > 1 and "TOPRIGHT" or "TOPLEFT", i > 1 and -LAP or x, i > 1 and 0 or y)
      wide = wide + tab:GetWidth() - LAP
    end

    self:Finish()

    for i = 1, #entries do tight = tight + self[i]:Tighten(max(0, (wide - room) / #entries)) - LAP end

    for i = 1, #entries do self[i]:SetScale(min(1, room / tight)) end
  end

  return tabs
end

function Cards.stone(owner, parent, size, lift)
  local card = CreateFrame("Button", nil, parent)

  card:SetFrameLevel(parent:GetFrameLevel() + (lift or 1))
  card.stock, card.rim = sheetOf(card, "BACKGROUND", STOCK), sheetOf(card, "BORDER", RIM)
  card.face = Cards.face(owner, card, size)
  card.ring = card.face:CreateTexture(nil, "OVERLAY")
  card.ring:SetTexture(RING)
  card.ring:SetPoint("TOPLEFT", card.face, "TOPLEFT", -3, 3)
  card.ring:SetPoint("BOTTOMRIGHT", card.face, "BOTTOMRIGHT", 3, -3)
  card.name, card.note = Cards.write(card, "GameFontNormal"), Cards.write(card, "GameFontHighlightSmall")
  card.note:SetTextColor(0.72, 0.66, 0.55)

  function card:Tone(light, gray)
    local r, g, b = GOLD[1] * light, GOLD[2] * light, GOLD[3] * light

    if gray then r, b = g, g end

    Cards.hue(self.rim, r, g, b)
    self.ring:SetVertexColor(r, g, b)
    self.face.icon:SetDesaturated(gray)
    self.face.icon:SetVertexColor(light, light, light)
  end

  function card:Name(text, wide, large, small, most)
    local name = self.name

    name:SetWidth(0)
    Cards.resize(name, large, MORPHEUS)
    name:SetText(text)

    if name:GetStringWidth() > wide then
      large = small
      Cards.resize(name, large)
    end

    local high = (name:GetStringWidth() > wide and (most or 2) or 1) * (large + 1)

    name:SetWidth(wide)
    name:SetHeight(high)

    return high
  end

  function card:Group(group, wide, large, small)
    self.group = group
    self.face:SetArt(group.icon)
    self.note:SetText(group.note)
    self.name:SetPoint("TOPLEFT", self.face, "TOPRIGHT", 9, (self:Name(group.text, wide, large, small) + (group.note and 11 or 0) - self.face:GetHeight()) / 2)
    self.note:SetPoint("TOPLEFT", self.name, "BOTTOMLEFT", 0, 0)

    if self.crown then self.crown:Fill(group) end
  end

  card:Tone(1)

  return card
end

function Cards.mini(parent, view)
  local mini = Cards.stone(view.spec.owner, parent, 28)
  local glow = sheetOf(mini, "HIGHLIGHT", STOCK)

  for _, piece in ipairs(glow) do
    piece:SetBlendMode("ADD")
    piece:SetAlpha(0.8)
  end

  mini.sum = Cards.write(mini, "GameFontHighlightSmall")
  mini.name:SetJustifyH("CENTER")
  mini:SetScript("OnClick", function(self)
    local x, y = self:GetCenter()

    view.open, view.from = self.group.key, { x - view:GetLeft(), view:GetTop() - y }
    view.spec.refresh()
  end)

  function mini:Fill(item)
    local group = item.group
    local none = group.none
    local high = self:Name(group.text, item.w - 8, item.large, 12)

    self.group = group
    self.face:SetSize(item.face)
    self.face:SetArt(group.icon)
    self.face:SetPoint("TOP", self, "TOP", 0, (item.face + high + 20 - item.h) / 2)
    self.name:SetPoint("TOP", self.face, "BOTTOM", 0, -3)
    self.sum:SetPoint("TOP", self.name, "BOTTOM", 0, -2)
    self:Tone(none and 0.5 or 1, none and true)

    if none then
      self.sum:SetText(none)
      self.sum:SetTextColor(0.72, 0.66, 0.55)
      self.name:SetTextColor(0.49, 0.46, 0.42)
      self:Disable()
    else
      self.sum:SetTextColor(1, 1, 1)
      self.name:SetTextColor(1, 0.82, 0)
      view.spec.sum(self, item)
      self:Enable()
    end
  end

  return mini
end

local function bigOf(view)
  local spec = view.spec
  local big = Cards.stone(spec.owner, view, spec.face, 6)

  big.face:SetPoint("TOPLEFT", big, "TOPLEFT", spec.left, -spec.top)
  big.close = CreateFrame("Button", nil, big, "UIPanelCloseButton")
  big.close:SetPoint("TOPRIGHT", big, "TOPRIGHT", -5, -5)
  big.close:SetScript("OnClick", function()
    view.open = nil
    spec.refresh()
  end)
  Tip.bind(big.close, Bricks.tipOf(function() return L.CARDS_TURN end))
  big.sheet = spec.build(big, view)

  function big:Seat(x, y, scale)
    self:SetScale(scale)
    self:SetPoint("CENTER", view, "TOPLEFT", (self.across + x) / scale, (y - self.middle) / scale)
  end

  function big:Bare(on)
    for _, part in ipairs({ self.face, self.name, self.note, self.sheet, self.crown }) do Lib.setShown(part, not on) end

    Lib.setShown(self.close, not on and self.closes)
  end

  function big:Fill(group, wide, high, top)
    local left = (view.wide - wide) / 2

    self:SetWidth(wide)
    self:Group(group, wide - spec.room - (self.closes and 30 or 0), spec.large or 20, spec.small or 17)
    high = spec.fill(self, group, wide, high) or high

    if spec.seat then left, top = spec.seat(view, group, wide, high) end

    self.across, self.middle, self.high = left + wide / 2, top + high / 2, high
    self:SetHeight(high)
    self:Bare(false)
    self:Seat(0, 0, 1)
  end

  function big:Slide(from)
    spec.ease("cardTurn", TURN, function(ease) self:Seat(from * (1 - ease), 0, 0.88 + 0.12 * ease) end)
  end

  function big:Turn(from)
    local wide, high, x, y = self:GetWidth(), self.high, from[1] - self.across, self.middle - from[2]

    spec.ease("cardTurn", TURN, function(ease, part)
      self:SetWidth(40 + (wide - 40) * ease)
      self:SetHeight(high * (0.35 + 0.65 * ease))
      self:Seat(x * (1 - ease), y * (1 - ease), 1)
      self:Bare(part < 1)
    end)
  end

  return big
end

local function sideOf(view, side)
  local own, way = view.spec.side, side == "LEFT" and 1 or -1
  local card = Cards.stone(view.spec.owner, view, own.face)

  if own.named then
    card.face:SetPoint("CENTER", card, side, way * own.at, 24)
    card.name:SetPoint("TOP", card.face, "BOTTOM", 0, -7)
    card.name:SetJustifyH("CENTER")
    card.note:SetPoint("TOP", card.name, "BOTTOM", 0, -3)
  else
    card.face:SetPoint(side, card, side, -way, 0)
    Tip.bind(card, Bricks.tipOf(function(self) return self.group.text, self.group.note end))
  end

  function card:Lit(on)
    self:Tone(on and 1 or 0.6)
    self.name:SetAlpha(on and 1 or 0.6)
    self.note:SetAlpha(on and 1 or 0.6)
  end

  function card:Fill(group, high, top)
    self.group = group
    self.face:SetArt(group.icon)
    self:Lit(false)
    self:SetHeight(high - 2 * own.inset)
    self:SetPoint("TOP" .. side, view, "TOPLEFT", side == "LEFT" and own.edge or view.wide - own.edge, -top - own.inset)

    if own.named then
      self:Name(group.text, own.named, 14, 12, 3)
      self.note:SetText(group.note)
    end
  end

  Cards.hue(card.stock, 0.6, 0.6, 0.6)
  card:SetWidth(own.wide)
  card:SetScript("OnClick", function(self) view:Turn(self.group.key) end)
  card:HookScript("OnEnter", function(self) self:Lit(true) end)
  card:HookScript("OnLeave", function(self) self:Lit(false) end)

  return card
end

function Cards.view(parent, spec)
  local view = CreateFrame("Frame", nil, parent)

  view.spec, view.wide, view.sides, view.groups = spec, spec.wide, {}, {}
  view:SetWidth(spec.wide)
  view:SetHeight(spec.high)
  view:SetFrameLevel(parent:GetFrameLevel() + 1)
  view:EnableMouseWheel(true)
  view:SetScript("OnMouseWheel", function(self, delta)
    if not self:Step(-delta) and spec.wheel then spec.wheel(delta) end
  end)

  function view:Turn(key)
    for i, group in ipairs(self.groups) do
      if group.key == key and i ~= self.index then
        self.slide = (i - self.index) % #self.groups <= #self.groups / 2 and 70 or -70
        spec.turn(self, key)
        spec.refresh()
      end
    end
  end

  function view:Step(way)
    local count = self.layout == "deck" and #self.groups or 0

    if count > 1 then self:Turn(self.groups[(self.index - 1 + way) % count + 1].key) end

    return count > 1
  end

  function view:Around(key, high, top)
    local count = #self.groups

    self.index = 1

    for i, group in ipairs(self.groups) do
      if group.key == key then self.index = i end
    end

    for i, side in ipairs({ "LEFT", "RIGHT" }) do
      self.sides[i] = self.sides[i] or sideOf(self, side)

      if count > 2 or i == 2 and count > 1 then
        self.sides[i]:Fill(self.groups[(self.index + 2 * i - 4) % count + 1], high, top)
        self.sides[i]:Show()
      end
    end

    return self.groups[self.index]
  end

  function view:Front(group, wide, high, top, closes)
    if group then
      self.big = self.big or bigOf(self)
      self.big.closes = closes
      self.big:Fill(group, wide, high, top)
      self.big:Show()

      if self.slide then self.big:Slide(self.slide) elseif self.from then self.big:Turn(self.from) end
    elseif self.big then
      self.big:Hide()
    end

    self.slide, self.from = nil, nil
  end

  return view
end

function Cards.columns(items, count, pace, gap)
  local weights = {}

  for _, item in ipairs(items) do
    local column = 1

    for i = 2, count do
      if (weights[i] or 0) < (weights[column] or 0) then column = i end
    end

    item.column, item.x = column, (column - 1) * pace
    weights[column] = (weights[column] or 0) + item.weight + gap
  end
end

function Cards.stack(items, gap)
  local ends, height = {}, 0

  for _, item in ipairs(items) do
    item.y = ends[item.column] or 0
    height = max(height, item.y + item.h)
    ends[item.column] = item.y + item.h + gap
  end

  return height
end

local function iconOf(row, wide, high, size, pick)
  local button = CreateFrame("Button", nil, row)
  local rim, fill = button:CreateTexture(nil, "BACKGROUND"), button:CreateTexture(nil, "BORDER")
  local sign = Cards.picture(button, "ARTWORK", size)

  button:SetWidth(wide)
  button:SetHeight(high)
  rim:SetTexture(0.72, 0.57, 0.25, 1)
  rim:SetPoint("TOPLEFT", button, "TOPLEFT", -1, 1)
  rim:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 1, -1)
  fill:SetTexture(0.17, 0.13, 0.03, 1)
  fill:SetAllPoints(button)
  sign:SetPoint("CENTER", button, "CENTER", 0, 0)
  Tip.bind(button, Bricks.tipOf(function(self) return self.item.tip() end))

  local function light(self, over)
    if self.on then sign:SetVertexColor(1, 0.82, 0) elseif over then sign:SetVertexColor(1, 1, 1) else sign:SetVertexColor(0.49, 0.46, 0.39) end
  end

  button:HookScript("OnEnter", function(self) light(self, true) end)
  button:HookScript("OnLeave", function(self) light(self) end)
  button:SetScript("OnClick", function(self)
    if self.on then return end

    PlaySound("igMainMenuOptionCheckBoxOn")
    pick(self.item.id, self.item)
  end)

  function button:Fill(item, on)
    self.item, self.on = item, on
    sign:SetTexture(Bricks.media("signs") .. item.sign)
    Lib.setShown(rim, on)
    Lib.setShown(fill, on)
    light(self, self:IsMouseOver())
    self:Show()
  end

  return button
end

function Cards.icons(parent, wide, high, size, pick)
  local row = CreateFrame("Frame", nil, parent)

  row:SetHeight(high)

  function row:Fill(items, chosen)
    for i, item in ipairs(items) do
      self[i] = self[i] or iconOf(self, wide, high, size, pick)
      self[i]:SetPoint("LEFT", self, "LEFT", (i - 1) * (wide + GAP), 0)
      self[i]:Fill(item, item.id == chosen)
    end

    for i = #items + 1, #self do self[i]:Hide() end

    self:SetWidth(max(1, #items * (wide + GAP) - GAP))
  end

  return row
end
