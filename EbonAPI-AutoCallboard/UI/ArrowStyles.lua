local Core = AutoCallboardCore
local Skin = AutoCallboardSkin
local RT = AutoCallboardRuntime
local L = AutoCallboardLocale

local THEME = Skin.THEME

local TILE_W = 112
local TILE_H = 124
local PREVIEW_W = 100
local PREVIEW_H = 90
local PREVIEW_TOP = 6

local FRAME_STEP = 1 / 30
local DEMO_YARDS = "120"
local DISC = "Interface\\Minimap\\UI-Minimap-Background"
local FLAT = "Interface\\Buttons\\WHITE8X8"
local POI = "Interface\\AddOns\\ProjectEbonhold\\DragonUI\\Textures\\Minimap\\"
local MATTER = "Interface\\AddOns\\EbonAPI-Skin-Magmathar\\Media\\Matiere\\"

local ASTRO_SIDE = 240
local CROWN_RADIUS = 155
local MEDAL = 50
local CROWN_SPAN = 2 * CROWN_RADIUS + MEDAL
local LABEL_ROOM = 16
local HUB_X = 0.0043
local HUB_Y = 0.0216
local COLUMN_W = 182
local ROW_H = 32
local GRID_GAP = 4
local HEADER_H = 44
local PANE_W = 232
local PANE_GAP = 12
local PANE_TAB = 28
local PANE_RING = 184
local CENTER_GROW = 1.35
local SHADE_SPAN = 1.7
local PANE_LEGEND = 22
local PANE_STATUS = 24
local PANE_PAD = 20
local PANE_BELOW = 14
local GRID_STEP = 16
local GRAVITY_R = 110
local GRAVITY_A = 6
local GRAVITY_SMOOTH = 10
local DOT_BASE = 0.08
local DOT_GAIN = 0.14
local SWEEP_SECONDS = 4
local WAVE_SECONDS = 1.2
local PULSE_SECONDS = 1.6
local FADE_SECONDS = 0.15
local TYPE_SECONDS = 0.035
local ARIAL = "Fonts\\ARIALN.TTF"
local GLYPH = "[%z\1-\127\194-\244][\128-\191]*"
local MEDIA = "Interface\\AddOns\\EbonAPI-AutoCallboard\\Media\\"
local SWEEP_TEXTURE = MEDIA .. "Sweep"
local LINE_TEXTURE = MEDIA .. "Line"
local SWEEP_REACH = 62.5
local LINE_TEXELS = 32

local floor, min, max, sin, cos, rad, deg = math.floor, math.min, math.max, math.sin, math.cos, math.rad, math.deg

local function Hex(value)
  return floor(value / 65536) / 255, floor(value / 256) % 256 / 255, value % 256 / 255
end

local function Tone(key, fallback)
  local color = key and THEME[key]

  if color then
    return color[1], color[2], color[3], color[4] or 1
  end

  local r, g, b = Hex(fallback)

  return r, g, b, 1
end

local function ApplySkin(id)
  local appearance = RT.state and RT.state.appearance

  if not appearance then
    return
  end

  appearance.arrowSkin = Core.sanitizeArrowSkin(id)
  RT.TouchState()
  RT.OnArrowSkinChanged()
end

local function Chosen()
  local appearance = RT.state and RT.state.appearance

  return appearance and appearance.arrowSkin or Core.ARROW_SKIN_DEFAULT
end

