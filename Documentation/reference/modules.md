# Modules

The tables of `EbonAPI` an addon may use directly. Everything else under `EbonAPI` is internal and may change in any version.

## The EbonAPI modules

A module is an addon in a folder `EbonAPI-<Name>` whose `.toc` has `## X-EbonAPI-Module: 1`. It ships with EbonAPI and has no version of its own: its version is EbonAPI's. Guide: [Modules](../guides/modules.md).

| Folder | Name (`X-EbonAPI-Name`) | Does |
| --- | --- | --- |
| `EbonAPI-ActionBars` | `ActionBars` | up to ten action bars of twelve buttons, placed where you want and bound to your own keys |
| `EbonAPI-AutoCallboard` | `AutoCallboard` | takes and claims the contracts the player wants on the Hero's Call Board; saves and switches between several selections |
| `EbonAPI-EbonBuilds` | `EbonBuilds` | the builds window |
| `EbonAPI-EbonRoad` | `ACB-EbonRoad` | the fastest way to the target of AutoCallboard's arrow on the ground, and its drawing; needs AutoCallboard |
| `EbonAPI-EbonSpecs` | `EbonSpecs` | the talent trees and the glyphs of other players in the talent window, and links of the website's talent calculator |
| `EbonAPI-EbonVault` | `EbonVault` | the windows of the bags, the bank, the Extended Bank, the Warband Bank and the guild bank |
| `EbonAPI-MerchantTabs` | `MerchantTabs` | the merchants with several menus, in one window with tabs |
| `EbonAPI-SkilltreeAutoload` | `SkillTreeAutoLoad` | saves and restores Skill Tree configurations |
| `EbonAPI-Toolbelt` | `Toolbelt` | the Toolbelt |

The name is what the module gives to `EbonAPI:NewAddon`. When the `.toc` has no `X-EbonAPI-Name`, the folder name is used. The skin addons (`EbonAPI-Skin-*`) are not modules.

Whether a module is on or off is the game's state: the one of the addon list. EbonAPI keeps no switch of its own. Turn a module on or off there, on the **Addons** page of the EbonAPI window, or with the calls below; the change applies at the next reload.

| Call | Returns |
| --- | --- |
| `EbonAPI:Modules()` | a list with one table per module, sorted by folder name: `{ name, title, version, enabled, loaded, reason }`. `reason` is `nil` when the module is loaded, else `"off"`, `"legacy"`, `"error"`, `"not_loaded"` or the reason the game gave |
| `EbonAPI:IsModuleEnabled(name)` | `true` when the game has the module on; `false` when it is off or `name` is not a module folder |
| `EbonAPI:SetModuleEnabled(name, enabled)` | `changed`: `true` when the state changed, `false` when it was already so; `false, "unknown_module"` for a name that is not a module folder |

A module that fails to load raises the problem `MODULE.LOAD_FAILED`; a module whose old standalone addon is still installed raises `MODULE.LEGACY_ADDON`. Both show on the Problems page.

## `EbonAPI.State`

Also returned by `api:State()`. Guide: [Server](../guides/server.md).

