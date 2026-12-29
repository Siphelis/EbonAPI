local Core = AutoCallboardCore
local L = AutoCallboardLocale
local RT = AutoCallboardRuntime

local BuildMark, ClientData, Crafts, Palette = EbonAPI.BuildMark, EbonAPI.ClientData, EbonAPI.Crafts, EbonAPI.Palette
local P = RT.BoardPanel
local STATE = Core.STATE

local ipairs, next, pairs, tonumber, ceil, concat, format, max, min = ipairs, next, pairs, tonumber, math.ceil, table.concat, string.format, math.max, math.min

local TICK, STEP, HOLD, FLASH, LINGER = "boardCraft", 0.03, 0.9, 0.4, 0.9
local RING, RING_SHARE = 40, 1.18

local seats, ring, job, batch = {}, nil, nil, nil

local function owned(card)
  return GetItemCount(card.recipe.item)
end

local function possible(card)
  return Crafts.Can(card.recipe, card.craft)
end

local function turnsLeft(card)
  return (tonumber(card.quest.max) or 1) - (tonumber(card.quest.done) or 0)
end

local function series(card)
  return max(0, min(possible(card), ceil((card.count * turnsLeft(card) - owned(card)) / card.recipe.made)))
end

local function takeable(card)
  return card.state == STATE.AVAILABLE and not RT.IsRendered(card) and P.Room() > 0
end

function P.CraftLook(card)
  local run, made = job and job.card == card and not job.held and job.run, card.recipe.made
  local can, useful = possible(card), series(card) > 0
  local have, need = can * made, card.count

  if run then have, need = run.done * made, run.total * made end

  return not (run or can > 0 or owned(card) >= card.count), (have >= need and Palette.code("success") or "") .. have .. "/" .. need, useful
end

function P.Seat(face, card)
  seats[face] = card
end

local function paint()
  for face, card in pairs(seats) do
    if face:IsVisible() then face:SetCard(card) end
  end
end

local function light()
  BuildMark.set(ring, false, false)
  BuildMark.fill(ring, nil)
  BuildMark.set(ring, true, true)
end

local function close()
  job = nil
  BuildMark.set(ring, false, false)
  RT.api:Untick(TICK)
  paint()
end

local function place()
  local face = seats[job.seat] == job.card and job.seat:IsVisible() and job.seat

  for each, card in pairs(seats) do face = face or card == job.card and each:IsVisible() and each end

  P.Shown(ring, face)

  if face and ring:GetParent() ~= face then
    ring:SetParent(face)
    ring:SetFrameLevel(face:GetFrameLevel() + 2)
    ring:SetScale(face:GetWidth() * RING_SHARE / RING)
    ring:SetPoint("CENTER", face, "CENTER", 0, 0)
  end
end

local function step()
  local now = GetTime()

  if job.held and not (IsMouseButtonDown("LeftButton") and job.held:IsVisible() and job.held:IsMouseOver()) then
    job.held = nil
    Crafts.Stop()
    paint()
  elseif job.held and now - job.since >= HOLD then
    job.held, job.flash = nil, now
    BuildMark.burst(ring)
    paint()
  end

  if Crafts.run ~= job.run then
    if job.run.done == 0 or job.over and now - job.over >= LINGER then return close() end

    if not job.over then
      job.over = now
      BuildMark.burst(ring)
    end
  elseif not job.held then
    if job.flash and now - job.flash >= FLASH then
      job.flash = nil
      light()
    end

    if not job.flash then BuildMark.fill(ring, Crafts.Share()) end
  end

  place()
end

