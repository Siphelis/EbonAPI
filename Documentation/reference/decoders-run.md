# Decoders: run, shop, waystones and more

The field-by-field catalog of the 20 server-message decoders EbonAPI registers for the run, death and Soul Ash family, the Donation Points shop, waystones, GM tickets, the void storage, instances and the account loadouts. For the principle and the API, see [Decoders](../guides/decoders.md); for the catalog of all decoders, see [Decoders catalog](decoders.md).

## How to read this page

- A decoder runs **only when asked**: when an addon subscribes with `api:SubscribeServer(opcode, fn)`. Nothing is decoded, and nothing is reported, without a subscriber. `fn` receives `(value, opcode, body)`: `value` is the table described below, `body` the raw text.
- All 20 decoders here are in mode **event**: they decode each message as it arrives. `api:ServerState(opcode)` only serves decoders in mode `state`, so it returns `nil` for them. A late subscriber misses earlier messages; for the run and Soul Ash numbers, read the getters described in [Echo and run state](../guides/echo-state.md) and [Server messages](../guides/server.md).
- A decoder is **pure**: it never raises, never emits an event and keeps no state. When it returns `nil, reason`, EbonAPI records one `SERVER.BODY_REJECTED` problem (opcode, reason, decoder name, first 60 characters of the body, or the type name when the body is not a string), and the subscribers are not called.
- The reason texts are written exactly as the code returns them. Two spellings coexist: `"not a string"` (with spaces) in the run, void storage and instance decoders, `"not_a_string"` (with underscores) in the shop, waystone and GM ticket decoders. The loadout decoders (SS 3 and 6) use their own reasons, listed in their sections.
- A "state" in the **Mode** column means the decoder is read with `ServerState`; none is in this page.
- Numbers are Lua numbers (doubles): integers above 2^53 lose precision. `tonumber` also reads decimals, signs, exponents and hexadecimal (`0x10`) where a decoder uses it directly; the decoders that match digit runs (`%d+`) read none of these.

## Summary

