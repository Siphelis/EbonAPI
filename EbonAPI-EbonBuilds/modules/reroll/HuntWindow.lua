local _, ns = ...

local L = ns.L
local HuntWindow = {}
EbonBuilds.HuntWindow = HuntWindow

local frame = nil
local view = nil
local views = {}

local ORB_ICON = "Interface\\Icons\\INV_Enchant_VoidSphere"
local ARROW_ICON = "Interface\\ChatFrame\\ChatFrameExpandArrow"
local PAD = 18
local RANGE_INSET = 16
local BUTTON_MIN = 110
local FOOTER_GAP = 8
local RULE_TEXTURE = "Interface\\Buttons\\WHITE8X8"
local ENTRY_GAP = 8
local ORB_SIZE = 30
local ARROW_SIZE = 16
local BUILD_COLUMNS = 5
local BUILD_ROWS = 5
local COLUMN_GAP = 16
local SCROLL_ROOM = 40
local BALANCE_WIDTH = 140
local BALANCE_HEIGHT = 22
local WANTED_TITLE_WIDTH = 72
local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local SKIP = function() end
local NOT_REFRESHED = { root = true, range = true, rangeHold = true, costRange = true, costHold = true, buildGrid = true }
local CONFIG = {
  large = { inner = 250, side = 60, margin = 6, buildSide = 60, buildMargin = 6, buildGap = 2 },
  compact = { inner = 264, side = 36, margin = 4, buildSide = 21, buildMargin = 2, buildGap = 1 },
}

local function IsCompact()
  local db = EbonAPIEbonBuildsCharDB
  return db and db.huntCompact == true or false
end

local function N(n)
  return EbonAPI.Format.number(n)
end

local function State()
  return EbonBuilds.Reroll.HuntState()
end

local function Mode(st)
  if st.active then return "running" end
  if st.endReason then return "ended" end
  return "ready"
end

local function StatusText()
  local st = State()
  local mode = Mode(st)
  if mode == "running" then return st.waiting and L.HUNT_WAITING or L.HUNT_RUNNING end
  if mode == "ended" then
    local text = L[st.endReason] or st.endReason
    if st.endArgs then text = string.format(text, unpack(st.endArgs)) end
    if st.blocked and st.wanted > 0 then return text .. "\n" .. st.blocked end
    return text
  end
  if st.wanted == 0 then return L.HUNT_STATE_NONE end
  return st.blocked or L.HUNT_STATE_READY_BODY
end

local function WantedEntries()
  local wl = ns.Wishlist
  local rows = wl and wl.Armed() or {}
  local rr = EbonBuilds.Reroll
  local entries = {}
  for i = 1, #rows do
    local row = rows[i]
    local entry = { spellId = row.sample, quality = row.floor, row = row }
    if row.floor ~= row.qualities[1] then
      entry.min = string.format(L.RARITY_MIN, rr.QualityName(row.floor))
    end
    entries[i] = entry
  end
  return entries
end

local function DrawEntries()
  local st = State()
  local cards = st.drawCards or {}
  local entries = {}
  for i = 1, #cards do
    local c = cards[i]
    local found = c.spellId == st.foundId
    entries[i] = {
      spellId = c.spellId,
      quality = c.quality,
      found = found,
      sacrificed = not found and c.spellId == st.sacrificeId,
    }
  end
  return entries
end

local function Skinned()
  local mark = EbonAPI.EchoMark
  return mark and mark.available and mark.available() and true or false
end

local function Mark(tile, skin, role)
  local mark = EbonAPI.EchoMark
  if skin and role then
    mark.attach(tile, tile.icon, tile.icon:GetWidth(), tile.icon)
    mark.set(tile, role)
    tile._marked = true
  elseif tile._marked then
    mark.set(tile, nil)
    tile._marked = nil
  end
end

local function NewEchoTile(parent, spec)
  local tile = EbonBuilds.Widgets.Kit("echoTile", parent, spec)
  tile:SetWidth(spec.width)
  tile:SetHeight(spec.width)
  tile.SetWidth = SKIP
  tile.SetHeight = SKIP
  return tile
