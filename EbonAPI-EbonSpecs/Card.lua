local _, ns = ...
local T, L = ns.T, ns.L

local PARTS = { "TopLeft", "TopRight", "BottomLeft", "BottomRight" }
local WHITE = { 1, 1, 1 }
local ROWS = 12
ns.GOLD, ns.SAND, ns.GREY = { 1, 0.82, 0 }, { 0.9, 0.86, 0.76 }, { 0.5, 0.5, 0.5 }
ns.GREEN = { 0.1, 1, 0.1 }
ns.ICON = 44

function ns.Text(parent, size, color, point, x, y)
  local s = parent:CreateFontString(nil, "OVERLAY")
  s:SetFont(STANDARD_TEXT_FONT, size)
  s:SetTextColor(unpack(color or WHITE))
  if point then s:SetPoint(point, x or 0, y or 0) end
  return s
end

function ns.Show(region, on)
  if on then region:Show() else region:Hide() end
end

function ns.Enable(button, on)
  if on then button:Enable() else button:Disable() end
  local c = on and 1 or 0.5
  if button.text then button.text:SetTextColor(c, c, c) end
end

function ns.Players(n)
  return n == 1 and L.ES_PLAYER or format(L.ES_PLAYERS_N, n)
end

function ns.Split(ranks)
  return format("%d |cff8f887a/|r %d |cff8f887a/|r %d", unpack(T.Totals(ranks)))
end

function ns.MainTab(ranks)
  local tot, best = T.Totals(ranks), nil
  for t = 1, 3 do
    if tot[t] > (best and tot[best] or 0) then best = t end
  end
  return best
end

local SHARE_TIP = {
  anchor = "ANCHOR_TOP",
  key = function(b) return b.done and L.ES_COPIED or b.tip end,
  fill = function(b, tip)
    tip:SetText(b.title, 1, 1, 1)
    if b.done then
      tip:AddLine(L.ES_COPIED, unpack(ns.GREEN))
    else
      tip:AddLine(b.tip, 0.8, 0.8, 0.8, true)
    end
  end,
}

local function ShareButton(parent, icon, title, tip, onClick)
  local b = T.IconButton(parent, icon, onClick)
  b.title, b.tip = title, tip
  return EbonAPI.Tip.bind(b, SHARE_TIP)
end

function ns.Share(parent, ranks)
  local f = CreateFrame("Frame", nil, parent)
  local open = ns.api:LinkMethod() == "open" and ShareButton(f, "Interface\\AddOns\\EbonAPI-EbonSpecs\\Media\\Open", L.ES_SHARE, L.ES_SHARE_TIP, function()
    ns.api:OpenLink(T.Link(ranks()))
  end)
  if open then open:SetPoint("LEFT") end
  local copy = ShareButton(f, EbonAPI.Bricks.media("signs") .. "Copy", L.ES_COPY, L.ES_COPY_TIP, function(self)
    self.done = ns.api:Copy(T.Link(ranks()), L.ES_COPY)
    EbonAPI.Tip.refresh(self)
  end)
  copy:SetPoint("RIGHT")
  copy:HookScript("OnLeave", function(self) self.done = nil end)
  function f:Fit(width)
    if open then open:SetWidth(width) end
    copy:SetWidth(width)
    self:SetSize(open and width * 2 + 8 or width, 30)
  end
  f:Fit(ns.ICON)
  return f
end

function ns.Art(frame)
  local parts = {}
  for _, k in ipairs(PARTS) do
    parts[k] = frame:CreateTexture(nil, "BACKGROUND")
    parts[k]:SetPoint(strupper(k))
  end
  return function(tab, alpha)
    local w, h = frame:GetWidth(), frame:GetHeight()
    local lw, th = w * 256 / 320, h * 256 / 384
    local back = T.Layout().tabs[tab or 1].background
    for k, tex in pairs(parts) do
      ns.Show(tex, back)
      if back then tex:SetTexture("Interface\\TalentFrame\\" .. back .. "-" .. k) end
      tex:SetAlpha(alpha)
      tex:SetWidth(strfind(k, "Left") and lw or w - lw)
      tex:SetHeight(strfind(k, "Top") and th or h - th)
    end
  end
end

local TALENT_TIP = {
  anchor = "ANCHOR_RIGHT",
  key = function(cell) return cell.link end,
  fill = function(cell, tip) tip:SetHyperlink(cell.link) end,
}

