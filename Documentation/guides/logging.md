# 📝 Logging

Record what your addon does, report a refusal in the game's error frame, keep debug output in the trace, and add your own trace lines. Nothing is ever written in the chat.

## What it does

- Five levels: print, success, warning, error, debug.
- `api:Warn` and `api:Error` show a red line in the game's error frame and are listed in the **Problems** page of the EbonAPI window.
- A debug switch per addon, from code. The **Debug mode** switch of the EbonAPI window turns it on for all addons.
- A trace: the last 128 things that happened inside EbonAPI, your messages included.
- `api:Trace(kind, a, b)`: your own trace lines, shown in the details of a problem of your addon.

## Quick example

```lua
local api = EbonAPI:NewAddon("MyAddon", 1, 0)

local L = api:Locale({
  enUS = {
    SAVED = "Route saved:",
    IMPORTED = "Import complete",
    NOTHING = "Nothing to export",
  },
  frFR = {
    SAVED = "Trajet enregistré :",
    IMPORTED = "Import terminé",
    NOTHING = "Rien à exporter",
  },
})

api:Print(L.SAVED, "Frostfire")          -- trace: Route saved: Frostfire
api:Success(L.IMPORTED)
api:Warn(L.NOTHING)                      -- red line in the error frame
api:Debug("payload", 1024, "bytes")      -- trace only, while debug is on for MyAddon
```

## How it works

Every method takes any number of values. They are converted to text and joined with single spaces. Every level leaves an entry in the trace under your addon's name.

### Levels

| Method | Goes to | Use it for |
| --- | --- | --- |
| `api:Print(...)` | the trace | ordinary messages |
| `api:Success(...)` | the trace | a completed action |
| `api:Warn(...)` | the trace, a red line in the error frame (`UIErrorsFrame`), and the **Problems** page | something the player should know |
| `api:Error(...)` | the trace, a red line in the error frame (`UIErrorsFrame`), and the **Problems** page | a refusal: the player asked for something that cannot be done |
| `api:Debug(...)` | the trace only, when debug is on | what you need while developing |

`api:Print` and `api:Success` show nothing on screen. To show a message on screen, use `api:Notify`; see [Kit](kit.md).

!!! note
    No level writes in the chat, and neither does EbonAPI itself. `api:Warn` and `api:Error` show your text as it is in red at the top of the screen, where the game says "Not enough rage". They are shown as a refusal of your addon in the **Problems** page, where the player can copy them. The line does not appear when the player has turned **Show errors** off in the **Problems** page, when the game's error frame is switched off (`UI_ERROR_MESSAGE` not registered), or when the player has turned the red line off for your addon in the EbonAPI window. The entry is still listed in the **Problems** page.

### What the player sees

An internal error that EbonAPI recovered (class `bug`) is only recorded: it opens no alert, writes no line and is not passed to the game's error handler. It stays in the **Problems** page and in the number on the minimap button. A real failure (`echec`, `partiel`, `panne`), or a function run by `api:Guard` that fails, still opens an alert.

**Show errors**, at the bottom of the **Problems** page, is the player's choice for all of them. When it is off, no error is shown at all, not even a serious one: no alert, no red line, no notification given with `error = true`, no number on the buttons, and the Lua errors of EbonAPI and its addons are no longer passed to the game's error window. They are still recorded in the **Problems** page. The errors of other addons keep following the game's own option.

### Debug output

`api:Debug` never shows on screen. While debug is on for your addon, each call adds a `debug` entry to the trace; otherwise it does nothing. Turn it on from code, or for all addons with the **Debug mode** switch at the bottom of the **Problems** page of the EbonAPI window:

```lua
api:SetDebug(true)      -- true: debug is now on for this addon
api:IsDebug()           -- true
```

`api:SetDebug(enabled)` switches debug for your addon: any true value turns it on, `false` or `nil` turns it off. It returns what `api:IsDebug()` returns right after the change, so `true` when debug is on for your addon or for all addons. `api:IsDebug()` returns `true` when debug is on for your addon or for all addons.

