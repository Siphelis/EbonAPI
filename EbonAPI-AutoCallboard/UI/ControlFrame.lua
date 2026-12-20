local Skin = AutoCallboardSkin
local L = AutoCallboardLocale
local RT = AutoCallboardRuntime
local Core = AutoCallboardCore

local Bricks = EbonAPI.Bricks
local Lib = EbonAPI.Lib
local Palette = EbonAPI.Palette
local Lines = EbonAPI.Kit.lines

local state = RT.state
local Log = RT.Log

local MEDIA = "Interface\\AddOns\\EbonAPI-AutoCallboard\\Media\\"
local ICONS = {
  builds = "Spell_Holy_AuraOfLight", callboard = "INV_Scroll_04", eternals = "INV_Elemental_Eternal_Life",
  settings = "INV_Misc_Gear_01", instance = "Achievement_Dungeon_UtgardeKeep", zone = "INV_Misc_Map_01",
  routes = "INV_Misc_Map02", portals = "Spell_Shadow_SummonFelGuard",
}
local AIM_QUEST, AIM_PORTAL = "Achievement_Quests_Completed_04", "Spell_Shadow_SummonFelGuard"
local TRAVEL_MARK = "|TInterface\\Icons\\INV_Misc_Rune_01:13:13:0:0:64:64:5:59:5:59|t "
local UPDATE_ICON = "Interface\\Icons\\INV_Scroll_05"
local MENU_ARROW = "Interface\\Buttons\\Arrow-Down-Up"
local WIDTH, SMALL, STEP, BIG, FREE = 349, 22, 25, 40, 4
local TOP_H, FULL_H, LINE_Y, ROW_Y, STATUS_Y, LINK_Y = 40, 69, 44, 48, 22, 2
local AIM, TRAVEL_W, TRAVEL_TEXT = 20, 127, 91
local GLYPH, ARROW, GAP, ROOM, MEASURE_GAP, MEASURE_Y, LINK_H = 18, 11, 8, 6, 10, 39, 18
local SPEED_INTERVAL, FPS_INTERVAL, FPS_GATE, RUN_SPEED = 0.2, 0.5, 0.4, 7
local PREVIEW_ALPHA, PREVIEW_FILL, PREVIEW_MAX, DROP_GUARD = 0.35, 0.77, 1.4, 0.3
local BAND_H, BAND_GAP, BAND_X, BAND_ICON = 26, 2, 7, 18

local controlFrame, live, preview, band, minimapButton
local arrowTarget, arrowTitle, arrowYards, travelLabel
local speedShown, fpsShown, fpsDue
local Paint

local function Bar()
  local entry = RT.EnsureCharacterState()

  if not entry.mainBar then
    entry.mainBar = Core.copyToolbar()
  end

  return entry.mainBar
end

local function Shown(key)
  if key == "arrow" then
    return state.questArrow and true or false
  elseif key == "travel" then
    return state.travelEnabled and true or false
  end

  return not Bar().hidden[key]
end

local function Pinned(key)
  if (key ~= "start" and not ICONS[key]) or not Shown(key) then
    return false
  end

  local count = Shown("start") and 1 or 0

  for _, other in ipairs(Bar().order) do
    if Shown(other) then
      count = count + 1
    end
  end

  return count == 1
end

local function SetShown(key, shown)
  if key == "arrow" then
    RT.SetField("questArrow", shown)
  elseif key == "travel" then
    RT.SetTravelEnabled(shown)
  else
    Bar().hidden[key] = (not shown) or nil
    RT.TouchState()
    RT.LayoutPanel()
  end
end

local function SpeedOn()
  return EbonAPI.Parameters.statusShown("showSpeed")
end

local function FpsOn()
  return EbonAPI.Parameters.statusShown("showFps")
end

local function OnOff(on)
  if on then
    return L.PANEL_ON, "success"
  end

  return L.PANEL_OFF, "muted"
end

local function SourceText()
  local id = RT.GetActiveSelectionId()
  local entry = id and Core.findSelection(RT.GetAccountProfile(), id)

  if entry then
    return string.format(L.PANEL_SOURCE_COLLECTION, entry.name), L.PANEL_SOURCE_COLLECTION_BODY
  elseif state.autoCurrentZoneQuest then
    local zone = RT.GetZoneTargetName()

    return zone and string.format(L.PANEL_SOURCE_ZONE, zone) or L.AUTO_CURRENT_ZONE_LABEL, L.PANEL_SOURCE_ZONE_BODY
  elseif state.autoCurrentInstanceQuest then
    return L.AUTO_CURRENT_INSTANCE_LABEL, L.PANEL_SOURCE_INSTANCE_BODY
  end

  return L.PANEL_SOURCE_CHECKS, L.PANEL_SOURCE_CHECKS_BODY
end

local function StatusText()
  local problem = RT.GetBoardProblem()

  if problem then
    return L[problem], "muted"
  elseif not RT.IsBoardEnabled() then
    return L.STATUS_BOARD_DISABLED, "muted"
  elseif not RT.IsStarted() then
    return string.format(L.PANEL_STATUS_STOPPED, RT.CountDesiredQuests()), "muted"
  end

  local summary = RT.GetBoardSummary()

  if summary then
    return string.format(L.PANEL_STATUS_RUNNING, summary.accepted, summary.claimable), "text"
  end

  return string.format(L.PANEL_STATUS_WAITING, RT.CountDesiredQuests()), "text"
