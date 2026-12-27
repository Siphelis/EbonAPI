local T = {}

EbonAPI.Talents = T

local Ebonhold = EbonAPI.Ebonhold

local type, pairs, ipairs, next, pcall, select, tonumber, rawget = type, pairs, ipairs, next, pcall, select, tonumber, rawget
local min, max, sort, concat = math.min, math.max, table.sort, table.concat
local sub, match, gmatch, gsub, lower = string.sub, string.match, string.gmatch, string.gsub, string.lower

T.SLUGS = {
  WARRIOR = "warrior", PALADIN = "paladin", HUNTER = "hunter", ROGUE = "rogue", PRIEST = "priest",
  DEATHKNIGHT = "death-knight", SHAMAN = "shaman", MAGE = "mage", WARLOCK = "warlock", DRUID = "druid",
}

T.URL = "https://project-ebonhold.com/tools/talent-calculator"
T.BASE = 71
T.MAX = 115

local RED = "Interface\\AddOns\\ProjectEbonhold\\assets\\128redbutton9sliced"
local HALVES = { LEFT = { 0.006, 0.184 }, RIGHT = { 0.738, 0.916 } }
local AIM = { 0.3, 0.76, 1 }

local layout, glyphs
local handlers, hooked = {}, false
local received, asked, listening = {}, {}, false
local badge

local function pe()
  return Ebonhold.Raw()
end

local function spec()
  local root = pe()

  return root and root.Spec
end

function T.Layout()
  if layout then return layout end

  local count = GetNumTalentTabs(false, false)

  if not count or count < 1 then return nil end

  local list = { tabs = {} }

  for tab = 1, count do
    local name, icon, _, background = GetTalentTabInfo(tab)

    list.tabs[tab] = { name = name, icon = icon, background = background }

    local first = #list + 1

    for index = 1, GetNumTalents(tab, false, false) do
      local tname, ticon, tier, column, _, max = GetTalentInfo(tab, index, false, false)

      list[#list + 1] = {
        tab = tab, index = index, tier = tier, column = column, max = max, name = tname, icon = ticon,
        id = tonumber(match(GetTalentLink(tab, index) or "", "talent:(%d+)")),
      }
    end

    local part = {}

    for pos = first, #list do part[#part + 1] = list[pos] end

    sort(part, function(a, b)
      if a.tier ~= b.tier then return a.tier < b.tier end

      return a.column < b.column
    end)

    for offset, entry in ipairs(part) do list[first + offset - 1] = entry end
  end

  local where = {}

  for pos, entry in ipairs(list) do where[entry.tab * 1000 + entry.tier * 10 + entry.column] = pos end

  for _, entry in ipairs(list) do
    local tier, column = GetTalentPrereqs(entry.tab, entry.index)

    entry.req = tier and where[entry.tab * 1000 + tier * 10 + column] or nil
  end

  layout = list

  return list
end

function T.Learned()
  local list = T.Layout()

  if not list then return nil end

  local group, ranks = GetActiveTalentGroup(false, false), {}

  for pos, entry in ipairs(list) do
    ranks[pos] = select(5, GetTalentInfo(entry.tab, entry.index, false, false, group)) or 0
  end

  return ranks
end

function T.Sum(ranks)
  local total = 0

  for _, rank in ipairs(ranks) do total = total + rank end

  return total
end

