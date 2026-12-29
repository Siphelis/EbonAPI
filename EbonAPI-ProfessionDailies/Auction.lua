-- The Dailies tab of the auction house: what the open profession quests still need, with buttons to buy it.
local _, ns = ...

local L = ns.L
local Callboard = EbonAPI.Ebonhold.Callboard()
-- Visible lines, their height, and the seconds between two requests for the board.
local ROWS, ROW_HEIGHT, BOARD_PAUSE = 15, 20, 10
local UNKNOWN_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

-- rows: the quests to show. lines: the frames that show them. auctionTab: our tab, once it is created.
-- liveSearch: the item to show in the Browse tab. boardAskedAt: when the board was asked for last.
local rows, lines, auctionTab, liveSearch, boardAskedAt = {}, {}, nil, nil, nil

-- Same size as the auction house, because it is shown inside it.
local frame = CreateFrame("Frame", "EbonAPIProfessionDailiesFrame", UIParent)
frame:SetWidth(832)
frame:SetHeight(447)
frame:EnableMouse(true)
frame:Hide()

-- Dark background behind the list.
local shade = frame:CreateTexture(nil, "BACKGROUND")
shade:SetPoint("TOPLEFT", 18, -74)
shade:SetPoint("BOTTOMRIGHT", -10, 40)
shade:SetTexture(0, 0, 0, 0.85)

-- A text of the given font.
local function label(parent, font, justify)
  local text = parent:CreateFontString(nil, "ARTWORK", font)
  text:SetJustifyH(justify or "LEFT")
  return text
end

local title = label(frame, "GameFontNormal")
title:SetPoint("TOP", 0, -18)
title:SetText(L.PD_TITLE)

-- What is going on at the moment, above the hint for the whole tab.
local status = label(frame, "GameFontHighlightSmall")
status:SetPoint("BOTTOMLEFT", 190, 26)
status:SetWidth(460)

local hint = label(frame, "GameFontDisableSmall")
hint:SetPoint("BOTTOMLEFT", 190, 12)
hint:SetWidth(460)

-- A button in the lower right corner, x from the right edge.
local function bottomButton(x)
  local button = CreateFrame("Button", nil, frame, "UIPanelButtonTemplate")
  button:SetWidth(80)
  button:SetHeight(22)
  button:SetPoint("BOTTOMRIGHT", x, 14)
  return button
end

local scanButton, buyAllButton = bottomButton(-88), bottomButton(-8)
buyAllButton:SetText(L.PD_BUY_ALL)

-- Title, position, width and alignment of each column.
local COLUMNS = { { L.PD_ITEM, 24, 350 }, { L.PD_HAVE, 384, 70, "RIGHT" }, { L.PD_PRICE, 464, 115, "RIGHT" },
  { L.PD_STATUS, 594, 120 } }

-- The texts of one line, also used for the header.
local function columns(parent, font)
  local cells = {}
  for index, column in ipairs(COLUMNS) do
    cells[index] = label(parent, font, column[4])
    cells[index]:SetPoint("LEFT", column[2], 0)
    cells[index]:SetWidth(column[3])
    cells[index]:SetHeight(12) -- one line, longer texts are cut
  end
  return cells
end

local header = CreateFrame("Frame", nil, frame)
header:SetPoint("TOPLEFT", 22, -76)
header:SetWidth(770)
header:SetHeight(ROW_HEIGHT)
for index, cell in ipairs(columns(header, "GameFontNormalSmall")) do cell:SetText(COLUMNS[index][1]) end

-- Shows a message at the bottom of the tab.
function ns.Status(text)
  status:SetText(text or "")
end

-- Profession quests that can still be done today.
local function entries()
  local list = {}

  for _, quest in ipairs(ns.ProfessionQuests()) do
    if quest.done < quest.max then
      local name, each = ns.Material(quest)
      -- A quest that names no material has no need, it is only listed.
      local need = name and each * (quest.max - quest.done)
      local have = name and ns.Owned(name) + (ns.db.char.mail[name] or 0)
      list[#list + 1] = { quest = quest, name = name, need = need, have = have,
        missing = name and math.max(0, need - have) or 0,
        profession = (quest.description or ""):match("The (%a+) guild") or "" }
    end
  end

  -- By profession, then in a fixed order.
  table.sort(list, function(a, b)
    if a.profession ~= b.profession then return a.profession < b.profession end
    return a.quest.questId < b.quest.questId
  end)

  return list
end

-- What still waits in the mailbox, because bought items only count as owned once they are collected.
local function readMail()
  local shown, total = GetInboxNumItems()
  local mail = {}

  for index = 1, shown do
    for slot = 1, ATTACHMENTS_MAX_RECEIVE do
      local name, _, count = GetInboxItem(index, slot)
      if name then mail[name] = (mail[name] or 0) + count end
    end
  end

  -- The client only sees the first mails, older bought items may be behind them.
  if total and total > shown then
    for name, count in pairs(ns.db.char.mail) do mail[name] = math.max(mail[name] or 0, count) end
  end

  ns.db.char.mail = mail
