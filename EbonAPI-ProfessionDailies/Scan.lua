-- Reads auctions from the auction house. Used by the Scan button and before every purchase.
local _, ns = ...

local L = ns.L
-- Auctions per page, given by the game.
local PAGE = 50
local lower, ceil = string.lower, math.ceil

-- What the last search of this session found, by item name in lower case.
ns.prices = {}

-- Scanning is one search after the other, page by page.
-- scan: the running scan, or nil. mine: true while this file sends a search itself.
local scan, mine
local driver = CreateFrame("Frame")
driver:Hide()

-- Reads the page the client has loaded. Returns its auctions, a signature to recognize the page,
-- whether all names were there, the number of auctions on it and in total.
local function readPage()
  local rows, signature, complete = {}, {}, true
  local batch, total = GetNumAuctionItems("list")

  for index = 1, batch do
    local name, icon, count, _, _, _, minBid, _, buyout, _, highBidder, owner = GetAuctionItemInfo("list", index)
    local link = GetAuctionItemLink("list", index)

    if name and name ~= "" then
      rows[#rows + 1] = { name = name, id = link and tonumber(link:match("item:(%d+)")), icon = icon, count = count,
        buyout = buyout, index = index, blocked = highBidder or owner == UnitName("player") }
    else
      -- The client does not know the item yet, its name follows a moment later.
      complete = false
    end

    signature[index] = strjoin(":", link or "", count or 0, minBid or 0, buyout or 0)
  end

  return rows, table.concat(signature, "|"), complete, batch, total
end

-- Whether a scan is running.
function ns.IsScanning()
  return scan ~= nil
end

-- Ends the scan. Only a finished one gives its auctions to the caller.
function ns.StopScan(reason, finished)
  if not scan then return end

  local done, rows = scan.done, finished and scan.rows
  -- Cleared first, because done may start the next scan.
  scan = nil
  driver:Hide()
  ns.Status(reason)
  ns.Refresh()
  if done then done(rows) end
end

-- done gets every auction of the last name, or nothing if the scan was stopped. With a page only that page is read.
function ns.Scan(names, done, page)
  if not ns.atAuctionHouse then return ns.Status(L.PD_SCAN_CLOSED) end
  if #names == 0 then return ns.Status(L.PD_SCAN_NOTHING) end

  ns.StopScan()
  -- Remember the old page, to notice when the new one has replaced it.
  local _, signature = readPage()
  scan = { names = names, index = 1, page = page or 0, signature = signature, done = done, rows = {}, onlyPage = page }
  driver:Show()
  ns.Status(L.PD_SCANNING)
  ns.Refresh()
end

-- Sends the search for the current name and page.
local function send()
  scan.sent, scan.updated = GetTime(), false
  mine = true
  -- Longer search texts can disconnect the player.
  QueryAuctionItems(scan.names[scan.index]:sub(1, 63), nil, nil, 0, 0, 0, scan.page, nil, nil)
  mine = false
end

-- Remembers how many of the item are listed and the lowest buyout for one, and its icon for the list.
local function store(name, rows)
  local found = { count = 0 }

  for _, row in ipairs(rows) do
    if lower(row.name) == lower(name) then
      found.count = found.count + row.count
      if row.id then ns.db.account.items[lower(name)] = { id = row.id, icon = row.icon } end

      -- Auctions without a buyout count as listed, but have no price.
      if row.buyout > 0 then
        local each = ceil(row.buyout / row.count)
        found.price = math.min(found.price or each, each)
      end
    end
  end

  ns.prices[lower(name)] = found
end

-- Keeps the auctions of a page, then goes on with the next page, the next name, or ends the scan.
local function take(rows, batch, total)
  for _, row in ipairs(rows) do
    row.page = scan.page
    scan.rows[#scan.rows + 1] = row
  end

  if scan.onlyPage then return ns.StopScan("", true) end

  if batch > 0 and (scan.page + 1) * PAGE < total then
    scan.page = scan.page + 1
    return
  end

  store(scan.names[scan.index], scan.rows)
  if scan.index == #scan.names then return ns.StopScan(L.PD_SCAN_DONE, true) end

  scan.index, scan.page, scan.rows = scan.index + 1, 0, {}
  ns.Status(L.PD_SCAN_PROGRESS:format(scan.index, #scan.names))
end

-- Sends the next search as soon as the game allows it, then waits for its page.
driver:SetScript("OnUpdate", function()
  if not scan.sent then
    if CanSendAuctionQuery() then send() end
    return
  end

  local waited = GetTime() - scan.sent

  if scan.updated and CanSendAuctionQuery() then
    local rows, signature, complete, batch, total = readPage()
    -- Late owner names fire the same event again, so an unchanged page is not taken as the new one at once.
    if (complete and (batch == 0 or signature ~= scan.signature or waited > 2)) or waited > 4 then
      scan.signature, scan.sent = signature, nil
      take(rows, batch, total)
    end
  elseif waited > 20 then
    -- No answer at all.
    ns.StopScan(L.PD_SCAN_TIMEOUT)
  end
end)

-- Somebody else searches, the player or another addon. Its results would be mixed up with ours.
hooksecurefunc("QueryAuctionItems", function()
  if not mine then ns.StopScan(L.PD_SCAN_OTHER) end
end)

driver:RegisterEvent("AUCTION_ITEM_LIST_UPDATE")
driver:SetScript("OnEvent", function()
  if scan then scan.updated = true end
end)
