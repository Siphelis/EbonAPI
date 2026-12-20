local _, ns = ...
local api = ns.api
local L = ns.L

local floor, min, max = math.floor, math.min, math.max

local ID = "guildbank"
local ICON = "Interface\\Icons\\INV_Misc_Coin_02"
local UNKNOWN_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local COLUMNS, ROWS = 14, 7
local MAX_TABS = MAX_GUILDBANK_TABS or 6
local NAME_LETTERS = 15
local function pad() return ns.SkinValue("kit.padding", 8) end
local EVENTS = {
  "GUILDBANK_UPDATE_TABS",
  "GUILDBANK_UPDATE_MONEY",
  "GUILDBANK_UPDATE_WITHDRAWMONEY",
  "GUILDBANKBAGSLOTS_CHANGED",
  "GUILDBANK_ITEM_LOCK_CHANGED",
  "GUILDBANKLOG_UPDATE",
  "GUILDBANK_UPDATE_TEXT",
}

local GuildBank = {}
ns.GuildBank = GuildBank

local window, root, foot, tabs, money, withdrawals, deposit, withdraw, driver
local tabButtons = {}
local wantedTab, wantedEdit
local shownPage = 0
local settled = true
local selectTab
local blocks = {}
local shownBlocks = 0
local sel
local queue = {}
local searchText = ""
local isOpen = false
local dirtyAll, dirtyChrome = false, false
local listening = false
local hidden = false
local view = "bank"
local buying, editing = false, false
local rise, shapeH, shapeFoot, shapeScale = 0, 0, 0, 1
local wantAll = false
local filters = { id = ID }

local function enabled()
  return ns.Get(ID, "enabled") ~= false
end

local function allTabs()
  return ns.Get(ID, "allTabs") == true
end

local function currentTab()
  local tab = GetCurrentGuildBankTab and GetCurrentGuildBankTab() or 1
  if not tab or tab < 1 then tab = 1 end
  return tab
end

local function tabVisible(index)
  if index > (GetNumGuildBankTabs() or 0) then return false end
  local _, _, viewable = GetGuildBankTabInfo(index)
  return viewable and true or false
end

local function pageState()
  local pages = EbonAPI.GuildBankPages
  return pages and pages.State() or nil
end

local function pageIndex()
  local state = pageState()
  return state and state.page or 0
end

local function perPage()
  local state = pageState()
  return state and state.perPage or MAX_TABS
end

local function absoluteTab(tab)
  return pageIndex() * perPage() + tab
end

local function totalTabs()
  local pages = EbonAPI.GuildBankPages
  local state = pages and pages.Available() and pages.State()
  if state then return state.purchased end
  return GetNumGuildBankTabs() or 0
end

local function tabLabel(name, absolute)
  if not name or name == "" then return format(L.EV_GB_TAB, absolute) end
  return name
end

local function tabName(index)
  return tabLabel(GetGuildBankTabInfo(index), absoluteTab(index))
end

local function guildKey()
  local guild = GetGuildInfo("player")
  if guild and guild ~= "" then return guild end
  return nil
end

local function remembered(absolute)
  local key = guildKey()
  local all = key and ns.Store().account.guildTabs
  local guild = all and all[key]
  return guild and guild[absolute] or nil
end

local function remember()
  local key = guildKey()
  if not key then return end
  local account = ns.Store().account
  local all = account.guildTabs
  local guild = all[key]
  if not guild then
    guild = {}
    all[key] = guild
  end
  for i = 1, GetNumGuildBankTabs() or 0 do
    local memo = guild[absoluteTab(i)]
    if not memo then
      memo = {}
      guild[absoluteTab(i)] = memo
    end
    local name, icon, viewable = GetGuildBankTabInfo(i)
    memo.icon, memo.name, memo.viewable = icon, name, viewable and true or false
  end
end

