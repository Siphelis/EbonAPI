EbonAPI = EbonAPI or {}
EbonAPI.QuestLogSelect = {}

local QuestLogSelect = EbonAPI.QuestLogSelect
local Lib = EbonAPI.Lib
local Kit = EbonAPI.Kit
local QuestLog = EbonAPI.QuestLog
local QuestLogSelection = EbonAPI.QuestLogSelection
local L = EbonAPI.L
local S = EbonAPI.Skins.value

local type, ipairs = type, ipairs

local OWNER = EbonAPI.name
local TRACK, ABANDON = "track", "abandon"

local installed = false
local reported = false
local active = false
local wasBusy = false
local waiting = false
local panel, scroll, child, tabs, abandonButton, abandonProxy, cancelProxy, setInset

local function api(name)
  return rawget(_G, name)
end

local function fail(reason)
  if reported then return end

  reported = true
  Lib.report("QuestLogSelect: " .. reason, OWNER)
end

local function proxy(button)
  local view = {}

  function view:SetText(text)
    button:SetLabel(text)
  end

  function view:Enable()
    button:SetDisabledState(false)
  end

  function view:Disable()
    button:SetDisabledState(true)
  end

  function view:Show()
    button:Show()
  end

  function view:Hide()
    button:Hide()
  end

  function view:SetScript(_, handler)
    button.onClick = function()
      handler()
    end
  end
  return view
end

local function isHeader(frame)
  return frame.toggle ~= nil and frame.track == nil
end

local function isRow(frame)
  return frame.track ~= nil and frame.badge ~= nil
end

local function zoneChecked(ids)
  if #ids == 0 then return false end

  for _, questID in ipairs(ids) do
    if not QuestLog.isChecked(questID) then return false end
  end
  return true
end

local function newBox(frame, anchor, at, x, tip, onChange)
  local size = S("kit.questlog.box.size")
  local box = Kit.create(OWNER, "toggle", frame, {
    tone = "danger",
    width = size,
    height = size,
    tip = tip,
    onChange = onChange,
  })

  box:SetFrameLevel(frame:GetFrameLevel() + 2)
  box:SetPoint("CENTER", anchor, at, x, 0)
  box.box:ClearAllPoints()
  box.box:SetAllPoints(box)
  frame.ebonapiSelect = box
  return box
end

local function questBox(row)
  return row.ebonapiSelect or newBox(row, row.track, "CENTER", 0, nil, function(_, value)
    if row._questID then QuestLog.check({ row._questID }, value) end
  end)
end

local function zoneBox(header)
  return header.ebonapiSelect or newBox(header, header, "RIGHT", S("kit.questlog.box.x"), L.QUESTLOG_SELECT_ZONE, function(_, value)
    QuestLog.check(QuestLog.zoneIds(header._index), value)
  end)
end

local function release(frame)
  if frame.ebonapiSelect then frame.ebonapiSelect:Hide() end

  if frame.track then frame.track:Show() end
end

local function decorate(frame)
  if not frame:IsShown() then
    if frame.ebonapiSelect then frame.ebonapiSelect:Hide() end
    return
  end

  if isHeader(frame) then
    local box = zoneBox(frame)

    box:SetValue(zoneChecked(QuestLog.zoneIds(frame._index)))
    box:Show()
  elseif isRow(frame) then
    if frame._questID then
      local box = questBox(frame)

      frame.track:Hide()
      box:SetValue(QuestLog.isChecked(frame._questID))
      box:Show()
    else
      release(frame)
    end
  end
end

local function sweep()
  for _, frame in ipairs({ child:GetChildren() }) do
    if isHeader(frame) or isRow(frame) then
      if active then
        decorate(frame)
      else
        release(frame)
      end
    end
  end
end

local function arrange()
  if scroll:IsShown() then
    setInset(active and abandonButton:GetHeight() + S("kit.questlog.gap") or 0, -tabs:GetHeight())
  end
end

local function refresh()
  sweep()
  QuestLogSelection.refresh(abandonProxy, cancelProxy, active)
  arrange()
end