end

-- The list has a fixed number of lines, scrolling only changes what they show.
local scroll = CreateFrame("ScrollFrame", "EbonAPIProfessionDailiesScroll", frame, "FauxScrollFrameTemplate")
scroll:SetPoint("TOPLEFT", 22, -96)
scroll:SetWidth(770)
scroll:SetHeight(ROWS * ROW_HEIGHT)

-- Shows a quest in a line, or hides the line if there is none.
local function paint(line, row)
  line.row = row
  if not row then return line:Hide() end

  -- found: result of the last scan. item: icon and id from an earlier one.
  local found = row.name and ns.prices[row.name:lower()]
  local item = row.name and ns.db.account.items[row.name:lower()]
  local listed, missing = found and found.count > 0, row.missing > 0

  line.icon:SetTexture(item and item.icon or row.name and select(10, GetItemInfo(row.name)) or UNKNOWN_ICON)
  line.cells[1]:SetText((row.name or row.quest.title) .. " |cff888888" .. row.profession .. "|r")
  line.cells[2]:SetText(row.name and (missing and "%d/%d" or "|cff40ff40%d/%d|r"):format(row.have, row.need) or "")
  line.cells[3]:SetText(listed and (found.price and GetCoinTextureString(found.price) or L.PD_BID_ONLY) or "")
  line.cells[4]:SetText(listed and "|cff40ff40" .. L.PD_LISTED:format(found.count) .. "|r"
    or row.name and "|cff888888" .. (found and L.PD_NONE_LISTED or L.PD_NOT_SCANNED) .. "|r" or "")

  -- Green background: needed and available.
  if listed and missing then line.highlight:Show() else line.highlight:Hide() end
  if missing then line.buy:Show() else line.buy:Hide() end
  line:Show()
end

