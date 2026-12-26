local RT, Core, Skin, L = AutoCallboardRuntime, AutoCallboardCore, AutoCallboardSkin, AutoCallboardLocale
local LOOK = {background = true, accent = true, scale = true, opacity = true, locked = true}
local ARROW_FIELDS = {"arrowScale", "arrowFont", "arrowSkin"}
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

local function Box(order, column, key, args, width)
  return {type = "group", inline = true, order = order, column = column, width = width, name = T(key), args = args}
end

local function GeneralPage()
  local function travelOff() return not RT.state.travelEnabled end
  return {type = "group", order = 1, name = T("UI_GENERAL"), columns = 2, args = {
    contracts = Box(1, 1, "GENERAL_BOX_CONTRACTS", {
      claim = Toggle(1, "UI_AUTO_CLAIM", "UI_AUTO_CLAIM_TOOLTIP", Field("autoClaim")),
      eternals = Toggle(2, "UI_ETERNALS", nil, function() return RT.IsEternalsEnabled() end, RT.SetEternalsEnabled),
    }),
    journey = Box(2, 1, "GENERAL_BOX_TRAVEL", {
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
    }),
    bar = Box(3, 2, "GENERAL_BOX_ECHOBAR", {
      echoBar = Toggle(1, "ECHO_BAR_LABEL", "ECHO_BAR_TOOLTIP", function() return RT.IsEchoBarEnabled() end, RT.SetEchoBarEnabled),
      echoOrientation = {type = "select", order = 2, indent = 1, name = T("ECHO_BAR_ORIENTATION_LABEL"),
        desc = T("ECHO_BAR_ORIENTATION_TOOLTIP"),
        values = function() return {H = L.ECHO_BAR_HORIZONTAL, V = L.ECHO_BAR_VERTICAL} end, sorting = {"H", "V"},
        get = function() return RT.GetEchoBarOrientation() end,
        set = Setter(function(_, value) if value ~= RT.GetEchoBarOrientation() then RT.ToggleEchoBarOrientation() end end),
        disabled = function() return not RT.IsEchoBarEnabled() end},
    }),
    minimapBox = Box(4, 2, "GENERAL_BOX_MINIMAP", {
      minimap = Toggle(1, "MINIMAP_BUTTON_LABEL", "MINIMAP_BUTTON_TOOLTIP",
        function() return RT.IsMinimapShown() end, RT.SetMinimapShown),
      stowed = Toggle(2, "PANEL_STOW", "PANEL_STOW_TOOLTIP", function() return RT.state.minimap.stowed end, RT.SetStowed),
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
local function AppearanceSetter(field)
  return Setter(function(_, value) Config()[field] = value; RT.LayoutRouteArrow() end)
end
local function AppearancePage()
  local split = RT.ArrowStylesSplit()
  local optionColumn = PreviewFirst() and 2 or 1
  local function Place(option, order)
    option.order = order
    if split then
      option.column = optionColumn
    else
      option.labelLeft = option.type ~= "execute"
      option.row = "arrow"
      option.dock = "bottom"
    end
    return option
  end
  local args = {
    arrowScale = Place({type = "range", name = T("UI_ARROW_SCALE"), min = 0.25, max = 2, step = 0.05, isPercent = true,
      get = function() return Config().arrowScale end,
      set = AppearanceSetter("arrowScale")}, 2),
    arrowFont = Place({type = "select", name = T("UI_ARROW_FONT"),
      values = function()
        local values = {}
        for _, size in ipairs(Core.ARROW_FONT_SIZES) do values[size] = tostring(size) end
        return values
      end, sorting = Core.ARROW_FONT_SIZES,
      get = function() return Config().arrowFont end,
      set = AppearanceSetter("arrowFont")}, 3),
    defaults = Place(Defaults(function()
      local fresh = Core.copyAppearance()
      for _, key in ipairs(ARROW_FIELDS) do Config()[key] = fresh[key] end
      ArrowChanged()
    end), 1000),
  }
  if split then
    args.styles = Pane("list", RT.ArrowStylesListHeight)
    args.preview = Pane("preview", RT.ArrowStylesPreviewHeight)
  else
    args.styles = {type = "frame", order = 0, build = RT.BuildArrowStyles, height = RT.ArrowStylesHeight, bleedTop = true}
  end
  return {type = "group", order = 2, name = T("UI_APPEARANCE"), columns = split and 2 or nil, args = args}
end

local function ToolbarPage()
  local bar = {}
  for index, field in ipairs(RT.COMPACT_FIELDS) do
    bar[field.key] = {type = "range", order = index, name = T(field.label), labelLeft = true, width = "full",
      min = field.min, max = field.max, step = field.step, isPercent = field.percent,
      disabled = function() return not RT.state.compact.on end,
      get = function() return RT.state.compact[field.key] end,
      set = Setter(function(_, value) RT.SetCompact(field.key, value) end)}
  end
  return {type = "group", order = 3, name = T("UI_TOOLBAR"), columns = 2, args = {
    window = Box(1, 1, "TOOLBAR_BOX_WINDOW", {
      mode = {type = "select", order = 1, name = T("PANEL_MODE"), labelLeft = true, width = "full",
        values = function() return {full = L.PANEL_MODE_FULL, compact = L.PANEL_MODE_COMPACT} end,
        sorting = {"full", "compact"}, get = RT.PanelMode,
        set = Setter(function(_, value) RT.SetCompact("on", value == "compact") end)},
      note = {type = "description", order = 2, name = T("PANEL_MODE_NOTE")},
    }),
    bar = Box(2, 2, "TOOLBAR_BOX_COMPACT", bar),
    buttons = Box(3, nil, "TOOLBAR_BOX_BUTTONS", {
      help = {type = "description", order = 1, name = T("PANEL_BAR_HELP")},
      panel = {type = "frame", order = 2, build = RT.BuildBarPreview, height = RT.BarPreviewHeight},
    }, "full"),
  }}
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