local function tabInfo(absolute)
  local per = perPage()
  local page, i = floor((absolute - 1) / per), (absolute - 1) % per + 1
  local current = page == pageIndex()
  if current and settled then
    local name, icon = GetGuildBankTabInfo(i)
    return icon, tabLabel(name, absolute), tabVisible(i), i, page, true
  end
  local memo = remembered(absolute)
  return memo and memo.icon or UNKNOWN_ICON, tabLabel(memo and memo.name, absolute), not (memo and memo.viewable == false), i, page, current
end

local function nextCost()
  if not IsGuildLeader() then return nil end
  local state = pageState()
  local cost
  if state then
    cost = state.purchased < state.max and state.nextCost
  elseif totalTabs() < MAX_TABS then
    cost = GetGuildBankTabCost()
  end
  return cost and cost > 0 and cost or nil
end

local function isBuyTab(absolute)
  return absolute > totalTabs()
end

local function buyTab()
  local page = floor(totalTabs() / perPage())
  if page == pageIndex() then
    StaticPopup_Show("CONFIRM_BUY_GUILDBANK_TAB")
  else
    buying = EbonAPI.GuildBankPages.Request(page)
  end
end

local function iconIndex(texture)
  local wanted = strlower(strmatch(texture, "[^\\/]*$"))
  for i = 1, GetNumMacroItemIcons() do
    if strlower(strmatch(GetMacroItemIconInfo(i), "[^\\/]*$")) == wanted then return i end
  end
  return 1
end

local function openEditor(i, name, icon)
  if not CanEditGuildTabInfo(i) then return end
  EbonAPI.IconPicker.Open({
    title = L.EV_GL_EDIT_TITLE,
    name = name,
    letters = NAME_LETTERS,
    current = icon,
    items = true,
    onAccept = function(newName, texture)
      editing = false
      SetGuildBankTabInfo(i, newName, iconIndex(texture))
    end,
    onClose = function() editing = false end,
  })
  editing = true
end

local function stopEditing()
  if editing then EbonAPI.IconPicker.Close() end
  editing = false
end

local function clickTab(absolute)
  local _, _, _, i, page, current = tabInfo(absolute)
  wantedEdit = nil
  buying = false
  if current then
    selectTab(i)
    return
  end
  local pages = EbonAPI.GuildBankPages
  if not pages then return end
  wantedTab = i
  if not pages.Request(page) then wantedTab = nil end
end

local function editTab(absolute)
  local icon, name, _, i, page, current = tabInfo(absolute)
  clickTab(absolute)
  if current then
    openEditor(i, name, icon)
  elseif wantedTab then
    wantedEdit = { tab = i, page = page, name = name, icon = icon }
  end
end

local function tabRights(i, current)
  if current and settled then
    local _, _, _, canDeposit, limit = GetGuildBankTabInfo(i)
    return limit, canDeposit, CanEditGuildTabInfo(i)
  end
  if IsGuildLeader() then return -1, true, true end
  return nil
end

local function tabTip(lines, absolute)
  if isBuyTab(absolute) then
    lines:Add(GetCoinTextureString(nextCost() or 0))
    return
  end
  local _, _, _, i, _, current = tabInfo(absolute)
  local limit, canDeposit, editable = tabRights(i, current)
  if not limit then return end
  local access, color = GUILDBANK_TAB_FULL_ACCESS, "success"
  if not canDeposit then
    access, color = limit == 0 and GUILDBANK_TAB_LOCKED or GUILDBANK_TAB_WITHDRAW_ONLY, "danger"
  elseif limit == 0 then
    access, color = GUILDBANK_TAB_DEPOSIT_ONLY, "danger"
  end
  lines:Add(access, color)
  if editable then lines:Add(L.EV_GL_EDIT_TIP, "text", true) end
end

