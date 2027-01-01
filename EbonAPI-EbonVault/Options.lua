local _, ns = ...
local L = ns.L

local GLOBAL = "global"
local FRAMES = { "inventory", "bank", "guildbank" }
local PAGE_FRAMES = { "inventory", "bank", "extbank", "warband", "guildbank" }
local Grid = ns.Grid
local FRAME_NAMES = {
  inventory = "EV_OPT_FRAME_INVENTORY", bank = "EV_OPT_FRAME_BANK", guildbank = "EV_OPT_FRAME_GUILDBANK",
  extbank = "EV_TAB_EXTBANK", warband = "EV_TAB_WARBAND",
}
local FRAME_ICONS = {
  inventory = "inv_misc_bag_08", bank = "inv_box_02", extbank = "inv_box_04",
  warband = "achievement_guildperk_mobilebanking", guildbank = "inv_misc_coin_02",
}
local AUTO_EVENTS = { "bank", "ah", "vendor", "mail", "guildbank", "trade", "craft", "player" }
local AUTO_KEYS = ns.AUTO_KEYS
local COLOR_KEYS = {
  { "ammoColor", "EV_OPT_COLOR_AMMO" },
  { "tradeColor", "EV_OPT_COLOR_TRADE" },
  { "shardColor", "EV_OPT_COLOR_SHARD" },
  { "keyringColor", "EV_OPT_COLOR_KEYS" },
}

local registered = false

local function Text(key)
  return function() return L[key] end
end

local function Scoped(scope, key)
  return {
    get = function() return ns.Get(scope(), key) end,
    set = function(_, value) ns.Set(scope(), key, value) end,
  }
end

local function globalScope() return GLOBAL end

local function Global(key)
  return Scoped(globalScope, key)
end

local function Extend(option, extra)
  if extra then for field, value in pairs(extra) do option[field] = value end end
  return option
end

local function Toggle(order, label, accessors, extra)
  return Extend({ type = "toggle", order = order, name = Text(label), get = accessors.get, set = accessors.set }, extra)
end

local function Range(order, label, accessors, min, max, step, extra)
  return Extend({
    type = "range", order = order, name = Text(label), min = min, max = max, step = step,
    get = accessors.get, set = accessors.set,
  }, extra)
end

local function ColorGet(key)
  return function()
    local value = ns.Get(GLOBAL, key)
    if type(value) ~= "table" then return 1, 1, 1, 1 end
    return value.r or value[1] or 1, value.g or value[2] or 1, value.b or value[3] or 1, value.a or value[4] or 1
  end
end

local function ColorSet(key)
  return function(_, r, g, b, a)
    ns.Set(GLOBAL, key, { r = r, g = g, b = b, a = a or 1 })
  end
end

local function GeneralPage()
  local args = {}
  for index, frameId in ipairs(FRAMES) do
    args["enable_" .. frameId] = Toggle(index, FRAME_NAMES[frameId], {
      get = function() return ns.Get(frameId, "enabled") end,
      set = function(_, value) ns.Set(frameId, "enabled", value) end,
    })
  end
  local lock = Global("locked")
  args.locked = Toggle(10, "EV_OPT_LOCKED", lock, { desc = Text("EV_OPT_LOCKED_DESC") })
  local pass = Global("blizzard")
  args.blizzard = Toggle(11, "EV_OPT_BLIZZARD", pass, { desc = Text("EV_OPT_BLIZZARD_DESC") })
  return { type = "group", order = 1, name = Text("EV_OPT_GENERAL"), icon = "inv_misc_bag_10_black", args = args }
end

local function AutoPage()
  local args = {
    intro = { type = "description", order = 0, name = Text("EV_OPT_AUTO_DESC") },
  }
  for index, event in ipairs(AUTO_EVENTS) do
    local accessors = Global(AUTO_KEYS[event])
    args["auto_" .. event] = Toggle(index, "EV_OPT_AUTO_" .. string.upper(event), accessors)
  end
  return { type = "group", order = 2, name = Text("EV_OPT_AUTO"), icon = "inv_misc_key_03", args = args }
end

local CELL = 1.5
local TOGGLES = "toggles"