local function Cell(card)
  local c = CreateFrame("Frame", nil, card)
  c:EnableMouse(true)
  c.icon = c:CreateTexture(nil, "BACKGROUND")
  c.icon:SetAllPoints()
  c.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
  c.shade = c:CreateTexture(nil, "ARTWORK")
  c.shade:SetTexture(0, 0, 0, 0.75)
  c.rank = ns.Text(c, 10, nil, "BOTTOMRIGHT", -1, 1)
  c.shade:SetPoint("TOPLEFT", c.rank, -1, 1)
  c.shade:SetPoint("BOTTOMRIGHT", c.rank, 1, -1)
  return EbonAPI.Tip.bind(c, TALENT_TIP)
end

function ns.Card(parent)
  local f = CreateFrame("Frame", nil, parent)
  local art, cells, names = ns.Art(f), {}, {}
  local label = ns.Text(f, 14, ns.GOLD, "TOP", 0, -12)
  local totals = ns.Text(f, 24)
  local sub = ns.Text(f, 12)
  local diff = ns.Text(f, 12, ns.SAND, "BOTTOM", 0, 56)
  for t = 1, 3 do names[t] = ns.Text(f, 11, ns.SAND) end
  local share = ns.Share(f, function() return f.info.ranks end)
  f.button = T.Button(f, L.ES_CHOOSE, function()
    if f.info and f.info.choose then f.info.choose() end
  end, 170, 30)
  f.button:SetPoint("BOTTOM", -(share:GetWidth() + 8) / 2, 20)
  share:SetPoint("LEFT", f.button, "RIGHT", 8, 0)
  f.share = share

  local function Update()
    local info = f.info
    if not info then return end
    local w, h = f:GetWidth(), f:GetHeight()
    local lay = T.Layout()
    local tot = T.Totals(info.ranks)
    local o = info.label and 0 or 22
    label:SetText(info.label or "")
    totals:SetText(ns.Split(info.ranks))
    totals:ClearAllPoints()
    totals:SetPoint("TOP", 0, o - 34)
    sub:SetText(info.sub or "")
    sub:ClearAllPoints()
    sub:SetPoint("TOP", 0, o - 66)
    if info.plan then diff:SetFormattedText(L.ES_DIFF, ns.Rules.Diff(info.plan)) else diff:SetText("") end
    f.button:SetText(info.plan and L.ES_CHOOSE or L.ES_UNFOLLOW)
    ns.Enable(f.button, info.choose)
    if w < 1 or not lay then return end
    art(ns.MainTab(info.ranks), info.label and 0.42 or 0)
    local step = math.max(1, floor(math.min(28, (w - 24) / 13, (h - 190 + o) / ROWS)))
    local x0, y0 = (w - 13 * step) / 2, o - 96
    for i, e in ipairs(lay) do
      local c = cells[i]
      if not c then
        c = Cell(f)
        c.icon:SetTexture(e.icon)
        cells[i] = c
      end
      local r = info.ranks[i] or 0
      c.link = e.id and format("talent:%d:%d", e.id, r - 1)
      c:SetSize(step - 3, step - 3)
      c:ClearAllPoints()
      c:SetPoint("TOPLEFT", x0 + (e.tab - 1) * 4.5 * step + (e.column - 1) * step + 1.5, y0 - (e.tier - 1) * step - 1.5)
      c.icon:SetDesaturated(r == 0)
      c.icon:SetAlpha(r == 0 and 0.45 or 1)
      c.rank:SetFont(STANDARD_TEXT_FONT, math.max(8, step * 0.4), "OUTLINE")
      c.rank:SetText(r)
      c.rank:SetTextColor(unpack(r == e.max and ns.GOLD or ns.GREEN))
      ns.Show(c.rank, r > 0)
      ns.Show(c.shade, r > 0)
    end
    for t = 1, 3 do
      names[t]:SetWidth(4.5 * step)
      names[t]:ClearAllPoints()
      names[t]:SetPoint("TOP", f, "TOPLEFT", x0 + (t - 1) * 4.5 * step + 2 * step, y0 - ROWS * step - 4)
      names[t]:SetText((lay.tabs[t] and lay.tabs[t].name or "") .. " " .. tot[t])
    end
  end

  f:SetScript("OnSizeChanged", Update)
  function f:Set(info)
    self.info = info
    Update()
  end
  return f
end
