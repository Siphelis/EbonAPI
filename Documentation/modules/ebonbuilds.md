# 🔮 EbonBuilds

**Module of EbonAPI** (it has EbonAPI's version) · needs ProjectEbonhold · made for ProjectEbonhold 37

EbonBuilds rates the echoes for the builds you describe, and picks for you at each echo offer of a run: select, banish, reroll or freeze, as your build says, or as the other players' builds say when you have no active build. It also hunts a given echo with your Orbs of Lost Memories, shows your loadouts and those of other players, and turns a build you like into a wishlist in the game.

## Getting started

1. Turn EbonBuilds on in the EbonAPI window, page **Modules**, then reload the interface.
2. Open its window with `/ebb`, `/ebonbuilds` or its minimap button.
3. Click **+ New Build**. **Wizard Mode** walks you through the settings; **Pro Mode** goes straight to the editor.
4. Make it your active build: during a run, the automation follows it while **Automation** is **ON** on its overview. Without an active build, the automation plays all the same, on the community matrix (see below).

## Builds and automation

A build tells EbonBuilds how much each echo is worth to you:

- **Echoes**: a weight per echo;
- **Bonus**: quality and family bonuses;
- **Automation**: the score source (the **Community matrix**, rated from what other players ran and refused, or your **Manual weights**), the thresholds of auto-banish, auto-reroll, reroll guard and auto-freeze, the families protected from banish, and the echoes always banished.

At each offer of the run, the automation scores the cards and acts with the run's charges: it banishes, rerolls, freezes, or picks the best card. A banish or a pick the server refuses brings the offer back on screen: the choice is yours again. Each decision shows in a notification of EbonBuilds, and in the **Logbook** of the build.

The automation needs no build. Without an active build, it plays with the default settings: the **Community matrix** rates the cards, with no weight and the default thresholds. A build with **Automation** **OFF** holds it off, and so does the **Hunt** switch (see below).

Whatever the build, the automation first banishes the echoes that are not for your character: an echo your class cannot take, or, on the community matrix, an echo that no build of your class holds and that your build gives no weight. Once the banishes are spent, it picks among the other cards when it can.

The **Logbook** keeps one session per run. Switching to another live loadout, at any level, closes the session and opens a new one: each loadout has its own echoes and charges. The switch counts neither as a finished run nor as a reset one, and highlighting a wishlist starts no session. Loadouts belong to a character: logging in on another character of the account leaves the session as it is. An offer paid with an orb is left to you (see below), so the Logbook records nothing for it.

The **Community matrix** calculates an inclusion score from builds of your class. It averages each player's builds, then weights them by how closely their echoes match the echoes you own in the current run. When data is sparse, it smooths the score toward the class average, scaled by echo quality. The current matrix score is `3 × inclusion rate − 5 × ban-vote rate`. Ban votes are included only when at least three players have supplied a ban list. The automation uses this score when the matrix is selected.

Echo stars rank matrix scores for playable echoes that appear in class builds, divided into five equal percentile bands. A ban-vote rate of at least 50% gives an echo zero stars. Otherwise, an echo for your specialization or reserved to your class and the family of your specialization role gets five stars. Build stars rank the average matrix score of the build's echoes against the builds included for that class.

EbonBuilds reads the classes of an echo as the game does: an echo the game opens to no class gets no rating, and it is left out of the echo list of each class and of the echoes a build still misses.

What the automation never does:

- **It never touches an offer paid with an orb.** When an orb opens an offer, the game's own window shows, with the **Hunt** panel under it.
- **It never draws on a souvenir step.** When a draw opens on the souvenir of a finished build (a card marked as guaranteed), the choice is left to you. Turn on **Keep the souvenir** in the build's settings (off by default) to have the automation take the souvenir. It never clicks **Draw** in its place, which would lose the souvenir.

### The Hunt switch

A switch named **Hunt** sits at the top right of the game's Echoes journal. While it is on, the automation is held off on every draw: every pick is yours. It hides itself on the journal's Mounts and Tree tabs.

## Hunting an echo

The hunt redraws an orb offer until one of the echoes you want shows up.

1. In the game's Echoes journal, **Alt+click** each echo you want: it is armed for the hunt, and a gold glow marks it at once. Alt+click it again to disarm it. (Ctrl+click stays the game's own, to refuse an echo in a wishlist.) The glow follows the journal as it scrolls, as its echoes change and as you switch tabs; after a search or a filter, it catches up within a tenth of a second of the journal's own update.
2. When an orb offer is on screen, the **Hunt** panel shows under the cards: choose **Orbs to spend** (1 to 10) and, with **Rarity sought**, the lowest rarity that counts for each armed echo.
3. Click **Hunt (n)**. Each redraw costs **1 orb**, through the game's own reroll, at most one every half second.

