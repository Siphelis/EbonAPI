local _, ns = ...
local T, L = ns.T, ns.L

local SHEET = "Interface\\Spellbook\\UI-GlyphFrame"
local RUNE = "Interface\\Spellbook\\UI-Glyph-Rune"
local HEIGHT, WIDTH, MIDDLE = 404, 324, 0.531
local PLACES = { { 177, 116 }, { 283, 299 }, { 71, 299 }, { 73, 178 }, { 283, 178 }, { 178, 359 } }
local BLUE, GREEN, GREY = { 0.4, 0.73, 1 }, ns.GREEN, { 0.66, 0.64, 0.6 }
local KINDS = {
  {
    name = L.ES_GLYPH_MAJOR, tint = { 1, 0.25, 0 }, dull = 0.39,
    { "BACKGROUND", 108, 0, 0.740234375, 0.953125, 0.484375, 0.697265625 },
    { "BORDER", 70, 0, 0, 0.12890625, 0.87109375, 1 },
    { "OVERLAY", 82, -1, 0.767578125, 0.92578125, 0.32421875, 0.482421875 },
  },
  {
    name = L.ES_GLYPH_MINOR, tint = { 0, 0.25, 1 }, dull = 0.25,
    { "BACKGROUND", 86, 0, 0.765625, 0.927734375, 0.15625, 0.31640625 },
    { "BORDER", 64, 0, 0.130859375, 0.259765625, 0.87109375, 1 },
    { "OVERLAY", 62, 1, 0.787109375, 0.908203125, 0.033203125, 0.154296875 },
  },
}

local placer

local function hidePlacer()
  if not placer or not placer:IsShown() or InCombatLockdown() then return end
  placer:Hide()
  EbonAPI.Tip.hide(placer)
end

local function side(cell)
  return cell:GetCenter() * cell:GetEffectiveScale() > GetScreenWidth() * UIParent:GetEffectiveScale() * 0.6
    and "ANCHOR_LEFT" or "ANCHOR_RIGHT"
end

local TIP = {
  anchor = side,
  key = function(cell)
    return cell.spell and cell.spell .. (T.GlyphState(cell.spell) or "") .. (InCombatLockdown() and "!" or "")
  end,
  fill = function(cell, tip)
    local state, effect = T.GlyphState(cell.spell), EbonAPI.EchoCatalog.Description(cell.spell)
    tip:SetText((GetSpellInfo(cell.spell)), 1, 1, 1)
    tip:AddLine(cell.kind.name, unpack(BLUE))
    if effect then tip:AddLine(effect, 1, 0.82, 0, true) end
    if state == "set" then
      tip:AddLine(L.ES_GLYPH_SET, unpack(GREEN))
    elseif state == "bag" then
      tip:AddLine(L.ES_GLYPH_BAG .. (InCombatLockdown() and "" or " " .. L.ES_GLYPH_PLACE), GREEN[1], GREEN[2], GREEN[3], true)
    else
      tip:AddLine(L.ES_GLYPH_MISSING, unpack(GREY))
    end
  end,
}

local function makePlacer()
  placer = CreateFrame("Button", nil, UIParent, "SecureActionButtonTemplate")
  placer:Hide()
  placer:RegisterForClicks("LeftButtonUp")
  placer:SetAttribute("type1", "macro")
  EbonAPI.Tip.bind(placer, TIP)
  placer:HookScript("OnLeave", hidePlacer)
  ns.api:OnEvent("PLAYER_REGEN_DISABLED", hidePlacer)
  ns.api:OnEvent("USE_GLYPH", function()
    ns.api:After("EbonSpecs.place", 0.1, function()
      if SpellIsTargeting() and not StaticPopup_Visible("CONFIRM_GLYPH_PLACEMENT") then ns.Page.Close() end
    end)
  end)
end

