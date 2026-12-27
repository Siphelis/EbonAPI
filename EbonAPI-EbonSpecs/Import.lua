local _, ns = ...

local Import = {}
ns.Import = Import

local T, L = ns.T, ns.L
local HINT = { 0.6, 0.6, 0.6 }
local veil, edit, msg, help, hint, card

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
  local empty = total == "empty"
  ns.Show(card, ranks)
  ns.Show(hint, empty)
  ns.Enable(card.button, ranks)
  msg:SetText("")
  help:SetText("")
  if ranks then
    local role = T.Role()
    local plan = ns.Rules.Plan(ranks, ns.Rules.Popularity(), role)
    card:Set({
      ranks = ranks,
      sub = format(L.ES_IMPORT_TOTAL, total, (UnitClass("player"))),
      plan = plan,
      choose = function()
        Import.Close()
        ns.Page.Choose(plan, ranks, role)
      end,
    })
  elseif not empty then
    local text, aid = Explain(total, limit, x, y)
    msg:SetText(text or "")
    help:SetText(aid or "")
  end
end

local function Build()
  local page = ns.Page.frame
  veil = CreateFrame("Frame", nil, page)
  veil:SetAllPoints()
  veil:SetFrameLevel(page:GetFrameLevel() + 4)
  veil:EnableMouse(true)
  veil:Hide()
  local shade = veil:CreateTexture(nil, "BACKGROUND")
  shade:SetAllPoints()
  shade:SetTexture(0, 0, 0, 0.62)

  local dialog = T.Dialog("EbonSpecsImport", veil, L.ES_IMPORT_TITLE)
  dialog:SetSize(531, page:GetHeight() - 13)
  dialog:SetPoint("CENTER")
  dialog:EnableMouse(true)

  ns.Text(dialog, 11, ns.SAND, "TOPLEFT", 24, -36):SetText(L.ES_PASTE)

  edit = CreateFrame("EditBox", nil, dialog, "InputBoxTemplate")
  edit:SetSize(478, 20)
  edit:SetPoint("TOPLEFT", 29, -52)
  edit:SetAutoFocus(true)
  edit:SetScript("OnTextChanged", Update)
  edit:SetScript("OnEscapePressed", Import.Close)
  edit:SetScript("OnEnterPressed", edit.ClearFocus)

  msg = ns.Text(dialog, 13, { 1, 0.27, 0.27 }, "TOPLEFT", 24, -93)
  help = ns.Text(dialog, 11, HINT)
  help:SetPoint("TOPLEFT", msg, "BOTTOMLEFT", 0, -10)
  for _, line in ipairs({ msg, help }) do
    line:SetWidth(483)
    line:SetJustifyH("LEFT")
  end
  hint = ns.Text(dialog, 12, HINT, "CENTER")
  hint:SetWidth(483)
  hint:SetText(L.ES_IMPORT_HELP)

  local cancel = T.Button(dialog, CANCEL, Import.Close, 108, 30)
  cancel:SetPoint("BOTTOMRIGHT", -24, 20)

  card = ns.Card(dialog)
  card:SetPoint("TOPLEFT", 0, -74)
  card:SetPoint("BOTTOMRIGHT")
  card.button:SetParent(dialog)
  card.button:ClearAllPoints()
  card.button:SetPoint("RIGHT", cancel, "LEFT", -13, 0)
  card.share:ClearAllPoints()
  card.share:SetPoint("RIGHT", card.button, "LEFT", -8, 0)

  veil:SetScript("OnShow", function()
    edit:SetText("")
    edit:SetFocus()
    Update()
  end)
end

function Import.Open()
  if not veil then Build() end
  veil:Show()
end

function Import.Close()
  if veil then veil:Hide() end
end