| SS | PE name | Family | Mode | Returns | Rejects |
| --- | --- | --- | --- | --- | --- |
| [1](#ss-1) | `SEND_SHOP_DATA` | Shop | event | `{ entries }` | not a string |
| [2](#ss-2) | `SEND_ACCOUNT_DP` | Shop | event | `{ balance }` | not numeric |
| [3](#ss-3) | `SEND_LOADOUTS` | Loadouts | event | `{ global, loadouts }` | empty, bad format, bad header |
| [4](#ss-4) | `SEND_CREATED_LOADOUT` | Loadouts | event | `{ raw }` | never |
| [5](#ss-5) | `SEND_UPDATED_LOADOUT` | Loadouts | event | `{ raw }` | never |
| [6](#ss-6) | `SEND_SKILL_TREE_UPDATE_SPELL_CAST_RESULT` | Loadouts | event | `{ success }` | not `0` or `1` |
| [9](#ss-9) | `SEND_INSTANCE_ENTERED` | Instance | event | `{ dungeonId }` | not numeric |
| [10](#ss-10) | `SEND_INSTANCE_ENCOUNTERS_COMPLETED` | Instance | event | `{ encounters }` | not a string |
| [11](#ss-11) | `SEND_INSTANCE_ENCOUNTERS_HIDE` | Instance | event | `{ raw }` | never |
| [12](#ss-12) | `SEND_JUNK_SOLD` | RunDeath | event | `{ sold, copper }` or `{ raw }` | not a string |
| [13](#ss-13) | `SEND_PLAYER_RUN_DATA` | RunDeath | event | 25 run numbers + `fieldCount` | not a string, field count, empty field |
| [14](#ss-14) | `SEND_PLAYER_SOUL_POINTS_MULTIPLIER` | RunDeath | event | `{ multiplier }` | empty, not numeric |
| [15](#ss-15) | `SEND_PLAYER_UPDATED_COMMITTED_SOUL_POINTS` | RunDeath | event | `{ spendable, committed, pools? }` | not a string, fewer than 2 numbers |
| [21](#ss-21) | `SEND_PLAYER_ITEMS_SAVED` | RunDeath | event | `{ items }` | not a string |
| [100](#ss-100) | `SEND_CONTENT_VOID_STORAGE` | VoidStorage | event | `{ tab, items, empty? }` | not a string, bad tab |
| [520](#ss-520) | `SEND_GM_TICKET_CREATE_RESULT` | GmTicket | event | `{ ok, status, ticketId? / reason? }` | not a string, bad format |
| [800](#ss-800) | `SEND_CHECKPOINTS_DATA` | Checkpoints | event | `{ discovered, dungeon }` | not a string |
| [900](#ss-900) | `SEND_PLAYER_IS_BLOCKED` | RunDeath | event | `{ raw }` | never |
| [950](#ss-950) | `SEND_RAID_BOSS_OVERFLOW_HEALTH` | Instance | event | `{ clear, entries }` | not a string |
| [1293](#ss-1293) | `SEND_INSTANCE_TRACKER` | Instance | event | tracker table or `{ hidden = true }` | not a string |

By family: **Shop** SS 1, 2. **Loadouts** SS 3, 4, 5, 6. **Instance** SS 9, 10, 11, 950, 1293. **RunDeath** SS 12, 13, 14, 15, 21, 900. **VoidStorage** SS 100. **GmTicket** SS 520. **Checkpoints** SS 800. Paths below are relative to `Interface/AddOns/ProjectEbonhold/` (PE).

!!! tip "🎮 Try it"
    Once you have your `api` handle (see [Connecting your addon](../guides/connection.md)), `api:SubscribeServer(2, function(v) print("DP:", v.balance) end)`. Open the shop in game and the balance is printed each time the server sends it.

## Differences with the built-in state of EbonAPI

EbonAPI's own state code (the part that feeds the run, Soul Ash, loadout and result getters and events) reads some of the same messages with its **own** parsers, which are stricter or shaped differently. The decoders on this page are the loose, general ones: use them to read a message yourself; use the getters for EbonAPI's view. The differences that matter:

| SS | Decoder on this page | Built-in state |
| --- | --- | --- |
| 3 | needs 2 numbers in the header; returns **all** the loadouts with all their nodes as lists | needs 10 numbers in the header (else rejects `bad_format`); keeps only the selected loadout (or loadout `0`), nodes as a map `nodeId -> rank`; rejects a name that is empty or contains `\|` |
| 6 | `bad_flag` for anything but `0`/`1` | same rule and same reason; `0` becomes a `SERVER.TREE_REFUSED` problem |
| 13 | accepts 8 field counts, 25 named fields, raw values | accepts any count of 14 or more, names the first 19 fields, derives `countCan...` and `remaining...` values; remaining banishes forced to 1 for any count below 15 |
| 14 | rejects an empty body (`empty body`) | ignores an empty body silently |
| 15 | any non-digit separates the numbers; no range check | needs `digits,digits` at the start; each Soul Ash value must fit in 64 bits (`out_of_range`) |

SS 12 has no built-in parser: see [its section](#ss-12).

---

## SS 1 — SEND_SHOP_DATA {#ss-1}

Family `Shop`, mode `event`. The list of the Donation Points (DP) shop articles. Source: `modules/shop/shop_service.lua:179` (handler), parsing `splitData :130` and `parseData :138`.

**Body.** Entries separated by `-`, each entry a list of fields separated by `#`:

```text
<id>#<categoryId>#<itemId>#<creatureId>#<price>#<discountActive>#<discount>#<discountEnd>-<next entry>-...
```

PE's own pattern is `[^%-%-%-]+`, which looks like a split on `---` but is a character class: it splits on **every** `-`. EbonAPI does the same. Empty or blank entries are ignored. In an entry, a field is a run of characters other than `#`, so an **empty field is skipped** and the following fields shift one position left.

**Returns** `{ entries = { entry, ... } }`, in body order. An entry:

| Field | Type | Meaning |
| --- | --- | --- |
| `id` | number | article id (field 1) |
| `categoryId` | number | category (field 2); `"NULL"` or missing gives `12` (Miscellaneous); a non-numeric text gives `12` as well |
| `itemId` | number or `nil` | item (field 3) |
| `creatureId` | number or `nil` | mount creature (field 4); `"NULL"`, missing or non-numeric gives `nil`, which means a plain item |
| `price` | number or `nil` | price in DP (field 5) |
| `discountActive` | boolean | `true` only when field 6 is exactly `"1"` |
| `discount` | number or `nil` | field 7; `"NULL"` or missing gives `nil` |
| `discountEnd` | number or `nil` | end of the discount (field 8); `"NULL"` or missing gives `nil`. Unit not specified by PE |

The name, description and icon are **not** in the body: PE takes them from a local table by article id (`shop_service.lua:6-77`).

**Skipped.** An entry whose field 1 is not a number is dropped (PE would keep it with an `id` of `nil`). An empty body gives `{ entries = {} }`.

**Rejects.** `nil, "not_a_string"` when the body is not a string.

**Rule.** PE sends no request for this message that was found (`REQUEST_SHOP_DATA` appears only in PE's opcode table): the server seems to send it unprompted.

```text
"3#2#6948#NULL#150#1#100#1767000000-4#NULL#9999#1234#900#0#NULL#NULL"
-> { entries = {
     { id = 3, categoryId = 2,  itemId = 6948, creatureId = nil,  price = 150, discountActive = true,  discount = 100, discountEnd = 1767000000 },
     { id = 4, categoryId = 12, itemId = 9999, creatureId = 1234, price = 900, discountActive = false, discount = nil, discountEnd = nil } } }
```

## SS 2 — SEND_ACCOUNT_DP {#ss-2}

Family `Shop`, mode `event`. The account's DP balance. Source: `modules/shop/shop_service.lua:200`; PE then calls `ModernShopDPSetAmount` (`modules/shop/shop.lua:119`). PE asks for it with CS 3 when the shop opens (`shop.lua:95`).

**Body.** The balance as a number: `"1250"`.

**Returns** `{ balance = number }` (`tonumber` of the whole body, so a decimal or a sign is accepted).

**Rejects.** `nil, "not_a_number"` when the body is not numeric (a non-string body gives the same reason). PE ignores such a body.

```text
"1250" -> { balance = 1250 }
```

## SS 3 — SEND_LOADOUTS {#ss-3}

Family `Loadouts`, mode `event`. The account skill-tree loadouts and the Soul Ash totals. Source: `modules/skillTree/skillTree_service.lua:128`, parser `parseLoadoutData :7-77`; PE passes the result to `Addon.ApplyLoadoutsFromServer` (`skillTree.lua:1401`). PE asks with CS 5 (`skillTree_service.lua:124`).

**Body.** `<global>_<loadouts>`, split at the **first** `_` (a name may contain `_` after that).

- `<global>`: every run of digits is one number, whatever separates them:
  1. selected loadout id
  2. spendable Soul Ash
  3. banked Soul Ash (PE calls it `totalCommitedSoulPoints`)
  4. maximum permanent echoes
  5. and 6. shard pool: spendable, banked
  7. and 8. essence pool: spendable, banked
  9. and 10. artisan pool: spendable, banked

  Numbers 5 to 10 are read only if **at least 10** numbers are present.
- `<loadouts>`: loadouts separated by `;`, fields separated by `,`: `id,name,points,nodeId:rank,nodeId:rank,...`. Empty fields are skipped (as PE does), so a loadout needs at least 3 non-empty fields. The `<loadouts>` part may be missing or empty.

**Returns**

```text
{ global = {
    selectedLoadoutId = number|nil,
    spendable = number,
    banked = number,                  -- 0 when absent
    maximumPermanentEchoes = number|nil,
    pools = { shard = {spendable, banked},
              essence = {spendable, banked},
              artisan = {spendable, banked} } | nil },   -- only with 10 numbers
  loadouts = { { id = number|nil, name = string, points = number|nil,
                 nodes = { { nodeId = number, rank = number }, ... } }, ... } }
```

- `name` is the second non-empty field as is (a name cannot contain `,` or `;`).
- A node entry that does not contain `digits:digits` is skipped; the match is not anchored, so `12:3x` reads as node 12 rank 3. A rank of 0 is kept (PE sends only ranks above 0).
- Fields missing from the end of the header leave `maximumPermanentEchoes` (and `selectedLoadoutId` cannot be missing: it is number 1) as `nil`.

**Rejects**

| Reason | Condition |
| --- | --- |
| `"empty"` | body not a string, or `""` |
| `"bad_format"` | the body starts with `_` (the global part is empty) |
| `"bad_header"` | fewer than 2 numbers in the global part |

**Difference with the built-in state.** The built-in parser requires all 10 header numbers and keeps one loadout only; see the [table](#differences-with-the-built-in-state-of-ebonapi). A body with a short header is accepted here and rejected there.

```text
"2,500,120,6,10,0,3,1,0,0_1,Fire,12,40:1,41:2;2,Ice,8,50:3"
-> { global = { selectedLoadoutId = 2, spendable = 500, banked = 120, maximumPermanentEchoes = 6,
                pools = { shard = {spendable = 10, banked = 0}, essence = {spendable = 3, banked = 1}, artisan = {spendable = 0, banked = 0} } },
     loadouts = { { id = 1, name = "Fire", points = 12, nodes = { {nodeId = 40, rank = 1}, {nodeId = 41, rank = 2} } },
                  { id = 2, name = "Ice",  points = 8,  nodes = { {nodeId = 50, rank = 3} } } } }
```

## SS 4 — SEND_CREATED_LOADOUT {#ss-4}

Family `Loadouts`, mode `event`. A loadout was created. Source: `skillTree_service.lua:139`; the PE handler is empty and the body is **not specified**.

**Returns** `{ raw = body }`, whatever the body is (even a non-string or an empty text). Never rejects.

## SS 5 — SEND_UPDATED_LOADOUT {#ss-5}

Family `Loadouts`, mode `event`. A loadout was updated. Source: `skillTree_service.lua:135`; the PE handler is empty and the body is **not specified**.

**Returns** `{ raw = body }`. Never rejects.

## SS 6 — SEND_SKILL_TREE_UPDATE_SPELL_CAST_RESULT {#ss-6}

Family `Loadouts`, mode `event`. The result of applying the skill-tree changes. Source: `skillTree_service.lua:143`; PE calls `ProjectEbonhold.SkillTree.OnApplyChangesResult(nil, ok)` (`skillTree.lua:1317`).

**Body.** `"1"` = the changes were applied, `"0"` = they failed.

**Returns** `{ success = boolean }`.

**Rejects.** `nil, "bad_flag"` for any other body (including `nil`, an empty text or `"01"`). PE treats such a body as a failure; EbonAPI rejects it, as its built-in state does, so that a malformed body stays distinguishable from a real refusal. Returning `{ success = false }` instead would restore PE's behaviour.

```text
"1" -> { success = true }      "0" -> { success = false }      "2" -> nil, "bad_flag"
```

## SS 9 — SEND_INSTANCE_ENTERED {#ss-9}

Family `Instance`, mode `event`. The player entered a dungeon that has a follow-up. Source: `modules/instanceFollowup/instance_followup_service.lua:11` (PE looks the id up in `addon.INSTANCE_FOLLOWUP_DATA` and prints the bosses).

**Body.** The dungeon id, as a number.

**Returns** `{ dungeonId = number }`.

**Rejects.** `nil, "not a number"` when the body is not a string or not numeric.

```text
"249" -> { dungeonId = 249 }
```

## SS 10 — SEND_INSTANCE_ENCOUNTERS_COMPLETED {#ss-10}

Family `Instance`, mode `event`. The encounters already completed in the current dungeon. Source: `instance_followup_service.lua:28` (PE ignores it when it has no current dungeon id).

**Body.** Encounter ids separated by `,`.

**Returns** `{ encounters = { number, ... } }`, in body order. A non-numeric item is skipped (as PE does). An empty body gives `{ encounters = {} }`.

**Rejects.** `nil, "not a string"`.

```text
"1,2,x,5" -> { encounters = { 1, 2, 5 } }
```

## SS 11 — SEND_INSTANCE_ENCOUNTERS_HIDE {#ss-11}

Family `Instance`, mode `event`. Hide the encounter follow-up (PE resets its current dungeon id to `nil`). Source: `instance_followup_service.lua:79`. The body is **not specified** (PE does not read it).

**Returns** `{ raw = body }`. Never rejects.

## SS 12 — SEND_JUNK_SOLD {#ss-12}

Family `RunDeath`, mode `event`. Junk items were sold. Sources: `modules/itemUtils/item_utils_service.lua:16` and `modules/scrap/scrap_service.lua:274`.

**Two handlers in PE.** Both register on this opcode. The item-utils one reads the body `<itemsSold>|<copper>` (an empty body means the sale failed); the scrap one does not read the body, it only refreshes the scrap button. PE keeps one handler per opcode (`ServerHandlers[id] = fn`, `projectebonhold.lua:352`): the last one registered wins, and the load order was not verified. EbonAPI registers a single decoder that understands the item-utils form and keeps everything else as raw text. The built-in state of EbonAPI has no parser for this opcode.

**Body.** `<itemsSold>|<copper>`: two integers, the number of items sold and the copper earned.

**Returns**

| Case | Value |
| --- | --- |
| body matches `^(%d+)\|(%d+)$` | `{ sold = number, copper = number }` (copper is in copper coins) |
| any other body, including `""` | `{ raw = body }` |

**Rejects.** `nil, "not a string"` only when the body is not a string.

```text
"12|34500" -> { sold = 12, copper = 34500 }      "" -> { raw = "" }
```

## SS 13 — SEND_PLAYER_RUN_DATA {#ss-13}

Family `RunDeath`, mode `event`. The numbers of the current run: Soul Points, resurrections, rerolls, banishes, freezes, shards. Source: `modules/playerRun/player_run_service.lua:475`, parser `ParsePlayerRunData :225`. PE asks with CS 14 (`player_run_ui.lua:2150`).

**Body.** Fields separated by `;`. PE accepts 25-, 21-, 20-, 19-, 18-, 16-, 15- and 14-field forms and rejects any other count. Field order:

| # | Field | Notes |
| --- | --- | --- |
| 1 | `soulPoints` | |
| 2 | `soulPointsMax` | |
| 3 | `acceptedRezs` | |
| 4 | `acceptedRezsMax` | |
| 5 | `countCanSelfRezs` | always 0 now |
| 6 | `selfRezsMax` | always 0 now |
| 7 | `classRezs` | |
| 8 | `classRezsMax` | |
| 9 | `avoidedFatalAttacks` | |
| 10 | `avoidedFatalAttacksMax` | always 0 now |
| 11 | `nbResetAvoided` | paid resurrections used this run |
| 12 | `costNextReset` | Soul Ash cost of the next paid resurrection |
| 13 | `usedRerolls` | |
| 14 | `totalRerolls` | |
| 15 | `remainingBanishes` | |
| 16 | `catchupMultiplierPct` | percent |
| 17 | `usedFreezes` | |
| 18 | `totalFreezes` | |
| 19 | `hasReachedMaxLevel` | `0` or `1` |
| 20 | `soulShards` | |
| 21 | `soulShardsBonusPct` | percent |
| 22 | `paidRezAvailable` | `1` = affordable |
| 23 | `costNextResetShards` | Soul Shard cost of the next paid resurrection |
| 24 | `banksUsedWeek` | graveyard offerings used this week |
| 25 | `banksMaxWeek` | graveyard offerings per week |

PE's own comment on the 25-field form (2026-09-17): fields 10-11 and 22-23 describe the paid resurrections, fields 24-25 the graveyard offerings, and fields 4-5 (Undying Spark) are always 0 now. The "always 0" marks in the table (fields 5, 6 and 10) are the ones EbonAPI's reading of the body states; do not build logic on fields 4 to 6 and 10.

**Returns** one table with the 25 names above as keys, plus `fieldCount`:

- every field is a number (`0` when missing, empty or not numeric), **except** `hasReachedMaxLevel` and `paidRezAvailable`, which are booleans (`true` only for exactly `1`);
- `fieldCount` (number) = how many fields the body had (14, 15, 16, 18, 19, 20, 21 or 25);
- a shorter body leaves the missing trailing fields at `0` / `false`; with **14** fields, `remainingBanishes` is `1` instead (the old format had no such field);
- the values are the **raw** wire fields: PE derives `countCanAcceptedRezs = max - used` and similar values, and EbonAPI does not here.

**Rejects**

| Reason | Condition |
| --- | --- |
| `"not a string"` | body not a string |
| `"unsupported field count N"` | the number of `;`-separated fields (N) is not one of the eight counts. A trailing `;` counts as one more (empty) field |
| `"empty field I"` | count is not 25 and field I (1-based) is empty; the first one is reported. Shorter forms need every field non-empty (PE pattern `[^;]+`). The 25-field form accepts empty fields and reads them as 0 |

A non-empty text that is not a number is read as `0`, not rejected.

**Difference with the built-in state.** See the [table](#differences-with-the-built-in-state-of-ebonapi): field 5 is named `selfRezs` there, the count is not limited to eight values, and derived values are added.

```text
"5;10;1;3;0;0;0;0;2;0;1;50;2;6;1;150;0;3;0"      (19 fields)
-> { soulPoints = 5, soulPointsMax = 10, acceptedRezs = 1, acceptedRezsMax = 3, ..., usedRerolls = 2, totalRerolls = 6,
     remainingBanishes = 1, catchupMultiplierPct = 150, usedFreezes = 0, totalFreezes = 3, hasReachedMaxLevel = false,
     soulShards = 0, soulShardsBonusPct = 0, paidRezAvailable = false, costNextResetShards = 0,
     banksUsedWeek = 0, banksMaxWeek = 0, fieldCount = 19 }
```

## SS 14 — SEND_PLAYER_SOUL_POINTS_MULTIPLIER {#ss-14}

Family `RunDeath`, mode `event`. The Soul Ash multiplier. Source: `player_run_service.lua:480`. PE asks with CS 15 (`player_run_ui.lua:2151`).

**Body.** The multiplier as a number.

**Returns** `{ multiplier = number }` (`tonumber` of the body: decimals and signs are accepted).

**Rejects**

| Reason | Condition |
| --- | --- |
| `"empty body"` | body not a string, or `""` |
| `"not a number"` | `tonumber(body)` fails |

PE ignores an empty body and reads a non-number as `0`; EbonAPI rejects both so that a bad body is visible. The built-in state ignores an empty body without a rejection.

```text
"1.5" -> { multiplier = 1.5 }      "" -> nil, "empty body"      "abc" -> nil, "not a number"
```

## SS 15 — SEND_PLAYER_UPDATED_COMMITTED_SOUL_POINTS {#ss-15}

Family `RunDeath`, mode `event`. The Soul Ash totals, and since 2026-09 the other currency pools. Source: `modules/skillTree/skillTree_service.lua:162`; PE calls `SkillTree.UpdateTotalSoulPoints`.

**Body.** Every run of digits is one number (`%d+`); any non-digit separates them. Signs and decimals are **not** read (`-5` reads as `5`, `1.5` as two numbers). Order: `[1]` spendable, `[2]` committed; with **8 numbers**, spendable/banked pairs follow: shard `[3,4]`, essence `[5,6]`, artisan `[7,8]`.

**Returns**

```text
{ spendable = number, committed = number,
  pools = { shard = {spendable, banked}, essence = {spendable, banked}, artisan = {spendable, banked} } }  -- pools only with 8 numbers or more
```

With 3 to 7 numbers, `pools` is absent and the extra numbers are ignored. Beyond 8 numbers, numbers after the eighth are ignored.

**Rejects.** `nil, "not a string"` (not a string); `nil, "need spendable and committed"` (fewer than 2 numbers). PE ignores such a body.

**Difference with the built-in state.** The built-in parser expects `digits,digits` at the start and checks that each Soul Ash value fits in 64 bits (`out_of_range`); this decoder does neither. Values above 2^53 lose precision here (they are Lua numbers).

```text
"500,120"                      -> { spendable = 500, committed = 120 }
"500,120,10,0,3,1,0,0"         -> { spendable = 500, committed = 120, pools = { shard = {spendable = 10, banked = 0}, essence = {spendable = 3, banked = 1}, artisan = {spendable = 0, banked = 0} } }
```

## SS 21 — SEND_PLAYER_ITEMS_SAVED {#ss-21}

Family `RunDeath`, mode `event`. The items saved by the knowledge base after a death. Source: `modules/knowledgeBase/knowledgeBase_service.lua:12`. PE asks with CS 20 (`knowledgeBase_service.lua:56`) and recovers an item with CS 19 (`:79`).

**Body.** Objects separated by `;`, each `guid,entry,count` (pattern `^([^,]+),([^,]+),([^,]+)$`). An empty body is a valid empty list.

**Returns** `{ items = { { guid = string, entry = number, count = number }, ... } }`. `guid` stays text. A chunk that does not have exactly three fields, or whose `entry` or `count` is not a number, is silently skipped.

**Rejects.** `nil, "not a string"`.

```text
"0x4000000000123,6948,1;0x4000000000124,2589,20" -> { items = { { guid = "0x4000000000123", entry = 6948, count = 1 }, { guid = "0x4000000000124", entry = 2589, count = 20 } } }
```

## SS 100 — SEND_CONTENT_VOID_STORAGE {#ss-100}

Family `VoidStorage`, mode `event`. The content of one void storage tab. Source: `modules/voidStorage/voidStorage_service.lua:16` (PE writes `VoidStorageService.voidStorageItems[tab][slot] = {entry, count}` and refreshes `VoidStorageFrame`; it also prints a "Loaded" line at each message, `voidStorage_service.lua:~60`). PE announces the open tab with CS 50 and asks a tab with CS 52.

**Body.** `tabIndex;itemEntry;count;itemEntry;count;...`, separated by `;`. `tabIndex` is 1 or more. Each `itemEntry;count` pair is one slot; the slot number is the rank of the pair (1-based).

**Returns**

| Case | Value |
| --- | --- |
| empty body `""` | `{ tab = nil, items = {}, empty = true }`: PE empties the **currently open** tab, which the body does not name, so `tab` is `nil` |
| otherwise | `{ tab = number, items = { { slot = number, entry = number, count = number }, ... } }` |

- A pair with a non-numeric `entry` or `count` (or a last `entry` with no `count`) is **skipped but still takes its slot number**, as in PE: slots are not renumbered.
- A tab alone (`"2"`) gives `{ tab = 2, items = {} }`.
- `tab` is read with `tonumber` and compared to 1: a decimal such as `1.5` is accepted as is.

**Rejects.** `nil, "not a string"`; `nil, "invalid tab index"` when the first part is not a number or is below 1 (`0` included).

```text
"1;6948;1;x;3;2589;20" -> { tab = 1, items = { { slot = 1, entry = 6948, count = 1 }, { slot = 3, entry = 2589, count = 20 } } }
```

## SS 520 — SEND_GM_TICKET_CREATE_RESULT {#ss-520}

Family `GmTicket`, mode `event`. The result of a custom GM ticket. Source: `modules/customTicket/customTicket.lua:60` (PE calls `GetGMTicket()` on success). The ticket text goes out with CS 320 (`customTicket.lua:51`).

**Body.** Pattern `^([^,]+),?(.*)$`: `OK,<ticket id>` or `FAIL,<reason>`. Any status other than exactly `OK` (case-sensitive) is a failure. Everything after the first comma is the detail, commas included.

**Returns**

| Field | Type | Present |
| --- | --- | --- |
| `ok` | boolean | always; `true` only when the status is `OK` |
| `status` | string | always; the text before the first comma |
| `ticketId` | number or `nil` | only when `ok`; `nil` if the detail is missing or not numeric |
| `reason` | string | only when not `ok`: the text after the comma, or the status itself when there is none (as PE does) |

**Rejects.** `nil, "not_a_string"` (not a string); `nil, "bad_format"` when there is no status (empty body, or a body starting with a comma).

```text
"OK,4521"        -> { ok = true,  status = "OK",   ticketId = 4521 }
"FAIL,Too long"  -> { ok = false, status = "FAIL", reason = "Too long" }
"BUSY"           -> { ok = false, status = "BUSY", reason = "BUSY" }
```

## SS 800 — SEND_CHECKPOINTS_DATA {#ss-800}

Family `Checkpoints`, mode `event`. The waystones the account (and the group) discovered. Source: `modules/checkpoint/checkpoint_service.lua:337`, parser `ParseCheckpointData :257`. PE asks with CS 800 (`checkpoint_service.lua:279`) at login, on a group change and when the map opens.

**Body.** Tokens separated by `;`, whitespace removed inside each token. `<id>` = waystone discovered by the account; `g<id>` = dungeon waystone found by a group member (usable while grouped). An empty body is a valid empty result. A token that is not numeric after the optional `g` is ignored (as PE does); the `g` is lowercase only.

**Returns** `{ discovered = { [id] = true, ... }, dungeon = { [id] = true, ... } }`: sets keyed by numeric waystone id.

**Difference with PE.** PE keeps **one** table whose value is `true` or `"group"` (a later token for the same id wins). EbonAPI keeps two separate sets, so an id may be in both.

**Rejects.** `nil, "not_a_string"`.

```text
"12; 15;g40" -> { discovered = { [12] = true, [15] = true }, dungeon = { [40] = true } }
```

## SS 900 — SEND_PLAYER_IS_BLOCKED {#ss-900}

Family `RunDeath`, mode `event`. The server says the player is stuck: PE marks the player blocked and shows the death frame (the "Unstuck" button then sends CS 202). Source: `modules/playerRun/deathFrame.lua:1069`. The body is **not specified** (not read).

**Returns** `{ raw = body }`. Never rejects.

## SS 950 — SEND_RAID_BOSS_OVERFLOW_HEALTH {#ss-950}

Family `Instance`, mode `event`. The overflow health pool of raid bosses. Source: `modules/overflowHealth/overflow_health_service.lua:70` (an answer to CS 1310, sent with the unit GUID, `:63`).

**Body.** Pairs `GUIDHEX:pool` (pattern `([^:;]+):(%d+)`), separated by `;`. A leading `*` means "clear the cache first, then read the rest". A pool of `0` means the unit has no reserve.

**Returns** `{ clear = boolean, entries = { { guid = string, pool = number }, ... } }`. `clear` is `true` only when the body starts with `*` (only the first character counts). Text that does not match the pattern is skipped.

**Rule.** The GUID is assumed to contain no `:` (deduced from the pattern, not verified): a `:` inside the GUID would shift the pairing.

**Rejects.** `nil, "not a string"`.

```text
"*0xF130001234:5000;0xF130001235:0" -> { clear = true, entries = { { guid = "0xF130001234", pool = 5000 }, { guid = "0xF130001235", pool = 0 } } }
```

## SS 1293 — SEND_INSTANCE_TRACKER {#ss-1293}

Family `Instance`, mode `event`. The instance tracker: the bosses of the current dungeon or raid, the Torment level and the rewards. Source: `modules/instanceTracker/instance_tracker.lua:385`, parser `Parse :366`, format comment `:12-15`. PE asks with CS 1293 (`instance_tracker.lua:414`) 0.5 s after entering the world or a group change, only inside an instance.

**Body.** Nine fields separated by `|`:

```text
name|raid|torment|cleared|soulShards|orbs|cacheItem|cacheItemLevel|bosses
```

`bosses` is a list separated by `;`, each `name~dead~looted`. A boss name cannot contain `|`, `;` or `~`.

**Returns**

| Case | Value |
| --- | --- |
| body `""`, or no boss in the list (PE also hides then) | `{ hidden = true }` |
| otherwise | the table below |

| Field | Type | Meaning |
| --- | --- | --- |
| `name` | string | instance name (`""` if missing) |
| `raid` | boolean | `true` when field 2 is exactly `"1"` |
| `torment` | number | Torment level; `0` if unreadable |
| `cleared` | boolean | `true` when field 4 is exactly `"1"` |
| `soulShards` | number | Soul Shards reward; `0` if unreadable. **`-1` = the raid clear is already paid this week** |
| `alreadyPaid` | boolean | `true` when `soulShards` is `-1` (the value `-1` is kept in `soulShards`) |
| `orbs` | number | `0` if unreadable |
| `cacheItem` | number | item id of the cache; `0` if unreadable |
| `cacheItemLevel` | number | `0` if unreadable |
| `bosses` | list | `{ name = string, dead = boolean, looted = boolean }`, in body order; `dead` and `looted` are `true` only for exactly `"1"`. A boss with an empty name is skipped |

**Rules.** The sign of `soulShards` depends on the server. Fewer than 9 fields is accepted: missing numbers read `0`, and a missing boss list gives `{ hidden = true }`.

**Rejects.** `nil, "not a string"`.

```text
"Naxxramas|1|3|0|40|5|49426|251|Anub'Rekhan~1~0;Faerlina~0~0"
-> { name = "Naxxramas", raid = true, torment = 3, cleared = false, soulShards = 40, alreadyPaid = false, orbs = 5,
     cacheItem = 49426, cacheItemLevel = 251,
     bosses = { { name = "Anub'Rekhan", dead = true, looted = false }, { name = "Faerlina", dead = false, looted = false } } }
```

## See also

- [Decoders](../guides/decoders.md): how to subscribe, the modes, the rejection record
- [Decoders catalog](decoders.md): all the decoders by family
- [Echo decoders](decoders-echoes.md), [World decoders](decoders-world.md), [Systems decoders](decoders-systems.md)
- [Server messages](../guides/server.md) and [Echo and run state](../guides/echo-state.md): the getters and events fed by EbonAPI's own parsers
- [Opcodes](opcodes.md): the SS and CS numbers
- [Handle](handle.md): `SubscribeServer`, `UnsubscribeServer`, `ServerState`
- [Errors](errors.md): the `SERVER.BODY_REJECTED` problem
