EbonAPI = EbonAPI or {}
EbonAPI.LootCards = {}

local LootCards = EbonAPI.LootCards

local type, tonumber, pairs, ipairs, select, pcall, rawget = type, tonumber, pairs, ipairs, select, pcall, rawget
local sort, insert = table.sort, table.insert
local abs = math.abs
local _G = _G

local OFFER_OPCODE = 1248
local PICK_OPCODE = 1246
local EXAMINE_TICK = "EbonAPI.LootCards.examine"
local EXAMINE_STEP = 0.3
local EXAMINE_LIMIT = 8
local CARD_W, CARD_H = 216, 340
local MENU_NAME = "EbonholdLootCardsModeMenu"
local POPUP_MENU = "EBONHOLD_LOOT_MODE"
local POPUP_MODE = "^EBONHOLD_LOOT_MODE_(%d)$"
local OUR_BUTTON = "EBONAPI_LOOT_SELL_LOWER"
local TEXT_KEY = "Automatic: lower pieces are sold"

local SLOTS = {
  INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_BODY = { 4 }, INVTYPE_CHEST = { 5 },
  INVTYPE_ROBE = { 5 }, INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 },
  INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 },
  INVTYPE_WEAPON = { 16, 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
  INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_HOLDABLE = { 17 }, INVTYPE_RANGED = { 18 }, INVTYPE_THROWN = { 18 },
  INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_RELIC = { 18 },
}

local store
local fallback = false
local kept
local taken
local sentPick
local examining
local elapsed = 0
local verdict
local pickSeen
local hooked
local installed

local function settings()
  if not store then
    store = EbonAPI.DB.store("EbonAPI", { character = { lootSellLower = false } })
  end

  return store
end

function LootCards.IsSellLowerEnabled()
  local char = settings().char

  if char then
    return char.lootSellLower == true
  end

  return fallback
end

local function stopExamine()
  if examining then
    examining = false
    EbonAPI.Bus.untick(EXAMINE_TICK)
  end
end

function LootCards.SetSellLower(on)
  on = on and true or false

  local char = settings().char

  if char then
    char.lootSellLower = on
  else
    fallback = on
  end

  if on then
    EbonAPI.Actions.SetLootCardsMode(0)
  else
    stopExamine()
    taken = nil
    sentPick = nil
  end
end

function LootCards.Parse(body)
  if type(body) ~= "string" then
    return nil
  end

  local list, waiting = body:match("^OFFER|([^|]*)|%d|?(%d*)")

  if not list then
    return nil
  end

  local offer = { cards = {}, waiting = tonumber(waiting) or 0 }

  for part in list:gmatch("[^;]+") do
    local entry, count, affix = part:match("^(%d+)~%d+~[^~]*~?(%d*)~?(%-?%d*)$")

    if entry and #offer.cards < 3 then
      affix = tonumber(affix) or 0

      offer.cards[#offer.cards + 1] = {
        entry = tonumber(entry),
        item = affix ~= 0 and ("item:" .. entry .. ":0:0:0:0:0:" .. affix) or ("item:" .. entry),
        count = tonumber(count) or 1,
      }
    end
  end

  return offer
end

local function weakestWorn(equipLoc)
  local weakest

  for _, slot in ipairs(SLOTS[equipLoc]) do
    local link = GetInventoryItemLink("player", slot)
    local level = link and select(4, GetItemInfo(link)) or 0

    if not weakest or level < weakest then
      weakest = level
    end
  end

  return weakest or 0
end

function LootCards.Evaluate(offer)
  if type(offer) ~= "table" or type(offer.cards) ~= "table" then
    return nil
  end

  local allLower, best, bestValue = #offer.cards > 0, nil, -1

  for index, card in ipairs(offer.cards) do
    local name, _, _, level, _, _, _, _, equipLoc, _, price = GetItemInfo(card.item)

    if not name then
      return nil
    end

    local lower = SLOTS[equipLoc] ~= nil and (level or 0) < weakestWorn(equipLoc)

    if not lower then
      allLower = false
    end

    local value = (price or 0) * (card.count or 1)

    if value > bestValue then
      best, bestValue = index, value
    end
  end

  if not best then
    return { allLower = false, best = 1, entry = nil }
  end

  return { allLower = allLower, best = best, entry = offer.cards[best].entry }