local function ensureTabButtons()
  for absolute = #tabButtons + 1, totalTabs() + 1 do
    tabButtons[absolute] = api:Create("icon", tabs, {
      icon = function() return isBuyTab(absolute) and ICON or (tabInfo(absolute)) end,
      text = function() return isBuyTab(absolute) and BUY_GUILDBANK_TAB or (select(2, tabInfo(absolute))) end,
      tip = function(lines) tabTip(lines, absolute) end,
      hidden = function() return absolute > totalTabs() + (nextCost() and 1 or 0) end,
      disabled = function() return not isBuyTab(absolute) and not select(3, tabInfo(absolute)) end,
      checked = function()
        if isBuyTab(absolute) then return false end
        local _, _, _, i, _, current = tabInfo(absolute)
        return current and ns.GuildSelection.Has(sel, i) or false
      end,
      onClick = function(_, mouse)
        if isBuyTab(absolute) then
          buyTab()
        elseif mouse == "RightButton" then
          editTab(absolute)
        else
          clickTab(absolute)
        end
      end,
    })
  end
end

local function withdrawalsText()
  local _, _, _, _, _, remaining = GetGuildBankTabInfo(currentTab())
  if not remaining or remaining < 0 then return format(L.EV_GB_WITHDRAWALS, L.EV_GB_UNLIMITED) end
  return format(L.EV_GB_WITHDRAWALS, remaining)
end

local function moneyText()
  return GetCoinTextureString(GetGuildBankMoney() or 0)
end

local function groundAlpha() return ns.Get("global", "groundAlpha") end

local function gridWidth()
  return COLUMNS * ns.CellSize() + (COLUMNS - 1) * (ns.Get(ID, "spacing") or 2)
end

local function updateSlot(button)
  local tab = button.bag
  local index = button.index
  local texture, count, locked, link
  if tabVisible(tab) then
    texture, count, locked = GetGuildBankItemInfo(tab, index)
    link = GetGuildBankItemLink(tab, index)
  end
  if texture then
    if button.vTex ~= texture or button.vCount ~= count or button.vLocked ~= locked or button.vLink ~= link or button.vTab ~= tab then
      local quality
      if link then quality = select(3, GetItemInfo(link)) end
      button:SetItem(texture, count, locked, quality, link)
      button.vTex, button.vCount, button.vLocked, button.vLink, button.vTab = texture, count, locked, link, tab
      button.vEmpty = false
    end
    button:SetSearchMatch(ns.Search.Matches(link, searchText) and ns.Filters.Matches(filters, link))
  elseif not button.vEmpty or button.vTab ~= tab then
    button:SetEmpty(ns.Get("global", "emptyTexture") ~= false)
    button.vTex, button.vCount, button.vLocked, button.vLink, button.vTab = nil, nil, nil, nil, tab
    button.vEmpty = true
  end
  if not texture then button:SetSearchMatch(not ns.Filters.Active(filters)) end
  ns.Marks.ItemLevel(button, link, "guildbank")
end

local function updateAll()
  for k = 1, shownBlocks do
    local slots = blocks[k].slots
    for i = 1, #slots do updateSlot(slots[i]) end
  end
end

local function eachSlot(fn)
  for k = 1, #blocks do
    local slots = blocks[k].slots
    for i = 1, #slots do fn(slots[i]) end
  end
end

