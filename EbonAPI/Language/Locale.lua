EbonAPI = EbonAPI or {}
EbonAPI.Locale = {}

local Locale = EbonAPI.Locale
local Handle = EbonAPI.Handle

local type, pairs, error = type, pairs, error

local BASE_LANGUAGE = "enUS"

local ALIASES = {
  esMX = "esES",
}

Locale.BASE_LANGUAGE = BASE_LANGUAGE

local tables = {}
local untranslated = {}
local activeLanguage = BASE_LANGUAGE

local function mergeActive(owner, entries)
  local L, missing = tables[owner], untranslated[owner]

  for key, value in pairs(entries) do
    L[key] = value
    missing[key] = nil
  end
end

local function mergeBase(owner, entries)
  local L, missing = tables[owner], untranslated[owner]

  for key, value in pairs(entries) do
    if L[key] == nil or missing[key] then
      L[key] = value
      missing[key] = true
    end
  end
end

function Locale.register(owner, translations)
  if type(owner) ~= "string" then
    error("EbonAPI: Locale.register expects an addon name, got " .. type(owner), 2)
  end

  if type(translations) ~= "table" then
    error("EbonAPI: " .. owner .. ": api:Locale expects a table of translations, got "
      .. type(translations), 2)
  end

  if not tables[owner] then
    tables[owner] = {}
    untranslated[owner] = {}
  end

  local translated, base = translations[activeLanguage], translations[BASE_LANGUAGE]

  if type(translated) == "table" then mergeActive(owner, translated) end

  if activeLanguage ~= BASE_LANGUAGE and type(base) == "table" then mergeBase(owner, base) end

  return tables[owner]
end

function Locale.get(owner)
  return tables[owner]
end

function Locale.current()
  return activeLanguage
end

function EbonAPI:GetLanguage()
  return activeLanguage
end

function Locale.bind(owner, widget, key)
  if type(key) ~= "string" then
    error("EbonAPI: " .. owner .. ": api:Localized expects a translation key, got " .. type(key), 2)
  end

  if type(widget) ~= "table" or type(widget.SetText) ~= "function" then
    error("EbonAPI: " .. owner .. ": api:Localized expects a widget with SetText for the key '" .. key
      .. "', got " .. type(widget), 2)
  end

  local L = tables[owner]
  widget:SetText((L and L[key]) or key)

  return widget
end

local shipped = EbonAPILocales or {}
local clientLanguage = GetLocale and GetLocale() or BASE_LANGUAGE

if shipped[clientLanguage] == nil then clientLanguage = ALIASES[clientLanguage] or clientLanguage end

if shipped[clientLanguage] then activeLanguage = clientLanguage end

EbonAPI.L = Locale.register("EbonAPI", shipped)
EbonAPILocales = nil

function Handle:Locale(translations)
  return Locale.register(self.addonName, translations)
end

function Handle:L()
  return Locale.get(self.addonName)
end

function Handle:Localized(widget, key)
  return Locale.bind(self.addonName, widget, key)
end

function Handle:GetLanguage()
  return activeLanguage
end
