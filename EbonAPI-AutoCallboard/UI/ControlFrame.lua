local Skin = AutoCallboardSkin
local L = AutoCallboardLocale
local RT = AutoCallboardRuntime
local Core = AutoCallboardCore

local BarButtons = EbonAPI.BarButtons
local Bricks = EbonAPI.Bricks
local EditMode = EbonAPI.EditMode
local Lib = EbonAPI.Lib
local MinimapButtons = EbonAPI.MinimapButtons
local Palette = EbonAPI.Palette
local Lines = EbonAPI.Kit.lines

local state = RT.state
local Log = RT.Log

local NAME = "EbonAPIAutoCallboard"
local SIGNS = EbonAPI.Bricks.media("signs")
local ICONS = {
  builds = "Spell_Holy_AuraOfLight", callboard = "INV_Scroll_04", eternals = "INV_Elemental_Eternal_Life",
  settings = "INV_Misc_Gear_01", instance = "Achievement_Dungeon_UtgardeKeep", zone = "INV_Misc_Map_01",
  routes = "INV_Misc_Map02", portals = "Spell_Shadow_SummonFelGuard",
}
local AIM_QUEST, AIM_PORTAL = "Achievement_Quests_Completed_04", "Spell_Shadow_SummonFelGuard"
local TRAVEL_ICON = "Interface\\Icons\\INV_Misc_Rune_01"
local TRAVEL_MARK = "|T" .. TRAVEL_ICON .. ":13:13:0:0:64:64:5:59:5:59|t "
local MENU_ARROW = "Interface\\Buttons\\Arrow-Down-Up"
local WIDTH, SMALL, STEP, BIG, FREE = 349, 22, 25, 40, 4
local TOP_H, FULL_H, LINE_Y, ROW_Y, STATUS_Y, LINK_Y = 40, 69, 44, 48, 22, 2
local AIM, TRAVEL_W, TRAVEL_TEXT = 20, 127, 91
local GLYPH, ARROW, GAP, ROOM, MEASURE_GAP, MEASURE_Y, LINK_H, SPACING = 18, 11, 8, 6, 10, 39, 18, 7
local SPEED_INTERVAL, FPS_INTERVAL, FPS_GATE, RUN_SPEED = 0.2, 0.5, 0.4, 7
local PREVIEW_ALPHA, PREVIEW_FILL, PREVIEW_MAX, DROP_GUARD = 0.35, 0.96, 1.4, 0.3

local lives, previews = {}, {}
local live, placed
local arrowTarget, arrowTitle, arrowYards, travelLabel
local speedShown, fpsShown, fpsDue

function RT.PanelMode()
  return state.compact.on and "compact" or "full"
end

local function Bar()
  local entry, mode = RT.EnsureCharacterState(), RT.PanelMode()
  local field = mode == "full" and "mainBar" or "compactBar"

  if not entry[field] then
    entry[field] = Core.copyBar(mode)
  end

  return entry[field]
end

local function Shown(key)
  if key == "arrow" then
    return state.questArrow and true or false
  elseif key == "travel" and not state.travelEnabled then
    return false
  end

  return not Bar().hidden[key]
end

local function Pinned(key)
  local known = Core.BARS[RT.PanelMode()].known

  if not known[key] or not Shown(key) then
    return false
  end

  for other in pairs(known) do
    if other ~= key and Shown(other) then
      return false
    end
  end

  return true
end

function RT.BarSummary()
  local shown, count, mode = 0, 0, RT.PanelMode()

  for key in pairs(Core.BARS[mode].known) do
    shown, count = shown + (Shown(key) and 1 or 0), count + 1
  end

  return string.format("%s · %d / %d", mode == "full" and L.PANEL_MODE_FULL or L.PANEL_MODE_COMPACT, shown, count)
end

local function SetShown(key, shown)
  local bar = Core.BARS[RT.PanelMode()]

  if key == "arrow" then
    RT.SetField("questArrow", shown)
    return
  elseif bar.known[key] then
    Bar().hidden[key] = (not shown) or nil
  end

  if key == "travel" and state.travelEnabled ~= shown and (shown or not bar.known.travel) then
    RT.SetTravelEnabled(shown)
    return
  end

  RT.TouchState()
  RT.LayoutPanel()
end

