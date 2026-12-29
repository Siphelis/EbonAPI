-- Only adds buttons and sends the same requests as the board's own ones. Nothing of the board or of other addons is changed.
local _, ns = ...

local L = ns.L
local Callboard = EbonAPI.Ebonhold.Callboard()
local PROFESSION, STATE = Callboard.CATEGORY.PROFESSION, Callboard.STATE
-- SETTLE: pause after a new board. ANSWER: how long to wait for the server. Both in seconds.
-- TRIES: how often a quest is tried again before it is skipped.
local SETTLE, ANSWER, TRIES = 0.4, 5, 3
local LAST_WORN_SLOT = 23 -- equipment and the bags themselves
-- Refusals that end everything, and those that only mean the board has changed meanwhile.
local STOPS = { far = L.PD_FAR, dead = L.PD_DEAD, full = L.PD_FULL }
local OUTDATED = { inlog = true, nothing = true, notcomplete = true }

-- queue: the quests to hand in, the first one is being worked on. An empty queue means nothing is running.
-- skipped and completed: what the summary at the end reports.
local queue, skipped, completed = {}, {}, 0
-- waiting: what the run waits for, "board" or "result", or nil if it can go on.
-- nextAt: when to go on, or when the wait is given up.
local waiting, tries, nextAt = nil, 0, 0
-- dirty: the buttons have to be drawn again. allButton: Complete All, created with the first drawing.
local dirty, allButton = false, nil
-- The two buttons of each line, by the line. The board uses its lines again, so the buttons are kept.
local rowButtons = {}
-- AutoCallboard covers the board with its own window. The places for our buttons in it, by its lines,
-- and its own Complete All.
local board = AutoCallboardRuntime and AutoCallboardRuntime.BoardPanel
local cardSpots, pageButton = {}, nil
local driver = CreateFrame("Frame")

-- Worn items do not count, the server could take them once the bags are empty.
function ns.Owned(name)
  local count = GetItemCount(name) or 0
  local _, link = GetItemInfo(name)
  local id = link and tonumber(link:match("item:(%d+)"))

  for slot = 1, LAST_WORN_SLOT do
    if id and GetInventoryItemID("player", slot) == id then count = count - 1 end
  end

  return math.max(0, count)
end

-- The item the quest asks for and how many of it, or nothing if it is no quest for materials.
function ns.Material(quest)
  local each, name = quest.objectives:match("^Bring (%d+) (.+) to the Call Board%.$")
  return name, tonumber(each)
end

-- How often the quest can be handed in now. Without a name it is no quest for materials, or one that costs gold.
local function times(quest)
  local name, each = ns.Material(quest)

  if not name or quest.category ~= PROFESSION or quest.cost > 0 then return 0 end

  local have = ns.Owned(name)
  return math.max(0, math.min(quest.max - quest.done, math.floor(have / each))), name, each, have
end

-- Pauses the run until the answer is there or the seconds are over.
local function wait(what, seconds)
  waiting, nextAt = what, GetTime() + seconds
end

-- Ends the run and reports how many were completed, what was skipped and why it stopped.
local function stop(reason)
  local text = L.PD_COMPLETED:format(completed)
  if #skipped > 0 then text = text .. " " .. L.PD_SKIPPED:format(table.concat(skipped, ", ")) end
  if reason then text = text .. " " .. L.PD_STOPPED:format(reason) end
  ns.api:Notify(text)
  queue, dirty = {}, true
end

-- Goes on with the next quest, or ends the run after the last one.
local function nextQuest()
  table.remove(queue, 1)
  tries = 0
  wait(nil, 0)
  if not queue[1] then stop() end
end