local function offer(cell)
  if InCombatLockdown() or T.GlyphState(cell.spell) ~= "bag" then return end
  local socket = T.GlyphSocket(cell.spell, cell.spells)
  if not socket then return end
  if not placer then makePlacer() end
  local scale, x, y = cell:GetEffectiveScale() / UIParent:GetEffectiveScale(), cell:GetCenter()
  placer.cell, placer.spell, placer.kind = cell, cell.spell, cell.kind
  placer:SetAttribute("macrotext1", format("/use item:%d\n/click GlyphFrameGlyph%d", T.Glyph(cell.spell).item, socket))
  placer:SetFrameStrata(cell:GetFrameStrata())
  placer:SetFrameLevel(cell:GetFrameLevel() + 5)
  placer:SetSize(cell:GetWidth() * scale, cell:GetHeight() * scale)
  placer:ClearAllPoints()
  placer:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x * scale, y * scale)
  placer:Show()
end

local function withdraw(cell)
  if placer and placer.cell == cell then hidePlacer() end
end

local function Circle(parent, kind)
  local c = CreateFrame("Frame", nil, parent)
  c.kind, c.parts = kind, {}
  c:SetSize(80, 80)
  c:EnableMouse(true)
  for i, look in ipairs(kind) do
    local t = c:CreateTexture(nil, look[1])
    t:SetTexture(SHEET)
    t:SetTexCoord(look[4], look[5], look[6], look[7])
    t:SetSize(look[2], look[2])
    t:SetPoint("CENTER", 0, look[3])
    c.parts[i] = t
  end
  c.rune = c:CreateTexture(nil, "ARTWORK")
  c.rune:SetSize(53, 53)
  c.rune:SetPoint("CENTER")
  c.parts[#c.parts + 1] = c.rune
  EbonAPI.Tip.bind(c, TIP)
  c:HookScript("OnEnter", offer)
  c:HookScript("OnLeave", function(self)
    if not self:IsMouseOver() then withdraw(self) end
  end)
  c:SetScript("OnHide", withdraw)
  return c
end

local function paint(c)
  local glyph, state = T.Glyph(c.spell), T.GlyphState(c.spell)
  c.rune:SetTexture(RUNE .. (glyph and glyph.rune > 0 and "-" .. glyph.rune or "1"))
  for _, t in ipairs(c.parts) do t:SetDesaturated(not state) end
  if state then
    c.rune:SetVertexColor(unpack(c.kind.tint))
  else
    c.rune:SetVertexColor(c.kind.dull, c.kind.dull, c.kind.dull)
  end
  c:SetAlpha(state and 1 or 0.5)
  EbonAPI.Tip.refresh(c)
  if state ~= "bag" or placer and placer.spell ~= c.spell then withdraw(c) end
end

function ns.GlyphCard(parent)
  local f = CreateFrame("Frame", nil, parent)
  local art, circles = ns.Art(f), {}
  local label = ns.Text(f, 14, ns.GOLD, "TOP", 0, -10)
  for i = 1, 6 do circles[i] = Circle(f, KINDS[i > 3 and 2 or 1]) end

  local function Update()
    local set, h = f.set, f:GetHeight()
    if h < 1 or not f.role or not T.Layout() then return end
    local best = ns.Rules.Groups(f.role)[1]
    art(ns.MainTab(best and best.rep or T.Learned()), set and 0.42 or 0.16)
    label:SetText(set and ns.Players(set.n) or "")
    local scale = math.min(h / HEIGHT, f:GetWidth() / WIDTH)
    for i, c in ipairs(circles) do
      ns.Show(c, set)
      if set then
        c.spell, c.spells = set.spells[i], set.spells
        c:SetScale(scale)
        c:ClearAllPoints()
        c:SetPoint("CENTER", f, "TOP", PLACES[i][1] - 177, 237.5 - PLACES[i][2] - MIDDLE * h / scale)
        paint(c)
      end
    end
  end

  f:SetScript("OnSizeChanged", Update)
  function f:Set(set, role)
    self.set, self.role = set, role
    Update()
  end
  return f
end