end

local function BoardLine()
  local summary = RT.GetBoardSummary()
  local wanted = RT.CountDesiredQuests()

  if summary then
    return string.format(L.PANEL_CALLBOARD_STATE, wanted, summary.accepted, summary.claimable)
  end

  return string.format(L.PANEL_WANTED, wanted)
end

local LIVE = {
  start = function()
    if RT.IsStarted() then
      return L.BUTTON_STOP, L.PANEL_STARTED, "success", L.PANEL_START_BODY_ON, L.PANEL_HINT_STOP
    end

    return L.BUTTON_START, L.PANEL_STOPPED, "muted", L.PANEL_START_BODY_OFF, L.PANEL_HINT_START
  end,
  source = function()
    local text, body = SourceText()

    return L.PANEL_SOURCE_TITLE, text, "heading", body, L.PANEL_HINT_CHOOSE
  end,
  builds = function()
    local active = EbonAPI.State.activeBuild()

    return L.BUTTON_BUILDS, active and string.format(L.BUILDS_BUTTON_ACTIVE, RT.BuildLabel(active)), "success",
      L.BUILDS_BUTTON_TOOLTIP, L.PANEL_HINT_BUILDS
  end,
  callboard = function()
    return L.PANEL_CALLBOARD_TITLE, BoardLine(), "text", L.PANEL_CALLBOARD_BODY, L.PANEL_HINT_TOGGLE
  end,
  eternals = function()
    local text, color = OnOff(RT.IsEternalsEnabled())

    return L.UI_ETERNALS, text, color, L.PANEL_ETERNALS_BODY, L.PANEL_HINT_SETTINGS
  end,
  settings = function()
    return L.UI_SETTINGS, string.format(L.PANEL_VERSION, RT.GetAddonVersion()), "muted", L.PANEL_SETTINGS_BODY,
      L.PANEL_HINT_SETTINGS
  end,
  instance = function()
    local text, color = OnOff(state.autoCurrentInstanceQuest)

    return L.AUTO_CURRENT_INSTANCE_LABEL, text, color, L.PANEL_SOURCE_INSTANCE_BODY, L.PANEL_HINT_SWITCH
  end,
  zone = function()
    local text, color = OnOff(state.autoCurrentZoneQuest)

    return L.AUTO_CURRENT_ZONE_LABEL, text, color, L.PANEL_ZONE_BODY, L.PANEL_HINT_SWITCH
  end,
  routes = function()
    local route = RT.GetActiveRoute()

    if route then
      return L.BUTTON_ROUTES, string.format(L.PANEL_ROUTE_ACTIVE, route.name), "success", L.PANEL_ROUTES_BODY,
        L.PANEL_HINT_TOGGLE
    end

    return L.BUTTON_ROUTES, L.PANEL_NO_ROUTE, "muted", L.PANEL_ROUTES_BODY, L.PANEL_HINT_TOGGLE
  end,
  portals = function()
    return L.PORTAL_COUNT_TIP_TITLE, RT.PortalCountLine(), "text", L.PANEL_PORTALS_BODY, L.PANEL_HINT_TELEPORT
  end,
  arrow = function()
    if state.portalFollow then
      return L.PANEL_AIM_PORTALS, L.PANEL_AIM_STATE, "success", L.PANEL_AIM_PORTALS_BODY, L.PANEL_HINT_AIM_QUESTS
    end

    return L.PANEL_AIM_QUESTS, L.PANEL_AIM_STATE, "success", L.PANEL_AIM_QUESTS_BODY, L.PANEL_HINT_AIM_PORTALS
  end,
  travel = function()
    local title, body = L.TRAVEL_BUTTON_LABEL, L.TRAVEL_BUTTON_TOOLTIP

    if state.portalFollow then
      title, body = L.PANEL_TRAVEL_PORTAL, L.PANEL_TRAVEL_PORTAL_BODY
    end

    if travelLabel then
      return title, travelLabel, "heading", body, L.PANEL_HINT_TRAVEL
    end

    return title, L.PANEL_NO_DESTINATION, "muted", body
  end,
}

local NAMES = {
  start = "BUTTON_START", builds = "BUTTON_BUILDS", callboard = "PANEL_CALLBOARD_TITLE", eternals = "UI_ETERNALS",
  settings = "UI_SETTINGS", instance = "AUTO_CURRENT_INSTANCE_LABEL", zone = "AUTO_CURRENT_ZONE_LABEL",
  routes = "BUTTON_ROUTES", portals = "PORTAL_COUNT_TIP_TITLE", arrow = "PANEL_BAR_ARROW", travel = "PANEL_TRAVEL",
}

local function BarInfo(key)
  if key == "source" then
    return L.PANEL_SOURCE_TITLE, L.PANEL_BAR_ALWAYS, "heading", L.PANEL_BAR_SOURCE_BODY
  elseif key == "measures" then
    return L.PANEL_BAR_STATUS_TITLE, L.PANEL_BAR_STATUS_STATE, "muted", L.PANEL_BAR_STATUS_BODY
  end

  local shown = Shown(key)
  local hint, color = shown and L.PANEL_HINT_HIDE or L.PANEL_BAR_SHOW, "muted"

  if Pinned(key) then
    hint, color = L.PANEL_BAR_LAST, "caution"
  elseif ICONS[key] then
    hint = hint .. L.PANEL_BAR_DRAG
  end

  return L[NAMES[key]], shown and L.PANEL_BAR_SHOWN or L.PANEL_BAR_HIDDEN, shown and "success" or "muted",
    L["PANEL_BAR_BODY_" .. string.upper(key)], hint, color
