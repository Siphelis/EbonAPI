# 🧩 Decoders

Turn a raw server message into a ready-to-use table, only when you ask for it.

## What it does

Every message from the Ebonhold server is a number (the **opcode**) and a text (the **body**). EbonAPI ships a **decoder** for each message it knows: a small function that reads the body and returns a table. The full list is in the [decoder catalogue](../reference/decoders.md); the opcode names are in the [opcode catalogue](../reference/opcodes.md).

Nothing is decoded on its own. EbonAPI offers every decoder to any addon, but a decoder runs only when someone asks:

- you **subscribe** with `api:SubscribeServer(opcode, fn)`: the decoder runs for each message of that opcode, and `fn` receives the table;
- or you **read** with `api:ServerState(opcode)`: the decoder runs once, on the last message received.

With no subscriber and no reader, a message is only handed to the plain `api:OnServer` functions (see the [Server guide](server.md)); no decoder runs, no table is built. EbonBuilds, Auto Call Board and the Skill Tree decode nothing by themselves any more: they use the same calls you do.

## Quick example

```lua title="MyAddon.lua"
local api = EbonAPI:NewAddon("MyAddon", 2, 3)

-- SS 2 SEND_ACCOUNT_DP: the Donation Points balance of the account (event mode)
local function onBalance(value, opcode, body)
  print("DP balance:", value.balance)
end

api:SubscribeServer(EbonAPI.SS.SEND_ACCOUNT_DP, onBalance)

-- SS 1258 SEND_RAID_FINDER_DATA (state mode): read it whenever you need it
local data, rawBody = api:ServerState(EbonAPI.SS.SEND_RAID_FINDER_DATA)

if data then
  print("Raid Finder: release", data.release, "maps", #data.maps)
end
```

## Two modes

Each decoder is registered in one of two modes. The [catalogue](../reference/decoders.md) gives the mode of every opcode.

| Mode | For | How you get the value |
|---|---|---|
| `event` (default) | one-shot messages: a result, a notification, a list sent when it changes | `api:SubscribeServer`. A message that arrives while nobody is subscribed is lost. |
| `state` | a complete picture a window reads when it opens (the Raid Finder data, the reaper contracts) | `api:ServerState(opcode)` at any time, and/or `api:SubscribeServer` |

In `state` mode EbonAPI keeps the **last raw body** of the opcode from the moment the decoder is registered, as a plain string reference, and decodes it only when:

- you call `api:ServerState(opcode)`: the result is cached, so you get the same table back until a new body arrives, and nothing is decoded again for a body that did not change;
- or at least one subscriber exists when a body arrives: it is decoded at once and delivered.

A new body clears the cache. Subscribing to a `state` opcode does not replay the last value: call `api:ServerState` right after subscribing to get it.

## `api:SubscribeServer(opcode, fn)`

```lua
local ok = api:SubscribeServer(opcode, fn)
```

`fn(value, opcode, body)` is called with:

| Argument | Meaning |
|---|---|
| `value` | the decoded table. Never `nil`: a rejected message is not delivered. |
| `opcode` | the opcode number. |
| `body` | the raw body text, the same string `api:OnServer` would give you. |

Return value: `true` when `fn` is now subscribed, `false` when it is not:

- there is no decoder for that opcode (check with `EbonAPI.Decoders.has(opcode)`);
- the same function is already subscribed to that opcode.

An error is raised (and nothing is subscribed) when `opcode` is not a number or `fn` is not a function.

Your function is called under protection: if it raises an error, the error is reported with your addon's name, and the other subscribers still run. The return value of `fn` is ignored.

## `api:UnsubscribeServer(opcode, fn)`