local function setMode(on)
  if on == active then return end

  active = on
  wasBusy = false
  tabs:Select(on and ABANDON or TRACK)

  if not on then QuestLog.clear() end

  refresh()
end

local function changed()
  local busy = QuestLogSelection.busy()

  tabs:SetDisabled(busy)

  if not active then return end

  if wasBusy and not busy then
    setMode(false)
    return
  end

  wasBusy = busy
  refresh()
end

local function buildTabs(list)
  local x, y = S("kit.questlog.tabs.x"), S("kit.questlog.tabs.y")

  tabs = Kit.create(OWNER, "tabRow", scroll, {
    onSelect = function(_, id)
      setMode(id == ABANDON)
    end,
  })

  tabs:SetPoint("BOTTOMLEFT", list, "TOPLEFT", x, y)
  tabs:SetPoint("BOTTOMRIGHT", list, "TOPRIGHT", -x, y)
  tabs:SetFrameLevel(panel:GetFrameLevel() + 6)
  tabs.rule:Hide()
  tabs:SetTabs({
    { id = TRACK, text = L.QUESTLOG_TRACK },
    { id = ABANDON, text = L.QUESTLOG_ABANDON, tone = "danger" },
  })
  tabs:Select(TRACK)
end

local function newButton(list, from, to, left, right, spec)
  local gap = S("kit.questlog.gap")
  local button = Kit.create(OWNER, "button", scroll, spec)

  button:SetPoint("TOPLEFT", list, from, left * gap, -gap)
  button:SetPoint("TOPRIGHT", list, to, right * gap, -gap)
  button:SetFrameLevel(panel:GetFrameLevel() + 6)
  button:Hide()
  return button
end

local function buildButtons(list)
  abandonButton = newButton(list, "BOTTOMLEFT", "BOTTOM", 1, -0.5, { text = QuestLogSelection.label })
  abandonProxy = proxy(abandonButton)
  cancelProxy = proxy(newButton(list, "BOTTOM", "BOTTOMRIGHT", 0.5, -1, { text = L.UI_CANCEL }))

  QuestLogSelection.bind(abandonProxy, cancelProxy, function()
    setMode(false)
  end)
end

local function awaitPanel()
  local map = api("WorldMapFrame")

  if waiting or not map or not map.HookScript then return end

  waiting = true

  map:HookScript("OnShow", function()
    if not installed then Lib.safeCall(QuestLogSelect.install) end
  end)
end

function QuestLogSelect.install()
  if installed then return end

  local missing

  panel = api("DragonUIWorldMapQuestLog")
  scroll = api("DragonUIWorldMapQuestList")

  local manager = api("DragonUI")
  local map = manager and manager.WorldMap

  if not panel then
    awaitPanel()
    return
  end

  if not scroll then
    missing = "DragonUIWorldMapQuestList"
  elseif not map or not map.listFrame then
    missing = "DragonUI.WorldMap.listFrame"
  elseif type(map.SetListInset) ~= "function" then
    missing = "DragonUI.WorldMap.SetListInset"
  elseif not scroll.GetScrollChild or not scroll:GetScrollChild() then
    missing = "DragonUIWorldMapQuestList scroll child"
  elseif type(api("hooksecurefunc")) ~= "function" or not Kit or type(Kit.create) ~= "function" then
    missing = "hooksecurefunc or Kit.create"
  end

  if missing then
    fail("missing " .. missing .. ", selection mode not installed")
    return
  end

  installed = true
  child = scroll:GetScrollChild()
  setInset = map.SetListInset

  buildTabs(map.listFrame)
  buildButtons(map.listFrame)
  arrange()
  hooksecurefunc(map, "SetListInset", arrange)
  scroll:HookScript("OnShow", arrange)

  local previous = QuestLog.onChange

  QuestLog.onChange = function(...)
    if type(previous) == "function" then
      previous(...)
    end

    Lib.safeCall(changed)
  end

  hooksecurefunc(child, "SetHeight", function()
    if active then Lib.safeCall(sweep) end
  end)

  panel:HookScript("OnHide", function()
    setMode(false)
  end)
end