end

local function TipInfo(self)
  local P, key = self.acbPanel, self.acbKey

  if P.live then
    return LIVE[key]()
  end

  return BarInfo(key)
end

local BAR_TIP = {
  key = function(self)
    local title, line, lineColor, body, hint, hintColor = TipInfo(self)

    return tostring(title) .. "\n" .. tostring(line) .. "\n" .. tostring(lineColor) .. "\n" .. tostring(body)
      .. "\n" .. tostring(hint) .. "\n" .. tostring(hintColor)
  end,
  fill = function(self, tooltip)
    local title, line, lineColor, body, hint, hintColor = TipInfo(self)

    Bricks.tipText(tooltip, title)

    local lines = Lines(tooltip)

    if line then
      lines:Add(line, lineColor)
    end

    lines:Add(body, "text", true)

    if hint then
      lines:Add(hint, hintColor or "muted", true)
    end
  end,
}

local moving

local function StartMoving()
  if IsShiftKeyDown() and not InCombatLockdown() and not RT.IsInterfaceLocked() then
    moving = true
    controlFrame:StartMoving()
  end
end

local function StopMoving()
  if not moving then
    return
  end

  moving = nil

  local stop = controlFrame:GetScript("OnDragStop")

  if stop then
    stop(controlFrame)
  end
end

local ACTIONS = {
  start = function()
    if RT.IsStarted() then
      RT.Stop()
    else
      RT.Start()
    end
  end,
  builds = function() RT.ToggleBuildsWindow() end,
  callboard = function() RT.ToggleBoardWindow() end,
  eternals = function() RT.ShowSettings("general") end,
  settings = function() RT.ShowSettings() end,
  instance = function() RT.ToggleInstanceMode() end,
  zone = function() RT.ToggleZoneMode() end,
  routes = function() RT.ToggleRouteWindow() end,
  portals = function() RT.TravelToNearestPortal("portals") end,
  arrow = function() RT.SetField("portalFollow", not state.portalFollow) end,
  travel = function() RT.TravelToSuggestion("button") end,
}

local function MenuItems()
  local active = RT.GetActiveSelectionId()
  local items = {
    { title = true, text = L.PANEL_SOURCE_TITLE },
    { text = L.AUTO_CURRENT_ZONE_LABEL, checked = state.autoCurrentZoneQuest, onClick = RT.ToggleZoneMode },
    { text = "    " .. L.PANEL_MENU_ABANDON, checked = state.zoneAbandon, disabled = not state.autoCurrentZoneQuest,
      onClick = function() RT.SetField("zoneAbandon", not state.zoneAbandon) end },
    { text = L.AUTO_CURRENT_INSTANCE_LABEL, checked = state.autoCurrentInstanceQuest, onClick = RT.ToggleInstanceMode },
    { separator = true },
    { title = true, text = L.PANEL_MENU_COLLECTION },
    { text = L.PANEL_MENU_NONE, checked = active == nil, onClick = function() RT.RequestLoadCollection(nil) end },
  }

  for _, entry in ipairs(RT.GetAccountProfile().savedSelections or {}) do
    local id = entry.id

    items[#items + 1] = { text = entry.name, checked = id == active, disabled = RT.IsSelectionDifficultyLocked(entry),
      onClick = function() RT.RequestLoadCollection(id) end }
  end

  return items
end

local function Act(self)
  local P, key = self.acbPanel, self.acbKey

  if P.live and key == "source" then
    RT.api:OpenMenu(MenuItems(), self)
    return
  elseif P.live then
    ACTIONS[key]()
  elseif key == "source" or key == "measures" or (P.droppedAt and GetTime() - P.droppedAt < DROP_GUARD) then
    return
  elseif not Pinned(key) then
    SetShown(key, not Shown(key))
  end

  if self:IsMouseOver() then
    EbonAPI.Tip.refresh(self)
  end
end

local function Hover(P, element, key)
  element.acbPanel, element.acbKey = P, key
  EbonAPI.Tip.bind(element, BAR_TIP)

  if P.live then
    element:RegisterForDrag("LeftButton")
    element:SetScript("OnDragStart", StartMoving)
    element:SetScript("OnDragStop", StopMoving)
  end

  return element
end

local function Icon(P, key, size, spec)
  spec.size, spec.onClick = size, Act

  return Hover(P, RT.api:Create("icon", P.parent, spec), key)
end

local function Cover(P, key)
  local button = CreateFrame("Button", nil, P.parent)

  button:SetScript("OnClick", Act)

  return Hover(P, button, key)
end

local function Place(region, shown, x, y)
  region:ClearAllPoints()

  if shown then
    region:SetPoint("TOPLEFT", region:GetParent(), "TOPLEFT", x, -y)
    region:Show()
  else
    region:Hide()
  end
end

