EbonAPI = EbonAPI or {}
EbonAPI.Kit = {}

local Kit = EbonAPI.Kit
local Lib = EbonAPI.Lib
local Bus = EbonAPI.Bus
local DB = EbonAPI.DB
local Format = EbonAPI.Format
local Palette = EbonAPI.Palette
local Bricks = EbonAPI.Bricks
local Windows = EbonAPI.Windows
local Parameters = EbonAPI.Parameters
local Handle = EbonAPI.Handle
local Problems = EbonAPI.Problems
local L = EbonAPI.L

local type, pairs, ipairs, pcall, tostring, tonumber, setmetatable, error =
  type, pairs, ipairs, pcall, tostring, tonumber, setmetatable, error
local floor, ceil, max, min, sin, cos, atan2 =
  math.floor, math.ceil, math.max, math.min, math.sin, math.cos, math.atan2
local format, find, gsub, lower, concat, sort, sub =
  string.format, string.find, string.gsub, string.lower, table.concat, table.sort, string.sub

local S = EbonAPI.Skins.value
local paint = Palette.paint
local THEME = Palette.THEME
local WEAK = { __mode = "k" }
local MODIFIERS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true }

local KINDS = {}
local CHECKS = {}
local OWN_COLOR = {}
local elements = setmetatable({}, WEAK)
local released = setmetatable({}, WEAK)
local proxies = {}
local pending = {}
local targets = {}
local toasts = {}
local dragging = nil
local ghost = nil
local cursorAnchor = nil
local dialog = nil
local counter = 0
local arrivals = 0
local bindOwner = CreateFrame("Frame")
local relayout

Problems.declare("EbonAPI", "EBONAPI", {
  ["KIT.CALLBACK_FAILED"] = { class = "bug", key = "callback" },
})

function Kit.fail(code, err, owner, facts)
  err = tostring(err)
  EbonAPI.Log.trace("error", owner, err)

  local addon = (owner == "EbonAPI" or EbonAPI._addons[owner]) and owner or "EbonAPI"
  local problem = Problems.make(addon, code, facts, err)

  problem.where = Problems.where(err)
  problem.key = problem.where or problem.key
  problem.stack = debugstack and debugstack(2, 8, 0) or nil
  Problems.report(problem)
end

local function report(err, owner, element, name)
  if name then
    Kit.fail("EBONAPI.KIT.CALLBACK_FAILED", err, owner, { element = element, callback = name, addon = owner })
  else
    Lib.report(err, owner)
  end
end

local function trim(texture)
  local edge = S("kit.icon.trim")

  texture:SetTexCoord(edge, 1 - edge, edge, 1 - edge)
end

Kit.trim = trim

local function callback(element, name, ...)
  local fn = element.spec and element.spec[name]

  if type(fn) == "function" then
    local ok, err = pcall(fn, element, ...)

    if not ok then
      report(err, element.owner, element.kind, name)
    end
  end
end

local function evaluate(element, value)
  if type(value) == "function" then
    local ok, result = pcall(value, element)

    if not ok then
      report(result, element.owner, element.kind, "value")
      return nil
    end

    return result
  end

  return value
end

local function ask(element, fn, ...)
  local ok, result = pcall(fn, ...)

  if not ok then
    report(result, element.owner, element.kind, "callback")
    return nil
  end

  return result
end

local function reads(element, name)
  local value = element.spec[name]

  return type(value) == "function" or (value ~= nil and not element.kitDone)
end

local function source(element, name)
  if reads(element, name) then
    return evaluate(element, element.spec[name])
  end

  return nil
end

local function localized(owner, key)
  local texts = EbonAPI.Locale.get(owner)

  return texts and texts[key] or key
end

local function textOf(element)
  local spec = element.spec

  if not spec then
    return element.label and element.label:GetText() or nil
  end

  if spec.key then
    return localized(element.owner, spec.key)
  end

  local text = evaluate(element, spec.text)

  return text ~= nil and tostring(text) or nil
end

Kit.textOf = textOf

local saved
do
local store = nil
function saved(owner)
  if not DB.isAttached() then
    return nil
  end

  if not store then
    store = DB.store("EbonAPI", { account = { kit = {} } })
  end

  local kit = store.account.kit

  if type(kit) ~= "table" then
    kit = {}
    store.account.kit = kit
  end

  if type(kit[owner]) ~= "table" then
    kit[owner] = {}
  end

  return kit[owner]
end
end

Kit.evaluate = evaluate
Kit.localized = localized
Kit.saved = saved

local function inCombat()
  return InCombatLockdown ~= nil and InCombatLockdown() and true or false
end

