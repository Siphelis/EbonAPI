local _, ns = ...

local L = ns.L
local PAGE = 50
local lower, ceil = string.lower, math.ceil

-- What the last search of this session found, by item name in lower case.
ns.prices = {}

-- Scanning: one search after the other, page by page.
local scan, mine
local driver = CreateFrame("Frame")
driver:Hide()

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
      complete = false
    end

    signature[index] = strjoin(":", link or "", count or 0, minBid or 0, buyout or 0)
  end

  return rows, table.concat(signature, "|"), complete, batch, total
end

function ns.IsScanning()
  return scan ~= nil
end

function ns.StopScan(reason, finished)
  if not scan then return end

  local done, rows = scan.done, finished and scan.rows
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
  local _, signature = readPage()
  scan = { names = names, index = 1, page = page or 0, signature = signature, done = done, rows = {}, onlyPage = page }
  driver:Show()
  ns.Status(L.PD_SCANNING)
  ns.Refresh()
end

local function send()
  scan.sent, scan.updated = GetTime(), false
  mine = true
  -- Longer search texts can disconnect the player.
  QueryAuctionItems(scan.names[scan.index]:sub(1, 63), nil, nil, 0, 0, 0, scan.page, nil, nil)
  mine = false
end

local function store(name, rows)
  local found = { count = 0 }

  for _, row in ipairs(rows) do
    if lower(row.name) == lower(name) then
      found.count = found.count + row.count
      if row.id then ns.db.account.items[lower(name)] = { id = row.id, icon = row.icon } end

      if row.buyout > 0 then
        local each = ceil(row.buyout / row.count)
        found.price = math.min(found.price or each, each)
      end
    end
  end

  ns.prices[lower(name)] = found
end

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
    ns.StopScan(L.PD_SCAN_TIMEOUT)
  end
end)

hooksecurefunc("QueryAuctionItems", function()
  if not mine then ns.StopScan(L.PD_SCAN_OTHER) end
end)

driver:RegisterEvent("AUCTION_ITEM_LIST_UPDATE")
driver:SetScript("OnEvent", function()
  if scan then scan.updated = true end
end)
