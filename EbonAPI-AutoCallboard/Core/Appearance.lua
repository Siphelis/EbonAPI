local Core = AutoCallboardCore

local DEFAULT = { arrowScale = 1, arrowFont = 10, arrowSkin = "sheet", arrowSide = "Bottom" }
local LIMIT = { arrowScale = {0.25, 2} }
local ARROW_FONT_SIZES = { 8, 9, 10, 11, 12, 14, 16, 18, 20 }

Core.ARROW_FONT_SIZES = ARROW_FONT_SIZES
Core.ARROW_SIDES = { "Top", "Bottom", "Left", "Right" }
Core.ARROW_TEXT_REACH = 100
for _, side in ipairs(Core.ARROW_SIDES) do
  for _, axis in ipairs({ "X", "Y" }) do
    DEFAULT["arrow" .. side .. axis] = 0
    LIMIT["arrow" .. side .. axis] = {-Core.ARROW_TEXT_REACH, Core.ARROW_TEXT_REACH}
  end
end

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
    elseif key == 'arrowSide' then
      if not DEFAULT["arrow" .. value .. "X"] then value = default end
    end
    if given ~= nil and value ~= given and not (key == 'arrowSkin' and type(given) == 'string') then
      Core.repaired("STATE.REPAIRED", { field = key, setting = key, value = tostring(given) }, given)
    end
    result[key] = value
  end
  return result
end

local BARS = {
  full = {
    order = {"builds", "callboard", "eternals", "settings", "instance", "zone", "routes", "portals"},
    hidden = {eternals = true, instance = true, zone = true, routes = true},
  },
  compact = {
    order = {"start", "portals", "travel", "builds", "callboard", "eternals", "settings", "instance", "zone", "routes"},
    hidden = {builds = true, callboard = true, eternals = true, settings = true, instance = true, zone = true, routes = true},
  },
}
Core.BARS = BARS
for _, bar in pairs(BARS) do
  bar.placed, bar.known = {}, {start = true}
  for _, key in ipairs(bar.order) do bar.placed[key], bar.known[key] = true, true end
end

local function placeIcons(result, list, bar, seen)
  for _, key in ipairs(list) do
    if bar.placed[key] and not seen[key] then
      result.order[#result.order + 1], seen[key] = key, true
    end
  end
end

function Core.copyBar(kind, source)
  if source ~= nil and type(source) ~= "table" then
    Core.repaired("STATE.REPAIRED", { field = "toolbar", setting = "toolbar", value = type(source) }, source)
  end
  source = type(source) == "table" and source or {}
  local bar, result, seen = BARS[kind], {order = {}, hidden = {}}, {}
  if source.order then
    placeIcons(result, type(source.order) == "table" and source.order or {}, bar, seen)
    for key, hidden in pairs(type(source.hidden) == "table" and source.hidden or {}) do
      if bar.known[key] and hidden == true then result.hidden[key] = true end
    end
  elseif #source > 0 then
    placeIcons(result, source, bar, seen)
    local shown = {}
    for _, key in ipairs(source) do shown[key] = true end
    for key in pairs(bar.known) do
      if not shown[key] and key ~= "portals" then result.hidden[key] = true end
    end
  else
    for key in pairs(bar.hidden) do result.hidden[key] = true end
  end
  placeIcons(result, bar.order, bar, seen)
  for key in pairs(bar.known) do
    if not result.hidden[key] then return result end
  end
  result.hidden.start = nil
  return result
end
