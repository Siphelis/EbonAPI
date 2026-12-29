-- Buys missing materials: look up the auctions, pick the cheapest set, ask, bid, check the money, repeat.
local _, ns = ...

local L = ns.L
-- SETTLE: seconds without a change of money until a purchase counts as over.
-- MAX_SUMS: limit for ns.Bought, so that many different prices can not freeze the game.
local SETTLE, MAX_SUMS = 5, 10000
local lower, ceil = string.lower, math.ceil

-- queue: the items still to buy. job: the item being bought, or nil. sent: the bids whose outcome is still open.
local queue, job, sent = {}, nil, nil
-- Watches the money after a purchase, only shown while bids are open.
local settler = CreateFrame("Frame")
settler:Hide()

-- The cheapest set of auctions with at least this many items, or all there is. Stacks can only be bought whole.
function ns.Plan(auctions, need)
  -- best[n]: the cheapest way to get n items, as a chain from the last auction to the first.
  -- Everything beyond the need counts as the need itself.
  local best = { [0] = { cost = 0 } }

  for _, auction in ipairs(auctions) do
    -- Downwards, so that no auction is used twice.
    for have = need - 1, 0, -1 do
      if best[have] then
        local total, cost = math.min(need, have + auction.count), best[have].cost + auction.buyout
        if not best[total] or cost < best[total].cost then
          best[total] = { cost = cost, auction = auction, before = best[have] }
        end
      end
    end
  end

  -- Not enough on the auction house: take the most there is.
  local covered = need
  while not best[covered] do covered = covered - 1 end

  -- Follow the chain back to get the auctions.
  local list, step = {}, best[covered]
  while step.auction do
    list[#list + 1] = step.auction
    step = step.before
  end

  return list, best[covered].cost, covered
end

-- How many items the spent money bought, or nil if no set of these auctions costs exactly that.
function ns.Bought(auctions, spent)
  -- sums[money]: how many items that much money buys.
  local sums, size = { [0] = 0 }, 1

  for _, auction in ipairs(auctions) do
    local new = {}
    for sum, count in pairs(sums) do
      local total = sum + auction.buyout
      if total <= spent and not sums[total] then new[total] = count + auction.count end
    end
    for sum, count in pairs(new) do sums[sum], size = count, size + 1 end
    if size > MAX_SUMS then return nil end
  end

  return sums[spent]
end

-- Ends the purchase of all items and closes the question.
local function stop(text)
  if sent then
    -- Unknown outcome: count it as bought, the next visit to the mailbox corrects it.
    for _, auction in ipairs(sent.auctions) do
      ns.db.char.mail[job.name] = (ns.db.char.mail[job.name] or 0) + auction.count
    end
  end

  queue, job, sent = {}, nil, nil
  settler:Hide()
  StaticPopup_Hide("EBONAPI_PROFESSIONDAILIES_BUY")
  ns.Status(text)
  ns.Refresh()
end

-- Defined further down, needed by nextItem.
local fetch

-- Goes on with the next item, or ends with this text after the last one.
local function nextItem(text)
  job = table.remove(queue, 1)
  if not job then return stop(text) end
  fetch()
end

-- Reports what was bought of the current item and goes on with the next one.
local function finish()
  local text = L.PD_BOUGHT:format(job.name, job.bought, job.need, GetCoinTextureString(job.spent))
  if job.bought < job.need then
    text = (job.bought == 0 and L.PD_BOUGHT_NONE or L.PD_BOUGHT_PART)
      :format(job.name, job.bought, job.need)
  end
  ns.api:Notify(text)
  nextItem(text)
end

-- Shows amount and price of the auctions on the loaded page and asks. Nothing is bought without this click.
local function ask()
  local missing, count, cost, low, high = job.need - job.bought, 0, 0, nil, nil

  for _, auction in ipairs(job.batch) do
    local each = ceil(auction.buyout / auction.count)
    count, cost = count + auction.count, cost + auction.buyout
    low, high = math.min(low or each, each), math.max(high or each, each)
  end

  -- Not enough gold for this item ends everything, instead of buying something else.
  if cost > GetMoney() then
    return stop(L.PD_NO_GOLD:format(job.name, count, GetCoinTextureString(cost)))
  end

  local text = job.name .. "\n\n"
  if job.gone then
    text = text .. L.PD_NEXT_PRICE:format(job.bought, job.need) .. "\n\n"
  end
  text = text .. L.PD_BUY_ASK:format(count, GetCoinTextureString(cost)) .. "\n"
  text = text .. (low == high and L.PD_EACH or L.PD_EACH_RANGE):format(GetCoinTextureString(low), GetCoinTextureString(high))
  text = text .. "\n" .. L.PD_MISSING:format(missing)
  if job.covered < missing then text = text .. "\n" .. L.PD_ONLY:format(job.covered) end
  if count > missing then text = text .. "\n" .. L.PD_MORE:format(count - missing) end
  if job.parts then text = text .. "\n" .. L.PD_FIRST_PART:format(GetCoinTextureString(job.total)) end

  StaticPopup_Show("EBONAPI_PROFESSIONDAILIES_BUY", text)
end

-- Gets all auctions of the item, picks the cheapest set and asks for the part that is on one page.
local function onAuctions(rows)
  if not rows then return stop(L.PD_BUY_INTERRUPTED) end

  local auctions = {}
  -- Leave out auctions without a buyout, own ones, those with the own bid, and items with a similar name.
  for _, row in ipairs(rows) do
    if row.buyout > 0 and not row.blocked and lower(row.name) == lower(job.name) then auctions[#auctions + 1] = row end
  end

  local list
  list, job.total, job.covered = ns.Plan(auctions, job.need - job.bought)
  -- Nothing left to buy.
  if #list == 0 then return finish() end

  -- One click can only buy from the page the client has loaded.
  local loaded = rows[#rows].page
  local page = list[1].page
  for _, auction in ipairs(list) do
    if auction.page == loaded then page = loaded end
  end

  job.batch = {}
  for _, auction in ipairs(list) do
    if auction.page == page then job.batch[#job.batch + 1] = auction end
  end
  job.parts = #job.batch < #list

  -- The auctions are on another page, load that one first.
  if page == loaded then return ask() end

  ns.Scan({ job.name }, function(found)
    if found then ask() else stop(L.PD_BUY_INTERRUPTED) end
  end, page)
end

-- Looks up the current auctions of the item. Prices are never taken from an older scan.
function fetch()
  ns.Scan({ job.name }, onAuctions)
end

-- Books what a purchase has brought, then looks for the rest if something is still missing.
local function settle(items, spent)
  if not items then
    return stop(L.PD_BUY_UNCLEAR)
  end

  job.bought, job.spent = job.bought + items, job.spent + spent
  ns.db.char.mail[job.name] = (ns.db.char.mail[job.name] or 0) + items
  ns.Refresh()

  if job.bought >= job.need then return finish() end
  fetch()
end

-- The client may only bid inside a click, so everything on the page goes out at once.
local function place()
  local money = GetMoney()
  sent = { money = money, cost = 0, auctions = {}, spent = 0, at = GetTime() }

  for _, auction in ipairs(job.batch) do
    -- Buy only what is still exactly the auction the player has agreed to.
    local name, _, count, _, _, _, _, _, buyout = GetAuctionItemInfo("list", auction.index)
    if name == auction.name and count == auction.count and buyout == auction.buyout and sent.cost + buyout <= money then
      sent.cost = sent.cost + buyout
      sent.auctions[#sent.auctions + 1] = auction
      PlaceAuctionBid("list", auction.index, buyout)
    end
  end

  -- Some were gone already, the next question says so.
  job.gone = #sent.auctions < #job.batch
  ns.Status(L.PD_BUYING:format(job.name))
  settler:Show()
end

-- Money is the only sure sign of a purchase, error texts differ between servers and languages.
settler:SetScript("OnUpdate", function(self)
  local spent = sent.money - GetMoney()

  -- The money still changes, so start the wait again.
  if spent ~= sent.spent then sent.spent, sent.at = spent, GetTime() end

  if spent >= sent.cost or GetTime() - sent.at > SETTLE then
    local auctions = sent.auctions
    self:Hide()
    if spent < sent.cost then job.gone = true end
    sent = nil
    settle(ns.Bought(auctions, spent), spent)
  end
end)

-- The question before every purchase. Closing it cancels everything.
StaticPopupDialogs.EBONAPI_PROFESSIONDAILIES_BUY = { text = "%s", button1 = L.PD_BUY, button2 = CANCEL, timeout = 0, whileDead = 1,
  hideOnEscape = 1, OnAccept = function() if job then place() end end,
  OnCancel = function() if job then stop(L.PD_BUY_CANCELLED) end end }

-- Ends a running purchase, for example when the auction house closes.
function ns.StopBuying(text)
  if job then stop(text) end
end

-- Buys what is missing for these profession quests, one item after the other.
function ns.Buy(quests)
  if not ns.atAuctionHouse then return ns.Status(L.PD_BUY_CLOSED) end
  if job then return ns.Status(L.PD_BUY_BUSY) end

  for _, entry in ipairs(quests) do
    if entry.missing > 0 then
      queue[#queue + 1] = { name = entry.name, need = entry.missing, bought = 0, spent = 0 }
    end
  end

  nextItem(L.PD_BUY_NOTHING)
end
