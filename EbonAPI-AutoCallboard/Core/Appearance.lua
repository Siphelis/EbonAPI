local Core = AutoCallboardCore

local DEFAULT = { arrowScale = 1, arrowFont = 10, arrowSkin = "sheet" }
local LIMIT = { arrowScale = {0.25, 2} }
local ARROW_FONT_SIZES = { 8, 9, 10, 11, 12, 14, 16, 18, 20 }

Core.ARROW_FONT_SIZES = ARROW_FONT_SIZES

function Core.isArrowFontSize(size)
  for _, known in ipairs(ARROW_FONT_SIZES) do
    if size == known then return true end
  end
  return false
end

function Core.copyAppearance(source)
  local result = {}
  source = type(source) == 'table' and source or {}
  for key, default in pairs(DEFAULT) do
    local given = source[key]
    local value, limit = given, LIMIT[key]
    if type(value) ~= type(default) or (limit and (value ~= value or value < limit[1] or value > limit[2])) then value = default end
    if key == 'arrowSkin' then
      value = Core.sanitizeArrowSkin(value) or default
    elseif key == 'arrowFont' then
      if not Core.isArrowFontSize(value) then value = default end
    end
    if given ~= nil and value ~= given and not (key == 'arrowSkin' and type(given) == 'string') then
      Core.repaired("STATE.REPAIRED", { field = key, setting = key, value = tostring(given) }, given)
    end
    result[key] = value
  end
  return result
end

Core.TOOLBAR_ICONS = {"builds", "callboard", "eternals", "settings", "instance", "zone", "routes", "portals"}
local TOOLBAR_HIDDEN = {eternals = true, instance = true, zone = true, routes = true}
local TOOLBAR_KNOWN = {start = true}
for _, key in ipairs(Core.TOOLBAR_ICONS) do TOOLBAR_KNOWN[key] = true end

local function placeIcons(result, list, seen)
  for _, key in ipairs(list) do
    if TOOLBAR_KNOWN[key] and key ~= "start" and not seen[key] then
      result.order[#result.order + 1], seen[key] = key, true
    end
  end
end

function Core.copyToolbar(source)
  if source ~= nil and type(source) ~= "table" then
    Core.repaired("STATE.REPAIRED", { field = "toolbar", setting = "toolbar", value = type(source) }, source)
  end
  source = type(source) == "table" and source or {}
  local result, seen = {order = {}, hidden = {}}, {}
  if source.order then
    placeIcons(result, type(source.order) == "table" and source.order or {}, seen)
    for key, hidden in pairs(type(source.hidden) == "table" and source.hidden or {}) do
      if TOOLBAR_KNOWN[key] and hidden == true then result.hidden[key] = true end
    end
  elseif #source > 0 then
    placeIcons(result, source, seen)
    local shown = {}
    for _, key in ipairs(source) do shown[key] = true end
    for key in pairs(TOOLBAR_KNOWN) do
      if not shown[key] and key ~= "portals" then result.hidden[key] = true end
    end
  else
    for key in pairs(TOOLBAR_HIDDEN) do result.hidden[key] = true end
  end
  placeIcons(result, Core.TOOLBAR_ICONS, seen)
  for key in pairs(TOOLBAR_KNOWN) do
    if not result.hidden[key] then return result end
  end
  result.hidden.start = nil
  return result
end
