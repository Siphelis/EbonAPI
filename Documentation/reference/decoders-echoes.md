# Echo decoders

Field-by-field catalog of the 13 decoders of the `Echoes` and `EchoLoadouts` families: what the server sends in each `SEND_*` message, what the decoder gives you, and when it refuses a body.

Nothing here runs by itself. A body is decoded only when someone asks: an addon subscribed with `Handle:SubscribeServer`, or a call to a getter (`Handle:ServerState`) for the decoders in **state** mode. See the [decoders guide](../guides/decoders.md) for how to use them and the [catalog home](decoders.md) for the other families.

## At a glance

| SS | PE name | Family | Mode | State event / getter |
| --- | --- | --- | --- | --- |
| [16](#ss-16) | `SEND_PLAYER_PERK_CHOICE` | Echoes | state | `SERVER_OFFER`, `GetOffer`, `GetPending` |
| [18](#ss-18) | `SEND_PLAYER_PERK_GRANTED` | Echoes | state | `SERVER_PERKS`, `GetOwned`, `GetLocked` |
| [32](#ss-32) | `SEND_PLAYER_SPEC_INDEX` | Echoes | event | none |
| [103](#ss-103) | `SEND_BANISH_REPLACEMENT_PERK` | Echoes | event | none |
| [104](#ss-104) | `SEND_FREEZE_PERK_RESULT` | Echoes | event | none |
| [1000](#ss-1000) | `SEND_PLAYER_PERK_SELECTION_RESULT` | Echoes | event | none |
| [1220](#ss-1220) | `SEND_ORB_CHARGES` | Echoes | state | `SERVER_ORBS`, `GetOrbs` |
| [1224](#ss-1224) | `SEND_PERK_BANISHED` | Echoes | state | read with `Handle:ServerState` (no dedicated event or getter) |
| [530](#ss-530) | `SEND_ECHO_DISCOVERY` | EchoLoadouts | state | `SERVER_CATALOG`, `GetCatalog` |
| [531](#ss-531) | `SEND_ECHO_LOADOUTS_SHARED` | EchoLoadouts | event | none |
| [540](#ss-540) | `SEND_PERK_LOADOUTS` | EchoLoadouts | state | `SERVER_BUILDS` (parsed by `State.parseBuildList`) |
| [541](#ss-541) | `SEND_PERK_LOADOUT_RESULT` | EchoLoadouts | event | `SERVER_RESULT` (parsed by the build-ack handler in `State`) |
| [542](#ss-542) | `SEND_PERK_LOADOUT_ACTIVE` | EchoLoadouts | event | `SERVER_BUILD_ACTIVE` (parsed by the build-active handler in `State`) |

The SS number is the opcode the server sends; the PE name is the constant in ProjectEbonhold. Every handler listed below is in `Interface/AddOns/ProjectEbonhold/` (written `PE/` in this page); each opcode has exactly one handler there.

## Rules shared by all thirteen

- **Pure decoders.** Raw body in, table out, or `nil, "reason"`. Nothing is read from ProjectEbonhold at run time and no decoder talks to the game.
- **Not a string.** Any body that is not a string gives `nil, "not_a_string"`. It is not repeated in each section.
- **Rejections.** A `nil, reason` result is rejected without raising an error and reported as the problem `SERVER.BODY_REJECTED` (with the opcode, the reason, the decoder name and the first 60 characters of the body). An error raised inside a decoder is caught and reported; subscribers see nothing.
- **Modes.** In **state** mode the last decoded value stays available: a late subscriber, or `Handle:ServerState(...)`, gets it at once. **event** decoders only call the subscribers that are listening when the message arrives.
- **Numbers.** "Number" means what Lua's `tonumber` accepts, unless a pattern says digits only. Numeric fields are never clamped, except where noted.
- **Pure decoding is stricter or looser than PE in places.** Each section ends with the differences from ProjectEbonhold ("PE differences") and, where `Server/State.lua` also reads the same message, the differences from that parser.

---

## SS 16: SEND_PLAYER_PERK_CHOICE {#ss-16}

The echo choice currently offered to the player (the cards), plus the pending reroll count and the spec draw. **Mode: state.** Family `Echoes`.

**PE source:** `PE/modules/perks/perks_service.lua:118` (handler `:118-196`; the "4 cards, drop the last" rule is at `:197`, reason not read). The matching request is CS 16 (empty body); CS 349 (memory draw) is probably answered by this message (not confirmed).

**Body:** `["N|"]card{";"card}[";S,<n>"]`

| Part | Form | Meaning |
| --- | --- | --- |
| `N\|` prefix | `^(%d+)\|(.+)$` | pending rolls. Read only if `N > 0` |
| `card` | `spellId,quality,flag[,memoryRemaining]` | one offered echo |
| `S,<n>` | `^S,(%d+)$` | spec draw; `n = 0` is the level 10 spec choice |

Flags: `0` normal, `1` frozen, `2` carried over, `3` memory card (the 4th field is then the remaining memory).

**Returns:**

| Field | Type | Present | Meaning |
| --- | --- | --- | --- |
| `choices` | list | always | the cards, in body order; empty list = "no choice offered" |
| `choices[i].spellId` | number | per card | spell id |
| `choices[i].quality` | number | per card | quality tier, as sent |
| `choices[i].flag` | number | per card | raw flag (`0` if the flag field is empty or not a number) |
| `choices[i].frozen` | boolean | per card | `flag == 1` |
| `choices[i].carried` | boolean | per card | `flag == 2` |
| `choices[i].memory` | boolean | per card | `flag == 3` |
| `choices[i].memoryRemaining` | number or nil | only if `flag == 3` and the 4th field is a number | remaining memory |
| `pendingRolls` | number or nil | only if the prefix `N > 0` | pending reroll count |
| `specDraw` | table or nil | only if an `S,n` entry exists | `{ chosen = n }` |
| `droppedFourth` | `true` or nil | only if exactly 4 cards were read | the fourth card was removed |

**Rules and traps:**

- An empty body is **valid**: `{ choices = {} }` (no choice pending).
- Cards are skipped when the id is not a number or is `0`, or the quality is not a number. A card needs at least `id,quality`; with fewer than 3 fields the flag is `0`. A card with more than 4 fields is skipped.
- The prefix is read only when `N > 0`. A body starting with `0|` is **not** stripped (PE does the same): the first card, glued to the `0|`, is lost. Same decoding as PE, on purpose.
- If exactly 4 cards were read, the last one is removed and `droppedFourth = true` (PE does this too). Five cards or more are not touched.
- A `S,n` entry sets `specDraw` and counts as valid even with no card: the body `S,0` gives `{ choices = {}, specDraw = { chosen = 0 } }`.

**Rejections:**

| Reason | Condition |
| --- | --- |
| `no_card` | the body is not empty but holds no readable card and no `S,n` entry |

**PE differences:** PE clears the current choice without any error when the body has no card. Here it is a rejection, and the previous state value stays.

**State:** `SERVER_OFFER` carries the whole table (a copy); `GetOffer()` returns a copy of it; `GetPending()` returns `pendingRolls` (nil when absent). See the [echo state guide](../guides/echo-state.md).

**Example:**

```lua
-- body: "2|5001,2,0;5002,3,1;5003,1,3,40"
{
  pendingRolls = 2,
  choices = {
    { spellId = 5001, quality = 2, flag = 0, frozen = false, carried = false, memory = false },
    { spellId = 5002, quality = 3, flag = 1, frozen = true,  carried = false, memory = false },
    { spellId = 5003, quality = 1, flag = 3, frozen = false, carried = false, memory = true, memoryRemaining = 40 },
  },
}
```

---

## SS 18: SEND_PLAYER_PERK_GRANTED {#ss-18}

The echoes the player owns. **Mode: state.** Family `Echoes`.

**PE source:** `PE/modules/perks/perks_service.lua:288` (handler `:288-380`). Request: CS 18 (empty body).

**Body:** `maxSlots{";"perk}` with `perk = spellId,stack,maxStack[,quality,locked]`. An entry has 3 or 5 fields (`locked` `1` means locked).

**Returns:**

| Field | Type | Present | Meaning |
| --- | --- | --- | --- |
| `maxSlots` | number or nil | nil only for an empty body | first field, as sent (no clamping) |
| `perks` | list | always | all entries, in body order, locked ones included |
| `perks[i].spellId` | number | per entry | spell id |
| `perks[i].stack` | number | per entry | current stack |
| `perks[i].maxStack` | number | per entry | maximum stack |
| `perks[i].quality` | number | per entry | quality; `0` for the 3-field form (or a non-numeric quality) |
| `perks[i].locked` | boolean | per entry | `true` only when the 5th field is `1`; `false` for the 3-field form |

**Rules and traps:**

- An empty body (or one with no segment) is valid: `{ perks = {} }`, `maxSlots` is nil.
- Empty segments between `;` are skipped, so the first non-empty segment is always taken as `maxSlots`.
- Entries that are unreadable (not exactly 3 or 5 comma separated fields, or a non-numeric id, stack or maxStack) are skipped silently.

**Rejections:**

| Reason | Condition |
| --- | --- |
| `bad_max_slots` | the first segment is not a number (PE just ignores it) |

**PE differences:** PE keeps `maxSlots` only when it is greater than 0; here the raw value is kept. PE repeats an entry `stack` times in `grantedPerks` (with `stack = 1` each), drops spell ids that have no name (`GetSpellInfo`), and keeps locked echoes in a separate list. The decoder does none of this: one entry per body entry, locked flagged in place.

**State:** `SERVER_PERKS` carries `{ maxSlots, owned, locked }` (the entries split on `locked`). `GetOwned()` returns `{ maxSlots, perks = <not locked> }` and `GetLocked()` returns `{ maxSlots, perks = <locked> }`.

**Example:**

```lua
-- body: "6;5001,2,5;5002,1,3,2,1"
{
  maxSlots = 6,
  perks = {
    { spellId = 5001, stack = 2, maxStack = 5, quality = 0, locked = false },
    { spellId = 5002, stack = 1, maxStack = 3, quality = 2, locked = true },
  },
}
```

---

## SS 32: SEND_PLAYER_SPEC_INDEX {#ss-32}

The index of the player's selected spec. **Mode: event.** Family `Echoes`.

**PE source:** `PE/modules/spec/spec_service.lua:42` (`:29-43`). It feeds `ProjectEbonhold.Spec.UpdateSelectedSpec` (`spec/spec.lua:300`); it is the answer to CS 23 / CS 24.

**Body:** the spec index in decimal.

**Returns:** `{ index = n }`, `n` an integer from 1 to 5.

**Rejections:**

| Reason | Condition |
| --- | --- |
| `bad_index` | not a number, below 1, above 5, or not a whole number |

**PE differences:** PE ignores a bad index silently; here it is a rejection.

**Example:** `"3"` gives `{ index = 3 }`; `"6"` gives `nil, "bad_index"`.

---

## SS 103: SEND_BANISH_REPLACEMENT_PERK {#ss-103}

The reply to a banish request: the card that replaces the banished one. **Mode: event.** Family `Echoes`.

**PE source:** `PE/modules/perks/perks_service.lua:390` (`:390-440`). Request: CS 203 (card index 0..2).

**Body:** `spellId,quality`, or `spellId` alone (old format, quality `0`). An empty body or an id of `0` means the banish was refused.

**Returns:**

| Field | Type | Present | Meaning |
| --- | --- | --- | --- |
| `ok` | boolean | always | `true` when a replacement was given |
| `spellId` | number or nil | only if `ok` | the replacement spell id |
| `quality` | number | always | replacement quality; `0` on refusal and for the old format |

**Rules and traps:**

- Only the first comma splits the body: `"5,2,3"` has quality `"2,3"` and is rejected as `bad_quality`.
- Checks run in this order: spell id readable, quality readable, then `spellId == 0`. So `"0"` is a refusal, but `"0,abc"` is `bad_quality`.

**Rejections:**

| Reason | Condition |
| --- | --- |
| `bad_spell_id` | the part before the first comma (or the whole body) is not a number |
| `bad_quality` | the part after the first comma is not a number (including empty, as in `"5,"`) |

**PE differences:** PE handles the message only when it is waiting for a banish (it keeps that state). The decoder has no such state: deciding whether the message is expected is up to the subscriber.

**Example:** `"5001,2"` gives `{ ok = true, spellId = 5001, quality = 2 }`; `""` and `"0"` give `{ ok = false, quality = 0 }`.

---

## SS 104: SEND_FREEZE_PERK_RESULT {#ss-104}

The result of a freeze request. **Mode: event.** Family `Echoes`.

**PE source:** `PE/modules/perks/perks_service.lua:466` (`:466-480`). Request: CS 207 (card index 0..2).

**Body:** `"1"` means the freeze is confirmed; anything else (including empty) is a failure.

**Returns:** `{ ok = <boolean> }`. `ok` is true only for the exact string `"1"`.

**Rejections:** none besides `not_a_string`.

**Example:** `"1"` gives `{ ok = true }`; `"0"` gives `{ ok = false }`.

---

## SS 1000: SEND_PLAYER_PERK_SELECTION_RESULT {#ss-1000}

The result of choosing a card. **Mode: event.** Family `Echoes`.

**PE source:** `PE/modules/perks/perks_service.lua:247` (`:247-290`). Request: CS 17 (spell id).

**Body:** a number; `1` or more means the choice was accepted.

**Returns:**

| Field | Type | Meaning |
| --- | --- | --- |
| `ok` | boolean | `count >= 1` |
| `count` | number | the number, as sent |

**Rejections:**

| Reason | Condition |
| --- | --- |
| `not_a_number` | the body is not a number (empty included) |

**PE differences:** PE compares strings (`body >= "1"`); the decoder compares numbers. `"10"` and `"2"` agree, but a body such as `"abc"` is accepted by PE and rejected here.

**Example:** `"1"` gives `{ ok = true, count = 1 }`; `"0"` gives `{ ok = false, count = 0 }`.

---

## SS 1220: SEND_ORB_CHARGES {#ss-1220}

The charges of the Orb of Lost Memories. **Mode: state.** Family `Echoes`.

**PE source:** `PE/modules/perks/orb_of_lost_memories.lua:734` (`:734-760`; `strsplit(",")` at `:744`). Request: CS 1220 (empty body).

**Body:** `charges[,appliedDelta[,pendingOffers]]`

**Returns:**

| Field | Type | Present | Meaning |
| --- | --- | --- | --- |
| `charges` | number | always | orb charges |
| `appliedDelta` | number or nil | nil when absent, empty or not a number | change applied by the last operation (PE uses `0`) |
| `pendingOffers` | number or nil | only if the body has a third field | pending offers; `0` when that third field is empty or not a number; nil when there is no third field |

**Rules and traps:**

- The third field counts as present when the body holds two commas. `"5,2"` has no `pendingOffers`; `"5,2,"` and `"5,2,x"` give `pendingOffers = 0`; `"5,,3"` gives `appliedDelta = nil, pendingOffers = 3`.
- Fields after the third are ignored.

**Rejections:**

| Reason | Condition |
| --- | --- |
| `empty` | the body is empty (PE ignores an empty body too) |
| `bad_charges` | the first field is not a number |

**PE differences:** PE sets charges to `0` when the first field is not a number; the decoder rejects it. PE uses `0` for a missing delta; the decoder leaves nil.

**State:** `SERVER_ORBS` carries the table; `GetOrbs()` returns a copy.

**Example:** `"3,-1,2"` gives `{ charges = 3, appliedDelta = -1, pendingOffers = 2 }`; `"3"` gives `{ charges = 3 }`.

---

## SS 1224: SEND_PERK_BANISHED {#ss-1224}

The echoes the player has banished. **Mode: state.** Family `Echoes`.

**Body:** spell ids separated by commas, for example `"5001,5002"`. An empty body is valid.

**Returns:** `{ banished = { spellId, ... } }`, in body order. Entries that are not numbers, or that are 0 or less, are skipped without error.

**Rejections:** none besides `not_a_string`.

**Example:** `"5001,abc,0,5002"` gives `{ banished = { 5001, 5002 } }`; `""` gives `{ banished = {} }`.

---

## SS 530: SEND_ECHO_DISCOVERY {#ss-530}

The echoes the player has discovered (the catalog), with how many times each was found and whether its tome is disabled. **Mode: state.** Family `EchoLoadouts`.

**PE source:** `PE/modules/perks/perks_service.lua:508` (`:508-530`). It replaces `Perks.discoveredEchoes` and `ProjectEbonholdDB.echoDiscovery[charKey]`. Request: CS 330 (empty body); CS 347 (tome toggle) is answered by this message.

**Body:** `entry{","entry}` with `entry = spellId[:count[:enabled]]`, matched by `^(%d+):?(%d*):?(%d*)$`. `enabled` set to `0` means the tome is disabled.

**Returns:**

| Field | Type | Meaning |
| --- | --- | --- |
| `entries` | list | `{ spellId, count, enabled }` per entry, body order |
| `entries[i].count` | number | the count, `1` when missing or empty |
| `entries[i].enabled` | boolean | `false` only when the third field is exactly `0` |
| `counts` | table | `[spellId] = count` |
| `disabled` | table | `[spellId] = true` for each entry with `enabled == false` |

**Rules and traps:**

- An empty body is valid: all three tables empty.
- Unreadable entries (anything not matching the pattern) are skipped.
- `"12::0"` is a disabled echo with count `1`. A count of `0` is kept as `0`.
- If an id appears twice, both stay in `entries`; in `counts` the last one wins; in `disabled` any disabled one counts.

**Rejections:**

| Reason | Condition |
| --- | --- |
| `no_entry` | the body is not empty but no entry is readable (PE would produce an empty list) |

**State:** `SERVER_CATALOG` carries the table; `GetCatalog()` returns a copy.

**Example:**

```lua
-- body: "5001,5002:3,5003:1:0"
{
  entries = {
    { spellId = 5001, count = 1, enabled = true },
    { spellId = 5002, count = 3, enabled = true },
    { spellId = 5003, count = 1, enabled = false },
  },
  counts = { [5001] = 1, [5002] = 3, [5003] = 1 },
  disabled = { [5003] = true },
}
```

---

## SS 531: SEND_ECHO_LOADOUTS_SHARED {#ss-531}

The echo builds shared by other players. **Mode: event.** Family `EchoLoadouts`.

**PE source:** `PE/modules/perks/perks_service.lua:612` (`:612-640`; echo parsing `DeserializeEchoes` at `:581`). Requests: CS 331 (class filter), CS 332 (publish), CS 333 (unpublish).

**Body:** `build{";"build}`

- `build = author|name|CLASS|echo{,echo}`. The old format has no class: `author|name|echoes`.
- `echo = id.quality[.stacks[.avoid]]`, matched by `^(%d+)%.(%d+)%.?(%d*)%.?(%d*)$`.

**Returns:** `{ loadouts = { ... } }`, each build:

| Field | Type | Present | Meaning |
| --- | --- | --- | --- |
| `author` | string | always | may be empty |
| `name` | string | always | never empty (builds without a name are dropped) |
| `class` | string or nil | nil when absent, empty or old format | letters A-Z only, upper-cased; every other character is removed (`"Death Knight"` gives `DEATHKNIGHT`) |
| `echoes` | list | always, at least one | `{ spellId, quality, stacks, avoid }` |
| `echoes[i].spellId` | number | per echo | spell id |
| `echoes[i].quality` | number | per echo | quality |
| `echoes[i].stacks` | number | per echo | `1` when missing or empty |
| `echoes[i].avoid` | `true` or nil | per echo | `true` only when the 4th part is `1`: an echo to refuse |

**Rules and traps:**

- An empty body is a valid empty list: `{ loadouts = {} }`.
- A build is skipped when its name is empty or when none of its echoes is readable. An unreadable echo inside a build is skipped alone.
- The new format is tried first; a body of three `|` parts falls back to the old format with `class = nil`.

**Rejections:** none besides `not_a_string`.

**PE differences:** PE replaces a missing class with the player's own class (`UnitClass`); the decoder is pure and leaves `class = nil`.

**Example:**

```lua
-- body: "Zed|Tank|WARRIOR|5001.2.1,5002.1.3.1"
{ loadouts = { { author = "Zed", name = "Tank", class = "WARRIOR", echoes = {
  { spellId = 5001, quality = 2, stacks = 1 },
  { spellId = 5002, quality = 1, stacks = 3, avoid = true },
} } } }
```

---

## SS 540: SEND_PERK_LOADOUTS {#ss-540}

The player's server-side builds (slots), with prices and the active one. **Mode: state.** Family `EchoLoadouts`.

**PE source:** `PE/modules/perks/perks_service.lua:1149` (`:1149-1250`; record pattern `:1190-1192`). Request: CS 340 (empty body); also sent again when SS 542 arrives while the slots are unknown.

**Body:** an empty body means the feature is disabled. Otherwise records separated by `;`.

- Header (first record): `active|design|maxSlots|unlocked|cost1.cost2...` (gold costs, separated by `.`).
- Then one record per slot: `slot|name|kind|info|echoes[|memory]`.
  - `kind`: `1` = live build, `0` = wishlist.
  - `info`: `missing[.memoryRemaining[.memoryTotal]]` (digits and dots).
  - `echo = id.stacks.flag`. `flag` means "permanent" in a live build and "refused" in a wishlist.
  - `memory = id.stacks.remaining`, separated by `,`.

**Returns:**

| Field | Type | Meaning |
| --- | --- | --- |
| `enabled` | boolean | `false` only for the empty body |
| `active` | number | active slot (`1` for the empty body) |
| `design` | number | active design (`0` = none) |
| `maxSlots` | number | maximum number of slots |
| `unlocked` | number | unlocked slots |
| `costs` | list of numbers | gold cost per slot (a non-numeric cost counts as `0`) |
| `slots` | table | `[slot] = build`, keyed by slot number (can be sparse; a repeated slot overwrites) |
| `slots[n].slot` | number | slot number |
| `slots[n].name` | string | name, may be empty |
| `slots[n].live` | boolean | `kind == 1` |
| `slots[n].missing` | number | missing echoes (`0` if unreadable) |
| `slots[n].memoryRemaining` | number | remaining memory (`0` when absent) |
| `slots[n].memoryTotal` | number | total memory (`0` when absent) |
| `slots[n].echoes` | list | `{ spellId, stacks, flag, locked, avoid }`, body order |
| `slots[n].echoes[i].flag` | boolean | the raw flag, `flag == 1` |
| `slots[n].echoes[i].locked` | boolean | `flag and live`: permanent echo of a live build |
| `slots[n].echoes[i].avoid` | `true` or nil | `flag and wishlist`: refused echo of a wishlist |
| `slots[n].memory` | list | `{ spellId, stacks, remaining }` |

The empty body gives `{ enabled = false, active = 1, design = 0, maxSlots = 0, unlocked = 0, costs = {}, slots = {} }`.

**Rules and traps:**

- Empty segments between `;` are skipped. A header with a valid shape but no slot record is valid (`slots = {}`).
- A slot record that does not match the pattern is skipped silently (PE does the same). So are echo and memory entries that do not match `id.stacks.flag`.
- There is no quality field: PE reads it from `PerkDatabase`. Look it up yourself from the spell id.

**Rejections:**

| Reason | Condition |
| --- | --- |
| `bad_header` | the first record is not `n\|n\|n\|n\|...`, or the body has no record at all (for instance `";"`) |

**PE differences:** PE sorts the slot echoes (wishlist first, then rarity, then id); the decoder keeps body order. PE falls back to defaults (`maxSlots` 10, `unlocked` 1) when the header is unreadable; the decoder rejects.

**`Server/State.lua` differences** (`State.parseBuildList` / `readBuild`; the parser that fills `SERVER_BUILDS`):

| Point | Decoder | State |
| --- | --- | --- |
| price list | `costs` | `prices` |
| build type | `live` boolean | `kind = "live"` or `"wishlist"` |
| echoes of a slot | decoded list (`spellId`, `stacks`, `flag`, `locked`, `avoid`) | the raw string; `State.BuildEchoes(build)` decodes it into `{ spellId, stacks, locked }` |
| echo entry matching | `id.stacks.flag`, anchored | string kept raw; memory read unanchored with `gmatch` |
| unreadable header | rejection `bad_header` | rejection `bad_format` |
| body without segment | `bad_header` | `empty` |
| empty body | same table, `costs` | same table, `prices` |

**Example:**

```lua
-- body: "1|0|10|3|0.100.200;1|Main|1|2|5001.1.1,5002.2.0|5003.1.9"
{
  enabled = true, active = 1, design = 0, maxSlots = 10, unlocked = 3,
  costs = { 0, 100, 200 },
  slots = { [1] = {
    slot = 1, name = "Main", live = true, missing = 2, memoryRemaining = 0, memoryTotal = 0,
    echoes = {
      { spellId = 5001, stacks = 1, flag = true,  locked = true,  },
      { spellId = 5002, stacks = 2, flag = false, locked = false },
    },
    memory = { { spellId = 5003, stacks = 1, remaining = 9 } },
  } },
}
```

---

## SS 541: SEND_PERK_LOADOUT_RESULT {#ss-541}

The result of a build operation (switch, upload, unlock, delete...). **Mode: event.** Family `EchoLoadouts`.

**PE source:** `PE/modules/perks/perks_service.lua:1254` (`:1254-1300`; pattern `^([^,]+),([^,]+),(.*)$` at `:1258`). The handler shows a message on `UIErrorsFrame` and clears its pending request on every message. Requests: CS 341 to 346 (341 and 348 are declared but never sent by PE).

**Body:** `status,op,detail`, matched by `^([^,]+),([^,]+),(.*)$`. `detail` takes everything after the second comma (so it can contain commas).

- `status`: `OK` or `FAIL` (case sensitive). Any other status: PE ignores the message.
- `op` names PE tests: `delete`, `switch`, `unlock`, `upload`. The server's other operations are not named by PE (it reads their body as "not read"), so treat `op` as a free string.
- On `FAIL`, `detail` is a reason. Reasons PE knows (`:1268-1281`): `disabled`, `slot`, `empty`, `same`, `combat`, `dead`, `locked`, `max`, `money`, `invalid`, `full`. An unknown reason shows "Loadout <op> failed (<detail>)".
- On `OK`: for `switch` and `unlock`, `detail` is the slot number; for `upload`, `slot` or `slot,skipped` (`skipped` = echoes the class cannot use).

**Returns** (exact shape, no other field):

| Field | Type | Present | Meaning |
| --- | --- | --- | --- |
| `status` | string | always | `"OK"` or `"FAIL"` |
| `ok` | boolean | always | `status == "OK"` |
| `op` | string | always | the operation, raw |
| `detail` | string | always | the third part, raw (may be empty) |
| `slot` | number | only if `OK` and `detail` starts with digits | the slot |
| `skipped` | number | only if `OK` and `detail` is exactly `slot,skipped` | skipped echoes |
| `reason` | string | only if `FAIL` | same as `detail` |

**Rejections:**

| Reason | Condition |
| --- | --- |
| `bad_format` | the body does not have two commas with a non-empty status and op |
| `bad_status` | the status is neither `OK` nor `FAIL` |

**`Server/State.lua` differences:** the build-ack handler uses the same pattern, emits `SERVER_RESULT("build", ...)` and a `SERVER.BUILD_REFUSED` problem (with the translated reason) on `FAIL`. It reports `bad_status` both for a wrong status and for a body that does not match the pattern, where the decoder separates `bad_format` and `bad_status`.

**Examples:**

```lua
-- "OK,upload,3,2"
{ status = "OK", ok = true, op = "upload", detail = "3,2", slot = 3, skipped = 2 }
-- "FAIL,switch,combat"
{ status = "FAIL", ok = false, op = "switch", detail = "combat", reason = "combat" }
```

---

## SS 542: SEND_PERK_LOADOUT_ACTIVE {#ss-542}

The active build slot and design. **Mode: event.** Family `EchoLoadouts`.

**PE source:** `PE/modules/perks/perks_service.lua:1308` (`:1308-1322`). Pushed at login and at each change; if PE has no slots yet it asks again with CS 340.

**Body:** `active|design`, or `active` alone. Both parts are digits.

**Returns:** `{ active = n, design = n }`. `design = 0` means no design (also the value for the one-part form).

**Rejections:**

| Reason | Condition |
| --- | --- |
| `bad_format` | anything else, such as `"3\|"`, `"\|1"` or a non-digit |

**`Server/State.lua` differences:** the build-active handler accepts only `active|design` (the one-part form is a `bad_format` there), and ignores the message when the slot is not in the last SS 540 list (`unknown_slot`). It then emits `SERVER_BUILD_ACTIVE(slot, builds, design)`.

**Example:** `"2|5"` gives `{ active = 2, design = 5 }`; `"2"` gives `{ active = 2, design = 0 }`.

---

## See also

- [Decoders guide](../guides/decoders.md): subscribing, state vs event, getters.
- [Echo state](../guides/echo-state.md): `GetOffer`, `GetOwned`, `GetLocked`, `GetPending`, `GetOrbs`, `GetCatalog` and `WatchEchoes`.
- [Decoder catalog](decoders.md) and the other families: [run](decoders-run.md), [world](decoders-world.md), [systems](decoders-systems.md).
- [Opcodes](opcodes.md): the SS and CS numbers.
- [Events catalog](events.md): `SERVER_OFFER`, `SERVER_PERKS`, `SERVER_ORBS`, `SERVER_CATALOG`, `SERVER_BUILDS`, `SERVER_RESULT`, `SERVER_BUILD_ACTIVE`.
- [Client messages](../guides/client-messages.md).
