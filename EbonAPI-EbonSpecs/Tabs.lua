local _, ns = ...

local Tabs = {}
ns.Tabs = Tabs

local T = ns.T
local UNKNOWN = "Interface\\Icons\\INV_Misc_QuestionMark"
local SIDES = { { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" }, { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }
local MARKS = { { -1, 0, "ARTWORK" }, { 1, 0, "ARTWORK" }, { 0, -1, "ARTWORK" }, { 0, 1, "ARTWORK" }, { 0, 0, "OVERLAY" } }
local buttons = {}

local function edge(btn, layer, r, g, b, a, w)
  local list = {}
  for i, side in ipairs(SIDES) do
    local t = btn:CreateTexture(nil, layer)
    t:SetTexture(r, g, b, a)
    t:SetPoint(side[1])
    t:SetPoint(side[2])
    if i < 3 then t:SetHeight(w) else t:SetWidth(w) end
    list[i] = t
  end
  return list
end

local function show(list, on)
  for _, t in ipairs(list) do ns.Show(t, on) end
end

local function defaultIcon(i)
  local ranks = T.SpecRanks(i)
  local tab = ranks and ns.MainTab(ranks)
  return tab and T.Layout().tabs[tab].icon or UNKNOWN
end

local function currentIcon(i)
  return ns.db.char.icons[i] or defaultIcon(i)
end

local function tooltip(self)
  local i = self.index
  GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
  GameTooltip:SetText(T.SpecName(i), 1, 1, 1)
  if T.ActiveSpec() == i then
    GameTooltip:AddLine(ns.L.ES_TAB_ACTIVE, 0.1, 1, 0.1)
  else
    GameTooltip:AddLine(ns.L.ES_TAB_PREVIEW, 0.5, 0.5, 0.5)
  end
  GameTooltip:AddLine(ns.L.ES_TAB_RENAME, 0.5, 0.5, 0.5)
  GameTooltip:Show()
end

local function click(self, mouse)
  local i = self.index
  if mouse == "RightButton" then
    local default = defaultIcon(i)
    local name = T.SpecName(i)
    EbonAPI.IconPicker.Open({
      name = name,
      current = currentIcon(i),
      title = ns.L.ES_PICKER_TITLE,
      default = { icon = default, text = ns.L.ES_PICKER_DEFAULT, tip = ns.L.ES_PICKER_DEFAULT_TIP },
      onAccept = function(newName, texture)
        if newName ~= name then
          T.RenameSpec(i, newName)
        end
        ns.db.char.icons[i] = texture ~= default and texture or nil
        Tabs.Refresh()
      end,
    })
  else
    ns.Page.Close()
    T.ShowSpec(i)
  end
end

function Tabs.Build()
  local window = T.Window()
  for i = 1, 5 do
    T.SpecTab(i):Hide()
    local btn = CreateFrame("Button", nil, window)
    btn.index = i
    btn:SetSize(32, 32)
    btn:SetPoint("TOPRIGHT", window.board, "TOPLEFT", -6, -(40 + 42 * (i - 1)))
    btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local back = btn:CreateTexture(nil, "BACKGROUND")
    back:SetTexture("Interface\\SpellBook\\SpellBook-SkillLineTab")
    back:SetTexCoord(1, 0, 0, 1)
    back:SetSize(64, 64)
    back:SetPoint("TOPLEFT", -28, 11)
    btn.icon = btn:CreateTexture(nil, "BORDER")
    btn.icon:SetAllPoints()
    btn.gold = edge(btn, "OVERLAY", 1, 0.82, 0, 1, 2)
    local glow = btn:CreateTexture(nil, "HIGHLIGHT")
    glow:SetAllPoints()
    glow:SetTexture(0.2, 0.39, 0.8, 0.32)
    edge(btn, "HIGHLIGHT", 0.2, 0.39, 0.8, 1, 1)
    btn.mark = {}
    for k, o in ipairs(MARKS) do
      local t = btn:CreateTexture(nil, o[3])
      t:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
      t:SetSize(22, 22)
      t:SetPoint("TOPLEFT", 15 + o[1], -15 + o[2])
      if o[3] == "ARTWORK" then t:SetVertexColor(0, 0, 0) end
      btn.mark[k] = t
    end
    btn:SetScript("OnEnter", tooltip)
    btn:SetScript("OnLeave", GameTooltip_Hide)
    btn:SetScript("OnClick", click)
    buttons[i] = btn
  end
  Tabs.Refresh()
end

function Tabs.Refresh()
  local shown, active = T.ShownSpec(), T.ActiveSpec()
  for i, btn in ipairs(buttons) do
    btn.icon:SetTexture(currentIcon(i))
    show(btn.gold, shown == i)
    show(btn.mark, active == i)
  end
end