function T.Glyphs()
  local group, kinds = GetActiveTalentGroup(false, false), { {}, {} }

  for socket = 1, 6 do
    local enabled, kind, spell = GetGlyphSocketInfo(socket, group)
    local list = enabled and spell and kinds[kind]

    if not list then return nil end

    list[#list + 1] = spell
  end

  local major, minor = kinds[1], kinds[2]

  sort(major)
  sort(minor)

  return #major == 3 and { major[1], major[2], major[3], minor[1], minor[2], minor[3] } or nil
end

function T.Glyph(spell)
  if not glyphs then
    glyphs = {}

    for id, kind, rune, item in gmatch(EbonAPI.GlyphData, "(%d+),(%d+),(%d+),(%d+)") do
      glyphs[tonumber(id)] = { kind = tonumber(kind), rune = tonumber(rune), item = tonumber(item) }
    end

    EbonAPI.GlyphData = nil
  end

  return glyphs[spell]
end

function T.GlyphState(spell)
  local group, glyph = GetActiveTalentGroup(false, false), T.Glyph(spell)

  for socket = 1, 6 do
    if select(3, GetGlyphSocketInfo(socket, group)) == spell then return "set" end
  end

  return glyph and glyph.item > 0 and (GetItemCount(glyph.item) or 0) > 0 and "bag" or nil
end

function T.GlyphSocket(spell, spells)
  local group, glyph, kept, best = GetActiveTalentGroup(false, false), T.Glyph(spell), {}, nil

  for _, other in ipairs(spells) do kept[other] = true end

  for socket = 1, 6 do
    local enabled, kind, current = GetGlyphSocketInfo(socket, group)

    if enabled and kind == glyph.kind then
      if not current then return socket end

      if not kept[current] then best = best or socket end
    end
  end

  return best
end

function T.Points()
  return T.Sum(T.Learned() or {}) + (GetUnspentTalentPoints(false, false, GetActiveTalentGroup(false, false)) or 0)
end

function T.Totals(ranks)
  local totals = { 0, 0, 0 }

  for pos, entry in ipairs(T.Layout() or {}) do
    totals[entry.tab] = (totals[entry.tab] or 0) + (ranks[pos] or 0)
  end

  return totals
end

function T.Encode(ranks)
  local list, parts = T.Layout(), {}

  for tab = 1, #list.tabs do
    local digits = {}

    for pos, entry in ipairs(list) do
      if entry.tab == tab then digits[#digits + 1] = ranks[pos] or 0 end
    end

    parts[tab] = (gsub(concat(digits), "0+$", ""))
  end

  return concat(parts, "-")
end

function T.Decode(text)
  local list = T.Layout()

  if not list or type(text) ~= "string" or not match(text, "^[0-9%-]*$") then return nil end

  local parts = {}

  for part in gmatch(text .. "-", "([^%-]*)%-") do parts[#parts + 1] = part end

  if #parts > 3 then return nil end

  local ranks, seen = {}, {}

  for pos, entry in ipairs(list) do
    seen[entry.tab] = (seen[entry.tab] or 0) + 1

    ranks[pos] = min(tonumber(sub(parts[entry.tab] or "", seen[entry.tab], seen[entry.tab])) or 0, entry.max)
  end

  return ranks
end

local function classToken()
  return select(2, UnitClass("player"))
end

function T.Link(ranks)
  return T.URL .. "?c=" .. T.SLUGS[classToken()] .. (T.Sum(ranks) > T.BASE and "&x=1" or "") .. "&t=" .. T.Encode(ranks)
end

function T.Check(ranks, limit)
  local list, total = T.Layout(), T.Sum(ranks)

  if total > limit then return "points", total, limit end

  local spent = {}

  for pos, entry in ipairs(list) do
    local row = entry.tab * 100 + entry.tier

    spent[row] = (spent[row] or 0) + (ranks[pos] or 0)
  end

  for pos, entry in ipairs(list) do
    if (ranks[pos] or 0) > 0 then
      local above = 0

      for tier = 1, entry.tier - 1 do above = above + (spent[entry.tab * 100 + tier] or 0) end

      if above < (entry.tier - 1) * 5 then return "tier", pos, (entry.tier - 1) * 5, entry.tab end

      local req = entry.req and list[entry.req]

      if req and (ranks[entry.req] or 0) < req.max then return "prereq", pos, entry.req, req.max end
    end
  end

  return nil
end

function T.Parse(text)
  text = gsub(text or "", "%s", "")

  if text == "" then return nil, "empty" end

  local host, path, query = match(text, "^https?://([^/?#]+)([^?#]*)%??([^#]*)")

  host = host and gsub(lower(host), "^www%.", "")

  if host ~= "project-ebonhold.com" or gsub(path, "/+$", "") ~= "/tools/talent-calculator" then return nil, "link" end

  query = "&" .. query

  local slug = match(query, "&c=([^&]*)")

  if slug ~= T.SLUGS[classToken()] then
    for token, value in pairs(T.SLUGS) do
      if value == slug then return nil, "class", token end
    end

    return nil, "class"
  end

  local ranks = T.Decode(match(query, "&t=([^&]*)") or "x")

  if not ranks then return nil, "digits" end

  local total = T.Sum(ranks)

  if total == 0 then return nil, "none" end

  local limit = match(query, "&x=([^&]*)") == "1" and T.MAX or T.BASE
  local reason, a, b, c = T.Check(ranks, limit)

  if reason then return nil, reason, a, b, c end

  return ranks, total, limit
end

function T.Window()
  return Ebonhold.Frame("EbonholdTalentFrame")
end

function T.SpecTab(index)
  return Ebonhold.Frame("EbonholdTalentFrameSpecTab" .. index)
end

function T.Dialog(name, parent, title)
  local frame = CreateFrame("Frame", name, parent, "ezCollectionsPortraitFrameTemplateNoCloseButton")

  frame.portrait:Hide()
  frame.PortraitFrame:Hide()
  frame.TopLeftCorner:Show()
  frame.TopRightCorner:SetTexCoord(0.8828125, 0.6328125, 0.28125, 0.53125)
  frame.TopRightCorner:SetPoint("TOPRIGHT", 6, 1)
  frame.TopBorder:SetPoint("TOPLEFT", frame.TopLeftCorner, "TOPRIGHT")
  frame.LeftBorder:SetPoint("TOPLEFT", frame.TopLeftCorner, "BOTTOMLEFT")
  frame.RightBorder:SetPoint("TOPRIGHT", frame.TopRightCorner, "BOTTOMRIGHT", -5, 0)
  frame.TitleBg:SetPoint("TOPRIGHT", -2, -3)
  frame.TitleText:SetText(title)

  return frame
end

function T.Button(parent, text, onClick, width, height)
  local utils = rawget(_G, "utils")

  return type(utils) == "table" and utils.CreateSimpleCustomButton
    and utils.CreateSimpleCustomButton(parent, text, onClick, width, height) or nil
end

function T.IconButton(parent, icon, onClick)
  local button, faces = CreateFrame("Button", nil, parent), {}

  button:SetSize(44, 30)

  for side, x in pairs(HALVES) do
    for _, layer in ipairs({ "BACKGROUND", "HIGHLIGHT" }) do
      local half = button:CreateTexture(nil, layer)

      half:SetTexture(RED)
      half:SetTexCoord(x[1], x[2], 0.514, 0.756)
      half:SetPoint("TOP" .. side)
      half:SetPoint("BOTTOM" .. (side == "LEFT" and "RIGHT" or "LEFT"), button, "BOTTOM")

      if layer == "HIGHLIGHT" then
        half:SetBlendMode("ADD")
        half:SetAlpha(0.3)
      else
        faces[half] = x
      end
    end
  end

  local function face(top, bottom)
    for half, x in pairs(faces) do half:SetTexCoord(x[1], x[2], top, bottom) end
  end

  local mark = button:CreateTexture(nil, "ARTWORK")

  mark:SetTexture(icon)
  mark:SetSize(20, 20)
  mark:SetPoint("CENTER")
  button.mark = mark

  button:SetScript("OnMouseDown", function() face(0.26, 0.502) end)
  button:SetScript("OnMouseUp", function() face(0.514, 0.756) end)
  button:SetScript("OnClick", onClick)

  return button
end

function T.OnRefresh(fn)
  handlers[#handlers + 1] = fn

  local frame = not hooked and pe() and pe().TalentFrame

  if frame then
    hooked = true

    hooksecurefunc(frame, "Refresh", function()
      for _, handler in ipairs(handlers) do pcall(handler) end
    end)
  end
end

function T.Refresh()
  local frame = pe() and pe().TalentFrame

  if frame then frame.Refresh() end
end

function T.OnSpec(fn)
  local s = spec()

  if s and s.AddListener then s.AddListener(fn) end
end

function T.ActiveSpec()
  local s = spec()

  return s and s.GetSelectedSpec and s.GetSelectedSpec()
end

function T.SpecName(index)
  local s = spec()

  return s and s.GetSpecName and s.GetSpecName(index)
end

function T.ShownSpec()
  for index = 1, 5 do
    local tab = T.SpecTab(index)
    local disabled = tab and rawget(_G, tab:GetName() .. "LeftDisabled")

    if disabled and disabled:IsShown() then return index end
  end

  return T.ActiveSpec()
end

local function click(button, times, key)
  local script = button and button:GetScript("OnClick")

  if script then
    for _ = 1, times do script(button, key) end
  end
end

function T.ShowSpec(index)
  click(T.SpecTab(index), 1, "LeftButton")
end

function T.RenameSpec(index, name)
  local names = rawget(_G, "SpecCustomNames")
  local s = spec()

  if names then names[index] = (name and name ~= "") and name or nil end

  if s and s.UpdateSelectedSpec then s.UpdateSelectedSpec(s.GetSelectedSpec()) end
end

local function onSpecTalents(value)
  received[value.specIndex] = value.ranks

  EbonAPI:Emit("TALENT_SPEC", value.specIndex)
end

function T.SpecRanks(index)
  if not listening then listening = EbonAPI.Decoders.subscribe(1300, onSpecTalents) end

  if index == T.ActiveSpec() then return T.Learned() end

  local list, known = T.Layout(), received[index]

  if not known then
    if not asked[index] then
      asked[index] = true

      EbonAPI.Actions.PreviewSpecTalents(index)
    end

    return nil
  end

  local ranks = {}

  for pos, entry in ipairs(list) do ranks[pos] = known[entry.id] or 0 end

  return ranks
end

local function collect(frame, depth, found)
  for _, child in ipairs({ frame:GetChildren() }) do
    if child.node and child.node.tab and child.node.index then found[#found + 1] = child end

    if depth > 1 then collect(child, depth - 1, found) end
  end

  return found
end

local function nodes(window, list)
  local at, buttons = {}, {}

  for pos, entry in ipairs(list) do at[entry.tab * 1000 + entry.index] = pos end

  for _, button in ipairs(collect(window.board, 3, {})) do
    buttons[at[button.node.tab * 1000 + button.node.index] or 0] = button
  end

  return buttons
end

local function shownRank(node)
  return tonumber(match(node.rankText:GetText() or "", "^%d+")) or 0
end

local function takeBack(button, onClick, buttons)
  local node, frame, freed = button.node, pe().TalentFrame, {}
  local tier, refresh = node.tier, frame.Refresh

  for _, other in pairs(buttons) do
    if other.node.prereq == node then
      freed[#freed + 1] = other.node
      other.node.prereq = nil
    end
  end

  node.tier, frame.Refresh = 99, function() end

  pcall(onClick, button, "RightButton")

  node.tier, frame.Refresh = tier, refresh

  for _, other in ipairs(freed) do other.prereq = node end

  frame.Refresh()
end

function T.FreePoints()
  local window, freed = T.Window(), false

  T.OnRefresh(function()
    if not freed then
      local buttons = nodes(window, T.Layout())

      freed = next(buttons) ~= nil

      for _, button in pairs(buttons) do
        local onClick = button:GetScript("OnClick")

        button:SetScript("OnClick", function(self, key)
          if key == "RightButton" then takeBack(self, onClick, buttons) else onClick(self, key) end
        end)
      end
    end

    if window.applyBtn:IsEnabled() and T.ShownSpec() == T.ActiveSpec()
      and T.Check(T.VisibleRanks(), T.MAX) and not T.Check(T.Learned(), T.MAX) then
      window.applyBtn:Disable()
      window.applyBtn:SetTextColor(0.5, 0.5, 0.5)
    end
  end)
end

function T.VisibleRanks()
  local list, ranks = T.Layout(), {}
  local buttons = nodes(T.Window(), list)

  for pos in ipairs(list) do
    ranks[pos] = buttons[pos] and shownRank(buttons[pos].node) or 0
  end

  return ranks
end

function T.ShowTarget(ranks)
  for pos, button in pairs(nodes(T.Window(), T.Layout())) do
    local node, target = button.node, ranks and ranks[pos] or 0
    local rank = shownRank(node)

    badge = badge or node.badge:GetWidth()

    if rank < target then
      local text = rank .. "/" .. target

      node.rankText:SetText(text)

      for _, shadow in ipairs(node.rankShadows) do shadow:SetText(text) end

      node.rankText:SetTextColor(AIM[1], AIM[2], AIM[3])
      node.ring:SetVertexColor(AIM[1], AIM[2], AIM[3])
      node.badge:SetWidth(max(badge, node.rankText:GetStringWidth()))
      node.badge:Show()
    else
      node.badge:SetWidth(badge)
    end
  end
end

function T.Editing()
  local window = T.Window()

  if not window:IsShown() then return false end

  if T.ShownSpec() ~= T.ActiveSpec() then return true end

  for _, button in pairs(nodes(window, T.Layout())) do
    if button.node.glow:IsShown() then return true end
  end

  return false
end

local function ordered(list)
  local order = {}

  for pos in ipairs(list) do order[pos] = pos end

  local function weight(pos)
    local entry = list[pos]

    return entry.tab * 1000 + entry.tier * 10 + entry.column + (entry.req and list[entry.req].tier == entry.tier and 5 or 0)
  end

  sort(order, function(a, b) return weight(a) < weight(b) end)

  return order
end

function T.Learn(ranks)
  local list, learned, group = T.Layout(), T.Learned(), GetActiveTalentGroup(false, false)

  ResetGroupPreviewTalentPoints(false, group)

  for _, pos in ipairs(ordered(list)) do
    for _ = learned[pos] + 1, ranks[pos] or 0 do
      AddPreviewTalentPoints(list[pos].tab, list[pos].index, 1, false, group)
    end
  end

  if (GetGroupPreviewTalentPointsSpent(false, group) or 0) > 0 then LearnPreviewTalents(false) end
end

function T.Commit()
  local window, learned = T.Window(), T.Learned()

  if T.ShownSpec() ~= T.ActiveSpec() or not window.applyBtn:IsEnabled() then return end

  for pos, rank in ipairs(T.VisibleRanks()) do
    if rank < learned[pos] then return end
  end

  click(window.applyBtn, 1, "LeftButton")
end

function T.Apply(ranks)
  local window, list = T.Window(), T.Layout()

  if not (window and window:IsShown() and list and window.board) or IsModifierKeyDown() then return false end

  T.ShowSpec(T.ActiveSpec())

  local cancel = window.cancelBtn

  if cancel and cancel:IsEnabled() then click(cancel, 1, "LeftButton") end

  local buttons, order = nodes(window, list), ordered(list)

  local learned, frame = T.Learned(), pe().TalentFrame
  local refresh, sound = frame.Refresh, GetCVar("Sound_EnableSFX")

  frame.Refresh = function() end

  SetCVar("Sound_EnableSFX", "0")

  local ok = pcall(function()
    for index = #order, 1, -1 do click(buttons[order[index]], learned[order[index]], "RightButton") end

    for _, pos in ipairs(order) do click(buttons[pos], ranks[pos] or 0, "LeftButton") end
  end)

  frame.Refresh = refresh

  SetCVar("Sound_EnableSFX", sound)

  frame.Refresh()

  return ok
end