The hunt stops when an armed echo is dealt (it is never picked for you: it is yours to take), when the budget is spent, when you run out of orbs, when the offer is settled, or when you click **Stop**. If the server does not answer a redraw within 2 seconds, EbonBuilds asks for your orb count again and retries once, then stops.

The hunt is refused on a souvenir step: keep the souvenir or draw first. The panel stays hidden on a server whose orbs cannot redraw an offer. The **Reroll (Orb)** button of older versions is gone: the game's own **Use Orbs** button does the same.

## Your loadouts and other players' builds

- **Saved Builds** lists your live loadouts on the server. You never need to open the game's Echoes window for them: when the list has not come yet, after a `/reload`, the tab asks the server for it. A loadout stands for its memory together with its permanent echoes: 60 echoes or more, not only the 3 to 6 permanent ones. Wishlists are not listed.
- **Player Builds** lists the builds other players run, received through EbonAPI. **Reload** asks the players online. Each player's builds are one shared text (key `p_` and a short fingerprint of the player, format `3`) that carries the loadouts; see [Sharing](../guides/sharing.md). The player's **ban lists** travel apart, in the echo profile of EbonAPI (`Y` message); see [Echo profile](../guides/echo-profile.md). As soon as one of your builds holds a class echo, a player who runs an older EbonBuilds cannot read any of your builds; they get them all once they update.
- **Add to my wishlist**, on the sheet of another player's build of your class, creates a wishlist in the game with that build's echoes. It goes through the game's own wishlist function, and the game itself confirms with `Build saved.`. Every echo is sent as wanted. A wishlist holds at most 115 echoes: when the build has more, the permanent echoes go first, then the rarest, and a warning on screen says how many were left out.

## Affixes: level up and extraction

The **Affixes** tab of the EbonBuilds window shows the affixes of your gear and the ones you have learned.

- **Worn affixes** shows your character with one tile per equipped slot. Click a slot to select that piece.
- The affix list shows `n / m learned`. Filter it by **Class** (or **My class only**), **Category** (Offensive, Defensive, Resource, Utility, Mobility), **State** (All, Learned, Not learned) and **Where** (Equipped, In bags, Learned). **Reset filters** clears them, and **Search** finds an affix by name. An affix you have not learned says how to get it: extract it from a piece of gear that carries it.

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
| `No Mark for this upgrade.` | The server offers no upgrade for this piece. |
| `You are too far from the Enchanted Anvil.` | Walk to the anvil (in Dalaran) and try again. |
| `No reply from the server.` | The server did not answer within 5 seconds. Try again. |
| `The upgrade failed.` | The server refused without a reason. When it gives one, the zone shows that reason instead. |

