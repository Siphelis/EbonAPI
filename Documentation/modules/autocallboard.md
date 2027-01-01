# 📋 AutoCallboard

**Module of EbonAPI** (it has EbonAPI's version) · made for ProjectEbonhold 37

AutoCallboard works next to the **Hero's Call Board** of ProjectEbonhold. You tick the contracts you want; while the board is open, AutoCallboard takes them for you, one at a time, and can claim the finished ones. It also remembers every contract the board posts, records and replays routes, takes you to your contract, and switches your echo builds.

In the large view of ProjectEbonhold's board window, AutoCallboard shows its own page: a map of the contracts, a list, and your collections. ProjectEbonhold's compact view keeps its lists, and AutoCallboard adds other layouts to it. The old way of the live realm, rerolling the Objectives Board until the right objective came up, is gone with that board.

AutoCallboard reads the board through EbonAPI, which reads the form of the current server (since 2026-10-08, with each contract's quest text and level range). When the server sends a board EbonAPI does not recognize, AutoCallboard takes nothing until the next board EbonAPI recognizes, and its status line says so: an update of EbonAPI is needed.

## Getting started

1. Turn AutoCallboard on in the EbonAPI window, tab **Addons**, then reload the interface.
2. Open the Hero's Call Board: talk to a board, use the **Callboard** button or `/callboard`, or use the Toolbelt's Call Board. The **Callboard** button opens the same window from anywhere, to look at it.
3. Choose a region on the map, then click the contracts you want, or tick **Whole region**.
4. Click **Start**, at the bottom right of the board's window or on AutoCallboard's bar.
5. While the board is open, AutoCallboard takes your contracts one at a time. **Stop** stops it.

**Start** is not kept through a reload or a new login: click it again each session.

## The window

AutoCallboard's window has two layouts, chosen in the box **Main bar** of its settings or in Edit Mode. Each one keeps its own buttons and their order.

- **Full**: the window with the contracts to take, the status, the destination and the travel button.
- **Compact**: only buttons, in the look and size of the game's action bars, without a background. The bar fits the buttons you keep, down to a single one. Everything else is in the tooltips.

In the compact layout, a right-click on any button opens **Contracts to take**. The portals button makes the arrow and travel follow the contracts or the Demonic Portals, with the number of open portals on it; the hearthstone teleports you, to the portal when the arrow follows the portals or a portal you clicked on the map. The running speed and the frames per second only show in the full layout.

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
2. then the contracts you ticked, in the order of the board's tabs: Open World, Dungeons, Raids, Profession, Other, Torment, then the ones of an event. The order is ProjectEbonhold's own, read through EbonAPI: it follows the board when its tabs change;
3. then, when **Auto Current Zone** is on and no collection is loaded, the Open World contracts of the zone you stand in, as they come up. The zone is recognised by its map number (`poiArea` of the contract + 1 = `GetCurrentMapAreaID()`), never by its name. Contracts that cost gold are left out. The status line names the zone.

When only one contract is wanted, it is taken at once. When several are wanted, a contract that is done waits until the others are done too; the status line says so. The contracts of the current zone count as wanted for this rule.

A contract you set to repeat does not follow this rule: it is taken again as soon as the board offers it, whatever else is in progress, and it does not make the others wait either. This also holds when you turn the repeat on after having turned the contract in once.

None of this needs the board's window. When a contract gets finished, AutoCallboard asks for the board, at most once every 10 seconds; one that finishes in between is asked for when the 10 seconds are over. The server sends the new board just before the quest leaves your quest log, so a contract still in the log is looked at again when the log changes.

### Leaving the zone

With **Auto Current Zone** or **Auto Current Instance** on, choosing a contract yourself (a tick or a loop) opens a question: **Yes** turns these options off and keeps only your contracts, **No** keeps both. It names the options that are on, and is asked once for each, until the option is turned on again or the interface is reloaded. Unticking a contract that one of these options ticked opens the same question, since the option is what keeps ticking the others.

**Untick everything** only unticks the contracts you chose, and their loops. **Auto Current Zone**, **Auto Current Instance** and the filters you kept stay on: each one has its own cross in the list.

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

The option **Claim finished contracts automatically** (AutoCallboard's settings, box **Call Board contracts**) is **off by default**. Turned on, it claims every finished contract at once as soon as the board opens, whether **Start** is on or not (with the Toolbelt's Call Board, with no window open), and claims again each time another contract gets finished while the board stays open, a repeatable one claimed earlier in the visit included. A claim the board refused is not sent again for the same contracts during the visit; it goes out again when another one is finished, or at the next visit. Turned off, use the board's own claim button. The rewards are paid at the board, and ProjectEbonhold lists them itself. When some of the claimed contracts were turned in above their level range, the status line says how many.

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

Each contract can be turned in a number of times a day (or a week), which the server decides and sends with the board (`done` and `max`). A line shows it once the contract was turned in at least once: `Turned in 1/2` while it can still be taken, `Turned in 2/2 · 4h 12m` when it is used up, with the time left before it comes back. The tooltip and the contract's sheet say it in full. Dying changes nothing to it. A once per account contract has neither count nor time.

Daily and weekly contracts come back at the reset. AutoCallboard asks for the new board when the reset is due, forgets the contracts it had left out, and takes them again at your next visit.

### The status line

Under the name of the collection, on the right of the board's window: what AutoCallboard does and why, for 8 seconds; a refusal of the board stays until the board is talked to again or **Start** is pressed. Then the step of the tour while one runs, else the number of contracts and steps with what they pay. When it does not fit, it is cut with `...`; its tooltip gives the whole text.

### The medals

In a column at the right of the board's window, outside its frame: the contracts in progress (a click opens their list), the ones to claim (a click claims them), your quest log (a click opens it, or closes it) and the difficulty (a click opens the difficulty window of ProjectEbonhold). Each one says the rest in its tooltip. The compact view has the same column, without the contracts to claim.

## In the board's window

The page has four parts: the filters in a column at the left, outside the frame, the map or the list, your contracts on the right, and the tabs below. **This Week**, the board's weekly rewards, stays at the right of the page. It takes the look of the EbonAPI skin. Choosing a contract sends nothing by itself: the engine takes it at the board once you click **Start**, or at once with **Take**.

### The tabs

The tabs under the window are the board's own, in its order: **Open World**, **Dungeons**, **Raids**, **Profession**, **Other**, **Torment**, and the ones of an event while it runs. Each one shows its contracts and nothing else. The number in green is the contracts to claim; during a search, each tab says how many contracts it finds. Two more follow:

- **Starting zone**: the board's choice of a starting zone.
- **Off the board**: the known contracts the board does not post now: another level, another day. The filters pick their kind. A contract chosen there is taken when the board posts it again. AutoCallboard only knows a contract once a board has posted it to one of your characters.

The contracts of an event work like the others: you can tick them, loop them, put them in a collection and travel to their zone. The ones already seen stay under **Off the board**, with their own filter, so you can prepare them with a character the board does not post them to. The server does not give the exact place of the world bosses, so the arrow does not point at them.

A step of your collection opens the tab of its contracts. The large view and the compact one stay on the same tab.

### This Week

The column at the right of the window is the board's own: the contracts of the week, the item levels and the caches they give. Its arrow hides it and shows it again: the window gets narrower or wider, and its left edge stays in place. The contracts chosen, on its left, have the same arrow; while they are hidden, so are **Take** and **Start**. Both choices are kept for all your characters.

### The map

A tab whose contracts have no place, such as **Profession**, only has the list.

| Where | What it shows | Clicks |
| --- | --- | --- |
| A continent | a wax seal on each region with its number of contracts, which changes once some are chosen and is broken when nothing is left; in **Dungeons**, **Raids** and **Torment**, a round picture for each dungeon and raid | a region, anywhere inside its borders, opens it; a round picture opens the dungeon or raid; the small maps at the edge change continent |
| A region | its contracts at their place, and its dungeons and raids | left-click chooses a contract, right-click opens its sheet; **Whole region** chooses every outdoor contract, not the dungeons and raids; a right-click on the map goes back |
| A dungeon or a raid | the list of its contracts under its picture | as in the list; **Whole dungeon** or **Whole raid** chooses them all |

The tooltip of a contract gives its objective, rewards, state and place. Contracts without a place are under **No location**, in the list.

### The list and the filters

The icons at the end of the search bar change how the tab shows its contracts: **Map**, **List**, **Mosaic**, **Deck** or **Flip cards**. The compact view has the same icons at the top of its window, without the map. Each tab keeps its choice, and both views share it. The list is grouped by region, by dungeon and raid, and by profession. The box of a line chooses its contract, the box of a header its whole group; a click on a line opens the sheet of the contract.

In the three other layouts, each region, dungeon, raid or profession is a card, with the same lines inside. The box of a card chooses all its contracts, and a click on its name opens the place on the map.

- **Mosaic**: the cards side by side. Only one region is open at a time, yours at first. The **+** opens another one and closes the first; the **-** closes it. A search or a filter opens the first region it finds.
- **Deck**: one card at a time. The mouse wheel, or a click on a card at the side, brings the next one.
- **Flip cards**: small cards with the total of their rewards. A click turns one over, the cross turns it back.

- **Search**: a monster, a place, a profession, a word of the contract.
- **Goals**, in **Open World**: a single target, 3 to 6 monsters, 8 to 12 monsters. Several can be on.
- **Professions**, in **Profession**: only the ones you want.
- **Rewards**: Soul Ashes, gold, experience, Soul Shards, Orbs of Lost Memories, Artisan Souls; one at a time, highest reward first. **Distance** puts the nearest first.

The filters apply to the map as well as to the list. **Filters**, before the search box, hides them and shows them again. Hidden, they no longer act: every contract of the tab shows, and only the search still applies. Your filters come back as you left them. The cross in the search box clears the search, and the filters when they are shown.

### The sheet of a contract

A right-click on a contract of the map, or a click on its line anywhere else, opens its sheet, except for the contracts below: objective, rewards, count and time before the reset, then **Take**, **Claim** or **Abandon**, **Travel** (to the nearest checkpoint), **Ticked**, **Repeat** and **Add to...** (one of your collections).

### Creating the items of a contract

When a contract asks for items one of your professions creates, you create them from the board, in the large view and in the compact one.

- A click creates once. Hold the click until the ring around the icon is full, and AutoCallboard creates all the contract still needs today, as far as your reagents go. A click stops it.
- The number on the icon is what your reagents let you create, over what the contract asks. While it creates, it is what is done, over what is to do.
- Creating takes the contract too. Once the items are ready, a click claims it. With **Claim finished contracts automatically**, it is claimed by itself, and taken again while a series goes on.
- The tooltip gives the reagents you have and need, the anvil or the cooking fire to stand at, and what is missing: the profession or the recipe.
- A right-click opens a small menu instead of the sheet: take, claim or abandon, **Repeat** and **Add to...**.

### The compact view

ProjectEbonhold's compact view gets a seventh tab, **Off the board**, and a row of icons that shows only the professions you pick. Each tab has [its own layout](#the-list-and-the-filters), the same one as in the large view. Professions and **Off the board** start in **Mosaic**, the others in **List**.

**Callboard** on AutoCallboard's bar opens and closes the board's window, as `/callboard` does; nothing is summoned. Away from the board, without the Toolbelt's Call Board, the window only shows the board: contracts can be chosen, nothing is taken.

## Collections

The right side of the board's window holds the contracts chosen for this character. A **collection** is a set of contracts saved under a name, shared by all your characters. Opening one makes its contracts the ones AutoCallboard takes. While it is open, every change is saved in it at once; **Undo my changes** puts back what it held when you opened it.

| Part | What it does |
| --- | --- |
| **My collections** | the list of your collections by group, with their number of contracts and their difficulty; a click opens one. **Ticked contracts** goes back to the contracts chosen without a collection, which are kept while a collection is open |
| **+ New** | leaves the open collection. Choose contracts, type a name, click **Create**. Without a name, the collection takes the name of its region, its dungeon or its kind of contracts |
| The name | click it to rename the collection |
| The loop | on a contract: takes it again as soon as the board offers it. At the top: the same for all. Not for the once per account contracts |
| The three dots | **Step order**, **Difficulty**, **Group**, **Move up**, **Move down**, **Undo my changes**, **Delete** |
| The steps | the contracts by region, dungeon and raid, in the order of the tour. Drag a step to change the order; the map draws it. The cross of a contract removes it |
| **+ Fill automatically** | adds contracts by itself, for this collection: **The contracts of my zone**, **The contracts of my dungeon or raid**, and everything the open tab shows with your filters. Each one is shown at the top of the list with a cross to turn it off |
| **Untick everything** | removes every contract, after a question when a collection is open |
| **Take** | takes the contracts shown right away, without starting |
| **Start** / **Stop** | the same as on AutoCallboard's bar |

**Step order**: **Nearest first** (from where you are), **My order** (the one you set by dragging), or the order of one of your [routes](#routes).

**Groups**: **Group** files the open collection in a group, creates, renames or deletes one. Deleting a group keeps its collections. Up to 50 collections without a group and in each group, 10 groups, names of 40 letters.

**Difficulty**: Normal, or a Torment tier up to the highest one ProjectEbonhold knows (Torment XXX, 31 levels with Normal). Opening the collection asks for that tier, only when the change is allowed: in the open world, out of combat, at level 10 or below or in a rest area (an inn, a capital city), and with the tier unlocked. Anywhere else, the collection still opens and the difficulty stays as it is: for 8 seconds, the line under the collection's name and AutoCallboard's bar say so, and the tooltip of the difficulty medal gives the conditions as long as they are not met. **Start** asks for the tier again. While the server has not told your current tier yet, AutoCallboard sends nothing.

The collections made before ProjectEbonhold 37 name the old objectives (ids 6006xx). Today's contracts have other ids (620xxx): such collections are kept as they are and cannot be converted. Choose your contracts again in the board's window.

## Travel

The **Travel** button of the bar shows a button, **Travel to the contract** (`Travel: <contract>` once a contract is chosen), that takes you to the contract selected in the Hero's Call Board window, else the contract in progress, the last one taken first. It picks the meeting stone of its dungeon or raid (a Torment contract too), else the checkpoint nearest its exact camp (`poiArea` and its coordinates, read by number when ProjectEbonhold knows that map), else the checkpoint nearest the entrance of its dungeon, else a checkpoint in or near its zone, among the ones you unlocked. The dungeon and the zone are read from the contract's title and objectives by EbonAPI, in the four languages of the game (see [Client data: places and dungeons](../guides/client-data.md#places-and-dungeons)). When its own place is not unlocked, it leads to your **Default destination**: Automatic (Dalaran, else your race's capital) or a capital you pick. If the checkpoint service is not there, the button says so: "The checkpoint service is not available."

**Travel automatically** needs the travel button turned on. It teleports you as soon as a new contract is taken, without asking, when its place is unlocked. It never goes to a capital (so never to the default destination), never in combat and never while dead. It does not move you when you are already in the zone of the contract, or inside its dungeon or raid: that contract is then settled, and leaving the dungeon does not send you back to its meeting stone. Only a contract you have just taken counts: abandoning or finishing one, or taking an ordinary quest, never sends you to an older contract. Nothing is teleported for a contract that comes in while the **Zone left** dialog is open.

Once the contracts of the place you are in are done and AutoCallboard has nothing more to take there, it takes you to the nearest contract you still hold, at most once a minute. This only happens where you had a contract, in the zone or in its dungeon, or where you clicked **Start** when the board has no contract to follow there. If you go to another zone yourself, you stay there: AutoCallboard does not bring you back to the zone of your older contracts. Your zone is read by its map number, never by its name. While the world map is open, or while your position is not known yet, AutoCallboard waits: it decides once the map is closed.

### The arrow

The arrow follows, in this order: the next step of a route being played back, the quest or the portal you clicked last, the nearest open Demon Portal when the arrow follows the portals, then the nearest contract you hold.

You choose a quest by clicking it: its line or its badge in the quest list of the map, its pin on the map, its title in the tracker on screen (in combat too), or its line in the game's old quest log. Only these clicks count: an addon that reads the quest log, such as the nameplates, never changes your choice. The choice is kept when the map closes, and ends when the quest leaves your log, when you click a portal on the map or when you point the arrow back at the portals. A quest the game gives no position for in this zone shows "No map point in this zone".

On the ground and in flight, the arrow points at the nearest creature the quest still needs, within 600 yards of the point the server gives for it. On the ground, within 60 yards of one of them, it reads "You are there" and the [way on the ground](ebonroad.md#the-way-on-the-ground) goes away. It starts again when you are more than 80 yards from all of them. A quest whose creatures are not known, or that asks for something else, keeps the point of the server.

In flight, the arrow points straight at its target. On the ground too, unless you turn on the module [EbonRoad](ebonroad.md): the arrow then follows the fastest way, by the roads, the bridges and the lifts, and a stream of light shows that way on the ground.

### Targets on the map

On the map of a dungeon or a raid, watercolor stains show where the creatures of your quests are: those to kill, those that drop an item to collect, and the bosses.

- Each objective has its color, and its line has the same color in the quest panel of the map. With the list open, the map shows every quest of the place; with one quest open, only that quest.
- In a dungeon or a raid, the bosses still alive on the server's instance panel have a stain too, all in the same color, even when no quest asks for them. They hide while a quest is open in the panel of the map.
- Hover a stain to read its quest and its objective.
- Opening a quest that has nothing on the floor shown takes you to the floor that has the most targets. The floor menu marks each floor with the colors of its objectives.
- A stain shrinks as you or your group kill the creatures under it. The game never says which creatures are alive: AutoCallboard removes the place closest to where you met the one that died, among those within 50 yards of your way during the fight. If no place is left and the objective is not finished, the map shows no stain for it: you have killed every creature known there, so reset the instance. The stains come back when the instance is reset, or at your first fight in a new one.
- The box **Show Quest Objectives** of the map hides the stains too.

The places of the bosses are those of ProjectEbonhold's journal. The floor is the one where you fight the boss, even when the journal gives another one. In Blackrock Depths, Blackrock Spire, Dire Maul and Maraudon, the first floor of the map draws the whole dungeon: every stain shows there, and on the floor of its room. The others start from a public table, and the server has moved some creatures. When you fight a creature more than 50 yards from its known places, EbonAPI keeps the place where you met it and shares it (see [Sharing](../guides/sharing.md)). For a boss, EbonAPI keeps the place and the floor where you stand when it dies, if you fought it and are alive with the map closed: this place replaces the one of the journal, and a later kill replaces it in turn. A place reported by another player is used once two players have seen it.

The four colors are in the settings, box **Targets on the map**. From the fifth objective on, they start again from the first.

The public table comes from [AzerothCore](https://github.com/azerothcore/azerothcore-wotlk) (GPL v2).

### Demonic Portals on the map

The zone maps show every Demonic Portal open on the continent you are on. The server alone only shows the ones your character has already come near. The pins are the server's: they follow the portals as they move, close and open, and the filter button of the map still hides them.

The continent map shows one icon per zone, with the number of portals open there. Click the zone to open its map, as usual.

Click a portal on a zone map to point the arrow and travel at it: a blue ring marks it. Click it again to give the choice back to AutoCallboard. The choice also ends when the portal closes, when you finish it, when you click a quest, or when you use the button that switches the arrow between contracts and portals. This works even when the arrow follows the contracts; it needs the arrow to be on.

While you are inside a portal, the arrow and the way on the ground go away. They come back one second after you take the portal out, and then lead to the next one. They also come back if you die, if you walk away from the portal once the fight is over, or 30 seconds after the end of the fight at the latest. The automatic teleport to the next portal waits for the same moment. When another player opens the portal in front of you, the arrow is back after five seconds.

The other continents only show the portals you have found: the server does not send their list. To go back to the server's own map, turn off **Show every open portal on the map** in the settings, box **Travel and portals**.

## Routes

A route is a run you record: the NPCs you talk to, the dialogue choices, the quests taken and handed in, the checkpoints and the Toolbelt's Waystones used, with the position of each step. Played back, an arrow points at the next step and AutoCallboard does the recorded interactions it can; moving is up to you. **Routes** is not on the bar by default: add it from the **Main bar** tab of the settings. Routes can be shared with other players through EbonAPI and fetched from the **Library**.

The library goes through [Sharing](../guides/sharing.md). Each shared route is one dataset of AutoCallboard: its name is `r` followed by the route's fingerprint (with `(` written `_0` and `)` written `_1`, since a dataset name allows only letters, digits and `_`), its state is the server day of its entry (plus 1 when the route changes the same day), and its text is the library entry, a `|`, then the route's code. Every player therefore holds every shared route's entry and code as soon as the sharing has caught up: **Fetch** reads the code from the dataset without asking its author. A route shown greyed in the library is one whose code is not in your local dataset yet. It becomes usable once the sharing has caught up. The routes you share are published at start-up (5 seconds after loading, `START_DELAY`) and each time you share, unshare or change a route, not on a timer. Entries older than 180 days (`ROUTE_LIBRARY_TTL_DAYS`) are purged once at start-up, unless you hold the route.

A checkpoint the server merged into another is followed under its new id. A checkpoint that no longer exists stops the playback, with a message in the error frame that names it, or gives its number (`#59`) when its name is not known.

## Echo builds

**Builds** lists your live loadouts; a click switches to one, through ProjectEbonhold's own function. A wishlist is not listed and cannot be switched to. Switching is refused in combat and while dead. The **Echo quick bar** gives three shortcuts, each with its own key binding (game menu **Key Bindings → AutoCallboard**, bindings `AUTOCALLBOARD_ECHO1`, `AUTOCALLBOARD_ECHO2` and `AUTOCALLBOARD_ECHO3`, shown as "Echo shortcut 1" to "Echo shortcut 3").

## Settings

In the EbonAPI window, tab **AutoCallboard**, or a right-click on AutoCallboard's minimap button.

| Box | Settings |
| --- | --- |
| **Call Board contracts** | **Claim finished contracts automatically** (off by default), **Eternals assistance** (a switch for the Eternals assistance button, which converts your crystals for the Eternals quests), **Auto Current Zone** and **Auto Current Instance** (off by default, also in the bar's menu and in the board's **Fill automatically**) |
| **Travel and portals** | **Travel automatically** (off by default, greyed out while the travel button is off), **Default destination** (greyed out while the travel button is off), **Automatic teleport to the next portal**, **Show every open portal on the map** (on by default), and with [EbonRoad](ebonroad.md#the-way-on-the-ground), **Draw the path on the ground** (on by default), its opacity, animation speed and quality |
| **Echo bar** | **Echo quick bar**, then its layout (horizontal or vertical, greyed out while the quick bar is off) |
| **Minimap** | **Minimap Button**, **Tuck the window into the minimap** |
| **Targets on the map** | the four colors of the [targets](#targets-on-the-map), and **Defaults** |
| **Arrow** | the route arrow: a gallery of its styles (hover a style to preview it), **Arrow size**, **Arrow text size**; **Text side** puts the text above, below, left or right of the arrow, then **Text vertical position** and **Text horizontal position** move it, and each side keeps its own; **Defaults** puts them all back |
| **Main bar** | the bar as it is in the game. Two icons choose its layout, **Full** or **Compact**. Click an element to show or hide it, drag an icon to move it (the last button shown stays); hidden elements are greyed out. In **Compact**, **Size**, **Spacing** and **Columns** are under the bar |

Colors, scale, opacity and window lock are EbonAPI's, on the tab **EbonAPI**. **Show running speed** and **Show frames per second** are there too, in the box **AutoCallboard window**.

## Commands

AutoCallboard registers no slash command of its own. There is no `/acb` and no `/acbe`: typing them does nothing. Use the interface instead:

- The board window: the **Callboard** button, or ProjectEbonhold's own `/callboard`.
- The Echo shortcut keys: the game's **Key Bindings** menu.

AutoCallboard never writes in the chat: its messages are on its status line, in notifications and, for a refusal, in the error frame.

## Saved data

`EbonAPIAutoCallboardDB` (settings, known contracts, collections, routes), `EbonAPIAutoCallboardQuestDB` and `EbonAPIAutoCallboardEternalsDB`. The old names `AutoCallboardDB`, `AutoCallboardQuestDB` and `AutoCallboardEternalsDB` are the legacy names the .toc maps to the new ones (`X-EbonAPI-Legacy-Variables`). The known contracts keep the fields of older versions, and the settings that no longer exist (the rerolls, their speed and count, the gold page...) are kept untouched but no longer read. Each known contract keeps its quest text, the text of ProjectEbonhold's detail panel (`description`), so a contract the board no longer posts can still be shown with it. A board whose text is empty leaves the known one as it is; a new text replaces it.

## Known limits

- Some behaviors of the server could not be checked outside the game: whether taking a contract from a distance opens the quest's own window, the order of the server's answers, its answer for a checkpoint that no longer exists, and the titles of the profession contracts for the Eternals.
- On each contract taken, ProjectEbonhold itself may show `Call Board: nil` in the error frame. It comes from ProjectEbonhold reading back its own request; AutoCallboard is not involved, and the contract is taken.

## For developers

### The engine, for the board window

The page of the board's window (`UI\Board*.lua`) goes through these functions of `AutoCallboardRuntime`. A contract is named by its key, `AutoCallboardCore.questKey(contract)`: `"id:<questId>"`. What is wanted is kept per character; the collections are the account's.

| Function | Does |
| --- | --- |
| `PostedCards()`, `AbsentCards()`, `CardOf(key)` | the contracts the board posts, the known ones it does not post, one contract by its key. A card holds the contract (`quest`), its `key`, `title`, `kind`, `cadence`, `state`, `area` and `lfg` |
| `Matcher(filter)` | a function that says whether a card passes a filter of the page |
| `Content()`, `InContent()` | the cards of the open collection, or the ones chosen without a collection; a test on one card |
| `SetContent(cards, wanted)` | chooses or removes cards; the open collection is saved at once |
| `SetLooped(cards, on)` | sets contracts to repeat |
| `SetWantedKeys(keys, wanted)` | chooses or removes contracts by key: the board is looked at once, after them all. Choosing a contract lifts what left it out until the reset (an abandon, a refusal) |
| `ActiveSelection()`, `LoadCollection(id)` | the open collection; opens one, `nil` goes back to the contracts chosen without a collection |
| `AcceptBoardLot(ids)` | takes these contracts now, one at a time, without starting |
| `Start()`, `Stop()`, `IsStarted()` | starts and stops taking the wanted contracts; the state of **Start** |
| `GetBoardStatusText()` | what AutoCallboard has to say now: why the board cannot be used, or its last message for 8 seconds, a refusal for as long as it holds; `nil` otherwise |

The board's categories, states, cadences and the zone of a contract come from EbonAPI: see [Server: Call Board](../guides/server.md#call-board).

### The page in the board window

`UI\BoardPanel.lua` builds the page on `CALLBOARD_UI_CREATED`, once, through `api:BoardTab` (see [Skins: a tab of an addon on the board](../guides/skins.md#a-tab-of-an-addon-on-the-board)), and draws it again on `CALLBOARD_UI_REFRESHED`, which also comes at every `QUEST_LOG_UPDATE`: the drawing reads and draws, it sends nothing. The compact view (`UI\BoardCompact.lua`) is drawn on `CALLBOARD_COMPACT_REFRESHED`. No part is secure.

| Function | Does |
| --- | --- |
| `RefreshBoardGraft()` | draws the page again without waiting for ProjectEbonhold, after a change of AutoCallboard (a contract chosen, a collection, a setting, the language) |
| `RefreshBoardStatus()` | the message under the collection's name alone, every second while the window is open |
| `ToggleBoardWindow()` | opens or closes ProjectEbonhold's window, large or compact, as `/callboard` does: the **Callboard** button |

### AutoCallboardAPI

`AutoCallboardAPI` (`version = 1`) is the interface other addons use, EbonInvite among them: `GetInstanceQuest(areaId, questType)` gives the `questId, title` of the known contract of an instance (`questType` `2` for a dungeon, `3` for a raid), the one on the board first; `SetRequestedInstance(areaId, questType, name)` asks **Start** to take that instance's contract first, like **Auto Current Instance**; `GetRequestedInstance()` and `ClearRequestedInstance()` read and clear that request.

## License

AutoCallboard is licensed under the PolyForm Noncommercial License 1.0.0: see [EbonAPI-AutoCallboard/LICENSE](https://github.com/Siphelis/EbonAPI/blob/main/EbonAPI-AutoCallboard/LICENSE).

## See also

- [Modules for players](index.md) for turning modules on.
- The [glossary](../reference/glossary.md) for the Hero's Call Board and the other words of these pages.
