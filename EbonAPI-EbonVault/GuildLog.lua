local _, ns = ...
local api = ns.api
local L = ns.L

local floor, ceil, max = math.floor, math.ceil, math.max

local MONEY_TAB = (MAX_GUILDBANK_TABS or 6) + 1
local LETTERS = 500
local MONEY_FORMATS = {
  deposit = GUILDBANK_DEPOSIT_MONEY_FORMAT,
  withdraw = GUILDBANK_WITHDRAW_MONEY_FORMAT,
  repair = GUILDBANK_REPAIR_MONEY_FORMAT,
  withdrawForTab = GUILDBANK_WITHDRAWFORTAB_MONEY_FORMAT,
  buyTab = GUILDBANK_BUYTAB_MONEY_FORMAT,
}

local GuildLog = {}
ns.GuildLog = GuildLog

local view, tab = "bank", 1
local panel, heading, scroll, info, save
local rows = {}

local function toggle(frame, on)
  if on then frame:Show() else frame:Hide() end
end

local function who(name)
  return NORMAL_FONT_COLOR_CODE .. (name or UNKNOWN) .. "|r"
end

local function stamp(year, month, day, hour)
  return " |cff009999" .. format(GUILD_BANK_LOG_TIME, RecentTimeDate(year, month, day, hour)) .. "|r"
end

local function tabName(index)
  local name = GetGuildBankTabInfo(index)
  if not name or name == "" then return format(L.EV_GB_TAB, index) end
  return name
end

local function itemLines()
  local _, _, viewable = GetGuildBankTabInfo(tab)
  if not viewable then return { { text = NO_VIEWABLE_GUILDBANK_LOGS } } end
  local out = {}
  for i = GetNumGuildBankTransactions(tab), 1, -1 do
    local kind, name, link, count, from, to, year, month, day, hour = GetGuildBankTransaction(tab, i)
    local text
    if kind == "move" then
      text = format(GUILDBANK_MOVE_FORMAT, who(name), link or UNKNOWN, count or 1, tabName(from), tabName(to))
    elseif kind == "deposit" or kind == "withdraw" then
      text = format(kind == "deposit" and GUILDBANK_DEPOSIT_FORMAT or GUILDBANK_WITHDRAW_FORMAT, who(name), link or UNKNOWN)
      if (count or 0) > 1 then text = text .. format(GUILDBANK_LOG_QUANTITY, count) end
    end
    if text then out[#out + 1] = { text = text .. stamp(year, month, day, hour), link = link } end
  end
  return out
end

local function moneyLines()
  local out = {}
  for i = GetNumGuildBankMoneyTransactions(), 1, -1 do
    local kind, name, amount, year, month, day, hour = GetGuildBankMoneyTransaction(i)
    local pattern = MONEY_FORMATS[kind]
    if pattern then
      out[#out + 1] = { text = format(pattern, who(name), GetCoinTextureString(amount or 0)) .. stamp(year, month, day, hour) }
    end
  end
  return out
end

local function rowEnter(row)
  if not row.link then return end
  GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
  GameTooltip:SetHyperlink(row.link)
  GameTooltip:Show()
end

local function rowClick(row, button)
  if row.link then SetItemRef(row.link:match("item:[^|]+"), row.link, button) end
end

local function rowAt(index)
  local row = rows[index]
  if row then return row end
  row = CreateFrame("Button", nil, scroll.child)
  row.text = EbonAPI.Bricks.text(row, "small", "text")
  row.text:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
  row.text:SetJustifyH("LEFT")
  row:SetScript("OnEnter", rowEnter)
  row:SetScript("OnLeave", function() GameTooltip:Hide() end)
  row:SetScript("OnClick", rowClick)
  rows[index] = row
  return row
end

local function paint(lines)
  local width, gap, y = scroll.viewWidth, ns.Gap(), 0
  for i = 1, #lines do
    local row = rowAt(i)
    row.link = lines[i].link
    row.text:SetWidth(width)
    row.text:SetText(lines[i].text)
    local height = ceil(row.text:GetStringHeight())
    row:SetWidth(width)
    row:SetHeight(height)
    row:SetPoint("TOPLEFT", scroll.child, "TOPLEFT", 0, -y)
    row:Show()
    y = y + height + gap
  end
  for i = #lines + 1, #rows do rows[i]:Hide() end
  scroll:SetContentHeight(y)
end

local function title()
  if view == "money" then return GUILD_BANK_MONEY_LOG end
  return format(view == "info" and GUILDBANK_INFO_TITLE_FORMAT or GUILDBANK_LOG_TITLE_FORMAT, tabName(tab))
end

local function build(parent)
  panel = CreateFrame("Frame", nil, parent)
  heading = api:Create("heading", panel, { text = title })
  heading:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)
  scroll = EbonAPI.Bricks.create("scroll", panel)
  scroll:SetMode("VERTICAL")
  info = api:Create("input", panel, {
    onChange = function(_, text) SetGuildBankText(tab, text) end,
  })
  info.edit:SetMaxLetters(LETTERS)
  save = api:Create("button", panel, {
    text = SAVE,
    onClick = function() info.edit:ClearFocus() end,
  })
  save:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, 0)
end

function GuildLog.Refresh()
  if not panel or not panel:IsShown() then return end
  heading:Refresh()
  local writing = view == "info"
  local editable = writing and CanEditGuildTabInfo(tab) and true or false
  toggle(scroll, not writing)
  toggle(info, writing)
  toggle(save, editable)
  if writing then
    info.edit:EnableMouse(editable)
    if not info.edit:HasFocus() then info:SetValue(GetGuildBankText(tab)) end
  else
    paint(view == "money" and moneyLines() or itemLines())
  end
end

function GuildLog.SetView(newView, newTab)
  if panel then
    info.edit:ClearFocus()
    scroll:SetOffset(0)
  end
  view, tab = newView, newTab
  if view == "items" then
    QueryGuildBankLog(tab)
  elseif view == "money" then
    QueryGuildBankLog(MONEY_TAB)
  elseif view == "info" then
    QueryGuildBankText(tab)
  end
end

function GuildLog.Place(parent, x, y, width, height)
  if not panel then build(parent) end
  local value, gap = ns.SkinValue, ns.Gap()
  panel:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
  panel:SetWidth(width)
  panel:SetHeight(height)
  heading.spec.width = width
  heading:Refresh()
  local top = heading:GetHeight() + gap
  local room = height - top
  scroll:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -top)
  scroll:SetWidth(width)
  scroll:SetHeight(room)
  scroll:SetView(width - value("widgets.scroll.width", 8) - gap, room)
  local around = value("widgets.input.top", 16) + value("widgets.input.linePad", 8) + value("widgets.input.bottom", 2)
  info.spec.width = width
  info.spec.lines = max(2, floor((room - save:GetHeight() - gap - around) / value("widgets.input.line", 14)))
  info:Refresh()
  info:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -top)
  panel:Show()
  GuildLog.Refresh()
end

function GuildLog.Hide()
  if panel then panel:Hide() end
end
