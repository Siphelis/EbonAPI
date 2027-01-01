local Core = AutoCallboardCore
local Skin = AutoCallboardSkin
local L = AutoCallboardLocale
local RT = AutoCallboardRuntime

local WINDOW_NAME = "AutoCallboardRouteArrow"
local ARROW_TEXTURE = [[Interface\AddOns\EbonAPI-AutoCallboard\Media\Arrow]]

local SHEET_W = 1024
local SHEET_H = 512
local COLUMNS = 5
local SHEET_FRAMES = 15
local CELL_W = 200
local CELL_H = 152
local STORED_FRAMES = 60
local ARROW_W = 100
local ARROW_H = 76

local MODEL_W = 142
local MODEL_H = 134

local WIDGET_W = 176
local BASE_FONT = 10
local LINE_PAD = 6
local TEXT_GAP = 2
local SIDES = { Top = { 0, 1, "CENTER" }, Bottom = { 0, -1, "CENTER" }, Left = { -1, 0, "RIGHT" }, Right = { 1, 0, "LEFT" } }
local REFRESH_INTERVAL = RT.REFRESH_INTERVAL
local ARRIVED_YARDS = 12
local ARRIVED_FLYING_YARDS = 45
local AMONG_YARDS = 60
local LEFT_YARDS = 80
local TWO_PI = math.pi * 2

local CurrentSkin

local arrowFrame
local target
local activeTile
local elapsedSince = 0

CurrentSkin = function()
  local appearance = RT.state and RT.state.appearance

  return Core.findArrowSkin(appearance and appearance.arrowSkin or Core.ARROW_SKIN_DEFAULT)
end

function RT.LayoutRouteArrow()
  if not arrowFrame then
    return false
  end

  local look = Core.copyAppearance(RT.state and RT.state.appearance)
  local scale, side = look.arrowScale, SIDES[look.arrowSide]
  local line = look.arrowFont + LINE_PAD
  local width = math.max(MODEL_W * scale, WIDGET_W * look.arrowFont / BASE_FONT)
  local halfW, halfH, halfText = MODEL_W * scale / 2, MODEL_H * scale / 2, width / 2
  local height = 2 * halfH + TEXT_GAP + 2 * line
  local x = side[1] * (halfW + TEXT_GAP + halfText) + look["arrow" .. look.arrowSide .. "X"] * scale
  local y = side[2] * (halfH + TEXT_GAP + line) + look["arrow" .. look.arrowSide .. "Y"] * scale
  local left, right = math.min(halfText - halfW, x), math.max(halfW - halfText, x)
  local top, bottom = math.max(0, y + line - halfH), math.min(0, y - line + halfH) - 2 * halfH + height

  arrowFrame.shape:SetScale(scale)

  for _, text in ipairs({ arrowFrame.status, arrowFrame.label }) do
    Skin.Font(text, look.arrowFont)
    text:SetWidth(width)
    text:SetHeight(line)
    text:SetJustifyH(side[3])
  end

  arrowFrame.status:SetPoint("BOTTOM", arrowFrame, "TOP", x, y - halfH)
  arrowFrame:SetWidth(width)
  arrowFrame:SetHeight(height)
  arrowFrame:SetHitRectInsets(left, -right, -top, bottom)
  arrowFrame:SetClampRectInsets(left, right, top, bottom)

  return true
end

function RT.IsRouteArrowOverhead(yards, flying)
  local limit = flying and ARRIVED_FLYING_YARDS or ARRIVED_YARDS

  return (tonumber(yards) or 0) <= limit
end

function RT.RouteArrowRotation(bearing, facing)
  local angle = (bearing or 0) + (facing or 0)

  angle = math.fmod(angle, TWO_PI)

  if angle < 0 then
    angle = angle + TWO_PI
  end

  return angle
end