end

local function NewEntry(row, wanted)
  local cfg = view.cfg
  local tile
  tile = NewEchoTile(row, {
    icon = FALLBACK_ICON,
    width = cfg.side,
    size = cfg.side - cfg.margin,
    onClick = function(self, mouse)
      if wanted and mouse == "RightButton" and self._row and not State().active then
        EbonBuilds.Reroll.OpenFloorMenu(self._row)
      end
    end,
    tipFill = function(lines)
      local id = tile._spellId
      if not id then return end
      EbonBuilds.Pe.Rail.EchoTip(id)(lines)
      if tile._min then
        lines:Add(" ")
        lines:Add(tile._min, "muted")
      end
      if tile._row then
        lines:Add(L.HUNT_FLOOR_HINT, "muted")
      end
    end,
  })
  return tile
end

local function Fill(row, pool, entries, wanted)
  local changed = false
  local rail = EbonBuilds.Pe.Rail
  local skin = Skinned()
  for i = 1, #entries do
    local entry = entries[i]
    local tile = pool[i]
    if not tile then
      tile = NewEntry(row, wanted)
      pool[i] = tile
      changed = true
    end
    local host = tile
    if not host:IsShown() then
      host:Show()
      changed = true
    end
    local id = entry.spellId
    local name, _, icon = GetSpellInfo(id)
    local quality = EbonAPI.ClientData.Quality(entry.quality) or rail.EchoQuality(id)
    local key = table.concat({
      tostring(id), tostring(icon), tostring(entry.found), tostring(entry.sacrificed),
      tostring(quality and quality.index), tostring(skin),
    }, ":")
    if tile._key ~= key then
      tile._key = key
      tile:SetData({
        icon = icon or FALLBACK_ICON,
        quality = quality and quality.index + 1 or nil,
        tipTitle = rail.EchoTitle(id, name, quality),
        ring = wanted or nil,
        selected = entry.found == true,
      })
      tile:SetState(entry.sacrificed and "dim" or "normal")
    end
    tile._spellId, tile._min, tile._row = id, entry.min, entry.row
  end
  for i = #entries + 1, #pool do
    local tile = pool[i]
    local host = tile
    if host:IsShown() then
      tile._key = nil
      host:Hide()
      changed = true
    end
  end
  if changed then row:Layout() end
end

local function BuildEntries()
  local owned = EbonAPI.State.GetOwned()
  local entries = {}
  if not owned then return entries end
  local locked = {}
  local lockedState = EbonAPI.State.GetLocked()
  for _, p in ipairs(lockedState and lockedState.perks or {}) do locked[p.spellId] = true end
  local seen = {}
  local rr = EbonBuilds.Reroll
  local rail = EbonBuilds.Pe.Rail
  for _, p in ipairs(owned.perks or {}) do
    local id = p.spellId
    if id and not seen[id] then
      seen[id] = true
      local can = rr.CanSacrifice and rr.CanSacrifice(id) and not locked[id] and true or false
      local quality = rail.EchoQuality(id)
      entries[#entries + 1] = {
        spellId = id,
        can = can,
        locked = locked[id] == true,
        rank = quality and quality.index or 0,
      }
    end
  end
  table.sort(entries, function(a, b)
    if a.locked ~= b.locked then return a.locked end
    if a.rank ~= b.rank then return a.rank > b.rank end
    return a.spellId < b.spellId
  end)
  return entries
end

local function OnPick(tile, button)
  if button ~= "LeftButton" then return end
  local rr = EbonBuilds.Reroll
  if State().active or not rr.SetSacrifice then return end
  local id = tile._spellId
  if not id or not tile._can then return end
  if State().pickId == id then
    rr.SetSacrifice(nil)
  else
    rr.SetSacrifice(id)
  end
end

