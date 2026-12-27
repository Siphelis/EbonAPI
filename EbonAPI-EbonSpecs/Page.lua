local _, ns = ...

local Page = {}
ns.Page = Page

local T, L = ns.T, ns.L
local win, page, band, import, toggle, share, auto, check, empty, pager, prev, nxt
local tabs = {}
local role, index = nil, 1

local TREES = { rows = 1, open = L.ES_PLAYERS, back = L.ES_TALENTS, empty = L.ES_EMPTY, make = ns.Card }
local GLYPHS = { rows = 2, open = L.ES_GLYPH_PLAYERS, back = L.ES_GLYPHS, empty = L.ES_GLYPH_EMPTY, list = ns.Rules.Glyphs, make = ns.GlyphCard }
local view = TREES
local TIGHT = 36

function TREES.list(shown)
  local groups, spec = ns.Rules.Groups(shown), T.ActiveSpec()
  local kept, goal = ns.Goal.Kept(spec), ns.Goal.Get(spec)
  if not goal or (kept.role or shown) ~= shown then return groups end
  local first = { rep = goal, n = 0, chosen = true }
  local list = { first }
  for _, group in ipairs(groups) do
    if T.Encode(group.rep) == kept.tree then first.n = group.n else list[#list + 1] = group end
  end
  return list
end

function TREES.set(card, group)
  ns.Show(card, group)
  if not group then return end
  if group.chosen then
    card:Set({
      label = L.ES_CHOSEN,
      ranks = group.rep,
      sub = group.n > 0 and ns.Players(group.n),
      choose = function() ns.Goal.Set(nil) end,
    })
    return
  end
  local by, plan = role, ns.Rules.Plan(group.rep, group.pop, role)
  card:Set({
    label = group.rank == 1 and L.ES_FIRST or format(L.ES_NTH, group.rank),
    ranks = group.rep,
    sub = ns.Players(group.n),
    plan = plan,
    choose = function() Page.Choose(plan, group.rep, by) end,
  })
end

function GLYPHS.set(card, group, total)
  ns.Show(card, total > 0)
  card:Set(group, role)
end

local function layout()
  local cw, ch = (page:GetWidth() - 2) / 3, (page:GetHeight() - 31) / view.rows - 1
  view.cards = view.cards or {}
  for k = 1, view.rows * 3 do
    local card = view.cards[k] or view.make(page)
    view.cards[k] = card
    card:ClearAllPoints()
    card:SetSize(cw, ch)
    card:SetPoint("TOPLEFT", (k - 1) % 3 * (cw + 1), -32 - floor((k - 1) / 3) * (ch + 1))
  end
end

local function fill()
  if not page:IsShown() then return end
  layout()
  role = role or T.Role() or "dps"
  local groups, per = view.list(role), #view.cards
  local all = ns.db.account.all
  local pages = all and math.max(1, math.ceil(#groups / per)) or 1
  index = math.min(math.max(index, 1), pages)
  local first = all and (index - 1) * per or 0
  for k, card in ipairs(view.cards) do view.set(card, groups[first + k], #groups) end
  empty:SetText(view.empty)
  ns.Show(empty, #groups == 0)
  ns.Show(pager, all and #groups > 0)
  if all then
    pager.text:SetFormattedText(L.ES_PAGES, first + 1, math.min(first + per, #groups), #groups)
    ns.Enable(prev, index > 1)
    ns.Enable(nxt, index < pages)
  end
  check:SetChecked(all)
  for _, t in pairs(tabs) do
    if t.role == role then
      t.text:SetTextColor(1, 1, 1)
      t.line:SetTexture(1, 0.82, 0, 1)
    else
      t.text:SetTextColor(unpack(ns.GOLD))
      t.line:SetTexture(0.24, 0.22, 0.19, 1)
    end
  end
end

function Page.Close()
  if page then page:Hide() end
end

function Page.Choose(plan, goal, by)
  if not T.Apply(plan) then return end
  ns.Goal.Set(goal, by)
  Page.Close()
end

function Page.Owned()
  if view == GLYPHS and page:IsShown() then ns.api:After("EbonSpecs.owned", 0.2, fill) end
end

local function follow()
  local now = win.applyBtn:IsShown() and TREES or GLYPHS
  if now == view then return end
  for _, card in ipairs(view.cards or {}) do card:Hide() end
  view, index = now, 1
  ns.Show(import, view == TREES)
  pager:SetPoint("RIGHT", import, view == TREES and "LEFT" or "RIGHT", view == TREES and -6 or 0, 0)
  Page.Close()
end

function Page.Refresh()
  if not page then return end
  follow()
  local anchor = win.petBtn and win.petBtn:IsShown() and win.petBtn or win.glyphBtn
  toggle:ClearAllPoints()
  toggle:SetPoint("LEFT", anchor, "RIGHT", 8, 0)
  toggle:SetText(page:IsShown() and view.back or view.open)
  if win.cancelBtn.text:GetText() ~= CANCEL then win.cancelBtn:SetText(L.ES_BACK) end
  local own = view == TREES and not page:IsShown()
  local followed = own and ns.Goal.Kept(T.ShownSpec())
  local width = followed and anchor == win.petBtn and TIGHT or ns.ICON
  ns.Show(share, own)
  ns.Show(auto, followed)
  share:Fit(width)
  auto:SetWidth(width)
  fill()
end

local function bar(on)
  ns.Show(band, on)
  win.applyBtn:SetAlpha(on and 0 or 1)
  win.cancelBtn:SetAlpha(on and 0 or 1)
end

function Page.Build()
  win = T.Window()

  page = CreateFrame("Frame", nil, win)
  Page.frame = page
  page:SetAllPoints(win.board)
  page:SetFrameLevel(win.board:GetFrameLevel() + 16)
  page:EnableMouse(true)
  page:Hide()
  local bg = page:CreateTexture(nil, "BACKGROUND")
  bg:SetAllPoints()
  bg:SetTexture(0, 0, 0, 1)

  band = CreateFrame("Frame", nil, win)
  band:SetSize(340, 38)
  band:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", 0, 0)
  band:SetFrameLevel(page:GetFrameLevel())
  band:EnableMouse(true)
  band:Hide()

  import = T.Button(band, L.ES_IMPORT, ns.Import.Open, 108, 30)
  import:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -20, 8)

  pager = CreateFrame("Frame", nil, band)
  pager:SetSize(170 + 64, 32)
  pager:SetPoint("RIGHT", import, "LEFT", -6, 0)
  pager.text = ns.Text(pager, 12, nil, "CENTER")
  local function arrow(name, point, step)
    local b = CreateFrame("Button", nil, pager)
    b:SetSize(32, 32)
    b:SetPoint(point)
    local p = "Interface\\Buttons\\UI-SpellbookIcon-" .. name .. "Page-"
    b:SetNormalTexture(p .. "Up")
    b:SetPushedTexture(p .. "Down")
    b:SetDisabledTexture(p .. "Disabled")
    b:SetScript("OnClick", function() index = index + step fill() end)
    return b
  end
  prev, nxt = arrow("Prev", "LEFT", -1), arrow("Next", "RIGHT", 1)

  for k, r in ipairs(T.ROLES) do
    local b = CreateFrame("Button", nil, page)
    b:SetSize(120, 28)
    b:SetPoint("TOP", page, "TOP", (k - 2) * 122, -2)
    b.role = r
    b.text = ns.Text(b, 14, ns.GOLD, "CENTER")
    b.text:SetText(L["ES_" .. strupper(r)])
    b.line = b:CreateTexture(nil, "ARTWORK")
    b.line:SetHeight(2)
    b.line:SetPoint("BOTTOMLEFT")
    b.line:SetPoint("BOTTOMRIGHT")
    b:SetScript("OnClick", function() role, index = r, 1 fill() end)
    tabs[r] = b
  end

  check = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
  check.text = ns.Text(page, 12, ns.SAND)
  check.text:SetPoint("RIGHT", page, "TOPRIGHT", -12, -18)
  check.text:SetText(L.ES_ALL)
  check:SetPoint("RIGHT", check.text, "LEFT", -2, 0)
  check:SetScript("OnClick", function(self)
    ns.db.account.all = self:GetChecked() and true or false
    index = 1
    fill()
  end)

  empty = ns.Text(page, 16, ns.GREY, "CENTER")

  page:SetScript("OnShow", function()
    bar(true)
    Page.Refresh()
  end)
  page:SetScript("OnHide", function()
    bar(false)
    ns.Import.Close()
    Page.Refresh()
  end)
  page:SetScript("OnSizeChanged", fill)

  toggle = T.Button(win, L.ES_PLAYERS, function() ns.Show(page, not page:IsShown()) end, 150, 30)

  share = ns.Share(win, T.VisibleRanks)
  share:SetPoint("LEFT", toggle, "RIGHT", 8, 0)

  auto = ns.Goal.Button(win)
  auto:SetPoint("LEFT", share, "RIGHT", 8, 0)

  Page.Refresh()
end