local function FrameGroup(order, frameId)
  local function own(key)
    return Scoped(function() return frameId end, key)
  end
  local function slider(at, label, key, low, high, step, extra)
    return Range(at, label, own(key), low, high, step, Extend({ width = CELL }, extra))
  end
  local function tick(at, label, key, extra)
    return Toggle(at, label, own(key), Extend({ width = CELL, row = TOGGLES }, extra))
  end
  local args = {
    scale = slider(1, "EV_OPT_SCALE", "scale", 0.5, 2, 0.05, { isPercent = true }),
    alpha = slider(2, "EV_OPT_ALPHA", "alpha", 0.1, 1, 0.01, { isPercent = true }),
    money = tick(5, "EV_OPT_MONEY", "showMoney"),
    filters = tick(11, "EV_OPT_FILTERS", "showFilters", { desc = Text("EV_OPT_FILTERS_DESC") }),
  }
  if frameId == "guildbank" then
    local layout = own("layout")
    args.layout = {
      type = "select", order = 3, width = CELL, name = Text("EV_OPT_GUILD_LAYOUT"),
      values = function()
        return { horizontal = L.EV_LAYOUT_HORIZONTAL, vertical = L.EV_LAYOUT_VERTICAL }
      end,
      sorting = { "horizontal", "vertical" },
      get = layout.get, set = layout.set,
    }
    args.allTabs = tick(6, "EV_OPT_GUILD_ALL_TABS", "allTabs", { desc = Text("EV_OPT_GUILD_ALL_TABS_DESC") })
  else
    local function shape(at, label, key, read, low, high)
      local accessors = {
        get = function() return read(frameId) end,
        set = function(_, value) Grid.Choose(frameId, key, value) end,
      }
      return Range(at, label, accessors, low, high, 1, { width = CELL, desc = Text("EV_OPT_SHAPE_DESC") })
    end
    args.columns = shape(3, "EV_OPT_COLUMNS", "columns", Grid.Columns, Grid.LEAST, Grid.WIDEST)
    args.rows = shape(3.5, "EV_OPT_ROWS", "rows", Grid.Rows, 1, Grid.TALLEST)
    args.rows.hidden = function() return Grid.Rows(frameId) == nil end
    args.spacing = slider(4, "EV_OPT_SPACING", "spacing", -16, 36, 1)
    args.bags = tick(6, "EV_OPT_BAGS", "showBags")
    args.reverse = tick(7, "EV_OPT_REVERSE", "reverseSlots")
    args.bagBreak = tick(8, "EV_OPT_BAGBREAK", "bagBreak", {
      disabled = function() return ns.Get(frameId, "byFamily") == true end,
    })
    args.byFamily = tick(9, "EV_OPT_BY_FAMILY", "byFamily", { desc = Text("EV_OPT_BY_FAMILY_DESC") })
  end
  if frameId == "inventory" then
    args.keyring = tick(10, "EV_OPT_KEYRING", "showKeyring")
  end
  return { type = "group", inline = true, order = order, name = Text(FRAME_NAMES[frameId]), icon = FRAME_ICONS[frameId], args = args }
end

local function FramePage()
  local args = {}
  for index, frameId in ipairs(PAGE_FRAMES) do
    args[frameId] = FrameGroup(index, frameId)
  end
  return { type = "group", order = 3, name = Text("EV_OPT_FRAME"), args = args }
end

local function ColorsPage()
  local border = Global("borderAlpha")
  local args = {
    glow = Toggle(1, "EV_OPT_GLOW", Global("qualityBorder")),
    glowQuest = Toggle(2, "EV_OPT_GLOW_QUEST", Global("questBorder")),
    borderAlpha = Range(3, "EV_OPT_BORDER_ALPHA", border, 0.1, 1, 0.01, { isPercent = true }),
    glowEmpty = Toggle(4, "EV_OPT_GLOW_EMPTY", Global("emptyTexture")),
    colorSlots = Toggle(5, "EV_OPT_COLOR_SLOTS", Global("colorSlots")),
  }
  for index, entry in ipairs(COLOR_KEYS) do
    local key = entry[1]
    args[key] = {
      type = "color", order = 10 + index, name = Text(entry[2]),
      get = ColorGet(key), set = ColorSet(key),
    }
  end
  return { type = "group", order = 4, name = Text("EV_OPT_COLORS"), icon = "inv_misc_gem_variety_01", args = args }
end

function ns.RegisterOptions()
  if registered then return end
  registered = true
  ns.api:Options({
    type = "group", name = "EbonVault",
    args = {
      general = GeneralPage(),
      auto = AutoPage(),
      frame = FramePage(),
      colors = ColorsPage(),
    },
  })
end

ns.RegisterOptions()
