EbonAPI = EbonAPI or {}
EbonAPI.Numerals = {}

local Numerals = EbonAPI.Numerals
local DB = EbonAPI.DB

local STEPS = {
  { 1000, "M" }, { 900, "CM" }, { 500, "D" }, { 400, "CD" }, { 100, "C" }, { 90, "XC" },
  { 50, "L" }, { 40, "XL" }, { 10, "X" }, { 9, "IX" }, { 5, "V" }, { 4, "IV" }, { 1, "I" },
}

local VALUES = { I = 1, V = 5, X = 10, L = 50, C = 100, D = 500, M = 1000 }

local store = nil

local function held()
  if not DB or not DB.isAttached() then
    return nil
  end

  if not store then
    store = DB.store("EbonAPI", { account = { numerals = { arabic = false } } })
  end

  return store.account.numerals
end

function Numerals.isArabic()
  local values = held()

  return values ~= nil and values.arabic == true
end

function Numerals.roman(n)
  n = math.floor(tonumber(n) or 0)

  if n <= 0 then
    return tostring(n)
  end

  local parts = {}

  for i = 1, #STEPS do
    local step = STEPS[i]

    while n >= step[1] do
      parts[#parts + 1] = step[2]
      n = n - step[1]
    end
  end

  return table.concat(parts)
end

function Numerals.tier(n)
  if Numerals.isArabic() then
    return tostring(n)
  end

  return Numerals.roman(n)
end

local function parse(token)
  local total = 0

  for i = 1, #token do
    local value = VALUES[token:sub(i, i)]
    local after = VALUES[token:sub(i + 1, i + 1)]

    if after and after > value then
      total = total - value
    else
      total = total + value
    end
  end

  if Numerals.roman(total) ~= token then
    return nil
  end

  return total
end

local function localize(text)
  if type(text) ~= "string" then
    return text
  end

  return (text:gsub("(%s)([IVXLCDM]+)(%f[%z%s|])", function(space, token, tail)
    local value = parse(token)

    if not value then
      return nil
    end

    return space .. tostring(value) .. tail
  end, 1))
end

Numerals.localize = localize

local installed = false
local hooked = {}
local original = {}
local mine = {}
local busy = false

local function PE()
  local root = _G.ProjectEbonhold

  if type(root) ~= "table" then
    return nil
  end

  return root
end

local function wrapConfig(cfg)
  if type(cfg) ~= "table" then
    return cfg
  end

  local copy = {}

  for key, value in pairs(cfg) do
    copy[key] = value
  end

  local getName = cfg.GetName
  local onEnter = cfg.OnRungEnter

  if type(getName) == "function" then
    copy.GetName = function(tier)
      local name = getName(tier)

      if Numerals.isArabic() then
        return localize(name)
      end

      return name
    end
  end

  if type(onEnter) == "function" then
    copy.OnRungEnter = function(btn, tier)
      onEnter(btn, tier)

      if Numerals.isArabic() and _G.GameTooltip and _G.GameTooltip:IsShown() then
        local line = _G.GameTooltipTextLeft1

        if line and line.GetText then
          local text = line:GetText()
          local converted = localize(text)

          if converted ~= text then
            line:SetText(converted)
            _G.GameTooltip:Show()
          end
        end
      end
    end
  end

  return copy
end

local function hookText(fontString)
  if type(fontString) ~= "table" or hooked[fontString] or type(fontString.SetText) ~= "function" then
    return
  end

  if type(hooksecurefunc) ~= "function" then
    return
  end

  hooked[fontString] = true

  hooksecurefunc(fontString, "SetText", function(self, text)
    if busy or not Numerals.isArabic() or type(text) ~= "string" then
      return
    end

    local converted = localize(text)

    if converted ~= text then
      busy = true
      self:SetText(converted)
      busy = false
    end
  end)
end

local function hookTexts()
  if not installed then
    return
  end

  local status = _G.LFDSearchStatus

  if type(status) == "table" then
    hookText(status.statistic)
  end

  hookText(_G.LFDDungeonReadyDialogRoleLabel)
end

local function renameTiers(arabic)
  local data = PE() and _G.ProjectEbonhold.TormentTierData

  if type(data) ~= "table" then
    return
  end

  for tier = 2, #data do
    local entry = data[tier]

    if type(entry) == "table" then
      if original.names[tier] == nil then
        original.names[tier] = entry.name
      end

      if arabic then
        if type(original.names[tier]) == "string" then
          entry.name = original.names[tier]:gsub("(%s)[IVXLCDM]+$", "%1" .. (tier - 1))
        end
      else
        entry.name = original.names[tier]
      end
    end
  end
end

local function refresh()
  local pe = PE()

  if not pe then
    return
  end

  if pe.HardmodeUI and pe.HardmodeUI.Refresh then
    pe.HardmodeUI.Refresh()
  end

  if pe.DungeonFinder and pe.DungeonFinder.RefreshSelector then
    pe.DungeonFinder.RefreshSelector()
  end
end

local function install()
  if installed then
    return true
  end

  local pe = PE()
  local TS = pe and pe.TierSelector

  if type(TS) ~= "table" or type(TS.ShortName) ~= "function" or type(TS.Create) ~= "function" then
    return false
  end

  installed = true
  original = { names = {} }

  local shortName = TS.ShortName
  local create = TS.Create

  original.ShortName = shortName
  original.Create = create

  mine.ShortName = function(tier)
    if Numerals.isArabic() and type(tier) == "number" and tier > 1 then
      return tostring(tier - 1)
    end

    return shortName(tier)
  end

  mine.Create = function(parent, cfg)
    if Numerals.isArabic() then
      cfg = wrapConfig(cfg)
    end

    return create(parent, cfg)
  end

  TS.ShortName = mine.ShortName
  TS.Create = mine.Create

  local DF = pe.DungeonFinder

  if type(DF) == "table" and type(DF.TierName) == "function" then
    local tierName = DF.TierName

    original.TierName = tierName

    mine.TierName = function(tier)
      local name = tierName(tier)

      if Numerals.isArabic() then
        return localize(name)
      end

      return name
    end

    DF.TierName = mine.TierName
  end

  if type(hooksecurefunc) == "function" and _G.LFDSearchStatus and _G.LFDSearchStatus.HookScript then
    _G.LFDSearchStatus:HookScript("OnShow", hookTexts)
  end

  return true
end

local function uninstall()
  if not installed then
    return
  end

  local pe = PE()
  local TS = pe and pe.TierSelector

  if type(TS) == "table" then
    if TS.ShortName == mine.ShortName then
      TS.ShortName = original.ShortName
    end

    if TS.Create == mine.Create then
      TS.Create = original.Create
    end
  end

  local DF = pe and pe.DungeonFinder

  if type(DF) == "table" and original.TierName and DF.TierName == mine.TierName then
    DF.TierName = original.TierName
  end

  installed = false
end

local function apply()
  if Numerals.isArabic() then
    if install() then
      renameTiers(true)
      hookTexts()
    end
  elseif installed then
    renameTiers(false)
    uninstall()
  end

  refresh()
end

function Numerals.setArabic(value)
  local values = held()

  if not values then
    return false
  end

  values.arabic = value and true or false
  apply()

  return true
end

EbonAPI:On("READY", apply)
