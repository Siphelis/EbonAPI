# 🌍 Localization

One language for every addon. Register your translations, read them from one table, and let your texts follow the language of the game client.

## What it does

- Registers your strings per language code: `enUS`, `frFR`, `deDE`, `esES`, and any other WoW code.
- Gives you one live table `L`: English underneath, the active language on top.
- Uses the language of the player's game client, when EbonAPI has texts for it.
- Fills the widgets you bound with `api:Localized`.

## Quick example

```lua title="MyAddon.lua"
local api = EbonAPI:NewAddon("MyAddon", 1, 0)

local L = api:Locale({
  enUS = {
    LOCALE_NAME = "English",
    GREETING = "Welcome, %s!",
    BUTTON_SAVE = "Save",
  },
  frFR = {
    LOCALE_NAME = "Français",
    GREETING = "Bienvenue, %s !",
    BUTTON_SAVE = "Enregistrer",
  },
})

api:On("READY", function()
  api:Print(string.format(L.GREETING, UnitName("player")))
end)
```

## How it works

**Registering.** `api:Locale(translations)` takes a table keyed by language code. Call it as often as you like: each call merges into what is already registered, so one file per language works too. It returns your `L` table; `api:L()` returns the same table, or `nil` if you never called `api:Locale`. A call adds keys and overwrites existing ones, it never removes any. An entry whose value is not a table is ignored. `api:Locale` raises `EbonAPI: MyAddon: api:Locale expects a table of translations, got <type>` when its argument is not a table, for example `EbonAPI: MyAddon: api:Locale expects a table of translations, got string`.

```lua title="Locales/deDE.lua"
local api = EbonAPI:NewAddon("MyAddon", 1, 0)

api:Locale({
  deDE = {
    LOCALE_NAME = "Deutsch",
    GREETING = "Willkommen, %s!",
    BUTTON_SAVE = "Speichern",
  },
})
```

**Fallback.** `L` always holds your English keys, and the keys of the active language cover them. A key missing in `frFR` shows its English text. The other addons are not affected.

**The active language.** The language is chosen once, when EbonAPI loads. EbonAPI uses the client's language when EbonAPI itself has texts for it (`enUS`, `frFR`, `deDE` or `esES`; `esMX` counts as `esES`), and English otherwise. Your addon loads after that: its `L` then shows the texts you registered for that language, with English underneath. It does not change while the game runs. Register your translations in the files that load with your addon, so they exist when you read `L`.

**The table.** Read `L.KEY` at the moment you need the text:

```lua
local title = L.TITLE

local function titleNow()
  return L.TITLE
end
```

## Binding a widget

`api:Localized(widget, key)` sets the widget text to `L[key]` once, right away, and returns the widget. If the key has no text in any language, the widget shows the key itself.

```lua
local title = api:Localized(frame:CreateFontString(nil, "OVERLAY", "GameFontNormal"), "BUTTON_SAVE")
```

It raises an error in two cases:

- The key is not a string: `EbonAPI: MyAddon: api:Localized expects a translation key, got nil`.
- The widget is not a table with `SetText`: `EbonAPI: MyAddon: api:Localized expects a widget with SetText for the key 'BUTTON_SAVE', got nil`. The text after `got` is the type you passed.

## Reading the active language

`api:GetLanguage()` and `EbonAPI:GetLanguage()` return the active code, such as `"frFR"`.

```lua
api:Print("Language: " .. api:GetLanguage())
```

## API

| Method | Arguments | Returns | Raises when |
| --- | --- | --- | --- |
| `api:Locale(translations)` | `{ enUS = {...}, frFR = {...} }` | the `L` table | `translations` is not a table |
| `api:L()` | | the `L` table, or `nil` before `api:Locale` | |
| `api:Localized(widget, key)` | widget with `SetText`, key | the widget | `key` is not a string, the widget is missing or has no `SetText` |
| `api:GetLanguage()` | | active code | |
| `EbonAPI:GetLanguage()` | | active code | |

## Limits

- A key missing in every language is `nil` in `L`. Only widgets bound with `api:Localized` show the key itself.
- `esMX` is treated as `esES`. Register `esES` for Spanish players.
- English is the fallback language for every addon.
- The language is fixed at load. There is no call to change it, and no event when it changes.

## See also

- [Cookbook: localized window](../cookbook/localized-window.md) for a frame whose labels follow the language.
- [Logging](logging.md) for printing translated messages.
