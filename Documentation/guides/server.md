# 🛰️ Server

Receive what the Ebonhold server tells the client, either as ready-to-use tables and events or as raw messages. Send it requests without flooding it.

## What it does

The Ebonhold server sends the client short messages. Each one carries an **opcode**, a number that says what the message is about, and a **body**, its content as text. A long message can arrive in several parts: EbonAPI puts them back together and you only see the complete body. EbonAPI then:

- parses the important messages into **state** you can read at any time, and into sticky **events** (events that replay their last value to a late subscriber, see the [glossary](../reference/glossary.md));
- hands every complete message, parsed or not, to the functions registered for its opcode;
- decodes the other messages on demand, into tables you subscribe to or read (see [Decoded messages](#decoded-messages));
- sends your own messages to the server, and can skip a request you already sent a moment ago.

EbonAPI follows ProjectEbonhold 37.

## Quick example

```lua title="MyAddon.lua"
local api = EbonAPI:NewAddon("MyAddon", 2, 3)
local State = api:State()

local L = api:Locale({
  enUS = {
    ASHES = "Soul Ashes: %s / %s",
    LOADOUTS = "%d builds, %d echoes in the active one",
  },
  frFR = {
    ASHES = "Cendres d'âme : %s / %s",
    LOADOUTS = "%d builds, %d échos dans celui qui est actif",
  },
})

api:On("SERVER_RUN_DATA", function(event, run)
  api:Debug(string.format(L.ASHES, run.soulPoints, run.soulPointsMax))
end)

api:On("SERVER_BUILDS", function(event, builds)
  local active = State.activeBuild()
  local echoes = active and #State.BuildEchoes(active) or 0

  api:Debug(string.format(L.LOADOUTS, #State.sortedBuilds(), echoes))
end)
```

ProjectEbonhold asks the server for the run and the build list by itself: wait for the events, there is nothing to request.

## How it works

When a complete message arrives, the functions registered with `api:OnServer` for its opcode receive the body. For an opcode EbonAPI knows, the matching event, such as `SERVER_RUN_DATA`, carries the parsed table. `SERVER_MESSAGE` fires last, for every message, after all the functions and events.

Inside a function registered with `api:OnServer`, the state already holds the message: `State.GetRun()` and the other getters return the new values.

To work with the new values of a known opcode, subscribe to its event. Use `api:OnServer` to read the `body` yourself, or for opcodes EbonAPI does not parse into a state event.

Nothing runs without a request: a message is decoded only when someone subscribes to it (`api:SubscribeServer`) or reads its getter (`api:ServerState`), and the modules (EbonBuilds, Call Board, Skill Tree) decode nothing on their own.

## Parsed events

These events carry ready-to-use tables. `SERVER_CALLBOARD_RESULT` and `SERVER_RESULT` are not sticky; the others are: a late subscriber gets the last value at once.

| Event | Arguments | Fed by |
| --- | --- | --- |
| `SERVER_RUN_DATA` | run | `SS.PLAYER_RUN_DATA` (13) |
| `SERVER_ASH` | ash, only when the amounts changed | `SS.COMMITTED_SOUL_POINTS` (15), `SS.SEND_LOADOUTS` (3) |
| `SERVER_POOLS` | pools, on every message that carries pools | `SS.COMMITTED_SOUL_POINTS` (15, 8 numbers), `SS.SEND_LOADOUTS` (3, 10 numbers) |
| `SERVER_MULTIPLIER` | number | `SS.SOUL_POINTS_MULTIPLIER` (14) |
| `SERVER_BUILDS` | builds | `SS.BUILD_LIST` (540) |
| `SERVER_BUILD_ACTIVE` | slot, builds, design | `SS.BUILD_ACTIVE` (542) |
| `SERVER_LOADOUT` | loadout | `SS.SEND_LOADOUTS` (3) |
| `SERVER_CALLBOARD` | board, problem: `nil` when the server turned the board off; `nil` and the problem when EbonAPI does not recognize the board | `SS.CALLBOARD_DATA` (1240) |
| `SERVER_CALLBOARD_RESULT` | result; not sticky | `SS.CALLBOARD_RESULT` (1241) |
| `SERVER_RESULT` | kind, ok, problem; not sticky | the answers to a request, see [Request results](#request-results) |

A malformed message changes nothing and fires no event. The previous state stays. This covers:

- a run message with fewer than 14 fields, or whose first field is not a number;
- an ash message that is not a list of numbers separated by commas, holds fewer than two, or an amount above `State.MAX_ASH`; an empty body is ignored;
- a multiplier that is not a number (an empty body is ignored);
- a build list whose first entry, the header, is not `active|design|maxSlots|unlocked|prices`;
- an active build message that is not `<slot>|<design>`, or whose slot is not in the build list (a message that comes before any build list is ignored without a trace);
- a Call Board answer whose first field is not `OK` or `FAIL`, or whose second is not `accept` or `claim`, an empty one included.

A rejected message is counted (`State.rejected`) and reported as a `SERVER.BODY_REJECTED` problem with the opcode, the reason and a sample of the body.

An empty build list is not malformed: it means the server turned loadouts off, and `SERVER_BUILDS` carries a table with `enabled = false`, `active = 1`, `design = 0` and no slot. Nor is an empty board: the server turned the board off, and `SERVER_CALLBOARD` carries `nil`; an empty body that comes after a board was received is ignored.

A table you keep is never changed by a later message: each message brings a new table. `SERVER_RUN_DATA`, `SERVER_ASH`, `SERVER_POOLS` and `SERVER_CALLBOARD` carry a copy, not the table `api:State()` holds; `SERVER_BUILDS`, `SERVER_BUILD_ACTIVE` and `SERVER_LOADOUT` carry the table the state holds (`SERVER_BUILD_ACTIVE` a new copy of the builds, which the state then holds). Every subscriber of one event gets the same table, a late one included: read it, do not change it. To sort or filter, build a list of your own.

### Run

Every field is a number unless noted. A field the server sent but that is not a number is `0`. The message is `;` separated, in this order, and needs at least 14 fields.

| Field | Meaning |
| --- | --- |
| `soulPoints`, `soulPointsMax` | Soul Ashes of the run and the cap |
| `acceptedRezs`, `acceptedRezsMax`, `countCanAcceptedRezs` | resurrections accepted, allowed, remaining |
| `selfRezs`, `selfRezsMax`, `countCanSelfRezs` | self-resurrections used, allowed, remaining |
| `classRezs`, `classRezsMax`, `countCanClassRezs` | class resurrections used, allowed, remaining |
| `avoidedFatalAttacks`, `avoidedFatalAttacksMax`, `countCanAvoidFatalAttacks` | fatal attacks avoided, allowed, remaining |
| `nbResetAvoided`, `costNextReset` | numbers sent by the server as they are |
| `usedRerolls`, `totalRerolls`, `remainingRerolls` | rerolls used, granted, remaining |
| `remainingBanishes` | banishes left; `1` when the message has fewer than 15 fields |
| `catchupMultiplierPct` | number sent by the server as it is |
| `usedFreezes`, `totalFreezes`, `remainingFreezes` | freezes used, granted, remaining |
| `hasReachedMaxLevel` | `true` once the run reached the level cap, `false` otherwise |
| `soulShards` | soul shards held, `nil` when the server does not send it |
| `soulShardsBonusPct` | bonus of the soul shards, in percent, `nil` when the server does not send it |
| `fieldCount` | how many fields the server sent. Only on a run that came from a server message |

The sent fields are, in order, the 21 names of `State.RUN_FIELDS`; `countCan...` and `remaining...` (except `remainingBanishes`) are computed by EbonAPI as the maximum minus the used count, never negative. The maximum of avoided fatal attacks can be `0`; the count then stays `0`.

**Before the first message.** While no run message arrived this session, `State.GetRun()` returns the run ProjectEbonhold publishes (or its `PlayerRun` service holds), once it read one. That table keeps ProjectEbonhold's own names, and EbonAPI adds the `countCan...` and `remaining...` counts it does not give, computed the same way: a missing maximum or used count counts as `0`. It never holds `fieldCount`.

### Ash

`spendable` and `committed` (numbers, the Soul Ashes), `source` (the opcode that delivered them), `at` (the `GetTime()` of the delivery).

`pools` holds the other currencies, in the shape ProjectEbonhold gives `SkillTree.UpdateTotalSoulPoints`: `pools.shard`, `pools.essence` and `pools.artisan`, each `{ spendable = n, banked = n }`. It is `nil` while no message carried them. A message without the other currencies keeps the ones already known.

### Builds

The list is `;` separated: a header `active|design|maxSlots|unlocked|prices`, then one entry per slot.

| Field | Meaning |
| --- | --- |
| `enabled` | `false` when the server sent an empty list: loadouts are off and `slots` is empty |
| `active` | the slot of the live loadout being played |
| `design` | the slot of the wishlist highlighted in the game's Echoes window, `0` for none |
| `maxSlots`, `unlocked`, `prices` | how many slots exist, how many are unlocked, and the price of each next slot (a list of numbers, separated by `.`) |
| `slots` | a table keyed by slot number |

Each entry of `slots` has:

| Field | Meaning |
| --- | --- |
| `slot`, `name` | its slot number and its name |
| `kind` | `"live"` for a loadout the player plays, `"wishlist"` for a list of wanted echoes |
| `missing`, `memoryRemaining`, `memoryTotal` | numbers the server sends with the entry; `0` when absent |
| `echoes` | the raw text of the server's echoes column |
| `memory` | a list of `{ spellId, stacks, remaining }`, read from the entry's last column; empty when the entry has none |

```lua
local State = api:State()

for _, build in ipairs(State.sortedBuilds()) do
  local echoes = State.BuildEchoes(build)   -- { { spellId, stacks, locked }, ... }
  api:Debug(build.slot .. " " .. build.name .. ": " .. #echoes .. " echoes")
end

local build, slot = State.activeBuild()
```

`State.BuildEchoes(build)` reads the server's echoes column: a list of `{ spellId, stacks, locked }`, `locked` being `true` for a permanent echo. The list is kept on the build and returned again on the next call: read it, do not change it. `State.sortedBuilds()` lists every entry, live loadouts and wishlists, by slot; filter on `kind` to keep one of them.

### Active build

`SERVER_BUILD_ACTIVE(slot, builds, design)` fires for an active build message (opcode 542) of the form `<slot>|<design>`:

- a message that comes before the first build list is ignored: nothing fires and nothing is kept;
- a slot that is not in the build list is rejected (reason `unknown_slot`);
- `slot` is the active live loadout;
- `builds` is a new table, now held by the state, with `active` and `design` updated;
- `design` is the highlighted wishlist, `0` for none.

### Loadout

The message needs a header of at least 10 numbers, or it is rejected. `nodes` (a table keyed by node id giving the rank, only ranks above `0`), `count` (how many well-formed loadouts the message held), `id` and `name`, and `spendable`, `committed` and `pools` when the message carried them. `id` and `name` describe the loadout the server selected; if none has that id, the first loadout with id `0` is used. They are absent when no loadout qualifies or its name is empty or contains `|`.

### Call Board

The Hero's Call Board of ProjectEbonhold 37 posts contracts to accept and, once finished, to claim. The server sends the whole board (opcode 1240) when it is asked, and again after each successful accept or claim; it holds every contract of the zones of the player's level, often hundreds, tens of kilobytes in many parts. The parts of a message are always put together before EbonAPI reads it.

```lua
api:On("SERVER_CALLBOARD", function(event, board, problem)
  if not board then
    return -- the board is off, or EbonAPI did not recognize it: problem says where
  end

  local ready = {}

  for _, contract in ipairs(board.quests) do
    if contract.state == 2 and contract.payPct > 0 then
      ready[#ready + 1] = contract
    end
  end

  table.sort(ready, function(a, b) return a.ashes > b.ashes end)  -- your own list, not board.quests
  api:Debug(#ready .. " contracts to claim, " .. board.claimable .. " in all")
end)
```

`SERVER_CALLBOARD` fires for every board message, except an empty one that comes after a board was received (it is ignored). It carries `nil` when the body is empty: the server turned the board off. It carries `nil` and a second argument, the problem, when EbonAPI does not recognize the board (see [The form EbonAPI reads](#the-form-ebonapi-reads)). Being sticky, it replays both: a callback that subscribes late runs at once with what the last message brought, and does not run before the first board message. Outside the event, `State.CallboardEnabled()` says where the board stands: `nil` before the first board message, `false` while it is off, `true` while the server sends one, recognized or not; `State.CallboardProblem()` gives the problem, `nil` once a board is recognized again.

| Field | Meaning |
| --- | --- |
| `quests` | the contracts in the server's order, one per `questId`: when the server repeats an id, the first one stays |
| `byId` | the same contracts keyed by `questId` |
| `byCategory` | the same contracts by `category`, each a list in the server's order; only the categories on the board have one |
| `claimable` | how many contracts are complete and wait to be claimed (state `2`) |
| `dailyResetIn`, `weeklyResetIn` | seconds before the daily and the weekly reset, when the board was received; `State.CallboardResets()` counts them down |
| `highestIlvl`, `equippedIlvl` | the highest item level the character reached, and the one equipped |
| `cacheProgress`, `cacheRequired`, `cachesOpened` | the cache bar: progress, what fills it (`1` when absent), caches opened |
| `startValley` | the starting zone the server holds for the character (`0` for none) |
| `elixirPending`, `elixirAshes`, `elixirShards` | `elixirPending` is `true` when an elixir waits to be taken; `elixirAshes` and `elixirShards` are what it pays (`0` when absent) |
| `receivedAt` | the `GetTime()` of the reception |
| `fields` | the largest number of fields of a contract: `28`, more when a later server added fields at the end, which EbonAPI leaves out; `0` when the board holds no contract |
| `skipped` | how many contracts were left out because their category, cadence or state is not one EbonAPI knows |

For the exact reading of each field, see [the world decoders](../reference/decoders-world.md).

Each contract has:

| Field | Meaning |
| --- | --- |
| `questId` | the quest of the contract, also its id on the board |
| `category` | `3` Open World, `1` Dungeons, `2` Raids, `4` Profession, `6` Other, `7` Torment, the order of ProjectEbonhold's tabs; a contract of any other category (`5`, the challenges, included) is left out |
| `cadence` | `0` daily, `1` weekly, `2` once |
| `done`, `max` | progress and its goal; `max` is `1` when absent |
| `state` | `0` available, `1` accepted, `2` complete, `3` exhausted |
| `ashes`, `xp`, `copper`, `artisan` | the rewards: Soul Ashes, experience, money, Artisan Souls |
| `item`, `itemCount` | an item reward and its count; `0` for none |
| `orbs`, `shards` | Orbs of Lost Memories and Soul Shards rewarded |
| `accountWide`, `featured` | `true` or `false` |
| `title`, `objectives`, `description` | texts. The objectives of an Open World contract end with its zone, `"... in Elwynn Forest."`: ProjectEbonhold groups the dailies by it. `description` is the text of ProjectEbonhold's detail panel |
| `outleveledAbove` | `0`, or the top of the contract's level window when the character is past it: the contract can still be turned in, and pays `payPct` % of its rewards |
| `payPct` | the percentage the contract pays at the character's level: `100` inside the window, less past it (x0.8 per level past the window), `0` for nothing |
| `level` | the level of the contract; `-1` means the level of the character |
| `minLevel`, `maxLevel` | the level window of the contract |
| `poiArea`, `poiX`, `poiY` | the exact camp of the contract: the `WorldMapAreaId` of its map (`0` for none) and its world coordinates, floats that may be negative. Identify a zone by `poiArea`, never by its name |
| `cost` | the price of the contract (the last field, `0` for none). A complete contract (state `2`) with a `cost` above `0` is not counted in `claimable` |
| `paysNothing` | `true` when `payPct` is `0` and `outleveledAbove` is above `0` |

#### The form EbonAPI reads

EbonAPI reads one form of the board: a header of 11 whole numbers separated by commas, then the contracts separated by `|`, each of 28 fields separated by `~`, in this order: `id`, `category`, `cadence`, `done`, `max`, `state`, `ashes`, `xp`, `copper`, `artisan`, `item`, `itemCount`, `orbs`, `shards`, `accountWide`, `featured`, `title`, `objectives`, `description`, `outleveledAbove`, `payPct`, `level`, `minLevel`, `maxLevel`, `poiArea`, `poiX`, `poiY`, `cost`. The older forms, with fewer fields, are not recognized. It never reads a board wrong: what it does not know, it leaves out, or it reads nothing.

| The server sends | EbonAPI |
| --- | --- |
| more fields at the end of the header or of a contract | leaves them out and reads the rest as usual; `fields` counts them, and the trace says so once |
| a contract whose `category` is not in `State.CallboardCategories()`, or whose `cadence` or `state` is a value it does not know | leaves that contract out, counted in `skipped`, and reads the others |
| a section whose id is `0` | skips it without counting it: it is not a contract, for ProjectEbonhold either |
| anything else: fewer than 28 fields, a field inserted in the middle, a number that is not a whole number, a `0` or `1` field holding something else, a title that is empty or a number, a text field holding a number, a header of fewer than 11 whole numbers, an empty section | does not recognize the board: `SERVER_CALLBOARD` carries `nil` and the problem, in English, such as `contract 3: field 17 is not a title`; `State.GetCallboard()` is `nil` and `State.CallboardProblem()` gives the problem until the next board it recognizes; the message counts as rejected, and the trace keeps the problem (kind `callboard`) |

A board read wrong would make an addon act on contracts that are not what they seem; a board not recognized only waits for an update of EbonAPI.

The board's own tables, read the way ProjectEbonhold's window reads them:

```lua
local State = api:State()

for _, category in ipairs(State.CallboardCategories()) do
  -- category.id, category.name ("Open World"...), category.icon: the tabs, in their order
end

if contract.state == State.CALLBOARD_STATE.COMPLETE and contract.cadence == State.CALLBOARD_CADENCE.ONCE then
  -- a once-per-account contract, ready to claim
end

local zone = State.CallboardZone(contract)  -- "Silverpine Forest", or nil
```

| Name | What it holds |
| --- | --- |
| `State.CallboardCategories()` | the categories of the board in the order of ProjectEbonhold's tabs: Open World (`3`), Dungeons (`1`), Raids (`2`), Profession (`4`), Other (`6`), Torment (`7`), then the categories of an event, Frostveil (`8`) and Special Event (`9`). A new list of `{ id, name, icon, hideEmpty }` at each call, read from ProjectEbonhold's `Callboard.CATEGORIES` when it has the board, so it follows ProjectEbonhold when the tabs change; an entry without a numeric id is left out. Without the board, or with a list that holds no category, EbonAPI's copy of that list. `name` is ProjectEbonhold's English label, `""` when absent; `icon` is a texture path or `nil`; `hideEmpty` is `true` when ProjectEbonhold shows the tab only while it holds a contract. |
| `State.CALLBOARD_STATE` | `AVAILABLE = 0`, `ACCEPTED = 1`, `COMPLETE = 2` (waits to be claimed), `EXHAUSTED = 3` (done for its period; ProjectEbonhold does not show it) |
| `State.CALLBOARD_CADENCE` | `DAILY = 0`, `WEEKLY = 1`, `ONCE = 2` (once per account) |
| `State.CallboardZone(contract)` | the zone of a contract, exactly as ProjectEbonhold reads it: the client's name of the map of its camp when `poiArea` is set (`ClientData.ZoneName(poiArea)`), else the end of its objectives, `"... in <zone>."`, the text after the first `" in "` that runs to the end, without its final dot and spaces. `contract` is a contract of the board or its objectives text. `nil` when neither names a zone. ProjectEbonhold groups the Open World dailies by it, one group per zone, from A to Z. To find the zone or the dungeon a contract names in any language, use [`ClientData.PlaceIn`](client-data.md#places-and-dungeons) |

`SERVER_CALLBOARD_RESULT(result)` fires for each answer to an accept, a claim or a start zone choice (opcode 1241). It is not sticky. `result.ok` is `true` or `false` and `result.op` is `"accept"`, `"claim"` or `"startzone"`; then:

| Answer | Fields |
| --- | --- |
| accept refused or claim refused | `reason`, the server's word (`""` when absent), and `questId` |
| accept done | `questId` |
| startzone done | `zone` (the zone number) |
| startzone refused | `reason` (the server's word, `""` when absent) and `zone` |
| claim done | `count` (contracts claimed), `ashes`, `xp`, `copper`, `artisan`, `caches` (a list of numbers), `items` (a list of `{ entry, count }`), `orbs`, `shards`, `outleveled` (the last field: how many of them were turned in past their level window, at a reduced pay or for nothing) |

EbonAPI reads these forms only; fields a later server adds at the end are left out. Any other answer, a claim of fewer than 12 fields included, is not recognized: no event fires, the message counts as rejected and the trace keeps it (kind `callboard`). `caches` and `items` are empty when the server sends none. The server follows a successful accept or claim with a new board: wait for `SERVER_CALLBOARD` rather than changing a board you keep.

EbonAPI never asks for the board. Ask, accept and claim through ProjectEbonhold's `Callboard` service, `Ebonhold.Callboard()`: its `Request()`, `Accept(questId)` and `Claim(questId)` keep the game's own window in step (see [ProjectEbonhold](ebonhold.md#services)). Accept and claim are only honoured next to the board, or through the Toolbelt when it offers the board.

## Reading the state at any time

`api:State()` returns the state module. Every `Get` function and `State.RunAshes()` return `nil` while nothing has been received, except `State.GetMultiplier()`. `State.GetRun()` falls back to what ProjectEbonhold publishes.

| Function | Returns |
| --- | --- |
| `State.GetRun()` | the run table, or ProjectEbonhold's published run while no message arrived yet (see [Run](#run)) |
| `State.GetAsh()` | the ash table |
| `State.GetPools()` | a copy of the pools, `{ shard, essence, artisan }`, each `{ spendable, banked }`, or `nil` until a long message (3 or 15) has arrived |
| `State.GetMultiplier()` | the multiplier, `0` by default |
| `State.GetBuilds()` | the builds table |
| `State.GetLoadout()` | the loadout table |
| `State.RunAshes()` | `soulPoints, soulPointsMax` as integers |
| `State.BuildEchoes(build)` | the server's echoes column, a list of `{ spellId, stacks, locked }` (see [Builds](#builds)); `nil` when `build` is not a table |
| `State.sortedBuilds()` | every entry, live loadouts and wishlists, as a list by slot; an empty list while no build list was received |
| `State.activeBuild()` | `build, slot` of the active loadout; `nil, slot` when that slot holds no build; `nil` when no slot is known |
| `State.GetCallboard()` | the last board (see [Call Board](#call-board)); `nil` before the first board message, while the server keeps the board off, and while the last board it sent is not recognized |
| `State.CallboardEnabled()` | `nil` before the first board message, `false` once the server turned the board off, `true` while it sends one, recognized or not |
| `State.CallboardProblem()` | what EbonAPI did not recognize in the last board the server sent, in English (see [The form EbonAPI reads](#the-form-ebonapi-reads)); `nil` when it was read, and before the first board message |
| `State.CallboardResets(now)` | `daily, weekly`: the seconds left before each reset, counted down from the reception, never below `0`; `now` defaults to `GetTime()`. `nil` without a board |
| `State.CallboardCategories()` | the categories of the board, in the order of its tabs (see [Call Board](#call-board)) |
| `State.CallboardZone(contract)` | the zone a contract's objectives end with, or `nil` (see [Call Board](#call-board)) |
| `State.parseCallboard(body, now)` | the board a body of opcode 1240 holds, with `receivedAt = now` (`0` when absent); `nil` for an empty body; `nil, problem` for a board EbonAPI does not recognize. It changes no state and fires nothing |
| `State.parseCallboardResult(body)` | the result a body of opcode 1241 holds, or `nil` when it is not an answer EbonAPI recognizes. It changes no state and fires nothing |
| `State.HasServer()` | `true` once ProjectEbonhold is present or a message was received |
| `State.snapshot(name)` | a deep copy of `"run"`, `"ash"`, `"pools"`, `"builds"` or `"loadout"`, `nil` for anything else (the board is not in it) |
| `State.WatchEchoes()`, `State.GetOffer()`, `State.GetOwned()`, `State.GetLocked()`, `State.GetPending()`, `State.GetOrbs()`, `State.GetCatalog()` | the echo state, see [Echo state](echo-state.md) |

`State.GetCallboard()` returns the table the state holds, like `State.GetBuilds()`: read it, do not change it.

`State.RUN_FIELDS` (the run field names) and `State.MAX_ASH` are described in [Modules](../reference/modules.md#ebonapistate); `State.CALLBOARD_STATE` and `State.CALLBOARD_CADENCE` in [Call Board](#call-board).

## Raw messages

To read the body yourself, whether or not EbonAPI parses it:

```lua
api:OnServer(EbonAPI.SS.HARDMODE_DATA, function(body, opcode, sender)
  api:Debug("hardmode: " .. body)
end)
```

The function receives the complete body, `opcode`, `sender` (your own character's name) and `distribution` (`"WHISPER"`); either may be `nil`. `api:OffServer(opcode, fn)` removes a function your addon registered, and so does `api:OffAll()`. It cannot remove a function registered by another addon. `SERVER_MESSAGE(opcode, body, sender)` fires for every message, whatever its opcode. `STREAM_TIMEOUT(opcode, id, received, total)` fires when a message in several parts stopped coming: no new part for 20 seconds. `id` is the text that tells the messages apart, `received` and `total` count the parts.

A function that raises an error is reported and does not stop the others.

To get the decoded table of a message instead of its body, use [Decoded messages](#decoded-messages).

### What reaches you

The server talks to the client through whispers the client sends to itself. EbonAPI keeps only what the server said:

- **The header.** A message starts with its opcode in digits, then a tab and the body. A message that does not start with digits is dropped and counted in `drops.header`.
- **Parts.** A message in several parts is always put together, whoever listens. A part outside its message (more than 400 parts, or an index outside the total) is dropped and counted in `drops.bounds`; a message that stops coming for 20 seconds is counted in `drops.expired`.
- **Other senders.** A message that is not a whisper from your own character is dropped and counted in `drops.sender`.
- **Your own messages.** A message the client has just sent is not passed on as a message from the server.

`EbonAPI.Bridge.drops` holds these four counters, `header`, `bounds`, `sender` and `expired`; `EbonAPI.Bridge.droppedTotal()` is their sum. Each drop is also reported as a `BRIDGE.DROPPED` problem.

## Decoded messages

Beyond the parsed events above, EbonAPI decodes the other messages of the server into tables, but only on request: a message is decoded when an addon subscribes to its opcode with `api:SubscribeServer(opcode, fn)` or reads it with `api:ServerState(opcode)`. Without a request nothing is decoded.

- [Decoders](decoders.md): how to subscribe, the two modes (event and state), how a rejected body is handled.
- [Client messages](client-messages.md): what the client sends, `CLIENT_MESSAGE`, `api:OnClient` and `api:OffClient`.
- [Echo state](echo-state.md): `SERVER_OFFER`, `SERVER_PERKS`, `SERVER_ORBS`, `SERVER_CATALOG`, `State.WatchEchoes()` and the echo getters.
- [Opcodes reference](../reference/opcodes.md): every server and client opcode.
- [Decoders reference](../reference/decoders.md): every decoded message with its fields.

### Request results

`SERVER_RESULT(kind, ok, problem)` fires for the answer to a request. It is not sticky. `ok` is `true` for a success; otherwise `problem` is a reported problem object (`SERVER.BUILD_REFUSED`, `SERVER.TREE_REFUSED`, `SERVER.PICK_REFUSED`, `SERVER.FREEZE_REFUSED` or `SERVER.PRESTIGE_REFUSED`). `kind` says what was answered:

| `kind` | Answer |
| --- | --- |
| `build` | the loadout request answer (541): `OK,...` or `FAIL,<op>,<reason>` |
| `tree` | the skill tree spell cast result (`SS` 6): `1` or `0` |
| `pick` | the echo pick result (1000): a count above `0` is a success |
| `freeze` | the freeze result (104): `1` or `0` |
| `prestige` | the prestige result (1201): `OK,...` or `FAIL,<reason>` |

A body that does not fit is rejected (`SERVER.BODY_REJECTED`) and fires nothing.

## Sending

```lua
api:SendServer(EbonAPI.CS.BUILD_SELECT, "3")
api:RequestServer(EbonAPI.CS.PLAYER_RUN_DATA, "", 30)
```

- `api:SendServer(opcode, body)` queues the message and returns `true`. The body is optional: `nil` and `""` mean no body, and the message is then the opcode alone. A number is sent as its text.
- `api:RequestServer(opcode, body, minInterval)` does the same, but returns `false` without sending when the same opcode and body (key: opcode, tab, body) were queued less than `minInterval` seconds ago, by your addon or by any other. A request that raises an error is not counted: the next identical call is not skipped. A `nil` body and `""` are the same request. Without `minInterval`, or with `0`, nothing is skipped. Use it for refresh requests that several places of your addon may trigger.
- A message of at most 240 bytes (the opcode as text, the tab and the body) goes as one message. A longer one is cut by EbonAPI: its body goes in slices of 180 bytes, one message per slice, queued one after the other in order. The call is an error when the body needs more than 4095 slices (737,100 bytes): `EbonAPI.Bridge.send: body of <n> bytes for opcode <opcode> needs <m> chunks, the limit is 4095 chunks (737100 bytes)`. It is also an error when the opcode is not a number (`EbonAPI.Bridge.send expects a numeric opcode, got <type>`) or the body is neither text, a number nor `nil` (`EbonAPI.Bridge.send expects a string body, got <type>`). See [Limits](../reference/limits.md#server).
- When ProjectEbonhold has a function for what you want to do, such as `PerkService.ActivateServerBuildSlot`, prefer it: see [ProjectEbonhold](ebonhold.md#services). It keeps the game's own windows in step.

**What EbonAPI requests by itself.** Almost nothing: ProjectEbonhold already asks for the run and the build list. EbonAPI sends the echo discovery request (330) and the build list request (340) once, 10 seconds after the interface loads, when an addon is connected and the session is new (the character logged out at least 10 minutes before, so not after a `/reload`). Each is sent at most once every 30 seconds. If the answer (530 for 330, 540 for 340) does not come within 10 seconds, EbonAPI reports a `SERVER.NO_ANSWER` problem.

## Opcodes

`EbonAPI.SS` names the opcodes the server sends, `EbonAPI.CS` the ones the client sends. Use the names; the full catalogue is in [Opcodes](../reference/opcodes.md), and `EbonAPI.Opcodes.list()` returns every opcode with its number. `EbonAPI.Opcodes.describe(opcode)` gives the name and number of one opcode, such as `SEND_PLAYER_RUN_DATA (13)`.

An opcode has ProjectEbonhold's own name, and some also keep an older EbonAPI name that gives the same number:

| Kind of name | Example in `SS` | Example in `CS` |
| --- | --- | --- |
| ProjectEbonhold's own name | `SEND_CALLBOARD_DATA` | `REQUEST_CALLBOARD_ACCEPT` |
| an older EbonAPI name, kept for now | `BUILD_LIST` | `REFRESH_BUILDS` |

The older names are transitional (`EbonAPI.Opcodes.ALIASES`) and are left out of `Opcodes.list()`, `rows()` and `counts()`. Use ProjectEbonhold's names in new code.

The tables come from ProjectEbonhold 37: 90 server opcodes and 134 client opcodes. At `PLAYER_LOGIN`, `EbonAPI.Opcodes.sync()` completes them with `ProjectEbonhold.SS` and `ProjectEbonhold.CS`, which have the last word: a client that renumbers an opcode is followed. `EbonAPI.SS` and `EbonAPI.CS` stay the same tables, so a reference you keep stays valid. An opcode the server no longer sends keeps its old name.

The opcodes most addons use:

| `EbonAPI.SS` | Older name | Number | Content |
| --- | --- | --- | --- |
| `SEND_LOADOUTS` | | 3 | loadouts of the skill tree, with the currencies; parsed into `SERVER_LOADOUT`, `SERVER_ASH` and `SERVER_POOLS` |
| `SEND_PLAYER_RUN_DATA` | | 13 | the run, parsed into `SERVER_RUN_DATA` |
| `SEND_PLAYER_SOUL_POINTS_MULTIPLIER` | `SOUL_POINTS_MULTIPLIER` | 14 | parsed into `SERVER_MULTIPLIER` |
| `SEND_PLAYER_UPDATED_COMMITTED_SOUL_POINTS` | `COMMITTED_SOUL_POINTS` | 15 | parsed into `SERVER_ASH` and `SERVER_POOLS` |
| `SEND_PLAYER_PERK_CHOICE` | `PLAYER_PERK_CHOICE` | 16 | decoded on demand; feeds `SERVER_OFFER` |
| `SEND_PLAYER_PERK_GRANTED` | | 18 | decoded on demand; feeds `SERVER_PERKS` |
| `SEND_HARDMODE_DATA` | `HARDMODE_DATA` | 500 | no state event; decoded on demand |
| `SEND_ECHO_DISCOVERY` | | 530 | decoded on demand; feeds `SERVER_CATALOG` |
| `SEND_PERK_LOADOUTS` | `BUILD_LIST` | 540 | parsed into `SERVER_BUILDS` |
| `SEND_PERK_LOADOUT_RESULT` | | 541 | read by EbonAPI into `SERVER_RESULT` (kind `build`) |
| `SEND_PERK_LOADOUT_ACTIVE` | `BUILD_ACTIVE` | 542 | parsed into `SERVER_BUILD_ACTIVE` |
| `SEND_LEGENDARY_UPGRADE_INFO` | | 516 | the answer to the legendary upgrade question; decoded on demand |
| `SEND_LEGENDARY_UPGRADE_RESULT` | | 517 | the answer to a legendary upgrade; decoded on demand |
| `SEND_CHECKPOINTS_DATA` | `CHECKPOINTS_DATA` | 800 | no state event; decoded on demand |
| `SEND_ORB_CHARGES` | `ORBS` | 1220 | decoded on demand; feeds `SERVER_ORBS` |
| `SEND_CALLBOARD_DATA` | | 1240 | the Hero's Call Board, parsed into `SERVER_CALLBOARD` |
| `SEND_CALLBOARD_RESULT` | | 1241 | the answer to an accept or a claim at the Hero's Call Board, parsed into `SERVER_CALLBOARD_RESULT` |
| `SEND_LOOT_CARDS_OFFER` | | 1248 | the loot cards offer; decoded on demand |
| `SEND_TOOLBELT_STATE` | | 1270 | the Toolbelt; no state event, decoded on demand |

| `EbonAPI.CS` | Older name | Number |
| --- | --- | --- |
| `REQUEST_PLAYER_RUN_DATA` | | 14 |
| `REQUEST_PLAYER_PERK_SELECTION` | `PERK_SELECT` | 17 |
| `REQUEST_ECHO_DISCOVERY` | `REFRESH_PERKS` | 330 |
| `REQUEST_LEGENDARY_UPGRADE_INFO` | | 316 |
| `REQUEST_LEGENDARY_UPGRADE` | | 317 |
| `REQUEST_PERK_LOADOUTS` | `REFRESH_BUILDS` | 340 |
| `REQUEST_PERK_LOADOUT_SAVE` | `BUILD_SAVE` | 341 |
| `REQUEST_PERK_LOADOUT_ACTIVATE` | `BUILD_SELECT` | 344 |
| `REQUEST_ORB_CHARGES` | `ORBS` | 1220 |
| `REQUEST_ORB_CONSUME` | `ORB_FORGET` | 1221 |
| `REQUEST_ORB_REROLL` | | 1222 |
| `REQUEST_ORB_UPGRADE` | | 1223 |
| `REQUEST_CALLBOARD_DATA` | | 1240 |
| `REQUEST_CALLBOARD_ACCEPT` | | 1241 |
| `REQUEST_CALLBOARD_CLAIM` | | 1242 |
| `REQUEST_LFG_MODE_SET` | | 1253 |

`REQUEST_LFG_MODE_SET` sets the mood of the Dungeon Finder, body `"0"` (Fast) or `"1"` (Slow); the server answers with `SEND_LFG_TORMENT_DATA` (1250). There is no client opcode 1252: a request comes back under its own number, and the server's 1252 is the queue tick.

ProjectEbonhold 37 no longer has the old intensity (30) and Objectives Board (101, 102) opcodes: `SS.PLAYER_INTENSITY_POINTS`, `SS.OBJECTIVES_PROPOSALS` and `SS.CURRENT_OBJECTIVE` do not exist.
Every opcode of the catalogue reaches `api:OnServer` as a raw body; the ones with a decoder also reach [`api:SubscribeServer`](#decoded-messages).

## API

| Method | Arguments | Returns | Raises when |
| --- | --- | --- | --- |
| `api:OnServer(opcode, fn)` | number, `fn(body, opcode, sender, distribution)` | `true`, or `false` if this function is already registered for this opcode | `EbonAPI: <addonName>: api:OnServer expects a numeric opcode, got <type>`; `EbonAPI: <addonName>: api:OnServer expects a function for opcode <opcode>, got <type>` |
| `api:OffServer(opcode, fn)` | number, function | `true` if your addon had registered it and it was removed, `false` otherwise | never |
| `api:SendServer(opcode, body?)` | number, string, number or `nil` | `true` | `EbonAPI.Bridge.send expects a numeric opcode, got <type>`; `EbonAPI.Bridge.send expects a string body, got <type>`; `EbonAPI.Bridge.send: body of <n> bytes for opcode <opcode> needs <m> chunks, the limit is 4095 chunks (737100 bytes)` |
| `api:RequestServer(opcode, body, minInterval)` | number, string, seconds | `true`, or `false` when skipped | same as `SendServer` |
| `api:SubscribeServer(opcode, fn)` | number, function | `true`, or `false` when the opcode has no decoder or the function is already subscribed | `EbonAPI.Decoders.subscribe expects (opcode, function)` |
| `api:UnsubscribeServer(opcode, fn)` | number, function | `true` if your addon had subscribed it and it was removed | never |
| `api:ServerState(opcode)` | number | the decoded table of a decoder in state mode, `nil` otherwise | never |
| `api:OnClient(opcode, fn)` / `api:OffClient(opcode, fn)` | number, `fn(body, opcode, origin)` | see [Client messages](client-messages.md) | |
| `api:State()` | | the state module | never |

## Events

| Event | Arguments | Sticky | When |
| --- | --- | --- | --- |
| `SERVER_RUN_DATA` | run | yes | run data received |
| `SERVER_ASH` | ash | yes | the currency amounts changed |
| `SERVER_POOLS` | pools | yes | a message carried the pools (`shard`, `essence`, `artisan`, each `spendable` and `banked`) |
| `SERVER_MULTIPLIER` | number | yes | multiplier received |
| `SERVER_BUILDS` | builds | yes | build list received, an empty one included |
| `SERVER_BUILD_ACTIVE` | slot, builds, design | yes | the server sent the active loadout and wishlist |
| `SERVER_LOADOUT` | loadout | yes | loadouts received |
| `SERVER_CALLBOARD` | board, problem | yes | the Hero's Call Board received; `nil` when the server turned it off; `nil` and the problem when EbonAPI does not recognize it |
| `SERVER_CALLBOARD_RESULT` | result | no | the answer to an accept or a claim at the Hero's Call Board |
| `SERVER_RESULT` | kind, ok, problem | no | the answer to a request, see [Request results](#request-results) |
| `SERVER_OFFER` | offer | yes | the echo offer; after `State.WatchEchoes()` or a first echo getter, see [Echo state](echo-state.md) |
| `SERVER_PERKS` | perks | yes | the echoes owned and locked; same condition |
| `SERVER_ORBS` | orbs | yes | the orb charges; same condition |
| `SERVER_CATALOG` | catalog | yes | the echo catalogue; same condition |
| `CLIENT_MESSAGE` | opcode, body | no | ProjectEbonhold sent a message to the server, after it left; see [Client messages](client-messages.md) |
| `SERVER_MESSAGE` | opcode, body, sender | no | any complete message |
| `STREAM_TIMEOUT` | opcode, id, received, total | no | a message in several parts stopped coming |

## Limits

| | Value |
| --- | --- |
| Outgoing message: the opcode as text, the tab and the body | 240 bytes in one message; longer is cut in slices of 180 bytes of body, up to 4095 slices |
| Incoming message in several parts | at most 400 parts; a message that stops coming for 20 seconds fires `STREAM_TIMEOUT` |
| Request for a reply (330, 340) | `SERVER.NO_ANSWER` after 10 seconds without the answer |
| Ash amount | up to `18446744073709551615`, available as `State.MAX_ASH`, a text |

!!! tip "🎮 Try it"
    Call `EbonAPI.Opcodes.describe(13)` to see the name of an opcode, such as `SEND_PLAYER_RUN_DATA (13)`. If a server message is refused, the **Problems** page of the EbonAPI window lists it; turn on **Show network errors** to see the network ones.

## See also

- [ProjectEbonhold](ebonhold.md) for the client's own services and its way of sending.
- [Modules](../reference/modules.md) for every function of `EbonAPI.State`.
- [Decoders](decoders.md), [Client messages](client-messages.md) and [Echo state](echo-state.md) for the other messages.
- [Opcodes](../reference/opcodes.md) and [Decoders reference](../reference/decoders.md) for the catalogues.
- [Echo profile](echo-profile.md) for what other players learn of your builds.
- [Cookbook: run tracker](../cookbook/run-tracker.md) for a complete example built on `SERVER_RUN_DATA`.