local function ScrollAncestors(frame)
  local list = {}
  local node = frame:GetParent()

  while node do
    if node.GetObjectType and node:GetObjectType() == "ScrollFrame" then
      list[#list + 1] = node
    end

    node = node.GetParent and node:GetParent() or nil
  end

  return list
end

local function InsideScrolls(tile)
  tile.scrolls = ScrollAncestors(tile)

  local top, bottom, left, right = tile:GetTop(), tile:GetBottom(), tile:GetLeft(), tile:GetRight()

  if not (top and bottom and left and right) then
    return false
  end

  for _, scroll in ipairs(tile.scrolls) do
    local sTop, sBottom, sLeft, sRight = scroll:GetTop(), scroll:GetBottom(), scroll:GetLeft(), scroll:GetRight()

    if not (sTop and sBottom and sLeft and sRight) then
      return false
    end

    if top > sTop or bottom < sBottom or left < sLeft or right > sRight then
      return false
    end
  end

  return true
end

function RT.SyncArrowModel(tile)
  local model = tile.model

  if not model then
    return
  end

  if tile:IsVisible() and InsideScrolls(tile) then
    tile.scrolls = ScrollAncestors(tile)

    local outer = tile.scrolls[#tile.scrolls]

    if outer then
      if model:GetParent() ~= outer:GetParent() then
        model:SetParent(outer:GetParent())
      end

      model:SetFrameLevel(outer:GetFrameLevel() + 20)
    end

    if not model:IsShown() then
      model:Show()
    end
  elseif model:IsShown() then
    model:Hide()
  end
end

local REFERENCE_W = 142
local MINI_FILL = 2.5
local MINI_SPAN = 7.7
local SCREEN_HEIGHT = 0.6
local pool = {}

local function WorldUnit()
  local ratio = GetScreenWidth() / GetScreenHeight()

  return 1 / (SCREEN_HEIGHT * math.sqrt(1 + ratio * ratio))
end

local function Orphaned(frame)
  local node = frame

  while node do
    local up = node:GetParent()

    if not up then
      return node ~= UIParent and node ~= WorldFrame
    end

    node = up
  end

  return true
end

local function AcquireModel(host, tile)
  for _, model in ipairs(pool) do
    if not model.owner or (model.owner ~= tile and Orphaned(model.owner)) then
      if model.owner then
        model.owner.model = nil
      end

      model:Hide()
      model:ClearAllPoints()
      model:SetParent(host)
      model:SetScript("OnShow", nil)
      model.owner = tile

      return model
    end
  end

  local model = CreateFrame("PlayerModel", nil, host)

  model:Hide()
  model.owner = tile
  pool[#pool + 1] = model

  return model
end

local function DressModel(tile)
  local model = tile.model

  model:SetFacing(0)
  model:SetPosition(0, 0, 0)
  RT.DressArrowModel(model, tile.skin)
  tile.loadedAt = GetTime()
  pcall(model.SetModelScale, model, Core.arrowModelScale(tile.skin) * tile.grow)
end

function RT.BuildArrowTile(parent, skin, options)
  options = options or {}

  local boxWidth = options.boxWidth or PREVIEW_W
  local boxHeight = options.boxHeight or PREVIEW_H
  local top = options.bare and 0 or PREVIEW_TOP

  local tile = CreateFrame("Button", options.name, parent)
  local surface = tile

  if options.bare then
    tile:SetWidth(boxWidth)
    tile:SetHeight(boxHeight)
    tile:EnableMouse(false)
  else
    tile:SetWidth(TILE_W)
    tile:SetHeight(TILE_H)
    surface = Skin.Backdrop(tile)
  end

  tile.skin = skin

  if skin.kind == "model" then
    local scrolls = ScrollAncestors(tile)
    local host = scrolls[#scrolls] and scrolls[#scrolls]:GetParent() or tile

    tile.scrolls = scrolls
    tile.grow = boxWidth / REFERENCE_W

    if options.mini then
      tile.grow = tile.grow * MINI_FILL * MINI_SPAN / (Core.arrowModelSpan(skin) or MINI_SPAN)
    end

    tile.model = AcquireModel(host, tile)
    tile.model:SetWidth(boxWidth)
    tile.model:SetHeight(boxHeight)
    tile.model:SetPoint("TOP", tile, "TOP", 0, -top)
    tile.model:SetScript("OnShow", function(self)
      DressModel(tile)

      if tile.angle then
        RT.PaintArrowTile(tile, tile.angle)
      end
      end)
    DressModel(tile)
    tile:SetScript("OnShow", function()
      RT.SyncArrowModel(tile)
      end)
    tile:SetScript("OnHide", function()
      if tile.model then
        tile.model:Hide()
      end
      end)
  else
    local width, height = RT.ArrowSheetSize(boxWidth)
    tile.texture = surface:CreateTexture(nil, "ARTWORK")
    tile.texture:SetTexture(RT.ArrowSheetTexture())
    tile.texture:SetWidth(width)
    tile.texture:SetHeight(height)
    tile.texture:SetPoint("CENTER", tile, "TOP", 0, -(top + boxHeight / 2))
    Skin.ApplyColor(tile.texture, "SetVertexColor", "checked")
  end

  if not options.bare then
    tile.label = surface:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    tile.label:SetPoint("BOTTOMLEFT", tile, "BOTTOMLEFT", 4, 6)
    tile.label:SetPoint("BOTTOMRIGHT", tile, "BOTTOMRIGHT", -4, 6)
    tile.label:SetJustifyH("CENTER")
    RT.Localized(tile.label, skin.labelKey)
  end

  if options.pick then
    tile:RegisterForClicks("LeftButtonUp")
    tile:SetScript("OnClick", function(self)
      options.pick(self.skin.id)
      end)
    tile:SetScript("OnEnter", function(self)
      Skin.Highlight(self.acbBox, "hover")
      end)
    tile:SetScript("OnLeave", function(self)
      Skin.Highlight(self.acbBox, self.selected and "drop" or nil)
      end)
  end

  return tile
end

function RT.PaintArrowTile(tile, angle)
  if type(tile) ~= "table" then
    return
  end

  tile.angle = angle

  if tile.model then
    RT.SyncArrowModel(tile)

    local facing = Core.arrowModelFacing(tile.skin, angle)

    tile.model:SetFacing(facing)

    if tile.skin.pivot and GetTime() > (tile.loadedAt or 0) then
      local x, y, z = Core.arrowModelOffset(tile.skin, facing)
      local reach = WorldUnit() * tile.grow

      tile.model:SetPosition(x * reach, y * reach, z * reach)
    end
  elseif tile.texture then
    RT.PaintArrowSheet(tile.texture, angle)
  end
end

local function Flat(parent, layer, r, g, b, a)
  local texture = parent:CreateTexture(nil, layer)

  texture:SetTexture(r, g, b, a or 1)

  return texture
end

local function Round(parent, layer, r, g, b, a, size)
  local texture = parent:CreateTexture(nil, layer)

  texture:SetTexture(DISC)
  texture:SetVertexColor(r, g, b, a or 1)
  texture:SetWidth(size)
  texture:SetHeight(size)

  return texture
end

local function Text(parent, size, key, r, g, b)
  local text = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
  local face = text:GetFont()

  text:SetFont(face, size)
  text:SetTextColor(r, g, b)

  if key then
    RT.Localized(text, key)
  end

  return text
end

local function Frame(parent, width, height)
  local frame = CreateFrame("Frame", nil, parent)

  frame:SetWidth(width)
  frame:SetHeight(height)

  return frame
end

local function Boxed(frame)
  frame:SetBackdrop({ bgFile = FLAT, edgeFile = FLAT, edgeSize = 1, insets = { left = 1, right = 1, top = 1, bottom = 1 } })
end

local function Entries(parent, width, height, skinAt, c)
  local entry = CreateFrame("Button", nil, parent)

  entry:SetWidth(width)
  entry:SetHeight(height)
  entry:RegisterForClicks("LeftButtonUp")

  local skin = Core.arrowSkinAt(skinAt)

  entry.id = skin.id
  entry.skin = skin

  entry:SetScript("OnClick", function()
    ApplySkin(skin.id)
    c.update()
    end)
  entry:SetScript("OnEnter", function()
    c.hover = skin.id
    c.update()
    end)
  entry:SetScript("OnLeave", function()
    if c.hover == skin.id then
      c.hover = nil
      c.update()
    end
    end)

  c.entries[#c.entries + 1] = entry

  return entry, skin
end

local function Controller(root)
  local c = { hover = nil, entries = {}, tiles = {}, centers = {}, elapsed = FRAME_STEP }

  function c.shown()
    return c.hover or Chosen()
  end

  function c.center(parent, size_w, size_h, anchor)
    local shade = CreateFrame("Frame", nil, parent)
    local span = floor(math.max(size_w, size_h) * SHADE_SPAN + 0.5)

    shade:SetWidth(span)
    shade:SetHeight(span)
    anchor(shade)

    local dark = shade:CreateTexture(nil, "BACKGROUND")
    dark:SetTexture(MEDIA .. "Ombre.tga")
    dark:SetAllPoints(shade)

    for i = 1, Core.arrowSkinCount() do
      local skin = Core.arrowSkinAt(i)
      local tile = RT.BuildArrowTile(parent, skin, { bare = true, boxWidth = size_w, boxHeight = size_h })

      anchor(tile)
      tile:Hide()
      c.centers[skin.id] = tile
    end
  end

  function c.update()
    local id, chosen = c.shown(), Chosen()

    for _, entry in ipairs(c.entries) do
      entry.paint(entry.id == chosen, entry.id == c.hover)
    end

    for key, tile in pairs(c.centers) do
      if key == id then
        tile:Show()
      else
        tile:Hide()
      end
    end

    if c.legend then
      c.legend(id)
    end
  end

  root:SetScript("OnShow", function()
    c.elapsed = FRAME_STEP
    c.update()
    end)

  root:SetScript("OnUpdate", function(self, delta)
    if not self:IsVisible() then
      return
    end

    c.elapsed = c.elapsed + (delta or 0)

    if c.elapsed < FRAME_STEP then
      return
    end

    local step = c.elapsed

    c.elapsed = 0

    local angle = RT.RouteArrowPreviewAngle()

    for _, tile in ipairs(c.tiles) do
      RT.PaintArrowTile(tile, angle)
    end

    RT.PaintArrowTile(c.centers[c.shown()], angle)

    if c.step then
      c.step(step)
    end
    end)

  return c
end

local function Mini(c, parent, skin, w, h)
  local tile = RT.BuildArrowTile(parent, skin, { bare = true, mini = true, boxWidth = w, boxHeight = h })

  c.tiles[#c.tiles + 1] = tile

  return tile
end

local function AzerothScale(width)
  return min(1, width / CROWN_SPAN)
end

local function AzerothHeight(width)
  local k = AzerothScale(width)
  local top = floor((CROWN_RADIUS * cos(rad(18)) + MEDAL / 2) * k + 0.5)

  return 2 * top + floor(LABEL_ROOM * k + 0.5)
end

local function BuildAzeroth(parent, width)
  local function Round(owner, layer, r, g, b, a, size)
    local texture = owner:CreateTexture(nil, layer)

    texture:SetTexture(MEDIA .. "Disque")
    texture:SetVertexColor(r, g, b, a or 1)
    texture:SetWidth(size)
    texture:SetHeight(size)

    return texture
  end

  local k = AzerothScale(width)
  local height = AzerothHeight(width)
  local root = Frame(parent, width, height)
  local c = Controller(root)
  local side = floor(ASTRO_SIDE * k + 0.5)
  local top = floor((height - floor(LABEL_ROOM * k + 0.5)) / 2)
  local hubX, hubY = HUB_X * side, HUB_Y * side

  local body = Frame(root, side, side)
  body:SetPoint("CENTER", root, "TOPLEFT", width / 2, -top)

  local plans = {}

  for i = 1, 4 do
    plans[i] = Frame(body, side, side)
    plans[i]:SetAllPoints(body)
  end

  local shadow = Round(plans[1], "ARTWORK", 0, 0, 0, 0.5, side * 0.95)
  shadow:SetPoint("CENTER", body, "CENTER", 14 * k, -18 * k)

  local reach = 62 * k
  local ink = { Hex(0x2B1B0C) }

  local function Dot(size)
    local dot = Round(plans[2], "ARTWORK", ink[1], ink[2], ink[3], 0, size)
    dot:Hide()

    return dot
  end

  local function Put(texture, x, y)
    texture:ClearAllPoints()
    texture:SetPoint("CENTER", body, "CENTER", floor(x * 10 + 0.5) / 10, floor(y * 10 + 0.5) / 10)
  end

  local parchment = plans[2]:CreateTexture(nil, "BACKGROUND")
  parchment:SetTexture(MEDIA .. "Parchemin")
  parchment:SetWidth(214 * 128 / 124 * k)
  parchment:SetHeight(214 * 128 / 124 * k)
  parchment:SetPoint("CENTER", body, "CENTER", 0, 0)

  local dots, prints = {}, {}

  for i = 1, 11 do
    dots[i] = Dot(2.4 * k)
  end

  for i = 1, 4 do
    prints[i] = Dot(3.4 * k)
  end

  local gem = plans[2]:CreateTexture(nil, "OVERLAY")
  gem:SetTexture(POI .. "objecticons")
  gem:SetTexCoord(0.125, 0.25, 0.5, 1)
  gem:SetWidth(26 * k)
  gem:SetHeight(26 * k)
  gem:SetPoint("CENTER", body, "CENTER", 0, 0)

  local north = Text(plans[2], max(8, floor(12 * k + 0.5)), nil, Hex(0x3A2810))
  north:SetText("N")

  local ringSide = 256 * 107 / 107.49 * k
  local ring = plans[3]:CreateTexture(nil, "ARTWORK")
  ring:SetTexture(POI .. "MinimapBorder")
  ring:SetWidth(ringSide)
  ring:SetHeight(ringSide)
  ring:SetPoint("CENTER", body, "CENTER", -(0.5 - 129.35 / 256) * ringSide, (131.69 / 256 - 0.5) * ringSide)

  local player = plans[3]:CreateTexture(nil, "OVERLAY")
  player:SetTexture(POI .. "poi-player")
  player:SetWidth(22 * k)
  player:SetHeight(22 * k)
  player:SetPoint("CENTER", body, "CENTER", 0, 0)

  local clock, spin, speed, glow, hit, ahead = 0, nil, 0, 0, -10, false

  function c.step(dt)
    dt = min(dt, 0.05)
    clock = clock + dt

    local facing = deg(GetPlayerFacing and GetPlayerFacing() or 0)
    local rel = deg(RT.RouteArrowPreviewAngle() or 0)

    spin = spin or facing

    local gap = (facing - spin + 180) % 360 - 180
    speed = speed + (9 * gap - 5.4 * speed) * dt
    spin = spin + speed * dt

    local aim = (rel + 180) % 360 - 180
    local lock = math.abs(aim) < 8

    if lock and not ahead then
      hit = clock
    end

    ahead = lock
    glow = glow + ((lock and 1 or 0) - glow) * min(1, dt * 6)

    local a = rad(rel)
    local sa, ca = sin(a), cos(a)
    local lift = clock - hit
    lift = lift >= 0 and lift < 0.6 and 7 * k * sin(math.pi * lift / 0.6) or 0

    Put(gem, reach * sa, reach * ca + lift)

    local n = rad(-spin)
    local sn, cs = sin(n), cos(n)

    parchment:SetTexCoord(
      0.5 - 0.5 * cs - 0.5 * sn, 0.5 + 0.5 * sn - 0.5 * cs,
      0.5 - 0.5 * cs + 0.5 * sn, 0.5 + 0.5 * sn + 0.5 * cs,
      0.5 + 0.5 * cs - 0.5 * sn, 0.5 - 0.5 * sn - 0.5 * cs,
      0.5 + 0.5 * cs + 0.5 * sn, 0.5 - 0.5 * sn + 0.5 * cs
    )
    Put(north, 97 * k * sin(n), 97 * k * cos(n))

    local shift = (clock / 2.4 % 1) * 6 * k

    for i, dot in ipairs(dots) do
      local at = (i - 1) * 6 * k + shift - 6 * k

      if at > 0 and at < reach - 8 * k then
        Put(dot, at * sa, at * ca)
        dot:SetVertexColor(ink[1], ink[2], ink[3], 0.45 + 0.5 * glow)
        dot:Show()
      else
        dot:Hide()
      end
    end

    for i, step in ipairs(prints) do
      local lateral = i % 2 == 0 and 2.2 * k or -2.2 * k
      local at = reach * (0.2 + 0.2 * (i - 1))
      local p = ((clock + 1.2 * (i - 1)) % 4.8) / 4.8
      local o = p < 0.12 and 0.8 * p / 0.12 or p < 0.55 and 0.8 or 0.8 * (1 - (p - 0.55) / 0.45)

      Put(step, at * sa + ca * lateral, at * ca - sa * lateral)
      step:SetVertexColor(ink[1], ink[2], ink[3], o)
      step:Show()
    end
  end

  local boxW, boxH = floor(90 * CENTER_GROW * k + 0.5), floor(82 * CENTER_GROW * k + 0.5)

  c.center(plans[4], boxW, boxH, function(tile)
    tile:SetPoint("CENTER", body, "CENTER", hubX, hubY)
  end)

  local distance = Text(plans[4], max(8, floor(11 * k + 0.5)), nil, 1, 0.82, 0.3)
  distance:SetPoint("TOP", body, "CENTER", hubX, hubY - boxH / 2 - 4 * k)
  distance:SetText(string.format(L.ROUTE_ARROW_DISTANCE, DEMO_YARDS))

  local medal = floor(MEDAL * k + 0.5)
  local radius = CROWN_RADIUS * k

  for n = 1, Core.arrowSkinCount() do
    local angle = rad(36 * n - 18)
    local entry, skin = Entries(root, medal, medal, n, c)

    entry:SetPoint("CENTER", body, "CENTER", radius * sin(angle), radius * cos(angle))

    local rr, rg, rb = Hex(0xC9A44C)
    local rim = Round(entry, "BACKGROUND", rr, rg, rb, 1, medal)
    rim:SetPoint("CENTER", entry, "CENTER", 0, 0)

    local fill = Round(entry, "BORDER", 0.33, 0.25, 0.14, 1, medal - 2)
    fill:SetPoint("CENTER", entry, "CENTER", 0, 0)

    local mini = Mini(c, entry, skin, floor(45 * k + 0.5), floor(44 * k + 0.5))
    mini:SetPoint("CENTER", entry, "CENTER", 0, 0)

    local label = Text(entry, max(7, floor(10 * k + 0.5)), skin.labelKey, Hex(0xD8CCB0))
    if cos(angle) > 0.5 then
      label:SetPoint("BOTTOM", entry, "TOP", 0, 2)
    else
      label:SetPoint("TOP", entry, "BOTTOM", 0, -2)
    end

    EbonAPI.BuildMark.attach(entry, entry, medal)

    entry.paint = function(selected, hovered)
      local lr, lg, lb = Hex(0xD8CCB0)

      if selected then
        lr, lg, lb = Hex(0xFFD100)
      end

      if hovered then
        lr, lg, lb = 1, 1, 1
      end

      label:SetTextColor(lr, lg, lb)
      EbonAPI.BuildMark.set(entry, hovered or (selected and not c.hover), selected)
    end
  end

  c.update()

  return root
end

local function VSCodeGrid(width)
  local cell = min(COLUMN_W, floor((width - GRID_GAP) / 2))
  local gridW = 2 * cell + GRID_GAP
  local rows = math.ceil(Core.arrowSkinCount() / 2)
  local gridH = rows * (ROW_H + GRID_GAP) - GRID_GAP

  return cell, gridW, gridH, HEADER_H + gridH
end

local function VSCodePane(width)
  local paneW = min(PANE_W, width)
  local ring = floor(PANE_RING * paneW / PANE_W + 0.5)
  local paneH = PANE_TAB + PANE_PAD + ring + PANE_BELOW + PANE_LEGEND + PANE_STATUS

  return paneW, ring, paneH
end

local function VSCodeLayout(width)
  local cell, gridW, gridH = VSCodeGrid(width)
  local paneW, ring, paneH = VSCodePane(width)
  local side = width >= gridW + PANE_GAP + paneW
  local leftH = HEADER_H + gridH
  local height = side and max(leftH, paneH) or (leftH + PANE_GAP + paneH)

  return cell, gridW, gridH, paneW, ring, paneH, side, height
end

local function VSCodeHeight(width)
  return (select(-1, VSCodeLayout(width)))
end

local function Wrap(angle)
  return angle % 360
end

local function Polar(angle, radius)
  local a = rad(angle)

  return radius * sin(a), radius * cos(a)
end

local function Mono(parent, size, r, g, b)
  local text = parent:CreateFontString(nil, "OVERLAY")

  text:SetFont(ARIAL, size)
  text:SetTextColor(r, g, b)

  return text
end

local function VSCodeListHeight(width)
  return (select(4, VSCodeGrid(width)))
end

local function VSCodePaneHeight(width)
  return (select(3, VSCodePane(width)))
end

local function BuildVSCode(parent, width, paneParent, paneWidth)
  local cell, gridW, gridH, paneW, ring, paneH, side, height = VSCodeLayout(width)

  if paneParent then
    paneW, ring, paneH = VSCodePane(paneWidth)
    paneW = paneWidth
    height = HEADER_H + gridH
  end

  local root = Frame(parent, width, height)
  local c = Controller(root)

  local hoverR, hoverG, hoverB, hoverA = Tone("rowHover", 0x2A2D2E)
  local pickR, pickG, pickB = Tone("selected", 0x04395E)
  local accentR, accentG, accentB = Tone("focus", 0x0078D4)
  local paneR, paneG, paneB = Tone("well", 0x181818)
  local edgeR, edgeG, edgeB = Tone("border", 0x2B2B2B)
  local textR, textG, textB = Tone("text", 0xCCCCCC)
  local mutedR, mutedG, mutedB = Tone("muted", 0x9D9D9D)

  local title = Text(root, 14, "ARROW_STYLES_TITLE", textR, textG, textB)
  title:SetPoint("TOPLEFT", root, "TOPLEFT", 0, 0)

  local desc = Text(root, 11, "ARROW_STYLES_DESC", mutedR, mutedG, mutedB)
  desc:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -18)
  desc:SetWidth(gridW)
  desc:SetHeight(HEADER_H - 22)
  desc:SetJustifyH("LEFT")
  desc:SetJustifyV("TOP")

  for n = 1, Core.arrowSkinCount() do
    local column = (n - 1) % 2
    local row = floor((n - 1) / 2)
    local entry, skin = Entries(root, cell, ROW_H, n, c)

    entry:SetPoint("TOPLEFT", root, "TOPLEFT", column * (cell + GRID_GAP), -(HEADER_H + row * (ROW_H + GRID_GAP)))
    Boxed(entry)

    local mini = Mini(c, entry, skin, 28, 28)
    mini:SetPoint("LEFT", entry, "LEFT", 4, 0)

    local label = Text(entry, 13, skin.labelKey, textR, textG, textB)
    label:SetPoint("LEFT", entry, "LEFT", 38, 0)
    label:SetPoint("RIGHT", entry, "RIGHT", -4, 0)
    label:SetJustifyH("LEFT")

    entry.paint = function(selected, hovered)
      if selected then
        entry:SetBackdropColor(pickR, pickG, pickB, 1)
        entry:SetBackdropBorderColor(accentR, accentG, accentB, 1)
        label:SetTextColor(1, 1, 1)
      else
        entry:SetBackdropColor(hoverR, hoverG, hoverB, hovered and hoverA or 0)
        entry:SetBackdropBorderColor(0, 0, 0, 0)
        label:SetTextColor(textR, textG, textB)
      end
    end
  end

  local pane = Frame(paneParent or root, paneW, paneH)

  if paneParent then
    pane:SetPoint("TOPLEFT", paneParent, "TOPLEFT", 0, 0)
  elseif side then
    pane:SetPoint("TOPRIGHT", root, "TOPRIGHT", 0, 0)
  else
    pane:SetPoint("TOPLEFT", root, "TOPLEFT", 0, -(HEADER_H + gridH + PANE_GAP))
  end

  Boxed(pane)
  pane:SetBackdropColor(paneR, paneG, paneB, 1)
  pane:SetBackdropBorderColor(edgeR, edgeG, edgeB, 1)

  local tab = Text(pane, 11, "ARROW_STYLES_PREVIEW", textR, textG, textB)
  tab:SetPoint("TOPLEFT", pane, "TOPLEFT", 10, -8)

  local rule = Flat(pane, "ARTWORK", accentR, accentG, accentB, 1)
  rule:SetHeight(1)
  rule:SetPoint("TOPLEFT", pane, "TOPLEFT", 1, -PANE_TAB)
  rule:SetPoint("TOPRIGHT", pane, "TOPRIGHT", -1, -PANE_TAB)

  local hub = Frame(pane, ring, ring)
  hub:SetPoint("TOP", pane, "TOP", 0, -(PANE_TAB + PANE_PAD))

  local over = Frame(hub, ring, ring)
  over:SetAllPoints(hub)

  local radius = ring / 2
  local ringR, ringG, ringB = Hex(0x3C3C3C)
  local greyR, greyG, greyB = Hex(0x858585)
  local blueR, blueG, blueB = Hex(0x3794FF)
  local noteR, noteG, noteB = Hex(0xDCDCAA)
  local redR, redG, redB = Hex(0xE51400)

  local outer = Round(hub, "BACKGROUND", ringR, ringG, ringB, 1, ring)
  outer:SetPoint("CENTER", hub, "CENTER", 0, 0)

  local inner = Round(hub, "BORDER", paneR, paneG, paneB, 1, ring - 2)
  inner:SetPoint("CENTER", hub, "CENTER", 0, 0)

  local function Spot(size, r, g, b, a)
    local spot = hub:CreateTexture(nil, "ARTWORK")

    spot:SetTexture(r, g, b, 1)
    spot:SetWidth(size)
    spot:SetHeight(size)
    spot:SetAlpha(a)

    return spot
  end

  local function Put(spot, x, y)
    spot:ClearAllPoints()
    spot:SetPoint("CENTER", hub, "CENTER", x, y)
  end

  local fieldW = paneW - 2
  local fieldH = paneH - PANE_TAB - PANE_STATUS - 2
  local grid = {}

  for y = GRID_STEP / 2, fieldH - 1, GRID_STEP do
    for x = GRID_STEP / 2, fieldW - 1, GRID_STEP do
      grid[#grid + 1] = { x = x, y = y, ox = 0, oy = 0, g = 0, spot = Spot(2, 1, 1, 1, DOT_BASE) }
    end
  end

  local function Seat(dot)
    dot.spot:ClearAllPoints()
    dot.spot:SetPoint("CENTER", pane, "TOPLEFT", 1 + dot.x + dot.ox, -(PANE_TAB + 1 + dot.y + dot.oy))
  end

  for _, dot in ipairs(grid) do
    Seat(dot)
  end

  local function Turn(texture, bearing, scale)
    local a = rad(bearing)
    local c, n = cos(a) * scale, sin(a) * scale

    texture:SetTexCoord(0.5 - 0.5 * c - 0.5 * n, 0.5 + 0.5 * n - 0.5 * c, 0.5 - 0.5 * c + 0.5 * n, 0.5 + 0.5 * n + 0.5 * c, 0.5 + 0.5 * c - 0.5 * n, 0.5 - 0.5 * n - 0.5 * c, 0.5 + 0.5 * c + 0.5 * n, 0.5 - 0.5 * n + 0.5 * c)
  end

  local function Stroke(length, thick, r, g, b, a)
    local texture = hub:CreateTexture(nil, "ARTWORK")

    texture:SetTexture(LINE_TEXTURE)
    texture:SetVertexColor(r, g, b, a or 1)
    texture:SetWidth(length)
    texture:SetHeight(length)

    return { texture = texture, scale = length / (LINE_TEXELS * thick) }
  end

  local function Lay(stroke, bearing, distance, phi)
    local x, y = Polar(bearing, distance)

    stroke.texture:ClearAllPoints()
    stroke.texture:SetPoint("CENTER", hub, "CENTER", x, y)
    Turn(stroke.texture, phi, stroke.scale)
  end

  local sweep = hub:CreateTexture(nil, "ARTWORK")
  local sweepSide = (ring - 2) * 64 / SWEEP_REACH

  sweep:SetTexture(SWEEP_TEXTURE)
  sweep:SetVertexColor(accentR, accentG, accentB, 0.08)
  sweep:SetWidth(sweepSide)
  sweep:SetHeight(sweepSide)
  sweep:SetPoint("CENTER", hub, "CENTER", 0, 0)

  local ticks = {}

  for k = 0, 23 do
    local major = k % 6 == 0

    ticks[k] = { angle = k * 15, length = major and 10 or 4, stroke = Stroke(major and 10 or 4, major and 2 or 1.5, greyR, greyG, greyB, 1) }
  end

  local dashes = {}

  for i = 0, floor((radius - 6) / 7) do
    dashes[i] = { at = 2 + i * 7, stroke = Stroke(4, 1.5, greyR, greyG, greyB, 1) }
  end

  local arcDots = {}

  for i = 1, 40 do
    arcDots[i] = Stroke(3.5, 1.5, blueR, blueG, blueB, 1)
  end

  local trail = {}

  for i = 1, 12 do
    trail[i] = Stroke(9, 2, blueR, blueG, blueB, 1)
  end

  local wave = {}

  for i = 1, 16 do
    wave[i] = Spot(2, blueR, blueG, blueB, 0)
  end

  local pastille = Round(hub, "OVERLAY", redR, redG, redB, 1, 8)

  local rose = {}

  for i, name in ipairs({ "N", "E", "S", "W" }) do
    local north = i == 1
    local letter = Mono(over, north and 11 or 10, north and accentR or greyR, north and accentG or greyG, north and accentB or greyB)

    letter:SetText(name)
    rose[i] = { angle = (i - 1) * 90, text = letter }
  end

  local note = Mono(over, 10, noteR, noteG, noteB)
  local flag = Mono(over, 9, greyR, greyG, greyB)

  flag:SetText(L.ARROW_STYLES_BREAKPOINT or "")

  c.center(hub, floor(90 * CENTER_GROW * ring / PANE_RING), floor(82 * CENTER_GROW * ring / PANE_RING), function(tile)
    tile:SetPoint("CENTER", hub, "CENTER", 0, 0)
  end)

  local distance = Text(over, 11, nil, textR, textG, textB)
  distance:SetPoint("TOP", hub, "CENTER", 0, -ring * 0.2)
  distance:SetText(string.format(L.ROUTE_ARROW_DISTANCE, DEMO_YARDS))

  local legend = Text(pane, 11, nil, mutedR, mutedG, mutedB)
  legend:SetPoint("TOP", hub, "BOTTOM", 0, -PANE_BELOW)

  legend:SetHeight(14)

  local caret = Flat(pane, "OVERLAY", textR, textG, textB, 1)
  caret:SetWidth(1)
  caret:SetHeight(12)
  caret:SetPoint("LEFT", legend, "RIGHT", 1, 0)

  local function Say(label)
    legend:SetText(label)
    legend:SetWidth(legend:GetStringWidth())
  end

  local status = Flat(pane, "ARTWORK", accentR, accentG, accentB, 1)
  status:SetHeight(PANE_STATUS)
  status:SetPoint("BOTTOMLEFT", pane, "BOTTOMLEFT", 1, 1)
  status:SetPoint("BOTTOMRIGHT", pane, "BOTTOMRIGHT", -1, 1)

  local activity = Round(pane, "OVERLAY", 1, 1, 1, 1, 6)
  activity:SetPoint("LEFT", status, "LEFT", 8, 0)

  local readout = Mono(pane, 12, 1, 1, 1)
  readout:SetPoint("LEFT", activity, "RIGHT", 6, 0)
  readout:SetJustifyH("LEFT")

  local clock, typing, fade, sampleAt = 0, 0, 1, 0
  local shown, glyphs, typed = nil, {}, 0
  local history, sweepLast, waveAt, readLast = nil, nil, nil, nil
  local settled, lastX, lastY = true, nil, nil

  c.legend = function(id)
    if id == shown then
      return
    end

    shown = id

    local label = ""

    for _, entry in ipairs(c.entries) do
      if entry.id == id then
        label = L[entry.skin.labelKey] or ""
      end
    end

    glyphs = {}

    for glyph in string.gmatch(label, GLYPH) do
      glyphs[#glyphs + 1] = glyph
    end

    typed, typing, fade = 0, 0, 0
    Say("")

    for key, tile in pairs(c.centers) do
      tile:SetAlpha(key == id and 0 or 1)
    end
  end

  local function Cursor()
    if not MouseIsOver(pane) then
      return nil
    end

    local mx, my = GetCursorPosition()
    local scale = pane:GetEffectiveScale()
    local left, top = pane:GetLeft(), pane:GetTop()

    if not left or not top then
      return nil
    end

    return mx / scale - left - 1, top - my / scale - PANE_TAB - 1
  end

  local function Gravity(dt)
    local mx, my = Cursor()

    if mx and (my < 0 or my > fieldH) then
      mx, my = nil, nil
    end

    if mx ~= lastX or my ~= lastY then
      settled = false
      lastX, lastY = mx, my
    end

    if settled then
      return
    end

    local k = 1 - math.exp(-dt * GRAVITY_SMOOTH)
    local moving = false

    for _, dot in ipairs(grid) do
      local tx, ty, tf = 0, 0, 0

      if mx then
        local vx, vy = mx - dot.x, my - dot.y
        local d = math.sqrt(vx * vx + vy * vy)

        if d < GRAVITY_R then
          tf = (1 - d / GRAVITY_R) ^ 2

          if d > 0 then
            local pull = min(GRAVITY_A * tf, 0.5 * d)

            tx, ty = vx / d * pull, vy / d * pull
          end
        end
      end

      local ox, oy, g = dot.ox + (tx - dot.ox) * k, dot.oy + (ty - dot.oy) * k, dot.g + (tf - dot.g) * k

      if math.abs(tx - ox) < 0.005 then ox = tx else moving = true end
      if math.abs(ty - oy) < 0.005 then oy = ty else moving = true end
      if math.abs(tf - g) < 0.0005 then g = tf else moving = true end

      if ox ~= dot.ox or oy ~= dot.oy then
        dot.ox, dot.oy = ox, oy
        Seat(dot)
      end

      if g ~= dot.g then
        dot.g = g
        dot.spot:SetAlpha(DOT_BASE + DOT_GAIN * g)
      end
    end

    settled = not moving
  end

  function c.step(dt)
    clock = clock + dt

    local heading = Wrap(-deg(GetPlayerFacing and GetPlayerFacing() or 0))
    local aim = Wrap(deg(RT.RouteArrowPreviewAngle() or 0))
    local off = aim > 180 and aim - 360 or aim
    local delta = floor(math.abs(off) + 0.5)

    if not history then
      history = {}

      for i = 1, 12 do
        history[i] = heading
      end
    end

    if clock >= sampleAt then
      sampleAt = clock + 0.2
      table.remove(history, 1)
      history[12] = heading
    end

    for _, tick in pairs(ticks) do
      local a = tick.angle - heading

      Lay(tick.stroke, a, radius - tick.length / 2, a - 90)
    end

    for _, item in ipairs(rose) do
      local x, y = Polar(item.angle - heading, radius - 16)

      item.text:ClearAllPoints()
      item.text:SetPoint("CENTER", hub, "CENTER", x, y)
    end

    for _, dash in pairs(dashes) do
      Lay(dash.stroke, aim, dash.at, aim - 90)
    end

    local ox, oy = Polar(aim, radius)
    local beat = 0.5 - 0.5 * math.cos(clock * 2 * math.pi / PULSE_SECONDS)

    Put(pastille, ox, oy)
    pastille:SetWidth(8 * (1 + 0.3 * beat))
    pastille:SetHeight(8 * (1 + 0.3 * beat))
    pastille:SetAlpha(1 - 0.3 * beat)

    local arcCount = min(#arcDots, floor(math.abs(off) / deg(4 / 56)))

    for i, piece in ipairs(arcDots) do
      if i <= arcCount then
        local a = off * (i - 0.5) / arcCount

        Lay(piece, a, 56, a)
        piece.texture:Show()
      else
        piece.texture:Hide()
      end
    end

    if delta > 0 then
      note:SetText("Δ " .. delta .. "°")
      note:ClearAllPoints()
      note:SetPoint("CENTER", hub, "CENTER", Polar(off / 2, 63))
    else
      note:SetText("")
    end

    local anchor, fx, fy = "CENTER", ox, oy
    local gap = math.sin(rad(aim))

    if gap > 0.2 then
      anchor, fx, fy = "RIGHT", ox - 8, oy + 9
    elseif gap < -0.2 then
      anchor, fx, fy = "LEFT", ox + 8, oy + 9
    else
      fy = oy + (math.cos(rad(aim)) > 0 and -12 or 12)
    end

    flag:ClearAllPoints()
    flag:SetPoint(anchor, hub, "CENTER", fx, fy)

    for i, piece in ipairs(trail) do
      local a = Wrap(history[i] - heading)

      Lay(piece, a, radius - 7.5, a - 90)
      piece.texture:SetAlpha(0.06 + 0.64 * (i - 1) / 11)
    end

    local front = Wrap(clock * 360 / SWEEP_SECONDS)

    Turn(sweep, front, 1)

    if sweepLast then
      local passed, gap = Wrap(front - sweepLast), Wrap(aim - sweepLast)

      if gap > 0 and gap <= passed then
        waveAt = clock
      end
    end

    sweepLast = front

    local grow = waveAt and (clock - waveAt) / WAVE_SECONDS

    if grow and grow < 1 then
      for i, spot in ipairs(wave) do
        local x, y = Polar((i - 1) * 22.5, 4 + 36 * grow)

        Put(spot, ox + x, oy + y)
        spot:SetAlpha(0.9 * (1 - grow))
      end
    elseif waveAt then
      waveAt = nil

      for _, spot in ipairs(wave) do
        spot:SetAlpha(0)
      end
    end

    local reading = floor(heading + 0.5) * 1000 + delta

    if reading ~= readLast then
      readLast = reading
      readout:SetText(string.format("%s %d° · Δ %d° · %s", L.ARROW_STYLES_FACING or "", floor(heading + 0.5), delta, string.format(L.ROUTE_ARROW_DISTANCE, DEMO_YARDS)))
    end

    activity:SetAlpha(0.25 + 0.75 * (0.5 + 0.5 * math.cos(clock * 2 * math.pi)))

    if fade < 1 then
      fade = min(1, fade + dt / FADE_SECONDS)

      local tile = c.centers[shown]

      if tile then
        tile:SetAlpha(fade)
      end
    end

    if typed < #glyphs then
      typing = typing + dt

      local before = typed

      while typed < #glyphs and typing >= TYPE_SECONDS do
        typed = typed + 1
        typing = typing - TYPE_SECONDS
      end

      if typed ~= before then
        Say(table.concat(glyphs, "", 1, typed))
      end
    end

    if clock % 1 < 0.5 then
      caret:Show()
    else
      caret:Hide()
    end

    Gravity(dt)
  end

  c.update()

  return root, paneParent and pane or nil
end

local LAVA = {
  basin = 240, gap = 12, row = 34, slab = 210, centre = 128, reach = 102, bins = 60, step = 6,
  speed = 40, fade = 0.4, thick = 3.5, core = 1.6, embers = 10, span = 1.3,
  flow = 11, wave = 36,
}

local function MagmatharLayout(width)
  local basin = min(LAVA.basin, floor(width * 0.5))
  local rows = Core.arrowSkinCount()
  local height = max(basin + 10, rows * LAVA.row + 8)

  return basin, width - basin - LAVA.gap, height
end

local function OpenCracks()
  local packed, unpackNumbers = RT.Cracks, EbonAPI.Lib.unpackNumbers
  local nodesX, nodesY = unpackNumbers(packed.nodesX), unpackNumbers(packed.nodesY)
  local from, to, sizes = unpackNumbers(packed.from), unpackNumbers(packed.to), unpackNumbers(packed.sizes)
  local xs, ys = unpackNumbers(packed.x), unpackNumbers(packed.y)
  local nodes, edges, at = {}, {}, 0

  for i = 1, #nodesX do
    nodes[2 * i - 1], nodes[2 * i] = nodesX[i], nodesY[i]
  end

  for i = 1, #from do
    local points = {}

    for k = 1, sizes[i] do
      points[2 * k - 1], points[2 * k] = xs[at + k], ys[at + k]
    end

    edges[i] = { from[i], to[i], points }
    at = at + sizes[i]
  end

  RT.Cracks = nil

  return nodes, edges
end

local function LavaGraph()
  if LAVA.graph then
    return LAVA.graph
  end

  local nodes, edges = OpenCracks()
  local count = #nodes / 2
  local adj, span = {}, {}

  for i = 1, count do
    adj[i] = {}
  end

  for i, edge in ipairs(edges) do
    local pts, length = edge[3], 0

    for k = 3, #pts, 2 do
      length = length + math.sqrt((pts[k] - pts[k - 2]) ^ 2 + (pts[k + 1] - pts[k - 1]) ^ 2)
    end

    span[i] = length
    adj[edge[1]][#adj[edge[1]] + 1] = { edge[2], i }
    adj[edge[2]][#adj[edge[2]] + 1] = { edge[1], i }
  end

  LAVA.graph = { nodes = nodes, edges = edges, count = count, adj = adj, span = span, routes = {} }

  return LAVA.graph
end

local function LavaNear(graph, x, y, dist)
  local best, bestD = nil, math.huge
  local nodes = graph.nodes

  for i = 1, graph.count do
    if not dist or dist[i] < math.huge then
      local d = (nodes[2 * i - 1] - x) ^ 2 + (nodes[2 * i] - y) ^ 2

      if d < bestD then
        best, bestD = i, d
      end
    end
  end

  return best
end

local function LavaRoute(bin)
  local graph = LavaGraph()
  local cached = graph.routes[bin]

  if cached then
    return cached
  end

  local nodes, edges, adj, span, count = graph.nodes, graph.edges, graph.adj, graph.span, graph.count
  local mid = LAVA.centre
  local a = rad(bin * LAVA.step)
  local gx, gy = mid + LAVA.reach * cos(a), mid + LAVA.reach * sin(a)
  local from = LavaNear(graph, mid, mid)
  local dist, prev, done = {}, {}, {}

  for i = 1, count do
    dist[i] = math.huge
  end

  dist[from] = 0

  while true do
    local u, bestD = nil, math.huge

    for i = 1, count do
      if not done[i] and dist[i] < bestD then
        u, bestD = i, dist[i]
      end
    end

    if not u then
      break
    end

    done[u] = true

    for _, link in ipairs(adj[u]) do
      local nd = bestD + span[link[2]]

      if nd < dist[link[1]] then
        dist[link[1]] = nd
        prev[link[1]] = { u, link[2] }
      end
    end
  end

  local xs, ys = { mid, nodes[2 * from - 1] }, { mid, nodes[2 * from] }
  local goal = LavaNear(graph, gx, gy, dist)
  local legs = {}
  local at = goal

  while at and at ~= from do
    local step = prev[at]
    local pts = edges[step[2]][3]
    local leg = {}

    if edges[step[2]][1] == step[1] then
      for k = 3, #pts, 2 do
        leg[#leg + 1] = pts[k]
        leg[#leg + 1] = pts[k + 1]
      end
    else
      for k = #pts - 3, 1, -2 do
        leg[#leg + 1] = pts[k]
        leg[#leg + 1] = pts[k + 1]
      end
    end

    legs[#legs + 1] = leg
    at = step[1]
  end

  for i = #legs, 1, -1 do
    for k = 1, #legs[i], 2 do
      xs[#xs + 1] = legs[i][k]
      ys[#ys + 1] = legs[i][k + 1]
    end
  end

  graph.routes[bin] = { xs, ys }

  return graph.routes[bin]
end

local function MagmatharHeight(width)
  return (select(-1, MagmatharLayout(width)))
end

local function MagmatharListHeight()
  return Core.arrowSkinCount() * LAVA.row + 8
end

local function MagmatharPaneHeight(width)
  return min(LAVA.basin, width)
end

local function BuildMagmathar(parent, width, paneParent, paneWidth)
  local basin, paneW, height = MagmatharLayout(width)

  if paneParent then
    basin, paneW, height = MagmatharPaneHeight(paneWidth), width, MagmatharListHeight()
  end

  local root = Frame(parent, width, height)
  local c = Controller(root)

  local bowl = Frame(paneParent or root, basin, basin)

  if paneParent then
    bowl:SetPoint("TOPLEFT", paneParent, "TOPLEFT", 0, 0)
  else
    bowl:SetPoint("LEFT", root, "LEFT", 0, 0)
  end

  local side = min(LAVA.slab, basin - 30)
  local unit = side / LAVA.slab
  local gs = side / (2 * LAVA.centre)
  local mid = LAVA.centre
  local body = { Hex(0xE4561C) }
  local hot = { Hex(0xFFC24A) }

  local slab = bowl:CreateTexture(nil, "BACKGROUND")
  slab:SetTexture(MEDIA .. "Dalle")
  slab:SetWidth(side)
  slab:SetHeight(side)
  slab:SetPoint("CENTER", bowl, "CENTER", 0, 0)
  slab:SetTexCoord(0, 1, 0, 1)

  local field = Frame(bowl, side, side)
  field:SetPoint("CENTER", bowl, "CENTER", 0, 0)

  local function Spot(texture, x, y)
    texture:ClearAllPoints()
    texture:SetPoint("CENTER", field, "CENTER", (x - mid) * gs, -(y - mid) * gs)
  end

  local function Turn(texture, bearing, scale)
    local a = rad(bearing)
    local cs, sn = cos(a) * scale, sin(a) * scale

    texture:SetTexCoord(0.5 - 0.5 * cs - 0.5 * sn, 0.5 + 0.5 * sn - 0.5 * cs, 0.5 - 0.5 * cs + 0.5 * sn, 0.5 + 0.5 * sn + 0.5 * cs, 0.5 + 0.5 * cs - 0.5 * sn, 0.5 - 0.5 * sn - 0.5 * cs, 0.5 + 0.5 * cs + 0.5 * sn, 0.5 - 0.5 * sn + 0.5 * cs)
  end

  local function Place(texture, x1, y1, x2, y2, thick)
    local dx, dy = x2 - x1, y1 - y2
    local length = math.sqrt(dx * dx + dy * dy)

    if length < 0.02 then
      texture:Hide()
      return
    end

    local reach = length * gs + thick * unit
    local q = reach * max(math.abs(dx), math.abs(dy)) / length

    texture:SetWidth(q)
    texture:SetHeight(q)
    Spot(texture, (x1 + x2) / 2, (y1 + y2) / 2)
    Turn(texture, -deg(math.atan2(dy, dx)), q / (32 * thick * unit))
    texture:Show()
  end

  local function Stroke(layer, k)
    local stroke = layer.strokes[k]

    if not stroke then
      stroke = { body = field:CreateTexture(nil, "BORDER"), core = field:CreateTexture(nil, "ARTWORK") }
      stroke.body:SetTexture(LINE_TEXTURE)
      stroke.core:SetTexture(LINE_TEXTURE)
      stroke.core:SetBlendMode("ADD")
      layer.strokes[k] = stroke
    end

    return stroke
  end

  local function NewLayer()
    return { strokes = {}, xs = {}, ys = {}, cum = {}, count = 0, shown = 0, alpha = 0, from = 0, since = -10, lit = false, dirty = false }
  end

  local layers = { NewLayer(), NewLayer() }
  local active, bin = 1, nil
  local clock, pulseAt, ready = 0, -10, false
  local goalAt, lastDist, goalX, goalY = -10, 0, mid, mid

  local function Load(layer, route)
    local xs, ys, cum = route[1], route[2], layer.cum

    for i = 1, #xs do
      layer.xs[i], layer.ys[i] = xs[i], ys[i]
      cum[i] = i == 1 and 0 or cum[i - 1] + math.sqrt((xs[i] - xs[i - 1]) ^ 2 + (ys[i] - ys[i - 1]) ^ 2)
    end

    layer.base = #xs
    layer.count = #xs + 1
    layer.dirty = true
  end

  local function Tail(layer, x, y)
    local n = layer.count

    layer.xs[n], layer.ys[n] = x, y
    layer.cum[n] = layer.cum[n - 1] + math.sqrt((x - layer.xs[n - 1]) ^ 2 + (y - layer.ys[n - 1]) ^ 2)
  end

  local function Lay(layer, from)
    local stop = layer.count - 1

    for k = from, stop do
      local stroke = Stroke(layer, k)
      local x2, y2 = layer.xs[k + 1], layer.ys[k + 1]

      Place(stroke.body, layer.xs[k], layer.ys[k], x2, y2, LAVA.thick)
      Place(stroke.core, layer.xs[k], layer.ys[k], x2, y2, LAVA.core)
    end

    for k = stop + 1, layer.shown do
      layer.strokes[k].body:Hide()
      layer.strokes[k].core:Hide()
    end

    layer.shown = stop
    layer.dirty = false
  end

  local function Alpha(layer)
    local k = max(0, min(1, (clock - layer.since - (layer.lit and LAVA.fade or 0)) / LAVA.fade))
    k = k * k * (3 - 2 * k)

    if layer.lit then
      return layer.from + (1 - layer.from) * k
    end

    return layer.from * (1 - k)
  end

  local function Switch(to, first)
    local old, new = layers[active], layers[3 - active]

    old.from, old.since, old.lit = Alpha(old), clock, false
    new.from, new.since, new.lit = Alpha(new), clock, true
    Load(new, LavaRoute(to))

    if first then
      new.from, new.since = 1, -10
    end

    active = 3 - active
    bin = to
  end

  local function Along(layer, d)
    local cum, last = layer.cum, layer.count

    for k = 2, last do
      if d <= cum[k] or k == last then
        local span = cum[k] - cum[k - 1]
        local keep = span > 0 and max(0, min(1, (d - cum[k - 1]) / span)) or 0

        return layer.xs[k - 1] + (layer.xs[k] - layer.xs[k - 1]) * keep, layer.ys[k - 1] + (layer.ys[k] - layer.ys[k - 1]) * keep
      end
    end

    return mid, mid
  end

  local gem = field:CreateTexture(nil, "OVERLAY")
  gem:SetTexture(MATTER .. "gemme.tga")

  local function Disc(hex, size)
    local r, g, b = Hex(hex)

    local disc = Round(field, "OVERLAY", r, g, b, 1, size * unit)

    disc:SetTexture(MEDIA .. "Disque")

    return disc
  end

  local dropRim = Disc(0xD8420F, 7)
  local dropCore = Disc(0xFFD27A, 3.6)

  local hub = { Disc(0x6B4A22, 19), Disc(0xE4561C, 16), Disc(0xFFC24A, 8) }

  for _, disc in ipairs(hub) do
    disc:SetPoint("CENTER", field, "CENTER", 0, 0)
  end

  local embers = {}

  for j = 1, LAVA.embers do
    embers[j] = Disc(0xFFA23A, 2.8)
  end

  local over = Frame(bowl, basin, basin)
  over:SetPoint("CENTER", bowl, "CENTER", 0, 0)

  local north = Text(over, 12, nil, Hex(0xD8A75A))
  north:SetText("N")

  function c.step(dt)
    clock = clock + dt

    local rel = deg(RT.RouteArrowPreviewAngle() or 0)
    local heading = deg(GetPlayerFacing and GetPlayerFacing() or 0)
    local phi = rel - 90
    local want = floor(phi / LAVA.step + 0.5) % LAVA.bins

    if want ~= bin then
      Switch(want, bin == nil)
    end

    local a = rad(phi)
    local gx, gy = mid + LAVA.reach * cos(a), mid + LAVA.reach * sin(a)
    local lay = layers[active]

    Tail(lay, gx, gy)

    if lay.dirty then
      Lay(lay, 1)
    elseif gx ~= goalX or gy ~= goalY then
      Lay(lay, lay.count - 1)
    end

    goalX, goalY = gx, gy

    local pulse = 1 + 0.35 * (1 - math.abs(2 * min(1, (clock - pulseAt) / 0.5) - 1))
    local beat = 0.7 + 0.2 * sin(clock * 2 * math.pi / 2.3)

    for _, layer in ipairs(layers) do
      layer.alpha = Alpha(layer)

      if layer.alpha > 0.002 then
        for k = 1, layer.shown do
          local stroke = layer.strokes[k]
          local wave = 0.5 + 0.5 * sin(2 * math.pi * (layer.cum[k] - clock * LAVA.flow) / LAVA.wave)

          stroke.body:SetVertexColor(min(1, body[1] * pulse), min(1, body[2] * pulse), min(1, body[3] * pulse), layer.alpha)
          stroke.core:SetVertexColor(hot[1], hot[2], hot[3], layer.alpha * beat * (0.35 + 0.65 * wave))
        end

        layer.hidden = false
      elseif not layer.hidden then
        for k = 1, layer.shown do
          layer.strokes[k].body:Hide()
          layer.strokes[k].core:Hide()
        end

        layer.hidden = true
        layer.dirty = true
      end
    end

    local total = lay.cum[lay.count]
    local travel = (LAVA.speed * clock) % total

    if travel < lastDist then
      goalAt = clock
    end

    lastDist = travel

    local dx, dy = Along(lay, travel)

    Spot(dropRim, dx, dy)
    Spot(dropCore, dx, dy)
    Spot(gem, gx, gy)

    local k = (clock - goalAt) / 0.5
    local size = 14 * unit

    if k < 1 then
      size = size * (k < 0.4 and 1 + 0.7 * k / 0.4 or 1.7 - 0.7 * (k - 0.4) / 0.6)
    end

    gem:SetWidth(size)
    gem:SetHeight(size)

    local count = math.abs(((rel + 540) % 360) - 180) < 10 and LAVA.embers or 6

    for j = 1, LAVA.embers do
      local ember = embers[j]

      if j > count then
        ember:SetAlpha(0)
      else
        local p = (clock / LAVA.span + j / count) % 1
        local tau = p * LAVA.span
        local ox, oy = Along(lay, ((j * 0.618) % 1) * total)
        local drift = ((j * 7) % 5 - 2) * 0.8

        Spot(ember, ox + drift * tau, oy - 12 * tau + 14 * tau * tau)
        ember:SetAlpha(1 - p)
      end
    end

    local reachN = side / 2 - 11
    local ang = rad(heading)
    local sx, sy = sin(ang), cos(ang)

    north:ClearAllPoints()
    north:SetPoint("CENTER", over, "CENTER", sx * reachN, sy * reachN)
  end

  c.center(bowl, floor(78 * CENTER_GROW + 0.5), floor(75 * CENTER_GROW + 0.5), function(tile)
    tile:SetPoint("CENTER", bowl, "CENTER", 0, 0)
  end)

  local panel = Frame(root, paneW, height)
  panel:SetPoint("RIGHT", root, "RIGHT", 0, 0)

  local back = panel:CreateTexture(nil, "BACKGROUND")
  back:SetTexture(MATTER .. "panneau.blp")
  back:SetAllPoints(panel)

  panel:SetBackdrop({ edgeFile = MATTER .. "bronze-fin.tga", edgeSize = 16 })

  local inset = floor((height - Core.arrowSkinCount() * LAVA.row) / 2)

  for n = 1, Core.arrowSkinCount() do
    local entry, skin = Entries(panel, paneW - 8, LAVA.row, n, c)

    entry:SetPoint("TOPLEFT", panel, "TOPLEFT", 4, -(inset + (n - 1) * LAVA.row))

    local hover = entry:CreateTexture(nil, "BACKGROUND")
    hover:SetTexture(MATTER .. "survol-ligne.tga")
    hover:SetAllPoints(entry)
    hover:Hide()

    local picked = entry:CreateTexture(nil, "BORDER")
    picked:SetTexture(MATTER .. "selection-v2.tga")
    picked:SetAllPoints(entry)
    picked:Hide()

    local rule = entry:CreateTexture(nil, "ARTWORK")
    rule:SetTexture(MATTER .. "separateur-filet.tga")
    rule:SetHeight(2)
    rule:SetPoint("BOTTOMLEFT", entry, "BOTTOMLEFT", 0, 0)
    rule:SetPoint("BOTTOMRIGHT", entry, "BOTTOMRIGHT", 0, 0)

    local mini = Mini(c, entry, skin, 32, 32)
    mini:SetPoint("LEFT", entry, "LEFT", 6, 0)

    local label = Text(entry, 12, skin.labelKey, Hex(0xE6DDD0))
    label:SetPoint("LEFT", entry, "LEFT", 44, 0)
    label:SetPoint("RIGHT", entry, "RIGHT", -4, 0)
    label:SetJustifyH("LEFT")

    entry.paint = function(selected, hovered)
      if ready then
        if hovered and not entry.hot then
          pulseAt = clock
        end
      end

      entry.hot, entry.lit = hovered, selected

      if selected then
        picked:Show()
        label:SetTextColor(Hex(0xF1D9A8))
      else
        picked:Hide()
        label:SetTextColor(Hex(0xE6DDD0))
      end

      if hovered and not selected then
        hover:Show()
      else
        hover:Hide()
      end
    end
  end

  c.update()
  ready = true

  return root, paneParent and bowl or nil
end

local function Mode()
  local name = EbonAPI.Skins and EbonAPI.Skins.active and EbonAPI.Skins.active()

  if name == "Azeroth" then
    return BuildAzeroth, AzerothHeight
  elseif name == "Magmathar" then
    return BuildMagmathar, MagmatharHeight, MagmatharListHeight, MagmatharPaneHeight
  end

  return BuildVSCode, VSCodeHeight, VSCodeListHeight, VSCodePaneHeight
end

local roots = setmetatable({}, {__mode = "k"})
local following = false

local function Follow()
  if following then
    return
  end

  local Windows = EbonAPI.Windows

  if not Windows or not Windows.onSkin then
    return
  end

  following = true

  Windows.onSkin(function()
    local live = false

    for root in pairs(roots) do
      if root.IsVisible and root:IsVisible() then
        live = true
      else
        roots[root] = nil
      end
    end

    if live and EbonAPI.Window and EbonAPI.Window.refresh then
      EbonAPI.Window.refresh()
    end
  end)
end

function RT.BuildArrowStyles(parent, width)
  local build = Mode()
  local root = build(parent, width)

  if root then
    roots[root] = true
    Follow()
  end

  return root
end

function RT.ArrowStylesHeight(width)
  local _, height = Mode()

  return height(width)
end

function RT.ArrowStylesSplit()
  return (select(3, Mode())) ~= nil
end

function RT.ArrowStylesListHeight(width)
  local _, height, listHeight = Mode()

  return (listHeight or height)(width)
end

function RT.ArrowStylesPreviewHeight(width)
  local _, _, _, paneHeight = Mode()

  return paneHeight and paneHeight(width) or 0
end

function RT.BuildArrowStylesPanes(listParent, listWidth, previewParent, previewWidth)
  local build, _, _, paneHeight = Mode()
  local list, preview

  if paneHeight then
    list, preview = build(listParent, listWidth, previewParent, previewWidth)
  else
    list = build(listParent, listWidth)
  end

  if list then
    roots[list] = true
    Follow()
  end

  return list, preview
end
