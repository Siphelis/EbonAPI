local _, ns = ...

local L = ns.L
local HuntWindow = {}
EbonBuilds.HuntWindow = HuntWindow

local frame = nil
local parts = nil
local pools = { wanted = {}, draw = {} }

local ORB_ICON = "Interface\\Icons\\INV_Enchant_VoidSphere"
local ARROW_ICON = "Interface\\ChatFrame\\ChatFrameExpandArrow"
local INNER = 250
local PAD = 18
local RANGE_INSET = 16
local BUTTON_MIN = 110
local FOOTER_GAP = 8
local RULE_TEXTURE = "Interface\\Buttons\\WHITE8X8"
local ENTRY_GAP = 8
local ORB_SIZE = 30
local ARROW_SIZE = 16
local arrowTexture = nil
local BUILD_COLUMNS = 5
local BUILD_ROWS = 5
local BUILD_GAP = 2
local BUILD_MARGIN = 6
local COLUMN_GAP = 16
local SCROLL_ROOM = 40
local BUILD_SIDE = 60
local columns = nil
local FALLBACK_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local SKIP = function() end
local buildTiles = {}
local buildKey = nil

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
    local entry = { spellId = row.sample, quality = row.floor }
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
  tile:SetWidth(BUILD_SIDE)
  tile:SetHeight(BUILD_SIDE)
  tile.SetWidth = SKIP
  tile.SetHeight = SKIP
  return tile
end