-- Gives up on the current quest and names it in the summary.
local function skip()
  skipped[#skipped + 1] = queue[1].title
  nextQuest()
end

-- Asks for a fresh board and looks again.
local function retry()
  tries = tries + 1
  if tries > TRIES then return skip() end
  wait("board", ANSWER)
  Callboard.Request()
end

-- Does the next thing for the current quest: accept it, claim it, or look again if the board is not that far.
local function step()
  local job = queue[1]
  local quest = Callboard.GetQuest(job.id)

  -- Gone, done as often as wanted, or no materials left.
  if not quest or quest.done >= job.goal or times(quest) == 0 then return nextQuest() end

  if quest.state == STATE.AVAILABLE then
    Callboard.Accept(quest.questId)
  elseif quest.state == STATE.COMPLETE then
    Callboard.Claim(quest.questId)
  else
    retry()
  end
end

-- Starts a run for these quests, each one once or as often as possible.
local function start(quests, once)
  if queue[1] then return end

  skipped, completed, tries = {}, 0, 0

  for _, quest in ipairs(quests) do
    local count = times(quest)
    if count > 0 then
      queue[#queue + 1] = { id = quest.questId, title = quest.title, goal = quest.done + (once and 1 or count) }
    end
  end

  if queue[1] then wait(nil, 0) end
  dirty = true
end

-- Other addons may accept or claim too. Their requests are awaited like our own, so nothing is sent twice.
local function onRequest()
  if queue[1] then wait("result", ANSWER) end
end
hooksecurefunc(Callboard, "Accept", onRequest)
hooksecurefunc(Callboard, "Claim", onRequest)

-- Every answer of the server arrives here: a new board, or the result of a request.
Callboard.OnChanged(function(event, result)
  dirty = true

  if not queue[1] then return end

  if event == "board" then
    -- The pause lets other addons react to the new board first.
    if waiting == "board" then wait(nil, SETTLE) end
  elseif result.op == "accept" or result.op == "claim" then
    -- It worked: count it and wait for the board that shows it.
    if result.ok then
      if result.op == "claim" then completed = completed + result.count end
      tries = 0
      wait("board", ANSWER)
    elseif STOPS[result.reason] then
      -- Nothing else would work either, so end the run.
      stop(STOPS[result.reason])
    elseif result.questId == queue[1].id and not OUTDATED[result.reason] then
      -- Only this quest is refused, go on with the next one.
      skip()
    else
      -- The board was outdated, or the answer belongs to another addon's request.
      retry()
    end
  end
end)

-- A button of EbonAPI's Kit, so it follows the player's skin. The Kit asks for text and state when it refreshes.
local function button(parent, onClick, tip)
  local new = ns.api:Create("button", parent, { height = 18, onClick = onClick, tip = tip,
    text = function(self) return self.caption end, disabled = function(self) return self.blocked end })
  new:SetPadding(6)
  new:SetFrameLevel(parent:GetFrameLevel() + 5)
  return new
end

-- Sets text and state of a button and draws it.
local function paintButton(target, text, enabled)
  target.caption, target.blocked = text, not enabled
  target:Refresh()
end

-- One of the two buttons in a line. The tooltip says what a click hands in.
local function rowButton(row, once)
  return button(row, function() start({ row.quest }, once) end, function(lines)
    local count, name, each, have = times(row.quest)
    if once then count = math.min(count, 1) end
    lines:Add(once and L.PD_ONCE_TIP or L.PD_ALL_TIP)
    lines:Add(L.PD_HANDS_IN:format(count * (each or 0), name or "", have or 0), "muted")
  end)
end

-- Draws the buttons of one line and returns them. What they show depends on the materials and on what is left for today:
--   not enough materials:              only "3/5", disabled (have / needed for one time)
--   enough for at least one time:      "1x" and "All 3x" (as often as materials and quest allow)
--   enough, but nothing left to do:    only "All 0x", disabled
-- While a run is going, all of them are disabled.
local function paintButtons(row)
  local count, name, each, have = times(row.quest)
  local buttons = rowButtons[row]

  -- No quest for materials: the line may have had buttons for the quest it showed before.
  if not name then
    if buttons then buttons.once:Hide() buttons.all:Hide() end
    return
  end

  -- First time this line shows such a quest.
  if not buttons then
    buttons = { once = rowButton(row, true), all = rowButton(row) }
    buttons.once:SetPoint("RIGHT", buttons.all, "LEFT", -2, 0)
    rowButtons[row] = buttons
  end

  -- The right button is always there, as All or as the count of materials. 1x only shows if it can be used.
  paintButton(buttons.once, "1x", not queue[1])
  paintButton(buttons.all, (count > 0 or have >= each) and L.PD_ALL:format(count) or ("%d/%d"):format(have, each),
    count > 0 and not queue[1])
  if count > 0 then buttons.once:Show() else buttons.once:Hide() end
  buttons.all:Show()
  return buttons
end

-- A line of ProjectEbonhold's own board.
local function paintRow(row)
  local buttons = paintButtons(row)
  if not buttons then return end

  -- The title ends where another addon has put its own control, so stay left of that too.
  local right, titleRight = row:GetRight(), row.title:GetRight()
  buttons.all:ClearAllPoints()
  buttons.all:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -(right and titleRight and right - titleRight or 12), 5)
end

-- A line of AutoCallboard's list. Its texts end left of our buttons, or where AutoCallboard ends them itself.
local function paintCard(row, spot)
  -- Quests that are not on the board today have no state.
  spot.quest = row.card.state and Callboard.GetQuest(row.card.quest.questId)
  local buttons = spot.quest and paintButtons(spot)
  if buttons then spot:Show() else spot:Hide() end

  local edge = row.loop
  if buttons then
    buttons.all:SetPoint("RIGHT", row.loop, "LEFT", -4, 0)
    edge = buttons.once:IsShown() and buttons.once or buttons.all
  end
  row.name:SetPoint("RIGHT", edge, "LEFT", -4, 0)
  row.sub:SetPoint("RIGHT", edge, "LEFT", -4, 0)
end

-- The profession quests of the last board the server has sent, or an empty list.
function ns.ProfessionQuests()
  return Callboard.board and Callboard.board.byCategory[PROFESSION] or {}
end

local function newAllButton(parent)
  return button(parent, function()
    if queue[1] then stop(L.PD_CANCELLED) else start(ns.ProfessionQuests()) end
  end, function(lines)
    lines:Add(L.PD_COMPLETE_ALL_TIP, "text", true)
  end)
end

-- Complete All is disabled if nothing can be handed in, and reads Stop while a run is going.
local function paintAllButton(target, shown)
  -- The number: every hand-in that is possible now, over all profession quests.
  -- Quests that share a material each count it for themselves, so it can be too high.
  local total = 0
  for _, quest in ipairs(ns.ProfessionQuests()) do total = total + (times(quest)) end
  paintButton(target, queue[1] and L.PD_STOP or L.PD_COMPLETE_ALL:format(total), queue[1] or total > 0)
  if shown then target:Show() else target:Hide() end
end

-- Draws our buttons in the window of AutoCallboard.
local function paintPage()
  local page = board.page

  if not page or not page:IsVisible() then return end

  for row, spot in pairs(cardSpots) do
    if row.name and row:IsVisible() then paintCard(row, spot) end
  end

  if not pageButton then
    pageButton = newAllButton(page)
    -- The right end of the bar with the search. Map and List are there on other tabs, but professions have no map.
    pageButton:SetPoint("RIGHT", page, "TOPLEFT", board.WIDE - 6, -18)
  end
  paintAllButton(pageButton, board.state.tab == PROFESSION)
end

-- Draws our buttons on ProjectEbonhold's own board. AutoCallboard hides that board behind its window.
-- Complete All shows on every page with a profession quest.
local function paintBoard()
  local frame = EbonholdCallboardFrame

  if not frame or not frame:IsVisible() then return end

  -- Only lines that are in use have a quest.
  local onPage = false
  for _, row in ipairs({ frame.content:GetChildren() }) do
    if row.quest and row.title and row:IsShown() then
      paintRow(row)
      onPage = onPage or row.quest.category == PROFESSION
    end
  end

  local travel = frame.panel.travel
  if not allButton then
    allButton = newAllButton(frame.panel.strip)
    -- Profession quests have no waystone, so the place of the travel button is free.
    allButton:SetAllPoints(travel)
  end

  paintAllButton(allButton, onPage and not travel:IsShown())
end

-- Drawing one frame later puts it after everything other addons do to the refreshed board.
hooksecurefunc(EbonAPI.Ebonhold.CallboardUI(), "Refresh", function() dirty = true end)

-- Materials that come, go or are put on change what the buttons show.
driver:RegisterEvent("BAG_UPDATE")
driver:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
driver:SetScript("OnEvent", function() dirty = true end)
-- The heartbeat: moves the run on when its pause is over, and draws at most once per frame.
driver:SetScript("OnUpdate", function()
  if queue[1] and GetTime() >= nextAt then
    -- Still waiting means that no answer came in time.
    if waiting then retry() else step() end
  end

  if dirty then
    dirty = false
    if board then paintPage() end
    paintBoard()
  end
end)

-- Modules load by name, so AutoCallboard is already here. It builds its lines when they are first shown.
if board then
  -- Every line that can create an item passes here. Only those of the large list get a second click handler, and
  -- the list of chosen contracts, which also gets one, has no name in its lines.
  hooksecurefunc(board, "OnCard", function(row, _, other)
    if not other then return end
    local spot = CreateFrame("Frame", nil, row)
    spot:SetAllPoints(row)
    cardSpots[row] = spot
  end)
  -- A line shows another contract, also while scrolling.
  hooksecurefunc(board, "Seat", function() dirty = true end)
  -- The tab has changed.
  hooksecurefunc(board, "Paint", function() dirty = true end)
end
