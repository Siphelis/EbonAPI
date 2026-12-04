# World decoders: Call Board, Collections, Class tree, Prestige, Portals, Reaper and Contracts

Field-by-field catalog of the 25 decoders of the "world" families. Each one is a pure function: a body string in, a table with named fields out, or `nil` and a reason. A decoder never raises; a body it cannot read is a rejection (see [Rejections](#rejections)).

Nothing here runs by itself. A body is decoded only when an addon subscribed (`api:SubscribeServer(opcode, fn)`) or, for the `state` mode, when an addon asks (`api:ServerState(opcode)`). The callback gets `(value, opcode, body)`; `ServerState` returns `value, body`. For how to use them, see [Decoders](../guides/decoders.md); for the other families, the [catalog home](decoders.md).

## The 25 decoders

| SS | PE name | Family | Mode | Returns | Page section |
| --- | --- | --- | --- | --- | --- |
| 1100 | `SEND_COLLECTED_MOUNTS` | Collections | event | `{ spellIds }` | [SS 1100](#ss-1100) |
| 1101 | `SEND_COLLECTED_PETS` | Collections | event | `{ spellIds }` | [SS 1101](#ss-1101) |
| 1102 | `SEND_COLLECTED_APPEARANCES` | Collections | event | `{ ids }` | [SS 1102](#ss-1102) |
| 1103 | `SEND_TRANSMOG_SLOTS` | Collections | event | `{ slots }` | [SS 1103](#ss-1103) |
| 1104 | `SEND_MOUNT_LEARNED` | Collections | event | `{ spellId }` | [SS 1104](#ss-1104) |
| 1105 | `SEND_PET_LEARNED` | Collections | event | `{ spellId }` | [SS 1105](#ss-1105) |
| 1106 | `SEND_APPEARANCE_LEARNED` | Collections | event | `{ itemId }` | [SS 1106](#ss-1106) |
| 1107 | `SEND_TRANSMOG_SLOT_UPDATE` | Collections | event | `{ slot, item, illusion }` | [SS 1107](#ss-1107) |
| 1108 | `SEND_TRANSMOG_OUTFITS` | Collections | event | `{ activeId, max, outfits }` | [SS 1108](#ss-1108) |
| 1109 | `SEND_FORM_LOOK_STATE` | Collections | event | `{ hidden }` | [SS 1109](#ss-1109) |
| 1200 | `SEND_PRESTIGE_DATA` | Prestige | event | `{ form, totalPrestiges, ... }` | [SS 1200](#ss-1200) |
| 1201 | `SEND_PRESTIGE_RESULT` | Prestige | event | `{ ok, totalPrestiges }` or `{ ok, reason }` | [SS 1201](#ss-1201) |
| 1210 | `SEND_XP_AURA_BONUS_STATE` | Prestige | event | `{ bonusesOff }` | [SS 1210](#ss-1210) |
| 1230 | `SEND_CLASS_TREE_DATA` | ClassTree | event | `{ ashes, owned }` | [SS 1230](#ss-1230) |
| 1231 | `SEND_CLASS_NODE_RESULT` | ClassTree | event | `{ ok, nodeId, pool }` or `{ ok, reason, nodeId }` | [SS 1231](#ss-1231) |
| 1232 | `SEND_CLASS_LEVEL_UP` | ClassTree | event | `{ classId, level, ashes }` | [SS 1232](#ss-1232) |
| 1233 | `SEND_CLASS_TREE_PROGRESS` | ClassTree | event | `{ classId, ashes }` | [SS 1233](#ss-1233) |
| 1235 | `SEND_REAPER_STATE` | ReaperContracts | state | the Reaper gauge and flags | [SS 1235](#ss-1235) |
| 1237 | `SEND_CONTRACTS` | ReaperContracts | state | the Contracts window data | [SS 1237](#ss-1237) |
| 1240 | `SEND_CALLBOARD_DATA` | Callboard | state | the Hero's Call Board | [SS 1240](#ss-1240) |
| 1241 | `SEND_CALLBOARD_RESULT` | Callboard | event | the answer to an accept or a claim | [SS 1241](#ss-1241) |
| 1294 | `SEND_TORMENT_PORTALS` | Portals | event | `{ map, open }` or `{ map, closed }` | [SS 1294](#ss-1294) |
| 1295 | `SEND_TORMENT_PORTAL_STATE` | Portals | event | `{ map, entries }` | [SS 1295](#ss-1295) |
| 1296 | `SEND_TORMENT_PORTAL_SEEN` | Portals | event | `{ map, id }` | [SS 1296](#ss-1296) |
| 1297 | `SEND_TORMENT_PORTAL_USED` | Portals | event | `{ map, id }` | [SS 1297](#ss-1297) |

The 25 are: Callboard 2 (1240, 1241), Collections 10 (1100 to 1109), ClassTree 4 (1230 to 1233), Prestige 3 (1200, 1201, 1210), Portals 4 (1294 to 1297), ReaperContracts 2 (1235, 1237). The three `state` decoders keep the last body: a late subscriber, or a `ServerState` call, reads it at any time. The others are `event`: each body is decoded when it arrives and handed to the subscribers.

## Rules shared by all of them

- Every body is a string. A body of any other type is rejected with `not_a_string` (the sample of the problem then holds the type name).
- Messages travel as `<number>\t<body>`; the body below is what follows the tab, already put together if the game split it.
- Numbers are read with Lua's `tonumber` unless a field says otherwise. A "default" is the value a missing or non-numeric field takes.
- Flags in tolerant decoders are `true` only when the field reads exactly `1`.
- Names ending in `Id` of the game (spell, item, quest, node, class) are plain numbers. Nothing is translated: texts (`title`, `name`, `reason`...) are the server's own.
- A message of the client with the same number goes to the server, not back to you (`CS 1231` and `SS 1231` are different directions). ProjectEbonhold's `sendToServer` whispers the player, so a request can echo back into the handler of the same number; the decoders that can see such an echo are marked below (SS 1231 rejects it by name).

### Rejections

When a decoder returns `nil, reason`, no subscriber is called (and a `state` decoder has no value to give). The rejection is recorded as the problem `SERVER.BODY_REJECTED` with the opcode, the reason, the decoder name and the first 60 characters of the body. The reasons of this page are listed in each section, with their exact text.

## SS 1240 `SEND_CALLBOARD_DATA` (Callboard, state) {: #ss-1240 }

The whole Hero's Call Board. PE: `modules/callboard/callboard_service.lua:175-217` (ParseQuest), `:219-264` (ParseBoard), `:284-293` (handler).

**Body.** Empty: the board is off. Otherwise sections separated by `|`:

- Section 1, the head: 11 fields separated by `,`: `dailyResetIn` (seconds), `weeklyResetIn` (seconds), `highestIlvl`, `equippedIlvl`, `cacheProgress`, `cacheRequired` (default `1`), `cachesOpened`, `startValley` (number, default `0`), `elixirPending` (boolean, `true` when the field is `1`), `elixirAshes` (number, default `0`), `elixirShards` (number, default `0`). A missing field takes its default.
- Sections 2 and after: one quest each, fields separated by `~`. The server sends 28 fields today; older servers sent 18, 20 or 21. At least 18 are required.

| # | Field | Type | Meaning, values | Default |
| --- | --- | --- | --- | --- |
| 1 | `questId` | number | quest id; `0` drops the section | `0` |
| 2 | `category` | number | `1` Dungeon, `2` Raid, `3` Open World, `4` Profession, `5` Challenge (gone from the server), `6` Other, `7` Torment | `0` |
| 3 | `cadence` | number | `0` daily, `1` weekly, `2` once per account | `0` |
| 4 | `done` | number | progress | `0` |
| 5 | `max` | number | goal | `1` |
| 6 | `state` | number | `0` available, `1` accepted, `2` complete (waits to be claimed), `3` exhausted (done for its period) | `0` |
| 7 | `ashes` | number | reward, ashes | `0` |
| 8 | `xp` | number | reward, experience | `0` |
| 9 | `copper` | number | reward, copper | `0` |
| 10 | `artisan` | number | reward, artisan points | `0` |
| 11 | `item` | number | reward item entry | `0` |
| 12 | `itemCount` | number | how many of that item | `0` |
| 13 | `orbs` | number | reward, orbs | `0` |
| 14 | `shards` | number | reward, shards | `0` |
| 15 | `accountWide` | boolean | `true` when the field is `1` | `false` |
| 16 | `featured` | boolean | `true` when the field is `1` | `false` |
| 17 | `title` | string | text | `""` |
| 18 | `objectives` | string | text, ends with `... in <zone>.` for Open World dailies | `""` |
| 19 | `description` | string | text (since the server of 2026-10-08) | `""` |
| 20 | `outleveledAbove` | number | top of the level window when the player is past it, else `0` | `0` |
| 21 | `payPct` | number | percent paid outside the level window, `100` inside | see below |
| 22 | `level` | number or nil | quest level, `-1` = the player's | `nil` |
| 23 | `minLevel` | number or nil | | `nil` |
| 24 | `maxLevel` | number or nil | | `nil` |
| 25 | `poiArea` | number | WorldMapAreaId, `0` = no point of interest | `0` |
| 26 | `poiX` | number | world x | `0` |
| 27 | `poiY` | number | world y | `0` |
| 28 | `cost` | number | the server's own value; a quest with `state` 2 and a `cost` other than `0` is not counted in `claimable` | `0` |

Text fields (17 to 19) cannot hold `~` or `|`; the code does not protect against it.

Two fields are computed on top of the 28:

- `paysNothing` (boolean): `true` when field 21 is absent or not a number **and** `outleveledAbove > 0`.
- `payPct`: the field when it is a number; otherwise `0` if `paysNothing`, else `100`.

**Result.** `enabled` (`true`), `dailyResetIn`, `weeklyResetIn`, `highestIlvl`, `equippedIlvl`, `cacheProgress`, `cacheRequired`, `cachesOpened`, `startValley`, `elixirAshes`, `elixirShards` (numbers, default `0`, `cacheRequired` default `1`), `elixirPending` (boolean), `quests` (list of quests in the server's order), `byId` (quest by `questId`), `byCategory` (list of quests by `category`, only categories on the board), `claimable` (how many quests have `state == 2` and `cost == 0`), `skipped` (sections dropped), `fields` (the largest field count of any section, dropped ones included; `0` when no section). There is no `receivedAt`: the decoder is pure, the subscriber stamps the time. An empty body gives `{ enabled = false }` and nothing else.

**Rejections.** Only `not_a_string`. Everything else is tolerated: a head with fewer than 7 fields takes defaults; a section with fewer than 18 fields, or with `questId` `0`, is dropped and counted in `skipped`; a body without `|` is a board with no quest.

**Rules and traps.**
- Mode `state`: the app reads the board on demand, so the last board stays available.
- A repeated `questId` is not removed: both quests are in `quests` and `byCategory`, `byId` keeps the first.
- A quest of a category, cadence or state EbonAPI does not know is **kept** (the strict reader leaves it out).

**Differences with `State.parseCallboard`** (the strict reader behind `SERVER_CALLBOARD`; its form and fields are in [Call Board](../guides/server.md#call-board)). Same field names; the table shape is the same except where noted.

| Point | This decoder | `State.parseCallboard` |
| --- | --- | --- |
| Source | tolerant, like PE | strict: reads the 28-field form only |
| Short head or bad number | defaults | head of fewer than 7 whole numbers: board not recognized, with a problem |
| Quest of fewer than 28 fields | accepted from 18 fields | not recognized |
| Non-numeric number, bad flag, empty or numeric title | default value | not recognized, the problem names the field |
| Unknown category, cadence or state | kept | left out, counted in `skipped` |
| `questId` 0 | dropped, counted in `skipped` | skipped silently, not counted |
| Repeated `questId` | both in `quests`, first in `byId` | first only |
| `payPct` absent | computed (`0` or `100`) | not accepted (field required) |
| `receivedAt` | none | `now` |
| `level`, `minLevel`, `maxLevel` | `nil` when absent | required numbers |
| Empty body | `{ enabled = false }` | `nil` |

**Source.** `Interface/AddOns/ProjectEbonhold/modules/callboard/callboard_service.lua:175-264, 284-293`.

**Example.**

```
3600,86400,200,190,2,5,1|101~3~0~2~5~1~10~500~1200~0~0~0~1~0~0~1~Wolf Hunt~Kill 8 wolves in Elwynn Forest.~Thin the pack.~0~100~-1~1~80~12~0.43~0.62~1
```

```lua
{ enabled = true, dailyResetIn = 3600, weeklyResetIn = 86400, highestIlvl = 200, equippedIlvl = 190,
  cacheProgress = 2, cacheRequired = 5, cachesOpened = 1, startValley = 0, elixirPending = false,
  elixirAshes = 0, elixirShards = 0, claimable = 0, skipped = 0, fields = 28,
  quests = { { questId = 101, category = 3, cadence = 0, done = 2, max = 5, state = 1, ashes = 10, xp = 500,
    copper = 1200, orbs = 1, featured = true, accountWide = false, title = "Wolf Hunt", payPct = 100,
    paysNothing = false, level = -1, minLevel = 1, maxLevel = 80, poiArea = 12, poiX = 0.43, poiY = 0.62,
    cost = 1 --[[, and the remaining fields ]] } },
  byId = { [101] = --[[ the same quest ]] }, byCategory = { [3] = { --[[ the same quest ]] } } }
```

## SS 1241 `SEND_CALLBOARD_RESULT` (Callboard, event) {: #ss-1241 }

The one-shot answer to an accept, a claim or a start-zone choice. PE: `callboard_service.lua:295-330`.

**Body.** Fields separated by `~`. `f1` is `OK` (anything else is a failure); `f2` is the operation, `accept`, `claim` or `startzone`.

| Case | Fields after `f2` |
| --- | --- |
| accept, OK | `f3` questId |
| startzone, OK | `f3` zone |
| accept or claim, failure | `f3` reason (text), `f4` questId |
| startzone, failure | `f3` reason (text), `f4` zone |
| claim, OK | `f3` count ; `f4` ashes ; `f5` xp ; `f6` copper ; `f7` artisan ; `f8` caches (integers, any separator) ; `f9` items (`entry:count` pairs) ; `f10` orbs ; `f11` shards ; `f12` outleveled |

**Result.** Always `ok` (boolean, `f1 == "OK"`) and `op` (string, `""` when absent). Then:

| Case | Fields |
| --- | --- |
| accept OK | `questId` (number, default `0`) |
| accept or claim failure | `reason` (string, default `""`), `questId` (number, default `0`) |
| claim OK | `count`, `ashes`, `xp`, `copper`, `artisan` (numbers, default `0`) ; `caches` (list of numbers, read with `%d+` so signs are lost) ; `items` (list of `{ entry, count }`, read with `(%d+):(%d+)`, a malformed pair is skipped) ; `orbs`, `shards` (default `0`) ; `outleveled` (number, default `0`: how many quests were turned in past their level window, at a reduced pay or for nothing) |
| startzone OK | `zone` (number, default `0`) |
| startzone failure | `reason` (string, default `""`), `zone` (number, default `0`) |
| any other `op` (including `""`) | `{ ok, op }` only |

**Rejections.** Only `not_a_string`. An empty body gives `{ ok = false, op = "" }`.

**Rules and traps.** `ok` is true only for the exact text `OK`; a mistyped status reads as a failure. For `startzone`, see [ChooseCallboardStartZone](actions-world.md#choosecallboardstartzone). The server follows a successful accept or claim with a new board (SS 1240).

**Differences with `State.parseCallboardResult`.** The strict reader requires a status `OK` or `FAIL` and an `op` of `accept`, `claim` or `startzone` (otherwise `nil`, nothing fires); it requires every number to be a whole number and, for a claim, all 12 fields (a claim of 11 fields of an older server is not recognized; this decoder reads it with `outleveled = 0`); a failure needs the 4th field. It never defaults a missing field. Fields and names are the same. The shape per case is in [Call Board](../guides/server.md#call-board).

**Source.** `callboard_service.lua:295-330`.

**Example.** `OK~claim~2~30~900~4500~0~7,8~600649:1,19019:2~1~0~0` gives `{ ok = true, op = "claim", count = 2, ashes = 30, xp = 900, copper = 4500, artisan = 0, caches = { 7, 8 }, items = { { entry = 600649, count = 1 }, { entry = 19019, count = 2 } }, orbs = 1, shards = 0, outleveled = 0 }`. `FAIL~accept~Too far~101` gives `{ ok = false, op = "accept", reason = "Too far", questId = 101 }`.

## Collections: shared reading rules (SS 1100 to 1109)

Source in PE: `modules/collections/core/collections_service.lua`, inbound block `:105-216` (helpers `eachNumber` `:95`, `replaceSet` `:99`).

- Integer lists: any whitespace separates tokens; an empty body is a valid empty list; a token that is not an integer (`^%-?%d+$`) rejects the whole body with `bad_token`.
- PE is more tolerant: `eachNumber` takes every `%-?%d+` it finds and ignores the rest, and some PE handlers skip a bad block instead of failing. EbonAPI rejects so you never act on half a body.
- The messages 1100 to 1103, 1108 and 1109 are snapshots that **replace** what PE held; 1104 to 1107 are deltas.
- An empty body is valid in 1100 to 1103 and means an empty collection, not an error.

## SS 1100 `SEND_COLLECTED_MOUNTS` (Collections, event) {: #ss-1100 }

The mounts the account owns, as a snapshot. PE: `collections_service.lua:111`.

- **Body.** `spellId spellId ...`.
- **Result.** `{ spellIds = { number, ... } }`; the list is empty for an empty body.
- **Rejections.** `not_a_string`; `bad_token` (a token that is not an integer, a comma for example).
- **Example.** `458 6648 8394` gives `{ spellIds = { 458, 6648, 8394 } }`.

## SS 1101 `SEND_COLLECTED_PETS` (Collections, event) {: #ss-1101 }

The companions the account owns, as a snapshot. PE: `collections_service.lua:117`.

- **Body.** `spellId spellId ...`. **Result.** `{ spellIds = { ... } }`.
- **Rejections.** `not_a_string`; `bad_token`.
- **Example.** `10673 4055` gives `{ spellIds = { 10673, 4055 } }`.

## SS 1102 `SEND_COLLECTED_APPEARANCES` (Collections, event) {: #ss-1102 }

The appearances the account collected, as a snapshot. PE: `collections_service.lua:123`.

- **Body.** `id id ...`. **Result.** `{ ids = { ... } }`.
- **Rejections.** `not_a_string`; `bad_token`.
- **Doubt.** The PE comment (`:277`) says the numbers are item ids, but PE keys `Collections.Appearances` by display id (`collections_service.lua:80`, `[displayID] = true`). The field is therefore called `ids`, not `itemIds`. Compare SS 1106, whose field is `itemId`.
- **Example.** `12 40 977` gives `{ ids = { 12, 40, 977 } }`.

## SS 1103 `SEND_TRANSMOG_SLOTS` (Collections, event) {: #ss-1103 }

The transmog applied to every slot, as a snapshot. PE: `collections_service.lua:128-140`.

- **Body.** `slot:item[:illusion]` repeated. The separator between entries is free (a space in practice); each entry is matched with `(%d+):(%-?%d+):?(%d*)`.
- **Result.** `{ slots = { { slot, item, illusion }, ... } }`. `slot` is **0-based** (the inventory slot minus one); `item` is a source id, `-1` = cleared (back to the equipped item), `0` = hidden; `illusion` is `0` when absent. An empty body gives an empty list.
- **Rejections.** `not_a_string`; `no_slot` (the body has a non-space character but no `slot:item` entry was found). Text between valid entries is ignored.
- **PE side effect, for context.** PE also empties its illusion table before filling it: a slot missing from the message loses its transmog.
- **Example.** `0:12345 2:-1 14:777:3103` gives `{ slots = { { slot = 0, item = 12345, illusion = 0 }, { slot = 2, item = -1, illusion = 0 }, { slot = 14, item = 777, illusion = 3103 } } }`.

## SS 1104 `SEND_MOUNT_LEARNED` (Collections, event) {: #ss-1104 }

A mount was learned (delta). PE: `collections_service.lua:143`.

- **Body.** `spellId` alone; whitespace around it is allowed (`^%s*(%-?%d+)%s*$`). **Result.** `{ spellId = number }`.
- **Rejections.** `not_a_string`; `bad_token` (empty, or not a single integer). PE only does `tonumber(body)` and returns silently on failure.
- **Example.** `458` gives `{ spellId = 458 }`.

## SS 1105 `SEND_PET_LEARNED` (Collections, event) {: #ss-1105 }

A companion was learned (delta). PE: `collections_service.lua:151`.

- **Body.** `spellId`, as SS 1104. **Result.** `{ spellId = number }`.
- **Rejections.** `not_a_string`; `bad_token`.
- **Example.** `10673` gives `{ spellId = 10673 }`.

## SS 1106 `SEND_APPEARANCE_LEARNED` (Collections, event) {: #ss-1106 }

An appearance was learned (delta). PE: `collections_service.lua:159`.

- **Body.** One integer, as SS 1104. **Result.** `{ itemId = number }`.
- **Rejections.** `not_a_string`; `bad_token`.
- **Doubt.** The field is named `itemId` after the PE comment, while the snapshot SS 1102 holds display ids (see there). Do not assume the two lists use the same id kind until the server confirms.
- **Example.** `19019` gives `{ itemId = 19019 }`.

## SS 1107 `SEND_TRANSMOG_SLOT_UPDATE` (Collections, event) {: #ss-1107 }

One transmog slot changed. PE: `collections_service.lua:165-181`.

- **Body.** `slot:item[:illusion]`, found with `string.match` and `(%d+):(%-?%d+):?(%d*)`; the match is **not anchored**, so text around it is ignored.
- **Result.** `{ slot, item, illusion }`; `slot` 0-based; `item` `-1` = cleared (back to equipped, PE then drops the slot), `0` = hidden; `illusion` `0` when absent.
- **Rejections.** `not_a_string`; `bad_slot` (no `slot:item` found).
- **Example.** `4:-1` gives `{ slot = 4, item = -1, illusion = 0 }`; `0:555:3103` gives `{ slot = 0, item = 555, illusion = 3103 }`.

## SS 1108 `SEND_TRANSMOG_OUTFITS` (Collections, event) {: #ss-1108 }

The saved outfits, as a snapshot. PE: `collections_service.lua:183-206`.

- **Body.** `<activeId>;<max>;<id>|<name>|<slot>:<entry>,<slot>:<entry>;<id2>|...`. Blocks are separated by `;`, the fields of a block by `|`, the pairs by `,`. The third `;` after `<max>` is optional (no outfit).
- **Result.** `{ activeId, max, outfits = { { id, name, sources = { { slot, entry }, ... } }, ... } }`. `activeId` `255` means no active outfit (kept as `255`; PE turns it into `nil`). `max` is the number of outfits the account may keep. `name` is the server's text and cannot hold `;` or `|`. `sources` is empty for a block without pairs; `slot` is 0-based.
- **Rejections.** `not_a_string`; `bad_header` (the body does not start with `^(%d+);(%d+);?(.*)$`: PE empties its list in that case, here it is a rejection); `bad_outfit` (a block that is not `id|name|...`, or a pair that is not `slot:entry`; the whole body is rejected, where PE skips the bad block).
- **Trap.** PE's comments (`collections_service.lua:182` and `projectebonhold.lua:283`) write `max;id|...` without `activeId`; the code reads `activeId;max`. Follow the code, as this decoder does.
- **Example.** `255;10;1|Raid set|0:555,2:777;2|Town|` gives `{ activeId = 255, max = 10, outfits = { { id = 1, name = "Raid set", sources = { { slot = 0, entry = 555 }, { slot = 2, entry = 777 } } }, { id = 2, name = "Town", sources = {} } } }`.

## SS 1109 `SEND_FORM_LOOK_STATE` (Collections, event) {: #ss-1109 }

The "show the transmog in form" option, as the server holds it. PE: `collections_service.lua:209-212`.

- **Body.** `1` or anything else (the server sends `1` or `0`). **Result.** `{ hidden = boolean }`: `true` only when the body is exactly `"1"` (no trimming).
- **Rejections.** Only `not_a_string`.
- **Doubt.** PE's comment (`projectebonhold.lua:105, 284`) says `1` means the transmog is shown in form, while PE's own variable is called `FormLookHidden` and receives `body == "1"`. The decoder follows the code and the name `hidden`; the meaning of `1` is not settled without the server.
- **Example.** `1` gives `{ hidden = true }`; `0` gives `{ hidden = false }`.

## SS 1200 `SEND_PRESTIGE_DATA` (Prestige, event) {: #ss-1200 }

The prestige counters of the account. PE: `modules/prestige/prestige_service.lua:172-198`.

**Body.** Decimal numbers separated by `;`, in four forms (`form` tells which matched; absent fields are `nil`):

| Form | Body |
| --- | --- |
| A | `total;committedSoulAshes;bonusPct;soulShards;essenceFromShards` (5 fields) |
| B | `total;committedSoulAshes;bonusPct` |
| C | `total;committedSoulAshes` |
| D | `total` (one integer) |

`bonusPct` matches `[%d%.%-]+` (a decimal, may carry `.` or `-`).

**Result.** `form` (`"A"`, `"B"`, `"C"` or `"D"`), `totalPrestiges`, `committedSoulAshes`, `prestigeBonusPct`, `soulShards`, `essenceFromShards` (numbers; the fields a form does not carry are `nil`). PE stores `committedSoulAshes` under the name `gateProgress`.

**Rejections.** `not_a_string`; `empty` (empty body; PE ignores it); `bad_form` (none of the four forms matches).

**Traps.**
- PE's header comment (`prestige_service.lua:7`) documents 6 fields (`...;essenceFromAshes`). The code reads 5, and a 6-field body matches no form: here `bad_form` (PE would fall to its single-value branch and read `0`).
- `prestigeBonusPct` can be `nil` inside form A or B when the text matches the pattern but is not a number (`-`, `1.2.3`).

**Example.** `3;42000;12.5;7;140` gives `{ form = "A", totalPrestiges = 3, committedSoulAshes = 42000, prestigeBonusPct = 12.5, soulShards = 7, essenceFromShards = 140 }`. `3;42000` gives `{ form = "C", totalPrestiges = 3, committedSoulAshes = 42000 }`.

## SS 1201 `SEND_PRESTIGE_RESULT` (Prestige, event) {: #ss-1201 }

The answer to a prestige request. PE: `prestige_service.lua:207-225`.

- **Body.** `OK,<totalPrestiges>` or `FAIL,<reason>`, matched with `^(%a+),(.*)$`. Reasons PE knows: `gate` ("You have not reached the final Soul Ashes milestone."), `combat` ("You cannot prestige while in combat."), `dead` ("You cannot prestige while dead."); another reason is shown raw by PE.
- **Result.** `{ ok = true, totalPrestiges = number }` or `{ ok = false, reason = string }` (`reason` is the text as sent, `""` when empty).
- **Rejections.** `not_a_string`; `empty`; `bad_status` (no `status,payload` form, or a status other than `OK`/`FAIL`: PE reads any other status as a failure); `bad_total` (`OK` whose payload is not a number).
- **Example.** `OK,4` gives `{ ok = true, totalPrestiges = 4 }`; `FAIL,combat` gives `{ ok = false, reason = "combat" }`.

## SS 1210 `SEND_XP_AURA_BONUS_STATE` (Prestige, event) {: #ss-1210 }

Whether the experience bonuses of the aura are switched off. PE: `modules/options/xp_bonus.lua:104-109`.

- **Body.** `1` = bonuses switched off; anything else, even an empty body, = active. **Result.** `{ bonusesOff = boolean }`.
- **Rejections.** Only `not_a_string`.
- **Trap.** An empty body (the echo of the request) reads as `bonusesOff = false`.
- **Example.** `1` gives `{ bonusesOff = true }`; `0` gives `{ bonusesOff = false }`.

## SS 1230 `SEND_CLASS_TREE_DATA` (ClassTree, event) {: #ss-1230 }

The class tree of the account. PE: `modules/skillTree/skillTree_classes.lua:429-442` (`CT.ApplyData`).

- **Body.** `<ashes>|<owned>`. Part 1: the cumulative soul ashes of each class, in `classId` order (the first value is `classId` 1, and so on); PE's comment says 11 values, the code accepts any count. Part 2: the owned `nodeId`s. Integers are separated by commas, spaces or `;`. Without `|`, the whole body is part 1 (PE pattern `^([^|]*)|?(.*)$`).
- **Result.** `{ ashes = { number, ... }, owned = { nodeId, ... } }`. An empty part is a valid empty list; an empty body gives two empty lists. Values are non-negative integers (no sign).
- **Rejections.** `not_a_string`; `bad_token` (a part holds any character other than digits, `,`, `;` or whitespace; a second `|` falls in part 2 and is such a character).
- **Doubt.** The mapping position to `classId` is inferred from PE (10 trees of 90 nodes in its header, 11 ash values in its comment).
- **Example.** `0,15000,0,3200|101,102,205` gives `{ ashes = { 0, 15000, 0, 3200 }, owned = { 101, 102, 205 } }`.

## SS 1231 `SEND_CLASS_NODE_RESULT` (ClassTree, event) {: #ss-1231 }

The verdict on a node purchase. PE: `skillTree_classes.lua:471-505` (`CT.OnBuyResult`).

- **Body.** `OK,<nodeId>,<pool>` or `FAIL,<reason>,<nodeId>`, matched with `^(%u+),([^,]*),?(.*)$`. `pool` is the new ash pool; PE ignores it (the balance comes from another message). Reasons PE knows: `invalid`, `notloaded`, `owned`, `chain`, `level`, `ashes` (`:496-499`); the decoder passes any text.
- **Result.** `{ ok = true, nodeId = number, pool = number or nil }` or `{ ok = false, reason = string, nodeId = number or nil }`.
- **Rejections.** `not_a_string`; `bad_node` (`OK` whose second field is not a number); `echo_or_unknown` (the status is not `OK` or `FAIL`).
- **Trap.** The request (CS 1231, a bare `nodeId`) echoes into this handler, since ProjectEbonhold whispers the player. It is rejected as `echo_or_unknown`: expect that rejection once per purchase; it is not a fault (PE's own comment at `skillTree_classes.lua:473` describes the echo). The status is upper-case letters only, and `OK` without a comma is also `echo_or_unknown`.
- **Example.** `OK,512,3400` gives `{ ok = true, nodeId = 512, pool = 3400 }`; `FAIL,chain,512` gives `{ ok = false, reason = "chain", nodeId = 512 }`.

## SS 1232 `SEND_CLASS_LEVEL_UP` (ClassTree, event) {: #ss-1232 }

A class reached a new level. PE: `skillTree_classes.lua:452-468` (`CT.OnLevelUp`).

- **Body.** `classId,level,ashes`; the match is a prefix (`^(%d+),(%d+),(%d+)`) and trailing text is ignored, as in PE. **Result.** `{ classId, level, ashes }` (numbers).
- **Rejections.** `not_a_string`; `bad_format`.
- **Example.** `3,12,85000` gives `{ classId = 3, level = 12, ashes = 85000 }`.

## SS 1233 `SEND_CLASS_TREE_PROGRESS` (ClassTree, event) {: #ss-1233 }

The ashes of the current class changed. PE: `skillTree_classes.lua:445-450` (`CT.OnProgress`).

- **Body.** `classId,ashes`, prefix match (`^(%d+),(%d+)`), trailing text ignored. **Result.** `{ classId, ashes }`.
- **Rejections.** `not_a_string`; `bad_format`.
- **Example.** `3,86200` gives `{ classId = 3, ashes = 86200 }`.

## SS 1235 `SEND_REAPER_STATE` (ReaperContracts, state) {: #ss-1235 }

The Reaper gauge. PE: `modules/reaper/reaper.lua:29-43` (`RP.OnData`), registered `:149-150`.

**Body.** 10 fields separated by `;`. A missing or non-numeric field takes PE's default. An empty body gives every default (PE accepts it). Extra fields are ignored; empty fields are kept (they take the default).

| # | Field | Type | Meaning | Default |
| --- | --- | --- | --- | --- |
| 1 | `gauge` | number | percent | `0` |
| 2 | `cap` | number | percent | `100` |
| 3 | `pact` | boolean | `1` = true | `false` |
| 4 | `fragments` | number | | `0` |
| 5 | `perEye` | number | fragments per Eye | `40` |
| 6 | `hasEye` | boolean | | `false` |
| 7 | `reaperAlive` | boolean | | `false` |
| 8 | `reaperTorment` | number | | `0` |
| 9 | `harvested` | boolean | | `false` |
| 10 | `enabled` | boolean | | `true` |

**Result.** The ten fields above under those names, all always present. **Rejections.** Only `not_a_string`.

**Rules.** Mode `state`: the server pushes it at login and on each gauge or Reaper change; the last state stays available to a late subscriber (the Reaper UI reads it at any time). PE keeps the raw body as `rawBody`; here the raw body is the second return of `ServerState` and the third argument of the callback.

**Example.** `42.5;100;1;12;40;0;1;3;0;1` gives `{ gauge = 42.5, cap = 100, pact = true, fragments = 12, perEye = 40, hasEye = false, reaperAlive = true, reaperTorment = 3, harvested = false, enabled = true }`.

## SS 1237 `SEND_CONTRACTS` (ReaperContracts, state) {: #ss-1237 }

The data of the Contracts window. PE: `modules/contracts/contracts.lua:303-340` (parse), `:918` (`CT.OnData`), registered `:1065-1066`.

**Body.** `<head>|<list>`. PE keeps the first two `|` pieces; a missing list is an empty list.

*Head:* 12 fields separated by `;`: `gauge`, `used`, `max` (default `5`), `price` (copper), `ashes` (ashes of the run), `shards`, `open` (`1` = open the window), two unused fields (8 and 9, ignored), `anchorPrice` (ashes), `anchorState` (`0` none, `1` here, `2` elsewhere), `anchorPlace` (text, default `""`).

*List:* contracts separated by `;`, each of 17 fields separated by `~`:

| # | Field | Type | Meaning | Default |
| --- | --- | --- | --- | --- |
| 1 | `key` | string | `kind:map:zone:heroic:torment`, sent back as is to accept or abandon | required |
| 2 | `kind` | number | `1` kills in the zone, `2` clear an instance, `3` clear without dying | required; `1` when not a number |
| 3 | `state` | number | `0` available, `1` taken, `2` done | `0` |
| 4 | `torment` | number | | `0` |
| 5 | `level80` | boolean | | `false` |
| 6 | `required` | number | what the contract asks | `1` |
| 7 | `progress` | number | | `0` |
| 8 | `bonus` | number | percent | `0` |
| 9 | `title` | string | | `""` |
| 10 | `name` | string | | `""` |
| 11 | `mapId` | number | | `0` |
| 12 | `zoneId` | number | | `0` |
| 13 | `levelMax` | number | `0` = no cap | `0` |
| 14 | `level` | number | | `0` |
| 15 | `duration` | number | seconds | `0` |
| 16 | `started` | boolean | | `false` |
| 17 | `remaining` | number | seconds left, **relative** (PE adds `GetTime()`) | `0`; set only when `started` |

**Result.** `gauge`, `used` (numbers, default `0`), `max` (default `5`), `price`, `ashes`, `shards` (default `0`), `open` (boolean), `anchorPrice`, `anchorState` (default `0`), `anchorPlace` (string), `list` (contracts in order). Each contract has the fields above plus `order` (its 1-based place in the list, counting ignored entries); `remaining` exists only when `started` is true. There is no `endsAt`: add `GetTime()` yourself at the time you received it.

**Rejections.** Only `not_a_string`. A contract is ignored (not an error) when `key` or `kind` is absent, which means the entry has no `~` at all (an empty entry is ignored; an entry like `abc~` is kept with `kind = 1`).

**Rules.** Mode `state`: the server pushes at login and when an hourglass expires; the window and callers read the last list. `max` is the head's, but PE's active limit is a constant of one contract.

**Example.** `2;1;5;50000;120;3;1;0;0;800;1;Hollow Reach|1:12:34:0:0~1~1~0~1~10~4~15~Wolf Cull~Elwynn~12~34~0~5~3600~1~1200` gives `{ gauge = 2, used = 1, max = 5, price = 50000, ashes = 120, shards = 3, open = true, anchorPrice = 800, anchorState = 1, anchorPlace = "Hollow Reach", list = { { key = "1:12:34:0:0", kind = 1, state = 1, torment = 0, level80 = true, required = 10, progress = 4, bonus = 15, title = "Wolf Cull", name = "Elwynn", order = 1, mapId = 12, zoneId = 34, levelMax = 0, level = 5, duration = 3600, started = true, remaining = 1200 } } }`.

## Portals: shared reading rules (SS 1294 to 1297)

Source: `Server/Decoders/Portals.lua` in EbonAPI. Unlike the other families, EbonAPI subscribes to these four decoders itself when it loads: they run on every message, and EbonAPI keeps the state of the portals (read with `Ebonhold.OpenPortals()`). All four are `event` mode.

- Numbers are read with `tonumber`. `map` is the continent number, `id` the portal number.
- A portal item is `<id>:<secs>`: `secs` is the number of seconds before the portal opens again; `0` means open.
- An item of a closed list that is not `<id>:<secs>` is skipped without a rejection; the rest of the body is kept.
- Every body is a string: any other type is rejected with `not_a_string`.

## SS 1294 `SEND_TORMENT_PORTALS` (Portals, event) {: #ss-1294 }

The torment portals of the current continent. PE names it in its `SS` table; EbonAPI reads it in `Server/Decoders/Portals.lua`.

- **Body.** Either `<map>|open|<id>,<id>,...`, the ids that are open (any non-digit separates them), or `<map>|<id>:<secs>,...`, the portals with their seconds left (`0` for open).
- **Result.** `{ map, open = { [id] = true, ... } }` for the first form, `{ map, closed = { { id, secs }, ... } }` for the second.
- **Rejections.** `not_a_string`; `bad_list` (no `<number>|` at the start).
- **Rules.** Each message replaces the list of the continent: EbonAPI then fires `SERVER_PORTALS`.
- **Example.** `12|open|3,7` gives `{ map = 12, open = { [3] = true, [7] = true } }`; `12|3:0,7:600` gives `{ map = 12, closed = { { 3, 0 }, { 7, 600 } } }`.

## SS 1295 `SEND_TORMENT_PORTAL_STATE` (Portals, event) {: #ss-1295 }

The state of some portals of the continent, as they change.

- **Body.** `<map>|<id>:<secs>,...`, the same items as the closed form of SS 1294.
- **Result.** `{ map, entries = { { id, secs }, ... } }`.
- **Rejections.** `not_a_string`; `bad_state` (no `<number>|` at the start).
- **Rules.** EbonAPI applies it only when a list (SS 1294) has arrived for the same `map`; otherwise it is dropped. A `secs` of `0` opens the portal, a positive `secs` closes it for that many seconds. `SERVER_PORTALS` fires.
- **Example.** `12|7:300` gives `{ map = 12, entries = { { 7, 300 } } }`.

## SS 1296 `SEND_TORMENT_PORTAL_SEEN` (Portals, event) {: #ss-1296 }

A portal the account has seen.

- **Body.** `<map>|<id>`: the continent and the portal id.
- **Result.** `{ map, id }`.
- **Rejections.** `not_a_string`; `bad_id`.
- **Rules.** EbonAPI marks the portal open and fires `SERVER_PORTALS`; nothing happens before the first list (SS 1294).
- **Example.** `571|7` gives `{ map = 571, id = 7 }`.

## SS 1297 `SEND_TORMENT_PORTAL_USED` (Portals, event) {: #ss-1297 }

A portal was used.

- **Body.** `<map>|<id>`, as SS 1296.
- **Result.** `{ map, id }`.
- **Rejections.** `not_a_string`; `bad_id`.
- **Rules.** The used portal leaves the open list of the player: when `map` is the continent of the current list (SS 1294), EbonAPI removes the id (if that list was the closed form with seconds, the portal is held closed with no end time), then fires `SERVER_PORTAL_USED` with the id, then `SERVER_PORTALS`. SS 1294, 1295 or 1296 can open the portal again. For another continent only `SERVER_PORTAL_USED` fires and the list is unchanged.
- **Example.** `571|7` gives `{ map = 571, id = 7 }`.

## See also

- [Decoders catalog](decoders.md): the other families.
- [Decoders](../guides/decoders.md): subscribing, `ServerState`, modes.
- [Opcodes](opcodes.md): every SS and CS number.
- [Server](../guides/server.md): the strict Call Board reader (`SERVER_CALLBOARD`, `SERVER_CALLBOARD_RESULT`).
- [Other decoder pages](decoders-echoes.md): [run](decoders-run.md), [systems](decoders-systems.md).
- [Handle](handle.md): `SubscribeServer`, `ServerState`.
- [Errors](errors.md): the `SERVER.BODY_REJECTED` problem.