function RT.RouteArrowFrame(angle)
  local turn = math.fmod(angle or 0, TWO_PI)

  if turn < 0 then
    turn = turn + TWO_PI
  end

  local mirrored = turn > math.pi
  local half = mirrored and (TWO_PI - turn) or turn
  local cell = math.floor(half / math.pi * (STORED_FRAMES - 1) + 0.5)

  if cell < 0 then
    cell = 0
  end

  if cell > STORED_FRAMES - 1 then
    cell = STORED_FRAMES - 1
  end

  return cell, mirrored
end

function RT.PaintArrowSheet(texture, angle)
  local cell, mirrored = RT.RouteArrowFrame(angle)
  local sheet = math.floor(cell / SHEET_FRAMES) + 1
  local frame = cell - (sheet - 1) * SHEET_FRAMES
  local column = math.fmod(frame, COLUMNS)
  local row = math.floor(frame / COLUMNS)

  if texture.acbSheet ~= sheet then
    texture.acbSheet = sheet
    texture:SetTexture(ARROW_TEXTURE .. sheet)
  end

  local left = (column * CELL_W) / SHEET_W
  local right = ((column + 1) * CELL_W) / SHEET_W
  local top = (row * CELL_H) / SHEET_H
  local bottom = ((row + 1) * CELL_H) / SHEET_H

  if mirrored then
    left, right = right, left
  end

  texture:SetTexCoord(left, right, top, bottom)
end

function RT.ArrowSheetTexture()
  return ARROW_TEXTURE .. 1
end

function RT.ArrowSheetSize(boxWidth)
  local ratio = (tonumber(boxWidth) or MODEL_W) / MODEL_W

  return ARROW_W * ratio, ARROW_H * ratio
end

function RT.RouteArrowBearing(fromX, fromY, toX, toY)
  local dx, dy = toX - fromX, toY - fromY

  if dx == 0 and dy == 0 then
    return nil, 0
  end

  local distance = math.sqrt(dx * dx + dy * dy)

  return math.atan2(-dx, dy), distance
end

function RT.DressArrowModel(model, skin)
  if not model or type(skin) ~= "table" or skin.kind ~= "model" then
    return false
  end

  pcall(model.ClearModel, model)
  local loaded, detail = pcall(model.SetModel, model, skin.path)
  pcall(model.SetModelScale, model, Core.arrowModelScale(skin))

  if not loaded then
    local problem = RT.api:Problem("ARROW.MODEL_LOAD_FAILED", {
      skin = tostring(skin.id),
      path = tostring(skin.path),
      detail = tostring(detail),
    })

    RT.api:Report(problem)

    return nil, problem
  end

  return true
end

function RT.RouteArrowPreviewAngle()
  local facing = GetPlayerFacing and GetPlayerFacing() or 0

  if not target then
    return RT.RouteArrowRotation(0, facing)
  end

  local here = RT.PlayerWorldPoint()
  local there = target.point or RT.WorldPointFor(target.map, target.x, target.y)

  if not here or not there or here.map ~= there.map then
    return RT.RouteArrowRotation(0, facing)
  end

  local bearing = RT.RouteArrowBearing(here.x, here.y, there.x, there.y)

  if not bearing then
    return RT.RouteArrowRotation(0, facing)
  end

  return RT.RouteArrowRotation(bearing, facing)
end

function RT.HideRouteArrowShape()
  if activeTile then
    activeTile:Hide()
  end
end

function RT.ShowRouteArrowTile(skin)
  if not arrowFrame or type(skin) ~= "table" then
    return nil
  end

  arrowFrame.tiles = arrowFrame.tiles or {}

  local tile = arrowFrame.tiles[skin.id]

  if not tile then
    tile = RT.BuildArrowTile(arrowFrame.shape, skin, { bare = true, boxWidth = MODEL_W, boxHeight = MODEL_H })
    tile:SetPoint("TOP", arrowFrame.shape, "TOP", 0, 0)
    arrowFrame.tiles[skin.id] = tile
  end

  if activeTile and activeTile ~= tile then
    activeTile:Hide()
  end

  activeTile = tile
  tile:Show()

  return tile
end

function RT.OnArrowSkinChanged()
  if arrowFrame and arrowFrame.tiles then
    for _, tile in pairs(arrowFrame.tiles) do
      tile:Hide()
    end
  end

  activeTile = nil

  if arrowFrame and RT.GetRouteArrowTarget() then
    RT.UpdateRouteArrow(true)
  end