The zone is only usable at an Enchanted Anvil, or anywhere with the Portable Affix-Anvil. EbonBuilds asks the server for the prices with `EbonAPI.Actions.QueryLegendaryUpgrade` and sends the upgrade with `EbonAPI.Actions.UpgradeLegendary`; the "too far" refusal is the `anvilTooFar` result. See [Actions: collections](../reference/actions-collections.md#querylegendaryupgrade).

### Extraction column

The **Extraction** column lists the pieces in your bags whose affix you can learn.

1. Click a piece. A dialog asks `Destroy <item> and learn <affix>?` and shows the cost.
2. Accept: the item is destroyed and you learn its affix. Cancel keeps the item.
3. If the server does not answer within 5 seconds, the column says `No reply from the server.`

You can then engrave a learned affix on a worn piece with **Engrave**, which shows the affix **Before** and **After** and its cost. Refusals are shown in words, for example `Only rare or better pieces can be engraved.`, `Affix not learned.`, `Not enough gold.` or `You are too far from the Enchanted Anvil. Move closer, then try again.`. Other pages tell more about the calls: [Actions: collections](../reference/actions-collections.md#extractaffix).

## Affixes and tomes on the world map

The filter menu of the world map gets two switches, **Show Affixes** and **Show Tomes**. Each place shows one icon with the number of affixes or tomes found there; tomes carry a small book. Click the icon to open or close the fan, and point at an icon to read where it drops. A dungeon or raid is shown at its entrance.

- **Affixes** come from the loot recorded by the players who run EbonAPI. The place shown is the one where the affix dropped most often. When several zones have the same chance, the one closest to your character is shown.
- **Tomes** show only the ones your character has not learned and can use. The source is the boss named by the game's dungeon journal. Otherwise it is the creature, or failing that the zone, where players most often looted the tome, as shared by the EbonTomeHunter addon. EbonBuilds only reads that data.

The map also opens from the lists, on the zone of what you click. The icon then grows and shrinks three times, and the fan opens when the place holds several affixes or tomes.

- **A tome**: left-click it in the catalog of the Echoes window. The click keeps its other use while you pick a permanent Echo, while you edit a wishlist, or on an Echo you own while an orb is armed.
- **An affix**: left-click it in the Affixes tab, with no equipment slot selected. With a slot selected, the click opens the engraving.

What you clicked stays on the map until you close it, even when the tome is already learned or its switch is off. In combat, the game does not let an addon open the map; if it is already open, it changes zone.

## Import and export

**Export** gives a text for one build; **Import** reads it back, and also reads an `EBH1` composition copied from the game's Echoes window.

## What it reads from EbonAPI

EbonBuilds decodes nothing itself. Of the server messages it uses one decoder, the echoes you own (SS 18): `api:ServerState(18)` for the table, `api:SubscribeServer(18, fn)` to follow the number of permanent slots. Everything else comes through EbonAPI's own services: `EbonAPI.State` (the builds and their echoes), `EbonAPI.Actions` (the wishlist) and `EbonAPI.Ebonhold` (the client's functions). It never names an opcode of the loadout messages. The opcodes it relies on are named as ProjectEbonhold names them, such as `SEND_PERK_LOADOUT_RESULT` and `SEND_PLAYER_PERK_GRANTED`; see the [opcode catalogue](../reference/opcodes.md) and the [decoders guide](../guides/decoders.md).

## Settings

In the EbonAPI window, tab **EbonBuilds** under **Addons**, or the gear of EbonBuilds' window: **Action delay** (the pause before each automatic action; very low values may make the automation misbehave) and **Toast duration** (how long its notifications stay). EbonBuilds keeps notifications of its own: they queue up, pause while the mouse is over them, and the line of a running hunt updates in place.

## Commands

| Command | Does |
| --- | --- |
| `/ebb`, `/ebonbuilds` | opens or closes the window |
| `/ebb help` | reminds the command |

## Saved data

`EbonBuildsDB` (builds, settings, sessions) and `EbonBuildsCharDB`. The names of echoes written with a typographic apostrophe are now read with the plain one: the weights you set under the old names get a copy under the new ones, and the old keys are kept.

## Known limits

- The place of the **Hunt** switch in the Echoes journal and of the **Hunt** panel under the cards is to be checked in the game against the journal's search box and filter menu.
- Two rules of the server are not confirmed: when it drops a redraw sent too fast, the hunt retries once then stops; and whether a souvenir step can come from a draw paid with an orb.
- A pick that ProjectEbonhold makes by its own automatic accept is counted when the server confirms the echoes, not at once.
- A wishlist sent from a build sheet never marks an echo as refused: a shared build has no refused list.
- A shared text in the previous format (`2`) is not read: it is counted as a rejected profile (`SYNC.PROFILE_REJECTED`, reason `format`) until its player updates EbonBuilds.

## License

EbonBuilds is a fork of the EbonOrbReroll addon by Sanavesa (MIT). Its current code is licensed under the PolyForm Noncommercial License 1.0.0: see [EbonBuilds/LICENSE](https://github.com/Siphelis/EbonAPI/blob/main/EbonBuilds/LICENSE).

## See also

- [Modules for players](index.md) for turning modules on.
- [Echo profile](../guides/echo-profile.md) for what other players learn of your builds.
