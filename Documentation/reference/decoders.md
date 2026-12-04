# Decoder catalogue

The home of the catalogue of EbonAPI's server-message decoders: **85 decoders**, **15** of them in `state` mode, split over four pages by family.

## The principle

Every message from the Ebonhold server is an opcode (a number) and a body (a text). EbonAPI offers a decoder for each of the 85 messages it knows, to any addon, but nothing is decoded on its own: a body is decoded only when someone asks, either by subscribing with `Handle:SubscribeServer(opcode, fn)` or by reading the last message with `Handle:ServerState(opcode)` (`state` mode only). Stop with `Handle:UnsubscribeServer(opcode, fn)`. The modules of EbonAPI (EbonBuilds, Auto Call Board, the Skill Tree) decode nothing by themselves: they use the same calls you do.

A decoder is a pure function: a body in, a table out, or `nil` and a reason. A body it cannot read is a rejection: nothing is delivered and one `SERVER.BODY_REJECTED` problem is reported. Nothing is repeated here of how to subscribe, the two modes or the rejections: see the [decoders guide](../guides/decoders.md).

## How to read an entry

Each opcode has its own section, anchored by its number (`#ss-16`), in the page of its family. A section gives, in this order:

- the name ProjectEbonhold gives the message, the family and the mode (`event` or `state`);
- the source: the handler in `Interface/AddOns/ProjectEbonhold/...` that reads the message, with its line;
- the form of the body;
- the table the decoder returns, field by field, with the type, when the field is present and what it means;
- the reasons for which the body is rejected;
- the differences from ProjectEbonhold (and, where EbonAPI's own `State` reads the same message, from that parser).

Each page starts with a table of its opcodes, with the mode and the event or getter that goes with it.

## The pages

| Page | Families | Decoders |
| --- | --- | --- |
| [Echo decoders](decoders-echoes.md) | Echoes, EchoLoadouts | 13 |
| [Run, shop and more](decoders-run.md) | RunDeath, Shop, Checkpoints, GmTicket, VoidStorage, Instance, Loadouts | 20 |
| [World decoders](decoders-world.md) | Callboard, Collections, ClassTree, Prestige, Portals, ReaperContracts | 25 |
| [Systems decoders](decoders-systems.md) | DungeonFinder, Trials, RaidFinder, RaidLockout, Spec, Extraction, Hardmode, Toolbelt | 27 |

The 15 `state` decoders are: SS 16, 18, 1220, 1224, 530 and 540 (echoes), 1235, 1237 and 1240 (Reaper, contracts, Call Board), 1258, 1259 and 1292 (Raid Finder, Raid Lockout), 1268 (Dungeon Finder), 500 (Hardmode) and 1270 (Toolbelt).

## See also

- [Decoders guide](../guides/decoders.md): subscribe, read, reject, write your own.
- [Opcode catalogue](opcodes.md): the names and numbers of every message.
- [Messages sent by the client](../guides/client-messages.md): the other direction.
- [Echo state](../guides/echo-state.md): the getters and events built on the Echo decoders.