local function NewBuildTile()
  local tile
  tile = NewEchoTile(view.parts.buildGrid, {
    icon = FALLBACK_ICON,
    width = view.cfg.buildSide,
    size = view.cfg.buildSide - view.cfg.buildMargin,
    onClick = OnPick,
    tipFill = function(lines)
      local id = tile._spellId
      if not id then return end
      EbonBuilds.Pe.Rail.EchoTip(id)(lines)
      if not tile._can then
        lines:Add(" ")
        lines:Add(L.HUNT_PICK_LOCKED, "muted", true)
      end
    end,
  })
  return tile
end

local function FillBuild()
  local rail = EbonBuilds.Pe.Rail
  local entries = BuildEntries()
  local pick = State().pickId
  local skin = Skinned()
  local ids = {}
  for i = 1, #entries do
    ids[i] = entries[i].spellId .. (entries[i].can and "+" or "-")
  end
  local key = table.concat(ids, ",") .. "|" .. tostring(pick) .. "|" .. tostring(skin)
  if key == view.buildKey then return end
  view.buildKey = key
  local buildTiles = view.buildTiles
  for i = 1, #entries do
    local entry = entries[i]
    local tile = buildTiles[i]
    if not tile then
      tile = NewBuildTile()
      buildTiles[i] = tile
    end
    local id = entry.spellId
    local name, _, icon = GetSpellInfo(id)
    local quality = rail.EchoQuality(id)
    local chosen = pick == id
    tile._spellId, tile._can = id, entry.can
    tile:SetData({
      icon = icon or FALLBACK_ICON,
      quality = quality and quality.index + 1 or nil,
      tipTitle = rail.EchoTitle(id, name, quality),
      selected = chosen and not skin,
    })
    tile:SetState(entry.can and "normal" or "dim")
    Mark(tile, skin, chosen and EbonBuilds.Wishlist.RoleOf(id) or nil)
    tile:Show()
  end
  for i = #entries + 1, #buildTiles do
    local tile = buildTiles[i]
    Mark(tile, false, nil)
    tile:Hide()
  end
  EbonAPI.Kit.relayout(view.parts.buildGrid, true)
end

local function OrbText(n)
  return string.format(n == 1 and L.HUNT_ORB_ONE or L.HUNT_ORB_MANY, N(n))
end

local function BudgetBig()
  local remaining = State().remaining
  return string.format(remaining == 1 and L.HUNT_SPEND_ONE or L.HUNT_SPEND_MANY, N(remaining))
end

local function DrawsLine()
  local st = State()
  local one = st.drawsPlanned == 1
  local text = view.compact and (one and L.HUNT_DRAWS_SHORT_ONE or L.HUNT_DRAWS_SHORT_MANY) or (one and L.HUNT_DRAWS_ONE or L.HUNT_DRAWS_MANY)
  return string.format(text, st.drawsPlanned, OrbText(st.cost))
end

local function ButtonText()
  return Mode(State()) == "running" and L.HUNT_STOP_BTN or L.HUNT_START_BTN
end

local function OnButton()
  EbonBuilds.Reroll.ToggleHunt()
end

local function PlaceBalance()
  local parts = view.parts
  local gap = 4
  local width = math.ceil(parts.before.text:GetStringWidth() or 0)
  view.arrow:ClearAllPoints()
  view.arrow:SetPoint("LEFT", parts.balance, "LEFT", width + gap, 0)
  parts.after:ClearAllPoints()
  parts.after:SetPoint("LEFT", parts.balance, "LEFT", width + gap + ARROW_SIZE + gap, 0)
end

local function Rule(parent, width)
  local rule = EbonBuilds.Widgets.Kit("bar", parent, { layout = "NONE", width = width, height = 1 })
  local line = rule:CreateTexture(nil, "ARTWORK")
  line:SetAllPoints(rule)
  line:SetTexture(RULE_TEXTURE)
  EbonAPI.Palette.paint(line, "SetVertexColor", "borderDim")
  return rule
end