local function Grey(region, hidden)
  region:SetAlpha(hidden and PREVIEW_ALPHA or 1)

  if region.icon then
    region.icon:SetDesaturated(hidden and true or false)
  end
end

local function Fit(fontString, text, room)
  fontString:SetText((Skin.FitText(fontString, text, math.max(0, room))))
end

local function PaintSource(P)
  local text = SourceText()

  P.sourceShown = text
  Fit(P.link.text, text, P.linkRoom)
  P.link:SetWidth(P.link.text:GetStringWidth() + 4 + ARROW)
end

local function PaintStatus(P)
  local text, color = StatusText()

  P.statusShown = text
  Palette.paint(P.status, "SetTextColor", color)
  Fit(P.status, text, P.statusRoom)
end

local function PaintStart(P)
  P.start:kitRefresh()

  if P.live then
    P.start:SetDisabledState(not RT.IsStarted() and not RT.IsBoardAvailable())
  end
end

local function PaintDestination(P)
  if not P.dest:IsShown() then
    return
  end

  if not arrowTitle then
    P.destKey = nil
    P.distance:SetText("")
    Palette.paint(P.dest, "SetTextColor", "muted")
    Fit(P.dest, state.portalFollow and L.PANEL_NO_PORTAL or L.PANEL_NO_CONTRACT, P.destRoom)
    return
  end

  P.distance:SetText(arrowYards and string.format(L.ROUTE_ARROW_DISTANCE, arrowYards) or "")

  if P.destKey ~= arrowTitle then
    P.destKey = arrowTitle
    Palette.paint(P.dest, "SetTextColor", "text")
    Fit(P.dest, arrowTitle, P.destRoom - P.distanceRoom)
  end
end

local function PaintTravel(P)
  if not P.travel:IsShown() then
    return
  end

  P.travel:kitRefresh()

  if P.live then
    P.travel:SetDisabledState(not travelLabel)
  end
end

local function SpeedPercent()
  return math.floor(GetUnitSpeed("player") / RUN_SPEED * 100 + 0.5)
end

local function Framerate()
  return math.floor(GetFramerate() + 0.5)
end

local function PaintMeasures(P)
  P.speed:SetText(string.format(L.SPEED_VALUE, SpeedPercent()))
  P.fps:SetText(string.format(L.FPS_VALUE, Framerate()))
end

local function PaintPreview(P)
  PaintMeasures(P)
  Grey(P.speed, not SpeedOn())
  Grey(P.fps, not FpsOn())
  Grey(P.start, not Shown("start"))
  Grey(P.aim, not Shown("arrow"))
  Grey(P.dest, not Shown("arrow"))
  Grey(P.distance, not Shown("arrow"))
  Grey(P.travel, not Shown("travel"))

  for key, icon in pairs(P.icons) do
    Grey(icon, not Shown(key) or P.dragging == key)
  end
end

Paint = function(P)
  PaintStart(P)
  PaintSource(P)
  PaintStatus(P)

  for _, icon in pairs(P.icons) do
    icon:kitRefresh()
  end

  P.aim:kitRefresh()
  P.destKey = nil
  PaintDestination(P)
  PaintTravel(P)

  if not P.live then
    PaintPreview(P)
  end
end

local function PlaceMeasures(P, width)
  local speedOn = not P.live or SpeedOn()
  local fpsOn = not P.live or FpsOn()
  local right = width

  P.speed:ClearAllPoints()
  P.fps:ClearAllPoints()
  Lib.setShown(P.speed, speedOn)
  Lib.setShown(P.fps, fpsOn)

  if speedOn then
    P.speed:SetPoint("BOTTOMRIGHT", P.parent, "TOPLEFT", right, -MEASURE_Y)
    right = right - Skin.TextWidth(P.speed, string.format(L.SPEED_VALUE, 888)) - MEASURE_GAP
  end

  if fpsOn then
    P.fps:SetPoint("BOTTOMRIGHT", P.parent, "TOPLEFT", right, -MEASURE_Y)
    right = right - Skin.TextWidth(P.fps, string.format(L.FPS_VALUE, 888)) - MEASURE_GAP
  end

  if P.measures then
    P.measures:ClearAllPoints()
    P.measures:SetPoint("TOPLEFT", P.parent, "TOPLEFT", right + MEASURE_GAP, 15 - MEASURE_Y)
    P.measures:SetPoint("BOTTOMRIGHT", P.parent, "TOPLEFT", width, -MEASURE_Y - 2)
  end

  return right
end