Removes a function **your addon** subscribed. Returns `true` if it was removed, `false` if it was not subscribed by you (it cannot remove another addon's function). When your addon is torn down, its subscriptions are removed for you.

## `api:ServerState(opcode)`

```lua
local value, rawBody = api:ServerState(opcode)
```

Returns the decoded last message and its raw body, or `nil` when:

- the opcode has no decoder, or its decoder is in `event` mode (nothing is kept);
- no message of that opcode has arrived yet;
- the last message was rejected (see below). In that case the call returns `nil, rawBody`: the raw body of the rejected message is still returned.

Calling it costs one decoding the first time after a new body, and nothing afterwards.

## Rejected messages

A decoder never raises an error for a body it does not understand. It returns `nil` and a short reason. EbonAPI then:

- reports one `SERVER.BODY_REJECTED` problem (class "rejet") with the facts `opcode`, `reason`, `field` (the decoder name, for example `SEND_ACCOUNT_DP`) and `sample` (the first 60 characters of the body, or the Lua type if the body is not text);
- delivers **nothing** to your subscribers, and `api:ServerState` returns `nil, rawBody` for it.

You never see a half-decoded table. The registry rejects the body without raising an error and reports the problem `SERVER.BODY_REJECTED`; if your addon needs to know that a message was ignored, listen to that problem.

A decoder that raises an error (a bug) is caught: it is reported as a Lua error, and treated like a rejection for your subscribers (nothing delivered, no `SERVER.BODY_REJECTED` problem).

```lua title="Seeing a rejection"
-- SEND_ACCOUNT_DP expects a number. A message "twelve" on that opcode,
-- with a subscriber:
--   your function is not called, api:ServerState returns nil,
--   and one SERVER.BODY_REJECTED problem is reported
--   (opcode 2, reason "not_a_number", field "SEND_ACCOUNT_DP", sample "twelve").
api:SubscribeServer(EbonAPI.SS.SEND_ACCOUNT_DP, function(value)
    print("DP:", value)   -- never called for "twelve"
end)
```

## Nothing runs without a subscriber

This is the rule behind the whole system, and it is visible in the code:

- **Event mode.** The decoder is connected to the incoming messages only while it has subscribers. The first `SubscribeServer` for an opcode connects it; the last `UnsubscribeServer` (or the teardown of the last subscribing addon) disconnects it. Between the two, a message of that opcode is not decoded at all.
- **State mode.** The connection is permanent, but it only stores the raw body (one assignment, no parsing). Decoding happens at `ServerState`, or on arrival when there is a subscriber. Unsubscribing the last subscriber does **not** disconnect it: the raw body keeps being stored, so that a later `ServerState` still sees the latest message. The cost is one string reference per opcode.
- A message is decoded **once per body**, however many subscribers there are; they all receive the same table. Treat it as read-only.

## Decoders and the rest of EbonAPI

- **`api:OnServer(opcode, fn)`** gives you the raw body, with no decoder involved, and works for every opcode, including those without a decoder. Decoders and `OnServer` are independent: you can use both on the same opcode.
- **State, events and getters.** What the [Server guide](server.md) calls state (`api:State()`, `SERVER_RUN_DATA`, the loadouts, the call board...) is decoded by EbonAPI's own code, immediately and independently of the decoder registry. Subscribing here does not change it, and it does not depend on you. The Echo getters and the events `SERVER_OFFER`, `SERVER_PERKS`, `SERVER_ORBS` and `SERVER_CATALOG` are the exception: they are built on this registry and decode only once someone asks. See [Echo state](echo-state.md).
- **Several parts.** Long messages are put back together before any decoder or `OnServer` function sees them; decoders always get the complete body.

## Writing your own decoder

Any addon can add a decoder for an opcode that has none:

```lua title="MyAddon.lua"
local registered = EbonAPI.Decoders.register(9001, {
  name = "SEND_MY_THING", family = "MyAddon", mode = "event",
  decode = function(body, opcode)
    local id = tonumber(body)

    if not id then
      return nil, "not_a_number"   -- a rejection: nothing raised
    end

    return { id = id }
  end,
})

print(registered)   --> true
```

`Decoders.register(opcode, spec)`:

- `opcode` must be a number and `spec.decode` a function, otherwise an error is raised; `spec.mode` must be `"event"` (the default) or `"state"`, otherwise an error is raised;
- it returns `true` when registered and `false` when the opcode already has a decoder (the first one stays; nothing is replaced);
- `spec.name` and `spec.family` are used by the rejection problem;
- the decoder must be a pure function of the body: no events, no stored state, no error for a body it does not understand (return `nil, "reason"` instead).

Built-in decoders are registered while EbonAPI loads, after `Server\Decoder.lua` and in the order of the `.toc` file (Echoes, EchoLoadouts, Loadouts, Shop, Checkpoints, RunDeath, VoidStorage, GmTicket, Instance, Collections, Prestige, ClassTree, ReaperContracts, Callboard, DungeonFinder, Trials, Spec, Hardmode, Portals, Extraction, RaidFinder, Toolbelt, RaidLockout). Because the first registration wins, an opcode registered by a built-in file cannot be replaced.

## Checking for a decoder

| Call | Returns |
|---|---|
| `EbonAPI.Decoders.has(opcode)` | `true` when a decoder exists. |
| `EbonAPI.Decoders.get(opcode)` | what `api:ServerState` calls. |
| `EbonAPI.Decoders.raw(opcode)` | the last raw body kept for a `state` opcode, or `nil`. Nothing is decoded. |
| `EbonAPI.Decoders.decode(opcode, body)` | decodes a body you give, without any subscriber. Returns the table, or `nil` and a reason (`"no_decoder"` when the opcode has none, `"error"` when the decoder raised). Reports no problem. |
| `EbonAPI.Decoders.split(text, sep)` | helper for your own decoders: cuts `text` at each plain `sep` and returns the list and its length. |

!!! tip "🎮 Try it"
    In game, type `/run print(EbonAPI.Decoders.has(EbonAPI.SS.SEND_ACCOUNT_DP))` to check that a decoder exists for an opcode (`true`), then subscribe with `api:SubscribeServer` to receive its messages.

## API summary

| Call | Purpose |
|---|---|
| `api:SubscribeServer(opcode, fn)` | `fn(value, opcode, body)` for each decoded message. Returns `true`/`false`; errors on bad arguments. |
| `api:UnsubscribeServer(opcode, fn)` | Remove your own subscription. Returns `true`/`false`. |
| `api:ServerState(opcode)` | `value, rawBody` of the last message of a `state` opcode, or `nil` (`nil, rawBody` when that message was rejected). |
| `api:OnServer(opcode, fn)` | Raw body for any opcode (see [Server](server.md)). |
| `EbonAPI.Decoders.register(opcode, spec)` | Add a decoder; `false` if the opcode has one. |

## Limits

| Limit | Detail |
|---|---|
| One decoder per opcode | The first registration wins; a second returns `false`. |
| No decoder, no table | `SubscribeServer` returns `false` for an opcode without a decoder. Use `OnServer` for the raw body. |
| `event` mode keeps nothing | A message received with no subscriber is gone. Read the Echo and run getters, or use a `state` opcode. |
| No replay on subscribe | A new subscriber receives only the next messages, even in `state` mode. |
| Rejections are silent for subscribers | They get nothing; the only trace is the problem. |
| Shared table | All subscribers receive the same table; copy it if you change it. |
| A `state` listener never disconnects | After the first message, one raw body per `state` opcode stays in memory. |
| A bad decoder is contained | An error raised by `decode` is caught and reported; subscribers see nothing. |

## See also

- [Decoder catalogue](../reference/decoders.md) — every decoder, its fields and its rejections.
- [Opcode catalogue](../reference/opcodes.md) — the names and numbers of the messages.
- [Messages sent by the client](client-messages.md) — the other direction.
- [Echo state](echo-state.md) — the Echo getters built on the decoders.
- [Server](server.md) — `OnServer`, state and events.
