# Options window

EbonAPI has no slash command. Everything a player or a developer needs is in its window.

## Opening it

| From | How |
| --- | --- |
| The game menu | **Esc → EbonAPI**, the button just above **Log Out** |
| The interface options | **Interface → AddOns → EbonAPI → Open the EbonAPI window** |
| The minimap | EbonAPI's own button: a right-click, or a click when no addon is grouped in it; see [Minimap button](../guides/minimap.md) |
| Code | `EbonAPI:OpenOptions()`, or `api:OpenOptions()` for your own tab; see [Interface](../guides/interface.md) |

**Esc** closes it. The window keeps its position between sessions. **Lock positions** keeps the windows and the minimap buttons from moving.

## EbonAPI's pages

| Page | Contents |
| --- | --- |
| General | **Minimap button**: **Always show the EbonAPI button**, **Lock its position**, **Reset its position**. **Project Ebonhold journal**: **Hide the Prestige bubble**, **Torment difficulty slider**, **Arabic numerals for Torment** (30 instead of XXX). **AutoCallboard window**: **Show running speed**, **Show frames per second** |
| Appearance | **Skin** (**Active skin**, the list of skins; **Skin animations**: **Disabled**, **Low**, **Normal** or **High**, for every animation of the skin at once; **Reload the interface** appears while a chosen skin waits for a reload), **Colors** (**Background**, **Accent**), **Windows** (**Interface scale**, **Background opacity**, **Shadow under windows**, **Corners**), **Layout** (**Tabs** on the left or on the right, **Lock positions**), **Reset layout**, **Defaults** |
| Connected addons | one card per addon: icon, version, notes and author, a newer version when one was seen, **Settings** (only for an addon that has options), **Project page** (only when the addon has a link) and its minimap button; see [Your card](../guides/connection.md#your-card). A skin may show a plain list instead |
| Modules | one card per module installed with EbonAPI (any addon whose `.toc` declares `## X-EbonAPI-Module: 1`): its name, notes, an **Enabled** box and whether it is loaded this session; see [Modules](#modules) |
| Performance | the CPU time and memory used by the interface and its addons; see [Diagnostics](#diagnostics) |
| Send queue | a button that opens the send queue window |
| Problems | the problems EbonAPI and its addons recorded, with **Show errors**, **Show network errors** and **Debug mode**; see [Diagnostics](#diagnostics) |

Each connected addon that registered options has its own tab in the column, under **Addons**; its groups are tabs under it. The search box at the top finds an option by name in every tab.

**Defaults** gives every appearance setting its default value back. Addons then apply their own values again. A skin chosen under **Skin** applies when the interface reloads.

The skin decides how the window is laid out: some skins open each page in a window of its own, others add an icon bar, editor tabs or a status bar. See [Skins](../guides/skins.md).

## Modules

The modules ship inside EbonAPI's package, each in its own addon folder. They are loaded on demand: EbonAPI loads the ones that are turned on at `PLAYER_LOGIN`, before `READY`. A module is on when the game's addon list says it is enabled, and off when it says it is disabled: the page and the game's list always agree (see [One state: the game's addon list](../guides/modules.md#one-state-the-games-addon-list)). While a module is off and the page has never been opened, a notification invites the player to this page at each session.

| Control | Effect |
| --- | --- |
| **Enabled** box of a module | turns the module on or off in the game's addon list. It takes effect when the interface reloads |
| **Reload the interface** | appears, with a note, while a choice waits for a reload |

Under the box, the card says why a module is not loaded: **Not loaded: disabled**, **Not loaded: error while loading**, **Not loaded: an older addon with the same name is still installed**, or the game's own reason. Code reads the same list with `EbonAPI:Modules()`; see [Modules](../guides/modules.md).

## Diagnostics

The **Problems** page lists the problems EbonAPI and its addons recorded. The **Performance** page shows the CPU time and memory used by the interface and its addons.

| Control | Effect |
| --- | --- |
| **Problems → Filters** (**Addon**, **Kind**, **Version**) | narrows the list; **Everything** and **Current versions** or **All versions** keep every entry |
| **Problems → Copy all** | copies the list |
| **Problems → Clear** | empties the problem log after a confirmation; this cannot be undone |
| **Performance → Dashboard**, **Proportional map**, **Freezes** | the three views of the page |
| **Performance → an addon row** | opens its history; **Back** returns to the dashboard |
| **Performance → Measure for…** | measures for the number of minutes you choose; **Also analyze functions** adds a heavier analysis at the end |
| **Performance → Turn the profiler on…** | the game profiler is needed to measure CPU time |
| **Performance → Reset counters** | a new baseline for memory and CPU |
| **Performance → Free memory** | a full collection, memory before and after |
| **Problems → Show errors** | when off, no error of EbonAPI or its addons is shown on screen, not even a serious one; they are only listed on this page. On by default |
| **Problems → Show network errors** | also shows on screen the network alerts (queue full, send failed, shared value late); they are always recorded. Off by default |
| **Problems → Debug mode** | adds the test messages written by addons to the traces; reset at every login |

See [Performance](../guides/performance.md).
