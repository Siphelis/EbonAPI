local _, ns = ...

local Import = {}
ns.Import = Import

local T, L = ns.T, ns.L
local dialog, edit, msg, help, card

local function name(pos)
  return T.Layout()[pos].name
end

local function Explain(reason, a, b, c)
  if reason == "link" then
    return L.ES_ERR_LINK, L.ES_ERR_LINK_HELP
  elseif reason == "class" then
    local class = a and LOCALIZED_CLASS_NAMES_MALE[a]
    return class and format(L.ES_ERR_CLASS, class) or L.ES_ERR_CLASS_UNKNOWN, L.ES_ERR_CLASS_HELP
  elseif reason == "digits" then
    return L.ES_ERR_DIGITS
  elseif reason == "none" then
    return L.ES_ERR_NONE
  elseif reason == "points" then
    return format(L.ES_ERR_POINTS, a, b)
  elseif reason == "tier" then
    return format(L.ES_ERR_TIER, name(a), b, T.Layout().tabs[c].name)
  elseif reason == "prereq" then
    return format(L.ES_ERR_PREREQ, name(a), name(b), c)
  end
end

local function Update()
  local ranks, total, limit, x, y = T.Parse(edit:GetText())
  card:Hide()
  if ranks then
    local plan = ns.Rules.Plan(ranks, ns.Rules.Popularity())
    card:Set({
      ranks = ranks,
      sub = format(L.ES_IMPORT_TOTAL, total, (UnitClass("player"))),
      plan = plan,
      choose = function()
        Import.Close()
        ns.Page.Choose(plan)
      end,
    })
    card:Show()
    msg:SetText("")
    help:SetText("")
  elseif total == "empty" then
    msg:SetText("")
    help:SetText(L.ES_IMPORT_HELP)
  else
    local text, aid = Explain(total, limit, x, y)
    msg:SetText(text or "")
    help:SetText(aid or "")
  end
end

local function Build()
  dialog = CreateFrame("Frame", nil, ns.Page.frame)
  dialog:SetSize(620, ns.Page.frame:GetHeight() - 20)
  dialog:SetPoint("CENTER")
  dialog:SetFrameLevel(ns.Page.frame:GetFrameLevel() + 20)
  dialog:EnableMouse(true)
  dialog:SetBackdrop({
    bgFile = "Interface\\FrameGeneral\\UI-Background-Rock",
    edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
    tile = true, tileSize = 256, edgeSize = 32,
    insets = { left = 11, right = 12, top = 12, bottom = 11 },
  })

  local title = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
  title:SetPoint("TOP", 0, -20)
  title:SetText(L.ES_IMPORT_TITLE)
  title:SetTextColor(1, 0.82, 0)

  local paste = dialog:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  paste:SetPoint("TOP", title, "BOTTOM", 0, -16)
  paste:SetText(L.ES_PASTE)

  edit = CreateFrame("EditBox", nil, dialog, "InputBoxTemplate")
  edit:SetSize(564, 26)
  edit:SetPoint("TOP", paste, "BOTTOM", 0, -6)
  edit:SetAutoFocus(true)
  edit:SetScript("OnTextChanged", Update)
  edit:SetScript("OnEscapePressed", Import.Close)
  edit:SetScript("OnEnterPressed", edit.ClearFocus)

  msg = dialog:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  msg:SetPoint("TOP", edit, "BOTTOM", 0, -12)
  msg:SetWidth(560)
  msg:SetTextColor(1, 0.2, 0.2)

  help = dialog:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  help:SetPoint("TOP", msg, "BOTTOM", 0, -8)
  help:SetWidth(560)
  help:SetTextColor(0.6, 0.6, 0.6)

  card = ns.Card(dialog)
  card:SetPoint("TOPLEFT", edit, "BOTTOMLEFT", -22, -10)
  card:SetPoint("BOTTOMRIGHT", dialog, "BOTTOMRIGHT", -20, 48)
  card:Hide()

  local cancel = T.Button(dialog, CANCEL, Import.Close, 108, 30)
  cancel:SetPoint("BOTTOMRIGHT", -20, 14)

  dialog:SetScript("OnShow", function()
    edit:SetText("")
    edit:SetFocus()
    Update()
  end)
end

function Import.Open()
  if not dialog then Build() end
  dialog:Show()
end

function Import.Close()
  if dialog then dialog:Hide() end
end
