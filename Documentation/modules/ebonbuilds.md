# 🔮 EbonBuilds

**Module of EbonAPI** (it has EbonAPI's version) · needs ProjectEbonhold · made for ProjectEbonhold 37

EbonBuilds rates the echoes for your class, and picks for you at each echo offer of a run: select, banish, reroll or freeze. It follows the weights and thresholds of your build, or what other players run when you have none. It also hunts a given echo with your Orbs of Lost Memories, shows your builds and those of other players, and turns a build you like into a wishlist in the game.

## Getting started

1. Turn EbonBuilds on in the EbonAPI window, tab **Addons**, then reload the interface.
2. Open the game's Echoes journal, or click EbonBuilds' minimap button: it opens and closes the journal. EbonBuilds adds its own tabs and a column of builds to that window.
3. Click **+** at the end of the column of builds, name your build and click **Create**. The name holds 32 letters at most. The build you just created becomes the one the automation follows on this character.
4. Set its weights and its automation in the EbonAPI window, tab **EbonBuilds**; see [Priorities](#priorities).

You can skip steps 3 and 4: without a build, the automation plays with the default settings.

## In the Echoes journal

| Tab | What it shows |
| --- | --- |
| **Echoes** | the game's journal, with EbonBuilds' filters on the right |
| **Affixes** | your gear, the affixes you know, level up, extraction and engraving: see [Affixes](#affixes-level-up-and-extraction) |
| **Player builds** | your builds, your favorites, your wishes and the builds of other players: see [Player builds](#player-builds) |

### The column of builds

It lists the live loadouts your character has on the server.

- **Click** one to look at its echoes and its locked echoes. This does not activate it. Click it again to go back to your active build. The game locks and unlocks echoes only in your active build: activate a build before you change its locked echoes.
- The check mark in the header, shown while you look at another build, activates it after a question.
- **Right-click** one to change its name and icon. The icon is yours only, kept for this character. **Default icon** puts the game's one back.

### Filters

The column on the right of the list, from top to bottom:

- **Search an Echo**: part of a name.
- The **rarities**: the colored ring around your class. Click a quarter to show only that rarity, click another one to add it, click it again to remove it.
- The **class**: click the center, then a class or **All**. Yours is chosen at first.
- The **families**: the six families of the game, and **No family** for the echoes that have none. Several can be lit.
- **Wishes**, **Banned Echoes**, **Tomes**, **Discovered** and **Not discovered**. With **Tomes** on, three icons appear under the number of echoes: a pile of tomes keeps all of them, an open book the enabled ones, and a padlocked book the disabled ones. The one you chose moves. Point at an icon to read its name and its number of echoes.
- The number of echoes shown and the filters in use, in words. The cross clears them and goes back to your class.

Under the filters, and at the same place on the page of the build reset, a line shows the **Orbs of Lost Memories** you hold. Click it, then an echo of your build, to forget one stack of that echo and draw a new choice. While it waits for the echo, a gold ring turns around the orb and the message of the game opens on its left. Click the line again to cancel; leaving the page or closing the journal cancels too. The line is gray when you hold no orb.

The automation has three golden icons at the bottom of the column. An icon moves while it is on and stays still when off: the cards of **Echoes** fan out, the sand of **Souvenirs** runs, and smoke comes out of the lamp of **Wishes**. They are set for each character, and stay in place while you look at your choices or reset your build:

- **Echoes**: EbonBuilds plays the offers of your runs. While a hunt holds the offers, the tooltip says that the automation is paused.
- **Souvenirs**: it decides on the souvenir of a finished build, even with **Echoes** off. Then the next offer shows on screen at once.
- **Wishes**: for when **Echoes** is off. When an offer holds an echo of your active wish, in the rarity it asks for, EbonBuilds takes it. Every other offer is left to you. It is off at first. With **Echoes** on, the automation already takes the echoes you wish for.

The same three settings sit left of the button that folds the offer window, and at the top of the tab **EbonBuilds** of the EbonAPI window. Point at one to read what it does.

### Reset build

While you look at your active build, the header of the journal has a **Build reset** button. It forgets the echoes you own that you neither armed for the hunt nor have in your active wish, so that you can search again. Its page takes the place of the list of echoes and shows the **Echoes forgotten** and the **Echoes kept**. Locked echoes are never forgotten.

The dial sets the **Orbs per search**: click or drag on it, turn the mouse wheel over it, or use **-** and **+**. More orbs give a better chance of a higher quality. Under it, the page says what the reset costs and how many orbs will be left. The check mark confirms; the cross goes back to the list without spending an orb. When the check mark is gray, its tooltip says why.

The picture on the right of the cross sets the reset **in a loop**. When a round ends, a new one starts and only redoes the echoes your build still does not want, so each round costs less as the wanted echoes come in. It goes on until you have every wanted echo or not enough orbs for one more search. It can spend your whole reserve, so EbonBuilds asks you to confirm each time you turn it on. The price shown is the one of the first round. The loop needs at least one wanted echo you can still get, and turns itself off when the reset ends.

The left side shows your **Wished build**, which you can change on the spot among your wishes, and its **Wished Echoes**: the ones you still miss. Click the ones you want first; the automation takes them before anything else. The priorities belong to the character and are cleared when you change the wished build. An echo that cannot be offered to you, because its tome is not discovered or is disabled, is dimmed and its tooltip says why.

### Your choices

The other button of the header, **Choice tracking**, shows the runs of the build you look at: the one selected in the column of builds, or your current build when none is selected. EbonBuilds keeps the last 20 runs of the character.

- In the middle, each level with the three echoes offered: the one picked has a gold frame, a banished one a cross, a frozen one the word **Frozen**. The ones left aside or discarded by a reroll are faded.
- The dial on the right has one tick per level, in the color of the echo picked. Click a tick to go to that level.
- Under it, the number of echoes picked in each rarity, and the list of the runs. Click a run to read it.
- **All**, **Automatic** and **By hand** keep the choices made by one or the other.

During a build reset, the same page follows the searches one by one. The dial has one tick per echo forgotten, and each tick keeps its place from one round to the next; the astrolabe of the hunt turns at its center until the reset ends. The square stops the searches after the current choice; the arrow goes back to the echoes while they continue; the picture on the right turns the loop on or off, and a loop turned off ends with the current round.

With the **Echoes** automation on, a search starts as soon as the server has answered the one before. The pace goes up little by little, from about one search per second to at most five.

### Stars

An echo you point at in the journal shows **Interest for** your class, from zero to five stars, and the echoes it **goes well with**. The cards of an offer carry the same stars, and so do the builds of the **Player builds** tab.

- Echoes are ranked by their score in the common matrix (see below) among the echoes that the players of your specialization hold, each rarity on its own, in five equal groups. No echo gets its stars by default.
- An echo that at least half of the ban lists refuse gets zero stars.
- When fewer than five players of your specialization are known, the shared echoes are ranked on the whole class, and the echoes reserved to your class show no stars.
- A build is ranked by the average score of its echoes, among the builds known for its class.

## Priorities

The tab **EbonBuilds** of the EbonAPI window holds everything the automation follows. On the left, your EbonBuilds builds: click the one to set. Next to them, the echoes. On the right, the settings, in four parts: **Weights**, **Automation**, **Wishes** and **Delays**. Click a name above them to change part. As on every page of the window, four icons show them as a list, a mosaic, a deck or flip cards.

Above, **Search an Echo**, **Show** (all, modified, wanted or banned echoes), **Sort** (by name or by weight), and the **Automation** boxes (see [Filters](#filters)).

### Weights

Click an echo in the grid, then set its **Weight** in the box **Echo weight**, from 0 to 116. **Default value** puts it back. An echo of your class starts at 1, plus its rarity, plus 2 when its family is the one of your specialization. An echo your class cannot take starts at 0.

**Bonus by rarity** and **Bonus by family** add to the score of every echo of that rarity or family. Their switch multiplies the score instead of adding to it.

### Automation

| Setting | What it does | Default |
| --- | --- | --- |
| **Score source** | **Common matrix**: what other players run and refuse. **Weights**: your own weights only | Common matrix |
| **Banish mode** | when every card is on your ban list: the best score, or one at random | best score |
| **Protected families** | echoes of these families are never banished | none |
| **Ban below** | banish a card whose score is lower | see [the automation](#the-automation), or 20 % |
| **Reroll below** | reroll when the offer is worth less | see below, or 120 % |
| **Reroll guard** | never reroll when a card reaches this score | see below, or 90 % |
| **Freeze above** | freeze the second best card when it scores more | four stars, or 80 % |
| **Weight factor** | how much your weights count next to the matrix | 1 |
| **Banned Echoes** | the echoes always banished. **Ban** adds the echo selected in the grid | empty |

The first default is for the common matrix, the second for the weights. With the common matrix, the defaults follow the stars, so they adapt to your class and specialization; the sliders show the score they stand for today. Moving a slider sets your own value, and **Restore the recommended thresholds** goes back to the stars. The percentages compare with the best echo your build can get. **Weight factor** exists with the common matrix only.

### Wishes

The echoes armed for the hunt, shared by all the builds of the character. Add the echo selected in the grid, set the lowest rarity you accept for each, set the **Draws budget**, and open the hunt window with **Hunt Echoes**.

### Delays

For the whole account, from 0.1 to 3 seconds: **Action delay**, the pause before each automatic action (2 by default), and **Banner duration**, how long a notification stays (3 by default).

## The automation

At each offer of the run, EbonBuilds scores the cards and does the first of these that applies, with the charges of the run:

1. The souvenir of a finished build is taken when it has three stars or more, or when you wish for it, and declined otherwise.
2. An echo locked in your build is taken.
3. An echo you wish for is taken. The priorities of the **Build reset** page come first, then the echoes armed for the hunt, then the other echoes your wished build still needs. The same echo in another rarity counts as long as you miss it. When the offer has two, the other one is frozen first.
4. A card you never want is banished: one your wished build avoids, one on your ban list, one your class cannot take. With the common matrix, an echo that no build of your specialization holds and that has no weight counts as one your class cannot take.
5. The offer is rerolled when no card has more than two stars and one card at most has the family of your role. It never is when a card is frozen or kept from the previous offer, nor on an offer bought with an orb.
6. A card with one star is banished when no card has more than two.
7. The best card is taken. An echo of the family of your specialization counts for 3 points more. Before that, the second best card is frozen when it has four stars or more: one card per offer, and never on the last one.

At level 10, the first echo sets the specialization of your echoes. EbonBuilds takes the one of your active build, otherwise the one of your talents. Without either, it leaves the choice to you and says so.

If the server refuses the action, EbonBuilds tries the next one. When nothing is left, the offer shows on screen and the choice is yours.

A notification at the top of the screen shows each decision, the cards with their scores, and the charges left. Click it to pass to the next one; it waits while the mouse is over it.

The automation holds back:

- while a hunt is running, and on the offer where it found an echo: these picks are yours;
- at level 10, without an active build and without any talent point;
- when the **Echoes** automation is off; the souvenir is still decided when **Souvenirs** is on, and the echoes of your active wish are still taken when **Wishes** is on.

Without a build, it plays with the default settings above.

### The common matrix

The matrix rates an echo from the builds of your class and specialization that EbonAPI shares between players. A build that holds an echo removed from the game is left out. It averages the builds of each player, then gives more weight to the builds close to the echoes you own in this run. When few builds are known, the score moves toward the average share.

The score is `3 × share of builds that hold the echo × rarity − 5 × share of players who ban it`, where rarity counts 1, 1.5, 2 or 2.5 from common to epic. Bans count from three ban lists up.

## Upgrading an echo

A common echo of your build can become uncommon for 250 orbs, and an uncommon one rare for 500. Only the echoes that exist in several rarities can be upgraded: those that raise a statistic.

1. Point at the echo, in the journal or in the **Hunt for Echoes** window. The last line of its tooltip gives the price, or says that you do not have enough orbs. Without this line, the echo cannot be upgraded.
2. Hold the left button on it until the ring closes. Release before the end and nothing happens.
3. Click the green check mark to pay, or the red cross to cancel.

A click anywhere else, the mouse wheel, Escape or closing the journal cancels too. **No orb is spent before the check mark.** An upgrade is not offered while a hunt or a build reset is running, nor when the better version is already locked or cannot stack any more.

## Hunting an echo

The hunt redraws an offer until one of the echoes you want shows up.

1. **Ctrl+click** each echo you want in the journal. It gets a mark, and the window **Hunt for Echoes** opens. Ctrl+click it again to disarm it. When you have closed the window, Ctrl+click an echo already armed to open it again.
2. In that window, right-click a wanted echo to set its lowest rarity.
3. Set the orbs to spend, and **Orbs per draw** (1 to 100).
4. With no offer on screen, click the echo of your build to replace. The echoes that do not stack are gray and cannot be chosen. To replace one of them, use [the orb of the journal](#filters): it opens the window of ProjectEbonhold.
5. Click **Hunt**. The journal stays open during the whole hunt, and the offers show above it.

Under an offer on screen, three buttons do the same: **Reroll (Orb)** for a single redraw, **Hunt**, and **Rarity sought**.

**The echo it finds is never taken for you.** The hunt stops and the offer opens: pick the card yourself. It also stops when the budget is spent, when you run out of orbs, when you take a card, when the echo taken comes back permanent, and when you click **Stop** or close the window. Draws are at least half a second apart. When the server does not confirm a pick within 8 seconds, the hunt stops and no orb is spent for that draw.

When you close the window while some wanted echoes were not found, EbonBuilds asks whether to deselect them. **Deselect** clears them all. **Keep** leaves them wanted, even after you quit the game: Ctrl+click one of them in the journal to open the window again.

The arrows at the top of the window switch between a compact and a large view.

Point at an echo of the window, wanted, drawn or from your build, to see its rating, from zero to five [stars](#stars).

A hunt does not start, and says why, when:

| Message | What to do |
| --- | --- |
| `No Echo armed. Ctrl+click one in the Echoes journal.` | Arm an echo first. |
| `Choose the Echo to replace in your build.` | Click an echo of your build in the window, or wait for an offer. |
| `Turn Ebonhold's "auto-accept loadout echoes" off before hunting.` | That option would take the cards by itself. |
| `A draw costs %s orbs and you hold %s.` | Lower **Orbs per draw**, or get more orbs. |

## Player builds

On the left, **My builds**, your favorites (the star), your wishes (the lamp), then one line per class. Click a role icon to see that role only. The builds of a class come from the players who run EbonBuilds, received through [sharing](../guides/sharing.md). The best rated ones come first.

Click a build to see its echoes, in the frame next to the list. The column on the right shows its stars, its class and role, its number of echoes and where it comes from. The dial around the class icon has one tick per echo, in the color of its rarity, and the long ticks are the locked echoes: point at a tick to see its echo. Then:

- the star keeps it in your favorites, with its six locked echoes, so that you find it again. It does nothing else: your wishes do not change. The build stays in the list of its class;
- the lamp puts it in your wishes, for a build of your own class. The server gets a wishlist with its echoes, 79 at most. Smoke comes out of the lamp once the server has confirmed, and stays as long as the build is in your wishes. Click again to remove it, after a confirmation. One wish is active at a time, the last one added: the game highlights its echoes when they are offered, and the automation takes the ones it needs first. Right-click a lit lamp to make another wish the active one, or to turn it off;
- **Export** selects its code, shown just above: copy it with Ctrl+C.

The wishes belong to the character and live on the server: a wishlist made, renamed, turned on or removed in the game's Echoes window shows here too. The server does not say which echoes of a wishlist are locked. EbonBuilds knows them when you made the wish from a build, or when a build it holds has the same echoes; otherwise the line shows the name of the wishlist.

To import a build, paste its code under **Paste a build code** and click **Import**. The build shows first; **Save** puts it in your favorites, and **Cancel** goes back to the one you were looking at. The code has the form `EBH1:echoes:CLASS:name`, the one the game's Echoes window copies too. A code with an unknown class, no readable echo or no name is refused, and the message says why. Echoes this server does not know are left out. A code does not say which echoes are locked: an imported build shows none.

## Affixes: level up and extraction

The **Affixes** tab shows the affixes of your gear and the ones you have learned.

- **Worn affixes** shows your character with one tile per equipped slot. Click a slot to select that piece.
- The affix list can be filtered by **Class** (or **My class only**) and by **Category** (Offensive, Defensive, Resource, Utility, Mobility). **Reset filters** clears them, and **Search** finds an affix by name. Point at an affix to read its rank, where you wear or carry it, and the place it was looted most often. An affix you have not learned says how to get it: extract it from a piece of gear that carries it.
- For the affixes it can measure, the tooltip gives the damage dealt or taken it is worth to you, based on your recent fights.

### Level up a worn piece

Select a worn piece: the **Level up** zone shows the tiers above its current one (up to tier 4) as a row of choices.

1. Pick the tier you want. The zone shows the Marks the upgrade costs and how many you hold. When some are missing, it says so, for example `You are missing 2 × Mark`.
2. Click **Upgrade to <tier>** and confirm. The piece keeps its enchantments, gems and affix.
3. The zone then says `Piece upgraded.` and asks the new prices again.

Messages you may see:

| Message | Meaning |
| --- | --- |
| `Select a worn piece to see its level up.` | No slot is selected yet. |
| `Reading the quote...` | The server has not answered with the price yet. |
| `This piece is already at the highest tier.` | Nothing is left to upgrade. |
| `This piece cannot be upgraded. Only legendaries and tier set pieces can be, up to Torment X.` | The server offers no upgrade for this piece. |
| `You are too far from the Enchanted Anvil.` | Walk to the anvil (in Dalaran) and try again. |
| `No reply from the server.` | The server did not answer within 5 seconds. Try again. |
| `The upgrade failed.` | The server refused without a reason. When it gives one, the zone shows that reason instead. |

The zone is only usable at an Enchanted Anvil, or anywhere with the Portable Affix-Anvil. EbonBuilds asks the server for the prices with `EbonAPI.Actions.QueryLegendaryUpgrade` and sends the upgrade with `EbonAPI.Actions.UpgradeLegendary`; the "too far" refusal is the `anvilTooFar` result. See [Actions: collections](../reference/actions-collections.md#querylegendaryupgrade).

### Pieces in your bags

The column on the right lists pieces from your bags. Two icons above it choose which ones, and each icon shows how many pieces it holds:

- **Extract**: the pieces whose affix you can extract, those that teach you something first: an affix you do not know, or a higher rank than the one you know.
- **Engrave**: the pieces that can receive an affix, whether they already carry one or not. They are rare or better, and their type accepts affixes. A piece with another random enchantment is left out.

To extract an affix:

1. Click a piece. A dialog asks `Destroy <item> and learn <affix>?` and shows the cost.
2. Accept: the item is destroyed and you learn its affix. Cancel keeps the item.
3. If the server does not answer within 5 seconds, the column says `No reply from the server.`

To engrave a learned affix:

1. Select the piece: a slot of **Worn affixes**, or a piece of the column with the **Engrave** icon on. The affix list keeps only the categories that piece accepts. Click the piece again to deselect it.
2. Click the affix. A window opens, with the **Engrave** button. If the piece leaves its place in your bags, the window closes.

The window shows the affix **Before** and **After** and its cost. Refusals are shown in words, for example `Only rare or better pieces can be engraved.`, `Affix not learned.`, `Not enough gold.` or `You are too far from the Enchanted Anvil. Move closer, then try again.`. Other pages tell more about the calls: [Actions: collections](../reference/actions-collections.md#extractaffix).

## Affixes and tomes on the world map

The filter menu of the world map gets two switches, **Show Affixes** and **Show Tomes**. Each place shows one icon with the number of affixes or tomes found there; tomes carry a small book. Click the icon to open or close the fan, and point at an icon to read where it drops. A dungeon or raid is shown at its entrance.

- **Affixes** come from the loot recorded by the players who run EbonAPI. The place shown is the one where the affix dropped most often. When several zones have the same chance, the one closest to your character is shown.
- **Tomes** show only the ones your character has not learned and can use. Places and chances come from the server's public database and ship with EbonAPI, so they are the same for everyone from the first login.

A tome can have several places, and each one has its icon. Point at one of them to read them all:

- A tome dropped by a boss or a chest lists every one of them, with its instance and its exact chance.
- A tome dropped by a kind of enemy shows the chance per enemy and the places where players looted it most often. Only the place you point at also names an enemy: the one players looted the tome from most often there, as recorded by the players who run the EbonTomeHunter addon. That record grows by itself; with no enemy recorded, the place stands alone.
- The name of the enemy comes from the game once your character has met it. Until then it is the name recorded by the players, in your language when there is one.
- A tome sold by a vendor shows the vendor and the price.

The map also opens from the lists, on the zone of what you click. The icon then grows and shrinks three times, and the fan opens when the place holds several affixes or tomes.

- **A tome**: left-click it in the catalog of the Echoes window. The click keeps its other use while you pick a permanent Echo, while you edit a wishlist, or on an Echo you own while an orb is armed.
- **An affix**: left-click it in the Affixes tab, with no piece selected. With a piece selected, worn or in your bags, the click opens the engraving.

What you clicked stays on the map until you close it, even when the tome is already learned or its switch is off. In combat, the game does not let an addon open the map; if it is already open, it changes zone.

## What it uses from EbonAPI

EbonBuilds decodes no server message. It is an example of a module built on these services:

- `api:ServerState` for the echoes your character owns, `EbonAPI.State` for the run, the offer and the loadouts;
- `EbonAPI.Actions` for everything it asks the server: picks, loadouts, wishlist, orbs, affixes. See [Actions](../guides/actions.md);
- the [echo profile](../guides/echo-profile.md) and [sharing](../guides/sharing.md) for the builds and ban lists of other players;
- the `CLIENT_ECHO_GESTURE` event of the [echo state](../guides/echo-state.md) for your choices on an offer;
- the echo catalog and the [client data](../guides/client-data.md) for names, classes and colors.

## Saved data

EbonAPI keeps the builds, favorites and settings in its own saved data, `EbonAPIDB`. `EbonAPIEbonBuildsDB` and `EbonAPIEbonBuildsCharDB` only carry the data of an older EbonBuilds: once it has been taken over, EbonBuilds empties them.

The builds shared by the players who still use a previous format are removed from the shared copy at the first login, then ignored as they arrive. Their builds come back once these players update EbonBuilds. A character without any complete build shares nothing.

The builds of other players made before the last overhaul of the server hold echoes that no longer exist. They are removed once at login, with the players who have neither a build nor a ban list left, then ignored as they arrive, and yours are no longer sent. Your own builds and your favorites are kept. See [Echo profile: retired echoes](../guides/echo-profile.md#retired-echoes).

## License

EbonBuilds is a fork of the EbonOrbReroll addon by Sanavesa (MIT). Its current code is licensed under the PolyForm Noncommercial License 1.0.0: see [EbonAPI-EbonBuilds/LICENSE](https://github.com/Siphelis/EbonAPI/blob/main/EbonAPI-EbonBuilds/LICENSE).

## See also

- [Modules for players](index.md) for turning modules on.
- [Echo profile](../guides/echo-profile.md) for what other players learn of your builds.