local function afterCombat(fn)
  if inCombat() then
    pending[#pending + 1] = fn
    return false
  end

  fn()

  return true
end

Kit.afterCombat = afterCombat

function Kit.pending()
  return #pending
end

do
local Lines = {}
Lines.__index = Lines

local function lineColor(method, key, default)
  local color = THEME[key or default]

  if not color then
    error(format("EbonAPI: lines:%s expects a palette color, got %s (known: %s)", method, tostring(key),
      concat(Palette.KEYS, ", ")), 3)
  end

  return color
end

function Lines:Add(text, key, wrap)
  local color = lineColor("Add", key, "text")

  self.tooltip:AddLine(tostring(text), color[1], color[2], color[3], wrap and true or false)
end

function Lines:Pair(left, right, leftKey, rightKey)
  local a = lineColor("Pair", leftKey, "text")
  local b = lineColor("Pair", rightKey, "muted")

  self.tooltip:AddDoubleLine(tostring(left), tostring(right), a[1], a[2], a[3], b[1], b[2], b[3])
end

function Kit.lines(tooltip)
  return setmetatable({ tooltip = tooltip }, Lines)
end
end

local lines = Kit.lines(GameTooltip)

local function record(self, ...)
  for index = 1, select("#", ...) do
    self[#self + 1] = tostring((select(index, ...)))
  end
end

local recorder = { AddLine = record, AddDoubleLine = record }
local recorded = Kit.lines(recorder)

function Kit.tipText(fill, element)
  for index = #recorder, 1, -1 do
    recorder[index] = nil
  end

  pcall(fill, recorded, element)

  return concat(recorder, "\n")
end

local function tipBody(element)
  local spec = element.spec
  local body = spec.tip

  if spec.tipKey then
    local texts = EbonAPI.Locale.get(element.owner)

    body = texts and texts[spec.tipKey]

    if body == nil and not element.kitTipMissing then
      element.kitTipMissing = true
      report(format('EbonAPI: %s: tipKey "%s" is not in the texts of the addon', element.owner, spec.tipKey))
    end
  end

  return type(body) == "string" and body or nil
end

local function tipLink(element)
  local link = evaluate(element, element.spec.link)

  return type(link) == "string" and link ~= "" and link or nil
end

local function tipDef(titleOf)
  return {
    key = function(element)
      local spec = element.spec

      if not spec then return nil end

      local link = tipLink(element)

      if link then return "L" .. link end

      if spec.tip == nil and spec.tipKey == nil then return nil end

      local key = tostring(titleOf(element)) .. "\n" .. tostring(tipBody(element))

      if type(spec.tip) == "function" then
        key = key .. "\n" .. Kit.tipText(spec.tip, element)
      end

      return key
    end,
    fill = function(element, tooltip)
      local spec = element.spec
      local link = tipLink(element)

      if link then
        tooltip:SetHyperlink(link)

        return
      end

      Bricks.tipText(tooltip, titleOf(element) or "", tipBody(element))

      if type(spec.tip) == "function" then
        local ok, err = pcall(spec.tip, lines, element)

        if not ok then
          report(err, element.owner, element.kind, "tip")
        end
      end
    end,
  }
end

local TIP = tipDef(textOf)
local CARD_TIP = tipDef(function(element) return element.title:GetText() end)

local ROW_TIP = Bricks.tipOf(function(row)
  local body = row.kitRow and row.kitRow.tip

  if body then return row.cells[1] and row.cells[1]:GetText() or "", body end
end)

local function showTip(element)
  if element.spec then
    EbonAPI.Tip.show(element, TIP)
  end
end

Kit.showTip = showTip

local function click(element, mouse, anchor)
  local spec = element.spec

  if not spec or element.disabledState then
    return
  end

  local link = evaluate(element, spec.link)

  if type(link) == "string" and IsModifiedClick and IsModifiedClick("CHATLINK") and ChatEdit_InsertLink then
    ChatEdit_InsertLink(link)
    return
  end

  if mouse == "RightButton" and spec.menu then
    Kit.openMenu(element.owner, evaluate(element, spec.menu), anchor or element)
    return
  end

  callback(element, "onClick", mouse)
end

Kit.click = click

local function setBadge(element, text, color)
  if text == nil or text == false or text == "" then
    if element.kitBadge then
      element.kitBadge:Hide()
    end

    return
  end

  local badge = element.kitBadge

  if not badge then
    local size = S("kit.badge.size")

    badge = CreateFrame("Frame", nil, element)
    badge:SetWidth(size)
    badge:SetHeight(size)
    badge:SetPoint("CENTER", element, "TOPRIGHT", -floor(size / 4), -floor(size / 4))
    Bricks.level(badge, element, "kit.badge.level")
    badge.disk = badge:CreateTexture(nil, "ARTWORK")
    badge.disk:SetTexture(Bricks.media("circle"))
    badge.disk:SetAllPoints(badge)
    paint(badge.disk, "SetVertexColor", color or S("kit.badge.color"))
    badge.color = color
    badge.text = Bricks.text(badge, "small", S("kit.badge.text"))
    badge.text:SetPoint("CENTER", badge, "CENTER", 0, 0)
    element.kitBadge = badge
  elseif badge.color ~= color then
    badge.color = color
    paint(badge.disk, "SetVertexColor", color or S("kit.badge.color"))
  end

  badge.text:SetText(text == true and "" or tostring(text))
  badge:Show()
end

local common = {}

function common:Refresh()
  local spec = self.spec

  if self.kitRefresh then
    self:kitRefresh()
  end

  if spec.hidden ~= nil and not self.kitTabPage then
    local hidden = evaluate(self, spec.hidden)
    local element = self
    local function apply()
      if hidden then
        element:Hide()
      elseif not element.kitWindow then
        element:Show()
      end
    end

    if self.secure then
      afterCombat(apply)
    else
      apply()
    end
  end

  if spec.disabled ~= nil then
    self:SetDisabledState(evaluate(self, spec.disabled) and true or false)
  end

  if spec.badge ~= nil and not self.kitOwnBadge then
    setBadge(self, evaluate(self, spec.badge))
  end

  if self.kitHost and not self.kitHost.kitBusy then
    relayout(self.kitHost, true)
  end

  return self
end

function common:SetBadge(text, color)
  setBadge(self, text, color)

  return self
end

function common:Owner()
  return self.owner
end

local function adopt(element, owner, kind, spec)
  element.owner, element.kind, element.spec = owner, kind, spec

  for name, fn in pairs(common) do
    if element[name] == nil then
      element[name] = fn
    end
  end

  if not element.kitOwnTip and (spec.tip ~= nil or spec.tipKey ~= nil or spec.link ~= nil) then
    element:HookScript("OnEnter", showTip)
    element:HookScript("OnLeave", Bricks.hideTip)
  end

  if spec.width then
    element:SetWidth(spec.width)
  end

  if spec.height then
    element:SetHeight(spec.height)
  end

  if spec.point and not element.kitWindow then
    local point = spec.point

    element:ClearAllPoints()
    element:SetPoint(point[1], point[2] or element:GetParent(), point[3] or point[1], point[4] or 0, point[5] or 0)
  end

  elements[element] = true

  return element
end

Kit.adopt = adopt

function Kit.windowOf(frame)
  local at = frame

  while at do
    if at.kitWindow then
      return at
    end

    at = at.GetParent and at:GetParent() or nil
  end

  return nil
end

do
local function gridColumns(host, columns, spacing)
  local widths, offsets, index, left = {}, {}, 0, 0

  for _, child in ipairs(host.children) do
    if child:IsShown() then
      local at = index % columns

      widths[at] = max(widths[at] or 0, child:GetWidth() or 0)
      index = index + 1
    end
  end

  for at = 0, columns - 1 do
    offsets[at] = left
    left = left + (widths[at] or 0) + spacing
  end

  return offsets, widths
end

function relayout(host, upward)
  if host.kitSecure and inCombat() then
    if not host.kitQueued then
      host.kitQueued = true
      afterCombat(function()
        host.kitQueued = false
        relayout(host, upward)
      end)
    end

    return
  end

  local spec = host.spec
  local direction = host.kitDirection or "VERTICAL"
  local spacing = spec.spacing or S("kit.spacing")
  local columns = spec.columns or S("kit.columns")
  local body = host.body or host
  local wrap = spec.wrap or (spec.width and spec.width - (host.kitPad or 0) * 2) or S("kit.wrap")
  local x, y, rowHeight, width, height, column = 0, 0, 0, 0, 0, 0
  local offsets, widths

  if direction == "GRID" then
    offsets, widths = gridColumns(host, columns, spacing)
  end

  if direction ~= "NONE" then
    for _, child in ipairs(host.children) do
      if child:IsShown() then
        local w, h = child:GetWidth() or 0, child:GetHeight() or 0

        child:ClearAllPoints()

        if direction == "HORIZONTAL" then
          child:SetPoint("TOPLEFT", body, "TOPLEFT", x, 0)
          x = x + w + spacing
          width, height = x - spacing, max(height, h)
        elseif direction == "FLOW" then
          if x > 0 and x + w > wrap then
            x, y, rowHeight = 0, y + rowHeight + spacing, 0
          end

          child:SetPoint("TOPLEFT", body, "TOPLEFT", x, -y)
          x = x + w + spacing
          rowHeight = max(rowHeight, h)
          width, height = max(width, x - spacing), max(height, y + rowHeight)
        elseif direction == "GRID" then
          child:SetPoint("TOPLEFT", body, "TOPLEFT", offsets[column], -y)
          width = max(width, offsets[column] + widths[column])
          rowHeight = max(rowHeight, h)
          height = max(height, y + rowHeight)
          column = column + 1

          if column >= columns then
            column, y, rowHeight = 0, y + rowHeight + spacing, 0
          end
        else
          child:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -y)
          y = y + h + spacing
          width, height = max(width, w), y - spacing
        end
      end
    end
  end

  host.kitContentWidth, host.kitContentHeight = width, height

  if host.kitResize then
    host:kitResize(width, height)
  end

  if upward and host.kitHost then
    relayout(host.kitHost, true)
  end
end

Kit.relayout = relayout
end

local function refreshChildren(host)
  host.kitBusy = true

  for _, child in ipairs(host.children) do
    child:Refresh()
  end

  host.kitBusy = false
  relayout(host, false)
end

local CARD_BADGES = { take = true, daily = true, active = true, dailyActive = true, ready = true }
local ACTIONS = { "macro", "spell", "item" }
local ATTRIBUTE = { macro = "macrotext", spell = "spell", item = "item" }
local function frameName(kind, owner, id)
  return format("EbonAPIKit%s%d_%s_%s", kind, #owner, owner, id)
end

local function elementName(owner, spec)
  return spec.name or (spec.shortcut and frameName("S", owner, spec.shortcut)) or nil
end
local container, makeContainer, checkAction, colorProblem, checkItems, checkAttach, validate
do
local LAYOUTS = { VERTICAL = true, HORIZONTAL = true, GRID = true, FLOW = true, NONE = true }

local function holdsSecure(host)
  for _, list in ipairs({ host.children or {}, host.headButtons or {}, host.pages or {} }) do
    for _, member in pairs(list) do
      if member.secure or member.kitSecure then
        return true
      end
    end
  end

  return false
end

local function refreshSecure(host)
  local at = host

  while at do
    if at.children or at.kitWindow or at.pages then
      at.kitSecure = holdsSecure(at)
    end

    at = at.GetParent and at:GetParent() or nil
  end
end

local function release(element)
  elements[element] = nil

  if element:GetName() then
    released[element] = true
  end

  if element.spec and element.spec.shortcut then
    Kit.unbindTarget(element)
  end

  if element.kitRelease then
    element:kitRelease()
  end

  for _, child in ipairs(element.children or {}) do
    release(child)
  end

  for _, page in pairs(element.pages or {}) do
    release(page)
  end
end

container = {}

function container:Add(kind, spec)
  local element = Kit.create(self.owner, kind, self, spec)

  return element
end

function container:Clear()
  for _, child in ipairs(self.children) do
    local function remove()
      child:Hide()
      child:ClearAllPoints()
    end

    if child.secure or child.kitSecure then
      afterCombat(remove)
    else
      remove()
    end

    release(child)
    child.kitHost = nil
  end

  self.children = {}
  refreshSecure(self)
  relayout(self, true)

  return self
end

function container:Children()
  return self.children
end

function container:SetOrientation(direction)
  if not LAYOUTS[direction] then
    error(format("EbonAPI: %s: SetOrientation expects VERTICAL, HORIZONTAL, GRID, FLOW or NONE, got %s", self.owner,
      tostring(direction)), 2)
  end

  self.kitDirection = direction
  relayout(self, true)

  return self
end

function container:Layout()
  relayout(self, true)

  return self
end

function makeContainer(frame, spec, direction, pad)
  frame.children = {}
  frame.kitDirection = spec.layout or direction or "VERTICAL"
  frame.kitPad = pad

  for name, fn in pairs(container) do
    frame[name] = fn
  end

  return frame
end

local SCROLLS = { NONE = true, VERTICAL = true, HORIZONTAL = true, BOTH = true }
local SCROLLING = { bar = true, grid = true, group = true, panel = true, window = true }
local CONTAINERS = { bar = true, grid = true, group = true, panel = true, window = true }
local CLICKABLE = { button = true, secure = true, icon = true, slot = true, round = true, medal = true, picture = true, handle = true, card = true, cardHeader = true, echoTile = true, railDisc = true, emblem = true, tabs = true, itemCell = true }
local MENUS = { list = true, tree = true, table = true }
local RIGHT_MENU = { button = true, secure = true, icon = true, slot = true, round = true, handle = true, card = true, cardHeader = true, list = true, tree = true, table = true }
local NAMED = { secure = true, icon = true }
local FRAMES = { flat = true, small = true, large = true }
Kit.FRAMES = FRAMES
local ROW_SIZES = { small = true, medium = true, large = true }


local function checkScroll(owner, kind, spec, level)
  local mode = spec.scroll

  if mode == nil then
    return
  end

  if not SCROLLING[kind] then
    error(format('EbonAPI: %s: element "%s" does not scroll, it does not accept scroll', owner, kind), level + 1)
  end

  if not SCROLLS[mode] then
    error(format("EbonAPI: %s: scroll expects NONE, VERTICAL, HORIZONTAL or BOTH, got %s", owner, tostring(mode)),
      level + 1)
  end
end

local function checkNumber(owner, spec, name, level)
  local value = spec[name]

  if value ~= nil and type(value) ~= "number" then
    error(format("EbonAPI: %s: %s expects a number, got %s", owner, name, tostring(value)), level + 1)
  end
end

local function checkShape(owner, kind, spec, level)
  level = level + 1

  if kind == "button" and spec.glyph ~= nil then
    if type(spec.glyph) ~= "string" then
      error(format("EbonAPI: %s: glyph expects a string, got %s", owner, tostring(spec.glyph)), level)
    end

    if not Bricks.glyphs[spec.glyph] then
      error(format('EbonAPI: %s: unknown glyph "%s"', owner, tostring(spec.glyph)), level)
    end
  end

  if kind == "range" then
    for _, name in ipairs({ "min", "max", "step", "height" }) do
      checkNumber(owner, spec, name, level)
    end

    if spec.step ~= nil and spec.step <= 0 then
      error(format("EbonAPI: %s: step expects a number above 0, got %s", owner, tostring(spec.step)), level)
    end

    if spec.inline ~= nil and type(spec.inline) ~= "boolean" then
      error(format("EbonAPI: %s: inline expects true or false, got %s", owner, tostring(spec.inline)), level)
    end

    if (spec.min or 0) >= (spec.max or 1) then
      error(format("EbonAPI: %s: range expects min lower than max, got min %s and max %s", owner,
        tostring(spec.min or 0), tostring(spec.max or 1)), level)
    end

    if spec.bubble ~= nil and type(spec.bubble) ~= "function" then
      error(format("EbonAPI: %s: bubble expects a function, got %s", owner, tostring(spec.bubble)), level)
    end
  end

  if MENUS[kind] and spec.maxRows ~= nil then
    checkNumber(owner, spec, "maxRows", level)

    if spec.maxRows < 1 or spec.maxRows ~= floor(spec.maxRows) then
      error(format("EbonAPI: %s: maxRows expects a whole number of at least 1, got %s", owner, tostring(spec.maxRows)),
        level)
    end
  end

  if (kind == "list" or kind == "tree") then
    if spec.frame ~= nil and not (type(spec.frame) == "string" and FRAMES[lower(spec.frame)]) then
      error(format("EbonAPI: %s: frame expects flat, small or large, got %s", owner, tostring(spec.frame)), level)
    end

    if spec.size ~= nil and not (type(spec.size) == "string" and ROW_SIZES[lower(spec.size)]) then
      error(format("EbonAPI: %s: size expects small, medium or large, got %s", owner, tostring(spec.size)), level)
    end
  end

  if not CONTAINERS[kind] then
    return
  end

  for _, name in ipairs({ "spacing", "wrap", "padding", "columns" }) do
    checkNumber(owner, spec, name, level)
  end

  local columns = spec.columns

  if columns ~= nil and (columns < 1 or columns ~= floor(columns)) then
    error(format("EbonAPI: %s: columns expects a whole number of at least 1, got %s", owner, tostring(columns)), level)
  end

  if spec.layout ~= nil and not LAYOUTS[spec.layout] then
    error(format("EbonAPI: %s: layout expects VERTICAL, HORIZONTAL, GRID, FLOW or NONE, got %s", owner,
      tostring(spec.layout)), level)
  end

  if (kind == "bar" or kind == "grid") and spec.frame ~= nil
    and not (type(spec.frame) == "string" and FRAMES[lower(spec.frame)]) then
    error(format("EbonAPI: %s: frame expects flat, small or large, got %s", owner, tostring(spec.frame)), level)
  end

  if (kind == "bar" or kind == "grid") and spec.border ~= nil and not THEME[spec.border] then
    error(format("EbonAPI: %s: border expects a palette color, got %s (known: %s)", owner, tostring(spec.border),
      concat(Palette.KEYS, ", ")), level)
  end
end

local function checkTexts(owner, spec, level, ownColor)
  for _, name in ipairs({ "tip", "link" }) do
    local value = spec[name]

    if value ~= nil and type(value) ~= "string" and type(value) ~= "function" then
      error(format("EbonAPI: %s: %s expects a string or a function, got %s", owner, name, tostring(value)), level + 1)
    end
  end

  if spec.tipKey ~= nil and type(spec.tipKey) ~= "string" then
    error(format("EbonAPI: %s: tipKey expects a string, got %s", owner, tostring(spec.tipKey)), level + 1)
  end

  if not ownColor and spec.color ~= nil and not THEME[spec.color] then
    error(format("EbonAPI: %s: color expects a palette color, got %s (known: %s)", owner, tostring(spec.color),
      concat(Palette.KEYS, ", ")), level + 1)
  end
end

local function checkCallbacks(owner, spec, level)
  for name, value in pairs(spec) do
    if type(name) == "string" and (find(name, "^on%u") or name == "preClick") and type(value) ~= "function" then
      error(format("EbonAPI: %s: %s expects a function, got %s", owner, name, tostring(value)), level + 1)
    end
  end
end

local function checkHandled(owner, kind, spec, level)
  for _, name in ipairs({ "onClick", "menu", "shortcut" }) do
    local handled = CLICKABLE[kind]

    if name == "menu" then
      handled = RIGHT_MENU[kind]
    end

    if spec[name] ~= nil and not handled then
      error(format('EbonAPI: %s: element "%s" does not handle %s', owner, kind, name), level + 1)
    end
  end

  local shortcut = spec.shortcut

  if shortcut ~= nil and shortcut ~= false and (type(shortcut) ~= "string" or not find(shortcut, "^[%w_]+$")) then
    error(format("EbonAPI: %s: shortcut expects an id of letters, digits or _, got %s", owner, tostring(shortcut)),
      level + 1)
  end

  if kind == "window" and spec.disabled ~= nil then
    error(format('EbonAPI: %s: element "window" cannot be disabled', owner), level + 1)
  end
end

local function checkName(owner, spec, level)
  local name = spec.name

  if name ~= nil and (type(name) ~= "string" or not find(name, "^[%w_]+$")) then
    error(format("EbonAPI: %s: name expects a frame name of letters, digits or _, got %s", owner, tostring(name)),
      level + 1)
  end

  name = elementName(owner, spec)

  if name and _G[name] ~= nil and not released[_G[name]] then
    error(format('EbonAPI: %s: the frame name "%s" is already used', owner, name), level + 1)
  end
end

function checkAction(owner, action, level)
  if type(action) ~= "table" then
    error(format("EbonAPI: %s: SetAction expects a table with macro, spell or item, got %s", owner, type(action)),
      level + 1)
  end

  for _, name in ipairs(ACTIONS) do
    if action[name] ~= nil and type(action[name]) ~= "string" then
      error(format("EbonAPI: %s: %s expects a string, got %s", owner, name, tostring(action[name])), level + 1)
    end
  end
end

local HOVERS = { "onEnter", "onLeave" }

local function rowProblem(owner, item)
  local actions = item.actions

  if actions ~= nil then
    if type(actions) ~= "table" or #actions > 3 then
      return format("EbonAPI: %s: list item actions expects a list of 0 to 3 buttons, got %s", owner,
        type(actions) == "table" and (#actions .. " buttons") or type(actions))
    end

    for _, action in ipairs(actions) do
      if type(action) ~= "table" then
        return format("EbonAPI: %s: list item actions expects tables, got %s", owner, type(action))
      end

      if action.onClick ~= nil and type(action.onClick) ~= "function" then
        return format("EbonAPI: %s: list item action onClick expects a function, got %s", owner, type(action.onClick))
      end
    end
  end

  if item.fill ~= nil and (type(item.fill) ~= "number" or item.fill < 0 or item.fill > 1) then
    return format("EbonAPI: %s: list item fill expects a number from 0 to 1, got %s", owner, tostring(item.fill))
  end

  if item.marked ~= nil and type(item.marked) ~= "boolean" then
    return format("EbonAPI: %s: list item marked expects true or false, got %s", owner, type(item.marked))
  end

  if item.suffix ~= nil and type(item.suffix) ~= "string" and type(item.suffix) ~= "number" then
    return format("EbonAPI: %s: list item suffix expects a text or a number, got %s", owner, type(item.suffix))
  end

  for _, name in ipairs(HOVERS) do
    if item[name] ~= nil and type(item[name]) ~= "function" then
      return format("EbonAPI: %s: list item %s expects a function, got %s", owner, name, type(item[name]))
    end
  end

  if item.prefix ~= nil and type(item.prefix) ~= "string" and type(item.prefix) ~= "number" then
    return format("EbonAPI: %s: list item prefix expects a text or a number, got %s", owner, tostring(item.prefix))
  end

  if item.tag ~= nil and type(item.tag) ~= "string" and type(item.tag) ~= "number" then
    return format("EbonAPI: %s: list item tag expects a text or a number, got %s", owner, tostring(item.tag))
  end

  if item.tagColor ~= nil and not THEME[item.tagColor] then
    return format('EbonAPI: %s: list item tagColor "%s" is not a palette color (known: %s)', owner,
      tostring(item.tagColor), concat(Palette.KEYS, ", "))
  end

  local tint = item.suffixColor

  if tint ~= nil then
    local text = type(tint) == "string" and THEME[tint]
    local number = type(tint) == "table" and type(tint[1]) == "number" and type(tint[2]) == "number" and type(tint[3]) == "number"

    if not text and not (number and tint[1] >= 0 and tint[1] <= 1 and tint[2] >= 0 and tint[2] <= 1 and tint[3] >= 0 and tint[3] <= 1) then
      return format("EbonAPI: %s: list item suffixColor expects a palette color or { r, g, b } from 0 to 1, got %s", owner,
        type(tint) == "table" and "a table" or tostring(tint))
    end
  end

  return nil
end

local function isGameColor(color)
  if type(color) ~= "table" then
    return false
  end

  for _, channel in ipairs({ color.r or -1, color.g or -1, color.b or -1 }) do
    if type(channel) ~= "number" or channel < 0 or channel > 1 then
      return false
    end
  end

  return true
end

function colorProblem(owner, items)
  for _, item in ipairs(items) do
    if type(item.color) == "table" then
      if not isGameColor(item.color) then
        return format("EbonAPI: %s: list item color is not a palette color or an { r, g, b } color (r, g and b are "
          .. "numbers from 0 to 1)", owner)
      end
    elseif item.color ~= nil and not THEME[item.color] then
      return format('EbonAPI: %s: list item color "%s" is not a palette color (known: %s)', owner, tostring(item.color),
        concat(Palette.KEYS, ", "))
    end

    local problem = rowProblem(owner, item)

    if problem then
      return problem
    end

    if type(item.children) == "table" then
      problem = colorProblem(owner, item.children)

      if problem then
        return problem
      end
    end
  end

  return nil
end

function checkItems(owner, items, level)
  local problem = colorProblem(owner, items)

  if problem then
    error(problem, level + 1)
  end
end

local function checkBadge(owner, spec, level)
  local badge = spec.badge

  if badge ~= nil and type(badge) ~= "function" and not CARD_BADGES[badge] then
    error(format("EbonAPI: %s: badge expects take, daily, active, dailyActive or ready, got %s", owner,
      tostring(badge)), level + 1)
  end
end

local function checkTarget(owner, spec, level)
  if type(spec.target) ~= "string" or spec.target == "" then
    error(format("EbonAPI: %s: shortcut expects a target, the shortcut name of the element it binds, got %s", owner,
      tostring(spec.target)), level + 1)
  end
end

local SIDES = { LEFT = true, RIGHT = true }
local MARGINS = { "left", "top", "right", "bottom" }

local function isFrame(value)
  return type(value) == "table" and type(value.IsShown) == "function"
end

function checkAttach(owner, at, level)
  level = level + 1

  if type(at) ~= "table" then
    error(format("EbonAPI: %s: attach expects a table, got %s", owner, type(at)), level)
  end

  if not isFrame(at.frame) then
    error(format("EbonAPI: %s: attach.frame expects a frame, got %s", owner, type(at.frame)), level)
  end

  if at.anchor ~= nil and not isFrame(at.anchor) then
    error(format("EbonAPI: %s: attach.anchor expects a frame, got %s", owner, type(at.anchor)), level)
  end

  if at.ancestor ~= nil and at.ancestor ~= false and not isFrame(at.ancestor) then
    error(format("EbonAPI: %s: attach.ancestor expects a frame, got %s", owner, type(at.ancestor)), level)
  end

  if at.side ~= nil and not SIDES[at.side] then
    error(format("EbonAPI: %s: attach.side expects LEFT or RIGHT, got %s", owner, tostring(at.side)), level)
  end

  if at.inside ~= nil and type(at.inside) ~= "boolean" then
    error(format("EbonAPI: %s: attach.inside expects a boolean, got %s", owner, tostring(at.inside)), level)
  end

  if at.gap ~= nil and type(at.gap) ~= "number" then
    error(format("EbonAPI: %s: attach.gap expects a number, got %s", owner, tostring(at.gap)), level)
  end

  if at.insets == nil then
    return
  end

  if type(at.insets) ~= "table" then
    error(format("EbonAPI: %s: attach.insets expects a table, got %s", owner, type(at.insets)), level)
  end

  for _, name in ipairs(MARGINS) do
    local value = at.insets[name]

    if value ~= nil and type(value) ~= "number" then
      error(format("EbonAPI: %s: attach.insets.%s expects a number, got %s", owner, name, tostring(value)), level)
    end
  end
end

function validate(owner, kind, spec, level)
  level = level + 1

  if kind == "window" and spec.attach ~= nil then
    checkAttach(owner, spec.attach, level)
  end

  if kind == "window" and spec.matter ~= nil and spec.matter ~= "wood" and spec.matter ~= "portrait" then
    error(format('EbonAPI: %s: element "window" field "matter" must be "wood", "portrait" or nil', owner), level + 1)
  end

  if kind == "window" and spec.groundAlpha ~= nil then
    local ground = spec.groundAlpha

    if type(ground) ~= "function" and (type(ground) ~= "number" or ground <= 0 or ground > 1) then
      error(format('EbonAPI: %s: element "window" field "groundAlpha" must be a number above 0 and up to 1, a function or nil', owner), level + 1)
    end
  end

  if kind == "window" then
    for _, name in ipairs({ "version", "portrait" }) do
      if spec[name] ~= nil and type(spec[name]) ~= "boolean" then
        error(format('EbonAPI: %s: element "window" field "%s" must be a boolean or nil', owner, name), level + 1)
      end
    end
  end

  if kind == "window" and spec.subtitle ~= nil and type(spec.subtitle) ~= "string" and type(spec.subtitle) ~= "function" then
    error(format('EbonAPI: %s: element "window" field "subtitle" must be a string, a function or nil', owner), level + 1)
  end

  if kind == "window" and spec.search ~= nil then
    local search = spec.search

    if type(search) ~= "table" or type(search.onInput) ~= "function" or (search.get ~= nil and type(search.get) ~= "function")
      or (search.hint ~= nil and type(search.hint) ~= "string" and type(search.hint) ~= "function") then
      error(format('EbonAPI: %s: element "window" field "search" must be a table with an onInput function, an optional get function and an optional hint string or function, or nil', owner), level + 1)
    end
  end

  if (kind == "list" or kind == "tree") and type(spec.items) == "table" then
    checkItems(owner, spec.items, level)
  end

  if kind == "shortcut" then
    checkTarget(owner, spec, level)
  end

  if kind == "card" then
    checkBadge(owner, spec, level)
  end

  if CHECKS[kind] then
    CHECKS[kind](owner, spec, level)
  end

  checkScroll(owner, kind, spec, level)
  checkShape(owner, kind, spec, level)
  checkTexts(owner, spec, level, OWN_COLOR[kind])
  checkCallbacks(owner, spec, level)
  checkHandled(owner, kind, spec, level)

  if NAMED[kind] then
    checkName(owner, spec, level)
  end

  if kind == "secure" then
    checkAction(owner, spec, level)
  end
end
end

local function scrollArea(host, parent, spec)
  local mode = spec.scroll or "NONE"

  host.kitScrollMode = mode

  if mode == "NONE" then
    host.kitArea = host.body
    return host.body
  end

  local scroll = Bricks.create("scroll", parent)

  scroll:SetMode(mode)
  scroll.blocked = function()
    return host.kitSecure and inCombat()
  end
  host.body:SetParent(scroll.child)
  host.body:ClearAllPoints()
  host.body:SetPoint("TOPLEFT", scroll.child, "TOPLEFT", 0, 0)
  host.kitScroll, host.kitArea = scroll, scroll

  return scroll
end

local function scrolls(host)
  local mode = host.kitScrollMode

  return Bricks.SCROLL_VERTICAL[mode] == true, Bricks.SCROLL_HORIZONTAL[mode] == true
end

local function barRoom()
  return S("widgets.scroll.width") + S("kit.gap")
end

local function fitScroll(host, viewWidth, viewHeight, width, height)
  local scroll = host.kitScroll

  if not scroll then
    return
  end

  local vertical, horizontal = scrolls(host)
  local room = barRoom()

  scroll:SetWidth(max(1, viewWidth))
  scroll:SetHeight(max(1, viewHeight))
  scroll:SetView(max(1, viewWidth - (vertical and room or 0)), max(1, viewHeight - (horizontal and room or 0)))
  scroll:SetContentWidth(width)
  scroll:SetContentHeight(height)
end

function Kit.create(owner, kind, parent, spec, level)
  local build = KINDS[kind]

  level = level or 3

  if not build then
    error(format('EbonAPI: %s: unknown element "%s" (known: %s)', owner, tostring(kind), concat(Kit.kinds(), ", ")),
      level)
  end

  if spec == nil then
    spec = {}
  elseif type(spec) ~= "table" then
    error(format('EbonAPI: %s: element "%s" expects a table, got %s', owner, kind, type(spec)), level)
  end

  validate(owner, kind, spec, level)

  local host = parent and parent.children and parent or nil
  local frame = host and (host.body or host) or parent or UIParent
  local element = build(owner, frame, spec)

  if spec.disabled ~= nil and not element.SetDisabledState then
    element:Hide()
    error(format('EbonAPI: %s: element "%s" cannot be disabled', owner, kind), level)
  end

  adopt(element, owner, kind, spec)
  element.kitTop = host == nil

  if element.secure then
    local at = frame

    while at do
      if at.children or at.kitWindow or at.pages then
        at.kitSecure = true
      end

      at = at.GetParent and at:GetParent() or nil
    end
  end

  if spec.shortcut then
    Kit.bindTarget(element)
  end

  element:Refresh()

  if host then
    element.kitHost = host
    host.children[#host.children + 1] = element
    relayout(host, true)
  end

  return element
end

function Kit.kinds()
  local list = {}

  for name in pairs(KINDS) do
    list[#list + 1] = name
  end

  sort(list)

  return list
end

function Kit.addKind(name, build, check, ownColor)
  KINDS[name] = build
  CHECKS[name] = check
  OWN_COLOR[name] = ownColor
end

function Kit.setAction(button, action)
  return afterCombat(function()
    for _, name in ipairs(ACTIONS) do
      local text = action[name]

      if text ~= nil and text ~= "" then
        button:SetAttribute("type1", name)
        button:SetAttribute(ATTRIBUTE[name], text)
        return
      end
    end

    button:SetAttribute("type1", nil)
  end)
end

local function secureCheck(owner)
  if inCombat() then
    error(format("EbonAPI: %s: a secure element cannot be created during combat", owner), 5)
  end
end

local function secureDisabled(button)
  local show = button.SetDisabledState

  function button:SetDisabledState(disabled)
    self.kitDisabled = disabled and true or false

    if self.kitDisabledQueued then
      return
    end

    self.kitDisabledQueued = inCombat()

    afterCombat(function()
      self.kitDisabledQueued = false
      show(self, self.kitDisabled)

      if self.kitDisabled then
        self:Disable()
      else
        self:Enable()
      end
    end)
  end
end

local function sizeBody(self, width, height, outer)
  self.body:SetWidth(max(1, width))
  self.body:SetHeight(max(1, height))

  if not self.spec.width then
    self:SetWidth(outer)
  end
end

local function rangeStep(low, high, step)
  return step or ((high - low) >= 10 and 1 or 0.01)
end

local function autoWidth(button)
  if button.secure and inCombat() then
    afterCombat(function()
      autoWidth(button)
    end)
    return
  end

  button:Fit(button.spec.width or max(button.spec.minWidth or 0, button:TextWidth()))
end

local function labelFit(self)
  self:SetLabel(textOf(self) or "")
  autoWidth(self)
end

do
local function dimWhenDisabled(button)
  local show = button.SetDisabledState

  function button:SetDisabledState(disabled)
    show(self, disabled)
    self:SetAlpha(self.disabledState and S("widgets.disabledAlpha") or 1)
  end
end

KINDS.button = function(owner, parent, spec)
  local button = Bricks.create("button", parent)

  dimWhenDisabled(button)
  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button.onClick = function(self, mouse)
    click(self, mouse)
  end

  if spec.glyph then
    local texture = button:CreateTexture(nil, "OVERLAY")

    texture:SetPoint("CENTER", button, "CENTER", 0, 0)
    Bricks.glyph(texture, spec.glyph)
    Bricks.paint(texture, "SetVertexColor", "text")
    button.glyphTexture = texture

    function button:kitRefresh()
      local side = spec.height or self:GetHeight()

      if not side or side <= 0 then
        side = S("widgets.button.height")
      end

      self:SetLabel("")
      self:SetHeight(side)
      self:Fit(side)
      self.glyphTexture:SetWidth(side * 0.6)
      self.glyphTexture:SetHeight(side * 0.6)
    end

    return button
  end

  button.kitRefresh = labelFit

  return button
end
end

KINDS.secure = function(owner, parent, spec)
  secureCheck(owner)

  local button = Bricks.dressedButton(parent, "SecureActionButtonTemplate", elementName(owner, spec))

  button.secure = true
  secureDisabled(button)
  button:RegisterForClicks("AnyUp")
  button.onClick = function(self, mouse)
    click(self, mouse)
  end

  if spec.preClick then
    button:SetScript("PreClick", function(self, mouse)
      callback(self, "preClick", mouse)
    end)
  end

  Kit.setAction(button, spec)

  function button:SetAction(action)
    checkAction(owner, action, 2)
    Kit.setAction(self, action)

    return self
  end

  button.kitRefresh = labelFit

  return button
end

KINDS.toggle = function(owner, parent, spec)
  local toggle = Bricks.create("toggle", parent)

  toggle.onToggle = function(value)
    callback(toggle, "onChange", value)
  end

  if spec.tone and toggle.SetTone then
    toggle:SetTone(spec.tone)
  end

  function toggle:kitRefresh()
    local value = evaluate(self, self.spec.get)

    self:SetLabel(textOf(self) or "")

    if value ~= nil then
      self:SetValue(value)
    elseif not self.kitDone then
      self:SetValue(self.spec.value)
    end

    self.kitDone = true

    if not self.spec.width then
      self:SetWidth(self:TextWidth())
    end
  end

  return toggle
end

KINDS.range = function(owner, parent, spec)
  local range = Bricks.create("range", parent)

  range.onCommit = function(value)
    callback(range, "onChange", value)
  end

  range.onSlide = function(value)
    callback(range, "onSlide", value)
  end

  function range:kitRefresh()
    local fields = self.spec
    local low, high = fields.min or 0, fields.max or 1
    local value = evaluate(self, fields.get)

    self:SetWidth(fields.width or S("page.unit"))
    self:SetInline(fields.inline, fields.height)
    self:SetFormat(fields.format)
    self:SetBubble(fields.bubble)
    self:SetRange(low, high, rangeStep(low, high, fields.step), fields.percent)
    self:SetTitle(textOf(self) or "")

    if value ~= nil then
      self:SetValue(value)
    elseif not self.kitDone then
      self:SetValue(fields.value or low)
    end

    self.kitDone = true
  end

  return range
end

do
local function itemOf(owner, item)
  if type(item) ~= "table" then
    return { key = item, text = tostring(item) }
  end

  local key = item.value ~= nil and item.value or item.key
  local text = item.textKey and localized(owner, item.textKey) or item.text

  return { key = key, text = tostring(text ~= nil and text or key) }
end

local function itemsOf(owner, values)
  if type(values) ~= "table" then
    return {}
  end

  local list = {}

  if values[1] ~= nil then
    for index, item in ipairs(values) do
      list[index] = itemOf(owner, item)
    end

    return list
  end

  for key, text in pairs(values) do
    list[#list + 1] = itemOf(owner, { key = key, text = text })
  end

  sort(list, function(a, b)
    local left, right = lower(a.text), lower(b.text)

    if left ~= right then
      return left < right
    end

    return tostring(a.key) < tostring(b.key)
  end)

  return list
end

KINDS.select = function(owner, parent, spec)
  local box = Bricks.create("select", parent)

  box.onPick = function(key)
    callback(box, "onChange", key)
  end

  function box:kitRefresh()
    local value = evaluate(self, self.spec.get)

    self:SetWidth(self.spec.width or S("page.unit"))
    self:SetTitle(textOf(self) or "")
    self:SetItems(itemsOf(owner, evaluate(self, self.spec.values)))

    if value ~= nil then
      self:SetValue(value)
    elseif not self.kitDone then
      self:SetValue(self.spec.value)
    else
      self:SetValue(self.value)
    end

    self.kitDone = true
  end

  return box
end
end

KINDS.color = function(owner, parent, spec)
  local row = Bricks.create("color", parent)

  row.onPick = function(r, g, b, a)
    callback(row, "onChange", r, g, b, a)
  end

  function row:kitRefresh()
    local value = evaluate(self, self.spec.get)

    if value == nil and not self.kitDone then
      value = self.spec.value
    end

    self.hasAlpha = self.spec.alpha and true or false
    self:SetLabel(textOf(self) or "")

    if type(value) == "table" then
      self:SetColor(value[1], value[2], value[3], value[4])
    end

    self.kitDone = true

    if not self.spec.width then
      self:SetWidth(self:TextWidth())
    end
  end

  return row
end

KINDS.input = function(owner, parent, spec)
  local box = Bricks.create("input", parent)

  box.onCommit = function(text)
    callback(box, "onChange", text)
  end

  local hint

  if spec.hint ~= nil or spec.onInput ~= nil then
    hint = Bricks.text(box.edit, "small", "muted")
    hint:SetPoint("LEFT", box.edit, "LEFT", S("widgets.input.padding"), 0)

    box.edit:HookScript("OnTextChanged", function(edit, typed)
      if edit:GetText() == "" and (hint:GetText() or "") ~= "" then
        hint:Show()
      else
        hint:Hide()
      end

      if typed then
        callback(box, "onInput", edit:GetText())
      end
    end)
  end

  function box:kitRefresh()
    local value = evaluate(self, self.spec.get)
    local lines = self.spec.lines or 1

    if hint then
      local shown = evaluate(self, self.spec.hint)

      hint:SetText(shown ~= nil and localized(self.owner, tostring(shown)) or "")

      if self.edit:GetText() == "" and (hint:GetText() or "") ~= "" then
        hint:Show()
      else
        hint:Hide()
      end
    end

    self:SetWidth(self.spec.width or S("page.unit"))

    if self.kitLines ~= lines then
      self.kitLines = lines
      self:SetLines(self.spec.lines)
    end

    self:SetTitle(textOf(self) or "")

    if value ~= nil then
      self:SetValue(value)
    elseif not self.kitDone then
      self:SetValue(self.spec.value or "")
    end

    self.kitDone = true
  end

  return box
end

KINDS.heading = function(owner, parent, spec)
  local box = Bricks.create("heading", parent)

  function box:kitRefresh()
    self:SetWidth(self.spec.width or S("page.unit") * 2)
    self:SetLabel(textOf(self) or "")
  end

  return box
end

do
local function textKind(parent, spec, color)
  local box = Bricks.create("text", parent)

  function box:kitRefresh()
    self:SetContent(textOf(self) or "", self.spec.width or S("page.unit") * 2, self.spec.size or S("kit.text.font"),
      self.spec.color or color)

    if self.spec.height then
      self:SetHeight(self.spec.height)
    end
  end

  return box
end

KINDS.text = function(owner, parent, spec)
  return textKind(parent, spec, nil)
end

KINDS.status = function(owner, parent, spec)
  return textKind(parent, spec, "muted")
end
end

local problemViews = setmetatable({}, WEAK)

do
local function bandText(field, text, suffix, room)
  field:SetText(text .. suffix)

  local guard = 0

  while room > 0 and (field:GetStringWidth() or 0) > room and #text > 1 and guard < 40 do
    text = sub(text, 1, Lib.cutUtf8(text, 1, floor(#text * 0.85))) .. "..."
    field:SetText(text .. suffix)
    guard = guard + 1
  end
end

KINDS.band = function(owner, parent, spec)
  local band = CreateFrame("Frame", nil, parent)
  local pad = S("kit.padding")

  band:SetHeight(S("kit.band.height"))
  band.shade = band:CreateTexture(nil, "BACKGROUND")
  band.shade:SetTexture(Bricks.media("solid"))
  band.shade:SetAllPoints(band)
  paint(band.shade, "SetVertexColor", "danger")
  Palette.alpha(band.shade, S("kit.band.alpha"))
  band.text = Bricks.text(band, "small", S("kit.band.text"))
  band.text:SetPoint("LEFT", band, "LEFT", pad, 0)
  band.text:SetPoint("RIGHT", band, "RIGHT", -pad, 0)
  band.text:SetJustifyH("LEFT")
  band:EnableMouse(true)
  band.on = false
  band:Hide()
  band:SetScript("OnMouseUp", function(self)
    local latest = self.latest

    if latest then
      Problems.open(self.addonName, Problems.keyOf(latest))
    end
  end)
  band:SetScript("OnSizeChanged", function(self)
    if self.on then
      self:Refresh()
    end
  end)

  function band:kitRefresh()
    self.addonName = self.spec.addon or self.owner

    local summary = Problems.summary(self.addonName)
    local window = self.window
    local latest = summary.severe and summary.latest or nil
    local show = latest ~= nil and not (window and window.kitShaded)

    self.latest = show and latest or nil

    if show then
      local more = summary.grave - 1

      bandText(self.text, Problems.text(latest), more > 0 and format(" (+%d)", more) or "",
        (self:GetWidth() or 0) - S("kit.padding") * 2)
    end

    if show ~= self.on then
      self.on = show

      Lib.setShown(self, show)

      if self.onToggle then
        self.onToggle(show)
      end
    end
  end

  problemViews[band] = "band"

  return band
end
end

local function headBadge(frame)
  local head = frame.head
  local summary = Problems.summary(frame.owner, "badge")
  local count = summary.count
  local badge = head.kitBadge

  if count == 0 and not badge then
    return
  end

  setBadge(head, count > 0 and count or nil, summary.severe and "danger" or "caution")
  badge = head.kitBadge
  badge.count = count

  if not badge.wired then
    badge.wired = true
    badge:ClearAllPoints()

    if frame.titleCentered or S("header.controls") ~= "LEFT" then
      badge:SetPoint("LEFT", frame.title, "RIGHT", S("kit.gap"), 0)
    else
      badge:SetPoint("RIGHT", frame.title, "LEFT", -S("kit.gap"), 0)
    end

    badge:EnableMouse(true)
    badge:SetScript("OnMouseUp", function()
      Problems.open(frame.owner)
    end)
    EbonAPI.Tip.bind(badge, Bricks.tipOf(function(self)
      return self.count == 1 and L.BADGE_PROBLEM_ONE or format(L.BADGE_PROBLEMS, self.count or 0)
    end))
  end

  if frame.kitHeadSync then
    frame:kitHeadSync()
  end
end

local function padOf(spec)
  return spec.padding or (spec.frame and S("kit.padding")) or 0
end

do
local function barKind(parent, spec, direction)
  local bar = CreateFrame("Frame", nil, parent)

  if spec.frame then
    Bricks.frame(bar, lower(spec.frame), spec.color or S("kit.bar.color"), spec.border or S("kit.bar.border"))
  end

  bar.body = CreateFrame("Frame", nil, bar)
  makeContainer(bar, spec, direction, padOf(spec))

  if spec.scroll and spec.scroll ~= "NONE" then
    local pad = padOf(spec)

    scrollArea(bar, bar, spec):SetPoint("TOPLEFT", bar, "TOPLEFT", pad, -pad)
  end

  function bar:kitResize(width, height)
    local pad = padOf(self.spec)

    self.kitPad = pad

    if self.kitScroll then
      local vertical, horizontal = scrolls(self)
      local room = barRoom()
      local outer = self.spec.width
        or (horizontal and S("kit.scroll.width"))
        or (width + (vertical and room or 0) + pad * 2)
      local inner = height + (horizontal and room or 0) + pad * 2

      if vertical or self.spec.height then
        inner = max(pad * 2 + 1, self.spec.height or S("kit.scroll.height"))
      end

      sizeBody(self, width, height, outer)
      fitScroll(self, outer - pad * 2, inner - pad * 2, width, height)

      if not self.spec.height then
        self:SetHeight(inner)
      end

      return
    end

    self.body:ClearAllPoints()
    self.body:SetPoint("TOPLEFT", self, "TOPLEFT", pad, -pad)
    self.body:SetWidth(max(1, width))
    self.body:SetHeight(max(1, height))

    if not self.spec.width then
      self:SetWidth(width + pad * 2)
    end

    if not self.spec.height then
      self:SetHeight(height + pad * 2)
    end
  end

  bar.kitRefresh = refreshChildren

  return bar
end

KINDS.bar = function(owner, parent, spec)
  return barKind(parent, spec, "HORIZONTAL")
end

KINDS.grid = function(owner, parent, spec)
  return barKind(parent, spec, "GRID")
end
end

KINDS.group = function(owner, parent, spec)
  local group = Bricks.create("group", parent)
  local pad = S("widgets.group.padding")

  group:SetInnerHeight(0)
  group.kitChrome = group:GetHeight()
  group.body = CreateFrame("Frame", nil, group.box)
  makeContainer(group, spec, "VERTICAL", pad)
  scrollArea(group, group.box, spec):SetPoint("TOPLEFT", group.box, "TOPLEFT", pad, -pad)

  function group:kitResize(width, height)
    local title = self.title and (self.title:GetStringWidth() or 0) or 0
    local vertical, horizontal = scrolls(self)
    local room = barRoom()
    local outer = self.spec.width
      or (horizontal and max(S("kit.scroll.width"), title + pad))
      or max(width + (vertical and room or 0) + pad * 2, title + pad)
    local inner = height + (horizontal and room or 0) + pad * 2

    if vertical or self.spec.height then
      inner = max(pad * 2 + 1, (self.spec.height or S("kit.scroll.height")) - self.kitChrome)
    end

    sizeBody(self, width, height, outer)

    fitScroll(self, outer - pad * 2, inner - pad * 2, width, height)
    self:SetInnerHeight(inner)
  end

  function group:kitRefresh()
    self:SetLabel(textOf(self) or "")
    refreshChildren(self)
  end

  return group
end

do
local function animate(frame, target, done, wide, step)
  local duration = S("kit.animation")
  local set, get = wide and "SetWidth" or "SetHeight", wide and "GetWidth" or "GetHeight"

  frame.kitTarget = target

  if duration <= 0 then
    frame[set](frame, target)

    if step then
      step(1)
    end

    if done then
      done()
    end

    return
  end

  frame.kitFrom, frame.kitElapsed, frame.kitAnimating = frame[get](frame), 0, true
  frame:SetScript("OnUpdate", function(self, elapsed)
    self.kitElapsed = self.kitElapsed + (elapsed or 0)

    local share = min(1, self.kitElapsed / duration)

    self[set](self, self.kitFrom + (self.kitTarget - self.kitFrom) * share)

    if step then
      step(share)
    end

    if self.kitHost then
      relayout(self.kitHost, true)
    end

    if share >= 1 then
      self:SetScript("OnUpdate", nil)
      self.kitAnimating = false

      if done then
        done()
      end
    end
  end)
end

Kit.animate = animate

KINDS.panel = function(owner, parent, spec)
  local panel = CreateFrame("Frame", nil, parent)
  local spacing = S("kit.spacing")
  local head = Bricks.create("row", panel)
  local size = S("nav.tree.chevron")
  local inset = S("kit.inset")

  head:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)
  head:SetPoint("TOPRIGHT", panel, "TOPRIGHT", 0, 0)
  head.chevron = head:CreateTexture(nil, "OVERLAY")
  head.chevron:SetTexture(Bricks.media("chevron"))
  head.chevron:SetWidth(size)
  head.chevron:SetHeight(size)
  head.chevron:SetPoint("LEFT", head, "LEFT", inset, 0)
  paint(head.chevron, "SetVertexColor", "text")
  head.label:ClearAllPoints()
  head.label:SetPoint("LEFT", head, "LEFT", size + inset * 2, 0)
  head.label:SetPoint("RIGHT", head, "RIGHT", -inset, 0)
  head.label:SetJustifyH("LEFT")
  panel.head = head
  panel.body = CreateFrame("Frame", nil, panel)
  makeContainer(panel, spec, "VERTICAL", 0)
  scrollArea(panel, panel, spec):SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -spacing)
  panel.expanded = spec.expanded ~= false
  Bricks.turn(head.chevron, panel.expanded)

  if not panel.expanded then
    panel.kitArea:Hide()
  end

  head.onClick = function()
    panel:SetExpanded(not panel.expanded)
  end

  function panel:kitTargetHeight()
    return head:GetHeight() + (self.expanded and (spacing + (self.kitViewHeight or self.kitContentHeight or 0)) or 0)
  end

  function panel:kitResize(width, height)
    local vertical, horizontal = scrolls(self)
    local room = barRoom()
    local least = ceil(head.label:GetStringWidth() or 0) + size + inset * 3
    local outer = self.spec.width
      or (horizontal and max(S("kit.scroll.width"), least))
      or max(width + (vertical and room or 0), least)
    local view = height + (horizontal and room or 0)

    if vertical or self.spec.height then
      view = max(1, (self.spec.height or S("kit.scroll.height")) - head:GetHeight() - spacing)
    end

    sizeBody(self, width, height, outer)

    self.kitViewHeight = view
    fitScroll(self, outer, view, width, height)

    if self.kitAnimating then
      self.kitTarget = self:kitTargetHeight()
    else
      self:SetHeight(self:kitTargetHeight())
    end
  end

  function panel:SetExpanded(state)
    local target

    if self.kitSecure and inCombat() then
      afterCombat(function()
        panel:SetExpanded(state)
      end)
      return self
    end

    if (state and true or false) == self.expanded then
      return self
    end

    self.expanded = state and true or false
    Bricks.turn(head.chevron, self.expanded)

    if not self.expanded then
      self.kitArea:Hide()
    end

    target = self:kitTargetHeight()
    animate(self, target, function()
      if panel.expanded then
        panel.kitArea:Show()
      end

      if panel.kitHost then
        relayout(panel.kitHost, true)
      end
    end)
    callback(self, "onToggle", self.expanded)

    return self
  end

  function panel:kitRefresh()
    head:SetLabel(textOf(self) or "")
    refreshChildren(self)
  end

  return panel
end
end

KINDS.tabs = function(owner, parent, spec)
  local frame = CreateFrame("Frame", nil, parent)
  local height = S("nav.tab.height")
  local spacing = S("kit.spacing")

  frame.strip = CreateFrame("Frame", nil, frame)
  frame.strip:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
  frame.strip:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
  frame.strip:SetHeight(height)
  frame.strip:SetScript("OnShow", function()
    frame:kitLayoutTabs()
    frame:kitSize()
  end)
  frame.tabs, frame.pages, frame.order = {}, {}, {}

  function frame:kitSize()
    local page = self.current and self.pages[self.current]
    local width = max(self.kitTabsWidth or 0, page and page:GetWidth() or 0)

    if not self.spec.width then
      self:SetWidth(width)
    end

    if not self.spec.height then
      self:SetHeight(self:StripHeight() + spacing + (page and page:GetHeight() or 0))
    end

    if self.kitHost then
      relayout(self.kitHost, true)
    end
  end

  function frame:StripHeight()
    return self.kitStripHeight or height
  end

  function frame:kitLayoutTabs()
    local x, y, widest = 0, 0, 0
    local limit = self.spec.wrap == true and type(self.spec.width) == "number" and self.spec.width or nil
    local columns = type(self.spec.width) == "number" and type(self.spec.columns) == "number" and self.spec.columns >= 1 and self.spec.columns or nil
    local cell = columns and (self.spec.width - (columns - 1) * spacing) / columns
    local col = 0

    for _, id in ipairs(self.order) do
      local button = self.tabs[id]
      local page = self.pages[id]
      local hidden = evaluate(page, page.spec.hidden) and true or false
      local tab = page.kitTab
      local manual = self.spec.manual == true
      local wanted = id == self.current and not hidden and not manual

      if wanted and not page:IsShown() then
        page:Show()
      elseif not wanted and page:IsShown() then
        page:Hide()
      end

      if hidden then
        button:Hide()
      else
        button:Show()
        button:SetLabel(textOf(page) or id)
        button:SetPadding(S("page.strip.padding"))
        button:Fit()
        button:SetHeight(height)

        if columns then
          button:Fit(cell)

          if col == columns then
            widest = max(widest, x)
            x = 0
            y = y + height + S("kit.gap")
            col = 0
          end

          col = col + 1
        end

        if limit and x > 0 and x + button:GetWidth() > limit then
          widest = max(widest, x)
          x = 0
          y = y + height + S("kit.gap")
        end

        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", self.strip, "TOPLEFT", x, -y)
        local marked = evaluate(page, tab.marked) and true or false

        button:SetSelected(marked or (not manual and id == self.current))
        button:SetDisabledState(evaluate(page, tab.disabled) and true or false)
        x = x + (columns and cell + spacing or button:GetWidth() + S("kit.gap"))
      end
    end

    self.kitTabsWidth = max(widest, x)
    self.kitStripHeight = y + height
    self.strip:SetHeight(self.kitStripHeight)
  end

  function frame:AddTab(id, tabSpec)
    if type(id) ~= "string" and type(id) ~= "number" then
      error(format("EbonAPI: %s: AddTab expects an id that is a string or a number, got %s", owner, tostring(id)), 2)
    end

    if self.pages[id] then
      error(format('EbonAPI: %s: AddTab id "%s" is already used', owner, tostring(id)), 2)
    end

    local button = Bricks.create("tab", self.strip)
    local page = CreateFrame("Frame", nil, self)

    tabSpec = tabSpec or {}

    local pageSpec = {}

    for key, value in pairs(tabSpec) do
      if key ~= "disabled" and key ~= "tip" and key ~= "tipKey" then
        pageSpec[key] = value
      end
    end

    page:SetPoint("TOPLEFT", self.strip, "BOTTOMLEFT", 0, -spacing)
    makeContainer(page, pageSpec, "VERTICAL")
    page.kitTabPage = true
    page.kitTab = tabSpec
    adopt(page, owner, "page", pageSpec)
    function page:kitResize(width, contentHeight)
      if not self.spec.width then
        self:SetWidth(max(1, width))
      end

      if not self.spec.height then
        self:SetHeight(max(1, contentHeight))
      end

      frame:kitSize()
    end

    function page:kitRefresh()
      refreshChildren(self)
      frame:kitLayoutTabs()
    end

    button.onClick = function()
      if frame.spec.manual == true then
        callback(frame, "onClick", id)
      else
        frame:Select(id)
      end
    end

    if tabSpec.tip ~= nil or tabSpec.tipKey ~= nil then
      button:HookScript("OnEnter", function()
        local body = evaluate(page, tabSpec.tip)

        if tabSpec.tipKey then
          local texts = EbonAPI.Locale.get(owner)

          body = texts and texts[tabSpec.tipKey]
        end

        if type(body) == "string" and body ~= "" then
          Bricks.tip(button, textOf(page) or "", body)
        end
      end)
    end
    self.tabs[id], self.pages[id] = button, page
    self.order[#self.order + 1] = id

    if not self.current then
      self.current = id
    end

    self:kitLayoutTabs()
    self:kitSize()

    return page
  end

  function frame:Select(id)
    local page = self.pages[id]

    if not page or evaluate(page, page.spec.hidden) then
      return self
    end

    if self.kitSecure and inCombat() then
      afterCombat(function()
        frame:Select(id)
      end)
      return self
    end

    self.current = id
    self:kitLayoutTabs()
    self:kitSize()
    callback(self, "onSelect", id)

    return self
  end

  function frame:Selected()
    return self.current
  end

  function frame:kitRefresh()
    for _, page in pairs(self.pages) do
      page:Refresh()
    end

    self:kitLayoutTabs()
    self:kitSize()
  end

  return frame
end

local function flatten(frame, nodes, depth, out)
  for _, node in ipairs(nodes) do
    frame.depths[node] = depth
    out[#out + 1] = node

    if node.children and frame:kitOpen(node) then
      flatten(frame, node.children, depth + 1, out)
    end
  end

  return out
end

local function everyNode(nodes, out)
  for _, node in ipairs(nodes) do
    out[#out + 1] = node

    if node.children then
      everyNode(node.children, out)
    end
  end

  return out
end

local function lineOf(owner, item)
  return item.key and localized(owner, item.key) or tostring(item.text or "")
end

local function menuOf(element, data, row)
  if data.menu then
    return data.menu
  end

  local menu = element.spec.menu

  if type(menu) == "function" then
    return ask(element, menu, data, row)
  end

  return menu
end

local function anchorsOf(region)
  local points = { justify = region:GetJustifyH() }

  for index = 1, region:GetNumPoints() do
    points[index] = { region:GetPoint(index) }
  end

  return points
end

local function restoreAnchors(region, points)
  region:ClearAllPoints()

  for _, point in ipairs(points) do
    region:SetPoint(point[1], point[2], point[3], point[4], point[5])
  end

  region:SetJustifyH(points.justify)
end

local function listCheck(frame, row, item, rowHeight)
  local check = row.kitCheck

  if item.checked == nil then
    if check and check:IsShown() then
      check:Hide()
      restoreAnchors(row.label, row.kitLabelPoints)
    end

    return
  end

  if not check then
    row.kitLabelPoints = row.kitLabelPoints or anchorsOf(row.label)
    check = Bricks.create("toggle", row)
    check:SetLabel("")
    row.kitCheck = check
  end

  check:ClearAllPoints()
  check:SetPoint("LEFT", row, "LEFT", frame.kitTree and (S("nav.tree.chevron") + S("kit.gap")) or S("kit.inset"), 0)
  check:SetWidth(check:TextWidth())
  check:SetHeight(rowHeight)
  check:SetValue(item.checked)
  check:SetDisabledState(item.disabled and true or false)
  check.onToggle = function(value)
    frame:kitCheck(item, value)
  end
  check:Show()
  row.label:ClearAllPoints()
  row.label:SetPoint("LEFT", check, "RIGHT", 0, 0)
  row.label:SetPoint("RIGHT", row, "RIGHT", -S("kit.inset"), 0)
  row.label:SetJustifyH("LEFT")
end

local listRender

local listAffix
do
local function affixPaint(region, row, item)
  local color = item.color

  if row.selectedState then
    paint(region, "SetTextColor", "selectedText")
  elseif row.disabledState then
    paint(region, "SetTextColor", "muted")
  elseif type(color) == "table" then
    Palette.unpaint(region, "SetTextColor")
    region:SetTextColor(color.r, color.g, color.b)
  else
    paint(region, "SetTextColor", color or "text")
  end
end

local function affixRegion(row, name)
  local region = row[name]

  if not region then
    region = row:CreateFontString(nil, "OVERLAY")
    row[name] = region
  end

  Bricks.font(region, row.role or "button", row.outline or "")

  return region
end

function listAffix(row, item, column)
  local prefix = item.prefix
  local check = row.kitCheck and row.kitCheck:IsShown() and row.kitCheck or nil

  if prefix == nil then
    if row.kitPrefix then
      row.kitPrefix:Hide()
    end

    if row.kitAffixed then
      row.kitAffixed = nil

      if not check then
        restoreAnchors(row.label, row.kitLabelPoints)
      end
    end

    return
  end

  row.kitLabelPoints = row.kitLabelPoints or anchorsOf(row.label)
  row.kitAffixed = true

  local base = row.kitLabelPoints[1]
  local region = affixRegion(row, "kitPrefix")

  region:SetText(tostring(prefix))
  region:SetWidth(column)
  region:SetJustifyH("LEFT")
  region:ClearAllPoints()

  if check then
    region:SetPoint("LEFT", check, "RIGHT", 0, 0)
  else
    region:SetPoint(base[1], base[2], base[3], base[4], base[5])
  end

  affixPaint(region, row, item)
  region:Show()
  row.label:ClearAllPoints()
  row.label:SetPoint("LEFT", region, "RIGHT", S("kit.gap"), 0)
  row.label:SetPoint("RIGHT", row, "RIGHT", -S("kit.inset"), 0)
  row.label:SetJustifyH("LEFT")
end
end

local function prefixColumn(frame, items, role, outline)
  local column = 0
  local measure = frame.kitMeasure

  for _, item in ipairs(items) do
    if item.prefix ~= nil then
      if not measure then
        measure = frame:CreateFontString(nil, "OVERLAY")
        frame.kitMeasure = measure
        measure:Hide()
      end

      Bricks.font(measure, role, outline)
      measure:SetText(tostring(item.prefix))
      column = max(column, ceil(measure:GetStringWidth() or 0))
    end
  end

  return column
end

local function listFit(frame, items, rowHeight)
  local rows = min(#items, frame.spec.maxRows)

  if rows == 0 and (frame.spec.empty or frame.spec.emptyKey) then
    rows = 1
  end

  local height = rows * rowHeight + frame.kitPad * 2

  if max(frame:GetHeight() - height, height - frame:GetHeight()) < 0.5 then
    return
  end

  frame.kitSizing = true
  frame:SetHeight(height)
  frame.kitSizing = false

  if frame.kitHost then
    relayout(frame.kitHost, true)
  end
end

local function listTag(row, item, right)
  local tag = row.kitTag

  if item.tag == nil then
    if tag then
      tag:Hide()
    end

    return 0
  end

  local color = item.tagColor or S("kit.tag.color")

  if not tag then
    tag = CreateFrame("Frame", nil, row)
    Bricks.frame(tag, "small", color, color)
    tag.text = Bricks.text(tag, S("kit.tag.font"), S("kit.tag.text"))
    tag.text:SetPoint("CENTER", tag, "CENTER", 0, 0)
    row.kitTag = tag
  end

  paint(tag, "SetBackdropColor", color)
  paint(tag, "SetBackdropBorderColor", color)
  tag.text:SetText(tostring(item.tag))

  local padding = S("kit.tag.padding")
  local width = ceil(tag.text:GetStringWidth() or 0) + padding * 2

  tag:SetWidth(width)
  tag:SetHeight(ceil(tag.text:GetStringHeight() or 0) + padding)
  tag:ClearAllPoints()
  tag:SetPoint("RIGHT", row, "RIGHT", -right, 0)
  tag:Show()

  return width + S("kit.gap")
end

do
local function listFree(row)
  if row.kitRoom then
    restoreAnchors(row.label, row.kitRoom)
    row.kitRoom = nil
  end
end

local function rowBand(row, field, key, alpha)
  local band = row[field]

  if not band then
    band = row:CreateTexture(nil, "ARTWORK")
    band:SetTexture(Bricks.media("solid"))
    row[field] = band
  end

  paint(band, "SetVertexColor", S(key))
  Palette.alpha(band, S(alpha))
  band:ClearAllPoints()

  return band
end

local function hover(row, name)
  local item = row.kitItem
  local fn = item and item[name]

  if type(fn) == "function" then
    local ok, err = pcall(fn, item, row)

    if not ok then
      report(err, row.kitOwner, "list", name)
    end
  end
end

local function hoverEnter(row)
  hover(row, "onEnter")
end

local function hoverLeave(row)
  hover(row, "onLeave")
end

local function rowAction(frame, row, action, index, right, height)
  local list = row.kitActions

  if not list then
    list = {}
    row.kitActions = list
  end

  local button = list[index]

  if not button then
    button = Bricks.create("button", row)
    list[index] = button
  end

  button:SetLabel(lineOf(frame.owner, action))
  button:SetSelected(action.pressed and true or false)
  button:SetDisabledState(action.disabled and true or false)

  local width = button:Fit(max(S("kit.rows.action"), button:TextWidth()))

  button:SetHeight(min(S("kit.rows.action"), height))
  button:ClearAllPoints()
  button:SetPoint("RIGHT", row, "RIGHT", -right, 0)
  button.tipTitle = action.tip and lineOf(frame.owner, action) or nil
  button.tipBody = action.tip
  button.onClick = function(_, mouse)
    if type(action.onClick) == "function" then
      local ok, err = pcall(action.onClick, action, mouse, button)

      if not ok then
        report(err, frame.owner, "list", "action")
      end
    end

    listRender(frame)
  end
  button:Show()

  return width
end

local function listTail(frame, row, item, rowHeight, rowWidth)
  local actions = item.actions
  local count = actions and #actions or 0
  local fill = item.fill
  local gap, right = S("kit.gap"), S("kit.inset")
  local used = right

  if count > 0 then
    for index = count, 1, -1 do
      used = used + rowAction(frame, row, actions[index], index, used, rowHeight) + gap
    end
  end

  for index = count + 1, row.kitActions and #row.kitActions or 0 do
    row.kitActions[index]:Hide()
  end

  used = used + listTag(row, item, used)

  local last = item.tag ~= nil and row.kitTag or nil

  if item.suffix ~= nil and item.suffix ~= "" then
    local suffix = row.kitSuffix

    if not suffix then
      suffix = Bricks.text(row, "small", S("kit.rows.suffix"))
      suffix:SetJustifyH("RIGHT")
      row.kitSuffix = suffix
    end

    local tint = item.suffixColor

    if type(tint) == "table" then
      Palette.unpaint(suffix, "SetTextColor")
      suffix:SetTextColor(tint[1], tint[2], tint[3], 1)
    else
      paint(suffix, "SetTextColor", tint or S("kit.rows.suffix"))
    end

    suffix:SetText(tostring(item.suffix))
    suffix:ClearAllPoints()

    if last then
      suffix:SetPoint("RIGHT", last, "LEFT", -gap, 0)
    else
      suffix:SetPoint("RIGHT", row, "RIGHT", -used, 0)
    end

    suffix:Show()
    last = suffix
    used = used + suffix:GetStringWidth() + gap
  elseif row.kitSuffix then
    row.kitSuffix:Hide()
  end

  if used > right then
    local label = row.label
    local base = anchorsOf(label)
    local left = false

    for _, point in ipairs(base) do
      left = left or point[1] == "LEFT"
    end

    row.kitRoom = base
    label:ClearAllPoints()

    if left then
      for _, point in ipairs(base) do
        if point[1] == "LEFT" then
          label:SetPoint(point[1], point[2], point[3], point[4], point[5])
        end
      end
    else
      label:SetPoint("LEFT", row, "LEFT", S("kit.inset"), 0)
      label:SetJustifyH("LEFT")
    end

    if last then
      label:SetPoint("RIGHT", last, "LEFT", -gap, 0)
    else
      label:SetPoint("RIGHT", row, "RIGHT", -used, 0)
    end
  end

  if fill and fill > 0 then
    local band = rowBand(row, "kitFill", "kit.rows.fill", "kit.rows.fillAlpha")

    band:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
    band:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
    band:SetWidth(max(1, rowWidth * fill))
    band:Show()
  elseif row.kitFill then
    row.kitFill:Hide()
  end

  if item.marked then
    rowBand(row, "kitMark", "kit.rows.mark", "kit.rows.markAlpha"):SetAllPoints(row)
    row.kitMark:Show()
  elseif row.kitMark then
    row.kitMark:Hide()
  end
end

local function listIcon(row, item, selected)
  if not row.kitIcon then
    local inset = S("kit.icon.inset")

    row.kitIcon = row:CreateTexture(nil, "ARTWORK")
    row.kitIcon:SetPoint("TOPLEFT", row, "TOPLEFT", inset, -inset)
    row.kitIcon:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -inset, inset)
    trim(row.kitIcon)
    row.kitEdge = Bricks.frame(CreateFrame("Frame", nil, row), "flat", "bg", "selected")
    Palette.unpaint(row.kitEdge, "SetBackdropColor")
    row.kitEdge:SetBackdropColor(0, 0, 0, 0)
    row.kitEdge:SetAllPoints(row)
    row.kitEdge:EnableMouse(false)
  end

  row.kitIcon:SetTexture(Lib.icon(item.icon) or Bricks.media("addonIcon"))
  row.kitIcon:Show()
  row.label:Hide()
  row.kitEdge:SetFrameLevel(row:GetFrameLevel() + 1)
  Lib.setShown(row.kitEdge, selected)
  row.kitIconOnly = true
end

local function listPlain(row)
  if row.kitIconOnly then
    row.kitIcon:Hide()
    row.kitEdge:Hide()
    row.label:Show()
    row.kitIconOnly = nil
  end
end

function listRender(frame)
  if frame.kitSizing then
    return
  end

  local owner, spec = frame.owner, frame.spec
  local rows = frame.rowsPool
  local size = frame.kitSize
  local rowHeight = spec.rowHeight or (size and S("kit.rows." .. size .. ".height")) or S("kit.row")
  local indent, inset = S("kit.indent"), S("kit.inset")
  local pad = frame.kitPad
  local width = frame:GetWidth() - pad * 2 - S("widgets.scroll.width") - S("kit.gap")
  local child = frame.scroll.child
  local items = frame.visible or frame.items
  local y = 0

  if spec.maxRows then
    listFit(frame, items, rowHeight)
  end

  rows:releaseAll()

  local sample = rows:acquire(child)
  local role = size and S("kit.rows." .. size .. ".font") or sample.role or "button"
  local column = prefixColumn(frame, items, role, sample.outline or "")

  rows:releaseAll()
  frame.scroll:SetView(width, frame:GetHeight() - pad * 2)

  for _, item in ipairs(items) do
    local row = rows:acquire(child)
    local depth = frame.depths[item] or 0
    local payload = item.drag

    if payload == nil and type(spec.drag) == "function" then
      payload = ask(frame, spec.drag, item)
    end

    if size and row.role ~= role then
      row.role, row.outline = role, nil
      row:Visual()
    end

    local iconOnly = spec.iconOnly == true
    local rowWidth = iconOnly and rowHeight or width - depth * indent

    row:SetWidth(max(1, rowWidth))
    row:SetHeight(rowHeight)
    row:SetPoint("TOPLEFT", child, "TOPLEFT", iconOnly and 0 or depth * indent, -y)
    row:SetLabel(lineOf(owner, item))
    row:SetSelected(frame.selected == item)
    row:SetDisabledState(item.disabled and true or false)

    if not row.kitVisual then
      row.kitVisual = row.Visual
      row.Visual = function(self)
        local game = self.kitGame

        self.kitVisual(self)

        if game and not self.selectedState and not self.disabledState then
          Palette.unpaint(self.label, "SetTextColor")
          self.label:SetTextColor(game.r, game.g, game.b)
        end
      end
    end

    row.kitGame = type(item.color) == "table" and item.color or nil
    row:SetTextKey(type(item.color) == "string" and item.color or nil)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row.kitItem = item
    row.kitOwner = owner
    row.onEnter = item.onEnter and hoverEnter or nil
    row.onLeave = item.onLeave and hoverLeave or nil
    row.tipTitle = item.tip and (item.key and localized(owner, item.key) or item.text) or nil
    row.tipBody = item.tip
    row.onClick = function(_, mouse)
      frame:kitPick(item, mouse, row)
    end

    if iconOnly then
      listIcon(row, item, frame.selected == item)
      row.tipTitle = lineOf(owner, item)
    else
      listPlain(row)
    end

    if frame.kitTree then
      local branch = item.children ~= nil and #item.children > 0

      if not row.kitChevron then
        row.kitChevron = row:CreateTexture(nil, "OVERLAY")
        row.kitChevron:SetTexture(Bricks.media("chevron"))
        row.kitChevron:SetWidth(S("nav.tree.chevron"))
        row.kitChevron:SetHeight(S("nav.tree.chevron"))
        row.kitChevron:SetPoint("LEFT", row, "LEFT", S("kit.gap"), 0)
        paint(row.kitChevron, "SetVertexColor", "text")
        row.label:ClearAllPoints()
        row.label:SetPoint("LEFT", row, "LEFT", S("nav.tree.chevron") + S("kit.gap") + inset, 0)
        row.label:SetPoint("RIGHT", row, "RIGHT", -inset, 0)
        row.label:SetJustifyH("LEFT")
      end

      if branch then
        Bricks.turn(row.kitChevron, frame:kitOpen(item))
        row.kitChevron:Show()
      else
        row.kitChevron:Hide()
      end
    end

    listFree(row)
    listCheck(frame, row, item, rowHeight)
    listAffix(row, item, column)
    listTail(frame, row, item, rowHeight, rowWidth)

    if payload then
      row:RegisterForDrag("LeftButton")
      row:SetScript("OnDragStart", function(self)
        Kit.beginDrag(owner, payload, self)
      end)
      row:SetScript("OnDragStop", function()
        Kit.endDrag()
      end)
    else
      row:SetScript("OnDragStart", nil)
      row:SetScript("OnDragStop", nil)
    end

    y = y + rowHeight
  end

  if #items == 0 and (spec.empty or spec.emptyKey) then
    frame.emptyText:SetText(spec.emptyKey and localized(owner, spec.emptyKey) or spec.empty)
    frame.emptyText:Show()
  else
    frame.emptyText:Hide()
  end

  frame.scroll:SetContentHeight(y)
end
end

do
local function newList(owner, parent, spec, tree)
  local frame = CreateFrame("Frame", nil, parent)

  frame:SetWidth(spec.width or S("page.unit") * 2)
  frame:SetHeight(spec.height or S("kit.list"))
  frame.kitPad = 0

  if spec.frame then
    Bricks.frame(frame, lower(spec.frame), S("kit.collection.color"), S("kit.collection.border"))
    frame.kitFramed = true
    frame.kitPad = S("kit.collection.padding")
  end

  if spec.size and lower(spec.size) ~= "small" then
    frame.kitSize = lower(spec.size)
  end

  frame.scroll = Bricks.create("scroll", frame)
  frame.scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", frame.kitPad, -frame.kitPad)
  frame.scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -frame.kitPad, frame.kitPad)
  frame.rowsPool = Bricks.slotPool("row")
  frame.items = {}
  frame.nodes = {}
  frame.depths = {}
  frame.opened = setmetatable({}, WEAK)
  frame.kitTree = tree
  frame.emptyText = Bricks.text(frame, "small", "muted")
  frame.emptyText:SetPoint("TOPLEFT", frame, "TOPLEFT", S("kit.inset"), -S("kit.inset"))
  frame.emptyText:Hide()

  function frame:kitOpen(node)
    local state = self.opened[node]

    if state == nil then
      return node.expanded and true or false
    end

    return state
  end

  function frame:kitFlatten()
    self.depths = {}
    self.visible = flatten(self, self.nodes, 0, {})
  end

  function frame:kitKeep()
    local chosen = self.selected

    if chosen == nil then
      return
    end

    local lines = self.visible and everyNode(self.nodes, {}) or self.items
    local line = lineOf(owner, chosen)
    local found = nil

    for _, item in ipairs(lines) do
      if item == chosen then
        return
      end

      if found == nil and lineOf(owner, item) == line then
        found = item
      end
    end

    self.selected = found
  end

  function frame:SetItems(items)
    items = items or {}
    checkItems(owner, items, 2)
    self.items, self.visible, self.depths = items, nil, {}
    self:kitKeep()
    listRender(self)

    return self
  end

  function frame:SetNodes(nodes)
    nodes = nodes or {}
    checkItems(owner, nodes, 2)
    self.nodes = nodes
    self:kitFlatten()
    self:kitKeep()
    listRender(self)

    return self
  end

  function frame:Selected()
    return self.selected
  end

  function frame:Select(item)
    self.selected = item
    listRender(self)

    return self
  end

  function frame:kitPick(item, mouse, row)
    if item.disabled then
      return
    end

    local right = mouse == "RightButton"
    local menu = right and menuOf(self, item, row)

    if menu then
      Kit.openMenu(owner, menu)
      return
    end

    local keep = right and (item.menu or self.spec.menu or type(item.onClick) == "function")

    if self.kitTree and not keep and item.children and #item.children > 0 then
      self.opened[item] = not self:kitOpen(item)
      self:kitFlatten()
    end

    self.selected = item

    if type(item.onClick) == "function" then
      local ok, err = pcall(item.onClick, item, mouse)

      if not ok then
        report(err, owner, "list", "onClick")
      end
    end

    callback(self, "onSelect", item, mouse)
    listRender(self)
  end

  function frame:kitCheck(item, value)
    item.checked = value

    if type(item.onCheck) == "function" then
      local ok, err = pcall(item.onCheck, item, value)

      if not ok then
        report(err, self.owner, self.kind, "onCheck")
      end
    end

    callback(self, "onCheck", item, value)
  end

  function frame:kitRefresh()
    local items = source(self, "items")

    if type(items) == "table" then
      local problem = colorProblem(owner, items)

      if problem then
        report(problem, owner)
      elseif self.kitTree then
        self.nodes = items
        self:kitFlatten()
        self:kitKeep()
      else
        self.items = items
        self:kitKeep()
      end
    elseif self.visible then
      self:kitFlatten()
    end

    self.kitDone = true
    listRender(self)
  end

  frame:SetScript("OnSizeChanged", listRender)

  return frame
end

KINDS.list = function(owner, parent, spec)
  return newList(owner, parent, spec, false)
end

KINDS.tree = function(owner, parent, spec)
  return newList(owner, parent, spec, true)
end
end

local function compare(a, b)
  local na, nb = tonumber(a), tonumber(b)

  if na and nb then
    return na < nb
  end

  if na or nb then
    return na ~= nil
  end

  return lower(tostring(a or "")) < lower(tostring(b or ""))
end

local function cell(data, id)
  return data[id] ~= nil and tostring(data[id]) or ""
end

KINDS.table = function(owner, parent, spec)
  local frame = CreateFrame("Frame", nil, parent)
  local rowHeight = S("kit.table.row")
  local inset, arrow = S("kit.inset"), S("kit.table.sort")

  frame:SetWidth(spec.width or S("page.unit") * 3)
  frame:SetHeight(spec.height or S("kit.list"))
  frame.columns = spec.columns or {}
  frame.rows = {}
  frame.rowFrames = {}
  frame.openState = {}
  frame.head = CreateFrame("Frame", nil, frame)
  frame.head:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
  frame.head:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
  frame.head:SetHeight(rowHeight)
  frame.rule = frame:CreateTexture(nil, "ARTWORK")
  frame.rule:SetTexture(Bricks.media("solid"))
  frame.rule:SetHeight(1)
  frame.rule:SetPoint("TOPLEFT", frame.head, "BOTTOMLEFT", 0, 0)
  frame.rule:SetPoint("TOPRIGHT", frame.head, "BOTTOMRIGHT", 0, 0)
  paint(frame.rule, "SetVertexColor", "borderDim")
  frame.scroll = Bricks.create("scroll", frame)
  frame.scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -(rowHeight + 1))
  frame.scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
  frame.headers = {}

  for index, column in ipairs(frame.columns) do
    local header

    if column.sort == false then
      header = CreateFrame("Frame", nil, frame.head)
      header.label = Bricks.text(header, "button", "text")
      header.label:SetPoint("LEFT", header, "LEFT", inset, 0)
      header.label:SetPoint("RIGHT", header, "RIGHT", -inset, 0)
      header.label:SetJustifyH(column.align or "LEFT")
      header.sort = { Show = function() end, Hide = function() end }

      function header:SetLabel(text)
        self.label:SetText(text)
      end
    else
      header = Bricks.flatButton(frame.head)
      header.label:ClearAllPoints()
      header.label:SetPoint("LEFT", header, "LEFT", inset, 0)
      header.label:SetPoint("RIGHT", header, "RIGHT", -(arrow + inset * 2), 0)
      header.label:SetJustifyH(column.align or "LEFT")
      header.sort = header:CreateTexture(nil, "OVERLAY")
      header.sort:SetTexture(Bricks.media("chevron"))
      header.sort:SetWidth(arrow)
      header.sort:SetHeight(arrow)
      header.sort:SetPoint("RIGHT", header, "RIGHT", -inset, 0)
      paint(header.sort, "SetVertexColor", "muted")
      header.sort:Hide()
      header.onClick = function()
        frame:SortBy(column.id)
      end
    end

    frame.headers[index] = header
  end

  local function paintRow(row)
    local selected = row.kitRow ~= nil and row.kitRow == frame.selected
    local key = selected and "selectedText" or "text"

    if selected then
      paint(row.fill, "SetVertexColor", S("kit.table.selected"))
      row.fill:Show()
    elseif row.hovered then
      paint(row.fill, "SetVertexColor", S("kit.table.hover"))
      row.fill:Show()
    elseif row.kitGroup then
      paint(row.fill, "SetVertexColor", S("kit.table.group.fill"))
      row.fill:Show()
    else
      row.fill:Hide()
    end

    if row.chevron then
      paint(row.chevron, "SetVertexColor", S("kit.table.group.chevron"))
    end

    for _, label in pairs(row.cells) do
      paint(label, "SetTextColor", not selected and label.kitTint or key)
    end

    for _, bar in pairs(row.bars) do
      paint(bar.back, "SetVertexColor", S("kit.table.bar.back"))
      paint(bar.fill, "SetVertexColor", S("kit.table.bar.fill"))
    end
  end

  local function rowFrame(index)
    local row = frame.rowFrames[index]

    if row then
      return Bricks.under(row)
    end

    row = CreateFrame("Button", nil, frame.scroll.child)
    Bricks.under(row)
    row:SetHeight(rowHeight)
    row.fill = row:CreateTexture(nil, "BACKGROUND")
    row.fill:SetTexture(Bricks.media("solid"))
    row.fill:SetAllPoints(row)
    row.fill:Hide()
    row.cells = {}
    row.bars = {}
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    row:SetScript("OnEnter", function(self)
      self.hovered = true
      paintRow(self)

      EbonAPI.Tip.show(self, ROW_TIP)
    end)
    row:SetScript("OnLeave", function(self)
      self.hovered = false
      paintRow(self)
      Bricks.hideTip()
    end)
    row:SetScript("OnClick", function(self, mouse)
      local data = self.kitRow

      if not data then
        return
      end

      local menu = mouse == "RightButton" and menuOf(frame, data)

      if menu then
        Kit.openMenu(owner, menu)
        return
      end

      local activate = false

      if mouse ~= "RightButton" and frame.spec and type(frame.spec.onActivate) == "function" then
        local now = GetTime()

        if frame.lastClickRow == data and now - (frame.lastClickAt or -1) <= 0.3 then
          frame.lastClickRow = nil
          activate = true
        else
          frame.lastClickRow, frame.lastClickAt = data, now
        end
      end

      if mouse ~= "RightButton" and type(data.children) == "table" then
        frame:SetOpen(data, not frame:IsOpen(data))

        if activate then
          callback(frame, "onActivate", data, mouse)
        end

        return
      end

      frame.selected = data

      if type(data.onClick) == "function" then
        local ok, err = pcall(data.onClick, data, mouse)

        if not ok then
          report(err, owner, "list", "onClick")
        end
      end

      callback(frame, "onSelect", data, mouse)
      frame:kitDraw()

      if activate then
        callback(frame, "onActivate", data, mouse)
      end
    end)
    frame.rowFrames[index] = row

    return row
  end

  local function widths()
    local total = frame:GetWidth() - S("widgets.scroll.width") - S("kit.gap")
    local fixed, flexible = 0, 0
    local list = {}

    for _, column in ipairs(frame.columns) do
      if column.width then
        fixed = fixed + column.width
      else
        flexible = flexible + 1
      end
    end

    local share = flexible > 0 and max(S("kit.table.column"), (total - fixed) / flexible) or 0

    for index, column in ipairs(frame.columns) do
      list[index] = column.width or share
    end

    return list, total
  end

  function frame:SetRows(rows)
    self.rows = rows or {}
    self:kitKeep()
    self:kitDraw()

    return self
  end

  local function gather(list, out)
    for _, data in ipairs(list) do
      out[#out + 1] = data

      if type(data.children) == "table" then
        gather(data.children, out)
      end
    end

    return out
  end

  function frame:kitKeep()
    local chosen = self.selected

    if chosen == nil then
      return
    end

    local found = nil
    local all = gather(self.rows, {})
    local grouped = false

    for _, data in ipairs(all) do
      grouped = grouped or type(data.children) == "table"
    end

    for _, data in ipairs(all) do
      if data == chosen then
        return
      end

      if found == nil then
        local same = true

        for _, column in ipairs(self.columns) do
          same = same and cell(data, column.id) == cell(chosen, column.id)
        end

        if grouped and chosen.id ~= nil and data.id == chosen.id then
          same = true
        end

        if same then
          found = data
        end
      end
    end

    self.selected = found
  end

  function frame:SortBy(id)
    if self.sortId == id then
      self.sortDesc = not self.sortDesc
    else
      self.sortId, self.sortDesc = id, false
    end

    self:kitDraw()

    return self
  end

  function frame:Selected()
    return self.selected
  end

  local function stateKey(value)
    if type(value) == "table" and value.id ~= nil then
      return value.id
    end

    return value
  end

  function frame:IsOpen(value)
    local state = self.openState[stateKey(value)]

    if state ~= nil then
      return state
    end

    if type(value) == "table" then
      return value.open == true
    end

    for _, data in ipairs(gather(self.rows, {})) do
      if data.id ~= nil and data.id == value then
        return data.open == true
      end
    end

    return false
  end

  function frame:SetOpen(value, open)
    self.openState[stateKey(value)] = open and true or false
    self:kitDraw()

    return self
  end

  local function arrange(self, source, out, depths, depth, pinned)
    local list, order, tail = {}, {}, nil

    for index, row in ipairs(source) do
      list[index] = row
      order[row] = order[row] or index
    end

    if pinned and #list > 0 then
      tail = list[#list]
      list[#list] = nil
    end

    if self.sortId then
      local id, descending = self.sortId, self.sortDesc

      sort(list, function(a, b)
        local left, right = a[id], b[id]

        if descending then
          left, right = right, left
        end

        if compare(left, right) then
          return true
        end

        if compare(right, left) then
          return false
        end

        return order[a] < order[b]
      end)
    end

    if tail then
      list[#list + 1] = tail
    end

    for _, row in ipairs(list) do
      out[#out + 1] = row
      depths[row] = depth

      if type(row.children) == "table" then
        depths.grouped = true

        if self:IsOpen(row) then
          arrange(self, row.children, out, depths, depth + 1, false)
        end
      end
    end

    return out, depths
  end

  function frame:Sorted()
    return (arrange(self, self.rows, {}, {}, 0, spec.pinned == "last"))
  end

  function frame:kitDraw()
    local sizes, total = widths()
    local x = 0

    for index, column in ipairs(self.columns) do
      local header = self.headers[index]

      header:SetWidth(sizes[index])
      header:SetHeight(rowHeight)
      header:ClearAllPoints()
      header:SetPoint("TOPLEFT", self.head, "TOPLEFT", x, 0)
      header:SetLabel(column.key and localized(owner, column.key) or tostring(column.text or column.id or ""))

      if self.sortId == column.id then
        Bricks.turn(header.sort, self.sortDesc and "DOWN" or "UP")
        header.sort:Show()
      else
        header.sort:Hide()
      end

      x = x + sizes[index]
    end

    local rows, depths = arrange(self, self.rows, {}, {}, 0, spec.pinned == "last")
    local y = 0
    local grouped = depths.grouped
    local step = S("kit.table.indent")

    self.scroll:SetView(total, self:GetHeight() - rowHeight - 1)

    for index, data in ipairs(rows) do
      local row = rowFrame(index)
      local cx = 0

      row:SetWidth(total)
      row:ClearAllPoints()
      row:SetPoint("TOPLEFT", self.scroll.child, "TOPLEFT", 0, -y)
      row.kitRow = data
      row.kitDepth = depths[data]
      row.kitGroup = type(data.children) == "table"

      local shift = depths[data] * step + (grouped and arrow + inset or 0)

      if row.kitGroup then
        if not row.chevron then
          row.chevron = row:CreateTexture(nil, "OVERLAY")
          row.chevron:SetTexture(Bricks.media("chevron"))
          row.chevron:SetWidth(arrow)
          row.chevron:SetHeight(arrow)
        end

        row.chevron:ClearAllPoints()
        row.chevron:SetPoint("LEFT", row, "LEFT", inset + depths[data] * step, 0)
        Bricks.turn(row.chevron, self:IsOpen(data) and "DOWN" or "RIGHT")
        row.chevron:Show()
      elseif row.chevron then
        row.chevron:Hide()
      end

      for column, spec2 in ipairs(self.columns) do
        local label = row.cells[column]

        if not label then
          label = Bricks.text(row, "small", "text")
          row.cells[column] = label
        end

        label:ClearAllPoints()
        local offset = column == 1 and shift or 0

        label:SetPoint("LEFT", row, "LEFT", cx + inset + offset, 0)
        label:SetWidth(max(1, sizes[column] - inset * 2 - offset))
        label:SetJustifyH(spec2.align or "LEFT")
        label:SetText(cell(data, spec2.id))
        label.kitTint = nil

        if type(spec2.color) == "function" then
          local ok, tint = pcall(spec2.color, data)

          if ok and type(tint) == "string" then
            label.kitTint = tint
          elseif not ok then
            report(tint, owner, "table", "color")
          end
        end

        if spec2.bar then
          local bar = row.bars[column]

          if not bar then
            bar = {}
            bar.back = row:CreateTexture(nil, "ARTWORK")
            bar.back:SetTexture(Bricks.media("solid"))
            bar.fill = row:CreateTexture(nil, "OVERLAY")
            bar.fill:SetTexture(Bricks.media("solid"))
            row.bars[column] = bar
          end

          local inner = max(1, sizes[column] - inset * 2 - offset)
          local share = max(0, min(1, tonumber(data[spec2.bar]) or 0))
          local height = S("kit.table.bar.height")

          bar.back:ClearAllPoints()
          bar.back:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", cx + inset + offset, inset)
          bar.back:SetWidth(inner)
          bar.back:SetHeight(height)
          bar.fill:ClearAllPoints()
          bar.fill:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", cx + inset + offset, inset)
          bar.fill:SetHeight(height)
          bar.back:Show()

          if share * inner < 1 then
            bar.fill:Hide()
          else
            bar.fill:SetWidth(share * inner)
            bar.fill:Show()
          end
        end

        cx = cx + sizes[column]
      end

      paintRow(row)
      row:Show()
      y = y + rowHeight
    end

    for index = #rows + 1, #self.rowFrames do
      local row = self.rowFrames[index]

      if row.hovered then
        row.hovered = false
        Bricks.hideTip()
      end

      row:Hide()
      row.kitRow = nil
      row.kitGroup = false
    end

    self.scroll:SetContentHeight(y)
  end

  function frame:kitRefresh()
    local rows = source(self, "rows")

    if type(rows) == "table" then
      self.rows = rows
      self:kitKeep()
    end

    self.kitDone = true
    self:kitDraw()
  end

  frame:SetScript("OnSizeChanged", function(self)
    self:kitDraw()
  end)

  return frame
end

do
local function skinBar(bar)
  Bricks.frame(bar, "flat", S("kit.progress.background"), S("kit.progress.border"))

  if not bar.text then
    bar.text = Bricks.text(bar, "small", "text")
    bar.text:SetPoint("CENTER", bar, "CENTER", 0, 0)
  end

  bar.text:Show()
end

local function rememberBar(bar, fill, regions)
  local origin = { hidden = {}, points = {} }

  for _, region in ipairs(regions) do
    if region ~= fill and region.GetObjectType and region:GetObjectType() == "Texture" then
      origin.hidden[#origin.hidden + 1] = { region, region:GetAlpha(), region:IsShown() }
    end
  end

  origin.texture = fill and fill:GetTexture()
  origin.color = fill and { fill:GetVertexColor() } or {}

  for i = 1, bar:GetNumPoints() do
    origin.points[i] = { bar:GetPoint(i) }
  end

  origin.width, origin.height = bar:GetWidth(), bar:GetHeight()

  return origin
end

local function dressBar(bar)
  local fill = bar:GetStatusBarTexture()
  local regions = { bar:GetRegions() }
  local origin = rememberBar(bar, fill, regions)

  bar.kitOrigin = origin

  for _, item in ipairs(origin.hidden) do
    item[1]:Hide()
  end

  bar:SetStatusBarTexture(Bricks.media("solid"))
  fill = bar:GetStatusBarTexture()
  paint(fill, "SetVertexColor", S("kit.progress.color"))
  skinBar(bar)
  bar.kitNative = true

  origin.setValue = rawget(bar, "SetValue")
  origin.setRange = rawget(bar, "SetMinMaxValues")

  local baseValue, baseRange = bar.SetValue, bar.SetMinMaxValues

  function bar:SetMinMaxValues(low, high)
    baseRange(self, low, high)

    if self.kitNative then
      self:kitDraw()
    end
  end

  function bar:SetValue(value, maximum)
    if maximum ~= nil then
      baseRange(self, 0, tonumber(maximum) or 1)
    end

    baseValue(self, value)

    if self.kitNative then
      self:kitDraw()
    end
  end

  if not bar.kitHooked then
    bar.kitHooked = true

    bar:HookScript("OnSizeChanged", function()
      if bar.kitNative then
        bar:kitDraw()
      end
    end)
  end

  function bar:Undress()
    local origin = self.kitOrigin

    if not origin then
      return self
    end

    self.kitOrigin = nil
    self.kitNative = false
    self.SetValue = origin.setValue
    self.SetMinMaxValues = origin.setRange

    local current = self:GetStatusBarTexture()

    if current then
      Palette.unpaint(current, "SetVertexColor")
    end

    if origin.texture then
      self:SetStatusBarTexture(origin.texture)
    end

    current = self:GetStatusBarTexture()

    if current and origin.color[1] then
      current:SetVertexColor(origin.color[1], origin.color[2], origin.color[3], origin.color[4])
    end

    for _, item in ipairs(origin.hidden) do
      item[1]:SetAlpha(item[2])

      if item[3] then
        item[1]:Show()
      end
    end

    Bricks.unframe(self)

    if self.text then
      Palette.unpaint(self.text, "SetTextColor")
      self.text:Hide()
    end

    if #origin.points > 0 then
      self:ClearAllPoints()

      for _, point in ipairs(origin.points) do
        self:SetPoint(point[1], point[2], point[3], point[4], point[5])
      end
    end

    self:SetWidth(origin.width)
    self:SetHeight(origin.height)

    return self
  end
end

KINDS.progress = function(owner, parent, spec)
  local native = spec.bar
  local bar = native or CreateFrame("Frame", nil, parent)
  local edge = S("border.size")

  if native then
    if not native.kitNative then
      dressBar(native)
    end

    bar.value, bar.max = bar:GetValue(), select(2, bar:GetMinMaxValues())
  else
    bar:SetWidth(spec.width or S("page.unit"))
    bar:SetHeight(spec.height or S("kit.progress.height"))
    skinBar(bar)
    bar.fill = bar:CreateTexture(nil, "ARTWORK")
    bar.fill:SetTexture(Bricks.media("solid"))
    bar.fill:SetPoint("TOPLEFT", bar, "TOPLEFT", edge, -edge)
    bar.fill:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", edge, edge)
    paint(bar.fill, "SetVertexColor", spec.color or S("kit.progress.color"))
    bar.value, bar.max = 0, 1

    function bar:SetValue(value, maximum)
      self.value = tonumber(value) or 0

      if maximum ~= nil then
        self.max = tonumber(maximum) or self.max
      end

      self:kitDraw()

      return self
    end
  end

  function bar:kitDraw()
    if not self.kitNative and not self.fill then
      return
    end

    if self.kitNative then
      local high = select(2, self:GetMinMaxValues())
      local value = self:GetValue()

      self.value, self.max = value, high
      self.text:SetText(textOf(self) or (high and high > 0 and (Format.number(floor(value)) .. " / " .. Format.number(floor(high))) or ""))

      return
    end

    local inner = max(0, self:GetWidth() - edge * 2)
    local share = self.max > 0 and max(0, min(1, self.value / self.max)) or 0

    if share * inner < 1 then
      self.fill:Hide()
    else
      self.fill:SetWidth(share * inner)
      self.fill:Show()
    end

    self.text:SetText(textOf(self) or "")
  end

  function bar:kitRefresh()
    local value, maximum = source(self, "value"), source(self, "max")

    if self.kitNative then
      if maximum ~= nil then
        self:SetMinMaxValues(0, tonumber(maximum) or 1)
      end

      if value ~= nil then
        self:SetValue(tonumber(value) or 0)
      end
    else
      if value ~= nil then
        self.value = tonumber(value) or 0
      end

      if maximum ~= nil then
        self.max = tonumber(maximum) or self.max
      end
    end

    self.kitDone = true
    self:kitDraw()
  end

  if not native then
    bar:SetScript("OnSizeChanged", function(self)
      self:kitDraw()
    end)
  end

  return bar
end
end

KINDS.portrait = function(owner, parent, spec)
  local frame = CreateFrame("Frame", nil, parent)
  local inset = spec.inset or 0
  local ringInset = spec.ringInset or 0

  frame.round = spec.round ~= false
  frame:SetWidth(spec.size or S("kit.icon.size"))
  frame:SetHeight(spec.size or S("kit.icon.size"))
  frame.disc = frame:CreateTexture(nil, "BACKGROUND")
  frame.disc:SetTexture(Bricks.media("circle"))
  frame.icon = frame:CreateTexture(nil, "ARTWORK")
  frame.icon:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -inset)
  frame.icon:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -inset, inset)
  frame.ring = frame.disc
  frame.disc:SetPoint("TOPLEFT", frame.icon, "TOPLEFT", -ringInset, ringInset)
  frame.disc:SetPoint("BOTTOMRIGHT", frame.icon, "BOTTOMRIGHT", ringInset, -ringInset)

  function frame:SetRing(key)
    self.ringKey = key

    if key == nil then
      self.disc:Hide()
    else
      paint(self.disc, "SetVertexColor", key)
      self.disc:Show()
    end

    return self
  end

  function frame:SetIcon(path)
    self.path = path

    if path == nil then
      self.icon:Hide()

      return self
    end

    if self.round then
      self.icon:SetTexCoord(0, 1, 0, 1)

      if type(SetPortraitToTexture) == "function" then
        pcall(SetPortraitToTexture, self.icon, path)
      else
        self.icon:SetTexture(path)
      end
    else
      self.icon:SetTexture(path)
      trim(self.icon)
    end

    self.icon:SetAlpha(1)
    self.icon:Show()

    return self
  end

  function frame:SetSize(size)
    self:SetWidth(size)
    self:SetHeight(size)

    return self
  end

  function frame:SetGameRing(on)
    if on and Bricks.gameArt("art.game") then
      self.gameRing = self.gameRing or self:CreateTexture(nil, "OVERLAY")
      Bricks.gameRing(self.gameRing, self.icon, self:GetWidth() - 2 * inset)
      self.gameRing:Show()
    elseif self.gameRing then
      self.gameRing:Hide()
    end

    return self
  end

  frame:EnableMouse(false)
  frame:SetRing(spec.ring)
  frame:SetIcon(spec.icon)

  return frame
end

KINDS.timer = function(owner, parent, spec)
  local box = Bricks.create("text", parent)

  counter = counter + 1
  box.kitTicker = "EbonAPI.kit.timer." .. counter

  function box:kitShow(remaining)
    local label = textOf(self)
    local duration = Format.duration(ceil(remaining))

    if label and find(label, "%s", 1, true) then
      label = gsub(label, "%%([s%%])", function(mark)
        return mark == "s" and duration or "%"
      end)
    elseif label then
      label = label .. " " .. duration
    end

    self:SetContent(label or duration, self.spec.width or S("page.unit"), self.spec.size or S("kit.timer.font"), self.spec.color)
  end

  function box:Remaining()
    return self.endsAt and max(0, self.endsAt - GetTime()) or 0
  end

  function box:Stop()
    Bus.untick(self.kitTicker)
    self.endsAt, self.onDone = nil, nil

    return self
  end

  function box:kitRelease()
    self:Stop()
  end

  function box:kitTick()
    local remaining = self:Remaining()

    self:kitShow(remaining)

    if self.endsAt and remaining <= 0 then
      local done = self.onDone

      self:Stop()

      if type(done) == "function" then
        local ok, err = pcall(done, self)

        if not ok then
          report(err, self.owner, self.kind, "onDone")
        end
      end

      callback(self, "onDone")
    end
  end

  function box:Start(seconds, onDone)
    self.endsAt = GetTime() + (tonumber(seconds) or 0)
    self.onDone = onDone or self.onDone
    Bus.tick(self.kitTicker, S("kit.timer.every"), function()
      box:kitTick()
    end)
    self:kitTick()

    return self
  end

  function box:kitRefresh()
    self:kitShow(self:Remaining())
  end

  return box
end

KINDS.chart = function(owner, parent, spec)
  local frame = CreateFrame("Frame", nil, parent)

  frame:SetWidth(spec.width or S("page.unit") * 2)
  frame:SetHeight(spec.height or S("kit.chart.height"))
  Bricks.frame(frame, "flat", S("kit.chart.background"), S("kit.chart.border"))
  frame.bars = {}
  frame.values = {}
  frame.cols = {}
  frame.columns = nil

  function frame:SetValues(values)
    self.values = values or {}
    self.columns = nil
    self:kitDraw()

    return self
  end

  function frame:SetColumns(columns)
    self.columns = columns or {}
    self:kitDraw()

    return self
  end

  function frame:kitDrawColumns()
    local columns = self.columns
    local count = #columns
    local inset, gap = S("border.size") + 1, S("kit.gap")
    local line = S("kit.chart.line")
    local width, height = self:GetWidth() - inset * 2, self:GetHeight() - inset * 2
    local track = max(1, height - line * 2)
    local colWidth = count > 0 and max(1, (width - gap * (count - 1)) / count) or 0

    for _, bar in ipairs(self.bars) do
      bar:Hide()
    end

    for index, column in ipairs(columns) do
      local cell = self.cols[index]

      if not cell then
        cell = {
          track = self:CreateTexture(nil, "BACKGROUND"),
          bar = self:CreateTexture(nil, "ARTWORK"),
          label = Bricks.text(self, S("kit.chart.font"), S("kit.chart.label")),
          value = Bricks.text(self, S("kit.chart.font"), S("kit.chart.value")),
        }
        cell.track:SetTexture(Bricks.media("solid"))
        cell.bar:SetTexture(Bricks.media("solid"))
        self.cols[index] = cell
      end

      local left = inset + (index - 1) * (colWidth + gap)
      local ceiling = tonumber(column.ceiling) or 0
      local value = tonumber(column.value) or 0
      local ratio = ceiling > 0 and min(1, max(0, value / ceiling)) or 0

      paint(cell.track, "SetVertexColor", S("kit.chart.column"))
      cell.track:ClearAllPoints()
      cell.track:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", left, inset + line)
      cell.track:SetWidth(colWidth)
      cell.track:SetHeight(track)
      cell.track:Show()

      paint(cell.bar, "SetVertexColor", column.color or self.spec.color or S("kit.chart.color"))
      cell.bar:ClearAllPoints()
      cell.bar:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", left, inset + line)
      cell.bar:SetWidth(colWidth)
      cell.bar:SetHeight(ratio > 0 and max(1, track * ratio) or 0)
      if ratio > 0 then
        cell.bar:Show()
      else
        cell.bar:Hide()
      end

      cell.label:ClearAllPoints()
      cell.label:SetPoint("BOTTOM", self, "BOTTOMLEFT", left + colWidth / 2, inset)
      cell.label:SetText(tostring(column.label or ""))
      cell.label:Show()

      cell.value:ClearAllPoints()
      cell.value:SetPoint("TOP", self, "TOPLEFT", left + colWidth / 2, -inset)
      cell.value:SetText(tostring(column.text ~= nil and column.text or column.value or ""))
      cell.value:Show()
    end

    for index = count + 1, #self.cols do
      local cell = self.cols[index]

      cell.track:Hide()
      cell.bar:Hide()
      cell.label:Hide()
      cell.value:Hide()
    end
  end

  function frame:kitDraw()
    if self.columns then
      return self:kitDrawColumns()
    end

    for _, cell in ipairs(self.cols) do
      cell.track:Hide()
      cell.bar:Hide()
      cell.label:Hide()
      cell.value:Hide()
    end

    local values = self.values
    local count = #values
    local inset, gap = S("border.size") + 1, S("kit.gap")
    local width, height = self:GetWidth() - inset * 2, self:GetHeight() - inset * 2
    local top = 0

    for _, value in ipairs(values) do
      top = max(top, tonumber(value) or 0)
    end

    local barWidth = count > 0 and max(1, (width - gap * (count - 1)) / count) or 0

    for index, value in ipairs(values) do
      local bar = self.bars[index]

      if not bar then
        bar = self:CreateTexture(nil, "ARTWORK")
        bar:SetTexture(Bricks.media("solid"))
        paint(bar, "SetVertexColor", self.spec.color or S("kit.chart.color"))
        self.bars[index] = bar
      end

      bar:ClearAllPoints()
      bar:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT", inset + (index - 1) * (barWidth + gap), inset)
      bar:SetWidth(barWidth)
      bar:SetHeight(top > 0 and max(1, height * (tonumber(value) or 0) / top) or 1)
      bar:Show()
    end

    for index = count + 1, #self.bars do
      self.bars[index]:Hide()
    end
  end

  function frame:kitRefresh()
    local columns = source(self, "columns")
    local values = source(self, "values")

    if type(columns) == "table" then
      self.columns = columns
    elseif type(values) == "table" then
      self.values = values
      self.columns = nil
    end

    self.kitDone = true
    self:kitDraw()
  end

  frame:SetScript("OnSizeChanged", function(self)
    self:kitDraw()
  end)

  return frame
end

Kit.glow = {}

do
  local Glow = Kit.glow
  local FADE = 0.5
  local fading = {}
  local clock

  local function newGlow(cell)
    local glow = CreateFrame("Frame", nil, cell)
    local light = glow:CreateTexture(nil, "OVERLAY")

    glow:Hide()
    glow:SetAllPoints(cell)
    glow:SetScript("OnHide", function() glow:SetAlpha(0) end)
    light:SetAllPoints(glow)
    light:SetTexture("Interface\\Buttons\\ButtonHilight-Square")
    light:SetBlendMode("ADD")

    return glow
  end

  local function fade(dt)
    for glow, left in pairs(fading) do
      left = left - dt

      if left > 0 then
        fading[glow] = left
        glow:SetAlpha(left / FADE)
      else
        fading[glow] = nil
        glow:Hide()
      end
    end

    if not next(fading) then clock:Hide() end
  end

  function Glow.on(cell)
    cell.glow = cell.glow or newGlow(cell)
    fading[cell.glow] = nil
    cell.glow:SetAlpha(1)
    cell.glow:Show()
  end

  function Glow.off(cell)
    local glow = cell.glow

    if not glow or not glow:IsShown() then return end

    if Parameters.animating() then
      clock = clock or EbonAPI.LivingPage.kit.clock(UIParent, fade, 0, "glow")
      fading[glow] = fading[glow] or FADE
      clock:Show()
    else
      glow:Hide()
    end
  end
end

local BADGE = 14

KINDS.icon = function(owner, parent, spec)
  local secure = spec.macro ~= nil or spec.spell ~= nil or spec.item ~= nil
  local size = spec.size or S("kit.icon.size")
  local inset = S("kit.icon.inset")

  if secure then
    secureCheck(owner)
  end

  local button = CreateFrame("Button", elementName(owner, spec), parent, secure and "SecureActionButtonTemplate" or nil)

  button:SetWidth(size)
  button:SetHeight(size)
  Bricks.frame(button, "small", S("kit.icon.color"), S("kit.icon.border"))
  button.icon = button:CreateTexture(nil, "ARTWORK")
  button.icon:SetPoint("TOPLEFT", button, "TOPLEFT", inset, -inset)
  button.icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -inset, inset)
  trim(button.icon)
  button.kitOwnBadge = true
  button.cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
  button.cooldown:SetAllPoints(button.icon)
  button.cooldown:Hide()
  button.count = Bricks.text(button, "small", "text")
  button.count:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -inset, inset)
  button:RegisterForClicks("AnyUp")

  local function border(self)
    local hovered = self.hovered and not self.quality and not spec.glow

    paint(self, "SetBackdropBorderColor",
      hovered and S("kit.icon.hover") or (self.checkedState and S("kit.icon.checked") or S("kit.icon.border")))

    local edge = self.qualityEdge

    if edge then
      if self.quality and not self.checkedState then
        edge:Show()
      else
        edge:Hide()
      end
    end
  end

  function button:SetQuality(quality)
    self.quality = type(quality) == "number" and quality or nil

    if self.quality then
      if not self.qualityEdge then
        self.qualityEdge = CreateFrame("Frame", nil, self)
        self.qualityEdge:SetAllPoints(self)
        self.qualityEdge:SetBackdrop({ edgeFile = Bricks.media("solid"), edgeSize = S("border.size") })
      end

      local r, g, b = GetItemQualityColor(self.quality)

      self.qualityEdge:SetBackdropBorderColor(r, g, b, 1)
    end

    border(self)
  end

  button:SetScript("OnEnter", function(self)
    self.hovered = true

    if spec.glow then Kit.glow.on(self) else border(self) end
  end)
  button:SetScript("OnLeave", function(self)
    self.hovered = false

    if spec.glow then Kit.glow.off(self) else border(self) end
  end)

  if secure then
    button.secure = true
    button:SetScript("PostClick", function(self, mouse)
      click(self, mouse)
    end)

    if spec.preClick then
      button:SetScript("PreClick", function(self, mouse)
        callback(self, "preClick", mouse)
      end)
    end

    Kit.setAction(button, spec)
  else
    button:SetScript("OnClick", function(self, mouse)
      click(self, mouse)
    end)
  end

  function button:SetDisabledState(disabled)
    self.disabledState = disabled and true or false
    self.icon:SetDesaturated(self.disabledState)

    if self.badge then
      self.badge:SetDesaturated(self.disabledState)
    end

    self:SetAlpha(self.disabledState and S("widgets.disabledAlpha") or 1)
  end

  function button:SetBadge(path)
    if type(path) == "string" then
      if not self.badge then
        self.badge = self:CreateTexture(nil, "OVERLAY")
        self.badge:SetWidth(BADGE)
        self.badge:SetHeight(BADGE)
        self.badge:SetPoint("TOPLEFT", self.icon, "TOPLEFT", 0, 0)
      end

      self.badge:SetTexture(path)
      trim(self.badge)
      self.badge:SetDesaturated(self.disabledState and true or false)
      self.badge:Show()
    elseif self.badge then
      self.badge:Hide()
    end

    return self
  end

  if secure then
    secureDisabled(button)
  end

  function button:SetCooldown(start, duration)
    if start and duration and duration > 0 then
      self.cooldown:SetCooldown(start, duration)
      self.cooldown:Show()
    else
      self.cooldown:Hide()
    end

    return self
  end

  function button:SetCheckedState(state)
    self.checkedState = state and true or false
    border(self)

    return self
  end

  function button:SetAction(action)
    if not self.secure then
      error(format('EbonAPI: %s: element "icon" is not secure, give it macro, spell or item to accept SetAction', owner),
        2)
    end

    checkAction(owner, action, 2)
    Kit.setAction(self, action)

    return self
  end

  function button:kitRefresh()
    local count = evaluate(self, self.spec.count)

    self.icon:SetTexture(Lib.icon(evaluate(self, self.spec.icon)) or Bricks.media("addonIcon"))
    self.count:SetText(count ~= nil and (type(count) == "number" and Format.number(count) or tostring(count)) or "")

    if reads(self, "badge") then
      self:SetBadge(evaluate(self, self.spec.badge))
    end

    if reads(self, "checked") then
      self:SetCheckedState(evaluate(self, self.spec.checked))
    end

    if reads(self, "cooldown") then
      local cooldown = evaluate(self, self.spec.cooldown)

      if type(cooldown) == "table" then
        self:SetCooldown(cooldown[1], cooldown[2])
      else
        self:SetCooldown()
      end
    end

    if self.quality then
      border(self)
    end

    self.kitDone = true
  end

  return button
end

KINDS.slot = function(owner, parent, spec)
  local slot = Bricks.create("row", parent)
  local height = spec.height or S("kit.slot")
  local inset = S("kit.inset")

  slot:SetWidth(spec.width or S("page.unit"))
  slot:SetHeight(height)
  slot:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  slot:RegisterForDrag("LeftButton")
  slot.onClick = function(self, mouse)
    click(self, mouse)
  end

  slot:SetScript("OnDragStart", function(self)
    local payload = evaluate(self, self.spec.drag)

    if payload then
      Kit.beginDrag(owner, payload, self)
    end
  end)
  slot:SetScript("OnDragStop", function()
    Kit.endDrag()
  end)
  slot:SetScript("OnReceiveDrag", function(self)
    Kit.receive(self)
  end)

  function slot:kitRefresh()
    self:SetLabel(textOf(self) or "")

    if self.spec.icon ~= nil and not self.icon then
      self.icon = self:CreateTexture(nil, "ARTWORK")
      self.icon:SetWidth(height - inset)
      self.icon:SetHeight(height - inset)
      self.icon:SetPoint("LEFT", self, "LEFT", floor(inset / 2), 0)
      trim(self.icon)
      self.label:ClearAllPoints()
      self.label:SetPoint("LEFT", self.icon, "RIGHT", inset, 0)
      self.label:SetPoint("RIGHT", self, "RIGHT", -inset, 0)
      self.label:SetJustifyH("LEFT")
    end

    if self.icon then
      self.icon:SetTexture(Lib.icon(evaluate(self, self.spec.icon)) or Bricks.media("addonIcon"))
    end
  end

  return slot
end

local function cardBox(element, onToggle)
  local box = Bricks.create("toggle", element)

  box:SetLabel("")
  box.kitSize = { box:TextWidth(), box:GetHeight() }
  box.kitSquare = box.box and { box.box:GetWidth(), box.box:GetHeight() }
  box:SetWidth(box.kitSize[1])
  box:ClearAllPoints()
  box:SetPoint("RIGHT", element, "RIGHT", -6, 0)
  box.onToggle = onToggle
  box:HookScript("OnEnter", function()
    local enter = element:GetScript("OnEnter")

    if enter then
      enter(element)
    end
  end)
  box:HookScript("OnLeave", function()
    local leave = element:GetScript("OnLeave")

    if leave then
      leave(element)
    end
  end)
  element.kitBox = box

  return box
end

local function fitBox(element)
  local box = element.kitBox
  local room = element:GetHeight()

  if not box or room <= 0 then
    return
  end

  local width, height = box.kitSize[1], box.kitSize[2]
  local square = box.kitSquare

  if square and box.box then
    local side, tall = square[1], square[2]

    if tall > room then
      side, tall = side * room / tall, room
    end

    box.box:SetWidth(side)
    box.box:SetHeight(tall)
    width = width - square[1] + side
  end

  box:SetWidth(width)
  box:SetHeight(height > room and room or height)
end

local function draggable(element, owner)
  element:RegisterForDrag("LeftButton")
  element:SetScript("OnDragStart", function(self)
    local payload = not self.disabledState and evaluate(self, self.spec.drag)

    if payload then
      self.kitDragged = true
      Kit.beginDrag(owner, payload, self)
    end
  end)
  element:SetScript("OnDragStop", function()
    Kit.endDrag()
  end)
end

local function setChecked(self, checked)
  if self.kitBox then self.kitBox:SetValue(checked and true or false) end
  return self
end

KINDS.card = function(owner, parent, spec)
  local card = CreateFrame("Button", nil, parent)

  card:SetWidth(spec.width or S("page.unit") * 2)
  card:SetHeight(spec.height or S("board.row.height"))
  card:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  card.icon = card:CreateTexture(nil, "BORDER")
  card.title = card:CreateFontString(nil, "OVERLAY")
  card.sub = card:CreateFontString(nil, "OVERLAY")

  for _, text in ipairs({ card.title, card.sub }) do
    text:SetJustifyH("LEFT")

    if text.SetWordWrap then
      text:SetWordWrap(false)
    end
  end

  card.kitOwnTip, card.kitOwnBadge = true, true
  card.look = Bricks.create("card", card)

  local function draw(self)
    self.look:SetState(self.hovered and not self.disabledState, self.selectedState)
  end

  card:SetScript("OnEnter", function(self)
    self.hovered = true
    draw(self)
    EbonAPI.Tip.show(self, CARD_TIP)
  end)
  card:SetScript("OnLeave", function(self)
    self.hovered = false
    draw(self)
    Bricks.hideTip()
  end)
  card:SetScript("OnClick", function(self, mouse)
    click(self, mouse)
  end)
  draggable(card, owner)

  function card:SetSelected(selected)
    self.selectedState = selected and true or false
    draw(self)

    return self
  end

  card.SetChecked = setChecked

  function card:SetDisabledState(disabled)
    self.disabledState = disabled and true or false
    self.icon:SetDesaturated(self.disabledState)
    self:SetAlpha(self.disabledState and S("widgets.disabledAlpha") or 1)

    if self.kitBox then
      self.kitBox:SetDisabledState(self.disabledState)
    end

    draw(self)
  end

  function card:kitRefresh()
    local fields = self.spec
    local icon = Lib.icon(evaluate(self, fields.icon)) or Bricks.media("addonIcon")
    local round = evaluate(self, fields.round) and true or false
    local badge = evaluate(self, fields.badge)
    local title, sub = evaluate(self, fields.title), evaluate(self, fields.sub)

    if icon ~= self.kitIcon or round ~= self.kitRound then
      self.kitIcon, self.kitRound = icon, round

      if round then
        self.icon:SetTexCoord(0, 1, 0, 1)
        SetPortraitToTexture(self.icon, icon)
      else
        self.icon:SetTexture(icon)
        trim(self.icon)
      end

      self.look:SetRound(round)
    end

    self.look:SetBadge(CARD_BADGES[badge] and badge or nil)
    self.title:SetText(title ~= nil and tostring(title) or (textOf(self) or ""))
    self.sub:SetText(sub ~= nil and tostring(sub) or "")

    if fields.checked ~= nil and not self.kitBox then
      cardBox(self, function(value)
        callback(self, "onCheck", value)
      end)
    end

    if self.kitBox then
      fitBox(self)
      self.look:SetInset(self.kitBox:GetWidth() + 12)
    end

    if self.kitBox and reads(self, "checked") then
      self.kitBox:SetValue(evaluate(self, fields.checked) and true or false)
    end

    if reads(self, "selected") then
      self.selectedState = evaluate(self, fields.selected) and true or false
    end

    self.kitDone = true
    draw(self)
  end

  return card
end

do
local HEADER_INSET = 4

local function headerChevron(header, open)
  local chevron = header.kitChevron
  local left = HEADER_INSET

  if open ~= nil then
    local size = S("nav.tree.chevron")

    if not chevron then
      chevron = header:CreateTexture(nil, "OVERLAY")
      chevron:SetTexture(Bricks.media("chevron"))
      header.kitChevron = chevron
    end

    chevron:SetWidth(size)
    chevron:SetHeight(size)
    chevron:ClearAllPoints()
    chevron:SetPoint("RIGHT", header.text, "LEFT", -S("kit.gap"), 0)
    paint(chevron, "SetVertexColor", S("board.header.color"))
    Bricks.turn(chevron, open and true or false)
    chevron:Show()
    left = HEADER_INSET + size + S("kit.gap")
  elseif chevron then
    chevron:Hide()
  end

  if header.kitLeft ~= left then
    header.kitLeft = left
    header.text:ClearAllPoints()
    header.text:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", left, 3)
  end
end

KINDS.cardHeader = function(owner, parent, spec)
  local header = CreateFrame("Button", nil, parent)

  header:SetWidth(spec.width or S("page.unit") * 2)
  header:SetHeight(spec.height or S("board.header.height"))
  header:EnableMouse(false)
  header.text = header:CreateFontString(nil, "OVERLAY")
  header.text:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", HEADER_INSET, 3)
  header.kitLeft = HEADER_INSET
  header.look = Bricks.create("cardHeader", header)

  if spec.drag ~= nil or spec.onDrop ~= nil then
    header:EnableMouse(true)
    draggable(header, owner)
  end

  if spec.onClick ~= nil or spec.menu ~= nil then
    header:EnableMouse(true)
    header:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    header:SetScript("OnMouseDown", function(self)
      self.kitDragged = false
    end)
    header:SetScript("OnClick", function(self, mouse)
      if self.kitDragged then
        self.kitDragged = false
        return
      end

      click(self, mouse)
    end)
  end

  header.SetChecked = setChecked

  function header:SetDisabledState(disabled)
    self.disabledState = disabled and true or false

    if self.kitBox then
      self.kitBox:SetDisabledState(self.disabledState)
    end
  end

  function header:kitRefresh()
    local fields = self.spec

    local open = nil

    if fields.open ~= nil then
      open = evaluate(self, fields.open) and true or false
    end

    self.text:SetText(textOf(self) or "")
    headerChevron(self, open)

    if fields.checked ~= nil and not self.kitBox then
      cardBox(self, function(value)
        callback(self, "onCheck", value)
      end)
      self.kitBox:SetPoint("RIGHT", self, "RIGHT", -4, 0)
    end

    if self.kitBox and reads(self, "checked") then
      self.kitBox:SetValue(evaluate(self, fields.checked) and true or false)
    end

    local count = evaluate(self, fields.count)
    local inset = 4

    count = count ~= nil and (type(count) == "number" and Format.number(count) or tostring(count)) or ""

    if count ~= "" and not self.kitCount then
      self.kitCount = Bricks.text(self, "small", "muted")
    end

    if self.kitBox then
      fitBox(self)
      inset = self.kitBox:GetWidth() + 8
    end

    if self.kitCount then
      self.kitCount:ClearAllPoints()
      self.kitCount:SetPoint("RIGHT", self, "RIGHT", -inset, 0)
      self.kitCount:SetText(count)

      if count == "" then
        self.kitCount:Hide()
      else
        self.kitCount:Show()
        inset = inset + ceil(self.kitCount:GetStringWidth() or 0) + 4
      end
    end

    self.look:SetInset(inset)
    self.kitDone = true
  end

  return header
end
end

KINDS.handle = function(owner, parent, spec)
  local size = spec.size or S("kit.handle")
  local handle = CreateFrame("Button", nil, parent)

  handle:SetWidth(size)
  handle:SetHeight(size)
  handle.dot = handle:CreateTexture(nil, "ARTWORK")
  handle.dot:SetTexture(Bricks.media("circle"))
  handle.dot:SetAllPoints(handle)
  paint(handle.dot, "SetVertexColor", S("kit.dot.color"))
  handle:RegisterForDrag("LeftButton")
  handle:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  handle:SetScript("OnEnter", function(self)
    paint(self.dot, "SetVertexColor", S("kit.dot.hover"))
  end)
  handle:SetScript("OnLeave", function(self)
    paint(self.dot, "SetVertexColor", S("kit.dot.color"))
  end)
  handle:SetScript("OnDragStart", function(self)
    local window = Kit.windowOf(self)

    if window and window.spec.move ~= "NONE" and not Parameters.value(nil, "locked")
      and not (window.kitSecure and inCombat()) then
      window:StartMoving()
      self.kitMoving = window
    end
  end)
  handle:SetScript("OnDragStop", function(self)
    local window = self.kitMoving

    self.kitMoving = nil

    if window then
      window:StopMovingOrSizing()

      if window.onMoved then
        ask(window, window.onMoved, window)
      end
    end
  end)
  handle:SetScript("OnClick", function(self, mouse)
    click(self, mouse)
  end)

  return handle
end

KINDS.shortcut = function(owner, parent, spec)
  local button = Bricks.create("button", parent)

  button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  button:EnableKeyboard(false)
  button.onClick = function(self, mouse)
    if mouse == "RightButton" then
      self.waiting = false
      self:EnableKeyboard(false)
      Kit.setShortcut(owner, self.spec.target, nil)
    else
      self.waiting = true
      self:EnableKeyboard(true)
    end

    self:Refresh()
  end
  button:SetScript("OnKeyDown", function(self, key)
    if not self.waiting or MODIFIERS[key] then
      return
    end

    self.waiting = false
    self:EnableKeyboard(false)

    if key ~= "ESCAPE" then
      local combo = (IsAltKeyDown and IsAltKeyDown() and "ALT-" or "")
        .. (IsControlKeyDown and IsControlKeyDown() and "CTRL-" or "")
        .. (IsShiftKeyDown and IsShiftKeyDown() and "SHIFT-" or "") .. key

      Kit.setShortcut(owner, self.spec.target, combo)
    end

    self:Refresh()
  end)
  button:HookScript("OnHide", function(self)
    self.waiting = false
    self:EnableKeyboard(false)
  end)

  function button:kitRefresh()
    local key = Kit.shortcut(owner, self.spec.target)
    local shown = L.UI_SHORTCUT_NONE
    local label = textOf(self)

    if self.waiting then
      shown = L.UI_SHORTCUT_WAIT
    elseif key then
      shown = GetBindingText and GetBindingText(key, "KEY_") or key
    end

    self:SetLabel(label and format(L.UI_SHORTCUT_LINE, label, shown) or shown)
    self.tipTitle, self.tipBody = label or shown, L.UI_SHORTCUT_TIP
    autoWidth(self)
  end

  return button
end

local function rotate(texture, angle)
  local c, s = cos(angle), sin(angle)

  local function corner(u, v)
    return 0.5 + u * c - v * s, 0.5 + u * s + v * c
  end

  local ulx, uly = corner(-0.5, -0.5)
  local llx, lly = corner(-0.5, 0.5)
  local urx, ury = corner(0.5, -0.5)
  local lrx, lry = corner(0.5, 0.5)

  texture:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
end

Kit.rotate = rotate

KINDS.arrow = function(owner, parent, spec)
  local size = spec.size or S("kit.pointer")
  local frame = CreateFrame("Frame", nil, parent)

  frame:SetWidth(size)
  frame:SetHeight(size)
  frame.pointer = frame:CreateTexture(nil, "ARTWORK")
  frame.pointer:SetTexture(Bricks.media("pointer"))
  frame.pointer:SetAllPoints(frame)
  frame.pointer:Hide()
  paint(frame.pointer, "SetVertexColor", spec.color or "heading")
  frame.text = Bricks.text(frame, "small", "text")
  frame.text:SetPoint("TOP", frame, "BOTTOM", 0, -S("kit.gap"))
  frame.kitElapsed = 0

  function frame:kitAim()
    if self.fixed then
      self.angle = self.fixed
      rotate(self.pointer, self.fixed)
      return
    end

    if not self.targetX then
      self.pointer:Hide()
      return
    end

    if not GetPlayerMapPosition or not GetPlayerFacing then
      return
    end

    local px, py = GetPlayerMapPosition("player")

    if not px or (px == 0 and py == 0) then
      self.pointer:Hide()
      return
    end

    self.angle = atan2(-(self.targetX - px), -(self.targetY - py)) - (GetPlayerFacing() or 0)
    self.pointer:Show()
    rotate(self.pointer, self.angle)
  end

  function frame:SetTarget(x, y)
    self.targetX, self.targetY, self.fixed = x, y, nil
    self:kitAim()

    return self
  end

  function frame:SetAngle(angle)
    self.fixed, self.targetX, self.targetY = angle, nil, nil
    self.pointer:Show()
    self:kitAim()

    return self
  end

  function frame:ClearTarget()
    self.targetX, self.targetY, self.fixed = nil, nil, nil
    self.pointer:Hide()

    return self
  end

  frame:SetScript("OnUpdate", function(self, elapsed)
    self.kitElapsed = self.kitElapsed + (elapsed or 0)

    if self.kitElapsed >= S("kit.aim.every") then
      self.kitElapsed = 0
      self:kitAim()
    end
  end)

  function frame:kitRefresh()
    self.text:SetText(textOf(self) or "")
  end

  return frame
end

KINDS.model = function(owner, parent, spec)
  local model = CreateFrame(spec.dress and "DressUpModel" or "PlayerModel", nil, parent)

  model:SetWidth(spec.width or S("kit.model.width"))
  model:SetHeight(spec.height or S("kit.model.height"))
  model.kitFacing, model.kitZoom = 0, 0
  model:EnableMouse(true)
  model:EnableMouseWheel(true)
  model:SetScript("OnMouseDown", function(self, button)
    self.kitDrag = GetCursorPosition()
    self.kitButton = button or "LeftButton"
  end)
  model:SetScript("OnMouseUp", function(self)
    self.kitDrag = nil
  end)
  model:SetScript("OnUpdate", function(self)
    if self.kitDrag and IsMouseButtonDown ~= nil and not IsMouseButtonDown(self.kitButton) then
      self.kitDrag = nil
    end

    if self.kitDrag then
      local x = GetCursorPosition()

      self.kitFacing = self.kitFacing + (x - self.kitDrag) * S("kit.model.turn")
      self.kitDrag = x
      self:SetFacing(self.kitFacing)
    end
  end)
  model:SetScript("OnMouseWheel", function(self, delta)
    self.kitZoom = max(S("kit.model.zoom.min"), min(S("kit.model.zoom.max"), self.kitZoom + delta * S("kit.model.zoom.step")))
    self:SetPosition(self.kitZoom, 0, 0)
  end)

  function model:kitRefresh()
    local unit = evaluate(self, self.spec.unit)
    local creature = evaluate(self, self.spec.creature)
    local path = evaluate(self, self.spec.model)

    if unit and self.SetUnit then
      self:SetUnit(unit)
    end

    if creature and self.SetCreature then
      self:SetCreature(creature)
    end

    if path then
      self:SetModel(path)
    end

    self:SetFacing(self.kitFacing)
    self:SetPosition(self.kitZoom, 0, 0)
  end

  return model
end

local function canMove(frame)
  local mode = frame.spec and frame.spec.move or "ALWAYS"

  if frame.kitAttach or mode == "NONE" or mode == "HANDLE" or Parameters.value(nil, "locked") then
    return false
  end

  if frame.kitSecure and inCombat() then
    return false
  end

  if mode == "SHIFT" then
    return IsShiftKeyDown ~= nil and IsShiftKeyDown() and true or false
  end

  return true
end

Kit.canMove = canMove

local function deferred(window)
  return window.kitSecure or window.spec.combat == "HIDE"
end

local function settle(window, shown)
  window.kitWant = shown

  if window.kitSettling then
    return
  end

  window.kitSettling = true
  afterCombat(function()
    local want = window.kitWant

    window.kitSettling, window.kitWant, window.kitCombatShown = nil, nil, nil

    Lib.setShown(window, want)
  end)
end

local attachTo

do
local followers = setmetatable({}, WEAK)

local function fold(window)
  window.kitFolding = true
  window:Hide()
  window.kitFolding = nil
end

local function follow(window, host)
  local members = followers[host]

  if not members then
    members = setmetatable({}, WEAK)
    followers[host] = members
    host:HookScript("OnShow", function()
      for member in pairs(members) do
        if member.kitMeant and not member:IsShown() then
          member:Show()
        end
      end
    end)
    host:HookScript("OnHide", function()
      for member in pairs(members) do
        if member:IsShown() then
          fold(member)
        end
      end
    end)
  end

  members[window] = true
end

local function track(window)
  window.kitTracked = true
  window:HookScript("OnShow", function(self)
    local at = self.kitAttach

    if at and not self.kitFolding then
      self.kitMeant = true

      if not at.frame:IsShown() then
        fold(self)
      end
    end
  end)
  window:HookScript("OnHide", function(self)
    if self.kitAttach and not self.kitFolding and not self:IsShown() then
      self.kitMeant = false
    end
  end)
end

local function relevel(frame, level)
  local children = { frame:GetChildren() }
  local base, offsets = frame:GetFrameLevel(), {}

  for index, child in ipairs(children) do
    offsets[index] = child:GetFrameLevel() - base
  end

  frame:SetFrameLevel(level)

  for index, child in ipairs(children) do
    relevel(child, level + offsets[index])
  end
end

Kit.relevel = relevel

local function contentHeight(frame)
  local base, top = frame:GetFrameLevel(), 0
  local function walk(parent)
    for _, child in ipairs({ parent:GetChildren() }) do
      top = max(top, child:GetFrameLevel() - base)
      walk(child)
    end
  end

  walk(frame)

  return top
end

local function followedLevel(ancestor)
  local level = ancestor:GetFrameLevel() + S("kit.followLevel")

  if S("kit.followAbove") then
    level = level + contentHeight(ancestor)
  end

  return level
end

local function hostOf(frame)
  local top = frame

  while top:GetParent() and top:GetParent() ~= UIParent do
    top = top:GetParent()
  end

  if top:IsMovable() then
    return top
  end

  return frame
end

local function unblock(window)
  local held = window.kitBlock

  if not held then
    return
  end

  window.kitBlock = nil
  held.host:SetClampRectInsets(unpack(held.insets))
  held.host:SetClampedToScreen(held.hostClamped)
  window:SetClampedToScreen(held.windowClamped)
end

local function block(window, at)
  local host = hostOf(at.frame)
  local held = window.kitBlock

  if held and held.host ~= host then
    unblock(window)
    held = nil
  end

  if not held then
    local left, right, top, bottom = host:GetClampRectInsets()

    held = {
      host = host,
      insets = { left, right, top, bottom },
      hostClamped = host:IsClampedToScreen() and true or false,
      windowClamped = window:IsClampedToScreen() and true or false,
    }
    window.kitBlock = held
    host:SetClampedToScreen(true)
    window:SetClampedToScreen(false)
  end

  local push = (window:GetWidth() or 0) + (at.gap or 0)
  local left, right, top, bottom = unpack(held.insets)

  if at.side == "RIGHT" then
    right = right + push
  else
    left = left - push
  end

  host:SetClampRectInsets(left, right, top, bottom)
end

local function holdHooks(window)
  if window.kitBlockHooked then
    return
  end

  window.kitBlockHooked = true
  window:HookScript("OnSizeChanged", function(self)
    local at = self.kitAttach

    if self.kitBlock and at and not at.inside then
      block(self, at)
    end
  end)
  window:HookScript("OnShow", function(self)
    local at = self.kitAttach

    if at and not at.inside then
      block(self, at)
    end
  end)
  window:HookScript("OnHide", function(self)
    unblock(self)
  end)
end

local function lay(window, at)
  local host = at.frame
  local right = at.side == "RIGHT"
  local side = right and "RIGHT" or "LEFT"
  local anchor, edge, x, top, bottom

  window:ClearAllPoints()

  if at.inside then
    local insets = at.insets or {}

    anchor, edge = at.anchor or host, side
    x = right and 0 - (insets.right or 0) or (insets.left or 0)
    top, bottom = 0 - (insets.top or 0), insets.bottom or 0
    window:SetParent(host)
    local base = at.ancestor or host

    window:SetFrameStrata(base:GetFrameStrata())
    relevel(window, base:GetFrameLevel() + (at.ancestor and S("kit.followLevelInside") or S("kit.followLevelBase")))
    window.kitRaised = true
    window.kitFollowed = base:GetFrameLevel()

    if not window.kitInsideHooked then
      window.kitInsideHooked = true
      window:HookScript("OnUpdate", function(self)
        local current = self.kitAttach
        local host = current and current.inside and not current.ancestor and current.frame

        if host and not (self.kitSecure and inCombat()) and (host:GetFrameStrata() ~= self:GetFrameStrata() or host:GetFrameLevel() ~= self.kitFollowed) then
          self.kitFollowed = host:GetFrameLevel()
          self:SetFrameStrata(host:GetFrameStrata())
          relevel(self, host:GetFrameLevel() + S("kit.followLevelBase"))
        end
      end)
    end
  else
    anchor, edge = host, right and "LEFT" or "RIGHT"
    x = right and (at.gap or 0) or 0 - (at.gap or 0)
    top, bottom = 0, 0
    window:SetParent(UIParent)

    if at.ancestor then
      window:SetFrameStrata(at.ancestor:GetFrameStrata())
      relevel(window, followedLevel(at.ancestor))
      window.kitRaised = true
      window.kitFollowed = at.ancestor:GetFrameLevel()

      if not window.kitFollowHooked then
        window.kitFollowHooked = true
        window:HookScript("OnUpdate", function(self)
          local current = self.kitAttach
          local ancestor = current and current.ancestor

          if ancestor and not current.inside and not (self.kitSecure and inCombat()) and (ancestor:GetFrameLevel() ~= self.kitFollowed
            or ancestor:GetFrameStrata() ~= self:GetFrameStrata()) then
            self.kitFollowed = ancestor:GetFrameLevel()
            self:SetFrameStrata(ancestor:GetFrameStrata())
            relevel(self, followedLevel(ancestor))
          end
        end)
      end
    else
      window:SetFrameStrata("DIALOG")

      if window.kitRaised then
        window.kitRaised = nil
        relevel(window, UIParent:GetFrameLevel() + S("kit.releaseLevel"))
      end
    end
  end

  if at.inside then
    unblock(window)
  else
    holdHooks(window)

    if window:IsShown() then
      block(window, at)
    else
      unblock(window)
    end
  end

  window:SetPoint("TOP" .. edge, anchor, "TOP" .. side, x, top)
  window:SetPoint("BOTTOM" .. edge, anchor, "BOTTOM" .. side, x, bottom)
end

function attachTo(window, at)
  local old = window.kitAttach and window.kitAttach.frame

  if old and old ~= at.frame then
    followers[old][window] = nil
  end

  window.kitAttach = at

  if not window.kitTracked then
    track(window)
  end

  follow(window, at.frame)
  lay(window, at)
  Bricks.reshadow(window)

  if window.kitMeant == nil then
    window.kitMeant = window:IsShown() and true or false
  end

  if not at.frame:IsShown() then
    if window:IsShown() then
      fold(window)
    end
  elseif window.kitMeant and not window:IsShown() then
    window:Show()
  end
end
end

function Kit.window(owner, id, spec)
  local key = "addon:" .. owner .. ":" .. id
  local existing = Windows.get(key)

  if existing and existing.kitWindow then
    return existing
  end

  local header = spec.header ~= false
  local escape = spec.escape

  if escape == nil then
    escape = header
  end

  local frame = Windows.create(key, escape and frameName("W", owner, id) or nil, owner, spec.matter)
  local pad = spec.padding or S("kit.padding")
  local top = pad
  local drop = pad

  frame.kitWindow = true
  frame.kitPortrait = spec.matter == "portrait"
  frame.body = CreateFrame("Frame", nil, frame)

  function frame:SetPortraitUnit(unit)
    Bricks.setPortraitUnit(self, unit)
  end

  if header then
    local height = S("kit.header")
    local control = min(S("kit.control"), height)
    local left = S("header.controls") == "LEFT"
    local side, facing, sign = "RIGHT", "LEFT", -1
    local head = CreateFrame("Frame", nil, frame)
    local close = spec.close ~= false and Bricks.create("close", head) or nil

    if left then
      side, facing, sign = "LEFT", "RIGHT", 1
    end

    local rim = min(Bricks.insetOf(frame), pad)
    local edge = max(0, rim - floor(pad / 2))
    local lift = max(0, min(rim, height - control) - floor((height - control) / 2))
    local face = spec.portrait and EbonAPI.BagPieces.Portrait(head) or nil
    local faceSize = S("kit.portrait.size")
    local faceOut = floor(faceSize * S("kit.portrait.out"))
    local faceRoom = face and faceSize - faceOut or 0
    local lens = (spec.search and control + floor(pad / 2) + edge or 0) + faceRoom

    if face then
      face:SetFrameLevel(frame:GetFrameLevel() + S("kit.grip.level"))
      face:SetSpot("TOP" .. facing, -sign * (faceSize / 2 - faceOut), faceSize / 2 - height - S("kit.spacing"), faceSize)
    end

    head:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    head:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
    head:SetHeight(height)
    frame.head = head
    frame.title = Bricks.text(head, "normal", "heading")
    frame.titleCentered = S("header.title.align") == "CENTER"

    frame.kitTitleDrop, frame.kitTitleY = 0, 0

    if frame.titleCentered then
      frame.title:SetPoint("CENTER", head, "CENTER", 0, frame.kitTitleDrop - lift)
    else
      frame.title:SetPoint(facing, head, facing, -sign * (pad + lens), frame.kitTitleDrop - lift)
    end

    if spec.version then
      local tag = Bricks.text(head, S("kit.version.font"), S("kit.version.color"))
      local gap, y = S("kit.version.gap"), S("kit.version.y")

      tag:SetText(EbonAPI.version)
      Palette.alpha(tag, S("kit.version.alpha"))

      if frame.titleCentered then
        tag:SetPoint(facing, head, facing, -sign * (pad + lens), y - lift)
      else
        tag:SetPoint("BOTTOM" .. facing, frame.title, "BOTTOM" .. side, -sign * gap, y)
      end

      frame.versionTag, frame.kitVersionGap = tag, gap
    end

    if spec.subtitle ~= nil then
      frame.subtitle = Bricks.text(head, "small", "heading")
      frame.subtitle:SetPoint("TOP", frame.title, "BOTTOM", 0, 0)
      frame.subtitle:Hide()
    end

    function frame:kitTitleWidth()
      local width = self.title:GetStringWidth() or 0

      if self.kitTitleDrop > 0 and not (self.kitPortrait and Bricks.gameArt("art.game")) then
        width = max(width, self.subtitle:GetStringWidth() or 0)
      end

      if self.versionTag and not self.titleCentered then
        width = width + self.kitVersionGap + (self.versionTag:GetStringWidth() or 0)
      end

      return width
    end

    if close then
      local closeShift = (S("header.height") - S("header.close.size")) / 2 - S("header.close.y")

      function frame:kitCloseHome()
        close:ClearAllPoints()
        close:SetWidth(S("header.close.width"))
        close:SetHeight(min(S("header.close.size"), height))
        close:SetPoint(side, head, side, sign * (floor(pad / 2) + edge), closeShift - lift)
      end

      frame:kitCloseHome()
      close:SetLabel(S("header.close.glyph"))
      close.onClick = function()
        frame:Close()
      end
      close.onShade = function()
        frame:SetShaded(not frame.kitShaded)
      end
      close.tipTitle = L.UI_CLOSE

      if not S("header.close.show") then
        close:Hide()
      end
    end

    frame.close = close
    frame.headButtons = {}

    for index, button in ipairs(spec.buttons or {}) do
      local kind = button.kind or (button.icon ~= nil and "icon" or "button")
      local element = Kit.create(owner, kind, head, button, 4)
      local side = kind == "medal" and height or control

      element:SetHeight(side)

      if button.icon ~= nil then
        element:SetWidth(side)
      end

      element.kitTop = false
      frame.headButtons[index] = element
    end

    function frame:kitChain()
      local shown = close and close:IsShown()
      local last, key = shown and close or head, shown and "close" or "head"
      local from = last == head and side or facing

      for index, element in ipairs(self.headButtons) do
        if element:IsShown() then
          key = key .. "," .. index
        end
      end

      if self.kitChainKey == key then
        return
      end

      self.kitChainKey = key

      for _, element in ipairs(self.headButtons) do
        element:ClearAllPoints()

        if element:IsShown() then
          if last == head then
            element:SetPoint(side, last, from, sign * (floor(pad / 2) + edge), -lift)
          else
            element:SetPoint(side, last, from, sign * floor(pad / 2), 0)
          end

          last, from = element, facing
        end
      end

      self.kitChainEnd, self.kitChainFrom = last, from
      self.kitTitleKey = nil

      if self.kitLoupe then
        self:kitSearchFit()
      end
    end

    function frame:kitCommandRoom()
      local room = (close and close:IsShown() and close:GetWidth() or 0) + pad + edge

      for _, element in ipairs(self.headButtons) do
        if element:IsShown() then
          room = room + element:GetWidth() + floor(pad / 2)
        end
      end

      return room
    end

    function frame:kitHeadRoom()
      local room = self:kitCommandRoom()

      if self.versionTag and self.titleCentered then
        room = max(room, (self.versionTag:GetStringWidth() or 0) + pad + lens)
      end

      if lens == 0 then
        return room
      end

      return self.titleCentered and max(room, lens + pad) or room + lens
    end

    function frame:kitPortraitHead()
      local place = Bricks.PORTRAIT
      local on = self.kitPortrait and Bricks.gameArt("art.game") and true or false
      local title, sub = self.title, self.subtitle

      if on == (self.kitPortraitOn or false) then
        return on
      end

      self.kitPortraitOn = on
      self.kitTitleKey, self.kitTitleY, self.kitChainKey = nil, nil, nil
      title:ClearAllPoints()
      title:SetJustifyH("CENTER")
      Bricks.font(title, "normal")
      Bricks.paint(title, "SetTextColor", on and "title" or "heading")

      if on then
        title:SetPoint("LEFT", head, "TOPLEFT", place.title.left, -place.title.y)
        title:SetPoint("RIGHT", head, "TOPRIGHT", -place.title.right, -place.title.y)
      end

      if sub then
        sub:ClearAllPoints()
        Bricks.font(sub, "small")
        Bricks.paint(sub, "SetTextColor", on and "text" or "heading")
        sub:SetJustifyH(on and "LEFT" or "CENTER")
        sub:SetJustifyV("MIDDLE")

        if on then
          sub:SetPoint("TOPLEFT", head, "TOPLEFT", place.subtitle.left, -place.subtitle.top)
          sub:SetPoint("BOTTOMRIGHT", head, "TOPRIGHT", -place.subtitle.right, -place.subtitle.bottom)
        else
          sub:SetPoint("TOP", title, "BOTTOM", 0, 0)
        end
      end

      if close then
        if on then
          close:ClearAllPoints()
          close:SetWidth(place.close.size)
          close:SetHeight(place.close.size)
          close:SetPoint("CENTER", head, "TOPRIGHT", -place.close.right, -place.close.y)
        else
          self:kitCloseHome()
        end
      end

      return on
    end

    function frame:kitTitleFit(width)
      local drop = self.kitTitleDrop

      if self.kitPortrait and self:kitPortraitHead() then
        self:kitChain()

        return
      end

      if not self.titleCentered then
        if self.kitTitleY ~= drop then
          self.kitTitleY = drop
          self.title:ClearAllPoints()
          self.title:SetPoint(facing, head, facing, -sign * (pad + lens), drop - lift)
        end

        return
      end

      self:kitChain()

      local tight = width < self:kitTitleWidth() + self:kitHeadRoom() * 2
      local key = tight and self.kitChainEnd or false

      if self.kitTitleKey == key and self.kitTitleY == drop then
        return
      end

      self.kitTitleKey, self.kitTitleY = key, drop
      self.title:ClearAllPoints()

      if tight then
        if self.title.SetWordWrap then
          self.title:SetWordWrap(false)
        end
        self.title:SetPoint(facing, head, facing, -sign * (pad + lens), drop - lift)
        self.title:SetPoint(side, self.kitChainEnd, self.kitChainFrom, sign * floor(pad / 2), drop)
      else
        self.title:SetPoint("CENTER", head, "CENTER", 0, drop - lift)
      end
    end

    if spec.search then
      local gap, config = floor(pad / 2), spec.search
      local loupe = Kit.create(owner, "icon", head, {
        icon = S("kit.search.icon"),
        onClick = function()
          if frame.kitSearchOpen then
            frame:kitSearchClose()
          else
            frame:kitSearchSlide(true)
            frame.search.edit:SetFocus()
          end
        end,
      }, 4)
      local entry = Kit.create(owner, "input", head, {
        hint = config.hint,
        onInput = function(_, text)
          config.onInput(frame, text)
        end,
      }, 4)
      local line = min(S("widgets.input.field"), control)

      loupe:SetHeight(control)
      loupe:SetWidth(control)
      loupe:SetPoint(facing, head, facing, -sign * (gap + edge + faceRoom), -lift)
      loupe.kitTop = false
      loupe:HookScript("OnEnter", Bricks.enterTip)
      loupe:HookScript("OnLeave", Bricks.hideTip)
      entry.kitTop = false
      entry:SetHeight(line)
      entry:SetWidth(0)
      entry.field:ClearAllPoints()
      entry.field:SetPoint("LEFT", entry, "LEFT", 0, 0)
      entry.field:SetPoint("RIGHT", entry, "RIGHT", 0, 0)
      entry.field:SetHeight(line)
      entry:SetPoint(facing, loupe, side, -sign * gap, 0)
      entry:Hide()
      frame.kitLoupe, frame.search, frame.kitSearchOpen = loupe, entry, false

      function frame:kitTitleAlpha(alpha)
        local sub = self.subtitle and self.kitTitleDrop > 0 and self.subtitle or nil

        if alpha <= 0 then
          self.title:Hide()

          if sub then
            sub:Hide()
          end
        else
          self.title:Show()
          self.title:SetAlpha(alpha)

          if sub then
            sub:Show()
            sub:SetAlpha(alpha)
          end
        end
      end

      function frame:kitSearchRoom()
        local stop = self.kitChainEnd
        local start = facing == "LEFT" and loupe:GetRight() or loupe:GetLeft()
        local edge = nil

        if stop then
          edge = self.kitChainFrom == "LEFT" and stop:GetLeft() or stop:GetRight()
        end

        if start and edge then
          return max(0, (edge - start) * (facing == "LEFT" and 1 or -1) - 2 * gap)
        end

        return max(0, (head:GetWidth() or 0) - control - gap * 2 - edge - faceRoom - self:kitCommandRoom())
      end

      function frame:kitSearchFit()
        local box = self.search
        local width = self.kitSearchOpen and self:kitSearchRoom() or 0

        if box.kitAnimating then
          box.kitTarget = width
        else
          box:SetWidth(width)
        end
      end

      function frame:kitSearchSlide(open)
        if self.kitSearchOpen == open then
          return
        end

        self.kitSearchOpen = open
        self.kitLoupe:SetCheckedState(open)

        if open then
          self.search:Show()
        end

        Kit.animate(self.search, open and self:kitSearchRoom() or 0, function()
          if not open then
            self.search:Hide()
          end

          self:kitTitleAlpha(open and 0 or 1)
        end, true, function(share)
          self:kitTitleAlpha(open and 1 - share or share)
        end)
      end

      function frame:kitSearchClose()
        local box = self.search

        if (box.edit:GetText() or "") ~= "" then
          box:SetValue("")
          config.onInput(self, "")
        end

        box.edit:ClearFocus()
        self:kitSearchSlide(false)
      end

      entry.edit:SetScript("OnEscapePressed", function()
        frame:kitSearchClose()
      end)
      entry.edit:HookScript("OnEditFocusLost", function(edit)
        if (edit:GetText() or "") == "" and not MouseIsOver(loupe) then
          frame:kitSearchSlide(false)
        end
      end)

      local base = entry.SetValue

      function entry:SetValue(text)
        base(self, text)

        if (self.edit:GetText() or "") ~= "" then
          frame:kitSearchSlide(true)
        elseif not self.edit:HasFocus() then
          frame:kitSearchSlide(false)
        end
      end
    end

    frame:kitChain()

    drop = height + S("kit.spacing")
    top = spec.flushHead and pad or drop

    if spec.flushHead then
      function frame:kitHeadBusy()
        if (close and close:IsShown()) or (self.title:GetText() or "") ~= "" or (head.kitBadge and head.kitBadge:IsShown()) then
          return true
        end

        for _, element in ipairs(self.headButtons) do
          if element:IsShown() then
            return true
          end
        end

        return false
      end

      function frame:kitHeadSync()
        local busy = self:kitHeadBusy()

        if self.kitHeadOpen ~= busy then
          self.kitHeadOpen = busy
          relayout(self, false)
        end
      end

      frame.kitHeadOpen = frame:kitHeadBusy()
    end
  end

  makeContainer(frame, spec, "VERTICAL", pad)
  scrollArea(frame, frame, spec):SetPoint("TOPLEFT", frame, "TOPLEFT", pad, -top)
  adopt(frame, owner, "window", spec)

  if spec.onResize then
    frame.grip = Kit.grip(frame)
  end

  frame:SetScript("OnDragStart", function(self)
    if canMove(self) then
      self:StartMoving()
    end
  end)

  local holes, holeWaiter, holeHooked, holeMuted, holeScreens = nil, nil, setmetatable({}, WEAK), {}, {}

  local function holeRect(hole)
    if not hole:IsVisible() then
      return nil
    end

    local scale, rootScale = hole:GetEffectiveScale(), frame:GetEffectiveScale()
    local left, top, right, bottom = hole:GetLeft(), hole:GetTop(), hole:GetRight(), hole:GetBottom()
    local rootLeft, rootTop = frame:GetLeft(), frame:GetTop()

    if not (left and top and right and bottom and rootLeft and rootTop and rootScale > 0) then
      return nil
    end

    local ratio = scale / rootScale
    local width, height = frame:GetWidth(), frame:GetHeight()
    local x1 = max(0, min(width, left * ratio - rootLeft))
    local x2 = max(0, min(width, right * ratio - rootLeft))
    local y1 = max(0, min(height, rootTop - top * ratio))
    local y2 = max(0, min(height, rootTop - bottom * ratio))

    if x2 <= x1 or y2 <= y1 then
      return nil
    end

    return { x1, y1, x2, y2 }
  end

  local function holeAxis(list, index, limit)
    local seen, axis = {}, {}

    for _, value in ipairs({ 0, limit }) do
      seen[value] = true
      axis[#axis + 1] = value
    end

    for _, rect in ipairs(list) do
      for _, value in ipairs({ rect[index], rect[index + 2] }) do
        if not seen[value] then
          seen[value] = true
          axis[#axis + 1] = value
        end
      end
    end

    sort(axis)

    return axis
  end

  local function holeScreen(index)
    local screen = holeScreens[index]

    if not screen then
      screen = CreateFrame("Frame", nil, frame)
      screen:EnableMouse(true)
      screen:RegisterForDrag("LeftButton")
      screen:SetScript("OnMouseDown", function()
        if Bricks.front then
          Bricks.front(frame)
        end
      end)
      screen:SetScript("OnDragStart", function()
        local script = frame:GetScript("OnDragStart")

        if script then
          script(frame)
        end
      end)
      screen:SetScript("OnDragStop", function()
        local script = frame:GetScript("OnDragStop")

        if script then
          script(frame)
        end
      end)
      holeScreens[index] = screen
    end

    return screen
  end

  local function holeRefresh()
    if not holes then
      return
    end

    local rects = {}

    for _, hole in ipairs(holes) do
      local rect = holeRect(hole)

      if rect then
        rects[#rects + 1] = rect
      end
    end

    local width, height = frame:GetWidth(), frame:GetHeight()
    local xs, ys = holeAxis(rects, 1, width), holeAxis(rects, 2, height)
    local used = 0

    for column = 1, #xs - 1 do
      for row = 1, #ys - 1 do
        local x1, x2, y1, y2 = xs[column], xs[column + 1], ys[row], ys[row + 1]
        local midX, midY = (x1 + x2) / 2, (y1 + y2) / 2
        local covered = false

        for _, rect in ipairs(rects) do
          if midX > rect[1] and midX < rect[3] and midY > rect[2] and midY < rect[4] then
            covered = true

            break
          end
        end

        if not covered and x2 > x1 and y2 > y1 then
          used = used + 1

          local screen = holeScreen(used)

          screen:SetFrameLevel(frame:GetFrameLevel())
          screen:ClearAllPoints()
          screen:SetPoint("TOPLEFT", frame, "TOPLEFT", x1, -y1)
          screen:SetSize(x2 - x1, y2 - y1)
          screen:Show()
        end
      end
    end

    for index = used + 1, #holeScreens do
      holeScreens[index]:Hide()
    end
  end

  local function holeSettle()
    if not holes then
      return
    end

    if not holeWaiter then
      holeWaiter = CreateFrame("Frame", nil, frame)
      holeWaiter:SetScript("OnUpdate", function(self)
        self:Hide()
        holeRefresh()
      end)
    end

    holeRefresh()
    holeWaiter:Show()
  end

  function frame:SetHoles(list)
    for parent in pairs(holeMuted) do
      parent:EnableMouse(true)
      holeMuted[parent] = nil
    end

    holes = nil

    for _, screen in ipairs(holeScreens) do
      screen:Hide()
    end

    if type(list) ~= "table" or #list == 0 then
      self:EnableMouse(true)

      return self
    end

    holes = {}

    for _, hole in ipairs(list) do
      holes[#holes + 1] = hole

      local parent = hole:GetParent()

      while parent and parent ~= self do
        if parent:IsMouseEnabled() then
          parent:EnableMouse(false)
          holeMuted[parent] = true
        end

        parent = parent:GetParent()
      end

      if not holeHooked[hole] then
        holeHooked[hole] = true
        hole:HookScript("OnSizeChanged", holeSettle)
        hole:HookScript("OnShow", holeSettle)
        hole:HookScript("OnHide", holeSettle)
      end
    end

    self:EnableMouse(false)
    holeSettle()

    return self
  end

  frame:HookScript("OnSizeChanged", holeSettle)
  frame:HookScript("OnShow", holeSettle)

  function frame:kitResize(width, height)
    local minimum = self.spec.minWidth or 0
    local top = (self.kitHeadOpen and drop or top) + (self.kitBandRoom or 0)
    local left, right, bottom = pad, pad, pad

    if self.kitPortrait and Bricks.gameArt("art.game") then
      local margin = Bricks.PORTRAIT.margin

      left, right, bottom, top = margin.left, margin.right, margin.bottom, margin.top + (self.kitBandRoom or 0)
    end

    if self.kitAreaTop ~= top or self.kitAreaLeft ~= left then
      self.kitAreaTop, self.kitAreaLeft = top, left
      self.kitArea:ClearAllPoints()
      self.kitArea:SetPoint("TOPLEFT", self, "TOPLEFT", left, -top)
    end

    if self.title then
      local buttons = self:kitHeadRoom()
      local title = self:kitTitleWidth()

      if self.titleCentered then
        minimum = max(minimum, title + buttons * 2)
      else
        minimum = max(minimum, title + pad * 2 + buttons)
      end
    end

    local vertical, horizontal = scrolls(self)
    local room = barRoom()
    local outerWidth = self.spec.width
      or (horizontal and max(minimum, S("kit.scroll.width")))
      or max(minimum, width + (vertical and room or 0) + left + right)
    local outerHeight = self.spec.height
      or (vertical and S("kit.scroll.height"))
      or (top + height + (horizontal and room or 0) + bottom)

    if self.title then
      self:kitTitleFit(outerWidth)

      if self.kitLoupe then
        self:kitSearchFit()
      end
    end

    self.body:SetWidth(max(1, width))
    self.body:SetHeight(max(1, height))
    fitScroll(self, outerWidth - left - right, outerHeight - top - bottom, width, height)

    if self.kitShaded then
      self:Resize(outerWidth, self.head:GetHeight())
    else
      self:Resize(outerWidth, (not self.kitAttach or self.kitFit) and outerHeight or nil)
    end
  end

  function frame:SetShaded(state)
    self.kitShaded = state and self.head ~= nil or false

    Lib.setShown(self.kitArea, not self.kitShaded)

    if self.grip then
      Lib.setShown(self.grip, not self.kitShaded)
    end

    if self.band then
      self.band:Refresh()
    end

    relayout(self, false)

    return self
  end

  function frame:kitRefresh()
    if spec.groundAlpha ~= nil then
      local ground = evaluate(self, spec.groundAlpha)

      if type(ground) ~= "number" or ground <= 0 or ground > 1 then
        ground = nil
      end

      if ground ~= self.kitGround or not self.kitGroundSet then
        self.kitGround, self.kitGroundSet = ground, true
        Bricks.ground(self, ground)
      end
    end

    if self.title then
      self.title:SetText(textOf(self) or "")

      if self.subtitle then
        local text = evaluate(self, spec.subtitle)
        local sub = self.subtitle

        text = text ~= nil and tostring(text) or ""
        sub:SetText(text)
        self.kitTitleDrop = text ~= "" and floor((sub:GetStringHeight() or 0) / 2) or 0

        if self.kitTitleDrop > 0 and self.title:IsShown() then
          sub:Show()
          sub:SetAlpha(self.title:GetAlpha())
        else
          sub:Hide()
        end
      end

      headBadge(self)
      problemViews[self] = "window"
    end

    if self.kitLoupe then
      local shown = evaluate(self, spec.search.get)
      local tip = evaluate(self, spec.search.hint)

      self.search:Refresh()
      self.kitLoupe.tipTitle = tip ~= nil and localized(owner, tostring(tip)) or nil

      if shown ~= nil and not self.search.edit:HasFocus() and tostring(shown) ~= (self.search.edit:GetText() or "") then
        self.search:SetValue(shown)
      end

      self:kitSearchFit()
    end

    if self.band then
      self.band:Refresh()
    end

    for _, element in ipairs(self.headButtons or {}) do
      element:Refresh()
    end

    if self.kitHeadSync then
      self:kitHeadSync()
    end

    if self.title then
      self:kitTitleFit(self:GetWidth())
    end

    refreshChildren(self)
  end

  function frame:Open()
    if deferred(self) then
      settle(self, true)
    else
      self:Show()
    end

    self:Refresh()

    return self
  end

  function frame:Close()
    if deferred(self) then
      settle(self, false)
    else
      self:Hide()
    end

    return self
  end

  function frame:Attach(attach)
    local merged = attach

    if type(attach) == "table" then
      merged = {}

      for key, value in pairs(self.kitAttach or {}) do
        merged[key] = value
      end

      for key, value in pairs(attach) do
        merged[key] = value
      end
    end

    checkAttach(owner, merged, 2)
    attachTo(self, merged)

    return self
  end

  function frame:Toggle()
    local shown = self.kitWant

    if shown == nil then
      shown = self:IsShown()
    end

    if shown then
      return self:Close()
    end

    return self:Open()
  end

  function frame:SetTitle(text)
    self.spec.text = text
    self.spec.key = nil
    self:Refresh()

    return self
  end

  if spec.band ~= false then
    local band = Kit.create(owner, "band", frame.head or CreateFrame("Frame", nil, frame), { addon = owner })

    band.window = frame
    band:SetPoint("TOPLEFT", frame, "TOPLEFT", pad, -top)
    band:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -pad, -top)
    band.onToggle = function(show)
      frame.kitBandRoom = show and band:GetHeight() + S("kit.spacing") or 0
      relayout(frame, false)
    end
    frame.band = band

    if band.on then
      band.onToggle(true)
    end
  end

  if spec.attach then
    attachTo(frame, spec.attach)
  else
    Windows.place(frame, function(window)
      local point = spec.point or { "CENTER" }

      window:SetPoint(point[1], point[2] or UIParent, point[3] or point[1], point[4] or 0, point[5] or 0)
    end)
  end

  frame.kitTop = true
  frame:Refresh()

  local shown = spec.shown

  if shown == nil then
    shown = not header
  end

  if shown then
    frame:Show()
  end

  return frame
end

local function ensureCursorAnchor()
  if not cursorAnchor then
    cursorAnchor = CreateFrame("Frame", nil, UIParent)
    cursorAnchor:SetHeight(1)
  end

  local x, y = GetCursorPosition()
  local scale = UIParent:GetEffectiveScale() or 1

  cursorAnchor:SetWidth(S("page.unit"))
  cursorAnchor:ClearAllPoints()
  cursorAnchor:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / scale, y / scale)

  return cursorAnchor
end

function Kit.openMenu(owner, items, anchor)
  if type(items) ~= "table" then
    return false
  end

  local list = {}

  for index, item in ipairs(items) do
    local entry = {
      key = index,
      text = item.key and localized(owner, item.key) or tostring(item.text or ""),
      title = item.title,
      disabled = item.disabled,
      separator = item.separator,
      checked = item.checked and true or false,
    }

    if type(item.range) == "table" then
      local range = item.range
      local low, high = range.min or 0, range.max or 1

      entry.range = {
        min = low, max = high, step = rangeStep(low, high, range.step), percent = range.percent,
        value = range.value or low, format = range.format,
      }
      entry.onChange = function(value)
        if type(item.onChange) == "function" then
          local ok, err = pcall(item.onChange, value, item)

          if not ok then
            report(err, owner, "menu", "onChange")
          end
        end
      end
    end

    list[index] = entry
  end

  if not anchor then
    Bricks.closeMenu()
  end

  local place = anchor or ensureCursorAnchor()

  Bricks.openMenu(place, list, nil, function(index)
    local item = items[index]

    if item and not item.disabled and type(item.onClick) == "function" then
      local ok, err = pcall(item.onClick, item, place)

      if not ok then
        report(err, owner, "menu", "onClick")
      end
    end
  end)

  return true
end

local function ensureGhost()
  if ghost then
    return ghost
  end

  ghost = CreateFrame("Frame", nil, UIParent)
  ghost:SetFrameStrata("TOOLTIP")
  ghost:SetWidth(S("kit.ghost.width"))
  ghost:SetHeight(S("kit.row"))
  Bricks.frame(ghost, "small", S("kit.ghost.color"), S("kit.ghost.border"))
  ghost.text = Bricks.text(ghost, "small", "selectedText")
  ghost.text:SetPoint("CENTER", ghost, "CENTER", 0, 0)
  ghost:SetScript("OnUpdate", function(self)
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale() or 1

    self:ClearAllPoints()
    self:SetPoint("LEFT", UIParent, "BOTTOMLEFT", x / scale + S("kit.drag"), y / scale)
  end)
  ghost:Hide()

  return ghost
end

function Kit.beginDrag(owner, payload, source)
  local frame = ensureGhost()
  local text = source and textOf(source)

  if (text == nil or text == "") and source and source.title and source.title.GetText then
    text = source.title:GetText()
  end

  dragging = { owner = owner, payload = payload, source = source }
  frame.text:SetText(text or "")
  frame:Show()

  return true
end

function Kit.dragging()
  return dragging
end

function Kit.endDrag()
  local current = dragging

  dragging = nil

  if ghost then
    ghost:Hide()
  end

  if not current then
    return false
  end

  local focus = GetMouseFocus and GetMouseFocus()
  local item = nil

  while focus do
    if item == nil and focus.kitItem ~= nil then
      item = focus.kitItem
    end

    if elements[focus] and focus.spec and focus.spec.onDrop and focus.owner == current.owner then
      if focus == current.source then
        return false
      end

      callback(focus, "onDrop", current.payload, current.source, item)

      return true
    end

    focus = focus.GetParent and focus:GetParent() or nil
  end

  return false
end

function Kit.receive(target)
  if dragging then
    return Kit.endDrag()
  end

  if not GetCursorInfo then
    return false
  end

  if type(target.spec.onDrop) ~= "function" then
    return false
  end

  local kind, id, detail = GetCursorInfo()

  if not kind then
    return false
  end

  if ClearCursor then
    ClearCursor()
  end

  callback(target, "onDrop", { kind = kind, id = id, detail = detail }, nil, nil)

  return true
end

function Kit.bindTarget(element)
  local owner, id = element.owner, element.spec.shortcut
  local name = element:GetName()

  if not name then
    name = frameName("S", owner, id)
    proxies[name] = proxies[name] or CreateFrame("Button", name, UIParent)
    proxies[name]:SetScript("OnClick", function()
      click(element, "LeftButton")
    end)
  end

  targets[owner] = targets[owner] or {}
  targets[owner][id] = name
  Kit.applyShortcuts()
end

function Kit.unbindTarget(element)
  local owner, id = element.owner, element.spec.shortcut
  local name = targets[owner] and targets[owner][id]

  if proxies[name] then
    proxies[name]:SetScript("OnClick", nil)
  end

  if name then
    targets[owner][id] = nil
    Kit.applyShortcuts()
  end
end

function Kit.applyShortcuts()
  if not DB.isAttached() then
    return false
  end

  return afterCombat(function()
    if ClearOverrideBindings then
      ClearOverrideBindings(bindOwner)
    end

    for owner, list in pairs(targets) do
      local keys = saved(owner).shortcuts or {}

      for id, name in pairs(list) do
        local key = keys[id]

        if type(key) == "string" and key ~= "" and SetOverrideBindingClick then
          SetOverrideBindingClick(bindOwner, false, key, name, "LeftButton")
        end
      end
    end
  end)
end

function Kit.shortcut(owner, id)
  local data = saved(owner)

  return data and data.shortcuts and data.shortcuts[id]
end

function Kit.setShortcut(owner, id, key)
  local data = saved(owner)

  if not data then
    return false
  end

  data.shortcuts = data.shortcuts or {}
  data.shortcuts[id] = key
  Kit.applyShortcuts()

  return true
end

local function shiftDialog(height)
  local current = dialog and dialog.options and not dialog.placing and dialog.contentHeight

  if not current or current == height then
    return
  end

  local spacing = dialog.kitSpacing or S("kit.spacing")
  local delta = (height > 0 and height + spacing or 0) - (current > 0 and current + spacing or 0)

  dialog.contentHeight = height

  for _, region in ipairs({ dialog.choices, dialog.input, dialog.copyField, dialog.hint, dialog.error, dialog.accept, dialog.cancel,
    dialog.extra }) do
    if region:IsShown() then
      local points = {}

      for index = 1, region:GetNumPoints() do
        points[index] = { region:GetPoint(index) }
      end

      region:ClearAllPoints()

      for _, point in ipairs(points) do
        if point[2] == dialog.accept or point[2] == dialog.cancel then
          region:SetPoint(point[1], point[2], point[3], point[4], point[5])
        else
          region:SetPoint(point[1], point[2], point[3], point[4], (point[5] or 0) - delta)
        end
      end
    end
  end

  dialog:Resize(dialog:GetWidth(), dialog:GetHeight() + delta)
end

local function buildDialog()
  local frame = Bricks.Container("EbonAPIKitDialog")
  local copyField = CreateFrame("Frame", nil, frame)
  local copy = CreateFrame("EditBox", nil, copyField)

  frame.kitStrata = "FULLSCREEN_DIALOG"
  frame:SetFrameStrata(frame.kitStrata)
  frame:SetPoint("CENTER", UIParent, "CENTER", 0, S("kit.dialog.offset"))

  if type(UISpecialFrames) == "table" then
    UISpecialFrames[#UISpecialFrames + 1] = "EbonAPIKitDialog"
  end

  frame.title = Bricks.text(frame, "normal", "heading")
  frame.text = Bricks.text(frame, "normal", "text")
  frame.text:SetJustifyH("CENTER")
  frame.choices = CreateFrame("Frame", nil, frame)
  frame.choices.scroll = Bricks.create("scroll", frame.choices)
  frame.choices.scroll:SetAllPoints(frame.choices)
  frame.rows = Bricks.slotPool("row")
  frame.input = Bricks.create("input", frame)
  frame.input.edit:SetScript("OnEnterPressed", function(edit)
    if frame.input.multiline then
      edit:Insert("\n")
    else
      Kit.closeDialog(true)
    end
  end)
  frame.placeholder = Bricks.text(frame.input.edit, "small", "muted")
  frame.input.edit:HookScript("OnTextChanged", function(edit)
    if edit:GetText() == "" and (frame.placeholder:GetText() or "") ~= "" then
      frame.placeholder:Show()
    else
      frame.placeholder:Hide()
    end
  end)
  copy:SetMultiLine(true)
  copy:SetAutoFocus(false)
  Bricks.font(copy, "small")
  copy:SetTextInsets(S("widgets.input.padding"), S("widgets.input.padding"), S("widgets.input.paddingY"),
    S("widgets.input.paddingY"))
  Bricks.frame(copyField, "small", S("kit.dialog.field.color"), S("kit.dialog.field.border"))
  paint(copy, "SetTextColor", "text")
  copy:SetScript("OnTextChanged", function(self)
    if self:GetText() ~= frame.copyText then
      self:SetText(frame.copyText or "")
      self:HighlightText()
    end
  end)
  copy:SetScript("OnEscapePressed", function()
    Kit.closeDialog(false)
  end)
  frame.copy, frame.copyField = copy, copyField
  frame.copyArea = Bricks.editArea(copyField, copy)
  frame.copyArea:SetMultiLine(true)
  frame.hint = Bricks.text(frame, "small", "muted")
  frame.error = Bricks.text(frame, "small", "danger")
  frame.error:SetJustifyH("LEFT")
  frame.content = makeContainer(CreateFrame("Frame", nil, frame), {}, "VERTICAL", 0)
  frame.content.owner, frame.content.spec = "EbonAPI", {}

  local function fillAdd(self, kind, spec)
    if spec == nil or (type(spec) == "table" and spec.width == nil) then
      local copy = {}

      for key, value in pairs(spec or {}) do
        copy[key] = value
      end

      copy.width = self.kitInner
      spec = copy
    end

    local element = Kit.create(self.owner, kind, self, spec)

    if element and element ~= self and element.Add == container.Add and type(spec) == "table" and spec.width then
      element.kitInner = max(1, spec.width - padOf(spec) * 2)
      element.Add = fillAdd
    end

    return element
  end

  frame.content.Add = fillAdd

  function frame.content:kitResize(_, height)
    self:SetHeight(height)
    shiftDialog(height)
  end

  frame.accept = Bricks.create("button", frame)
  frame.cancel = Bricks.create("button", frame)
  frame.accept.onClick = function()
    Kit.closeDialog(true)
  end
  frame.cancel.onClick = function()
    Kit.closeDialog(false)
  end
  frame.extra = Bricks.create("button", frame)
  frame.extra.onClick = function()
    local edit = frame.options and (frame.options.copy ~= nil and frame.copy or frame.input.edit)

    if edit then
      edit:SetFocus()
      edit:HighlightText()
    end
  end
  frame:HookScript("OnHide", function(self)
    if self.options then
      Kit.closeDialog(false)
    end
  end)

  return frame
end

local dockHooked = {}

local function dockDialog(dock)
  local frame = dock and dock.frame

  if not frame or not frame.GetBottom then
    if dialog.docked then
      dialog.docked, dialog.dockFrame = nil, nil
      dialog:ClearAllPoints()
      dialog:SetPoint("CENTER", UIParent, "CENTER", 0, S("kit.dialog.offset"))
    end

    return
  end

  local under = dock.under or frame
  local gap = type(dock.gap) == "number" and dock.gap or 0
  local scale = dialog:GetEffectiveScale()
  local frameScale = frame:GetEffectiveScale()
  local frameBottom = (frame:GetBottom() or 0) * frameScale
  local underBottom = (under:GetBottom() or frame:GetBottom() or 0) * under:GetEffectiveScale()
  local drop = max(0, frameBottom - underBottom) / scale + gap
  local room = underBottom - gap * scale - dialog:GetHeight() * scale

  dialog:ClearAllPoints()

  if room >= 0 then
    dialog:SetPoint("TOP", frame, "BOTTOM", 0, -drop)
  else
    dialog:SetPoint("BOTTOM", frame, "TOP", 0, gap)
  end

  dialog.docked, dialog.dockFrame = true, frame

  if not dockHooked[frame] then
    dockHooked[frame] = true
    frame:HookScript("OnHide", function(self)
      if dialog and dialog.options and dialog.dockFrame == self then
        Kit.closeDialog(false)
      end
    end)
  end
end

function Kit.openDialog(options)
  dialog = dialog or buildDialog()

  if dialog.options then
    Kit.closeDialog(false)
  end

  if options.content ~= nil and type(options.content) ~= "function" then
    error(format("EbonAPI: %s: api:Dialog content expects a function, got %s", options.owner or "EbonAPI",
      type(options.content)), 2)
  end

  local rich = options.content ~= nil
  local pad, spacing = S("kit.padding"), S("kit.spacing")
  local width = S("kit.dialog.width")

  if rich then
    pad, spacing, width = S("kit.dialog.rich.padding"), S("kit.dialog.rich.spacing"), S("kit.dialog.wide")
  end

  local inner = width - pad * 2
  local buttonHeight = S("widgets.button.height")
  local y = pad

  dialog.kitSpacing = spacing

  local titleKey, textKey = "kit.dialog.title", rich and "kit.dialog.rich.text" or nil
  local anchor = rich and "TOPLEFT" or "TOP"
  local anchorX = rich and pad or 0

  if rich then
    titleKey = "kit.dialog.rich.title"
  end

  if dialog.accept.SetTone then
    if options.danger then
      dialog.accept:SetTone(S("kit.dialog.danger.color"), S("kit.dialog.danger.border"))
    else
      dialog.accept:SetTone(nil, nil)
    end
  end

  dialog.options = options
  dialog.choice, dialog.chosen = options.value, nil
  dialog.placing = true
  dialog.content.owner = options.owner or "EbonAPI"
  dialog.content.kitInner = inner
  dialog.content:Clear()

  if options.title and options.title ~= "" then
    Bricks.font(dialog.title, S(titleKey .. ".font"))
    paint(dialog.title, "SetTextColor", S(titleKey .. ".color"))
    dialog.title:SetJustifyH(S(titleKey .. ".align"))
    dialog.title:SetWidth(inner)
    dialog.title:SetText(options.title)
    dialog.title:ClearAllPoints()
    dialog.title:SetPoint(anchor, dialog, anchor, anchorX, -y)
    dialog.title:Show()
    y = y + (dialog.title:GetStringHeight() or 0) + spacing
  else
    dialog.title:Hide()
  end

  if textKey then
    Bricks.font(dialog.text, S(textKey .. ".font"))
    paint(dialog.text, "SetTextColor", S(textKey .. ".color"))
    dialog.text:SetJustifyH(S(textKey .. ".align"))
  else
    Bricks.font(dialog.text, "normal")
    paint(dialog.text, "SetTextColor", "text")
    dialog.text:SetJustifyH("CENTER")
  end

  dialog.text:SetWidth(inner)
  dialog.text:SetText(options.text or "")
  dialog.text:ClearAllPoints()
  dialog.text:SetPoint(anchor, dialog, anchor, anchorX, -y)

  if rich and (options.text or "") == "" then
    dialog.text:Hide()
  else
    dialog.text:Show()
    y = y + (dialog.text:GetStringHeight() or 0) + spacing
  end

  dialog.contentHeight = 0

  if options.content then
    local box = dialog.content

    box:SetWidth(inner)
    box:ClearAllPoints()
    box:SetPoint("TOPLEFT", dialog, "TOPLEFT", pad, -y)
    box:Show()

    local ok, err = pcall(options.content, box)

    if not ok then
      report(err, box.owner, "dialog", "content")
    end

    box:Layout()
    dialog.contentHeight = box.kitContentHeight or 0
    box:SetHeight(dialog.contentHeight)

    if dialog.contentHeight > 0 then
      y = y + dialog.contentHeight + spacing
    end
  else
    dialog.content:Hide()
  end

  dialog.rows:releaseAll()

  if type(options.choices) == "table" and #options.choices > 0 then
    local rowHeight = S("kit.row")
    local height = min(#options.choices, S("kit.dialog.choices")) * rowHeight
    local rowWidth = inner - S("widgets.scroll.width") - S("kit.gap")
    local scroll = dialog.choices.scroll

    dialog.choices:SetWidth(inner)
    dialog.choices:SetHeight(height)
    dialog.choices:ClearAllPoints()
    dialog.choices:SetPoint("TOPLEFT", dialog, "TOPLEFT", pad, -y)
    scroll:SetView(rowWidth, height)
    scroll:SetOffset(0)

    for index, choice in ipairs(options.choices) do
      local row = dialog.rows:acquire(scroll.child)

      row:SetWidth(rowWidth)
      row:SetHeight(rowHeight)
      row:SetPoint("TOPLEFT", scroll.child, "TOPLEFT", 0, -(index - 1) * rowHeight)
      row:SetLabel(choice.text)
      row:SetTextKey(nil)
      row:SetDisabledState(false)

      if dialog.chosen == nil and options.value ~= nil and choice.value == options.value then
        dialog.chosen = index
      end

      row:SetSelected(dialog.chosen == index)
      row.kitIndex = index
      row.onClick = function()
        dialog.choice, dialog.chosen = choice.value, index

        for _, other in ipairs(dialog.rows.used) do
          other:SetSelected(other.kitIndex == index)
        end

        dialog.accept:SetDisabledState(false)
      end
    end

    scroll:SetContentHeight(#options.choices * rowHeight)
    dialog.choices:Show()
    dialog.accept:SetDisabledState(dialog.choice == nil)
    y = y + height + spacing
  else
    dialog.choices:Hide()
    dialog.accept:SetDisabledState(false)
  end

  if options.input ~= nil then
    dialog.input:SetWidth(inner)
    dialog.input:SetTitle("")
    dialog.input:SetLines(options.lines)
    dialog.input.edit:SetMaxLetters(options.maxLetters or 0)
    dialog.input:SetValue(options.input)
    dialog.input:ClearAllPoints()
    dialog.input:SetPoint("TOPLEFT", dialog, "TOPLEFT", pad, -y)
    dialog.input:Show()
    dialog.input.edit:SetFocus()
    dialog.placeholder:SetText(options.placeholder or "")
    dialog.placeholder:ClearAllPoints()

    if options.lines and options.lines > 1 then
      dialog.placeholder:SetPoint("TOPLEFT", dialog.input.edit, "TOPLEFT", S("widgets.input.padding"),
        -S("widgets.input.paddingY"))
    else
      dialog.placeholder:SetPoint("LEFT", dialog.input.edit, "LEFT", S("widgets.input.padding"), 0)
    end

    if (options.input or "") == "" and (options.placeholder or "") ~= "" then
      dialog.placeholder:Show()
    else
      dialog.placeholder:Hide()
    end

    y = y + dialog.input:GetHeight() + spacing
  else
    dialog.input:Hide()
  end

  if options.copy ~= nil then
    dialog.copyText = options.copy
    dialog.copyField:SetWidth(inner)
    dialog.copyField:SetHeight(S("kit.dialog.copy"))
    dialog.copyField:ClearAllPoints()
    dialog.copyField:SetPoint("TOPLEFT", dialog, "TOPLEFT", pad, -y)
    dialog.copy:SetText(options.copy)
    dialog.copyArea:Fit()
    dialog.copyArea.scroll:SetOffset(0)
    dialog.copyField:Show()
    dialog.copy:Show()
    dialog.copy:SetFocus()
    dialog.copy:HighlightText()
    y = y + S("kit.dialog.copy") + spacing
    dialog.hint:SetText(L.UI_COPY_HINT)
    dialog.hint:ClearAllPoints()
    dialog.hint:SetPoint("TOP", dialog, "TOP", 0, -y)
    dialog.hint:Show()
    y = y + (dialog.hint:GetStringHeight() or 0) + spacing
  else
    dialog.copyField:Hide()
    dialog.copy:Hide()
    dialog.hint:Hide()
  end

  if options.onSubmit then
    dialog.error:SetWidth(inner)
    dialog.error:SetText("M\nM")
    dialog.error:SetHeight(dialog.error:GetStringHeight() or 0)
    dialog.error:SetText("")
    dialog.error:ClearAllPoints()
    dialog.error:SetPoint("TOPLEFT", dialog, "TOPLEFT", pad, -y)
    dialog.error:Show()
    y = y + dialog.error:GetHeight() + spacing
  else
    dialog.error:Hide()
  end

  for _, button in ipairs({ dialog.accept, dialog.cancel }) do
    button:SetHeight(buttonHeight)
    button:ClearAllPoints()
  end

  dialog.accept:SetLabel(options.accept or L.UI_OK)
  dialog.accept:Fit(max(S("kit.dialog.button"), dialog.accept:TextWidth()))
  dialog.extra:SetHeight(buttonHeight)
  dialog.extra:ClearAllPoints()

  if options.copyButton then
    dialog.extra:SetLabel(options.copyButton)
    dialog.extra:Fit(max(S("kit.dialog.button"), dialog.extra:TextWidth()))
    dialog.extra:Show()
  else
    dialog.extra:Hide()
  end

  if options.cancel then
    dialog.cancel:SetLabel(options.cancel)
    dialog.cancel:Fit(max(S("kit.dialog.button"), dialog.cancel:TextWidth()))
    if rich then
      dialog.accept:SetPoint("TOPRIGHT", dialog, "TOPRIGHT", -pad, -y)
      dialog.cancel:SetPoint("TOPRIGHT", dialog.accept, "TOPLEFT", -spacing, 0)
    else
      dialog.accept:SetPoint("TOPRIGHT", dialog, "TOP", -floor(spacing / 2), -y)
      dialog.cancel:SetPoint("TOPLEFT", dialog, "TOP", floor(spacing / 2), -y)
    end

    dialog.cancel:Show()
  else
    if rich then
      dialog.accept:SetPoint("TOPRIGHT", dialog, "TOPRIGHT", -pad, -y)
    else
      dialog.accept:SetPoint("TOP", dialog, "TOP", 0, -y)
    end

    dialog.cancel:Hide()

    if options.copyButton and not rich then
      dialog.accept:ClearAllPoints()
      dialog.accept:SetPoint("TOPLEFT", dialog, "TOP", floor(spacing / 2), -y)
    end
  end

  if options.copyButton then
    if rich or options.cancel then
      local left = options.cancel and dialog.cancel or dialog.accept

      dialog.extra:SetPoint("TOPRIGHT", left, "TOPLEFT", -spacing, 0)
    else
      dialog.extra:SetPoint("TOPRIGHT", dialog, "TOP", -floor(spacing / 2), -y)
    end
  end

  y = y + buttonHeight + pad
  dialog.placing = false
  dialog:Resize(width, y)

  dialog.owner = options.owner
  local ground = evaluate(dialog, options.groundAlpha)

  if type(ground) ~= "number" or ground <= 0 or ground > 1 then
    ground = nil
  end

  if ground ~= dialog.kitGround then
    dialog.kitGround = ground
    Bricks.ground(dialog, ground)
  end

  dockDialog(options.dock)
  dialog:Show()

  return dialog
end

function Kit.closeDialog(accepted)
  if not dialog or not dialog.options then
    return false
  end

  local options = dialog.options
  local value = nil
  local fn = accepted and options.onAccept or options.onCancel

  if options.input ~= nil then
    value = dialog.input.edit:GetText() or ""
  elseif options.choices ~= nil then
    value = dialog.choice
  end

  if accepted and options.onSubmit then
    local ok, problem = pcall(options.onSubmit, value)

    if not ok then
      report(problem, options.owner, "dialog", "onSubmit")
    elseif type(problem) == "string" then
      dialog.error:SetText(problem)

      return false
    end
  end

  dialog.options = nil
  dialog:Hide()

  if type(fn) == "function" then
    local ok, err = pcall(fn, value)

    if not ok then
      report(err, options.owner, "dialog", accepted and "onAccept" or "onCancel")
    end
  end

  return true
end

function Kit.dialog()
  return dialog
end

local function stackToasts()
  local y = S("kit.toast.top")
  local shown = {}

  for _, toast in ipairs(toasts) do
    if toast:IsShown() then
      shown[#shown + 1] = toast
    end
  end

  sort(shown, function(first, second)
    return first.kitArrival < second.kitArrival
  end)

  for _, toast in ipairs(shown) do
    toast:ClearAllPoints()
    toast:SetPoint("TOP", UIParent, "TOP", 0, -y)
    y = y + toast:GetHeight() + S("kit.spacing")
  end
end

function Kit.dismiss(toast)
  toast:Hide()
  toast.onClick = nil
  stackToasts()
end

local function toastFrame()
  for _, toast in ipairs(toasts) do
    if not toast:IsShown() then
      return toast
    end
  end

  local toast = CreateFrame("Button", nil, UIParent)

  toast:SetFrameStrata("FULLSCREEN_DIALOG")
  Bricks.frame(toast, "small", "bg", "border")
  toast.icon = toast:CreateTexture(nil, "ARTWORK")
  trim(toast.icon)
  toast.title = Bricks.text(toast, "small", "heading")
  toast.title:SetJustifyH("LEFT")
  toast.text = Bricks.text(toast, "normal", "text")
  toast.text:SetJustifyH("LEFT")
  toast:SetScript("OnClick", function(self)
    local fn = self.onClick

    Kit.dismiss(self)

    if type(fn) == "function" then
      local ok, err = pcall(fn)

      if not ok then
        report(err, self.owner, "toast", "onClick")
      end
    end
  end)
  toast:SetScript("OnUpdate", function(self)
    local left = (self.expires or 0) - GetTime()
    local fade = S("kit.toast.fade")

    if left <= 0 then
      Kit.dismiss(self)
    elseif left < fade then
      self:SetAlpha(left / fade)
    end
  end)
  toast:Hide()
  toasts[#toasts + 1] = toast

  return toast
end

function Kit.notify(owner, text, spec)
  if spec and spec.error and not Lib.errorsShown() then
    EbonAPI.Log.trace("error", owner, tostring(text))
    return
  end

  local toast = toastFrame()
  local pad = S("kit.padding")
  local width = S("kit.toast.width")
  local left = pad
  local iconSize = S("kit.toast.icon")

  spec = spec or {}

  local icon = Lib.icon(spec.icon) or EbonAPI:AddonIcon(owner)

  if icon then
    toast.icon:SetTexture(icon)
    toast.icon:SetWidth(iconSize)
    toast.icon:SetHeight(iconSize)
    toast.icon:ClearAllPoints()
    toast.icon:SetPoint("TOPLEFT", toast, "TOPLEFT", pad, -pad)
    toast.icon:Show()
    left = pad * 2 + iconSize
  else
    toast.icon:Hide()
  end

  toast.title:SetWidth(width - left - pad)
  toast.title:SetText(spec.title or owner)
  toast.title:ClearAllPoints()
  toast.title:SetPoint("TOPLEFT", toast, "TOPLEFT", left, -pad)
  toast.text:SetWidth(width - left - pad)
  toast.text:SetText(tostring(text or ""))
  toast.text:ClearAllPoints()
  toast.text:SetPoint("TOPLEFT", toast.title, "BOTTOMLEFT", 0, -S("kit.gap"))
  toast:SetWidth(width)
  toast:SetHeight(max(pad * 2 + (icon and iconSize or 0),
    pad * 2 + (toast.title:GetStringHeight() or 0) + S("kit.gap") + (toast.text:GetStringHeight() or 0)))
  arrivals = arrivals + 1
  toast.kitArrival = arrivals
  toast.expires = GetTime() + (spec.duration or S("kit.toast.duration"))
  toast.onClick = spec.onClick
  toast.owner = owner
  toast:SetAlpha(1)
  toast:Show()
  stackToasts()

  if spec.sound and PlaySound then
    PlaySound(spec.sound)
  end

  return toast
end

function Kit.combat(active)
  for element in pairs(elements) do
    local mode = element.kitWindow and element.spec and element.spec.combat

    if mode == "HIDE" and not element.kitSecure then
      if active then
        element.kitCombatShown = element:IsShown()
        element:Hide()
      elseif element.kitCombatShown then
        element.kitCombatShown = nil
        element:Show()
      end
    elseif mode == "FADE" then
      element:SetAlpha(active and S("kit.combatAlpha") or 1)
    end
  end
end

function Kit.refreshAll(owner)
  for element in pairs(elements) do
    if element.kitTop and (not owner or element.owner == owner) then
      element:Refresh()
    end
  end
end

Bus.on("PLAYER_REGEN_DISABLED", function()
  Kit.combat(true)
end)

Bus.on("PLAYER_REGEN_ENABLED", function()
  local waiting = pending

  pending = {}

  for _, fn in ipairs(waiting) do
    Lib.safeCall(fn)
  end

  Kit.combat(false)
end)

do
local function problemsChanged(event, addon)
  for view, kind in pairs(problemViews) do
    if kind == "band" then
      if not addon or view.addonName == addon then
        view:Refresh()
      end
    elseif (not addon or view.owner == addon) and view.head then
      headBadge(view)
    end
  end
end

EbonAPI:On("PROBLEM", problemsChanged)
EbonAPI:On("PROBLEM_CLOSED", problemsChanged)
EbonAPI:On("ERRORS_SHOWN", function() problemsChanged() end)
end

do
local RESCALE = "EbonAPI.Kit.rescale"

local function remeasure()
  Bus.tick(RESCALE, S("kit.rescale.delay"), function()
    Bus.untick(RESCALE)

    local now = {
      UIParent:GetEffectiveScale(), GetScreenWidth(), GetScreenHeight(),
      Parameters.value(nil, "scale"), GetCVar("uiScale"), GetCVar("useUiScale"),
    }
    local was = Kit.rescaleSeen

    if was then
      local same = true

      for index = 1, 6 do
        if now[index] ~= was[index] then
          same = false
        end
      end

      if same then
        return
      end
    end

    Kit.rescaleSeen = now
    Kit.refreshAll()
  end)
end

Bus.on("UI_SCALE_CHANGED", remeasure)
Bus.on("DISPLAY_SIZE_CHANGED", remeasure)
Bus.on("PLAYER_ENTERING_WORLD", remeasure)

EbonAPI:On("PARAMETER_CHANGED", function(_, name)
  if name == "scale" then
    remeasure()
  end
end)
end

EbonAPI:On("READY", function()
  Kit.refreshAll()
  Kit.applyShortcuts()
end)

local function checkId(owner, id, what)
  if type(id) ~= "string" or not find(id, "^[%w_]+$") then
    error(format("EbonAPI: %s: %s expects an id of letters, digits or _, got %s", owner, what, tostring(id)), 3)
  end
end

function Handle:Window(id, spec)
  checkId(self.addonName, id, "api:Window")

  if spec ~= nil and type(spec) ~= "table" then
    error(format("EbonAPI: %s: api:Window expects a table, got %s", self.addonName, type(spec)), 2)
  end

  validate(self.addonName, "window", spec or {}, 2)

  local window = Kit.window(self.addonName, id, spec or {})

  return window
end

function Handle:Create(kind, parent, spec)
  local element = Kit.create(self.addonName, kind, parent, spec)

  return element
end

function Handle:Elements()
  return Kit.kinds()
end

function Handle:OpenMenu(items, anchor)
  return Kit.openMenu(self.addonName, items, anchor)
end

function Handle:Dialog(spec)
  if type(spec) ~= "table" then
    error(format("EbonAPI: %s: api:Dialog expects a table, got %s", self.addonName, type(spec)), 2)
  end

  local owner = self.addonName
  local choices = nil

  local function text(value, key)
    return key and localized(owner, key) or value
  end

  if type(spec.choices) == "table" then
    choices = {}

    for index, choice in ipairs(spec.choices) do
      if type(choice) ~= "table" then
        error(format("EbonAPI: %s: api:Dialog choices expects tables with text and value, got %s at %d", owner,
          tostring(choice), index), 2)
      end

      choices[index] = { value = choice.value, text = text(tostring(choice.text or ""), choice.key) }
    end
  end

  if spec.content ~= nil and type(spec.content) ~= "function" then
    error(format("EbonAPI: %s: api:Dialog content expects a function, got %s", owner, type(spec.content)), 2)
  end

  return Kit.openDialog({
    owner = owner,
    content = spec.content,
    title = text(spec.title, spec.titleKey),
    text = text(spec.text, spec.textKey),
    accept = text(spec.accept, spec.acceptKey),
    cancel = text(spec.cancel, spec.cancelKey),
    input = spec.input,
    lines = type(spec.lines) == "number" and spec.lines or nil,
    placeholder = text(spec.placeholder, spec.placeholderKey),
    copy = spec.copy ~= nil and tostring(spec.copy) or nil,
    copyButton = text(spec.copyButton, spec.copyButtonKey),
    onSubmit = spec.onSubmit,
    maxLetters = spec.maxLetters,
    danger = spec.danger and true or nil,
    groundAlpha = spec.groundAlpha,
    dock = type(spec.dock) == "table" and spec.dock or nil,
    choices = choices,
    value = spec.value,
    onAccept = spec.onAccept,
    onCancel = spec.onCancel,
    owner = owner,
  })
end

function Handle:Confirm(text, onYes, onNo)
  return self:Dialog({ text = text, accept = L.UI_YES, cancel = L.UI_NO, onAccept = onYes, onCancel = onNo })
end

function Handle:Prompt(text, default, onAccept, onCancel)
  return self:Dialog({
    text = text, input = default or "", accept = L.UI_OK, cancel = L.UI_CANCEL,
    onAccept = onAccept, onCancel = onCancel,
  })
end

function Handle:CopyBox(text, title)
  return Kit.openDialog({ text = title or "", copy = tostring(text or ""), accept = L.UI_CLOSE })
end

function Handle:Copy(text, title)
  local clip = rawget(_G, "CopyToClipboard")

  if type(clip) ~= "function" then
    Handle.CopyBox(self, text, title)

    return false
  end

  clip(text)

  return true
end

function Handle:Notify(text, spec)
  if spec ~= nil and type(spec) ~= "table" then
    error(format("EbonAPI: %s: api:Notify expects a table, got %s", self.addonName, type(spec)), 2)
  end

  return Kit.notify(self.addonName, text, spec)
end

function Handle:AfterCombat(fn)
  if type(fn) ~= "function" then
    error(format("EbonAPI: %s: api:AfterCombat expects a function, got %s", self.addonName, type(fn)), 2)
  end

  local owner = self.addonName

  return afterCombat(function()
    local ok, err = pcall(fn)

    if not ok then
      report(err, owner, "afterCombat", "callback")
    end
  end)
end

function Handle:GetShortcut(id)
  return Kit.shortcut(self.addonName, id)
end

function Handle:SetShortcut(id, key)
  checkId(self.addonName, id, "api:SetShortcut")

  return Kit.setShortcut(self.addonName, id, key)
end

function Handle:RefreshUI()
  Kit.refreshAll(self.addonName)
end
