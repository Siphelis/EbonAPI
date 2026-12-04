# 🎯 Actions

Ask the Ebonhold server for something, one call per request, without building an opcode or a body yourself.

## What it does

`EbonAPI.Actions` has one function for each client message (CS) of ProjectEbonhold (PE): `LockEcho`, `BanishEcho`, `CreateWishlist`, `SellJunkItems` and 119 more (the [catalogue](../reference/actions.md) lists them all). Each function:

- checks your arguments first and tells you what is wrong;
- hands the request to the public service of PE when PE has one, so PE sends it with its own guards; otherwise it puts it in EbonAPI's paced queue;
- never sends a message straight to the server (`SendToServer`);
- never raises, and returns a table you can read;
- does nothing by itself: no timer, no automatic send. An action acts only when you call it.

The answer of the server is not waited for. To read it, subscribe to the matching server message (see [Decoders](decoders.md)); `CreateWishlist` is the one action that can hand you the answer itself (see [CreateWishlist and onResult](#createwishlist-and-onresult)).

## Call an action

```lua title="Reroll.lua (EbonBuilds)"
local outcome = EbonAPI.Actions.SelectEcho(pick.spellId)

if not outcome.sent then
  Abort(nil)
  return false
end
```

The call needs no setup. `EbonAPI.Actions.<Name>` is a global function of EbonAPI; the arguments and bounds of each action are in its entry of the reference ([echoes](../reference/actions-echoes.md), [collections](../reference/actions-collections.md), [run](../reference/actions-run.md), [world](../reference/actions-world.md)).

## The value returned

Every action returns the same table:

| Field | Meaning |
| --- | --- |
| `sent` | `true` when the request was handed to PE or to the queue. It does not mean the server accepted it |
| `problem` | `nil` when `sent` is `true`; otherwise the `Problem` that says why |
| `via` | `"service"` (PE sent it), `"queue"` (EbonAPI's queue sent it), `nil` when nothing was sent |

A refusal is already reported to the player by EbonAPI (it goes through `Problems`, with the texts below): you do not have to show it again. Look at `problem` only to decide what to do next.

`problem.code` is the full code, for instance `EBONAPI.ACTION.BAD_ARGS`, and `problem.facts` holds the details (`action`, `reason`, and `service` for a refusal):

```lua
local A = EbonAPI.Actions
local r = A.send({}, "")
-- r.sent == false and r.problem.code == "EBONAPI.ACTION.BAD_ARGS"
```

## The problems

| Code | Texts of the player | When |
| --- | --- | --- |
| `ACTION.BAD_ARGS` | `{addon}: the action {action} was refused because of invalid arguments: {reason}` | An argument is wrong, so nothing was sent. `reason` says which one |
| `ACTION.REFUSED` | `{addon}: the action {action} was refused by the {service} service: {reason}` | PE has a service for this request and it said no, or an action knew in advance it would |
| `ACTION.NOT_SENT` | `{addon}: the action {action} could not be sent: {reason}` | PE raised an error, the opcode is unknown, or the queue refused the message |
| `ACTION.NO_DECODER` | `{addon}: the action {action} has no decoder for its reply: {reason}` | `CreateWishlist` was given `onResult` but nothing decodes its answer |

What each one means for you:

- **`ACTION.BAD_ARGS`.** Fix the call. Examples taken from the tests of the platform: `BanishEcho(3)` (the card index is 0, 1 or 2), `LockEcho(0)` (a spell id is a positive integer), `CreateWishlist("n", { { spellId = 1, stacks = 0 } })` (a stack count is 1 or more), `CreateWishlist("L", {})` (the list must not be empty), `ToggleTome(555)` with no service in PE (the queue path needs `{ tome = ..., enable = ... }`). The body that cannot be built is also reported here, as `body not built: ...`.
- **`ACTION.REFUSED`.** Not an error in your code: the situation does not allow it right now. The `reason` fact says which, for instance "a reroll is already in flight" for `RerollEchoes`, or `ProjectEbonhold is busy with another build action (guard of 3 s)` for `CreateWishlist`. Try again later or tell the player.

A refusal is not always a `problem`. For the anvil actions `QueryLegendaryUpgrade(bag, slot)` and `UpgradeLegendary(bag, slot)` (CS 316 and 317), the call is only sent. If the player stands too far from the Enchanted Anvil, the server refuses in its reply (SS 516/517), and the decoded result carries `pattern = "anvilTooFar"`. See [Actions: collections](../reference/actions-collections.md#querylegendaryupgrade).
- **`ACTION.NOT_SENT`.** The request did not leave. See `reason`: `ProjectEbonhold raised: ...`, `unknown opcode ...`, `the queue refused the message`, or a body too long (see below). Nothing is queued in that case.

`Actions.send` uses the same codes with the fact `action = "send"`: a name that is not a CS gives `ACTION.NOT_SENT`, a wrong type for the name or a body that is not a string gives `ACTION.BAD_ARGS`.

## Long bodies

On the queue path, a message of up to 240 bytes (the opcode as digits, the tab and the body together) goes as one message. A longer body is not refused: it is cut into **slices of 180 bytes** and each slice goes through the queue, in order, as its own message. The messages are contiguous and follow the pace of the queue, so a long body takes as many turns as it has slices (`ceil(length / 180)`).

The only refusal is a body that needs **more than 4095 slices** (737,100 bytes). The action then returns `ACTION.NOT_SENT`, nothing is queued, and the reason names the size and the limit. From the test `ebonapi_entrees_actions`, with `A = EbonAPI.Actions`:

```lua
r = A.send("REQUEST_REROLL", string.rep("x", 300))
-- sent = true, via = "queue": two slices in the queue

r = A.send("REQUEST_REROLL", string.rep("x", 4095 * 180))
-- sent = true: 4095 slices, the largest body accepted

r = A.send("REQUEST_REROLL", string.rep("x", 4095 * 180 + 1))
-- sent = false, ACTION.NOT_SENT; the reason contains "4096 chunks" and "limit is 4095"
```

The limits of the incoming side (400 parts, 20 seconds) are different; see [Limits](../reference/limits.md).

## CreateWishlist and onResult

`CreateWishlist(name, echoes, options)` sends a list of echoes to the server as a new wishlist (`options.slot` = 0, the default) or over an existing one. `echoes` is a list of `{ spellId = n, stacks = n, locked = bool }` (`stacks` defaults to 1, at least one entry). `options.onResult` is optional; if you give a function, EbonAPI listens to the next SS 541 whose `op` is `"upload"` and calls your function **once** with:

```lua
result = { ok, status, op, slot, skipped, reason, late }
```

- An answer: `late = false`, `ok = true` for status `"OK"` (then `slot` is the slot of the wishlist), otherwise `ok = false` with `status = "FAIL"` and a `reason` from the server.
- No answer within 30 seconds (`EbonAPI.Actions.WINDOW`): your function is called with `late = true`, `ok = false` and `status = "TIMEOUT"`.
- If the call itself fails (`sent = false`), `onResult` is never called: the refusal is in the returned `problem`.
- Without `onResult`, the action only sends; nothing listens.

This is how EbonBuilds uses it (build detail window):

```lua
local list = {}
for i = 1, n do
    list[i] = { spellId = ids[i], stacks = stacks[i], locked = locked[ids[i]] and true or false }
end
local answered = false
EbonAPI.Actions.CreateWishlist(name, list, { slot = 0, onResult = function(result)
    if answered then return end
    answered = true
    Answer(name, result)
end })
```

```lua
local function Answer(name, r)
    if r.late then
        -- no answer in EbonAPI.Actions.WINDOW seconds
    elseif r.ok then
        -- the wishlist was created
    else
        -- refused: r.reason or r.status says why
    end
end
```

The `locked` flag of an entry (or `avoid`) is written as `1` in the body; in a wishlist it means "this echo is refused". The full list of bounds and the exact body are in the [CreateWishlist entry](../reference/actions-echoes.md#createwishlist). When two calls wait at the same time, each answer goes to the oldest waiting call.

## Send any message: Actions.send

For a client message that has no action, or to test, `Actions.send(cs, body)` sends one body through the queue, by CS name or number; it never uses a PE service. The body must be a string (or `nil` for an empty one).

```lua
r = A.send("REQUEST_REROLL", "")
r = A.send(30, "99")
```

Both are accepted by the test `ebonapi_entrees_actions`. For the real requests prefer the action, which checks the arguments and uses the service of PE when there is one.

## See also

- [Actions reference](../reference/actions.md): the rules, the problem codes and the table of the 123 actions
- [Client messages](client-messages.md): watch what PE and EbonAPI send, with `CLIENT_MESSAGE` and `api:OnClient`
- [Server](server.md), [Decoders](decoders.md): read the answers
- [Limits](../reference/limits.md), [Errors](../reference/errors.md)