| Function | Returns |
| --- | --- |
| `State.GetRun()` | the run table, or a table EbonAPI fills from ProjectEbonhold's published run data while no message arrived, with the derived `countCan...` and `remaining...` fields added, or `nil`. In a table read from a message, `fieldCount` holds the number of fields received; the published table has none |
| `State.GetAsh()` | the ash table (`spendable`, `committed`, `source`, `at`), or `nil` |
| `State.GetPools()` | a copy of the pools `{ shard, essence, artisan }`, each `{ spendable, banked }`, or `nil` until a long message (3 or 15) has arrived |
| `State.GetMultiplier()` | the multiplier, `0` by default |
| `State.GetBuilds()` | the builds table, or `nil` |
| `State.GetLoadout()` | the loadout table, or `nil` |
| `State.RunAshes()` | `soulPoints, soulPointsMax` as integers, or `nil` |
| `State.BuildEchoes(build)` | the echoes column of one build entry, a list of `{ spellId, stacks, locked }`; `nil` when `build` is not a table |
| `State.sortedBuilds()` | every entry as a list by slot; an empty list while no build list was received |
| `State.activeBuild()` | `build, slot` of the active live loadout; `nil, slot` when that slot holds no build yet (the slot is known from the first active build message, before any build list); `nil` when no slot is known |
| `State.GetCallboard()` | the last Hero's Call Board (`quests`, `byId`, `byCategory`, `claimable`, the header fields, `receivedAt`, `fields`, `skipped`), or `nil` before the first board message, while the server keeps the board off, and while the last board it sent is not recognized. It is the table the state holds: do not change it |
| `State.CallboardEnabled()` | `nil` before the first board message, `false` once the server turned the board off, `true` while it sends one, recognized or not |
| `State.CallboardProblem()` | what EbonAPI did not recognize in the last board the server sent, in English, such as `contract 3: field 17 is not a title`; `nil` when it was read. See [Server: the form EbonAPI reads](../guides/server.md#the-form-ebonapi-reads) |
| `State.CallboardResets(now)` | `daily, weekly`, the seconds left before each reset counted from the board's reception, never below `0`; `now` defaults to `GetTime()`; `nil` without a board |
| `State.CallboardCategories()` | the categories of the board in the order of ProjectEbonhold's tabs, a new list of `{ id, name, icon, hideEmpty }` at each call: read from ProjectEbonhold's `Callboard.CATEGORIES` when it has the board and that list holds a category, else EbonAPI's copy of that list, Open World (`3`), Dungeons (`1`), Raids (`2`), Profession (`4`), Other (`6`), Torment (`7`), then the categories of an event, Frostveil (`8`) and Special Event (`9`). `hideEmpty` is `true` when ProjectEbonhold shows the tab only while it holds a contract. See [Server: Call Board](../guides/server.md#call-board) |
| `State.CallboardZone(contract)` | the zone a contract's objectives end with, `"... in <zone>."`, read as ProjectEbonhold reads it; `contract` is a contract of the board or its objectives text; `nil` when they name no zone |
| `State.parseCallboard(body, now)` | the board a body of opcode 1240 holds, in the form of the current server (28 fields per contract), `receivedAt = now` or `0`; `nil` for an empty body or a value that is not a text; `nil, problem` for a board EbonAPI does not recognize. Changes no state |
| `State.parseCallboardResult(body)` | the result a body of opcode 1241 holds, or `nil` when it is not an answer EbonAPI recognizes: `OK` or `FAIL`, then `accept` or `claim`, then the fields of the current server. Changes no state |
| `State.WatchEchoes()` | arms the four events `SERVER_OFFER`, `SERVER_PERKS`, `SERVER_ORBS` and `SERVER_CATALOG`; returns `true`. See [Echo state](../guides/echo-state.md) |
| `State.GetOffer()` | a copy of the echo offer on screen (SS 16), or `nil` |
| `State.GetOwned()` | `{ maxSlots, perks }`, the echoes you own (SS 18), or `nil` |
| `State.GetLocked()` | `{ maxSlots, perks }`, the locked echoes (SS 18), or `nil` |
| `State.GetPending()` | the pending reroll count of the offer, or `nil` |
| `State.GetOrbs()` | a copy of the orb charges (SS 1220), or `nil` |
| `State.GetCatalog()` | a copy of the echo catalogue (SS 530), or `nil` |
| `State.GetPendingPick()` | the spell id of the echo you asked to pick and the server has not answered yet, or `nil`. See [Echo state](../guides/echo-state.md) |
| `State.GetActiveWishlist()` | the wishlist highlighted in the game (`design` of the build list): `{ slot, name, echoes }`, each echo `{ spellId, stacks, avoid }` (`avoid` is `true` for a refused echo); `nil` when none is highlighted |
| `State.GetWishlists()` | every wishlist of the character, by slot, each as in `State.GetActiveWishlist()`; an empty list when there is none or no build list was received |
| `State.GetAutoAcceptLoadoutEchoes()` | `true` or `false` as ProjectEbonhold's option says, `nil` without the option service |
| `State.HasServer()` | `true` once ProjectEbonhold is present or a message was received |
| `State.snapshot(name)` | a deep copy of `"run"`, `"ash"`, `"pools"`, `"builds"` or `"loadout"`; `nil` when that state is empty and for any other name (the Call Board is not in it: use `State.GetCallboard()`) |
| `State.RUN_FIELDS` | the list of the 21 run field names, in the order the server sends them; a message needs at least `State.RUN_FIELDS_REQUIRED` (14) of them |
| `State.MAX_ASH` | the largest ash amount the server can send, as a string: `"18446744073709551615"` |
| `State.CALLBOARD_STATE` | the states of a contract, as ProjectEbonhold names them: `{ AVAILABLE = 0, ACCEPTED = 1, COMPLETE = 2, EXHAUSTED = 3 }` |
| `State.CALLBOARD_CADENCE` | how often a contract comes back: `{ DAILY = 0, WEEKLY = 1, ONCE = 2 }`; once is once per account |
| `State.IsEchoDiscoveryReceived()` | `true` once the discovered-echo catalogue (`SEND_ECHO_DISCOVERY`) has been received, else `false`; never `nil` |
| `State.GetEchoDiscovery(spellId)` | `{ discovered, count, enabled }` for one echo, or `nil` while the catalogue has not been received. `discovered` is `true` when the echo is in the catalogue, `count` is its count (`0` when absent), `enabled` is `false` only when the echo is disabled. Each call returns a new table |

## `EbonAPI.Ebonhold`

Also returned by `api:Ebonhold()`. Every accessor and its result is listed in the [ProjectEbonhold guide](../guides/ebonhold.md#accessors). The ones added or changed in 2.3.0:

| Function | Returns |
| --- | --- |
| `Ebonhold.Service(name)` | any entry of the `ProjectEbonhold` table that is a table, by its own name (`"Callboard"`, `"ToolbeltService"`, `"PerkService"`...), or `nil` |
| `Ebonhold.Frame(name)` | any frame of ProjectEbonhold by its global name, or `nil` until ProjectEbonhold creates it |
| `Ebonhold.CurrentHardmodeTier()` | the player's Torment tier as ProjectEbonhold holds it; `nil` without ProjectEbonhold |
| `Ebonhold.EffectiveHardmodeTier()` | the tier of the content the player stands in: the instance's when it has its own, else `CurrentHardmodeTier()` |

New in the next version (see [Changes](changes.md)): `Ebonhold.Callboard()` and `Ebonhold.CallboardUI()`, the Hero's Call Board service and its window logic, or `nil`.

The skin's dress of that window has no table an addon uses: `EbonAPI.Dress` is internal. Ask `EbonAPI:BoardDress()`, `EbonAPI:BoardRowInset(row, inset)` and `EbonAPI:BoardHeaderInset(header, inset)`, or the same methods on the handle, listed in [Handle: Skins](handle.md#skins); a tab of your own on the board is `api:BoardTab(fields)`, on the handle only.

`Objectives()` and `ObjectivesUI()` are obsolete and return `nil` when ProjectEbonhold has no Objectives Board.

## `EbonAPI.Profile`

Reads and writes the compact texts of the echo profile events, and converts classes. Guide: [Echo profile](../guides/echo-profile.md#decoding).

| Function | Returns |
| --- | --- |
| `Profile.DecodeBuild(echoes)` | `ids, stacks, count`: the list of spell ids, the list of their stack counts (same order) and the number of echoes; `nil` when the text is not a valid compact build |
| `Profile.EncodeEchoes(raw)` | the compact text of a build, made from a `<spellId>.<stacks>,...` text (a flag after the stacks is ignored), and how many echoes it holds |
| `Profile.DecodeLocked(locked)` | the list of locked spell ids and their number, or `nil` when the text is not valid |
| `Profile.IsComplete(echoes, locked)` | `true` for a complete build: `Profile.BUILD_STACKS` (85) stacks, `Profile.BUILD_LOCKED` (6) locked echoes and no retired echo; `false` otherwise or when a text is not valid. Only such builds are sent on the channel |
| `Profile.IsRetired(echoes)` | `true` when the build holds an echo the server withdrew at its last overhaul, the number `Profile.ERA`; `false` otherwise or when the text is not valid. See [Echo profile](../guides/echo-profile.md#retired-echoes) |
| `Profile.EncodeLocked(ids)` | the compact text of locked echoes, and how many it holds |
| `Profile.DecodeBans(lists)` | a list of lists of spell ids, or `nil` when the text is not valid |
| `Profile.EncodeBans(lists)` | the compact text of ban lists, and how many lists it kept |
| `Profile.SetBans(addon, lists)` | stores your ban lists (a table of lists of echo ids) for the player's class and sends them; `true` when done, `false` while the class is unknown. It raises an error when `lists` is not a table, or one list is not: `EbonAPI: MyAddon: SetProfileBans expects a table of lists, got string`. `addon` is the name shown in that message |
| `Profile.Signature(text)` | the `hash` of a text: the same text always gives the same `hash` |
| `Profile.ClassToken(index)` | the WoW class token for 1 to 10, `nil` otherwise |
| `Profile.ClassIndex(token)` | 1 to 10 for a WoW class token, `nil` for an unknown one |
| `Profile.PlayerClass()` | the player's class index, or `nil` when it is unknown |

A compact text uses the letters `0-9 A-Z a-z - _`. It holds echoes with a spell id from 200000 to 16977215, class echoes included. In a build, each echo takes five letters: four for the spell id, then one for the stacks (0 to 63). In a locked or ban list, each id takes four letters. The encoder sorts the echoes, leaves out an id outside 200000 to 16977215, and caps stacks at 63. A ban text joins its lists with `;`. A decoder returns `nil` for a text that is not made of whole echoes (a length that is not a multiple of 5, or of 4 for a list) or that holds a letter outside the alphabet.

A build holds at most 150 echoes, a locked list at most 150 ids, and a ban set at most 20 lists of at most 150 ids within 3600 letters; the extra ones are left out. See [Echo profile](../guides/echo-profile.md#compact-texts).

## `EbonAPI.Format`

Text formatting, in the shared language where it matters.

| Function | Example | Result |
| --- | --- | --- |
| `Format.number(value)` | `Format.number(1234567)` | `1 234 567`, rounded to a whole number |
| `Format.compact(value)` | `Format.compact(12345)` | `12.3k`; `1.23M` from a million, `1.23G` from a billion, the unit being chosen after rounding (`Format.compact(999999)` is `1.00M`); below 10000 the number as `Format.number` writes it, such as `5 000`; a negative value keeps a leading `-` |
| `Format.short(value)` | `Format.short(193730184)` | `194M`; three digits at most before the unit: `12.3k`, `194k`, `1.94M`, `19.4M`; below 10000 the number as `Format.number` writes it; a negative value keeps a leading `-` |
| `Format.percent(value)` | `Format.percent(12.34)` | `12.3%` |
| `Format.pair(current, maximum)` | `Format.pair(150, 300)` | `150 / 300`, each number as `Format.compact` writes it |
| `Format.rate(value)` | `Format.rate(12345)` | `12.3k/h`, the `/h` in the shared language |
| `Format.bytes(value)` | `Format.bytes(2048)` | `2 KB`; `1.00 MB` from a megabyte |
| `Format.boolean(value)` | `Format.boolean(true)` | `yes`, in the shared language |
| `Format.money(copper)` | `Format.money(12345)` | `1g 23s 45c`; the gold part only above 0, grouped by thousands like `Format.number` (`Format.money(123456789)` is `12 345g 67s 89c`), the silver part from 1 silver or 1 gold, the copper part always; a negative amount gets a leading `-` |
| `Format.moneyRich(copper)` | `Format.moneyRich(12345)` | the same layout with the game's coin colors on the units (gold, silver, copper; they do not follow the skin); the gold amount is grouped by thousands like `Format.number`, such as `12 345g`; a negative amount gets a leading `-` |
| `Format.duration(seconds)` | `Format.duration(3725)` | `1h 2m`; `2m 5s` under an hour; `45s` under a minute; `3d 11h` from 24 hours on |
| `Format.seconds(value)` | `Format.seconds(30)` | `30s` |
| `Format.secondsRemaining(untilTime)` | `Format.secondsRemaining(GetTime() + 10)` | the text `10s`: `Format.duration` of the seconds left, rounded up; `0s` when `untilTime` is `nil` or already past |
| `Format.list(values, separator?)` | `Format.list({ "a", "b" })` | `a, b`; `separator` defaults to `", "` |

A value that is not a number, or is infinite, counts as `0`: no `Format` function raises an error. A result that rounds to zero never gets a minus sign. The units of `Format.duration` and `Format.seconds` follow the shared language.

## `EbonAPI.Lib`

Small helpers EbonAPI uses itself, open to your addon. The others in `EbonAPI.Lib` are internal.

| Function | Does |
| --- | --- |
| `Lib.safeCall(fn, a, b, c)` | calls `fn` with up to three arguments, reports an error instead of raising it, returns `true` on success and `false` after an error |
| `Lib.safeGet(fn, a, b)` | the same with up to two arguments, returns the first result or `nil` after an error |
| `Lib.report(err)` | sends an error to the game's error display; never to the chat |
| `Lib.upper(text)` | in capitals, accented letters included: `"élan"` gives `"ÉLAN"` |
| `Lib.icon(value)` | `Interface\Icons\` + the name for an icon name, the path unchanged for a path, `nil` for an empty value |
| `Lib.num(value, fallback)` | the value as a finite number, or the fallback, or `0` |
| `Lib.int(value, fallback)` | the same, rounded down |
| `Lib.bool(value)` | `true` or `false` |
| `Lib.copper(value)` | a non-negative integer copper amount, or `0` |
| `Lib.count(t)` | the number of keys in a table |
| `Lib.isEmpty(t)` | `true` for a table without keys |
| `Lib.copyShallow(source, target?)` | copies the keys of `source` into `target` |
| `Lib.copyDeep(source)` | a deep copy, cycles included |
| `Lib.applyDefaults(target, defaults)` | fills the missing keys of `target`, recursively, and returns `target` |
| `Lib.indexOf(list, value)` | the index of a value in a list, or `nil` |
| `Lib.removeValue(list, value)` | removes the first occurrence, returns `true` when found |
| `Lib.keys(t, into?)` | appends the keys of `t` to `into` (a new list if omitted) and returns it, in no set order |
| `Lib.sortedKeys(t)` | the keys of a table as a list: number keys first in increasing order, then the other keys sorted as text |
| `Lib.trim(text)` | without leading and trailing spaces |
| `Lib.split(text, separator, into)` | splits at each `separator` (plain text, not a pattern) into the list `into`, which it empties first; returns `into, count`; empty parts are kept |
| `Lib.stripColor(text)` | without WoW color codes |
| `Lib.colorize(color, text)` | wrapped in a WoW color code |
| `Lib.cutUtf8(text, start, budget)` | where a piece of at most `budget` bytes starting at `start` must end, never inside a character: the position of its last byte; a character wider than `budget` is kept whole |
| `Lib.splitUtf8(text, budget, into)` | fills the list `into` with pieces of at most `budget` bytes, never inside a character (a character wider than `budget` gets a part of its own); returns `into, count` |

## Opcodes

`EbonAPI.SS` and `EbonAPI.CS` map opcode names to numbers; see the [Server guide](../guides/server.md#opcodes). Each opcode is there under ProjectEbonhold's own name (`SEND_CALLBOARD_DATA`, `REQUEST_CALLBOARD_ACCEPT`), the same name without `SEND_` or `REQUEST_` (`CALLBOARD_DATA`, `CALLBOARD_ACCEPT`), and the older names EbonAPI gave (`BUILD_LIST`, `REFRESH_BUILDS`, `ORB_FORGET`...). The opcodes the server no longer sends (30, 101, 102) keep their names.

| Function | Does |
| --- | --- |
| `EbonAPI.Opcodes.describe(opcode)` | `SEND_PLAYER_RUN_DATA (13)` for a known number, under ProjectEbonhold's name, and `opcode 999` for an unknown one |
| `EbonAPI.Opcodes.list()` | both tables as text, one line per opcode |
| `EbonAPI.Opcodes.sync()` | completes the tables with `ProjectEbonhold.SS` and `ProjectEbonhold.CS`, which win. EbonAPI calls it at `PLAYER_LOGIN`; `EbonAPI.SS` and `EbonAPI.CS` stay the same tables |

## `EbonAPI.Decoders`

The registry of the server-message decoders; see the [decoders guide](../guides/decoders.md) and the [catalogue](decoders.md).

| Function | Does |
| --- | --- |
| `Decoders.subscribe(opcode, fn)` | what `api:SubscribeServer` calls; `fn(value, opcode, body)` for each decoded message |
| `Decoders.unsubscribe(opcode, fn)` | removes a function |
| `Decoders.get(opcode)` | the decoded last message of a `state` opcode, and its raw body; `nil` otherwise |
| `Decoders.has(opcode)` | `true` when the opcode has a decoder |
| `Decoders.register(opcode, spec)` | adds a decoder; `false` when the opcode has one already |

## `EbonAPI.Tip`

The one service that opens tooltips. An element declares what fills its tooltip and a short key that says what the tooltip describes; the service fills the tooltip again only when the key changes, every 0.2 s at most while the pointer stays on the element.

| Call | Effect |
| --- | --- |
| `Tip.bind(element, def)` | hooks `OnEnter` and `OnLeave` of `element` once and stores `def`; returns `element` |
| `Tip.show(element, def)` | opens the tooltip now (`def` defaults to the bound one) |
| `Tip.hide(element)` | closes it; without `element`, closes whatever is open |
| `Tip.refresh(element)` | checks the key now and redraws if it changed, when `element` is the one under the pointer |
| `Tip.skin()` | applies the skin colours to `GameTooltip`, when the `widgets.tooltip.skinned` option is on; done at each fill |

`def` fields:

| Field | Effect |
| --- | --- |
| `key` | `function(element)` returning a short text or number that identifies what the tooltip describes; omitted, the tooltip is filled once |
| `fill` | `function(element, tooltip)` adds the lines to `GameTooltip`, which is placed again before each call; returning `false` closes the tooltip. With a `card`, `fill(element)` returns the data for `card:Show(element, data)`, and `nil` or `false` hides the card |
| `anchor` | an anchor name or `function(element)` returning one; the `widgets.tooltip.anchor` option by default |
| `gap` | pixels between the element and the tooltip; used only when the anchor is `ANCHOR_LEFT` or `ANCHOR_RIGHT` |
| `card` | an object with `Show(element, data)`, `Hide()` and `IsShown()`, such as a `tipcard`, used instead of `GameTooltip`; same key and rhythm |

**The key.** `key` is called on every check and compared with the previous one by `~=`. The tooltip is filled again only when the value changes, so it must be cheap and must change whenever what `fill` shows would change. Everything `fill` reads must be part of `key`. A key left out of `def` is never "changed": the tooltip is filled once, when the pointer enters.

**An empty key.** When `key` returns `nil`, `false` or `""`, the tooltip is closed. It opens again, filled, at the next check that gets a non-empty key while the element is still shown.

**Rhythm.** While the pointer stays on the element, the key is checked every 0.2 s (`TOOLTIP_UPDATE_TIME` when the client defines it). The shared clock runs only while it is needed: a `card` is open, the key is empty, the last fill left the tooltip hidden, or the element has an `UpdateTooltip` of its own (that one is kept and the clock polls instead). Otherwise the service sets `element.UpdateTooltip` and the client's own tooltip update drives the check. `Tip.hide` stops the clock. An open tooltip whose element is no longer visible is closed at the next check.

## `EbonAPI.BagPieces`

The pieces of ProjectEbonhold's bag window, for an addon that draws its own bags. EbonAPI uses ProjectEbonhold's own frames, pictures and animation; nothing is copied. When that bag window is not there, `Available()` returns `false` and the other calls return `nil`. Call them after the login. In a Kit window, use the window field `portrait` and the element [medal](elements.md#medal) instead of `Portrait` and `Medal`.

| Call | Returns |
| --- | --- |
| `BagPieces.Available()` | `true` when the pieces can be used |
| `BagPieces.Portrait(parent)` | the player's round portrait, which opens the character window; `portrait:SetSpot(corner, x, y, size)` puts its centre at `x`, `y` from a corner of `parent` |
| `BagPieces.Medal(parent)` | one round bag button without any script; `medal:Dress(icon, count, lit, alpha, r, g, b)` draws it and `medal:Press(down)` draws it pressed in |
| `BagPieces.Column(parent, spec)` | the column of bag buttons with its cascade animation, hidden at first |
| `BagPieces.PITCH`, `BagPieces.VEILED` | the height of one button of the column with its gap (36), and the opacity of a button whose bag is hidden (0.45) |

`spec` of a column:

| Field | Effect |
| --- | --- |
| `hidden` | `function(bag)` returning `true` when the slots of that bag are hidden |
| `onToggle` | `function(bag)`, called when the player clicks a bag: show or hide its slots, then call `column:Refresh()` |
| `onHover` | `function(bag)`, called when the mouse is on a bag button, and with `nil` when it leaves |
| `onClosed` | `function()`, called at the end of the closing animation |
| `dress`, `wire` | for bags the game does not know, such as those of an extended bank: `wire(medal)` sets the scripts of a new medal once, and `dress(medal, id)` draws it at each refresh. Without them, the column holds the game's own bag buttons |

| Method | Effect |
| --- | --- |
| `column:Fill(ids)` | the bags to show, in order; `medal.bagId` holds the id of each button |
| `column:Refresh()` | draws every button again |
| `column:SetLight(test)` | lights only the bags for which `test(bag)` is `true`, for a search; `nil` goes back to the usual light |
| `column:Place(height)` | places the buttons in a column, then in more columns when `height` is too small for all of them; returns the width and the height used |
| `column:Span(height)` | the width `Place(height)` would use |
| `column:Slide(open)` | plays the animation that opens (`true`) or closes the column; it is skipped when the player turned the animations off |
| `column:Closing()` | `true` while the closing animation plays |

## `EbonAPI.EditMode`

Puts a frame of yours in ProjectEbonhold's Edit Mode: a box to drag, a settings dialog, a place kept with the game's own layout. It works on both interfaces of ProjectEbonhold; on the old one the box can be dragged, but the server opens no settings dialog. Without the server's interface, the frame still keeps its place, without a box. Call it after the login, out of combat.

| Call | Does |
| --- | --- |
| `EditMode.Add(name, spec)` | adds the frame and returns its box. `name` is the key of the saved place: never change it |
| `EditMode.Fit(name, frame?)` | call it when the size or the scale of the frame changed; with `frame`, the box now holds that frame instead |
| `EditMode.Keep(name)` | the frame was moved outside Edit Mode: the box joins it and the place is saved |
| `EditMode.Sync()` | what `shown` answers changed, or a frame was added or removed: Edit Mode shows it at once |
| `EditMode.Remove(name)` | takes the frame out and forgets its place |
| `EditMode.Slider(row)` | makes a slider row; `row.set` gets a value rounded to `row.step`, between `row.min` and `row.max` |
| `EditMode.IsActive()` | `true` while Edit Mode is open; the event `EDIT_MODE` says when it changes |
| `EditMode.Panel()` | the panel of Edit Mode, `nil` before its first opening |

`spec` holds `frame`, `title` (a function), `settings` (the rows of the dialog, in ProjectEbonhold's own form: `type`, `key`, `label`, `get`, `set`, `hidden`, and `items` for a dropdown), and optionally `shown` (a function: `false` hides the box) and `place` (`function(box)`, sets the default point). Without `place`, a frame added for the first time keeps the place it has. The place is shared by the characters of the account.

A Kit window added here keeps its magnetism. Its place leaves EbonAPI's own window positions.

## `EbonAPI.BarButtons`

Buttons with the size and the look of the game's action bars.

| Call | Does |
| --- | --- |
| `BarButtons.Create(name, parent, secure?)` | a `CheckButton` with `icon`, `count`, `keybind` and `cooldown`, dressed like the bars of ProjectEbonhold. With `secure`, it can cast |
| `BarButtons.Arrange(frame, buttons, columns, spacing)` | places the buttons in rows and sizes `frame` around them; returns the size of a button |

## `EbonAPI.BagSort`

The sorting of bags, done by ProjectEbonhold's own sorter. `kind` is `"bags"`, `"bank"` or `"guild"`.

| Call | Returns |
| --- | --- |
| `BagSort.Available(kind)` | `true` when ProjectEbonhold can sort that kind |
| `BagSort.Run(kind)` | starts the sorting; `false` when it cannot |
| `BagSort.Icon()` | the path of ProjectEbonhold's broom picture, for a sort button |

## Colors

`EbonAPI.Log.COLOR` is gone since 2.3.0, with the `chat` section of the skins. Color your own text with the palette: `EbonAPI.Palette.code(name)` returns the WoW color code of a palette color, such as `"success"` or `"muted"` (see [Skin parameters](skin-parameters.md#palette)); an unknown name gives the `heading` color. The palette follows the skin and the player's appearance settings: read the code when you build the text, not once at load. Notifications get their look from EbonAPI: a warning carries the skin's warning icon, a success the palette's `success` color.

## Constants

| Constant | Value |
| --- | --- |
| `EbonAPI.name` | `"EbonAPI"` |
| `EbonAPI.version` | the `## Version` line of `EbonAPI.toc`, such as `"2.3.0"` |
| `EbonAPI.MAJOR`, `EbonAPI.MINOR`, `EbonAPI.PATCH` | the three numbers of that version, such as `2`, `3`, `0` |
| `EbonAPI.NAME_MAX` | `32`, the longest addon name |
