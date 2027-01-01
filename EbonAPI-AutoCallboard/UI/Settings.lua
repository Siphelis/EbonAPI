local RT, Core, Skin, L = AutoCallboardRuntime, AutoCallboardCore, AutoCallboardSkin, AutoCallboardLocale
local Palette = EbonAPI.Palette
local LOOK = {background = true, accent = true, scale = true, opacity = true, locked = true}
local lookWaiting, setting

local function Config() return RT.state.appearance end
function RT.ToggleInstanceMode()
  RT.SetField("autoCurrentInstanceQuest", not RT.state.autoCurrentInstanceQuest)
end
function RT.ToggleZoneMode()
  RT.SetField("autoCurrentZoneQuest", not RT.state.autoCurrentZoneQuest)
end

function RT.InterfaceParameter(name)
  return RT.api:GetParameter(name)
end
function RT.IsInterfaceLocked()
  return RT.InterfaceParameter("locked") and true or false
end

function RT.RefreshOptions()
  if not setting then RT.api:RefreshOptions() end
end

local function T(key) return function() return L[key] end end
local function Setter(fn)
  return function(info, ...)
    setting = true
    RT.api:Guard("Settings.set", fn, info, ...)
    setting = false
    RT.TouchState()
  end
end
local function Toggle(order, key, tipKey, get, set, disabled)
  return {type = "toggle", order = order, name = T(key), desc = tipKey and T(tipKey) or nil,
    get = get, set = Setter(function(_, value) set(value and true or false) end), disabled = disabled}
end
local function Field(field)
  return function() return RT.state[field] and true or false end, function(value) RT.SetField(field, value) end
end
local function Defaults(set)
  return {type = "execute", order = 1000, name = T("UI_DEFAULTS"), func = Setter(set)}
end

local function Box(order, column, key, icon, args)
  return {type = "group", inline = true, order = order, column = column, icon = icon, name = T(key), args = args}
end

local function ArrowGoesStraight() return not RT.GroundWaypoint end
local function PathOption(option, field)
  option.hidden = ArrowGoesStraight
  option.get = function() return RT.state.groundPath[field] end
  option.set = Setter(function(_, value) RT.state.groundPath[field] = value end)

  if field ~= "on" then
    option.indent, option.labelLeft, option.width = 1, true, "full"
    option.disabled = function() return not RT.state.groundPath.on end
  end

  return option
end

function RT.ShowQuestTargets()
  EbonAPI.Ebonhold.ShowQuestTargets(RT.state.targetColors)
end
RT.api:On("READY", RT.ShowQuestTargets)

local function TargetColor(rank)
  return {type = "color", order = rank, name = T("TARGET_COLOR_" .. rank),
    get = function() return Palette.unpackColor(RT.state.targetColors[rank]) end,
    set = Setter(function(_, r, g, b)
      RT.state.targetColors[rank] = Palette.packColor(r, g, b)
      RT.ShowQuestTargets()
    end)}
end