local function Layout(P)
  local list = P.list

  for index = #list, 1, -1 do
    list[index] = nil
  end

  for _, key in ipairs(Bar().order) do
    if not P.live or Shown(key) then
      list[#list + 1] = key
    end
  end

  local count = #list
  local width = WIDTH + math.max(0, count - FREE) * STEP
  local start = not P.live or Shown("start")
  local arrow = not P.live or Shown("arrow")
  local travel = not P.live or Shown("travel")
  local x = start and BIG + GAP or 0
  local first = width - count * STEP + STEP - SMALL

  Place(P.start, start, 0, 0)

  for _, icon in pairs(P.icons) do
    icon:Hide()
  end

  for index, key in ipairs(list) do
    Place(P.icons[key], true, first + (index - 1) * STEP, 0)
  end

  P.width, P.first = width, first
  P.linkRoom = (count > 0 and first or width) - x - ROOM - ARROW - 4
  Place(P.link, true, x, LINK_Y)
  P.statusRoom = PlaceMeasures(P, width) - x
  Place(P.status, true, x, STATUS_Y)

  local lower = arrow or travel

  P.line:ClearAllPoints()
  P.line:SetPoint("TOPLEFT", P.parent, "TOPLEFT", 0, -LINE_Y)
  P.line:SetWidth(width)
  Lib.setShown(P.line, lower)
  Place(P.aim, arrow, 0, ROW_Y)
  Lib.setShown(P.dest, arrow)
  Lib.setShown(P.distance, arrow)
  P.destRoom = (travel and width - TRAVEL_W - ROOM or width) - AIM - ROOM
  P.distanceRoom = Skin.TextWidth(P.distance, string.format(L.ROUTE_ARROW_DISTANCE, 8888)) + ROOM
  Place(P.travel, travel, width - TRAVEL_W, ROW_Y)
  P.height = lower and FULL_H or TOP_H

  if not P.live then
    P.parent:SetWidth(width)
    P.parent:SetHeight(P.height)
  end

  Paint(P)
end

local function NewPanel(parent, isLive)
  local P = { live = isLive, parent = parent, icons = {}, list = {} }

  P.start = Icon(P, "start", BIG, {
    icon = function() return MEDIA .. (RT.IsStarted() and "Stop" or "Play") end,
    checked = isLive and function() return RT.IsStarted() end or nil,
    disabled = isLive and function() return not RT.IsStarted() and not RT.IsBoardAvailable() end or nil,
  })
  P.start.icon:ClearAllPoints()
  P.start.icon:SetPoint("CENTER", P.start, "CENTER", 0, 0)
  P.start.icon:SetWidth(GLYPH)
  P.start.icon:SetHeight(GLYPH)
  P.start.icon:SetTexCoord(0, 1, 0, 1)
  Palette.paint(P.start.icon, "SetVertexColor", "heading")

  P.link = Cover(P, "source")
  P.link:SetHeight(LINK_H)
  P.link.text = Bricks.text(P.link, "normal", "heading")
  P.link.text:SetPoint("LEFT", P.link, "LEFT", 0, 0)
  P.link.arrow = P.link:CreateTexture(nil, "ARTWORK")
  P.link.arrow:SetTexture(MENU_ARROW)
  P.link.arrow:SetWidth(ARROW)
  P.link.arrow:SetHeight(ARROW)
  P.link.arrow:SetPoint("LEFT", P.link.text, "RIGHT", 4, -1)

  if isLive then
    P.link:HookScript("OnEnter", function(self) Palette.paint(self.text, "SetTextColor", "text") end)
    P.link:HookScript("OnLeave", function(self) Palette.paint(self.text, "SetTextColor", "heading") end)
  end

  P.status = Bricks.text(parent, "small", "text")
  P.status:SetJustifyH("LEFT")
  P.speed = Bricks.text(parent, "small", "muted")
  P.speed:SetJustifyH("RIGHT")
  P.fps = Bricks.text(parent, "small", "muted")
  P.fps:SetJustifyH("RIGHT")

  if not isLive then
    P.measures = Cover(P, "measures")
  end

  for key, texture in pairs(ICONS) do
    local spec = { icon = texture }

    if key == "portals" then
      spec.count = function() return RT.PortalCount() end
    elseif isLive and key == "instance" then
      spec.checked = function() return state.autoCurrentInstanceQuest end
    elseif isLive and key == "zone" then
      spec.checked = function() return state.autoCurrentZoneQuest end
    end

    P.icons[key] = Icon(P, key, SMALL, spec)
  end

  P.line = parent:CreateTexture(nil, "ARTWORK")
  P.line:SetTexture(Bricks.media("solid"))
  P.line:SetHeight(1)
  Palette.paint(P.line, "SetVertexColor", "borderDim")

  P.aim = Icon(P, "arrow", AIM, {
    icon = function() return state.portalFollow and AIM_PORTAL or AIM_QUEST end,
  })
  P.dest = Bricks.text(parent, "normal", "text")
  P.dest:SetJustifyH("LEFT")
  P.dest:SetPoint("LEFT", P.aim, "RIGHT", ROOM, 0)
  P.distance = Bricks.text(parent, "normal", "heading")
  P.distance:SetPoint("LEFT", P.dest, "RIGHT", ROOM, 0)

  if not isLive then
    local cover = Cover(P, "arrow")

    cover:SetPoint("TOPLEFT", P.dest, "TOPLEFT", 0, 2)
    cover:SetPoint("BOTTOMRIGHT", P.distance, "BOTTOMRIGHT", 0, -2)
  end

  P.travel = Hover(P, RT.api:Create("button", parent, {
    width = TRAVEL_W,
    text = function(self) return TRAVEL_MARK .. Skin.FitText(self.label, travelLabel or L.PANEL_TRAVEL, TRAVEL_TEXT) end,
    disabled = isLive and function() return not travelLabel end or nil,
    onClick = Act,
  }), "travel")

  return P
end

local function Slot(P)
  local inner = P.parent
  local x = GetCursorPosition() / inner:GetEffectiveScale() - (inner:GetLeft() or 0) - P.first

  return math.max(0, math.min(#Bar().order, math.floor((x + STEP / 2) / STEP))), x
end

local function Moves(P, slot)
  return slot ~= P.fromSlot and slot ~= P.fromSlot + 1
end

local function Dragging()
  local P = preview
  local slot, x = Slot(P)

  P.ghost:ClearAllPoints()
  P.ghost:SetPoint("TOPLEFT", P.parent, "TOPLEFT",
    P.first + math.max(-SMALL / 2, math.min(x - SMALL / 2, #Bar().order * STEP - SMALL / 2)), 3)

  if Moves(P, slot) then
    P.bar:ClearAllPoints()
    P.bar:SetPoint("TOPLEFT", P.parent, "TOPLEFT", P.first + slot * STEP - 3, 3)
    P.bar:Show()
  else
    P.bar:Hide()
  end
end

local function BeginDrag(self)
  local P, key = self.acbPanel, self.acbKey

  for index, known in ipairs(Bar().order) do
    if known == key then
      P.fromSlot = index - 1
    end
  end

  Bricks.hideTip()
  P.dragging = key
  P.ghost:kitRefresh()
  P.ghost:Show()
  Grey(self, true)
  P.holder:SetScript("OnUpdate", Dragging)
  Dragging()
end

local function EndDrag(self)
  local P, key = self.acbPanel, self.acbKey

  if P.dragging ~= key then
    return
  end

  local slot = Slot(P)
  local order = Bar().order
  local from = P.fromSlot

  P.dragging = nil
  P.droppedAt = GetTime()
  P.ghost:Hide()
  P.bar:Hide()
  P.holder:SetScript("OnUpdate", nil)

  if Moves(P, slot) then
    table.remove(order, from + 1)
    table.insert(order, slot > from and slot or slot + 1, key)
    RT.TouchState()
    RT.LayoutPanel()
  else
    Paint(P)
  end
end

local function PreviewScale(width)
  local pad = Bricks.value("kit.padding") + 5
  local whole = WIDTH + (#Core.TOOLBAR_ICONS - FREE) * STEP + 2 * pad

  return math.min(PREVIEW_MAX, width * PREVIEW_FILL / whole), pad
end

local function CreatePreview()
  local holder = CreateFrame("Frame")
  local box = CreateFrame("Frame", nil, holder)
  local inner = CreateFrame("Frame", nil, box)

  Bricks.frame(box, "large", "bg", "border")
  preview = NewPanel(inner, false)
  preview.holder, preview.box, preview.inner = holder, box, inner

  for key in pairs(ICONS) do
    local icon = preview.icons[key]

    icon:RegisterForDrag("LeftButton")
    icon:SetScript("OnDragStart", BeginDrag)
    icon:SetScript("OnDragStop", EndDrag)
  end

  preview.ghost = RT.api:Create("icon", inner, {
    size = SMALL,
    icon = function() return ICONS[preview.dragging] or ICONS.builds end,
  })
  preview.ghost:EnableMouse(false)
  preview.ghost:SetCheckedState(true)
  preview.ghost:SetFrameLevel(inner:GetFrameLevel() + 20)
  preview.ghost:Hide()
  preview.bar = inner:CreateTexture(nil, "OVERLAY")
  preview.bar:SetTexture(Bricks.media("solid"))
  preview.bar:SetWidth(2)
  preview.bar:SetHeight(SMALL + 6)
  Palette.paint(preview.bar, "SetVertexColor", "heading")
  preview.bar:Hide()
  holder:SetScript("OnShow", function() RT.LayoutPanel() end)
end

local function LayoutPreview()
  local P = preview
  local scale, pad = PreviewScale(P.room)

  Layout(P)
  P.inner:ClearAllPoints()
  P.inner:SetPoint("TOPLEFT", P.box, "TOPLEFT", pad, -pad)
  P.box:SetWidth(P.width + 2 * pad)
  P.box:SetHeight(P.height + 2 * pad)
  P.box:SetScale(scale)
  P.box:ClearAllPoints()
  P.box:SetPoint("CENTER", P.holder, "CENTER", Bricks.value("page.gutter") / 2 / scale, 0)
end

function RT.BuildBarPreview(_, width)
  if not preview then
    CreatePreview()
  end

  preview.room = width

  return preview.holder
end

function RT.BarPreviewHeight(width)
  local scale, pad = PreviewScale(width)

  return (FULL_H + 2 * pad) * scale
end

local function RefreshFps()
  local fps = live.fps

  if not FpsOn() or not fps:IsVisible() then
    fpsDue = nil
    return
  end

  local now = GetTime()

  if fpsDue and now < fpsDue then
    return
  end

  fpsDue = now + FPS_GATE

  local value = Framerate()

  if value ~= fpsShown then
    fpsShown = value
    fps:SetText(string.format(L.FPS_VALUE, value))
  end
end

local function RefreshSpeedDisplay()
  RefreshFps()

  if not SpeedOn() or not live.speed:IsVisible() then
    return
  end

  local percent = SpeedPercent()

  if percent ~= speedShown then
    speedShown = percent
    live.speed:SetText(string.format(L.SPEED_VALUE, percent))
  end
end

local function SyncStatusTask()
  local interval = controlFrame:IsVisible() and (SpeedOn() and SPEED_INTERVAL or (FpsOn() and FPS_INTERVAL))

  if interval then
    RT.api:Tick("speed", interval, RefreshSpeedDisplay)
  else
    RT.api:Untick("speed")
  end
end

local function PlaceBand()
  local bottom = controlFrame:GetBottom()

  band:ClearAllPoints()

  if bottom and bottom < BAND_H + 2 * BAND_GAP then
    band:SetPoint("BOTTOMLEFT", controlFrame, "TOPLEFT", BAND_X, BAND_GAP)
  else
    band:SetPoint("TOPLEFT", controlFrame, "BOTTOMLEFT", BAND_X, -BAND_GAP)
  end
end

local function AvailableUpdate()
  local latest, own = RT.GetAvailableUpdate()

  if latest and latest ~= state.updateHidden then
    return latest, tostring(own)
  end
end

local BAND_TIP = {
  key = function()
    local latest, own = AvailableUpdate()

    if not latest then
      return nil
    end

    return latest .. "\n" .. own .. (RT.LinkTip() and "" or "\n+")
  end,
  fill = function(_, tooltip)
    local latest, own = AvailableUpdate()

    if not latest then
      return false
    end

    Bricks.tipText(tooltip, L.UPDATE_BUTTON)

    local lines = Lines(tooltip)

    lines:Add(string.format(L.PANEL_VERSION, latest), "caution")
    lines:Add(string.format(L.UPDATE_VERSIONS, latest, own), "text", true)
    lines:Add(L.PANEL_HINT_UPDATE, "muted")

    if not RT.LinkTip() then
      lines:Add(RT.api:Link(), "muted", true)
    end
  end,
}

local CLOSE_TIP = {
  key = function() return "close" end,
  fill = function(_, tooltip)
    Bricks.tipText(tooltip, L.PANEL_HIDE_UPDATE)

    local lines = Lines(tooltip)

    lines:Add(L.PANEL_HIDE_UPDATE_STATE, "muted")
    lines:Add(L.PANEL_HIDE_UPDATE_BODY, "text", true)
    lines:Add(L.PANEL_HINT_HIDE, "muted")
  end,
}

local function CreateBand()
  band = CreateFrame("Frame", nil, controlFrame)
  band:SetHeight(BAND_H)
  Bricks.frame(band, "small", Bricks.value("kit.icon.color"), Bricks.value("kit.icon.checked"))

  local open = CreateFrame("Button", nil, band)

  open:SetPoint("TOPLEFT", band, "TOPLEFT", 0, 0)
  open:SetPoint("BOTTOMLEFT", band, "BOTTOMLEFT", 0, 0)
  open:SetScript("OnClick", function() RT.OpenUpdatePage() end)
  open:SetScript("OnEnter", function(self)
    Palette.paint(band.title, "SetTextColor", "text")
  end)
  open:SetScript("OnLeave", function()
    Palette.paint(band.title, "SetTextColor", "heading")
  end)
  EbonAPI.Tip.bind(open, BAND_TIP)
  band.open = open

  local icon = open:CreateTexture(nil, "ARTWORK")

  icon:SetTexture(UPDATE_ICON)
  icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  icon:SetWidth(BAND_ICON)
  icon:SetHeight(BAND_ICON)
  icon:SetPoint("LEFT", band, "LEFT", BAND_X, 0)
  band.title = Bricks.text(open, "normal", "heading")
  band.title:SetPoint("LEFT", icon, "RIGHT", ROOM, 0)
  band.own = Bricks.text(open, "small", "muted")
  band.own:SetPoint("LEFT", band.title, "RIGHT", ROOM, 0)

  local close = Bricks.create("close", band)

  close:SetWidth(Bricks.value("header.close.width"))
  close:SetHeight(math.min(Bricks.value("header.close.size"), BAND_H - 2))
  close:SetLabel(Bricks.value("header.close.glyph"))
  close:SetPoint("RIGHT", band, "RIGHT", -3, 0)
  close.onClick = function()
    state.updateHidden = AvailableUpdate()
    RT.TouchState()
    Bricks.hideTip()
    RT.RefreshUpdateNotice()
  end
  EbonAPI.Tip.bind(close, CLOSE_TIP)
  band.close = close
end

function RT.RefreshUpdateNotice()
  local latest, own = AvailableUpdate()

  if not controlFrame then
    return
  elseif not latest then
    if band then
      band:Hide()
    end

    return
  end

  if not band then
    CreateBand()
  end

  band.title:SetText(string.format(L.PANEL_UPDATE_TITLE, Palette.code("text") .. latest .. "|r"))
  band.own:SetText(string.format(L.PANEL_UPDATE_OWN, own))

  local text = BAND_X + BAND_ICON + ROOM + band.title:GetStringWidth() + ROOM + band.own:GetStringWidth() + GAP

  band.open:SetWidth(text)
  band:SetWidth(text + band.close:GetWidth() + 3)
  PlaceBand()
  band:Show()
end

function RT.SyncOverlayFrameLevels()
  local referenceFrame = RT.GetBoardWindow()
  local referenceLevel = referenceFrame and referenceFrame:GetFrameLevel() or 20

  if referenceLevel == RT.lastOverlayReferenceLevel or not controlFrame then
    return
  end

  RT.lastOverlayReferenceLevel = referenceLevel
  controlFrame:SetFrameStrata("HIGH")
  controlFrame:SetFrameLevel(referenceLevel + 20)
end

function RT.SetButtonEnabled(target, enabled)
  if not target then
    return
  end

  enabled = enabled and true or false
  target:SetDisabledState(not enabled)

  if not (target.secure and InCombatLockdown()) then
    if enabled then
      target:Enable()
    else
      target:Disable()
    end
  end

  Skin.RefreshButtonIcon(target)
end

function RT.UpdateStartButtonState(target, canStart)
  if not target then
    return
  end

  local started = RT.IsStarted()

  Skin.SetButtonSelected(target, started)
  target:SetText(started and L.BUTTON_STOP or L.BUTTON_START)
  RT.SetButtonEnabled(target, started or canStart)
end

local function Visible(P)
  if not P then
    return false
  elseif P.live then
    return controlFrame:IsVisible()
  end

  return P.holder:IsVisible()
end

local function Each(fn)
  if Visible(live) then
    fn(live)
  end

  if Visible(preview) then
    fn(preview)
  end
end

local function RefreshStatus(P)
  PaintStart(P)

  if StatusText() ~= P.statusShown then
    PaintStatus(P)
  end

  if SourceText() ~= P.sourceShown then
    PaintSource(P)
  end
end

function RT.RefreshPanelStatus()
  Each(RefreshStatus)
end

function RT.UpdateStartButtons()
  RT.UpdateStartButtonState(RT.boardStartButton, RT.IsBoardAvailable())
  RT.RefreshPanelStatus()
end

function RT.RefreshPanel()
  Each(Paint)
end

local function RefreshPortals(P)
  P.icons.portals:kitRefresh()
end

function RT.RefreshPanelPortals()
  Each(RefreshPortals)
end

local function TargetTitle(target)
  if not target then
    return nil
  elseif target.source ~= "route" then
    return target.title
  end

  local text = target.action and Core.routeActionLine(target.action) or ""

  if text == "" and target.step then
    text = Core.routeStepLine(target.step)
  end

  return text ~= "" and text or nil
end

function RT.ShowArrowTarget(target, yards)
  if target == arrowTarget and yards == arrowYards then
    return
  end

  if target ~= arrowTarget then
    arrowTarget, arrowTitle = target, TargetTitle(target)
  end

  arrowYards = yards
  Each(PaintDestination)
end

function RT.ShowTravelTarget(label)
  if label ~= travelLabel then
    travelLabel = label
    Each(PaintTravel)
  end
end

local function Resize()
  Skin.SizeWindow(controlFrame, live.width, live.height)

  if band and band:IsShown() then
    PlaceBand()
  end
end

function RT.LayoutPanel()
  if not live then
    return
  end

  Layout(live)
  Resize()
  SyncStatusTask()
  speedShown, fpsShown, fpsDue = nil, nil, nil
  RefreshSpeedDisplay()

  if Visible(preview) then
    LayoutPreview()
  end
end

local function SavedPoint()
  local saved = state.button

  if type(saved) ~= "table" or not saved.point then
    return nil
  end

  return { saved.point, UIParent, saved.relativePoint or saved.point, saved.x or 0, saved.y or 0 }
end

function RT.CreatePanel()
  controlFrame = Skin.Window("AutoCallboardFrame", {
    header = false,
    padding = Bricks.value("kit.padding") + 5,
    noEsc = true,
    close = false,
    movable = true,
    point = SavedPoint(),
  })
  RT.DressBackdrop(controlFrame)
  RT.controlFrame = controlFrame
  live = NewPanel(controlFrame.content, true)
  controlFrame:HookScript("OnShow", function()
    RT.SyncOverlayFrameLevels()
    SyncStatusTask()
    RefreshSpeedDisplay()
  end)
  controlFrame:HookScript("OnHide", SyncStatusTask)
  controlFrame:HookScript("OnDragStop", function()
    if band and band:IsShown() then
      PlaceBand()
    end
  end)
  RT.SyncOverlayFrameLevels()
  RT.LayoutPanel()
  RT.RefreshUpdateNotice()
  controlFrame:Show()
  RT.api:On("READY", RT.LayoutPanel)
  Log("load", "panel created")
end

local function MinimapTip(lines)
  lines:Add(L.MINIMAP_TOOLTIP_RIGHT_CLICK, "text")
  lines:Add(L.MINIMAP_TOOLTIP_DRAG, "muted")
end

function RT.PositionMinimapButton()
  if minimapButton then
    minimapButton:Refresh()
  end
end

function RT.SetMinimapShown(shown)
  state.minimap.shown = shown and true or false
  RT.PositionMinimapButton()
  RT.RefreshOptions()
end

function RT.CreateMinimapButton()
  if minimapButton then
    RT.PositionMinimapButton()
    return
  end

  minimapButton = Skin.Named(RT.api:MinimapButton({
    text = function() return L.ADDON_NAME_TOOLTIP end,
    tip = MinimapTip,
    hidden = function() return not state.minimap.shown end,
    angle = state.minimap.angle,
    onClick = function(_, mouseButton)
      if mouseButton == "RightButton" then
        RT.ShowSettings()
      end
    end,
  }), "AutoCallboardMinimapButton")
end
