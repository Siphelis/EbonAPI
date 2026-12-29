EbonAPI = EbonAPI or {}
EbonAPI.PortalMap = {}

local PortalMap = EbonAPI.PortalMap
local Ebonhold, Portals = EbonAPI.Ebonhold, EbonAPI.Portals

local SIZE, DISC, HALO = 26, 22, 36
local LEVEL = 15
local ICON = [[Interface\Icons\Spell_Shadow_SummonFelGuard]]
local RING = [[Interface\AddOns\ProjectEbonhold\assets\class_ring]]
local TIP = "ProjectEbonholdPortalTooltip"
local NONE = {}

local shown, installed = false, false
local marks, marksOf, marksOn = NONE, nil, nil
local centers, badges, bound = {}, {}, {}
local chosen, halo, onPick, hintFor

local function filtered()
  local isShown = Ebonhold.ServiceFunction("MapFilters", "IsShown")

  return isShown ~= nil and not isShown("demonicPortals")
end

local function center(area)
  local at = centers[area]

  if not at then
    local spots = Ebonhold.Service("PortalData")[area].portals
    local north, west = 0, 0

    for i = 1, #spots do
      north, west = north + spots[i].x, west + spots[i].y
    end

    at = { x = north / #spots, y = west / #spots }
    centers[area] = at
  end

  return at
end

function PortalMap.Marks()
  local list = shown and not filtered() and Portals.Open() or NONE
  local area = GetCurrentMapAreaID()

  if marksOf == list and marksOn == area then return marks end

  marks, marksOf, marksOn = {}, list, area

  local file, continent, zones = GetMapInfo(), GetCurrentMapZone() == 0, {}

  for i = 1, #list do
    local portal = list[i]
    local mark = zones[portal.area]

    if mark then
      mark.count = mark.count + 1
    elseif continent or portal.area == area then
      local at = continent and center(portal.area) or portal
      local x, y = Ebonhold.MapPoint(file, at.x, at.y, portal.map)

      if x then
        mark = { x = x, y = y, count = 1 }
        marks[#marks + 1] = mark

        if continent then zones[portal.area] = mark end
      end
    end
  end

  return marks
end

local function newFrame(size)
  local frame = CreateFrame("Frame", nil, WorldMapButton)

  frame:SetSize(size, size)
  frame:SetFrameStrata("FULLSCREEN_DIALOG")

  return frame
end

local function newBadge()
  local badge = newFrame(SIZE)
  local icon = badge:CreateTexture(nil, "BORDER")
  local ring = badge:CreateTexture(nil, "ARTWORK")

  icon:SetSize(DISC, DISC)
  icon:SetPoint("CENTER")
  SetPortraitToTexture(icon, ICON)
  ring:SetAllPoints(badge)
  ring:SetTexture(RING)
  badge.count = badge:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
  badge.count:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 4, -3)

  return badge
end

local function newHalo()
  local frame = newFrame(HALO)
  local ring = frame:CreateTexture(nil, "ARTWORK")

  ring:SetAllPoints(frame)
  ring:SetTexture(RING .. "_blue")

  return frame
end

local function place(frame, x, y)
  local map = WorldMapDetailFrame

  frame:SetFrameLevel(map:GetFrameLevel() + LEVEL)
  frame:ClearAllPoints()
  frame:SetPoint("CENTER", map, "TOPLEFT", x * map:GetWidth(), -y * map:GetHeight())
  frame:Show()
end

local function draw()
  if not WorldMapDetailFrame:IsVisible() then return end

  local list = GetCurrentMapZone() == 0 and PortalMap.Marks() or NONE

  for i = 1, #list do
    local badge = badges[i] or newBadge()

    badges[i] = badge
    badge.count:SetText(list[i].count)
    place(badge, list[i].x, list[i].y)
  end

  for i = #list + 1, #badges do badges[i]:Hide() end

  local x, y

  if chosen and chosen.area == GetCurrentMapAreaID() and not filtered() then
    x, y = Ebonhold.MapPoint(GetMapInfo(), chosen.x, chosen.y, chosen.map)
  end

  if x then
    halo = halo or newHalo()
    place(halo, x, y)
  elseif halo then
    halo:Hide()
  end
end

local function install()
  if installed then return end

  installed = true

  local onChanged = Ebonhold.ServiceFunction("MapFilters", "OnChanged")

  if onChanged then onChanged(draw) end

  EbonAPI.Bus.onCore("WORLD_MAP_UPDATE", draw)
  WorldMapDetailFrame:HookScript("OnShow", draw)
end

function PortalMap.Show(on)
  shown = on
  Portals.Reveal(on)

  if on then install() end

  draw()
end

local function portalOf(pin)
  local area = Ebonhold.Service("PortalData")[GetCurrentMapAreaID()]

  if not area then return nil end

  local file, map = GetMapInfo(), WorldMapDetailFrame
  local _, _, _, left, top = pin:GetPoint(1)
  local x, y = left / map:GetWidth(), -top / map:GetHeight()
  local best, gap

  for i = 1, #area.portals do
    local spot = area.portals[i]
    local sx, sy = Ebonhold.MapPoint(file, spot.x, spot.y, area.map)
    local far = sx and (sx - x) ^ 2 + (sy - y) ^ 2

    if far and (not gap or far < gap) then best, gap = spot.id, far end
  end

  return Portals.Spot(best)
end

local function onClick(pin)
  local portal = portalOf(pin)

  if not portal then return end

  onPick(portal)
  _G[TIP]:Hide()
  pin:GetScript("OnEnter")(pin)
end

local function onTip(tip)
  local pin = tip:GetOwner()
  local portal = pin and portalOf(pin)

  if not portal then return end

  if not bound[pin] then
    bound[pin] = true
    pin:HookScript("OnClick", onClick)
  end

  local hint = hintFor(portal)

  if hint then
    tip:AddLine(hint, 1, 1, 1, true)
    tip:Show()
  end
end

function Ebonhold.SetPortalClick(fn, hint)
  local tip = Ebonhold.Frame(TIP)

  if not tip then return false end

  if not onPick then tip:HookScript("OnShow", onTip) end

  onPick, hintFor = fn, hint

  return true
end

function Ebonhold.MarkPortal(portal)
  chosen = portal

  if portal then install() end

  draw()
end