end

function RT.GetRouteArrowTarget()
  return target
end

local function ClearTarget()
  target = nil

  if arrowFrame then
    arrowFrame:Hide()
  end

  RT.ShowArrowTarget(nil)
end

function RT.ClearRouteArrowTarget()
  ClearTarget()
  RT.RefreshQuestArrow("route")
end

function RT.IsQuestArrowEnabled()
  return RT.state and RT.state.questArrow and true or false
end

local SELECTION_DELAY = 0.1

local portalPoint
local chosenId, chosenTitle
local guestAim

function RT.OfferArrowAim(aim)
  guestAim = aim
  RT.RefreshPanel()
end

function RT.GuestAim()
  return guestAim and guestAim()
end

local function WatchChosenQuest()
  if not chosenId then
    return
  end

  local folded = false

  for index = 1, GetNumQuestLogEntries() do
    local title, _, _, _, isHeader, isCollapsed, _, _, questId = GetQuestLogTitle(index)

    if isHeader then
      folded = folded or isCollapsed == 1 or isCollapsed == true
    elseif tonumber(questId) == chosenId then
      chosenTitle = title
      return
    end
  end

  if not folded then
    chosenId, chosenTitle = nil, nil
  end
end

local function ZoneLabel(point)
  return point and (point.area and EbonAPI.ClientData.ZoneName(point.area) or point.zone)
end

local function ChosenTarget()
  if not chosenTitle or not RT.IsQuestArrowEnabled() then
    return nil
  end

  local contract = RT.GetBoardQuest(chosenId)
  local point = contract and contract.state == Core.STATE.ACCEPTED and RT.ContractWorldPoint(contract)
    or RT.QuestMapPoint(chosenId)

  return { source = "quest", quest = chosenId, point = point, title = chosenTitle, zone = ZoneLabel(point) }
end

local function PortalTarget()
  if not portalPoint or not RT.IsQuestArrowEnabled() then
    return nil
  end

  return { source = "portal", point = portalPoint, title = L.ROUTE_ARROW_PORTAL, zone = ZoneLabel(portalPoint) }
end

local function GuestTarget()
  local guest = RT.IsQuestArrowEnabled() and not RT.HasChosenPortal() and RT.GuestAim()

  return guest and guest.on and guest.Target() or nil
end

local function ContractTarget()
  if not RT.IsQuestArrowEnabled() then
    return nil
  end

  local contract, point = RT.NextContractTarget()

  if not contract then
    return nil
  end

  return { source = "quest", quest = contract.questId, point = point, title = Core.questTitle(contract), zone = ZoneLabel(point) }
end

local function AimAtSpot(wanted)
  local point = wanted.quest and not IsInInstance() and wanted.point
  local here = point and RT.PlayerWorldPoint()

  if not here or here.map ~= point.map then
    return
  end

  local world = tonumber(string.match(point.map, "^%d+"))
  local yards, north, west = EbonAPI.QuestSpots.Nearest(wanted.quest, world, here.y, here.x, point.y, point.x)

  if yards then
    wanted.point = { x = west, y = north, map = point.map }
    wanted.among = yards <= (target and target.quest == wanted.quest and target.among and LEFT_YARDS or AMONG_YARDS)
  end
end

function RT.RefreshQuestArrow()
  WatchChosenQuest()

  if target and target.source == "route" then
    return false
  end

  local wanted = not EbonAPI.Ebonhold.InPortal() and (ChosenTarget() or GuestTarget() or PortalTarget() or ContractTarget())

  if not wanted then
    if target then
      ClearTarget()
    end

    return false
  end

  AimAtSpot(wanted)
  target = wanted
  RT.CreateRouteArrow()
  RT.RefreshRouteArrowLabel()
  RT.UpdateRouteArrow(true)
  arrowFrame:Show()

  return true
end

function RT.WatchQuestArrow()
  RT.RefreshQuestArrow("watch")

  return target and target.source == "quest" and 1 or 5