local function BuildCountText()
  local owned = EbonAPI.State.GetOwned()
  return string.format(L.HUNT_BUILD_COUNT, owned and owned.perks and #owned.perks or 0)
end

local function SetCompact(on)
  local db = EbonAPIEbonBuildsCharDB
  if db then db.huntCompact = on and true or false end
  HuntWindow.Layout()
end

local function BuildBalance(parts, parent, width)
  parts.balance = EbonBuilds.Widgets.Kit("bar", parent, { layout = "NONE", width = width, height = ARROW_SIZE })
  parts.before = EbonBuilds.Widgets.Kit("text", parts.balance, {
    text = function() return tostring(State().reserve) end,
    color = "muted",
    width = 56,
  })
  parts.before:SetPoint("LEFT", parts.balance, "LEFT", 0, 0)
  view.arrow = parts.balance:CreateTexture(nil, "OVERLAY")
  view.arrow:SetTexture(ARROW_ICON)
  view.arrow:SetWidth(ARROW_SIZE)
  view.arrow:SetHeight(ARROW_SIZE)
  parts.after = EbonBuilds.Widgets.Kit("text", parts.balance, {
    text = function()
      local st = State()
      return tostring(math.max(0, st.reserve - st.remaining))
    end,
    color = "muted",
    width = 56,
  })
end

local function BuildRange(parts, parent, name, holdName, inner, get, onChange)
  local kit = EbonBuilds.Widgets.Kit
  local hold = kit("bar", parent, { layout = "NONE", width = inner, height = 56 })
  local range = kit("range", hold, {
    min = 1, max = 2,
    width = inner - RANGE_INSET * 2,
    get = get,
    onChange = onChange,
  })
  range:ClearAllPoints()
  range:SetPoint("TOP", hold, "TOP", 0, 0)
  local height = math.max(56, math.ceil(range:GetHeight() or 0))
  hold.spec.height = height
  hold:SetHeight(height)
  parts[name], parts[holdName] = range, hold
end

local function BuildFooter(parts, parent, compact, inner)
  local kit = EbonBuilds.Widgets.Kit
  parts.footer = kit("bar", parent, { layout = "NONE", width = inner, height = 24 })
  parts.draws = kit("text", parts.footer, {
    text = DrawsLine,
    color = "muted",
    width = compact and (inner - BUTTON_MIN - FOOTER_GAP) or inner,
  })
  parts.button = kit("button", parts.footer, { text = ButtonText, onClick = OnButton, minWidth = BUTTON_MIN })
  local buttonHeight = math.ceil(parts.button:GetHeight() or 0)
  local drawsHeight = math.ceil(parts.draws:GetHeight() or 0)
  local height = compact and math.max(drawsHeight, buttonHeight) or drawsHeight + FOOTER_GAP + buttonHeight
  parts.footer.spec.height = height
  parts.footer:SetHeight(height)
  parts.draws:SetPoint(compact and "LEFT" or "TOPLEFT", parts.footer, compact and "LEFT" or "TOPLEFT", 0, 0)
  parts.button:SetPoint("BOTTOMRIGHT", parts.footer, "BOTTOMRIGHT", 0, 0)
end

local function BuildState(parts, left, inner)
  local kit = EbonBuilds.Widgets.Kit
  parts.orbs = kit("text", left, {
    width = inner,
    text = function()
      local st = State()
      return string.format(L.HUNT_PROGRESS_ORBS, st.spent, st.spent + st.remaining, st.reserve, st.cost)
    end,
  })
  parts.drawTitle = kit("text", left, { key = "HUNT_LAST_DRAW", color = "muted", width = inner })
  parts.draw = kit("bar", left, { layout = "FLOW", width = inner, spacing = ENTRY_GAP })
end

local function BuildLayout(compact)
  local kit = EbonBuilds.Widgets.Kit
  local cfg = compact and CONFIG.compact or CONFIG.large
  local inner = cfg.inner
  local parts = {}
  view = { cfg = cfg, parts = parts, pools = { wanted = {}, draw = {} }, buildTiles = {}, compact = compact }
  local budget = function() return State().remaining end
  local setBudget = function(_, value) EbonBuilds.Reroll.SetBudget(value) end
  local cost = function() return State().cost end
  local setCost = function(_, value) EbonBuilds.Reroll.SetCost(value) end
  local left
  if compact then
    parts.root = kit("bar", frame, { layout = "VERTICAL", width = inner })
    left = parts.root
    parts.status = kit("status", left, { text = StatusText, width = inner })
    parts.wantedRow = kit("bar", left, { layout = "HORIZONTAL", spacing = ENTRY_GAP })
    parts.wantedTitle = kit("text", parts.wantedRow, { key = "HUNT_RECHERCHE", color = "muted", width = WANTED_TITLE_WIDTH })
    parts.wanted = kit("bar", parts.wantedRow, {
      layout = "FLOW", width = inner - WANTED_TITLE_WIDTH - ENTRY_GAP, spacing = ENTRY_GAP,
    })
    parts.budget = kit("bar", left, { layout = "NONE", width = inner, height = BALANCE_HEIGHT })
    parts.big = kit("text", parts.budget, {
      text = function() return OrbText(State().remaining) end,
      size = "large", color = "heading", width = inner - BALANCE_WIDTH - ENTRY_GAP,
    })
    parts.big:SetPoint("LEFT", parts.budget, "LEFT", 0, 0)
    BuildBalance(parts, parts.budget, BALANCE_WIDTH)
    parts.balance:SetPoint("RIGHT", parts.budget, "RIGHT", 0, 0)
    BuildRange(parts, left, "range", "rangeHold", inner, budget, setBudget)
    parts.costTitle = kit("text", left, { key = "HUNT_ORBS_PER_DRAW", color = "muted", width = inner })
    BuildRange(parts, left, "costRange", "costHold", inner, cost, setCost)
    parts.rule1 = Rule(left, inner)
    parts.buildTitle = kit("text", left, { text = BuildCountText, color = "muted", width = inner })
    parts.buildGrid = kit("bar", left, { layout = "FLOW", width = inner, spacing = cfg.buildGap })
    BuildState(parts, left, inner)
    parts.rule2 = Rule(left, inner)
    BuildFooter(parts, left, true, inner)
    return view
  end
  local textWidth = inner - ORB_SIZE - 6
  parts.root = kit("bar", frame, { layout = "HORIZONTAL", spacing = COLUMN_GAP })
  left = kit("bar", parts.root, { layout = "VERTICAL", width = inner })
  parts.status = kit("status", left, { text = StatusText, width = inner })
  parts.wantedTitle = kit("text", left, { key = "HUNT_RECHERCHE", color = "muted", width = inner })
  parts.wanted = kit("bar", left, { layout = "FLOW", width = inner, spacing = ENTRY_GAP })
  parts.rule1 = Rule(left, inner)
  parts.budget = kit("bar", left, { layout = "HORIZONTAL", width = inner })
  kit("icon", parts.budget, { icon = ORB_ICON, width = ORB_SIZE, size = ORB_SIZE })
  local lines = kit("bar", parts.budget, { layout = "VERTICAL", width = textWidth, spacing = 0 })
  parts.big = kit("text", lines, { text = BudgetBig, size = "large", color = "heading", width = textWidth })
  BuildBalance(parts, lines, textWidth)
  BuildRange(parts, left, "range", "rangeHold", inner, budget, setBudget)
  parts.costTitle = kit("text", left, { key = "HUNT_ORBS_PER_DRAW", color = "muted", width = inner })
  BuildRange(parts, left, "costRange", "costHold", inner, cost, setCost)
  BuildState(parts, left, inner)
  parts.rule2 = Rule(left, inner)
  BuildFooter(parts, left, false, inner)
  local right = kit("bar", parts.root, { layout = "VERTICAL", spacing = EbonAPI.Skins.value("kit.spacing") })
  local grid = kit("group", right, {
    width = BUILD_COLUMNS * cfg.buildSide,
    height = 100,
    scroll = "VERTICAL",
    layout = "FLOW",
    spacing = cfg.buildGap,
  })
  parts.buildGrid = grid
  grid.box:SetBackdrop(nil)
  local frameHeight = (grid.kitChrome or 0) + 2 * EbonAPI.Skins.value("widgets.group.padding")
  local gridWidth = BUILD_COLUMNS * cfg.buildSide + (BUILD_COLUMNS - 1) * cfg.buildGap + SCROLL_ROOM
  grid.spec.width = gridWidth
  grid.spec.height = frameHeight + BUILD_ROWS * cfg.buildSide + (BUILD_ROWS - 1) * cfg.buildGap
  grid:SetWidth(gridWidth)
  grid:SetHeight(grid.spec.height)
  EbonAPI.Kit.relayout(grid, true)
  return view
end

local function Build()
  frame = EbonBuilds.api:Window("hunt", {
    key = "HUNT_TITLE",
    layout = "VERTICAL",
    padding = PAD,
    matter = "wood",
    buttons = {
      { glyph = "left", onClick = function() SetCompact(true) end, tip = function(lines) lines:Add(L.HUNT_VIEW_COMPACT) end },
      { glyph = "right", onClick = function() SetCompact(false) end, tip = function(lines) lines:Add(L.HUNT_VIEW_LARGE) end },
    },
  })
  frame:HookScript("OnHide", function()
    if State().active then EbonBuilds.Reroll.ToggleHunt() end
    EbonBuilds.Reroll.Disarm()
  end)
end

function HuntWindow.IsOpen()
  return frame ~= nil and frame:IsShown() and true or false
end

function HuntWindow.Layout()
  local compact = IsCompact()
  local key = compact and "compact" or "large"
  if not views[key] then
    views[key] = BuildLayout(compact)
  end
  view = views[key]
  for name, other in pairs(views) do
    other.parts.root[name == key and "Show" or "Hide"](other.parts.root)
  end
  view.buildKey = nil
  EbonAPI.Kit.relayout(frame, true)
  HuntWindow.Refresh()
end

local function RefreshParts()
  for name, part in pairs(view.parts) do
    if not NOT_REFRESHED[name] then part:Refresh() end
  end
end

local function Paint()
  if not frame or not frame:IsShown() then return end
  local parts = view.parts
  local st = State()
  local mode = Mode(st)
  local idle = mode ~= "running"
  frame.close[idle and "Show" or "Hide"](frame.close)
  frame.headButtons[1][idle and not view.compact and "Show" or "Hide"](frame.headButtons[1])
  frame.headButtons[2][idle and view.compact and "Show" or "Hide"](frame.headButtons[2])
  frame:kitChain()
  parts.range:SetRange(1, math.max(2, st.reserve), 1)
  if not parts.range.dragging then parts.range:SetValue(st.remaining) end
  parts.costRange:SetRange(1, math.max(2, math.min(100, st.reserve)), 1)
  if not parts.costRange.dragging then parts.costRange:SetValue(st.cost) end
  parts.orbs[mode == "ready" and "Hide" or "Show"](parts.orbs)
  parts.drawTitle[mode == "ready" and "Hide" or "Show"](parts.drawTitle)
  parts.draw[mode == "ready" and "Hide" or "Show"](parts.draw)
  FillBuild()
  Fill(parts.wanted, view.pools.wanted, WantedEntries(), true)
  Fill(parts.draw, view.pools.draw, DrawEntries())
  RefreshParts()
  PlaceBalance()
end

local pending = CreateFrame("Frame")
pending:Hide()
pending:SetScript("OnUpdate", function(self)
  self:Hide()
  Paint()
end)

function HuntWindow.Refresh()
  if not frame or not frame:IsShown() then return end
  pending:Show()
end

if ns.api then
  ns.api:TrackFunction("Hunt.Refresh", Paint)
  ns.api:TrackFunction("Hunt.FillBuild", FillBuild)
  ns.api:TrackFunction("Hunt.Fill", Fill)
  ns.api:TrackFunction("Hunt.Parts", RefreshParts)
  ns.api:TrackFunction("Hunt.Balance", PlaceBalance)
end

function HuntWindow.Close()
  if frame then frame:Hide() end
end

function HuntWindow.Open()
  if not frame then
    Build()
  end
  frame:Show()
  pending:Hide()
  HuntWindow.Layout()
  Paint()
end
