# 🧩 Modules

Ship your addon inside EbonAPI's package as a module: the player turns it on in the EbonAPI window, and EbonAPI loads it on demand. AutoCallboard, EbonBuilds and SkillTreeAutoLoad are built this way.

## What it does

- A module is an ordinary addon folder, loaded on demand, that EbonAPI recognizes from its `.toc`.
- EbonAPI loads the modules that are turned on with `LoadAddOn` at `PLAYER_LOGIN`, before it emits `READY`.
- The **Modules** page of the EbonAPI window lists every module installed, with a box to turn each on or off.
- A change takes effect when the interface reloads.
- There is one state only: the game's own addon list. The **Modules** page, `SetModuleEnabled` and the game's addon list all read and change the same thing, so they always agree. See [One state: the game's addon list](#one-state-the-games-addon-list).
- While a module is off, a notification tells the player that modules come with EbonAPI, until they open the **Modules** page once.

The modules shipped with EbonAPI are documented for players under [Modules for players](../modules/index.md).

## Quick example

```text title="MyModule.toc"
## Interface: 30300
## Title: MyModule
## Version: 1.0.0
## Dependencies: EbonAPI
## LoadOnDemand: 1
## X-EbonAPI-Module: 1

MyModule.lua
```

```lua title="MyModule.lua"
local api = EbonAPI:NewAddon("MyModule", 2, 3)
if not api then
  return
end

local L = api:Locale({
  enUS = { HELLO = "MyModule is running" },
  frFR = { HELLO = "MyModule est lancé" },
})

api:On("READY", function()
  local db = api:DB({ character = { logins = 0 } })
  db.char.logins = db.char.logins + 1
  api:Print(L.HELLO)
end)
```

## How it works

### The `.toc`

| Line | Why |
| --- | --- |
| `## LoadOnDemand: 1` | the game does not load the module by itself; EbonAPI does, when the player turned it on |
| `## X-EbonAPI-Module: 1` | marks the folder as a module of EbonAPI: it appears on the **Modules** page and in `EbonAPI:Modules()` |
| `## Dependencies: EbonAPI` | EbonAPI is loaded first, and the module is never loaded without it |

The folder name is the module's name, the one `IsModuleEnabled` and `SetModuleEnabled` take. The modules shipped with EbonAPI are named `EbonAPI-<Name>`. Give `NewAddon` the same name, or, when the folder name has characters `NewAddon` refuses (a `-`), add `## X-EbonAPI-Name: <Name>` to the `.toc` and give `NewAddon` that name: it is the name of the module's data and of its place in the window, while the folder stays the name the game and `SetModuleEnabled` know.

### Loading at login

At `PLAYER_LOGIN`, EbonAPI goes through the installed modules, sorted by name, and calls `LoadAddOn` on each one that is turned on. Only then does it emit `READY`. A module therefore runs its files after `PLAYER_LOGIN` has already fired: a handler registered for `PLAYER_LOGIN`, `ADDON_LOADED` or `VARIABLES_LOADED` in a module never runs.

Start on `READY` instead. It is sticky: a subscription made while the module loads is called as soon as EbonAPI emits it, and a later one is called at once. Your saved data, the character and the shared language are all known by then. A frame ProjectEbonhold builds when the player enters the world, such as `ProjectEbonholdPerkFrame`, does not exist yet at `READY`: look it up in `EBONHOLD_READY`, sticky too (see [ProjectEbonhold](ebonhold.md#frames-born-late)).

Ask `NewAddon` for the version of EbonAPI whose functions you use: 2.3 for `Ebonhold.Service`, `EffectiveHardmodeTier`, `EBONHOLD_READY` or `State.BuildContent`. With an older EbonAPI, `NewAddon` returns `nil` and the player reads, in the game's error frame, that EbonAPI is too old, instead of getting a Lua error.

### One state: the game's addon list

EbonAPI keeps no choice of its own for modules. A module is on when the game's addon list says it is enabled, and off when it says it is disabled. That is the only state.

- Tick or untick a module in the game's addon list: the **Modules** page and `IsModuleEnabled` show the same answer.
- Tick or untick it on the **Modules** page, or call `SetModuleEnabled`: the game's addon list shows the same answer.
- If an older EbonAPI saved a choice of its own (`account.modules` in `EbonAPIDB`), EbonAPI applies a saved "off" to the game's addon list once at the next login, then forgets it.

### The notification

At `READY`, while at least one installed module is off and the player never opened the **Modules** page, EbonAPI shows a notification: `Modules come with EbonAPI and some are off. Click to choose them.` A click opens the **Modules** page. The notification comes back at each session until that page has been shown once, by the click or from the window: EbonAPI then saves that the page was seen (`account.modulesSeen` in its data) and removes the notification. It never writes in the chat.

### Turning a module on or off

`SetModuleEnabled(name, true)` runs `EnableAddOn` for the module, and `SetModuleEnabled(name, false)` runs `DisableAddOn`. The game reads the list at the next login. EbonAPI does not load or unload an addon in the middle of a session: a module turned on waits for the reload, and a module turned off keeps running until the reload. The **Modules** page shows a message and **Reload the interface** while a change waits.

A module can also stay unloaded for another reason. `reason` in `EbonAPI:Modules()` says why:

| `reason` | Meaning |
| --- | --- |
| `nil` | the module is loaded |
| `"off"` | the module is disabled |
| `"error"` | the module raised a Lua error while loading (see the **Problems** page) |
| `"legacy"` | an older standalone addon with the same name is still installed and enabled: neither loads until you remove or disable it |
| `"not_loaded"` | the module is on but was not loaded in this session (for example, you just turned it on) |
| any other text | the code `LoadAddOn` returned, such as `MISSING` or `DEP_DISABLED` |

Two problems can appear on the Problems page: `MODULE.LOAD_FAILED` (a module did not load) and `MODULE.LEGACY_ADDON` (the older addon above).

### Reading and changing the choice from code

```lua
for _, module in ipairs(EbonAPI:Modules()) do
  api:Debug(module.name, module.enabled, module.loaded, module.reason)
end

if not EbonAPI:IsModuleEnabled("EbonBuilds") then
  EbonAPI:SetModuleEnabled("EbonBuilds", true)   -- true: the choice changed, effective after a reload
end
```

`EbonAPI:Modules()` returns the installed modules sorted by name. Each entry is a table:

| Field | Value |
| --- | --- |
| `name` | the folder name |
| `title` | the `## Title` of the `.toc` |
| `version` | EbonAPI's version: a module has no version of its own |
| `enabled` | `true` when the game's addon list has the module enabled (it applies at the next login); `false` when it is disabled |
| `loaded` | `true` when the module is loaded in this session |
| `reason` | why the module is not loaded, or `nil` |

## API

| Function | Arguments | Returns | Raises when |
| --- | --- | --- | --- |
| `EbonAPI:Modules()` | | the list of installed modules, sorted by name | never |
| `EbonAPI:IsModuleEnabled(name)` | module name (folder name) | `true` when the game's addon list has it enabled, `false` otherwise (also for a name that is not a module) | never |
| `EbonAPI:SetModuleEnabled(name, enabled)` | module name (folder name), any value (truthy turns it on) | `true` when the state changed, `false` when it was already that; `false, "unknown_module"` for a name that is not a module. It runs `EnableAddOn` or `DisableAddOn` | never |

## Events

Modules emit no event of their own. A module starts on `READY`; see [Events and tickers](events.md). `WINDOW_PAGE("EbonAPI", "modules")` fires when the **Modules** page is shown.

## Limits

| | Value |
| --- | --- |
| State of a module | the game's addon list, nothing else |
| Modules notification | at each session while a module is off, until the **Modules** page was opened once |
| When a change takes effect | at the next reload of the interface |

!!! tip "🎮 Try it"
    Open the EbonAPI window on **Modules**, tick a module, then press **Reload the interface**. After the reload, the module's line says it is loaded, and its own tab appears under **Addons** when it registered options.

## See also

- [Options window](../reference/options-window.md#modules) for the **Modules** page.
- [Getting started](../getting-started.md) for `NewAddon`.
- [Events and tickers](events.md) for `READY`.
- [Modules for players](../modules/index.md) for AutoCallboard, EbonBuilds and SkillTreeAutoLoad.