end

function RT.OfferPortalArrow(point)
  portalPoint = point
  RT.RefreshQuestArrow("portal")
end

function RT.HasPortalArrow()
  return portalPoint ~= nil
end

function RT.ForgetChosenQuest()
  chosenId, chosenTitle = nil, nil
  RT.RefreshQuestArrow("portal")
end

local function RefreshFromSelection()
  RT.RefreshQuestArrow("selection")
end

local function Choose(questId)
  questId = tonumber(questId)

  if not questId or questId <= 0 then
    return
  end

  RT.ForgetChosenPortal()

  if questId ~= chosenId then
    chosenId, chosenTitle = questId, nil
  end

  RT.api:After("arrowSelection", SELECTION_DELAY, RefreshFromSelection)
end

local function ChooseEntry(index)
  local _, _, _, _, isHeader, _, _, _, questId = GetQuestLogTitle(tonumber(index) or 0)

  if not isHeader then
    Choose(questId)
  end
end

local mapRows = {}

local function ChooseMapRow(row)
  if row:IsMouseOver() then
    Choose(row.questId)
  end
end

hooksecurefunc("WorldMapFrame_GetQuestFrame", function(index)
  local row = _G["WorldMapQuestFrame" .. index]

  if row and not mapRows[row] then
    mapRows[row] = true
    row:HookScript("OnMouseUp", ChooseMapRow)
  end
end)

hooksecurefunc("WorldMapQuestPOI_OnClick", function(pin)
  Choose(pin.quest and pin.quest.questId)
end)

hooksecurefunc("QuestLogTitleButton_OnClick", function(row)
  if not IsModifiedClick() then
    ChooseEntry(row:GetID())
  end
end)

hooksecurefunc("QuestLog_OpenToQuest", ChooseEntry)
hooksecurefunc("WorldMap_OpenToQuest", Choose)

local MAP_PICKS = {
  OpenQuestLogTo = ChooseEntry,
  ShowQuestDetail = ChooseEntry,
  FlashQuestPOI = Choose,
  PickQuestFromCanvas = Choose,
}

RT.api:On("EBONHOLD_READY", function()
  local dragon = EbonAPI.Ebonhold.Frame("DragonUI")
  local map = dragon and dragon.WorldMap

  if type(map) ~= "table" then
    return
  end

  for name, pick in pairs(MAP_PICKS) do
    if type(map[name]) == "function" then
      hooksecurefunc(map, name, pick)
    end
  end
end)

local function StepFacts(step)
  local active = RT.GetActiveRoute and RT.GetActiveRoute()
  local facts = { route = "?", position = "?" }

  if type(active) == "table" then
    facts.route = tostring(active.name or "?")

    for index, candidate in ipairs(active.steps or {}) do
      if candidate == step then
        facts.position = tostring(index)
        break
      end
    end
  end

  return facts
end

function RT.SetRouteArrowTarget(step, action)
  if type(step) ~= "table" or not step.map or step.map == "" or not step.x or not step.y then
    RT.ClearRouteArrowTarget()
    RT.api:Report(RT.api:Problem("ARROW.NO_COORDINATES", StepFacts(step)))
    return false
  end

  local point = RT.WorldPointFor(step.map, step.x, step.y)

  if not point then
    RT.ClearRouteArrowTarget()
    local facts = StepFacts(step)

    facts.map = tostring(step.map)
    RT.api:Report(RT.api:Problem("ARROW.UNKNOWN_ZONE", facts))
    return false
  end

  target = {
    source = "route",
    map = step.map,
    x = step.x,
    y = step.y,
    step = step,
    action = action,
  }

  RT.CreateRouteArrow()
  RT.RefreshRouteArrowLabel()
  RT.UpdateRouteArrow(true)
  arrowFrame:Show()

  return true
end

local function Blind(text, yards)
  arrowFrame.status:SetText(text)
  RT.HideRouteArrowShape()
  RT.ShowArrowTarget(target, yards)
end