local function Guest()
  local guest = RT.GuestAim()

  return guest and guest.on and guest or nil
end

local function Ready(key)
  if key == "start" then
    return RT.IsStarted() or RT.IsBoardAvailable()
  elseif key == "travel" then
    return travelLabel ~= nil
  end

  return true
end

local function Lit(P, key)
  if not P.live then
    return false
  elseif key == "start" then
    return RT.IsStarted()
  elseif key == "instance" then
    return state.autoCurrentInstanceQuest
  elseif key == "zone" then
    return state.autoCurrentZoneQuest
  end

  return key == "portals" and P.compact and (Guest() ~= nil or state.portalFollow)
end

local function PanelIcon(key)
  if key == "start" then
    return SIGNS .. (RT.IsStarted() and "Stop" or "Play")
  elseif key == "travel" then
    return TRAVEL_ICON
  end

  return ICONS[key]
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
  local problem, refusal = RT.GetBoardProblem(), RT.GetDifficultyRefusal()

  if refusal then
    return refusal, "danger"
  elseif problem then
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
    local guest = RT.GuestAim()

    if guest and guest.on then
      return guest.title, L.PANEL_AIM_STATE, "success", guest.body, L.PANEL_HINT_AIM_QUESTS
    elseif state.portalFollow then
      return L.PANEL_AIM_PORTALS, L.PANEL_AIM_STATE, "success", L.PANEL_AIM_PORTALS_BODY,
        guest and guest.hint or L.PANEL_HINT_AIM_QUESTS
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

local COMPACT = {
  start = function()
    local status, color = StatusText()
    local body = Palette.code(color) .. status .. "|r"

    if state.autoCurrentZoneQuest and state.zoneAbandon then
      body = L.PANEL_MENU_ABANDON .. "\n" .. body
    end

    return L.PANEL_SOURCE_TITLE, SourceText(), "heading", body, RT.IsStarted() and L.PANEL_HINT_STOP or L.PANEL_HINT_START
  end,
  portals = function()
    local title, _, _, _, hint = LIVE.arrow()
    local body = L.PORTAL_COUNT_TIP_TITLE .. " · " .. RT.PortalCountLine()

    if not arrowTitle then
      return title, state.portalFollow and L.PANEL_NO_PORTAL or L.PANEL_NO_CONTRACT, "muted", body, hint
    end

    return title, arrowTitle .. (arrowYards and " · " .. string.format(L.ROUTE_ARROW_DISTANCE, arrowYards) or ""), "heading",
      body, hint
  end,
}

local function CompactInfo(key)
  local own = COMPACT[key]
  local title, line, color, body, hint = (own or LIVE[key])()

  return title, line, color, own and body, (hint and hint .. "\n" or "") .. L.PANEL_HINT_RIGHT
end

local NAMES = {
  start = "BUTTON_START", builds = "BUTTON_BUILDS", callboard = "PANEL_CALLBOARD_TITLE", eternals = "UI_ETERNALS",
  settings = "UI_SETTINGS", instance = "AUTO_CURRENT_INSTANCE_LABEL", zone = "AUTO_CURRENT_ZONE_LABEL",
  routes = "BUTTON_ROUTES", portals = "PORTAL_COUNT_TIP_TITLE", arrow = "PANEL_BAR_ARROW", travel = "PANEL_TRAVEL",
}

local function BarInfo(P, key)
  if key == "source" then
    return L.PANEL_SOURCE_TITLE, L.PANEL_BAR_ALWAYS, "heading", L.PANEL_BAR_SOURCE_BODY
  elseif key == "measures" then
    return L.PANEL_BAR_STATUS_TITLE, L.PANEL_BAR_STATUS_STATE, "muted", L.PANEL_BAR_STATUS_BODY
  end

  local shown = Shown(key)
  local hint, color = shown and L.PANEL_HINT_HIDE or L.PANEL_BAR_SHOW, "muted"

  if Pinned(key) then
    hint, color = L.PANEL_BAR_LAST, "caution"
  elseif P.icons[key] then
    hint = hint .. L.PANEL_BAR_DRAG
  end

  return L[NAMES[key]], shown and L.PANEL_BAR_SHOWN or L.PANEL_BAR_HIDDEN, shown and "success" or "muted",
    P.compact and key == "portals" and L.PANEL_BAR_BODY_FOLLOW or L["PANEL_BAR_BODY_" .. string.upper(key)], hint, color