end

local function cacheFrame()
  local frame = rawget(_G, "EbonholdCacheCards")

  return type(frame) == "table" and frame or nil
end

local function frameShown()
  local frame = cacheFrame()

  return frame ~= nil and frame:IsShown() and true or false
end

local function cardChildren(frame, buttons)
  local list = {}

  for _, child in ipairs({ frame:GetChildren() }) do
    if (child:GetObjectType() == "Button") == buttons and abs((child:GetWidth() or 0) - CARD_W) <= 1
        and abs((child:GetHeight() or 0) - CARD_H) <= 1 then
      list[#list + 1] = child
    end
  end

  sort(list, function(a, b)
    return (a:GetCenter() or 0) < (b:GetCenter() or 0)
  end)

  return list
end

local function cardButtons(frame)
  return cardChildren(frame, true)
end

function LootCards.Frames()
  local frame = cacheFrame()

  if not frame then
    return nil
  end

  return frame, cardButtons(frame), cardChildren(frame, false)
end

local function isCard(owner)
  local frame = cacheFrame()

  if not frame or not owner or owner:GetParent() ~= frame then
    return false
  end

  for _, button in ipairs(cardButtons(frame)) do
    if button == owner then
      return true
    end
  end

  return false
end

GameTooltip:HookScript("OnTooltipSetItem", function(tooltip)
  if isCard(tooltip:GetOwner()) then
    GameTooltip_ShowCompareItem(tooltip, 1)
  end
end)

local function choiceOpen()
  local pe = EbonAPI.Ebonhold.Raw()
  local perks = pe and pe.Perks

  return type(perks) == "table" and (perks.currentChoice ~= nil or perks.pendingSelectSpellId ~= nil)
end

local function inCombat()
  return InCombatLockdown() or UnitAffectingCombat("player")
end

local function requestUncached(offer)
  for _, card in ipairs(offer.cards) do
    if not GetItemInfo(card.item) then
      GameTooltip:SetOwner(UIParent, "ANCHOR_NONE")
      GameTooltip:SetHyperlink(card.item)
      GameTooltip:Hide()
    end
  end
end

local function clickBest(frame, rank)
  local button = cardButtons(frame)[rank]
  local script = button and button:GetScript("OnClick")

  if script then
    pcall(script, button, "LeftButton")
  end
end

local function ensureHook()
  local frame = cacheFrame()

  if not frame or hooked then
    return
  end

  hooked = true

  frame:HookScript("OnShow", function()
    if kept and LootCards.IsSellLowerEnabled() then
      LootCards.StartExamine()
    end
  end)
end

local function examineStep()
  elapsed = elapsed + EXAMINE_STEP

  ensureHook()

  if not kept or not LootCards.IsSellLowerEnabled() or elapsed > EXAMINE_LIMIT then
    stopExamine()
    return
  end

  if not verdict then
    verdict = LootCards.Evaluate(kept)

    if not verdict then
      requestUncached(kept)
      return
    end
  end

  if not verdict.allLower then
    stopExamine()
    return
  end

  if frameShown() then
    clickBest(cacheFrame(), verdict.best)
    return
  end

  stopExamine()

  if inCombat() or choiceOpen() then
    return
  end

  taken = verdict.entry
  sentPick = kept
  EbonAPI.Actions.PickLootCard(verdict.best - 1)
end

function LootCards.StartExamine()
  elapsed = 0
  verdict = nil
  pickSeen = false
  examining = true
  EbonAPI.Bus.tick(EXAMINE_TICK, EXAMINE_STEP, examineStep, "EbonAPI.LootCards")
end

local function onPick(body)
  if not examining or not verdict or not verdict.allLower or not frameShown() then
    return
  end

  pickSeen = true

  if tonumber(body) == verdict.best - 1 then
    taken = verdict.entry
  else
    taken = nil
  end

  stopExamine()
end

local function onOk(body)
  local entry = tonumber(body:match("^OK|(%d+)"))
  local previous = sentPick

  sentPick = nil
  kept = nil

  if previous then
    if previous.waiting > 0 then
      EbonAPI.Actions.RequestLootCardsOffer()
    else
      local bag = rawget(_G, "EbonholdLootCardsBag")

      if bag then
        bag:Hide()
      end
    end
  end

  if entry and taken and entry == taken then
    taken = nil

    if EbonAPI.Toolbelt.Owned("vendor") then
      EbonAPI.Actions.SellToolbeltList({ entry })
    end
  end
end

local function onServer(body)
  if type(body) ~= "string" or not LootCards.IsSellLowerEnabled() then
    return
  end

  local kind = body:match("^(%u+)|")

  if kind == "OFFER" then
    local offer = LootCards.Parse(body)

    if offer then
      kept = offer
      sentPick = nil
      ensureHook()
      LootCards.StartExamine()
    end
  elseif kind == "OK" then
    onOk(body)
  elseif kind == "FAIL" then
    taken = nil
    kept = nil
    sentPick = nil
    stopExamine()
  end
end

local function ourText()
  local texts = EbonAPI.L

  return texts and texts[TEXT_KEY] or TEXT_KEY
end

local function hookEasyMenu()
  hooksecurefunc("EasyMenu", function(list, frame, anchor, x, y, displayMode, autoHideDelay)
    if type(list) ~= "table" or list.ebonapiSellLower or type(frame) ~= "table" or frame ~= rawget(_G, MENU_NAME) then
      return
    end

    list.ebonapiSellLower = true

    local enabled = LootCards.IsSellLowerEnabled()

    for index = 2, #list do
      local line = list[index]
      local original = line.func

      line.func = function(...)
        LootCards.SetSellLower(false)

        if original then
          return original(...)
        end
      end

      if enabled then
        line.checked = false
      end
    end

    insert(list, {
      text = ourText(),
      checked = enabled,
      func = function() LootCards.SetSellLower(true) end,
    })

    CloseDropDownMenus()
    EasyMenu(list, frame, anchor, x, y, displayMode, autoHideDelay)
  end)
end

local function hookPortraitMenu()
  local menu = UnitPopupMenus and UnitPopupMenus[POPUP_MENU]

  if type(menu) ~= "table" or type(UnitPopupButtons) ~= "table" then
    return
  end

  UnitPopupButtons[OUR_BUTTON] = { text = ourText(), dist = 0 }
  insert(menu, OUR_BUTTON)

  hooksecurefunc("UnitPopup_OnClick", function(self)
    local value = self and self.value

    if value == OUR_BUTTON then
      LootCards.SetSellLower(true)
    elseif type(value) == "string" and value:match(POPUP_MODE) then
      LootCards.SetSellLower(false)
    end
  end)

  hooksecurefunc("UnitPopup_ShowMenu", function()
    if UIDROPDOWNMENU_MENU_LEVEL ~= 2 or UIDROPDOWNMENU_MENU_VALUE ~= POPUP_MENU then
      return
    end

    local enabled = LootCards.IsSellLowerEnabled()

    for i = 1, UIDROPDOWNMENU_MAXBUTTONS do
      local button = _G["DropDownList2Button" .. i]
      local check = _G["DropDownList2Button" .. i .. "Check"]

      if button and check and button:IsShown() and type(button.value) == "string" then
        if button.value == OUR_BUTTON then
          if enabled then check:Show() else check:Hide() end
        elseif enabled and button.value:match(POPUP_MODE) then
          check:Hide()
        end
      end
    end
  end)
end

local function install()
  if installed then
    return
  end

  installed = true
  hookEasyMenu()
  hookPortraitMenu()
end

local function onPeLoaded(name)
  if name == "ProjectEbonhold" then
    EbonAPI.Bus.offCore("ADDON_LOADED", onPeLoaded)
    install()
  end
end

EbonAPI.Bridge.on(OFFER_OPCODE, onServer)
EbonAPI.Bridge.onClient(PICK_OPCODE, onPick)

if EbonAPI.Ebonhold.IsPresent() then
  install()
else
  EbonAPI.Bus.onCore("ADDON_LOADED", onPeLoaded)
end
