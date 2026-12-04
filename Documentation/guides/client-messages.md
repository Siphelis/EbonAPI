# 📤 Client messages

See what ProjectEbonhold sends to the server, without touching it.

## What it does

When the game client talks to the Ebonhold server, ProjectEbonhold calls its function `sendToServer(opcode, body)`. EbonAPI watches that call and tells you about it:

- the event **`CLIENT_MESSAGE(opcode, body, origin)`**, for every message;
- the functions you register with **`api:OnClient(opcode, fn)`**, for one opcode, called as `fn(body, opcode, origin)`.

The messages come from two sides, told apart by `origin`: `"service"` for what ProjectEbonhold sends, and `"queue"` for what EbonAPI sends through its own queue (`api:SendServer`, `api:RequestServer`, the actions that go through the queue).

Watching `sendToServer` changes nothing: the original function runs first, with its own arguments, and returns what it always returned. EbonAPI looks at the call afterwards, under protection, so an error in your function can never break the message or ProjectEbonhold. Nothing is decoded: you get the raw body, as text. For the opposite direction, see [Decoders](decoders.md) and the [Server guide](server.md).

## Quick example

```lua title="MyAddon.lua"
local api = EbonAPI:NewAddon("MyAddon", 2, 3)

-- every message the client sends; origin is "service" or "queue"
api:On("CLIENT_MESSAGE", function(event, opcode, body, origin)
  print("client ->", opcode, body, origin)
end)

-- one opcode only: CS 346 (any CS name from EbonAPI.CS)
api:OnClient(346, function(body, opcode)
  print("client sent", opcode, "with body:", body == "" and "(empty)" or body)
end)

-- stop listening
-- api:OffClient(346, fn)   -- fn = the same function you passed to OnClient
```

`api:On` functions receive the event name first, then the arguments.

## `api:OnClient(opcode, fn)` and `api:OffClient(opcode, fn)`

`OnClient` returns `true` when `fn` is registered and `false` when the same function is already registered for that opcode. It raises an error, and registers nothing, when `opcode` is not a number or `fn` is not a function.

`OffClient` removes a function your addon registered and returns `true` or `false`. It cannot remove another addon's function. When your addon is torn down, its `OnClient` functions are removed for you.

`fn(body, opcode, origin)` runs under protection: an error is reported with your addon's name and the other functions still run. These functions run before `CLIENT_MESSAGE` is emitted for the same message.

## What `opcode` and `body` are

| Value | Meaning |
|---|---|
| `opcode` | always a number, the client-to-server opcode (see the [opcode catalogue](../reference/opcodes.md)). A call whose first argument is not a number is not reported. |
| `body` | the body exactly as ProjectEbonhold's caller gave it, usually a text. When the caller gave none (`nil`), `body` is the empty text `""`, so you can always test `body == ""`. |

The message is reported as its sender built it: **before** any cutting into parts. If ProjectEbonhold later splits a long message, you still see it once, whole.

| `origin` | When you are told |
|---|---|
| `"service"` | right after ProjectEbonhold's `sendToServer` ran |
| `"queue"` | when EbonAPI's queue sends the message. A message whose opcode, tab and body exceed 240 bytes leaves in several parts (see [Limits](../reference/limits.md#server)): you are told **once**, with the complete body, when the **last** part has left. You never get a part. |

## What is observed, and what is not

| Sent through | Reported? |
|---|---|
| `ProjectEbonhold.sendToServer`, called by ProjectEbonhold itself, by the user interface, by another addon, or by EbonAPI's own `Ebonhold.SendToServer` | **Yes** |
| An action that calls a ProjectEbonhold service (`via = "service"`), when that service sends through `sendToServer` | **Yes** |
| `api:SendServer`, `api:RequestServer`, and the actions that go through EbonAPI's queue (`via = "queue"`) | **Yes**, with `origin = "queue"`, once the message has left the queue (the last part, for a long body). A message still waiting in the queue is not reported yet. |
| Messages received from the server | No. Use `api:OnServer`, `SERVER_MESSAGE` or [decoders](decoders.md). |

Because queue sends are reported too, a message sent by `api:SendServer` does trigger your own `OnClient` function for that opcode, with `origin = "queue"`. If your function sends the same opcode again, test `origin` first to avoid a loop.

## How the watching is installed

EbonAPI replaces `ProjectEbonhold.sendToServer` by a thin wrapper as soon as ProjectEbonhold is loaded (right away if it already is, or when it finishes loading). It is installed before the modules load, so addons that hook `sendToServer` later, such as the Skill Tree, wrap EbonAPI's wrapper and keep working; the two do not conflict. Both see every call: yours through EbonAPI, theirs through their own hook.

The wrapper is installed whether or not anybody listens. With no function registered for the opcode and no `CLIENT_MESSAGE` subscriber, the extra work per sent message is one protected call that looks up the opcode in an empty table and emits an event nobody listens to: no body is read, copied or decoded.

If the wrapper is removed while another hook still sits on top of it, EbonAPI's part becomes a plain pass-through that calls the original.

## Notes

- `OnClient` and `CLIENT_MESSAGE` give you the raw body. There is no decoder for client messages.
- `CLIENT_MESSAGE` is not sticky: a late subscriber does not receive past messages.
- The functions of `OnClient` run in the order they were registered.

## API summary

| Call | Purpose |
|---|---|
| `CLIENT_MESSAGE(opcode, body, origin)` | Event for every message `sendToServer` sends (`"service"`) and every message of EbonAPI's queue (`"queue"`). |
| `api:OnClient(opcode, fn)` | `fn(body, opcode, origin)` for one opcode. Returns `true`/`false`. |
| `api:OffClient(opcode, fn)` | Remove your own function. Returns `true`/`false`. |
| `EbonAPI.Bridge.onClient / offClient` | The same without an addon handle (no automatic removal). |
| `EbonAPI.Bridge.isClientWrapped()` | `true` while the watching is installed. |
| `EbonAPI.Bridge.wrapClient() / unwrapClient()` | Install or remove the watching. EbonAPI does this for you; each returns `true` when it changed something, `false` otherwise. |
| `EbonAPI.Bridge.clientListenerCount(opcode)` | Number of `OnClient` functions for an opcode. |

## Limits

| Limit | Detail |
|---|---|
| Two paths only | Messages sent through `sendToServer` or through EbonAPI's queue are seen; a direct `SendAddonMessage` is not. |
| After, not before | The message has already been handed to ProjectEbonhold, or has already left the queue, when you are told. You cannot change or cancel it. |
| Read-only | Changing `body` does nothing; it is a text. |
| Raw text only | No parsing of client bodies. |
| Numbers only | A call without a numeric opcode is ignored. |
| No history | Nothing is stored; register before the message is sent. |

## See also

- [Server](server.md) — receiving and sending server messages.
- [Decoders](decoders.md) — reading what the server sends as tables.
- [Opcode catalogue](../reference/opcodes.md) — the client (CS) opcodes.
- [Events](../reference/events.md) — `CLIENT_MESSAGE` and `SERVER_MESSAGE`.