end

local function TipInfo(self)
  local P, key = self.acbPanel, self.acbKey

  if not P.live then
    return BarInfo(P, key)
  elseif P.compact then
    return CompactInfo(key)
  end

  return LIVE[key]()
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

    if body then
      lines:Add(body, "text", true)
    end

    if hint then
      lines:Add(hint, hintColor or "muted", true)
    end
  end,
}

local moving

local function StartMoving()
  if IsShiftKeyDown() and not InCombatLockdown() and not RT.IsInterfaceLocked() then
    moving = live.frame
    moving:StartMoving()
  end
end

local function StopMoving()
  local frame = moving

  if not frame then
    return
  end

  moving = nil
  frame:StopMovingOrSizing()

  if frame.onMoved then
    frame:onMoved()
  else
    EditMode.Keep(NAME)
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
  portals = function() RT.TravelToPortal("portals") end,
  arrow = function()
    local guest, aimed, portals = RT.GuestAim(), Guest(), state.portalFollow

    if guest then
      guest.Follow(not aimed and portals)
    end

    RT.SetField("portalFollow", not aimed and (guest ~= nil or not portals))
  end,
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
    { text = L.PANEL_MENU_NONE, checked = active == nil, onClick = function() RT.LoadCollection(nil) end },
  }

  for _, entry in ipairs(RT.GetAccountProfile().savedSelections or {}) do
    local id = entry.id

    items[#items + 1] = { text = entry.name, checked = id == active,
      onClick = function() RT.LoadCollection(id) end }
  end

  return items
end

local function Act(self, mouse)
  local P, key = self.acbPanel, self.acbKey

  if P.live and (key == "source" or P.compact and mouse == "RightButton") then
    RT.api:OpenMenu(MenuItems(), self)
    return
  elseif P.live then
    if P.compact and key == "portals" then
      ACTIONS.arrow()
    elseif Ready(key) then
      ACTIONS[key]()
    end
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
    P.start:SetDisabledState(not Ready("start"))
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
    P.travel:SetDisabledState(not Ready("travel"))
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

local function Paint(P)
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

  if P.live then
    Skin.SizeWindow(P.frame, width, P.height)
  else
    P.parent:SetSize(width, P.height)
  end

  Paint(P)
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

local FULL = {
  Layout = Layout,
  Paint = Paint,
  Status = RefreshStatus,
  Destination = PaintDestination,
  Travel = PaintTravel,
  Portals = function(P) P.icons.portals:kitRefresh() end,
}