-- Fills the visible lines from the scroll position on.
local function draw()
  FauxScrollFrame_Update(scroll, #rows, ROWS, ROW_HEIGHT)
  for index = 1, ROWS do paint(lines[index], rows[index + FauxScrollFrame_GetOffset(scroll)]) end
end

scroll:SetScript("OnVerticalScroll", function(self, offset)
  FauxScrollFrame_OnVerticalScroll(self, offset, ROW_HEIGHT, draw)
end)

-- Works out the list again and draws it. Does nothing while the tab is closed.
function ns.Refresh()
  if not frame:IsVisible() then return end

  rows = entries()
  hint:SetText(Callboard.board and L.PD_HINT
    or L.PD_NO_BOARD)
  scanButton:SetText(ns.IsScanning() and L.PD_STOP or L.PD_SCAN)
  draw()
end

-- The same button starts and stops the scan.
scanButton:SetScript("OnClick", function()
  if ns.IsScanning() then return ns.StopScan(L.PD_SCAN_STOPPED) end

  local names = {}
  for _, row in ipairs(rows) do names[#names + 1] = row.name end
  ns.Scan(names)
end)

buyAllButton:SetScript("OnClick", function() ns.Buy(rows) end)

-- A click on a row shows all current auctions of the item in Blizzard's Browse tab.
local searcher = CreateFrame("Frame")
searcher:Hide()
searcher:SetScript("OnUpdate", function(self)
  if not ns.atAuctionHouse then return self:Hide() end
  -- The game limits how often one can search, so wait for the button.
  if not CanSendAuctionQuery() or BrowseSearchButton:IsEnabled() == 0 then return end
  self:Hide()
  BrowseResetButton:Click()
  BrowseName:SetText(liveSearch)
  BrowseSearchButton:Click()
end)

-- Stops our own work first, because the search would replace the loaded page.
local function showAuctions(name)
  if not name then return end
  ns.StopBuying(L.PD_BUY_STOPPED)
  ns.StopScan(L.PD_SCAN_STOPPED)
  liveSearch = name
  AuctionFrameTab1:Click()
  searcher:Show()
end

-- Tooltip of a line: the item, the quest and what waits in the mailbox.
local function showTip(self)
  local row = self.row
  local item = row.name and ns.db.account.items[row.name:lower()]
  local link = item and "item:" .. item.id or row.name and select(2, GetItemInfo(row.name))
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  if link then GameTooltip:SetHyperlink(link) else GameTooltip:SetText(row.name or row.quest.title) end
  GameTooltip:AddLine(" ")
  GameTooltip:AddLine(("%s (%d/%d)"):format(row.quest.title, row.quest.done, row.quest.max))
  GameTooltip:AddLine(row.quest.objectives, 1, 1, 1, true)
  local mail = row.name and ns.db.char.mail[row.name] or 0
  if mail > 0 then GameTooltip:AddLine(L.PD_IN_MAIL:format(mail), 1, 1, 1) end
  if row.name then GameTooltip:AddLine(L.PD_CLICK, 0.6, 0.6, 0.6) end
  GameTooltip:Show()
end

-- Create the lines once.
for index = 1, ROWS do
  local line = CreateFrame("Button", nil, frame)
  line:SetPoint("TOPLEFT", 22, -96 - (index - 1) * ROW_HEIGHT)
  line:SetWidth(768)
  line:SetHeight(ROW_HEIGHT)
  line:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
  line.highlight = line:CreateTexture(nil, "BACKGROUND")
  line.highlight:SetAllPoints()
  line.highlight:SetTexture(0.1, 0.6, 0.1, 0.35)
  line.icon = line:CreateTexture(nil, "ARTWORK")
  line.icon:SetPoint("LEFT", 2, 0)
  line.icon:SetWidth(18)
  line.icon:SetHeight(18)
  line.cells = columns(line, "GameFontHighlightSmall")
  line.buy = CreateFrame("Button", nil, line, "UIPanelButtonTemplate")
  line.buy:SetWidth(42)
  line.buy:SetHeight(18)
  line.buy:SetPoint("LEFT", 724, 0)
  line.buy:SetText(L.PD_BUY)
  line.buy:SetScript("OnClick", function() ns.Buy({ line.row }) end)
  line:SetScript("OnEnter", showTip)
  line:SetScript("OnLeave", function() GameTooltip:Hide() end)
  line:SetScript("OnClick", function(self) showAuctions(self.row.name) end)
  lines[index] = line
end

-- The background pictures of the auction house for our tab, borrowed from Blizzard's tabs.
local ART = { TopLeft = "Bid-TopLeft", Top = "Auction-Top", TopRight = "Auction-TopRight", BotLeft = "Bid-BotLeft",
  Bot = "Auction-Bot", BotRight = "Bid-BotRight" }

-- Adds the tab. Blizzard loads its auction house late, so this is tried after every loaded addon.
local function attach()
  if auctionTab or not AuctionFrame then return end

  frame:SetParent(AuctionFrame)
  frame:SetPoint("TOPLEFT")
  frame:SetFrameStrata(AuctionFrame:GetFrameStrata())
  frame:SetFrameLevel(AuctionFrame:GetFrameLevel() + 1)

  -- Other addons add tabs too, so take the next free number.
  local id = AuctionFrame.numTabs + 1
  auctionTab = CreateFrame("Button", "AuctionFrameTab" .. id, AuctionFrame, "AuctionTabTemplate")
  auctionTab:SetID(id)
  -- The gap behind Blizzard's three tabs and the color show that it is an addon's.
  auctionTab:SetText("|cffb048f8" .. L.PD_TAB .. "|r")
  auctionTab:SetPoint("LEFT", _G["AuctionFrameTab" .. id - 1], "RIGHT", id == 4 and 14 or -8, 0)
  PanelTemplates_TabResize(auctionTab, 0)
  PanelTemplates_SetNumTabs(AuctionFrame, id)
  PanelTemplates_EnableTab(AuctionFrame, id)

  -- Show our list on our tab and hide it on all others.
  hooksecurefunc("AuctionFrameTab_OnClick", function(clicked)
    if clicked ~= auctionTab then return frame:Hide() end

    for part, art in pairs(ART) do
      _G["AuctionFrame" .. part]:SetTexture("Interface\\AuctionFrame\\UI-AuctionFrame-" .. art)
    end
    frame:Show()
  end)
end

-- Ask for the current board when the tab opens, but not at every change of tabs.
frame:SetScript("OnShow", function()
  if not boardAskedAt or GetTime() - boardAskedAt > BOARD_PAUSE then
    boardAskedAt = GetTime()
    Callboard.Request()
  end
  ns.Refresh()
end)

Callboard.OnChanged(function()
  if not frame:IsVisible() then return end
  ns.Refresh()
end)

-- Bags and mails change what is missing.
local events = CreateFrame("Frame")
for _, event in ipairs({ "ADDON_LOADED", "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "BAG_UPDATE",
  "MAIL_INBOX_UPDATE" }) do
  events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event)
  if event == "ADDON_LOADED" then
    attach()
  elseif event == "AUCTION_HOUSE_SHOW" then
    ns.atAuctionHouse = true
  elseif event == "AUCTION_HOUSE_CLOSED" then
    ns.atAuctionHouse = false
    ns.StopBuying(L.PD_BUY_LEFT)
    ns.StopScan(L.PD_SCAN_LEFT)
  else
    if event == "MAIL_INBOX_UPDATE" then readMail() end
    ns.Refresh()
  end
end)
-- The auction house may be loaded already.
attach()