The **Debug mode** switch is not saved: every reload turns debug off again.

### The trace

EbonAPI keeps the last 128 things that happened, the oldest being dropped first. Every message of your addon lands there too, under your addon name: `api:Print`, `api:Success`, `api:Warn`, `api:Error`, and `api:Debug` while debug is on. So does an error raised inside one of your callbacks, such as an event handler or a ticker function.

Each entry has a kind. The kinds are:

| Kind | What it records |
| --- | --- |
| `boot` | EbonAPI starting up |
| `recv`, `send`, `fail` | server messages received, sent, and sends that failed |
| `chan` | the shared channel |
| `wisp` | whisper streams |
| `offline` | players found offline |
| `share` | datasets shared |
| `cut` | a transfer cut |
| `module` | a module turned on or off, or loaded |
| `migration` | a module taking over from an older addon |
| `callboard` | a Hero's Call Board or an answer to an accept or a claim that EbonAPI did not recognize, and fields a later server added that it leaves out |
| `skin` | a skin that could not be applied |
| `problem` | a problem recorded in the **Problems** page |
| `print`, `success`, `warn`, `error`, `debug` | the logging levels of each addon; `error` also holds errors raised inside your callbacks |

### Your own trace lines

`api:Trace(kind, a, b)` adds a line to a short trace kept for your addon only: the last 32 lines. `kind` is a non-empty string you choose, such as `"sync_done"`. `a` and `b` are optional; a string, number or boolean is kept as it is, any other value is kept as its type name (`"table"`). When a problem of your addon is shown in the **Problems** page, its technical details list your last 10 lines under `Trace:`.

```lua
api:Trace("sessions_dropped", dropped, 20)   -- kind, then two optional values
```

`api:Trace` raises `api:Trace: kind must be a non-empty string` when `kind` is not a string or is empty.

### Messages in the player's language

The strings you show to the player belong in your translations, so they follow the shared language:

```lua
local L = api:Locale({
  enUS = { ROUTE_SAVED = "Route saved: %s" },
  frFR = { ROUTE_SAVED = "Trajet enregistré : %s" },
})

local name = "Frostfire"

api:Print(string.format(L.ROUTE_SAVED, name))
```

See [Localization](localization.md).

## API

| Method | Arguments | Returns | Raises when |
| --- | --- | --- | --- |
| `api:Print(...)` | any values | | |
| `api:Success(...)` | any values | | |
| `api:Warn(...)` | any values | | |
| `api:Error(...)` | any values | | |
| `api:Debug(...)` | any values | | |
| `api:Trace(kind, a, b)` | `kind` non-empty string; `a`, `b` optional | | `kind` is not a non-empty string |
| `api:SetDebug(enabled)` | any value | `true` when debug is on for this addon or for all addons, as `api:IsDebug()` | |
| `api:IsDebug()` | | `true` when debug is on for this addon, or for all addons | |

To color part of your own text, take the color from the palette: `EbonAPI.Palette.code(name)` returns the WoW color code of a palette color, such as `"heading"` or `"muted"`. The palette follows the player's skin and appearance settings: read the code when you show a message, not once at load. `EbonAPI.Log.COLOR` holds only `RESET` (`"|r"`); the color names are gone.

```lua
local Palette = EbonAPI.Palette

api:Print(Palette.code("heading") .. "Frostfire|r saved")
```

## Events

Logging emits no event.

## Limits

| | Value |
| --- | --- |
| Entries kept in the trace | 128 |
| Entries of your own trace (`api:Trace`) | 32 |

!!! tip "🎮 Try it"
    Call `api:Warn("test")` from a slash command of your addon. A red `test` line appears at the top of the screen, and a **Refusal** entry for your addon appears in the **Problems** page of the EbonAPI window.

## See also

- [Options window](../reference/options-window.md) for the pages of the EbonAPI window.
- [Concepts: errors and messages](../concepts.md#errors-and-messages) for which message goes where.
- [Performance](performance.md) for the Performance page.