local function NewPanel(parent, isLive)
  local P = { draw = FULL, live = isLive, parent = parent, icons = {}, list = {}, size = SMALL, step = STEP }

  P.start = Icon(P, "start", BIG, {
    icon = function() return PanelIcon("start") end,
    checked = function() return Lit(P, "start") end,
    disabled = isLive and function() return not Ready("start") end or nil,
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
    P.icons[key] = Icon(P, key, SMALL, {
      icon = texture,
      checked = function() return Lit(P, key) end,
      count = key == "portals" and RT.PortalCount or nil,
    })
  end

  P.line = parent:CreateTexture(nil, "ARTWORK")
  P.line:SetTexture(Bricks.media("solid"))
  P.line:SetHeight(1)
  Palette.paint(P.line, "SetVertexColor", "borderDim")

  P.aim = Icon(P, "arrow", AIM, {
    icon = function()
      local guest = Guest()

      return guest and guest.icon or state.portalFollow and AIM_PORTAL or AIM_QUEST
    end,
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
    disabled = isLive and function() return not Ready("travel") end or nil,
    onClick = Act,
  }), "travel")

  return P
end

local function Slot(P)
  local inner = P.parent
  local x = GetCursorPosition() / inner:GetEffectiveScale() - (inner:GetLeft() or 0) - P.first

  return math.max(0, math.min(#Bar().order, math.floor((x + P.step / 2) / P.step))), x
end

local function Moves(P, slot)
  return slot ~= P.fromSlot and slot ~= P.fromSlot + 1
end

local function Dragging(holder)
  local P = holder.acbPanel
  local slot, x = Slot(P)
  local half = P.size / 2

  P.ghost:ClearAllPoints()
  P.ghost:SetPoint("TOPLEFT", P.parent, "TOPLEFT",
    P.first + math.max(-half, math.min(x - half, #Bar().order * P.step - half)), 3)

  if Moves(P, slot) then
    P.bar:ClearAllPoints()
    P.bar:SetPoint("TOPLEFT", P.parent, "TOPLEFT", P.first + slot * P.step - (P.step - P.size) / 2 - 1, 3)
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
  P.draw.Paint(P)
  P.frame:SetScript("OnUpdate", Dragging)
  Dragging(P.frame)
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
  P.frame:SetScript("OnUpdate", nil)

  if Moves(P, slot) then
    table.remove(order, from + 1)
    table.insert(order, slot > from and slot or slot + 1, key)
    RT.TouchState()
    RT.LayoutPanel()
  else
    P.draw.Paint(P)
  end
end

local function Draggable(icon)
  icon:RegisterForDrag("LeftButton")
  icon:SetScript("OnDragStart", BeginDrag)
  icon:SetScript("OnDragStop", EndDrag)
end

local function KeepLit(button)
  button:SetChecked(button.lit)
end

local function CompactButton(P, key)
  local button = P.icons[key]

  if button then
    return button
  end

  button = BarButtons.Create(NAME .. (P.live and "_" or "Preview_") .. key, P.parent)
  P.icons[key] = button

  if key == "start" then
    button.icon:SetTexture(Bricks.media("solid"))
    Palette.paint(button.icon, "SetVertexColor", "bg")
    button.glyph = button:CreateTexture(nil, "OVERLAY")
    button.glyph:SetSize(GLYPH, GLYPH)
    button.glyph:SetPoint("CENTER", button, "CENTER", 0, 0)
    Palette.paint(button.glyph, "SetVertexColor", "heading")
  else
    button.icon:SetTexture(Lib.icon(PanelIcon(key)))
  end

  button:SetScript("OnClick", Act)
  button:SetScript("PostClick", KeepLit)
  Hover(P, button, key)

  if P.live then
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  else
    Draggable(button)
  end

  return button
end

local function PaintButton(P, key)
  local button = P.icons[key]

  if not button then
    return
  end

  local face = button.glyph or button.icon

  if key == "start" then
    face:SetTexture(PanelIcon(key))
  elseif key == "portals" then
    local guest = Guest()

    face:SetTexture(Lib.icon(guest and guest.icon or PanelIcon(key)))
    button.count:SetText(guest and guest.count or RT.PortalCount() or "")
  end

  if P.live then
    face:SetAlpha(Ready(key) and 1 or PREVIEW_ALPHA)
  else
    Grey(button, not Shown(key) or P.dragging == key)
  end

  button.lit = Lit(P, key)
  KeepLit(button)
end

local function PaintCompact(P)
  for key in pairs(P.icons) do
    PaintButton(P, key)
  end
end

local function LayoutCompact(P)
  local look, list = state.compact, {}

  for _, button in pairs(P.icons) do
    button:Hide()
  end

  for _, key in ipairs(Bar().order) do
    if not P.live or Shown(key) then
      list[#list + 1] = CompactButton(P, key)
    end
  end

  if #list == 0 then
    list[1] = CompactButton(P, "start")
  end

  for _, button in ipairs(list) do
    button:Show()
  end

  if P.live then
    P.frame:SetScale(look.scale)
    BarButtons.Arrange(P.parent, list, look.columns, look.spacing)
  else
    P.size = BarButtons.Arrange(P.parent, list, #list, SPACING)
    P.first, P.step = 0, P.size + SPACING
    P.width, P.height = P.parent:GetWidth(), P.parent:GetHeight()
  end

  PaintCompact(P)
end

local COMPACT_BAR = {
  Layout = LayoutCompact,
  Paint = PaintCompact,
  Status = function(P) PaintButton(P, "start") end,
  Travel = function(P) PaintButton(P, "travel") end,
  Portals = function(P) PaintButton(P, "portals") end,
}

local function NewBar(parent, isLive)
  return { draw = COMPACT_BAR, compact = true, live = isLive, parent = parent, icons = {} }
end

local function CreatePreview(mode)
  local holder = CreateFrame("Frame")
  local box = CreateFrame("Frame", nil, holder)
  local inner = CreateFrame("Frame", nil, box)
  local P = (mode == "full" and NewPanel or NewBar)(inner, false)

  holder.acbPanel = P
  P.frame, P.box = holder, box
  P.draw.Layout(P)

  if mode == "full" then
    Bricks.frame(box, "large", "bg", "border")

    for _, icon in pairs(P.icons) do
      Draggable(icon)
    end
  end

  P.ghost = RT.api:Create("icon", inner, {
    size = P.size,
    icon = function() return PanelIcon(P.dragging or "builds") end,
  })
  P.ghost:EnableMouse(false)
  P.ghost:SetCheckedState(true)
  P.ghost:SetFrameLevel(inner:GetFrameLevel() + 20)
  P.ghost:Hide()
  P.bar = inner:CreateTexture(nil, "OVERLAY")
  P.bar:SetTexture(Bricks.media("solid"))
  P.bar:SetSize(2, P.size + 6)
  Palette.paint(P.bar, "SetVertexColor", "heading")
  P.bar:Hide()

  return P
end

local function Preview()
  local mode = RT.PanelMode()

  previews[mode] = previews[mode] or CreatePreview(mode)

  return previews[mode]
end

local function PreviewScale(P, width)
  local pad = P.compact and 0 or Bricks.value("kit.padding") + 5

  return math.min(PREVIEW_MAX, width * PREVIEW_FILL / (P.width + 2 * pad)), pad
end

local function LayoutPreview(P)
  P.draw.Layout(P)

  local scale, pad = PreviewScale(P, P.room)

  P.parent:ClearAllPoints()
  P.parent:SetPoint("TOPLEFT", P.box, "TOPLEFT", pad, -pad)
  P.box:SetSize(P.width + 2 * pad, P.height + 2 * pad)
  P.box:SetScale(scale)
  P.box:ClearAllPoints()
  P.box:SetPoint("CENTER", P.frame, "CENTER", 0, 0)
end

function RT.BuildBarPreview(_, width)
  local P = Preview()

  P.room = width
  LayoutPreview(P)

  return P.frame
end

function RT.BarPreviewHeight(width)
  local P = Preview()
  local scale, pad = PreviewScale(P, width)

  return (P.height + 2 * pad) * scale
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
  local interval = not live.compact and live.frame:IsVisible()
    and (SpeedOn() and SPEED_INTERVAL or (FpsOn() and FPS_INTERVAL))

  speedShown, fpsShown, fpsDue = nil, nil, nil

  if interval then
    RT.api:Tick("speed", interval, RefreshSpeedDisplay)
    RefreshSpeedDisplay()
  else
    RT.api:Untick("speed")
  end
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

local function Run(P, part)
  local fn = P and P.draw[part]

  if fn and P.frame:IsVisible() then
    fn(P)
  end
end

local function Each(part)
  Run(live, part)
  Run(previews[RT.PanelMode()], part)
end

function RT.RefreshPanelStatus()
  Each("Status")
end

function RT.UpdateStartButtons()
  RT.RefreshBoardStatus()
  RT.RefreshPanelStatus()
end

function RT.RefreshPanel()
  Each("Paint")
end

function RT.RefreshPanelPortals()
  Each("Portals")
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
  Each("Destination")
end

function RT.ShowTravelTarget(label)
  if label ~= travelLabel then
    travelLabel = label
    Each("Travel")
  end
end

local NEW = {
  full = function()
    local frame = Skin.Window("AutoCallboardFrame", {
      header = false,
      padding = Bricks.value("kit.padding") + 5,
      noEsc = true,
      close = false,
      movable = true,
    })

    RT.DressBackdrop(frame)
    frame:HookScript("OnShow", SyncStatusTask)
    frame:HookScript("OnHide", SyncStatusTask)

    local P = NewPanel(frame.content, true)

    P.frame = frame

    return P
  end,
  compact = function()
    local frame = CreateFrame("Frame", NAME, UIParent)

    frame:SetMovable(true)
    frame:SetClampedToScreen(true)

    local P = NewBar(frame, true)

    P.frame = frame

    return P
  end,
}

RT.COMPACT_FIELDS = {
  { key = "scale", label = "PANEL_COMPACT_SCALE", min = 0.5, max = 2, step = 0.05, format = "%.2f", percent = true },
  { key = "spacing", label = "PANEL_COMPACT_SPACING", min = 0, max = 20, step = 1, format = "%d" },
  { key = "columns", label = "PANEL_COMPACT_COLUMNS", min = 1, max = 10, step = 1, format = "%d" },
}

function RT.SetCompact(field, value)
  state.compact[field] = value
  RT.TouchState()
  RT.LayoutPanel()
  RT.RefreshOptions()
end

local function EditRows()
  local rows = {
    {
      type = "dropdown",
      key = "mode",
      label = function() return L.PANEL_MODE end,
      items = function()
        return { { value = "full", text = L.PANEL_MODE_FULL }, { value = "compact", text = L.PANEL_MODE_COMPACT } }
      end,
      get = RT.PanelMode,
      set = function(value) RT.SetCompact("on", value == "compact") end,
    },
  }

  for _, field in ipairs(RT.COMPACT_FIELDS) do
    rows[#rows + 1] = EditMode.Slider({
      key = field.key,
      label = function() return L[field.label] end,
      min = field.min,
      max = field.max,
      step = field.step,
      format = field.format,
      hidden = function() return not state.compact.on end,
      get = function() return state.compact[field.key] end,
      set = function(value) RT.SetCompact(field.key, value) end,
    })
  end

  return rows
end

function RT.LayoutPanel()
  if not live then
    return
  end

  local mode = RT.PanelMode()

  if live ~= lives[mode] then
    live.frame:Hide()
    lives[mode] = lives[mode] or NEW[mode]()
    live = lives[mode]
    RT.controlFrame = live.frame
  end

  live.draw.Layout(live)

  if placed then
    EditMode.Fit(NAME, live.frame)
  end

  Lib.setShown(live.frame, not state.minimap.stowed)
  SyncStatusTask()

  local shown = previews[mode]

  if shown and shown.frame:IsVisible() then
    LayoutPreview(shown)
  end
end

function RT.CreatePanel()
  local mode = RT.PanelMode()

  live = NEW[mode]()
  lives[mode] = live
  RT.controlFrame = live.frame
  RT.LayoutPanel()
  EditMode.Add(NAME, {
    frame = live.frame,
    title = function() return L.ADDON_NAME_TOOLTIP end,
    shown = function() return not state.minimap.stowed end,
    settings = EditRows(),
  })
  placed = true
  state.windowPositions.AutoCallboardFrame = nil
  Log("load", "panel created")
end

function RT.IsMinimapShown()
  return MinimapButtons.display(RT.api.addonName) ~= "HIDDEN"
end

function RT.SetMinimapShown(shown)
  MinimapButtons.setDisplay(RT.api.addonName, shown and "BUTTON" or "HIDDEN")
end

function RT.SetStowed(stowed)
  state.minimap.stowed = stowed

  if stowed and not RT.IsMinimapShown() then
    RT.SetMinimapShown(true)
  end

  RT.TouchState()
  RT.LayoutPanel()
  EditMode.Sync()
  RT.RefreshOptions()
end

local function MinimapTip(lines)
  lines:Add(StatusText())
  lines:Add(SourceText(), "heading")
  lines:Add(state.minimap.stowed and L.MINIMAP_TOOLTIP_SHOW or L.MINIMAP_TOOLTIP_STOW, "muted")
  lines:Add(L.MINIMAP_TOOLTIP_RIGHT_CLICK, "muted")
  lines:Add(L.MINIMAP_TOOLTIP_DRAG, "muted")
end

function RT.CreateMinimapButton()
  Skin.Named(RT.api:MinimapButton({
    text = function() return L.ADDON_NAME_TOOLTIP end,
    tip = MinimapTip,
    angle = state.minimap.angle,
    onClick = function(_, mouse)
      if mouse == "RightButton" then
        RT.ShowSettings()
      else
        RT.SetStowed(not state.minimap.stowed)
      end
    end,
  }), "AutoCallboardMinimapButton")

  if state.minimap.shown == false then
    RT.SetMinimapShown(false)
  end

  state.minimap.shown = nil
  RT.api:On("MINIMAP_DISPLAY", function(_, owner, display)
    if owner == RT.api.addonName and display == "HIDDEN" and state.minimap.stowed then
      RT.SetStowed(false)
    end
  end)
end
