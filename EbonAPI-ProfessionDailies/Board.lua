-- Only adds buttons and sends the same requests as the board's own ones. Nothing of the board or of other addons is changed.
local _, ns = ...

local L = ns.L
local Callboard = EbonAPI.Ebonhold.Callboard()
local PROFESSION, STATE = Callboard.CATEGORY.PROFESSION, Callboard.STATE
local SETTLE, ANSWER, TRIES = 0.4, 5, 3
local LAST_WORN_SLOT = 23 -- equipment and the bags themselves
-- Refusals that end everything, and those that only mean the board has changed meanwhile.
local STOPS = { far = L.PD_FAR, dead = L.PD_DEAD, full = L.PD_FULL }
local OUTDATED = { inlog = true, nothing = true, notcomplete = true }

local queue, skipped, completed = {}, {}, 0
local waiting, tries, nextAt = nil, 0, 0
local dirty, allButton = false, nil
local rowButtons = {}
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

local function wait(what, seconds)
  waiting, nextAt = what, GetTime() + seconds
end

local function stop(reason)
  local text = L.PD_COMPLETED:format(completed)
  if #skipped > 0 then text = text .. " " .. L.PD_SKIPPED:format(table.concat(skipped, ", ")) end
  if reason then text = text .. " " .. L.PD_STOPPED:format(reason) end
  ns.api:Notify(text)
  queue, dirty = {}, true
end

local function nextQuest()
  table.remove(queue, 1)
  tries = 0
  wait(nil, 0)
  if not queue[1] then stop() end
end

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

local function step()
  local job = queue[1]
  local quest = Callboard.GetQuest(job.id)

  if not quest or quest.done >= job.goal or times(quest) == 0 then return nextQuest() end

  if quest.state == STATE.AVAILABLE then
    Callboard.Accept(quest.questId)
  elseif quest.state == STATE.COMPLETE then
    Callboard.Claim(quest.questId)
  else
    retry()
  end
end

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

Callboard.OnChanged(function(event, result)
  dirty = true

  if not queue[1] then return end

  if event == "board" then
    -- The pause lets other addons react to the new board first.
    if waiting == "board" then wait(nil, SETTLE) end
  elseif result.op == "accept" or result.op == "claim" then
    if result.ok then
      if result.op == "claim" then completed = completed + result.count end
      tries = 0
      wait("board", ANSWER)
    elseif STOPS[result.reason] then
      stop(STOPS[result.reason])
    elseif result.questId == queue[1].id and not OUTDATED[result.reason] then
      skip()
    else
      retry()
    end
  end
end)

local function button(parent, onClick, tip)
  local new = ns.api:Create("button", parent, { height = 18, onClick = onClick, tip = tip,
    text = function(self) return self.caption end, disabled = function(self) return self.blocked end })
  new:SetPadding(6)
  new:SetFrameLevel(parent:GetFrameLevel() + 5)
  return new
end

local function paintButton(target, text, enabled)
  target.caption, target.blocked = text, not enabled
  target:Refresh()
end

local function rowButton(row, once)
  return button(row, function() start({ row.quest }, once) end, function(lines)
    local count, name, each, have = times(row.quest)
    if once then count = math.min(count, 1) end
    lines:Add(once and L.PD_ONCE_TIP or L.PD_ALL_TIP)
    lines:Add(L.PD_HANDS_IN:format(count * (each or 0), name or "", have or 0), "muted")
  end)
end

local function paintRow(row)
  local count, name, each, have = times(row.quest)
  local buttons = rowButtons[row]

  if not name then
    if buttons then buttons.once:Hide() buttons.all:Hide() end
    return
  end

  if not buttons then
    buttons = { once = rowButton(row, true), all = rowButton(row) }
    buttons.once:SetPoint("RIGHT", buttons.all, "LEFT", -2, 0)
    rowButtons[row] = buttons
  end

  paintButton(buttons.once, "1x", not queue[1])
  paintButton(buttons.all, (count > 0 or have >= each) and L.PD_ALL:format(count) or ("%d/%d"):format(have, each),
    count > 0 and not queue[1])
  if count > 0 then buttons.once:Show() else buttons.once:Hide() end
  buttons.all:Show()

  -- The title ends where another addon has put its own control, so stay left of that too.
  local right, titleRight = row:GetRight(), row.title:GetRight()
  buttons.all:ClearAllPoints()
  buttons.all:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -(right and titleRight and right - titleRight or 12), 5)
end

function ns.ProfessionQuests()
  return Callboard.board and Callboard.board.byCategory[PROFESSION] or {}
end

local function paint()
  local frame = EbonholdCallboardFrame

  if not frame or not frame:IsVisible() then return end

  local onPage = false
  for _, row in ipairs({ frame.content:GetChildren() }) do
    if row.quest and row.title and row:IsShown() then
      paintRow(row)
      onPage = onPage or row.quest.category == PROFESSION
    end
  end

  local travel = frame.panel.travel
  if not allButton then
    allButton = button(frame.panel.strip, function()
      if queue[1] then stop(L.PD_CANCELLED) else start(ns.ProfessionQuests()) end
    end, function(lines)
      lines:Add(L.PD_COMPLETE_ALL_TIP, "text", true)
    end)
    -- Profession quests have no waystone, so the place of the travel button is free.
    allButton:SetAllPoints(travel)
  end

  local total = 0
  for _, quest in ipairs(ns.ProfessionQuests()) do total = total + (times(quest)) end
  paintButton(allButton, queue[1] and L.PD_STOP or L.PD_COMPLETE_ALL:format(total), queue[1] or total > 0)
  if onPage and not travel:IsShown() then allButton:Show() else allButton:Hide() end
end

-- Drawing one frame later puts it after everything other addons do to the refreshed board.
hooksecurefunc(EbonAPI.Ebonhold.CallboardUI(), "Refresh", function() dirty = true end)

driver:RegisterEvent("BAG_UPDATE")
driver:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
driver:SetScript("OnEvent", function() dirty = true end)
driver:SetScript("OnUpdate", function()
  if queue[1] and GetTime() >= nextAt then
    if waiting then retry() else step() end
  end

  if dirty then
    dirty = false
    paint()
  end
end)