local function GeneralPage()
  local function travelOff() return not RT.state.travelEnabled end
  return {type = "group", order = 1, name = T("UI_GENERAL"), columns = 2, args = {
    contracts = Box(1, 1, "GENERAL_BOX_CONTRACTS", "inv_misc_note_01", {
      claim = Toggle(1, "UI_AUTO_CLAIM", "UI_AUTO_CLAIM_TOOLTIP", Field("autoClaim")),
      eternals = Toggle(2, "UI_ETERNALS", nil, function() return RT.IsEternalsEnabled() end, RT.SetEternalsEnabled),
      zone = Toggle(3, "AUTO_CURRENT_ZONE_LABEL", "PANEL_BAR_BODY_ZONE", Field("autoCurrentZoneQuest")),
      instance = Toggle(4, "AUTO_CURRENT_INSTANCE_LABEL", "PANEL_BAR_BODY_INSTANCE", Field("autoCurrentInstanceQuest")),
    }),
    journey = Box(2, 1, "GENERAL_BOX_TRAVEL", "spell_arcane_portaldalaran", {
      travelAuto = Toggle(1, "TRAVEL_AUTO_LABEL", "TRAVEL_AUTO_TOOLTIP", (Field("travelAuto")),
        RT.SetTravelAutoEnabled, travelOff),
      travelDefault = {type = "select", order = 2, name = T("TRAVEL_DEFAULT_LABEL"), desc = T("TRAVEL_DEFAULT_TOOLTIP"),
        labelLeft = true, width = "full",
        values = function() local values = RT.TravelDefaultChoices() return values end,
        sorting = select(2, RT.TravelDefaultChoices()),
        get = function() return RT.state.travelDefault or Core.TRAVEL_DEFAULT_AUTO end,
        set = Setter(function(_, value) RT.SetTravelDefault(value) end),
        disabled = travelOff},
      portalAuto = Toggle(3, "PORTAL_AUTO_LABEL", "PORTAL_AUTO_TOOLTIP", Field("portalAuto")),
      portalMap = Toggle(4, "PORTAL_MAP_LABEL", "PORTAL_MAP_TOOLTIP", Field("portalMap")),
      groundPath = PathOption({type = "toggle", order = 5, name = T("GROUND_PATH_LABEL"), desc = T("GROUND_PATH_TOOLTIP")}, "on"),
      groundOpacity = PathOption({type = "range", order = 6, name = T("GROUND_PATH_OPACITY"),
        min = 0.1, max = 1, step = 0.05, isPercent = true}, "opacity"),
      groundSpeed = PathOption({type = "range", order = 7, name = T("GROUND_PATH_SPEED"), desc = T("GROUND_PATH_SPEED_TOOLTIP"),
        min = 0, max = 2, step = 0.1, isPercent = true}, "speed"),
      groundQuality = PathOption({type = "select", order = 8, name = T("GROUND_PATH_QUALITY"), desc = T("GROUND_PATH_QUALITY_TOOLTIP"),
        values = function() return {L.GROUND_PATH_LOW, L.GROUND_PATH_MEDIUM, L.GROUND_PATH_HIGH} end, sorting = {1, 2, 3}}, "quality"),
    }),
    bar = Box(3, 2, "GENERAL_BOX_ECHOBAR", "spell_shadow_soulgem", {
      echoBar = Toggle(1, "ECHO_BAR_LABEL", "ECHO_BAR_TOOLTIP", function() return RT.IsEchoBarEnabled() end, RT.SetEchoBarEnabled),
      echoOrientation = {type = "select", order = 2, indent = 1, name = T("ECHO_BAR_ORIENTATION_LABEL"),
        desc = T("ECHO_BAR_ORIENTATION_TOOLTIP"),
        values = function() return {H = L.ECHO_BAR_HORIZONTAL, V = L.ECHO_BAR_VERTICAL} end, sorting = {"H", "V"},
        get = function() return RT.GetEchoBarOrientation() end,
        set = Setter(function(_, value) if value ~= RT.GetEchoBarOrientation() then RT.ToggleEchoBarOrientation() end end),
        disabled = function() return not RT.IsEchoBarEnabled() end},
    }),
    minimapBox = Box(4, 2, "GENERAL_BOX_MINIMAP", "inv_misc_map_01", {
      minimap = Toggle(1, "MINIMAP_BUTTON_LABEL", "MINIMAP_BUTTON_TOOLTIP",
        function() return RT.IsMinimapShown() end, RT.SetMinimapShown),
      stowed = Toggle(2, "PANEL_STOW", "PANEL_STOW_TOOLTIP", function() return RT.state.minimap.stowed end, RT.SetStowed),
    }),
    targets = Box(5, 2, "GENERAL_BOX_TARGETS", "ability_hunter_snipershot", {
      first = TargetColor(1), second = TargetColor(2), third = TargetColor(3), fourth = TargetColor(4),
      defaults = Defaults(function()
        RT.state.targetColors = Core.defaultState().targetColors
        RT.ShowQuestTargets()
      end),
    }),
  }}
end

local function ArrowChanged()
  RT.LayoutRouteArrow()
  RT.OnArrowSkinChanged()
end
local stash = {}
local function PreviewFirst()
  return EbonAPI.Skins and EbonAPI.Skins.active and EbonAPI.Skins.active() == "Magmathar"
end
local function Pane(which, height)
  local listColumn = PreviewFirst() and 2 or 1
  return {type = "frame", order = which == "list" and 0 or 1, column = which == "list" and listColumn or 3 - listColumn,
    height = height,
    build = function(parent, width)
      if stash[which] then
        local ready = stash[which]
        stash[which] = nil
        return ready
      end
      local scratch = CreateFrame("Frame", nil, UIParent)
      local list, preview
      if which == "list" then
        list, preview = RT.BuildArrowStylesPanes(parent, width, scratch, width)
        stash.preview = preview
        return list
      end
      list, preview = RT.BuildArrowStylesPanes(scratch, width, parent, width)
      stash.list = list
      return preview
    end}
