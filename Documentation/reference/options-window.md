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

## The window

The addons are the tabs at the bottom, and the tools are the medals at the side:

| Place | What it opens |
| --- | --- |
| Tab **Addons** | one card per connected addon and per module; see [The Addons page](#the-addons-page) |
| Tab **EbonAPI** | EbonAPI's own settings, see below |
| One tab per connected addon that registered options | the settings of that addon |
| Medals **Performance**, **Send queue** and **Problems** | the tools; see [Diagnostics](#diagnostics) |

The settings of a page are in boxes. The four icons at the top right change how the page shows them:

| Icon | What it shows |
| --- | --- |
| **List** | every box, one under the other. This is how a page starts |
| **Mosaic** | the boxes side by side, as cards, with all their settings |
| **Deck** | one large card, with the card before and the card after at its sides. Turn the mouse wheel or click a side to change card |
| **Flip cards** | small cards with a picture. Click one to turn it over and see its settings; the cross turns it back |

Each page keeps its own choice, for the account. A page with a single box has no icons.

The search box finds a setting by its name or by its tooltip, in every tab.

The tab **EbonAPI** has these boxes:

| Box | Settings |
| --- | --- |
| **Minimap button** | **Always show the EbonAPI button**, **Lock its position**, **Reset its position** |
| **Project Ebonhold journal** | **Hide the Prestige bubble**, **Torment difficulty slider**, **Arabic numerals for Torment** (30 instead of XXX) |
| **AutoCallboard window** | **Show running speed**, **Show frames per second** |
| **Skin** | **Active skin**, the list of skins. **Skin animations**: **Disabled**, **Low**, **Normal** or **High**, for every animation of the skin at once. **Reload the interface** appears while a chosen skin waits for a reload |
| **Colors** | **Background**, **Accent** |
| **Windows** | **Interface scale**, **Background opacity**, **Shadow under windows**, **Corners** |
| **Layout** | **Tabs**: the side of the medals, right or left. **Lock positions**, **Reset layout**, **Defaults** |

**Defaults** gives every appearance setting its default value back. Addons then apply their own values again. A skin chosen under **Skin** applies when the interface reloads.

A skin can lay the window out another way, with the pages in a column at the side. The pages are then **General**, **Appearance**, **Addons** and the tools, and the settings of each addon have their own tab under **Addons**. The four icons are not there. See [Skins](../guides/skins.md) and [`nav.place`](skin-parameters.md#column).

## The Addons page

Each card shows the icon of the addon, its version, its notes and its author, and a newer version when one was seen. It holds the box of its minimap button, **Settings** (only for an addon that has options) and **Project page** (only when the addon has a link). See [Your card](../guides/connection.md#your-card).

### Modules

The modules ship inside EbonAPI's package, each in its own addon folder. A module is any addon whose `.toc` declares `## X-EbonAPI-Module: 1`. They are loaded on demand: EbonAPI loads the ones that are turned on at `PLAYER_LOGIN`, before `READY`. A module is on when the game's addon list says it is enabled, and off when it says it is disabled: the page and the game's list always agree (see [One state: the game's addon list](../guides/modules.md#one-state-the-games-addon-list)). While a module is off and the page has never been opened, a notification invites the player to this page at each session.

The card of a module, on or off, also has:

| Control | Effect |
| --- | --- |
| **Enabled** | turns the module on or off in the game's addon list. It takes effect when the interface reloads |
| **Reload the interface** | appears at the top of the page, with a note, while a choice waits for a reload |

The last line of the card says whether the module is loaded, or why it is not: **Not loaded: disabled**, **Not loaded: error while loading**, **Not loaded: an older addon with the same name is still installed**, or the game's own reason. Code reads the same list with `EbonAPI:Modules()`; see [Modules](../guides/modules.md).

## Diagnostics

The **Problems** page lists the problems EbonAPI and its addons recorded. The **Performance** page shows the CPU time and memory used by the interface and its addons. **Send queue** shows the messages waiting to be sent, live. With the Azeroth skin, the window takes the height of the page you open.

The golden icons do the actions of a page. Hover one to read what it does.

| Control | Effect |
| --- | --- |
| **Problems → Filters** (**Addon**, **Kind**, **Version**) | narrows the list; **Everything** and **Current versions** or **All versions** keep every entry |
| **Problems →** a row | opens its card above the list; click the row again to close it |
| **Problems → Copy all** (two sheets) | copies the list |
| **Problems → Clear** (broom) | empties the problem log after a confirmation; this cannot be undone |
| **Performance → Dashboard**, **Proportional map**, **Freezes** | the three views of the page |
| **Performance →** an addon row | click: its parts, on the right; double-click: its history, and **Back** returns to the dashboard |
| **Performance → Measure for…** (triangle) | measures for the number of minutes you choose; **Also analyze functions** adds a heavier analysis at the end. The game profiler is needed: the page offers to turn it on. While a measure runs, the icon is a square that stops it |
| **Performance → Turn the profiler off** | in the same menu, while the profiler is on |
| **Performance → Reset counters** (round arrow) | a new baseline for memory and CPU |
| **Performance → Free memory** (broom) | a full collection, memory before and after |
| **Send queue → Freeze** (pause) | stops the display so you can read it; the messages still leave. **Resume** starts it again |
| **Send queue → Copy all** (two sheets) | copies the whole page |
| **Send queue → Reset counters** (round arrow) | starts the counters of the page again |
| **Problems → Show errors** | when off, no error of EbonAPI or its addons is shown on screen, not even a serious one; they are only listed on this page. On by default |
| **Problems → Show network errors** | also shows on screen the network alerts (queue full, send failed, shared value late); they are always recorded. Off by default |
| **Problems → Debug mode** | adds the test messages written by addons to the traces; reset at every login |

See [Performance](../guides/performance.md).