local function create(card, times, row, held)
  if not Crafts.Start(card.recipe, card.craft, times) then return end

  if not ring then
    ring = CreateFrame("Frame", nil, UIParent)
    ring:SetWidth(RING)
    ring:SetHeight(RING)
    BuildMark.attach(ring, ring, RING, nil, nil, HOLD)
  end

  job = { card = card, run = Crafts.run, seat = row.seat, held = held and row, since = GetTime() }
  batch = { key = card.key, done = tonumber(card.quest.done) or 0 }
  place()
  light()
  paint()
  RT.api:Tick(TICK, STEP, function() P.Guarded(step) end)

  if takeable(card) then P.Act(card) end
end

local function deed(card)
  local run, times = Crafts.run, series(card)

  if run and run.recipe == card.recipe then return L.CRAFT_STOP, Crafts.Stop end

  if times == 0 and card.state == STATE.COMPLETE then return L.CRAFT_CLAIM, function() P.Act(card) end end

  if times == 0 and takeable(card) and owned(card) >= card.count then return L.CRAFT_TAKE, function() P.Act(card) end end

  if not run and (possible(card) > 0 or Crafts.missing[card.recipe.spell]) then
    return possible(card) > 0 and format(L.CRAFT_ONE, card.recipe.made), function(row) create(card, 1, row) end, times
  end
end

local function click(row, mouse, down)
  local card, times = row.card, Crafts.run and 0 or series(row.card)

  if mouse == "RightButton" then return P.OpenCraft(card, row) end

  if down then
    row.began = times > 0

    if row.began then create(card, times, row, true) end
  elseif not row.began then
    local _, act = deed(card)

    if act then act(row) end
  end
end

function P.OnCard(row, seat, other)
  row.seat = seat
  row:RegisterForClicks("LeftButtonDown", "LeftButtonUp", "RightButtonUp")
  row:SetScript("OnClick", function(self, mouse, down)
    if self.card.recipe then
      P.Guarded(click, self, mouse, down)
    elseif other and not down then
      P.Guarded(other, self)
    end
  end)
end

function P.CraftLines(card)
  local recipe, lines, words = card.recipe, {}, {}
  local rounds, label, _, times = ceil(card.count / card.recipe.made), deed(card)

  local function add(text, key)
    if text then lines[#lines + 1], words[#words + 1] = { text, key or "text" }, text end
  end

  add(card.title)
  add(P.Gains(card.quest))
  add(format(L.CRAFT_ASKED, card.count, GetSpellInfo(recipe.spell)))
  add(turnsLeft(card) > 1 and format(L.CRAFT_LEFT, turnsLeft(card)))
  add(L.CRAFT_PARTS, "heading")

  for _, part in ipairs(recipe.parts) do
    local have, need = GetItemCount(part[1]), part[2] * rounds
    local name = ClientData.ItemLink(part[1]) and GetItemInfo(part[1]) or "..."

    add(format("|T%s:14|t %d/%d %s", GetItemIcon(part[1]), have, need, name), have < need and "danger")
  end

  add(L.CRAFT_PLACES[recipe.place])
  add(not GetSpellInfo(card.craft) and format(L.CRAFT_NO_TRADE, card.craft) or Crafts.missing[recipe.spell] and L.CRAFT_NO_RECIPE, "danger")
  add(label, "success")
  add((times or 0) > 0 and format(L.CRAFT_ALL, times * recipe.made), "success")
  add(L.CRAFT_OPTIONS, "muted")

  return lines, concat(words, "\n")
end

function RT.FollowCraft()
  local card = batch and RT.CardOf(batch.key)
  local done = card and tonumber(card.quest.done) or 0

  if not card or done == batch.done then return end

  local ready = Crafts.run and Crafts.run.recipe == card.recipe or owned(card) >= card.count

  batch = done > batch.done and ready and { key = card.key, done = done } or nil

  if batch and takeable(card) and not (RT.IsStarted() and RT.InContent()(card)) then P.Act(card) end
end

RT.api:On("CRAFT_CHANGED", paint)
RT.api:OnEvent("BAG_UPDATE", function()
  if next(seats) then RT.api:After("boardCrafts", 0.05, paint) end
end)