end
local function AppearancePage()
  local split = RT.ArrowStylesSplit()
  local optionColumn = PreviewFirst() and 2 or 1
  local function Place(option, order, field)
    option.order = order
    if field then
      option.get = function() return Config()[field:format(Config().arrowSide)] end
      option.set = Setter(function(_, value)
        Config()[field:format(Config().arrowSide)] = value
        RT.LayoutRouteArrow()
      end)
    end
    if split then
      option.column = optionColumn
    else
      option.labelLeft = option.type ~= "execute"
      option.row = order > 3 and order < 1000 and "arrowText" or "arrow"
      option.dock = "bottom"
    end
    return option
  end
  local function Shift(key, order, field)
    return Place({type = "range", name = T(key), min = -Core.ARROW_TEXT_REACH, max = Core.ARROW_TEXT_REACH, step = 1}, order, field)
  end
  local args = {
    arrowScale = Place({type = "range", name = T("UI_ARROW_SCALE"), min = 0.25, max = 2, step = 0.05, isPercent = true}, 2, "arrowScale"),
    arrowFont = Place({type = "select", name = T("UI_ARROW_FONT"),
      values = function()
        local values = {}
        for _, size in ipairs(Core.ARROW_FONT_SIZES) do values[size] = tostring(size) end
        return values
      end, sorting = Core.ARROW_FONT_SIZES}, 3, "arrowFont"),
    arrowSide = Place({type = "select", name = T("UI_ARROW_SIDE"),
      values = function()
        local values = {}
        for _, side in ipairs(Core.ARROW_SIDES) do values[side] = L["UI_ARROW_" .. side:upper()] end
        return values
      end, sorting = Core.ARROW_SIDES}, 4, "arrowSide"),
    arrowRise = Shift("UI_ARROW_RISE", 5, "arrow%sY"),
    arrowShift = Shift("UI_ARROW_SHIFT", 6, "arrow%sX"),
    defaults = Place(Defaults(function()
      for key, value in pairs(Core.copyAppearance()) do Config()[key] = value end
      ArrowChanged()
    end), 1000),
  }
  if split then
    args.styles = Pane("list", RT.ArrowStylesListHeight)
    args.preview = Pane("preview", RT.ArrowStylesPreviewHeight)
  else
    args.styles = {type = "frame", order = 0, build = RT.BuildArrowStyles, height = RT.ArrowStylesHeight}
  end
  return {type = "group", order = 2, name = T("UI_ARROW"), icon = "inv_ammo_arrow_02", wide = true,
    sum = function() return L[Core.findArrowSkin(Config().arrowSkin).labelKey] end,
    columns = split and 2 or nil, args = args}
end

local function ToolbarPage()
  local bar = {
    mode = {type = "select", order = 1, name = T("PANEL_MODE"), desc = T("PANEL_MODE_NOTE"),
      signs = {full = "Full", compact = "Compact"},
      values = function() return {full = L.PANEL_MODE_FULL, compact = L.PANEL_MODE_COMPACT} end,
      sorting = {"full", "compact"}, get = RT.PanelMode,
      set = Setter(function(_, value) RT.SetCompact("on", value == "compact") end)},
    help = {type = "description", order = 2, name = T("PANEL_BAR_HELP")},
    panel = {type = "frame", order = 3, build = RT.BuildBarPreview, height = RT.BarPreviewHeight},
  }
  for index, field in ipairs(RT.COMPACT_FIELDS) do
    bar[field.key] = {type = "range", order = 3 + index, name = T(field.label), tuck = true,
      min = field.min, max = field.max, step = field.step, isPercent = field.percent,
      disabled = function() return not RT.state.compact.on end,
      get = function() return RT.state.compact[field.key] end,
      set = Setter(function(_, value) RT.SetCompact(field.key, value) end)}
  end
  return {type = "group", order = 3, name = T("UI_TOOLBAR"), icon = "inv_misc_gear_08", wide = true, sum = RT.BarSummary, args = bar}
end

function RT.RegisterOptions()
  RT.api:Options({type = "group", name = RT.ADDON_TITLE, args = {
    general = GeneralPage(),
    appearance = AppearancePage(),
    toolbar = ToolbarPage(),
  }})
end

function RT.ShowSettings(page)
  RT.api:OpenOptions(page)
end

function RT.ApplyWindowScale()
  Skin.ScaleRoots(RT.InterfaceParameter("scale"))
  RT.LayoutRouteArrow()
  RT.RefreshRouteArrowLock()
  RT.OnArrowSkinChanged()
end
function RT.ApplyLook()
  if not InCombatLockdown() then RT.ApplyWindowScale() return end
  if lookWaiting then return end
  lookWaiting = true
  RT.api:AfterCombat(function()
    lookWaiting = false
    RT.ApplyWindowScale()
  end)
end
function RT.InitAppearance()
  RT.state.appearance = Core.copyAppearance(RT.state.appearance)
  RT.api:On("PARAMETER_CHANGED", function(_, name)
    if LOOK[name] then RT.ApplyLook() end
    if name == "showSpeed" or name == "showFps" then RT.LayoutPanel() end
  end)
  RT.api:On("READY", function() RT.ApplyLook() end)
end