function RT.UpdateRouteArrow(force)
  if not arrowFrame or not target then
    return
  end

  if IsInInstance and IsInInstance() then
    return Blind(L.ROUTE_ARROW_INSTANCE)
  end

  local here = RT.PlayerWorldPoint()

  if not here then
    return Blind(L.ROUTE_ARROW_NO_POSITION)
  end

  local there = target.point or (target.map and RT.WorldPointFor(target.map, target.x, target.y))

  if not there then
    return Blind(L.ROUTE_ARROW_NO_POINT)
  end

  if here.map ~= there.map then
    return Blind(L.ROUTE_ARROW_FAR)
  end

  local bearing, distance = RT.RouteArrowBearing(here.x, here.y, there.x, there.y)
  local yards = math.floor(distance + 0.5)
  local flying = IsFlying and IsFlying() and true or false
  local among = target.among and not flying

  if not flying and not among and RT.GroundWaypoint then
    local wx, wy = RT.GroundWaypoint(here, there)

    if wx then
      bearing = RT.RouteArrowBearing(here.x, here.y, wx, wy)
    end
  end

  local overhead = RT.IsRouteArrowOverhead(yards, flying)

  RT.ShowArrowTarget(target, yards)

  if among or overhead and not flying then
    arrowFrame.status:SetText(L.ROUTE_ARROW_ARRIVED)
    RT.HideRouteArrowShape()
    return
  end

  local facing = GetPlayerFacing and GetPlayerFacing() or nil

  if not facing or not bearing then
    return Blind(flying and string.format(L.ROUTE_ARROW_DESCEND, tostring(yards)) or L.ROUTE_ARROW_NO_FACING, yards)
  end

  arrowFrame.status:SetText(overhead
    and string.format(L.ROUTE_ARROW_DESCEND, tostring(yards))
    or string.format(L.ROUTE_ARROW_DISTANCE, tostring(yards)))

  local tile = RT.ShowRouteArrowTile(CurrentSkin())

  if tile then
    RT.PaintArrowTile(tile, RT.RouteArrowRotation(bearing, facing))
  end
end

function RT.CreateRouteArrow()
  if arrowFrame then
    return arrowFrame
  end

  arrowFrame = Skin.Window(WINDOW_NAME, {
    movable = true,
    noEsc = true,
    strata = "HIGH",
    bare = true,
  })

  RT.routeArrow = arrowFrame

  arrowFrame.shape = CreateFrame("Frame", nil, arrowFrame)
  arrowFrame.shape:SetWidth(MODEL_W)
  arrowFrame.shape:SetHeight(MODEL_H)
  arrowFrame.shape:SetPoint("TOP", arrowFrame, "TOP", 0, 0)

  local function Line(paint)
    local line = arrowFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    paint(line)

    return line
  end

  arrowFrame.status, arrowFrame.label = Line(Skin.HeadingText), Line(Skin.MutedText)
  arrowFrame.label:SetPoint("TOP", arrowFrame.status, "BOTTOM", 0, 0)

  arrowFrame:SetScript("OnUpdate", function(_, delta)
    elapsedSince = elapsedSince + (delta or 0)

    if elapsedSince < REFRESH_INTERVAL then
      return
    end

    elapsedSince = 0
    RT.UpdateRouteArrow()
    end)

  arrowFrame:SetPoint("CENTER", UIParent, "CENTER", 0, -160)
  RT.LayoutRouteArrow()
  RT.RefreshRouteArrowLock()
  arrowFrame:Hide()

  return arrowFrame
end

function RT.RefreshRouteArrowLock()
  if arrowFrame then
    arrowFrame:EnableMouse(not RT.IsInterfaceLocked())
  end
end

function RT.RefreshRouteArrowLabel()
  if not arrowFrame or not target then
    return
  end

  local text

  if target.source == "route" then
    text = target.action and Core.routeActionLine(target.action) or (target.step and Core.routeStepLine(target.step) or "")
  elseif target.zone then
    text = string.format(L.ROUTE_ARROW_PAIR_FORMAT, target.title, target.zone)
  else
    text = target.title
  end

  arrowFrame.label:SetText(text)
end
