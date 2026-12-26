# 🔮 Echo state

Read the echoes the server offers, the ones you own, the orb charges and the discovered-echo catalog as ready-to-use tables, or follow them with four sticky events.

## What it does

The server tells the client which echoes are on offer, which ones the player owns, how many orb charges are left and which echoes are discovered. EbonAPI keeps the last message of each kind and gives it to you:

- as **getters** on the state object (`State.GetOffer()`, `State.GetOwned()`, `State.GetLocked()`, `State.GetPending()`, `State.GetOrbs()`, `State.GetCatalog()`);
- as four sticky **events** (`SERVER_OFFER`, `SERVER_PERKS`, `SERVER_ORBS`, `SERVER_CATALOG`) that replay their last value to a late subscriber, see the [glossary](../reference/glossary.md);
- with `State.WatchEchoes()` to arm all four events at once.

Two more things follow what the client itself sends and the server answers: the echo being picked (`State.GetPendingPick()`) and the orb spends (`CLIENT_ORB_SPEND`, `SERVER_PICK_RESULT`), see [Pending pick and orb spending](#pending-pick-and-orb-spending).

Nothing is decoded until you ask: EbonAPI offers everything to any addon, but no echo message is parsed unless an addon calls a getter, calls `State.WatchEchoes()` or subscribes to the decoder itself.

## Quick example

```lua title="MyAddon.lua"
local api = EbonAPI:NewAddon("MyAddon", 2, 3)
local State = api:State()

-- arm the four echo events once; late subscribers get the last value at once
State.WatchEchoes()

api:On("SERVER_OFFER", function(event, offer)
  api:Debug(#offer.choices .. " echoes on offer, " .. (offer.pendingRolls or 0) .. " rolls waiting")
end)

api:On("SERVER_PERKS", function(event, perks)
  api:Debug(#perks.owned .. " echoes owned, " .. #perks.locked .. " locked, " .. tostring(perks.maxSlots) .. " slots")
end)

-- or just ask, at any time
local orbs = State.GetOrbs()

if orbs then
  api:Debug("Orb charges: " .. orbs.charges)
end
```

!!! tip "🎮 Try it"
    Call `/run local o = EbonAPI:NewAddon("Try", 1, 0):State().GetOffer() print(o and #o.choices or "nothing yet")` while an echo choice is on screen.

## How it works

Four echo messages are decoded by EbonAPI's decoder registry, in "state" mode (see [decoders](decoders.md)):

| Opcode | Name | State name | Event | Getters |
| --- | --- | --- | --- | --- |
| 16 | `SEND_PLAYER_PERK_CHOICE` | offer | `SERVER_OFFER` | `GetOffer`, `GetPending` |
| 18 | `SEND_PLAYER_PERK_GRANTED` | owned echoes | `SERVER_PERKS` | `GetOwned`, `GetLocked` |
| 1220 | `SEND_ORB_CHARGES` | orb charges | `SERVER_ORBS` | `GetOrbs` |
| 530 | `SEND_ECHO_DISCOVERY` | catalog | `SERVER_CATALOG` | `GetCatalog` |

**Who decodes, and when.** A "state" decoder always keeps the last raw body of its opcode (just a string reference, no parsing). It decodes in two cases only:

1. **On demand**: a getter, or `Handle:ServerState(opcode)`, decodes the last body the first time it is asked, then caches the result until a new message arrives.
2. **On every message**, as soon as at least one subscriber exists on that opcode.

**Without any request**, nothing is decoded: no table is built, no event fires. The raw body is still kept, so a getter called later sees the last message, even one that arrived before the call.

**Getters arm the watch.** The first call of a getter subscribes to its opcode (SS 16 for `GetOffer`/`GetPending`, SS 18 for `GetOwned`/`GetLocked`, SS 1220 for `GetOrbs`, SS 530 for `GetCatalog`). From then on every message of that opcode is decoded when it arrives and its event fires.

**Events need the watch.** `api:On("SERVER_OFFER", ...)` alone does not arm anything: without a prior getter call or `State.WatchEchoes()`, the event never fires. Arm it first, or subscribe to the decoder directly with `api:SubscribeServer(16, fn)`, which gives the decoded table of the registry (see [decoders](decoders.md) and [reference/decoders-echoes.md](../reference/decoders-echoes.md)).

**Arming replays.** When a watch is armed and the last body is already decoded to a valid value, that value is emitted at once, so the sticky event is never empty for a late addon. A body the decoder rejected leaves the getter at `nil` and fires no event; the rejection is counted (`SERVER.BODY_REJECTED`).

The event shapes are built from the decoder values: `SERVER_OFFER`, `SERVER_ORBS` and `SERVER_CATALOG` carry the decoder table unchanged; `SERVER_PERKS` carries the SS 18 table split in two lists (see below). Every table is a deep copy: change it freely.

## Getters

All getters are on the state object, `api:State()`. They return `nil` before the first valid message (or after the last one was rejected), and never raise. Tables are copies: writing in them changes nothing in EbonAPI.

### `State.GetOffer()`

The echo choice on screen (SS 16). Use it to show or auto-pick cards.

```lua
{
  pendingRolls = number | nil,       -- rolls waiting, only when the body gave "N|" with N > 0
  specDraw     = { chosen = number } | nil,  -- spec draw entry "S,<n>"
  droppedFourth = true | nil,        -- the server sent four cards and the fourth was dropped
  choices = {                        -- may be empty: no choice pending
    { spellId = number, quality = number, flag = number,
      frozen = boolean,              -- flag 1
      carried = boolean,             -- flag 2
      memory = boolean,              -- flag 3
      memoryRemaining = number | nil }, -- flag 3 only
    ...
  },
}
```

An empty body gives `{ choices = {} }` (valid: no choice). With four cards, the fourth is removed like ProjectEbonhold does and `droppedFourth` is `true`. A card without numeric id (or id 0) or without numeric quality is skipped. A non-empty body with no card and no `S,<n>` is rejected (`no_card`) and the getter stays `nil`.

```lua
local offer = State.GetOffer()

for _, card in ipairs(offer and offer.choices or {}) do
  print(card.spellId, card.quality, card.frozen and "frozen" or "")
end
```

### `State.GetPending()`

The number of rolls waiting (`pendingRolls` of the offer), or `nil` when there is none, or no offer yet. It is not a table.

```lua
local rolls = State.GetPending() or 0
```

### `State.GetOwned()` and `State.GetLocked()`

The echoes the player holds (SS 18), split in two calls: those not locked and those locked. Same shape:

```lua
{
  maxSlots = number | nil,
  perks = {
    { spellId = number, stack = number, maxStack = number,
      quality = number,            -- 0 when the body has no quality
      locked = boolean },          -- always false for GetOwned, true for GetLocked
    ...
  },
}
```

The order of the message is kept inside each list. `maxSlots` is the first field of the body, as sent (not clamped to a positive value). An empty body gives `{ perks = {} }` with `maxSlots = nil`. Each entry is listed once, with its `stack`: EbonAPI does not repeat an entry `stack` times. The `perks` field is named like that in both getters (the `owned` and `locked` names exist only on the `SERVER_PERKS` event).

```lua
local owned = State.GetOwned()

if owned then
  print(#owned.perks .. " owned, " .. #State.GetLocked().perks .. " locked")
end
```

### `State.GetOrbs()`

The Orb of Lost Memories charges (SS 1220).

```lua
{ charges = number, appliedDelta = number | nil, pendingOffers = number | nil }
```

`appliedDelta` is `nil` when absent or not numeric. `pendingOffers` is `nil` when the body has no third field, `0` when the field is there but not numeric.

### `State.GetCatalog()`

The discovered echoes (SS 530).

```lua
{
  entries  = { { spellId = number, count = number, enabled = boolean }, ... }, -- body order
  counts   = { [spellId] = count },
  disabled = { [spellId] = true },    -- only the entries sent with enabled = 0
}
```

`count` is 1 when the body gives none. An empty body gives three empty tables (valid). Unreadable entries are skipped; a non-empty body without a single readable entry is rejected (`no_entry`).

### `State.IsEchoDiscoveryReceived()` and `State.GetEchoDiscovery(spellId)`

Two shortcuts on the catalog. They arm SS 530 like `GetCatalog()`.

- `State.IsEchoDiscoveryReceived()` returns `true` once a valid catalog message was seen, `false` before.
- `State.GetEchoDiscovery(spellId)` returns `nil` before the first catalog. After that it returns `{ discovered = boolean, count = number, enabled = boolean }`. An echo that is not in the catalog gives `discovered = false`, `count = 0` and `enabled = true`.

```lua
local info = State.GetEchoDiscovery(12345)

if info and info.discovered and not info.enabled then
  print("tome off")
end
```

### `State.GetAutoAcceptLoadoutEchoes()`

Reads the ProjectEbonhold setting "auto accept loadout echoes". Returns `true` or `false`, or `nil` when the options service of ProjectEbonhold is not available. This one reads a setting of the game addon: it decodes no message and does not arm any watch.

## Events

All four are sticky and carry one argument after the event name. They fire only when the watch is armed (a getter or `State.WatchEchoes()`), once per valid message, plus once when armed if a value already exists.

| Event | Argument | Same as | Fed by |
| --- | --- | --- | --- |
| `SERVER_OFFER` | offer | `GetOffer()` | SS 16 |
| `SERVER_PERKS` | `{ maxSlots, owned = {perk...}, locked = {perk...} }` | `GetOwned().perks` and `GetLocked().perks` in one table | SS 18 |
| `SERVER_ORBS` | orbs | `GetOrbs()` | SS 1220 |
| `SERVER_CATALOG` | catalog | `GetCatalog()` | SS 530 |

A message the decoder rejects fires nothing and the previous value stays.

The sticky values are cleared by `State.reset()`, which also stops the watch (the decoders keep the last raw body, so the next getter call arms the watch again and replays it). Nothing in EbonAPI calls `State.reset()` by itself.

```lua
api:On("SERVER_CATALOG", function(event, catalog)
  for spellId in pairs(catalog.disabled) do
    print("tome off:", spellId)
  end
end)
```

## Pending pick and orb spending

These follow the client's own messages, seen through [`CLIENT_MESSAGE`](client-messages.md) (client opcodes 17, 27, 203, 207, 349, 1221 and 1222) and the server's answer (opcode 1000). They are armed with the state itself (`State.enable()`), not by a getter, so a pick sent before your first call is still known.

### `State.GetPendingPick()`

The `spellId` (a whole number above 0) of the echo the client asked to pick (client opcode 17, `REQUEST_PLAYER_PERK_SELECTION`) and the server has not answered yet, or `nil` when none waits or none was seen. It is cleared by the server's answer (opcode 1000, successful or refused), by `State.reset()` and by `State.disable()`. It has no time limit.

A body that is not a whole number above 0 does not change the pick: it is reported as the problem `ECHOES.CLIENT_BODY` (class rejection, see [Errors](../reference/errors.md#echo-problems)).

```lua
local spellId = State.GetPendingPick()   -- nil when no pick waits
```

!!! warning "Order at opcode 1000"
    ProjectEbonhold's handler and EbonAPI's listener each get the server's answer from their own frame, and **the order between them is not guaranteed**. From inside a ProjectEbonhold handler of opcode 1000, `GetPendingPick()` may already be `nil`. Read `spellId` in the event `SERVER_PICK_RESULT` instead, which carries the pick that was waiting.

### `CLIENT_ORB_SPEND`

Fires when the client sends an orb spend (client opcode 1221, `REQUEST_ORB_CONSUME`, body `<orbs>|<id>[,<id>...]`). Not sticky. The argument:

```lua
{ orbs = number, spellIds = { number, ... }, total = orbs * #spellIds }
```

It is also fired for the spends of EbonBuilds. The body is read at each spend, even when nobody subscribes. A body that is not of that form (`orbs` or an id of `0`, a doubled or trailing comma, not numbers) fires nothing and is reported as `ECHOES.CLIENT_BODY`.

### `CLIENT_ECHO_GESTURE`

Fires when the client sends a gesture on the echo offer. Not sticky. The argument:

```lua
{
  gesture = "pick" | "freeze" | "banish" | "reroll" | "orbReroll" | "memory",
  index = number | nil,     -- position of the card aimed at, 1 to 4; nil for a reroll or a refused souvenir
  spellId = number | nil,   -- the echo aimed at
  cards = { { spellId, quality, frozen, carried, memory }, ... },  -- the cards on the table when it was sent
  by = "player" | "addon" | "ebonhold",
  orb = boolean,            -- an orb offer was pending
  specDraw = number | nil,  -- 0 on the level 10 spec draw, the chosen spec family on later spec draws
}
```

| Gesture | Client opcode | Body |
| --- | --- | --- |
| `pick` | 17 `REQUEST_PLAYER_PERK_SELECTION` | spell id |
| `freeze` | 207 `REQUEST_FREEZE_PERK` | card index from 0 |
| `banish` | 203 `REQUEST_BANISH_PERK` | card index from 0 |
| `reroll` | 27 `REQUEST_REROLL` | empty |
| `orbReroll` | 1222 `REQUEST_ORB_REROLL` | orbs spent |
| `memory` | 349 `REQUEST_PERK_MEMORY_DRAW` | empty |

`by` tells who sent it. `"addon"`: an action of `EbonAPI.Actions` was running, or the message left through EbonAPI's queue. `"ebonhold"`: a pick that ProjectEbonhold's own auto-accept takes (option `autoAcceptLoadoutEchoes` on, no orb offer, not the level 10 spec draw, and an echo the loadout still asks for). `"player"`: anything else, that is a click in ProjectEbonhold's window.

The cards come from ProjectEbonhold's live table, so a card that replaced a banished one is there. A freeze or banish body that is not a card index fires nothing and is reported as `ECHOES.CLIENT_BODY`.

```lua
api:On("CLIENT_ECHO_GESTURE", function(event, g)
  if g.by == "player" then print(g.gesture, g.spellId) end
end)
```

### `SERVER_PICK_RESULT`

Fires when the server answers an echo pick (opcode 1000). Not sticky. The argument:

```lua
{ ok = boolean, count = number, spellId = number | nil }
```

`ok` is `count > 0`. `spellId` is the pick that was waiting, as `GetPendingPick()` held it just before the answer cleared it, or `nil` when none was seen. The event `SERVER_RESULT` with kind `"pick"` is unchanged and still fires. A body that is not a number fires neither of them and is rejected as before.

```lua
api:On("SERVER_PICK_RESULT", function(event, result)
  print(result.ok and "picked" or "refused", result.spellId)
end)
```

### `Ebonhold.IsOfferPending()`

On `api:Ebonhold()`, not on the state: asks ProjectEbonhold's orb service whether an offer is pending. It returns `true` or `false`, or `nil` and a problem object when it cannot ask: `PE.MISSING` when the orb service or its function is absent, `PE.CALL_FAILED` when the call raised. `api:Ebonhold().Orbs()` gives ProjectEbonhold's own orb service table, unchanged. See [ProjectEbonhold](ebonhold.md).

The names of the echoes, their qualities and their groups are in the [Echo catalog](echo-catalog.md).

## API

| Call | Returns | Notes |
| --- | --- | --- |
| `State.WatchEchoes()` | `true` | Arms the four watches (SS 16, 18, 1220, 530). Already armed ones are left alone. |
| `State.GetOffer()` | table or `nil` | Arms SS 16. |
| `State.GetPending()` | number or `nil` | Arms SS 16. |
| `State.GetOwned()` | table or `nil` | Arms SS 18. |
| `State.GetLocked()` | table or `nil` | Arms SS 18. |
| `State.GetOrbs()` | table or `nil` | Arms SS 1220. |
| `State.GetCatalog()` | table or `nil` | Arms SS 530. |
| `State.IsEchoDiscoveryReceived()` | boolean | Arms SS 530. |
| `State.GetEchoDiscovery(spellId)` | table or `nil` | Arms SS 530. |
| `State.GetAutoAcceptLoadoutEchoes()` | boolean or `nil` | Reads a setting, arms nothing. |
| `State.GetPendingPick()` | number or `nil` | The pick waiting for the server's answer. Arms nothing: always followed. |
| `Ebonhold.IsOfferPending()` | `true`/`false`, or `nil` and a problem | Asks ProjectEbonhold's orb service. |

**What `State.WatchEchoes()` costs.** Once armed, every message of the four opcodes is decoded on arrival (instead of only when asked), turned into a copy and emitted: a few small tables per message. There is no other work and no timer. `State.WatchEchoes()` is cheap to call again.

**How to stop.** There is no public call to stop one watch. Subscribers you added with `api:SubscribeServer` are removed when your addon is torn down. The watches of `State.WatchEchoes()` and of the getters belong to EbonAPI's state, shared by every addon; they stop with `State.reset()` or `State.disable()`.

## Limits

- Before the first message, every getter returns `nil`; a getter that returns a table can still describe an empty situation (`choices = {}`, `perks = {}`).
- The state follows only the last message of each opcode. There is no history.
- A getter or `State.WatchEchoes()` called after the message still sees it, as the raw body is kept; but a message rejected by the decoder leaves `nil`.
- The registry tables of SS 16, 18, 1220 and 530 are the ones documented in [reference/decoders-echoes.md](../reference/decoders-echoes.md). The state differs from them in one place only: `GetOwned`, `GetLocked` and `SERVER_PERKS` split the SS 18 `perks` list on the `locked` flag. `GetOwned().perks` and `GetLocked().perks` together hold the same entries as the registry `perks` list, in the same order inside each list.
- `GetOffer`, `GetOrbs`, `GetCatalog` and their events give exactly the registry value (copied).
- The loadout messages (SS 531, 540, 541, 542) have no getter here: use `api:SubscribeServer` or the build state of [server.md](server.md) (`SERVER_BUILDS`).

## See also

- [Decoders](decoders.md): `SubscribeServer`, `ServerState`, the "state" and "event" modes.
- [Echo decoders reference](../reference/decoders-echoes.md): the exact body of SS 16, 18, 1220 and 530.
- [Opcodes](../reference/opcodes.md): the catalog of server and client opcodes.
- [Server](server.md): the other parsed state and events.
- [Echo catalog](echo-catalog.md): names, qualities and groups of the echoes.
- [Client messages](client-messages.md): `CLIENT_MESSAGE`, which feeds the pending pick and the orb spends.
