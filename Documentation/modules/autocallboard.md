# 📋 AutoCallboard

**Module of EbonAPI** (it has EbonAPI's version) · made for ProjectEbonhold 37

AutoCallboard works next to the **Hero's Call Board** of ProjectEbonhold. You tick the contracts you want; while the board is open, AutoCallboard takes them for you, one at a time, and can claim the finished ones. It also remembers every contract the board posts, records and replays routes, takes you to your contract, and switches your echo builds.

ProjectEbonhold's own board window stays in charge: AutoCallboard adds its parts to that window (a tick box on each contract, the contracts the board does not post today, its status line and **Start**, and a tab **Collections**) and does the clicking. The old way of the live realm, rerolling the Objectives Board until the right objective came up, is gone with that board.

AutoCallboard reads the board through EbonAPI, which reads the form of the current server (since 2026-10-08, with each contract's quest text and level range). When the server sends a board EbonAPI does not recognize, AutoCallboard takes nothing until the next board EbonAPI recognizes, and its status line says so: an update of EbonAPI is needed.

## Getting started

1. Turn AutoCallboard on in the EbonAPI window, page **Modules**, then reload the interface.
2. Open the Hero's Call Board: talk to a board, use the **Callboard** button or `/callboard`, or use the Toolbelt's Call Board. The **Callboard** button opens the same window from anywhere, to look at it.
3. Tick the box on the right of each contract you want taken, or the box of a group header for a whole zone or group.
4. Click **Start**, in the bottom bar of the board's window or on AutoCallboard's bar.
5. While the board is open, AutoCallboard takes your contracts one at a time. **Stop** stops it.

**Start** is not kept through a reload or a new login: click it again each session.

## The window

AutoCallboard's window has two layouts, chosen on the page **Main bar** of its settings or in Edit Mode. Each one keeps its own buttons and their order.

- **Full**: the window with the contracts to take, the status, the destination and the travel button.
- **Compact**: only buttons, in the look and size of the game's action bars, without a background. The bar fits the buttons you keep, down to a single one. Everything else is in the tooltips.

In the compact layout, a right-click on any button opens **Contracts to take**. The portals button makes the arrow and travel follow the contracts or the Demonic Portals, with the number of open portals on it; the hearthstone teleports you, to the portal when the arrow follows the portals. The running speed and the frames per second only show in the full layout.

**Moving it.** Hold Shift and drag any button, or drag the window in ProjectEbonhold's Edit Mode. Click it there to set the layout, and in compact its **Size**, **Spacing** and **Columns**. The place is shared by your characters.

**Tucking it away.** A click on AutoCallboard's minimap button hides the window, another one brings it back; contracts are still taken in the meantime. A tucked window always keeps its minimap button: hiding the button brings the window back.

## At the board

### When AutoCallboard acts

AutoCallboard only acts during a **session at the board**, which opens in two cases:

- the dialogue of a board is open (the board object, named Hero's Call Board, or Objectives Board on older clients);
- your Toolbelt has the Call Board: no window is needed, AutoCallboard asks for the board itself and takes and claims contracts away from it.

ProjectEbonhold keeps its window open when the dialogue ends (a claim or a quest window ends it): the session the dialogue opened goes on as long as that window stays open. If you walked away from the board in the meantime, the board refuses with "too far" and the session stops. Talking to the board again, its window still open, starts a new session, from a fresh board.

The board window opened another way, without the Toolbelt's Call Board, only shows the board: AutoCallboard takes nothing, and its status line says so. Without the Toolbelt's Call Board, nothing is taken without a board open.

Through the Toolbelt, the server may still refuse from a distance. Each refusal of a take or a claim in that mode is reported as an AutoCallboard problem, once per reason and visit, with the operation, the server's reason and the contract number; for "far" the text says that the server requires you to be near the board even with the Toolbelt. The status lines keep their meaning.

When a session opens, AutoCallboard first waits for a fresh board from the server, 3 seconds at most, so it never works from an old one.

The server sends a board only when it is asked for one, and the contracts of a board depend on your level. AutoCallboard therefore asks for a new board by itself, with no window open:

- when you click **Start**; the status line says that the board is being read;
- when you are back to life after a death, and when your level drops (an accepted death puts you back to level 1, in your starting zone). The session at the board starts over too. After a death, **Start** stays off until you click it.
- when you gain a level: the contracts that open at your new level are taken at once, inside a dungeon too. The server does not send them by itself.

Until the new board arrives, nothing is taken from the old one. Without an answer, AutoCallboard asks again every 3 seconds, 5 times in all.

### Taking contracts

After **Start**, AutoCallboard takes the wanted contracts that the board offers and that are not in your quest log yet:

1. the contract of the instance you stand in, or of the instance you asked for, when **Auto Current Instance** is on;
2. then the contracts you ticked, in the order of the board's tabs: Open World, Dungeons, Raids, Profession, Other, Torment. The order is ProjectEbonhold's own, read through EbonAPI: it follows the board when its tabs change;
3. then, when **Auto Current Zone** is on and no collection is loaded, the Open World contracts of the zone you stand in, as they come up. The zone is recognised by its map number (`poiArea` of the contract + 1 = `GetCurrentMapAreaID()`), never by its name. Contracts that cost gold are left out. The status line names the zone.

When only one contract is wanted, it is taken at once. When several are wanted, a contract that is done waits until the others are done too; the status line says so. The contracts of the current zone count as wanted for this rule.

### Leaving the zone

With **Auto Current Zone** on, the zone followed is the one where you clicked **Start**, or the first zone with Open World contracts on the board that you enter after it. Entering another zone that has Open World contracts on the board opens a **Zone left** dialog. **No** keeps your contracts and continues in the new zone. Without contracts in progress in the zone you left, **Yes** stops AutoCallboard. Until you answer, no contracts are taken from the new zone; coming back to the followed zone closes the dialog.

The dialog shows a box to abandon the contracts in progress in the zone you left, with their count; their names are in the box's tooltip. The box keeps your last choice. With the box ticked, **Yes** abandons those contracts through EbonAPI without a second confirmation; AutoCallboard stays started and takes the contracts of the zone you are in as soon as the last one is abandoned. With the box unticked, **Yes** stops AutoCallboard and keeps them. A contract whose objectives are complete is never abandoned.

Places without Open World contracts on the board (a city, a dungeon, a raid) do not count as leaving: nothing is taken there, and you are not asked. During a flight the zone is not read; it is read again when you land. Pressing Escape or replacing the dialog with another window follows the **No** path. Loading a collection, dying, stopping AutoCallboard, or turning the option off closes the dialog without abandoning anything; only choosing **Yes** can abandon the checked contracts.

It sends one request at a time, waits for the server's answer, then for the new board, before the next one. Every request goes through the board service of ProjectEbonhold, as its own window sends them.

A contract above your level range still pays `payPct` % (x0.8 per level past the top of its range), and it is taken like any other while that is more than 0 %; its tooltip says how much it pays. Only a contract that pays 0 % is never taken: the status line says so when nothing else was taken, and so does the contract's tooltip. Once finished, it is claimed like the others.

### When the board refuses

| The board says | What AutoCallboard does |
| --- | --- |
| you are too far, you are dead, your quest log is full, you cannot take a contract now | stops the session; the status line gives the reason |
| the contract is exhausted, already in your log, not offered, or unknown | leaves that contract out until the next reset, and goes on with the others; if nothing is taken after it, the status line names it |

A contract you abandon, from the quest log or with the board's own button, is not taken again before the next reset either, even when another contract has the same title. Ticking it again lifts that.

### Claiming

The option **Claim finished contracts automatically** (tab **General** of AutoCallboard's settings) is **off by default**. Turned on, it claims every finished contract at once as soon as the board opens, whether **Start** is on or not (with the Toolbelt's Call Board, with no window open), and claims again each time another contract gets finished while the board stays open, a repeatable one claimed earlier in the visit included. A claim the board refused is not sent again for the same contracts during the visit; it goes out again when another one is finished, or at the next visit. Turned off, use the board's own claim button. The rewards are paid at the board, and ProjectEbonhold lists them itself. When some of the claimed contracts were turned in above their level range, the status line says how many.

### Abandoning quests

EbonAPI does all the quest abandoning. AutoCallboard keeps no abandon queue and no detection of its own.

- The board's **Abandon (n)** button abandons several contracts at once through `AbandonQuests(ids)` of EbonAPI. EbonAPI asks you to confirm.
- AutoCallboard listens to the `QUEST_ABANDONED(questId, title)` event. A contract you abandon is not taken again before the next reset. Any other quest is ignored.
- Leaving the zone with the box ticked abandons the contracts in progress of that zone through `AbandonQuests(ids, true)`: the window of AutoCallboard was the confirmation.
- When you die, AutoCallboard calls `CancelAbandon()`: an abandon batch in progress stops.
- Problems it can report:
  - `ABANDON.API_MISSING`: this EbonAPI has no `AbandonQuests`; update EbonAPI.
  - `ABANDON.NO_SELECTION`: you clicked **Abandon** with no contract selected.
  - `ABANDON.GRAFT_LOST`: the board window changed after an update, so the button could not act.
  - `ABANDON.CANCEL_MISSING`: this EbonAPI has no `CancelAbandon`; update EbonAPI.

Not checked in the game: if EbonAPI refuses a batch (`busy` or `empty`), AutoCallboard may show nothing.

### The reset

Daily and weekly contracts come back at the reset. AutoCallboard asks for the new board when the reset is due, forgets the contracts it had left out, and takes them again at your next visit.

### The status line

In the bottom bar of the board's window, refreshed every second: what AutoCallboard does and why, then the contracts wanted, in progress and ready to claim, the time to the next reset and the Torment tier (in an instance, the instance's). When it does not fit, it is cut with `...`; its tooltip gives the whole text. The bar is as wide as its buttons, down to the room its title needs, even with a single button: that line is cut with `...` when it does not fit, its tooltip giving the whole text, and **Show running speed** puts the speed under it when both do not fit on one line.

## In the board's window

AutoCallboard adds its parts to ProjectEbonhold's Hero's Call Board when the window is born, and draws them again after each refresh of the board. They take the look of the EbonAPI skin, like the rest of the window (see [Dressing the Hero's Call Board](../guides/skins.md#dressing-the-heros-call-board)). They never take or claim anything themselves: a box only marks a contract wanted for this character, and the engine takes it at the board; the board's own **Accept**, **Abandon** and **Claim Reward** button stays yours.

| Part | Where | What it does |
| --- | --- | --- |
| A box on each contract | on the right of the row; the title and the line under it stop before it | ticks or unticks the contract. The row keeps its hover while the mouse is on the box; a click beside the box selects the row, as before |
| A box on each group header | on the right of the header (`Today - <zone>`, `This Week`, `Once Per Account`); the header's line stops before it and before its count, and the box is never taller than the header | ticks or unticks every contract of the group, down to the next header. Half filled, with a count such as `3/12`, when some of them are ticked; a click then ticks them all |
| **Take automatically** | in the detail, above the board's travel button when it shows one, else above its action button | the same box, for the contract the detail shows; hidden when it shows none. It sits above the button because the reward slots and the gold fill the band on its left |
| **Not on the board now** | at the end of the list, under the board's last row, in the same scroll | the known contracts of the tab shown that the board does not post today (another level, done for now; with several contracts wanted, a finished one waits for the others and the state says so), each with its box, its tooltip (category, cadence, state on the board, objective, quest text, rewards) and the menu of the collections. Ticked, a contract is taken when the board posts it again. Shown once a board was received; tab **Call Board** of the settings turns it off |
| Status line and **Start** / **Stop** | bottom bar, before **Close** | see [The status line](#the-status-line); **Start** is the same as on AutoCallboard's bar |
| Right-click on a contract | the board's rows and the cards of **Not on the board now** | the menu of the collections: file the contract into one, or start a new one with it |
| Tooltip of a tab | the board's tabs | adds `N wanted` under the board's own lines, when some contracts of the tab are wanted |
| Tab **Collections** | after the board's tabs | your collections and their content, in place of the board's list and detail: see [Collections](#collections) |

**Callboard** on AutoCallboard's bar opens and closes the board's window, as `/callboard` does; nothing is summoned. Away from the board, without the Toolbelt's Call Board, the window only shows the board: the boxes can be ticked, nothing is taken.

The old **Contracts** panel of AutoCallboard is gone: its list of known contracts is the board's own window, its filters are the board's tabs. Its search is gone too, since ProjectEbonhold's window has none.
The contracts of the old Objectives Board (ids 6006xx) that the known contracts still hold stay in **Not on the board now**: nothing shows that the board can no longer post them. They are only taken if the board posts them.

## Collections

A collection is a set of contracts saved under a name, shared by all your characters. Your **selection** is the contracts ticked for this character, the ones AutoCallboard takes; loading a collection makes its contracts your selection.

The tab **Collections**, after the board's own tabs, shows them in the board's window, in place of the board's list and detail; a click on one of the board's tabs gives the window back. It stays the tab shown when the window is closed and opened again, until the next reload. The main bar has no **Lists** button any more: everything is in that tab.

| Part | Where | What it does |
| --- | --- | --- |
| **+ Collection**, **+ Group** | top of the left side | save your selection in a new collection, which becomes the one loaded; create a group |
| **(No selection)** | first on the left | clears every pick |
| A collection | on the left, the ones without a group first, then each group in its order | a click shows its content on the right; its line gives its number of contracts, its difficulty, and **loaded**, or **loaded, modified** when your selection changed since; a right-click opens its menu. Dragged, it goes where the line shows: above the collection it is dropped on, or under it from its lower half, in that collection's group; dropped on a group's header (**No group** included), first in that group. The line turns red when the group is full |
| A group | its header, with its number of collections; with groups, **No group** has a header too, even empty | one group is open at a time, as the bands of the old **Lists** window: a click on a header opens its group and closes the other, a click on the open group closes it, with a chevron turned down when open. **No group** is open until you choose; a new group opens, and when the open group is deleted, **No group** opens again. The group open is kept for the character. A group opened again comes back where it was scrolled during the session, and the header clicked stays where it is. A right-click opens its menu. Dragged by its header, the group takes the place of the group it is dropped on; dropped among the collections without a group, it becomes the first. A collection dropped on a closed group's header goes first in it |
| Pinned headers | top of each side | while scrolling, the header of the group you are in stays at the top of the left side, and the category you are in at the top of the right side, until the next one pushes it up; it does all the real one does: its box, its click, its menu, a drop on it |
| The collection shown | the right side | its name and line; **Load**, or **Unload** when it is the one loaded (it clears every pick); **Revert**, while it is loaded and modified, takes your selection back to its content; **Save the selection** replaces its content by your selection; **Options** opens its menu |
| Its contracts | under them, by category, in the order of the board's tabs | each with its box **In the collection**, which changes the collection without loading it; when it is the one loaded, your selection follows. The box of a category does it for all of them, half filled with a count such as `3/12` when some are in. The tooltip and the right-click are those of the board's rows. A contract the known contracts do not have comes last, under **Unknown contracts** |
| **All known contracts** | above the contracts | shows every known contract, to add some to the collection; off, only its own |

The menu of a collection: **Move to** (a group, or **No group**), **Move up**, **Move down**, **Difficulty**, **Save the selection**, **Rename**, **Delete**. The menu of a group: **New collection here**, **Move up**, **Move down**, **Rename**, **Delete** (with its collections). Up to 50 collections without a group and in each group, 10 groups, names of 40 letters.

Before replacing a selection that would be lost, AutoCallboard asks: when it changed since its collection was loaded, or, with none loaded, when no collection holds it as it is. **Load** and **(No selection)** ask the same way.

A right-click on a contract of the board files it into a collection, or starts a new one with it.

A collection can carry a **difficulty**: Normal, or a Torment tier up to the highest one ProjectEbonhold knows (Torment XXX, 31 levels with Normal). Loading it asks for that tier, only when the change is allowed: in the open world, out of combat, at level 10 or below or in a rest area (an inn, a capital city), and with the tier unlocked. While the server has not told your current tier yet, AutoCallboard sends nothing.

The collections made before ProjectEbonhold 37 name the old objectives (ids 6006xx). Today's contracts have other ids (620xxx): such collections are kept as they are, their contracts under **Unknown contracts**, and cannot be converted automatically. Tick your contracts again in the board's window.

## Travel

The **Travel** button of the bar shows a button, **Travel to the contract** (`Travel: <contract>` once a contract is chosen), that takes you to the contract selected in the Hero's Call Board window, else the contract in progress, the last one taken first. It picks the meeting stone of its dungeon or raid (a Torment contract too), else the checkpoint nearest its exact camp (`poiArea` and its coordinates, read by number when ProjectEbonhold knows that map), else the checkpoint nearest the entrance of its dungeon, else a checkpoint in or near its zone, among the ones you unlocked. The dungeon and the zone are read from the contract's title and objectives by EbonAPI, in the four languages of the game (see [Client data: places and dungeons](../guides/client-data.md#places-and-dungeons)). When its own place is not unlocked, it leads to your **Default destination**: Automatic (Dalaran, else your race's capital) or a capital you pick. If the checkpoint service is not there, the button says so: "The checkpoint service is not available."

**Travel automatically** needs the travel button turned on. It teleports you as soon as a new contract is taken, without asking, when its place is unlocked. It never goes to a capital (so never to the default destination), never in combat and never while dead. It does not move you when you are already in the zone of the contract, or inside its dungeon or raid: that contract is then settled, and leaving the dungeon does not send you back to its meeting stone. Only a contract you have just taken counts: abandoning or finishing one, or taking an ordinary quest, never sends you to an older contract. Nothing is teleported for a contract that comes in while the **Zone left** dialog is open.

Once the contracts of the place you are in are done and AutoCallboard has nothing more to take there, it takes you to the nearest contract you still hold, at most once a minute. This only happens where you had a contract, in the zone or in its dungeon, or where you clicked **Start** when the board has no contract to follow there. If you go to another zone yourself, you stay there: AutoCallboard does not bring you back to the zone of your older contracts. Your zone is read by its map number, never by its name. While the world map is open, or while your position is not known yet, AutoCallboard waits: it decides once the map is closed.

### The arrow

The arrow follows, in this order: the next step of a route being played back, the quest you chose, an open Demon Portal, then the nearest contract you hold.

You choose a quest by clicking it: its line or its badge in the quest list of the map, its pin on the map, its title in the tracker on screen (in combat too), or its line in the game's old quest log. Only these clicks count: an addon that reads the quest log, such as the nameplates, never changes your choice. The choice is kept when the map closes, and ends when the quest leaves your log or when you point the arrow back at the portals. A quest the game gives no position for in this zone shows "No map point in this zone".

## Routes

A route is a run you record: the NPCs you talk to, the dialogue choices, the quests taken and handed in, the checkpoints and the Toolbelt's Waystones used, with the position of each step. Played back, an arrow points at the next step and AutoCallboard does the recorded interactions it can; moving is up to you. **Routes** is not on the bar by default: add it from the **Main bar** tab of the settings. Routes can be shared with other players through EbonAPI and fetched from the **Library**.

The library goes through [Sharing](../guides/sharing.md). Each shared route is one dataset of AutoCallboard: its name is `r` followed by the route's fingerprint (with `(` written `_0` and `)` written `_1`, since a dataset name allows only letters, digits and `_`), its state is the server day of its entry (plus 1 when the route changes the same day), and its text is the library entry, a `|`, then the route's code. Every player therefore holds every shared route's entry and code as soon as the sharing has caught up: **Fetch** reads the code from the dataset without asking its author. A route shown greyed in the library is one whose code is not in your local dataset yet. It becomes usable once the sharing has caught up. The routes you share are published at start-up (5 seconds after loading, `START_DELAY`) and each time you share, unshare or change a route, not on a timer. Entries older than 180 days (`ROUTE_LIBRARY_TTL_DAYS`) are purged once at start-up, unless you hold the route.

A checkpoint the server merged into another is followed under its new id. A checkpoint that no longer exists stops the playback, with a message in the error frame that names it, or gives its number (`#59`) when its name is not known.

## Echo builds

**Builds** lists your live loadouts; a click switches to one, through ProjectEbonhold's own function. A wishlist is not listed and cannot be switched to. Switching is refused in combat and while dead. The **Echo quick bar** gives three shortcuts, each with its own key binding (game menu **Key Bindings → AutoCallboard**, bindings `AUTOCALLBOARD_ECHO1`, `AUTOCALLBOARD_ECHO2` and `AUTOCALLBOARD_ECHO3`, shown as "Echo shortcut 1" to "Echo shortcut 3").

## Settings

In the EbonAPI window, tab **AutoCallboard** under **Addons**, or a right-click on AutoCallboard's minimap button.

| Tab | Settings |
| --- | --- |
| General | Box **Call Board contracts**: **Claim finished contracts automatically** (off by default), **Eternals assistance** (a switch for the Eternals assistance button, which converts your crystals for the Eternals quests). Box **Travel and portals**: **Travel automatically** (off by default, greyed out while the travel button is off), **Default destination** (greyed out while the travel button is off), **Automatic teleport to the next portal**. Box **Echo bar**: **Echo quick bar**, then its layout (horizontal or vertical, greyed out while the quick bar is off). Box **Minimap**: **Minimap Button**, **Tuck the window into the minimap** |
| Appearance | the route arrow: **Arrow size**, **Arrow text size**, and a gallery of the arrow's styles (hover a style to preview it); **Defaults** puts them back |
| Main bar | Box **Window**: **Layout** (**Full** or **Compact**). Box **Compact bar**: **Size**, **Spacing** and **Columns** (greyed out in **Full**). Box **Buttons**: a preview of the bar; click an element to show or hide it, drag an icon to move it (the last button shown stays); hidden elements are greyed out. The running speed and the frames per second are shown or hidden on EbonAPI's **General** page |

Colors, scale, opacity and window lock are EbonAPI's, in its **Appearance** page. **Show running speed** and **Show frames per second** are on EbonAPI's **General** page, in the box **AutoCallboard window**. The setting `showOffBoard` decides whether the group **Not on the board now** is shown; this module has no switch for it.

## Commands

AutoCallboard registers no slash command of its own. There is no `/acb` and no `/acbe`: typing them does nothing. Use the interface instead:

- The board window: the **Callboard** button, or ProjectEbonhold's own `/callboard`.
- The Echo shortcut keys: the game's **Key Bindings** menu.

AutoCallboard never writes in the chat: its messages are on its status line, in notifications and, for a refusal, in the error frame.

## Saved data

`EbonAPIAutoCallboardDB` (settings, known contracts, collections, routes; `showOffBoard` for **Not on the board now**), `EbonAPIAutoCallboardQuestDB` and `EbonAPIAutoCallboardEternalsDB`. The old names `AutoCallboardDB`, `AutoCallboardQuestDB` and `AutoCallboardEternalsDB` are the legacy names the .toc maps to the new ones (`X-EbonAPI-Legacy-Variables`). The known contracts keep the fields of older versions, and the settings that no longer exist (the rerolls, their speed and count, the gold page...) are kept untouched but no longer read. Each known contract keeps its quest text, the text of ProjectEbonhold's detail panel (`description`), so a contract the board no longer posts can still be shown with it. A board whose text is empty leaves the known one as it is; a new text replaces it.

## Known limits

- Some behaviors of the server could not be checked outside the game: whether taking a contract from a distance opens the quest's own window, the order of the server's answers, its answer for a checkpoint that no longer exists, and the titles of the profession contracts for the Eternals.
- On each contract taken, ProjectEbonhold itself may show `Call Board: nil` in the error frame. It comes from ProjectEbonhold reading back its own request; AutoCallboard is not involved, and the contract is taken.
- Seen on the test bench only, not yet in the game: the tab **Collections** and its page under each skin, the fold of its groups and its pinned headers, the pinned header of the board's list (the bench does not draw: the cut under it and the push are checked by their numbers, not by the eye), the look of the boxes over the board's rows under each skin, the hover kept while the mouse is on a box, the width of the status line in the real fonts (it is cut to its room with `...`), and the box of a group header in Azeroth, made as small as the header (20 pixels instead of the skin's 26).

## For developers

### The engine, for the board window

The interface AutoCallboard adds to ProjectEbonhold's board window (`UI\BoardWindow.lua`) only calls these functions of `AutoCallboardRuntime`. A contract is named by its key, `AutoCallboardCore.questKey(contract)`: `"id:<questId>"`. What is wanted is kept per character; the collections are the account's.

| Function | Does |
| --- | --- |
| `IsWanted(key)` | `true` when the contract is ticked for this character |
| `SetWanted(key, wanted)` | ticks or unticks one contract; `true` when that changed something |
| `SetWantedKeys(keys, wanted)` | the same for a list of keys, a whole zone or group at once: the board is looked at once, after them all. Ticking a contract lifts what left it out until the reset (an abandon, a refusal) |
| `GetWantedState(keys)` | `"all"`, `"some"` or `"none"` of the keys wanted, for a group's tick box; `"none"` for an empty list |
| `GetKnownOffBoard(category)` | the known contracts of a board category that ProjectEbonhold does not show today, by title: not posted (another level, another zone) or exhausted. Every known contract of the category while no board was received. They are the known contracts themselves, with their `description`: read them, do not change them |
| `LoadCollection(id)` | loads a collection: its contracts become the selection; `nil` clears the selection. It does not ask; `RequestLoadCollection(id)` asks first, for the player. `false` when no collection has that id or when it is locked |
| `Start()`, `Stop()`, `IsStarted()` | starts and stops taking the wanted contracts; the state of **Start**. The buttons follow through `UpdateStartButtons()`: the bar's and the board window's, `boardStartButton` |
| `GetBoardStatusText()` | the text of the status line |
| `CanActAtBoard()` | `"near"` next to the board, `"remote"` through the Toolbelt's Call Board (window open or not), `nil` when contracts cannot be taken right now (a window that only shows the board without the Toolbelt, no board, a board AutoCallboard cannot use, or a board that answered "too far" or "dead", until you talk to it again or press **Start**) |
| `GetBoardStop()` | the refusal that stopped the session at the board, `"far"`, `"dead"`, `"full"` or `"cannot"`, until the board is talked to again or **Start** is pressed; `nil` while the session goes on or with no board open |

The board's categories, states, cadences and the zone of a contract come from EbonAPI: see [Server: Call Board](../guides/server.md#call-board).

### The parts in the board window

They are built on `CALLBOARD_UI_CREATED`, once, each one only when the piece of ProjectEbonhold it hangs on is there (the list, the detail and its action button, Claim All, the tabs), and drawn again on `CALLBOARD_UI_REFRESHED`, which also comes at every `QUEST_LOG_UPDATE`: the drawing reads and draws, it sends nothing. No part is secure. The rows and headers are found as the dress finds them (a button with the fields of a row, a frame with a text), the tab shown by its `Disabled` textures; nothing local to ProjectEbonhold is read, and nothing of it is written but the right end of a row's two lines and of a header's line, which EbonAPI moves for the box (`api:BoardRowInset`, `api:BoardHeaderInset`). A box is never taller than the row or the header of ProjectEbonhold it sits on: its square is made smaller, in its proportions, when the skin's is taller. A header's line stops 4 pixels before the box, or before the count the box shows when its group is ticked in part. The group **Not on the board now** is placed under the last row of ProjectEbonhold, read on the rows themselves rather than on the height of the list, which AutoCallboard grows. Folded, it draws its header only; open, it draws only the cards in view, a few cards used again as the list scrolls, so its cost does not follow the number of known contracts. A fault of the graft goes to the game's error display and the trace, never the chat, and stops the graft for the session; ProjectEbonhold's window goes on without it, the boxes hidden and its rows and headers given back their room (the title and the line under it 12 pixels from the edge of a row, the line 4 pixels from the edge of a header, as ProjectEbonhold lays them out).

| Function | Does |
| --- | --- |
| `RefreshBoardGraft()` | draws the parts again without waiting for ProjectEbonhold, after a change of AutoCallboard (a tick, a collection, the status line, a setting, the language), and the tab **Collections** when it is shown |
| `RefreshBoardStatus()` | the status line alone, every second while the window is open |
| `ToggleBoardWindow()` | opens or closes ProjectEbonhold's window, as `/callboard` does: the **Callboard** button |

### The tab Collections

`UI\CollectionsTab.lua` builds the page on `CALLBOARD_UI_CREATED`, through `api:BoardTab` (see [Skins: a tab of an addon on the board](../guides/skins.md#a-tab-of-an-addon-on-the-board)), and draws it again while it is shown: on `CALLBOARD_UI_REFRESHED` and through `RefreshBoardGraft()`. Its rows are the Kit's `card` and `cardHeader`, the bricks that dress the board's own rows, in two `stack` elements of the Kit, which pin the headers and fold the groups; their scrolls are the skin's `scroll` brick. The group open is `openGroupId` of the character's state: `nil` for **No group**, `0` for none, or the id of the group. On the left, the cards stop before `page.bar`, the column of the board's scroll bar, and the scroll's bar sits in it. The cards and the headers of the left side are dragged with the Kit's `drag` and `onDrop`; one function decides where a drop goes, for the line drawn during the drag and for the drop, which goes through `RequestMoveSelectionTo` and `RequestMoveGroupTo` of `UI\Lists.lua`. It sends nothing: what it does goes through `UI\Lists.lua`. A fault of the page goes to the game's error display and the trace, never the chat, and takes the tab away for the session.

| Function | Does |
| --- | --- |
| `RequestLoadCollection(id)` | loads a collection, `nil` clears the selection, after asking when the selection would be lost; `false` for an unknown or locked collection |
| `CollectionState(collection)` | `"loaded"`, `"modified"` when the selection changed since it was loaded, `nil` when it is not loaded |
| `IsSelectionUnsaved()` | `true`, and the collection loaded, when replacing the selection would lose it |
| `RequestSetQuestInSelection(collection, key, inside)`, `RequestSetQuestsInSelection(collection, keys, inside)` | puts contracts in a collection or takes them out; the selection follows when it is the one loaded |
| `RequestMoveSelectionBy(collection, step)`, `RequestMoveGroupBy(group, step)` | one step up (`-1`) or down (`1`) among its neighbours |
| `RefreshCollections()`, `IsCollectionsShown()`, `ShowCollection(id)` | draws the page again when it is shown; whether it is; the collection the page shows next |

### AutoCallboardAPI

`AutoCallboardAPI` (`version = 1`) is the interface other addons use, EbonInvite among them: `GetInstanceQuest(areaId, questType)` gives the `questId, title` of the known contract of an instance (`questType` `2` for a dungeon, `3` for a raid), the one on the board first; `SetRequestedInstance(areaId, questType, name)` asks **Start** to take that instance's contract first, like **Auto Current Instance**; `GetRequestedInstance()` and `ClearRequestedInstance()` read and clear that request.

## License

AutoCallboard is licensed under the PolyForm Noncommercial License 1.0.0: see [EbonAPI-AutoCallboard/LICENSE](https://github.com/Siphelis/EbonAPI/blob/main/EbonAPI-AutoCallboard/LICENSE).

## See also

- [Modules for players](index.md) for turning modules on.
- The [glossary](../reference/glossary.md) for the Hero's Call Board and the other words of these pages.