local function NewEntry(row)
  local tile
  tile = NewEchoTile(row, {
    icon = FALLBACK_ICON,
    width = BUILD_SIDE,
    size = BUILD_SIDE - BUILD_MARGIN,
    tipFill = function(lines)
      local id = tile._spellId
      if not id then return end
      EbonBuilds.Pe.Rail.EchoTip(id)(lines)
      if tile._min then
        lines:Add(" ")
        lines:Add(tile._min, "muted")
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
      tile = NewEntry(row)
      pool[i] = tile
      changed = true
    end
    if not tile:IsShown() then
      tile:Show()
      changed = true
    end
    local id = entry.spellId
    local name, _, icon = GetSpellInfo(id)
    local quality = EbonAPI.ClientData.Quality(entry.quality) or rail.EchoQuality(id)
    local role = wanted and EbonBuilds.Wishlist.RoleOf(id) or nil
    local key = table.concat({
      tostring(id), tostring(icon), tostring(entry.found), tostring(entry.sacrificed),
      tostring(quality and quality.index), tostring(role), tostring(skin),
    }, ":")
    if tile._key ~= key then
      tile._key = key
      tile:SetData({
        icon = icon or FALLBACK_ICON,
        quality = quality and quality.index + 1 or nil,
        tipTitle = rail.EchoTitle(id, name, quality),
        selected = wanted and not skin or entry.found == true,
      })
      tile:SetState(entry.sacrificed and "dim" or "normal")
      Mark(tile, skin, role)
    end
    tile._spellId, tile._min = id, entry.min
  end
  for i = #entries + 1, #pool do
    local tile = pool[i]
    if tile:IsShown() then
      Mark(tile, false, nil)
      tile._key = nil
      tile:Hide()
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
  tile = NewEchoTile(parts.buildGrid, {
    icon = FALLBACK_ICON,
    width = BUILD_SIDE,
    size = BUILD_SIDE - BUILD_MARGIN,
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
  if key == buildKey then return end
  buildKey = key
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
  EbonAPI.Kit.relayout(parts.buildGrid, true)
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
  return string.format(st.drawsPlanned == 1 and L.HUNT_DRAWS_ONE or L.HUNT_DRAWS_MANY, st.drawsPlanned, OrbText(st.cost))
end

local function ButtonText()
  return Mode(State()) == "running" and L.HUNT_STOP_BTN or L.HUNT_START_BTN
end

local function OnButton()
  EbonBuilds.Reroll.ToggleHunt()
end

local function PlaceBalance()
  local gap = 4
  local width = math.ceil(parts.before.text:GetStringWidth() or 0)
  arrowTexture:ClearAllPoints()
  arrowTexture:SetPoint("LEFT", parts.balance, "LEFT", width + gap, 0)
  parts.after:ClearAllPoints()
  parts.after:SetPoint("LEFT", parts.balance, "LEFT", width + gap + ARROW_SIZE + gap, 0)
end

local function Rule(parent)
  local rule = EbonBuilds.Widgets.Kit("bar", parent, { layout = "NONE", width = INNER, height = 1 })
  local line = rule:CreateTexture(nil, "ARTWORK")
  line:SetAllPoints(rule)
  line:SetTexture(RULE_TEXTURE)
  EbonAPI.Palette.paint(line, "SetVertexColor", "borderDim")
  return rule
end

local function Build()
  local kit = EbonBuilds.Widgets.Kit
  frame = EbonBuilds.api:Window("hunt", { key = "HUNT_TITLE", layout = "VERTICAL", padding = PAD, matter = "wood" })
  frame:HookScript("OnHide", function()
    if State().active then EbonBuilds.Reroll.ToggleHunt() end
    EbonBuilds.Reroll.Disarm()
  end)
  local textWidth = INNER - ORB_SIZE - 6
  parts = {}
  columns = kit("bar", frame, { layout = "HORIZONTAL", spacing = COLUMN_GAP })
  local left = kit("bar", columns, { layout = "VERTICAL", width = INNER })
  parts.status = kit("status", left, { text = StatusText, width = INNER })
  parts.wantedTitle = kit("text", left, { key = "HUNT_RECHERCHE", color = "muted", width = INNER })
  parts.wanted = kit("bar", left, { layout = "FLOW", width = INNER, spacing = ENTRY_GAP })
  parts.rule1 = Rule(left)
  parts.budget = kit("bar", left, { layout = "HORIZONTAL", width = INNER })
  kit("icon", parts.budget, { icon = ORB_ICON, width = ORB_SIZE, size = ORB_SIZE })
  local lines = kit("bar", parts.budget, { layout = "VERTICAL", width = textWidth, spacing = 0 })
  parts.big = kit("text", lines, { text = BudgetBig, size = "large", color = "heading", width = textWidth })
  parts.balance = kit("bar", lines, { layout = "NONE", width = textWidth, height = ARROW_SIZE })
  parts.before = kit("text", parts.balance, {
    text = function() return tostring(State().reserve) end,
    color = "muted",
    width = 56,
  })
  parts.before:SetPoint("LEFT", parts.balance, "LEFT", 0, 0)
  arrowTexture = parts.balance:CreateTexture(nil, "OVERLAY")
  arrowTexture:SetTexture(ARROW_ICON)
  arrowTexture:SetWidth(ARROW_SIZE)
  arrowTexture:SetHeight(ARROW_SIZE)
  parts.after = kit("text", parts.balance, {
    text = function()
      local st = State()
      return tostring(math.max(0, st.reserve - st.remaining))
    end,
    color = "muted",
    width = 56,
  })
  parts.rangeHold = kit("bar", left, { layout = "NONE", width = INNER, height = 56 })
  parts.range = kit("range", parts.rangeHold, {
    min = 1, max = 2,
    width = INNER - RANGE_INSET * 2,
    get = function() return State().remaining end,
    onChange = function(_, value) EbonBuilds.Reroll.SetBudget(value) end,
  })
  parts.orbs = kit("text", left, {
    width = INNER,
    text = function()
      local st = State()
      return string.format(L.HUNT_PROGRESS_ORBS, st.spent, st.spent + st.remaining, st.reserve, st.cost)
    end,
  })
  parts.drawTitle = kit("text", left, { key = "HUNT_LAST_DRAW", color = "muted", width = INNER })
  parts.draw = kit("bar", left, { layout = "FLOW", width = INNER, spacing = ENTRY_GAP })
  parts.range:ClearAllPoints()
  parts.range:SetPoint("TOP", parts.rangeHold, "TOP", 0, 0)
  local holdHeight = math.max(56, math.ceil(parts.range:GetHeight() or 0))
  parts.rangeHold.spec.height = holdHeight
  parts.rangeHold:SetHeight(holdHeight)
  parts.rule2 = Rule(left)
  parts.footer = kit("bar", left, { layout = "NONE", width = INNER, height = 24 })
  parts.draws = kit("text", parts.footer, { text = DrawsLine, color = "muted", width = INNER })
  parts.button = kit("button", parts.footer, { text = ButtonText, onClick = OnButton, minWidth = BUTTON_MIN })
  local drawsHeight = math.ceil(parts.draws:GetHeight() or 0)
  local footerHeight = drawsHeight + FOOTER_GAP + math.ceil(parts.button:GetHeight() or 0)
  parts.footer.spec.height = footerHeight
  parts.footer:SetHeight(footerHeight)
  parts.draws:SetPoint("TOPLEFT", parts.footer, "TOPLEFT", 0, 0)
  parts.button:SetPoint("BOTTOMRIGHT", parts.footer, "BOTTOMRIGHT", 0, 0)
  local right = kit("bar", columns, { layout = "VERTICAL", spacing = EbonAPI.Skins.value("kit.spacing") })
  parts.buildGrid = kit("group", right, {
    width = BUILD_COLUMNS * BUILD_SIDE,
    height = 100,
    scroll = "VERTICAL",
    layout = "FLOW",
    spacing = BUILD_GAP,
  })
  local grid = parts.buildGrid
  grid.box:SetBackdrop(nil)
  local frameHeight = (grid.kitChrome or 0) + 2 * EbonAPI.Skins.value("widgets.group.padding")
  local gridWidth = BUILD_COLUMNS * BUILD_SIDE + (BUILD_COLUMNS - 1) * BUILD_GAP + SCROLL_ROOM
  grid.spec.width = gridWidth
  grid.spec.height = frameHeight + BUILD_ROWS * BUILD_SIDE + (BUILD_ROWS - 1) * BUILD_GAP
  grid:SetWidth(gridWidth)
  grid:SetHeight(grid.spec.height)
  EbonAPI.Kit.relayout(grid, true)
end

function HuntWindow.IsOpen()
  return frame ~= nil and frame:IsShown() and true or false
end

local function RefreshParts()
  for name, part in pairs(parts) do
    if name ~= "range" and name ~= "rangeHold" and name ~= "buildGrid" then part:Refresh() end
  end
end

local function Paint()
  if not frame or not frame:IsShown() then return end
  local st = State()
  local mode = Mode(st)
  frame.close[mode == "running" and "Hide" or "Show"](frame.close)
  parts.range:SetRange(1, math.max(2, st.reserve), 1)
  if not parts.range.dragging then parts.range:SetValue(st.remaining) end
  parts.orbs[mode == "ready" and "Hide" or "Show"](parts.orbs)
  parts.drawTitle[mode == "ready" and "Hide" or "Show"](parts.drawTitle)
  parts.draw[mode == "ready" and "Hide" or "Show"](parts.draw)
  FillBuild()
  Fill(parts.wanted, pools.wanted, WantedEntries(), true)
  Fill(parts.draw, pools.draw, DrawEntries())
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
  Paint()
end