local function pushQuery(tab)
  for i = 1, #queue do
    if queue[i] == tab then return end
  end
  queue[#queue + 1] = tab
end

local function ensureBlock(k)
  local block = blocks[k]
  if block then return block end
  block = { slots = {}, shown = false }
  block.heading = api:Create("heading", root, {
    width = gridWidth(),
    text = function() return tabName(block.tab or 1) end,
  })
  local alpha = ns.Get("global", "borderAlpha") or 0.5
  for i = 1, ROWS * COLUMNS do
    local button = api:Create("itemSlot", root, { mode = "guild", size = ns.CellSize() })
    button.index = i
    button:SetSlot(1, i)
    button:SetBorderAlpha(alpha)
    block.slots[i] = button
  end
  blocks[k] = block
  return block
end

filters.refilter = updateAll

local function sanitizeSelection()
  local fresh = ns.GuildSelection.New()
  local list = ns.GuildSelection.List(sel)
  for i = 1, #list do
    if tabVisible(list[i]) then ns.GuildSelection.Toggle(fresh, list[i], ns.GuildSelection.MAX) end
  end
  if ns.GuildSelection.Count(fresh) == 0 then ns.GuildSelection.Single(fresh, currentTab()) end
  sel = fresh
end

local function openAll()
  local Sel = ns.GuildSelection
  local fresh = Sel.New()
  for i = 1, GetNumGuildBankTabs() or 0 do
    if tabVisible(i) and Sel.Toggle(fresh, i, Sel.MAX) == "added" and not Sel.Has(sel, i) then pushQuery(i) end
  end
  if Sel.Count(fresh) == 0 then Sel.Single(fresh, currentTab()) end
  sel = fresh
end

local function textWidth(element)
  return element:IsShown() and element.text:GetStringWidth() or 0
end

local function layoutFilters(room, width, y, inline)
  ns.Filters.Layout(filters, inline and ns.Filters.Width() or width)
  local bar = filters.filterBar
  if view ~= "bank" then bar:Hide() end
  bar:ClearAllPoints()
  if inline then
    bar:SetPoint("RIGHT", deposit, "LEFT", -room, 0)
  else
    bar:SetPoint("TOPLEFT", root, "TOPLEFT", pad(), -y)
  end
end

local function layout()
  if not window then return end
  local spacing = ns.Get(ID, "spacing") or 2
  local width = gridWidth()
  local PAD, GAP, SLOT = pad(), ns.Gap(), ns.CellSize()
  local single = width + PAD * 2
  local head = window.head and window.head:GetHeight() or 30
  local y = head + GAP
  local list = view == "bank" and ns.GuildSelection.List(sel) or {}
  local count = #list
  for k = 1, count do ensureBlock(k) end
  local gridH = ROWS * SLOT + (ROWS - 1) * spacing
  local headH = max(blocks[1].heading:GetHeight() or 0, 20)
  local blockH = headH + GAP + gridH
  foot:SetWidth(single)
  tabs.spec.wrap = single
  ensureTabButtons()
  tabs:Refresh()
  local footH = max(1, tabs:GetHeight() or 0)
  foot:SetHeight(footH)
  local line = max(deposit:GetHeight() or 22, 22)
  local moneyH = money:GetHeight() or 14
  local bottomH = GAP + max(line, moneyH + floor(GAP / 2) + (withdrawals:GetHeight() or moneyH)) + PAD
  local filtered = view == "bank" and ns.Get(ID, "showFilters") == true
  local beside = max(textWidth(money), textWidth(withdrawals)) + deposit:GetWidth() + withdraw:GetWidth() + PAD * 2 + GAP
  local needed = beside + ns.Filters.Width()
  local filterH = filtered and width < needed and ns.Filters.Height() + GAP or 0
  local scale = window:GetEffectiveScale()
  local unit = UIParent:GetEffectiveScale() / (scale > 0 and scale or 1)
  local roomW = UIParent:GetWidth() * unit - PAD * 2
  local roomH = UIParent:GetHeight() * unit - y - bottomH - filterH - footH
  local mode = ns.GuildSelection.Layout(ns.Get(ID, "layout"))
  local cols, rows = ns.GuildSelection.Grid(mode, max(count, 1), width, blockH, GAP, roomW, roomH)
  local zoneW, zoneH = ns.GuildSelection.Size(width, blockH, GAP, cols, rows)
  local above = zoneH - blockH
  for k = 1, #blocks do
    local block = blocks[k]
    if k <= count then
      local ox, oy = ns.GuildSelection.Origin(mode, k, width, blockH, GAP, cols, rows)
      oy = above - oy
      local tab = list[k]
      local fresh = not block.shown
      block.shown = true
      block.tab = tab
      block.heading.spec.width = width
      block.heading:Refresh()
      block.heading:ClearAllPoints()
      block.heading:SetPoint("TOPLEFT", root, "TOPLEFT", PAD + ox, -(y + oy))
      block.heading:Show()
      for i = 1, #block.slots do
        local button = block.slots[i]
        local row = floor((i - 1) / COLUMNS)
        local col = (i - 1) % COLUMNS
        if button.bag ~= tab then button:SetSlot(tab, i) end
        if fresh then button.vTab, button.vEmpty = nil, nil end
        button:ClearAllPoints()
        button:SetPoint("TOPLEFT", root, "TOPLEFT", PAD + ox + col * (SLOT + spacing), -(y + oy + headH + GAP + row * (SLOT + spacing)))
        button:Show()
      end
    elseif block.shown then
      block.shown = false
      block.heading:Hide()
      for i = 1, #block.slots do block.slots[i]:Hide() end
    end
  end
  shownBlocks = count
  if view ~= "bank" then
    ns.GuildLog.Place(root, PAD, y, width, zoneH)
  elseif ns.GuildLog then
    ns.GuildLog.Hide()
  end
  width = zoneW
  local inline = width >= needed
  if inline then filterH = 0 end
  local height = y + zoneH + filterH + bottomH
  y = y + zoneH + GAP
  layoutFilters(PAD, width, y, inline)
  y = y + filterH
  money:ClearAllPoints()
  money:SetPoint("TOPLEFT", root, "TOPLEFT", PAD, -y)
  withdrawals:ClearAllPoints()
  withdrawals:SetPoint("TOPLEFT", root, "TOPLEFT", PAD, -(y + moneyH + floor(GAP / 2)))
  withdraw:ClearAllPoints()
  withdraw:SetPoint("TOPRIGHT", root, "TOPLEFT", PAD + width, -y)
  deposit:ClearAllPoints()
  deposit:SetPoint("RIGHT", withdraw, "LEFT", -GAP, 0)
  window.spec.width = width + PAD * 2
  window.spec.height = height
  window:Refresh()
  root:SetWidth(width + PAD * 2)
  root:SetHeight(height)
  if above ~= rise or height ~= shapeH or footH ~= shapeFoot or scale ~= shapeScale then
    rise, shapeH, shapeFoot, shapeScale = above, height, footH, scale
    if window:IsShown() then ns.Vault.Place() end
  end
end

local function applyView()
  if not window then return end
  window:SetScale(ns.Get(ID, "scale") or 1)
  window:SetAlpha(ns.Get(ID, "alpha") or 1)
  if ns.Get(ID, "showMoney") ~= false then money:Show() else money:Hide() end
end

local function hideGameFrame()
  local frame = GuildBankFrame
  if not frame then return false end
  frame:SetAlpha(0)
  frame:EnableMouse(false)
  frame:SetFrameStrata("BACKGROUND")
  hidden = true
  return true
end

local function restoreGameFrame()
  if hidden and GuildBankFrame then
    GuildBankFrame:SetAlpha(1)
    GuildBankFrame:EnableMouse(true)
    GuildBankFrame:SetFrameStrata("MEDIUM")
  end
  hidden = false
end

local function flush()
  if dirtyChrome then
    dirtyChrome = false
    if settled then
      if wantAll then openAll() else sanitizeSelection() end
      remember()
      if wantedEdit and wantedEdit.page == pageIndex() then
        local edit = wantedEdit
        wantedEdit = nil
        openEditor(edit.tab, edit.name, edit.icon)
      end
    end
    window:Refresh()
    layout()
  end
  if dirtyAll then
    dirtyAll = false
    updateAll()
  end
  if queue[1] then QueryGuildBankTab(table.remove(queue, 1)) end
  if not (dirtyAll or dirtyChrome or queue[1]) then driver:SetScript("OnUpdate", nil) end
end

local function wake()
  if driver then driver:SetScript("OnUpdate", flush) end
end

local function onTabsEvent()
  settled = true
  dirtyChrome = true
  dirtyAll = true
  wake()
end

local function onMoneyEvent()
  dirtyChrome = true
  wake()
end

local function onSlotsEvent()
  dirtyAll = true
  wake()
end

local function onLogEvent()
  if ns.GuildLog then ns.GuildLog.Refresh() end
end

local HANDLERS = {
  GUILDBANK_UPDATE_TABS = onTabsEvent,
  GUILDBANK_UPDATE_MONEY = onMoneyEvent,
  GUILDBANK_UPDATE_WITHDRAWMONEY = onMoneyEvent,
  GUILDBANKBAGSLOTS_CHANGED = onSlotsEvent,
  GUILDBANK_ITEM_LOCK_CHANGED = onSlotsEvent,
  GUILDBANKLOG_UPDATE = onLogEvent,
  GUILDBANK_UPDATE_TEXT = onLogEvent,
}

local function listen(state)
  if state == listening then return end
  listening = state
  for i = 1, #EVENTS do
    if state then
      api:OnEvent(EVENTS[i], HANDLERS[EVENTS[i]])
    else
      api:OffEvent(EVENTS[i], HANDLERS[EVENTS[i]])
    end
  end
end

function selectTab(id)
  local Sel = ns.GuildSelection
  wantAll = false
  if IsControlKeyDown() then
    local result = Sel.Toggle(sel, id, Sel.MAX)
    if result == "full" then
      api:Notify(format(L.EV_GUILD_MAX, Sel.MAX))
      return
    elseif result == "last" then
      return
    end
    if result == "added" then
      pushQuery(id)
    elseif id == currentTab() then
      SetCurrentGuildBankTab(Sel.List(sel)[1])
    end
  else
    Sel.Single(sel, id)
    SetCurrentGuildBankTab(id)
    pushQuery(id)
  end
  if view ~= "bank" then ns.GuildLog.SetView(view, currentTab()) end
  dirtyAll = true
  dirtyChrome = true
  wake()
end

local function showView(name)
  view = name
  ns.GuildLog.SetView(name, currentTab())
  dirtyAll = true
  dirtyChrome = true
  wake()
end

local function viewButton(name, icon, label)
  return {
    icon = icon,
    text = label,
    tip = function() return nil end,
    hidden = function() return not ns.GuildLog end,
    checked = function() return view == name end,
    onClick = function() showView(name) end,
  }
end

local function bankOnly(button)
  local absent = button.hidden
  button.hidden = function() return view ~= "bank" or absent ~= nil and absent() end
  return button
end

local function onPageChanged()
  local state = pageState()
  local turned = state.page ~= shownPage
  shownPage = state.page
  if not window then return end
  if not turned then
    pushQuery(1)
    dirtyChrome = true
    wake()
    return
  end
  local per = perPage()
  local count = min(per, state.purchased - state.page * per)
  local tab = wantedTab
  wantedTab = nil
  if not tab or tab > count then tab = 1 end
  ns.GuildSelection.Single(sel, tab)
  wantAll = allTabs()
  SetCurrentGuildBankTab(tab)
  pushQuery(1)
  if tab ~= 1 then pushQuery(tab) end
  if view ~= "bank" then ns.GuildLog.SetView(view, tab) end
  stopEditing()
  if buying then
    buying = false
    StaticPopup_Show("CONFIRM_BUY_GUILDBANK_TAB")
  end
  settled = false
  dirtyAll = true
  dirtyChrome = true
  wake()
end

local function onSearch(_, text)
  searchText = text or ""
  updateAll()
end

local function build()
  local spacing = ns.Get(ID, "spacing") or 2
  local width = gridWidth()
  local outer = width + pad() * 2
  window = api:Window(ID, {
    text = function() return L.EV_TITLE_GUILDBANK end,
    subtitle = guildKey,
    search = {
      hint = function() return L.EV_SEARCH end,
      get = function() return searchText end,
      onInput = onSearch,
    },
    width = outer,
    height = 400,
    shown = false,
    groundAlpha = groundAlpha,
    point = { ns.Get(ID, "point") or "BOTTOMLEFT", UIParent, ns.Get(ID, "point") or "BOTTOMLEFT", ns.Get(ID, "x") or 0, ns.Get(ID, "y") or 150 },
    buttons = {
      viewButton("info", "INV_Misc_Book_09", GUILD_BANK_TAB_INFO),
      viewButton("money", "INV_Misc_Coin_01", GUILD_BANK_MONEY_LOG),
      viewButton("items", "INV_Misc_Note_01", GUILD_BANK_LOG),
      viewButton("bank", "INV_Misc_Bag_08", GUILD_BANK),
      bankOnly(ns.ClientSort("guild", "EV_SORT_GUILD", function(lines) lines:Add(tabName(currentTab()), "text", true) end)),
      bankOnly({
        text = function() return L.EV_GUILD_LAYOUT end,
        tip = function() return L.EV_GUILD_LAYOUT_TIP end,
        onClick = function()
          ns.Set(ID, "layout", ns.Get(ID, "layout") == "vertical" and "horizontal" or "vertical")
        end,
      }),
    },
  })
  sel = ns.GuildSelection.New()
  ns.GuildSelection.Single(sel, currentTab())
  window:SetFrameStrata("HIGH")
  root = CreateFrame("Frame", nil, window)
  root:SetWidth(outer)
  root:SetHeight(400)
  root:SetPoint("TOPLEFT", window, "TOPLEFT", 0, 0)
  root:SetFrameLevel(window:GetFrameLevel() + 5)

  foot = CreateFrame("Frame", nil, window)
  ns.HangUnder(foot, window)
  foot:SetWidth(outer)
  foot:SetHeight(1)
  tabs = api:Create("bar", foot, { layout = "FLOW", wrap = outer })
  tabs:SetPoint("TOPLEFT", foot, "TOPLEFT", 0, 0)
  ensureTabButtons()
  if EbonAPI.GuildBankPages then EbonAPI.GuildBankPages.Subscribe(onPageChanged) end
  ns.Marks.OnRefresh(function()
    if window:IsShown() then updateAll() end
  end)

  ensureBlock(1)

  money = api:Create("text", root, { width = width, text = moneyText })
  withdrawals = api:Create("text", root, { width = width, text = withdrawalsText })
  deposit = api:Create("button", root, {
    text = function() return L.EV_DEPOSIT end,
    onClick = function()
      StaticPopup_Hide("GUILDBANK_WITHDRAW")
      StaticPopup_Show("GUILDBANK_DEPOSIT")
    end,
  })
  withdraw = api:Create("button", root, {
    text = function() return L.EV_WITHDRAW end,
    disabled = function() return not CanWithdrawGuildBankMoney() end,
    onClick = function()
      if not CanWithdrawGuildBankMoney() then return end
      StaticPopup_Hide("GUILDBANK_DEPOSIT")
      StaticPopup_Show("GUILDBANK_WITHDRAW")
    end,
  })

  ns.Filters.Attach(filters, window, root)

  driver = CreateFrame("Frame")

  window:HookScript("OnShow", function()
    listen(true)
    dirtyAll, dirtyChrome = true, true
    wake()
    ns.Vault.Shown(ID)
  end)
  window:HookScript("OnHide", function()
    listen(false)
    StaticPopup_Hide("GUILDBANK_WITHDRAW")
    StaticPopup_Hide("GUILDBANK_DEPOSIT")
    StaticPopup_Hide("CONFIRM_BUY_GUILDBANK_TAB")
    buying = false
    wantedEdit = nil
    stopEditing()
    if isOpen then
      isOpen = false
      CloseGuildBankFrame()
    end
    ns.Vault.Hidden(ID)
  end)

  ns.OnChange(function(frameId, key)
    if frameId == "global" and key == "borderAlpha" and window then
      local a = ns.Get("global", "borderAlpha") or 0.5
      eachSlot(function(button) button:SetBorderAlpha(a) end)
      return
    end
    if frameId ~= ID or not window then return end
    if key == "allTabs" then
      wantAll = allTabs()
      if wantAll and isOpen and view == "bank" then
        dirtyAll, dirtyChrome = true, true
        wake()
      end
    end
    if key == "scale" or key == "alpha" or key == "showMoney" then applyView() end
    if key == "spacing" or key == "layout" or key == "scale" or key == "showFilters" then layout() end
    if key == "showFilters" then updateAll() end
    if key == "enabled" and not enabled() then
      isOpen = false
      window:Hide()
      restoreGameFrame()
    end
  end)

  layout()
  applyView()
end

function GuildBank.Open()
  if not enabled() then return end
  if not window then build() end
  view = "bank"
  ns.GuildSelection.Single(sel, currentTab())
  pushQuery(currentTab())
  wantAll = allTabs()
  if wantAll then openAll() end
  layout()
  window:Open()
  dirtyAll, dirtyChrome = true, true
  wake()
end

function GuildBank.Close()
  if window and window:IsShown() then window:Close() end
end

function GuildBank.IsOpen()
  return isOpen
end

function GuildBank.Window()
  return window
end

local aimedFrom

local function itemId(link)
  return link and tonumber(strmatch(link, "item:(%d+)"))
end

local function roomFor(tab, id, size)
  local _, _, _, canDeposit = GetGuildBankTabInfo(tab)
  if not (canDeposit and tabVisible(tab)) then return false, 0 end
  local holds, room = false, 0
  for i = 1, ROWS * COLUMNS do
    local texture, count, locked = GetGuildBankItemInfo(tab, i)
    if not texture then
      room = room + size
    elseif itemId(GetGuildBankItemLink(tab, i)) == id then
      holds = true
      if not locked then room = room + max(size - (count or size), 0) end
    end
  end
  return holds, room
end

local function depositTab(bag, slot)
  local _, count, locked = GetContainerItemInfo(bag, slot)
  local id = itemId(GetContainerItemLink(bag, slot))
  local size = id and select(8, GetItemInfo(id))
  if locked or not size then return nil end
  local need = count or 1
  local current = currentTab()
  local holds, room = roomFor(current, id, size)
  if holds and room >= need then return nil end
  local list = ns.GuildSelection.List(sel)
  for k = 1, #list do
    local tab = list[k]
    if tab ~= current then
      holds, room = roomFor(tab, id, size)
      if holds and room >= need then return tab end
    end
  end
  return nil
end

function GuildBank.AimDeposit(button, mouse)
  aimedFrom = nil
  if mouse ~= "RightButton" or not (isOpen and view == "bank" and window and window:IsShown()) then return end
  if ns.GuildSelection.Count(sel) < 2 or IsModifiedClick() or CursorHasItem() then return end
  if MerchantFrame and MerchantFrame:IsShown() then return end
  local tab = depositTab(button:GetParent():GetID(), button:GetID())
  if tab then
    aimedFrom = currentTab()
    SetCurrentGuildBankTab(tab)
  end
end

function GuildBank.EndDeposit()
  if aimedFrom then
    SetCurrentGuildBankTab(aimedFrom)
    aimedFrom = nil
  end
end

api:OnEvent("GUILDBANKFRAME_OPENED", function()
  if not enabled() then
    restoreGameFrame()
    return
  end
  isOpen = true
  hideGameFrame()
  ns.Vault.Show(ID)
end)

api:OnEvent("GUILDBANKFRAME_CLOSED", function()
  isOpen = false
  ns.Vault.Hide(ID)
end)

local originalLoadUI = GuildBankFrame_LoadUI
local function emptyLoadUI() end

local function syncLoader()
  if enabled() then
    if GuildBankFrame_LoadUI ~= emptyLoadUI then
      originalLoadUI = GuildBankFrame_LoadUI
      GuildBankFrame_LoadUI = emptyLoadUI
    end
  elseif GuildBankFrame_LoadUI == emptyLoadUI then
    GuildBankFrame_LoadUI = originalLoadUI
  end
end

EbonAPI.BagWindows.WhenReady(syncLoader)
ns.OnChange(function(frameId, key)
  if frameId == ID and key == "enabled" then syncLoader() end
end)

ns.Vault.Register(ID, {
  open = GuildBank.Open,
  close = GuildBank.Close,
  window = GuildBank.Window,
  foot = function() return foot end,
  rise = function() return rise end,
  available = GuildBank.IsOpen,
  remote = function() return ns.OwnsTool("guildBank") end,
  request = function()
    if EbonAPI.Actions and EbonAPI.Actions.OpenToolbeltGuildBank then EbonAPI.Actions.OpenToolbeltGuildBank() end
  end,
  label = function() return L.EV_TAB_GUILD end,
  icon = function() return ICON end,
  tip = function() return L.EV_TAB_GUILD_TIP end,
})
