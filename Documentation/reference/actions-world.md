# Actions: world

The reference of the 26 `EbonAPI.Actions` that drive the Hero's Call Board, the class tree, the contracts, the Dungeon Finder, the Raid Finder, the GM ticket, the instance tracker and the specializations. For the principle and the common mechanism, see [Actions](actions.md) and the guide [Actions](../guides/actions.md).

[Back to Actions](actions.md)

## How to read this page

- Every action is called as `EbonAPI.Actions.<Name>(args...)` and **never raises**. It returns `{ sent = bool, problem = Problem|nil, via = "service"|"queue"|nil }`. `sent = true` means "handed to ProjectEbonhold or to EbonAPI's queue", not "accepted by the server": the verdict comes later, as a server message (SS) that you read with a [decoder](decoders.md).
- Order of work: 1. `check` the arguments (`ACTION.BAD_ARGS`, nothing is sent); 2. if the action names a ProjectEbonhold (PE) service and PE exposes it, call it (`via = "service"`); 3. otherwise build the body and push it through EbonAPI's queue (`via = "queue"`). Never `SendToServer` directly.
- **Service path.** The arguments go to the PE function as given (or as rearranged by `callArgs`); `body` is **not** built. `pcall` catches a raise: `ACTION.NOT_SENT` with reason `ProjectEbonhold raised: <message>`. A return of `false` gives `ACTION.REFUSED` (reason from `why`, else `ProjectEbonhold refused the request`). Any other return, `nil` included, is `sent = true`. The services of this page return nothing, except `CustomTicket.Submit`.
- **Queue path.** `body` is built (an error in it gives `ACTION.BAD_ARGS`, reason `body not built: ...`). A body of 240 bytes or less (opcode + tab + body) goes as one message; a longer one is split into slices of 180 bytes, and refused only beyond 4095 chunks (737 100 bytes): `ACTION.NOT_SENT`, reason = the error text of the send. An unknown opcode or a refusal of the queue also gives `ACTION.NOT_SENT`.
- The texts of the problems are `PROBLEM_ACTION_BAD_ARGS` (`{addon}: the action {action} was refused because of invalid arguments: {reason}`), `PROBLEM_ACTION_REFUSED` (`... was refused by the {service} service: {reason}`) and `PROBLEM_ACTION_NOT_SENT` (`... could not be sent: {reason}`). `ACTION.NO_DECODER` exists but no action of this page uses it. See [Errors](errors.md).
- Each entry gives, in this order: the CS (name and number), the service, the arguments and their bounds, the body of the queue path, the expected result (SS and decoder), the problems, and the traps. "Check refuses" lists the exact `reason` texts.
- No action here asks for a confirmation, checks the player's level, the combat state or the finder queue state: PE does that in its own interface, and a refusal comes from the server as an SS.

## Summary

| Action | CS | Service of PE |
| --- | --- | --- |
| [RequestCallboard](#requestcallboard) | 1240 `REQUEST_CALLBOARD_DATA` | `Callboard.Request` |
| [AcceptCallboardQuest](#acceptcallboardquest) | 1241 `REQUEST_CALLBOARD_ACCEPT` | `Callboard.Accept` |
| [ClaimCallboardQuest](#claimcallboardquest) | 1242 `REQUEST_CALLBOARD_CLAIM` | `Callboard.Claim` |
| [ChooseCallboardStartZone](#choosecallboardstartzone) | 1243 `REQUEST_CALLBOARD_START_ZONE` | `Callboard.ChooseStartZone` |
| [RequestClassTree](#requestclasstree) | 1230 `REQUEST_CLASS_TREE_DATA` | `ClassTree.Request` |
| [BuyClassNode](#buyclassnode) | 1231 `REQUEST_CLASS_NODE_BUY` | queue only |
| [RequestContracts](#requestcontracts) | 1237 `REQUEST_CONTRACTS` | `Contracts.Request` |
| [ActOnContract](#actoncontract) | 1238 `REQUEST_CONTRACT_ACTION` | `Contracts.Act` |
| [BankSoul](#banksoul) | 1239 `REQUEST_SOUL_BANK` | `Contracts.Bank` |
| [QueryTormentData](#querytormentdata) | 1250 `REQUEST_LFG_TORMENT_DATA` | queue only |
| [SetFinderTier](#setfindertier) | 1251 `REQUEST_LFG_TORMENT_SET` | queue only |
| [SetFinderMode](#setfindermode) | 1253 `REQUEST_LFG_MODE_SET` | queue only |
| [CreateGmTicket](#creategmticket) | 320 `REQUEST_CREATE_GM_TICKET` | `CustomTicket.Submit` |
| [RequestInstanceTracker](#requestinstancetracker) | 1293 `REQUEST_INSTANCE_TRACKER` | queue only |
| [RequestPortals](#requestportals) | 1294 `REQUEST_TORMENT_PORTALS` | queue only |
| [RequestRaidFinderData](#requestraidfinderdata) | 1254 `REQUEST_RAID_FINDER_DATA` | queue only |
| [SetRaidFinderRoles](#setraidfinderroles) | 1255 `REQUEST_RAID_FINDER_ROLES` | queue only |
| [JoinRaidFinder](#joinraidfinder) | 1256 `REQUEST_RAID_FINDER_JOIN` | queue only |
| [LeaveRaidFinder](#leaveraidfinder) | 1257 `REQUEST_RAID_FINDER_LEAVE` | queue only |
| [AnswerRaidFinder](#answerraidfinder) | 1266 `REQUEST_RAID_FINDER_ANSWER` | queue only |
| [SearchRaidFinderReplacements](#searchraidfinderreplacements) | 1267 `REQUEST_RAID_FINDER_SEARCH` | queue only |
| [TeleportRaidFinder](#teleportraidfinder) | 1269 `REQUEST_RAID_FINDER_TELEPORT` | queue only |
| [SelectSpec](#selectspec) | 23 `REQUEST_APPLY_SPECS` | `SpecService.ApplySpec` |
| [QueryCurrentSpec](#querycurrentspec) | 24 `REQUEST_CURRENT_SPEC` | `SpecService.RequestCurrentSpec` |
| [ResetTalents](#resettalents) | 25 `REQUEST_RESET_TALENT_TREE` | `SpecService.ResetTalents` |
| [PreviewSpecTalents](#previewspectalents) | 1300 `REQUEST_SPEC_TALENTS` | queue only |
| [ApplyTalentPlan](#applytalentplan) | 1301 `REQUEST_APPLY_TALENT_PLAN` | queue only |

"Queue only" means PE has no public service for this CS (it sends from a local function): the action always goes through EbonAPI's queue.

## Hero's Call Board

### RequestCallboard

| | |
| --- | --- |
| Call | `Actions.RequestCallboard()` |
| CS | 1240 `REQUEST_CALLBOARD_DATA` |
| Service | `ProjectEbonhold.Callboard.Request` |
| Arguments | none |
| Body (queue path) | empty |
| Result | SS 1240 `SEND_CALLBOARD_DATA`, state decoder `Callboard` ([SS 1240](decoders-world.md#ss-1240)) |
| Problems | `BAD_ARGS`: never (no check). `NOT_SENT`: the PE function raised (the send is not guarded), or the queue refused. `REFUSED`: never (the service returns nothing) |
| Trap | none |

### AcceptCallboardQuest

| | |
| --- | --- |
| Call | `Actions.AcceptCallboardQuest(questId)` |
| CS | 1241 `REQUEST_CALLBOARD_ACCEPT` |
| Service | `ProjectEbonhold.Callboard.Accept` |
| Arguments | `questId`: integer, greater than 0. Check refuses (`BAD_ARGS`): `the quest id must be a positive integer` (nil, string, decimal, NaN, 0 or negative) |
| Body (queue path) | `tostring(questId)`, for instance `101` |
| Result | SS 1241 `SEND_CALLBOARD_RESULT`, event `Callboard`, `op = "accept"` ([SS 1241](decoders-world.md#ss-1241)); on success the server follows with a new board (SS 1240) |
| Problems | `BAD_ARGS` as above. `NOT_SENT`: PE raised, or the queue refused. `REFUSED`: never |
| Trap | PE itself returns without sending when `questId` is nil or 0; the check refuses them before, so you get a `BAD_ARGS` instead of a silent `sent = true` |

### ClaimCallboardQuest

| | |
| --- | --- |
| Call | `Actions.ClaimCallboardQuest([questId])` |
| CS | 1242 `REQUEST_CALLBOARD_CLAIM` |
| Service | `ProjectEbonhold.Callboard.Claim` |
| Arguments | `questId`: nil, or an integer of 0 or more; 0 or nil means every finished quest. Check refuses (`BAD_ARGS`): `the quest id must be an integer of 0 or more (0 or nil = every finished quest)` (a string, a decimal, NaN or a negative number) |
| Body (queue path) | `tostring(questId or 0)`: `0` for nil |
| Service call | `callArgs` passes `questId or 0`, so PE receives `0` for nil |
| Result | SS 1241 `SEND_CALLBOARD_RESULT`, event `Callboard`, `op = "claim"` ([SS 1241](decoders-world.md#ss-1241)); then a new board (SS 1240) |
| Problems | `BAD_ARGS` as above. `NOT_SENT`: PE raised, or the queue refused. `REFUSED`: never |
| Trap | none |

### ChooseCallboardStartZone

| | |
| --- | --- |
| Call | `Actions.ChooseCallboardStartZone(zone)` |
| CS | 1243 `REQUEST_CALLBOARD_START_ZONE` |
| Service | `ProjectEbonhold.Callboard.ChooseStartZone` |
| Arguments | `zone`: integer from 1 to 8. Check refuses (`BAD_ARGS`): `the start zone must be an integer from 1 to 8` (nil, string, decimal, 0 or 9) |
| Body (queue path) | `tostring(zone)`, for instance `3` |
| Result | SS 1241 `SEND_CALLBOARD_RESULT`, event `Callboard`, `op = "startzone"`: `{ ok = true, zone }` or `{ ok = false, reason, zone }` ([SS 1241](decoders-world.md#ss-1241)) |
| Problems | `BAD_ARGS` as above. `NOT_SENT`: PE raised, or the queue refused. `REFUSED`: never |
| Trap | none |

## Class tree

### RequestClassTree

| | |
| --- | --- |
| Call | `Actions.RequestClassTree()` |
| CS | 1230 `REQUEST_CLASS_TREE_DATA` |
| Service | `ProjectEbonhold.ClassTree.Request` |
| Arguments | none |
| Body (queue path) | empty |
| Result | SS 1230 `SEND_CLASS_TREE_DATA`, event `ClassTree`, `{ ashes, owned }` ([SS 1230](decoders-world.md#ss-1230)) |
| Problems | `BAD_ARGS`: never. `NOT_SENT`: PE raised, or the queue refused. `REFUSED`: never |
| Trap | `ClassTree.Request` sends only `if ProjectEbonhold.sendToServer` exists, and returns nothing: without it the action still answers `sent = true`, `via = "service"`, and nothing leaves |

### BuyClassNode

| | |
| --- | --- |
| Call | `Actions.BuyClassNode(nodeId)` |
| CS | 1231 `REQUEST_CLASS_NODE_BUY` |
| Service | none: always the queue |
| Arguments | `nodeId`: integer, greater than 0. Check refuses (`BAD_ARGS`): `the node id must be a positive integer` |
| Body | `tostring(nodeId)`, for instance `512` |
| Result | SS 1231 `SEND_CLASS_NODE_RESULT`, event `ClassTree`: `{ ok = true, nodeId, pool }` or `{ ok = false, reason, nodeId }` ([SS 1231](decoders-world.md#ss-1231)) |
| Problems | `BAD_ARGS` as above. `NOT_SENT`: the queue refused. `REFUSED`: never |
| Notes | PE sends the purchase as a batch of pending buys, not through a service per node |
| Traps | PE sends the pending nodes parents first and keeps a pending state that this action does not touch; the server refuses a node whose predecessor is not owned (reason `chain`), so buy in order. The request is echoed back into the SS 1231 handler and decoded as `echo_or_unknown` once per purchase (see the decoder page) |

## Contracts and soul

### RequestContracts

| | |
| --- | --- |
| Call | `Actions.RequestContracts()` |
| CS | 1237 `REQUEST_CONTRACTS` |
| Service | `ProjectEbonhold.Contracts.Request` |
| Arguments | none |
| Body (queue path) | empty |
| Result | SS 1237 `SEND_CONTRACTS`, state decoder `ReaperContracts` ([SS 1237](decoders-world.md#ss-1237)) |
| Problems | `BAD_ARGS`: never. `NOT_SENT`: PE raised, or the queue refused. `REFUSED`: never |
| Trap | the service sends only if `sendToServer` and the CS exist and returns nothing: `sent = true` even if nothing left |

### ActOnContract

| | |
| --- | --- |
| Call | `Actions.ActOnContract(key, action)` |
| CS | 1238 `REQUEST_CONTRACT_ACTION` |
| Service | `ProjectEbonhold.Contracts.Act` |
| Arguments | `key`: non-empty string without a comma (the `key` field of a contract of SS 1237, form `kind:map:zone:heroic:torment`, sent back as received). `action`: exactly `"accept"` or `"abandon"`. Check refuses (`BAD_ARGS`): `the contract key must be a non empty string without a comma`; `the action must be accept or abandon` |
| Body (queue path) | `key .. "," .. action`, for instance `1:12:34:0:0,accept` |
| Result | a new SS 1237 `SEND_CONTRACTS` ([SS 1237](decoders-world.md#ss-1237)); the verdict is read in the new list |
| Problems | `BAD_ARGS` as above. `NOT_SENT`: PE raised, or the queue refused. `REFUSED`: never |
| Notes | PE asks for confirmation with static popups before taking or cancelling a contract |
| Trap | PE's window asks the player to confirm before it acts; the action does not ask: it accepts or abandons at once. Abandoning loses the progress of a kind-1 contract |

### BankSoul

| | |
| --- | --- |
| Call | `Actions.BankSoul()` |
| CS | 1239 `REQUEST_SOUL_BANK` |
| Service | `ProjectEbonhold.Contracts.Bank` |
| Arguments | none |
| Body (queue path) | empty |
| Result | no dedicated SS in the catalogue of this page; PE's header describes it as the offering, a 12 s channel by the Spirit Healer. The contracts window data comes back through SS 1237 |
| Problems | `BAD_ARGS`: never. `NOT_SENT`: PE raised, or the queue refused. `REFUSED`: never |
| Traps | no confirmation on the EbonAPI side: call it only on the player's decision. On the service path PE also hides its contracts window; the queue path does not. The service sends only if `sendToServer` and the CS exist and returns nothing |

## Dungeon Finder

### QueryTormentData

| | |
| --- | --- |
| Call | `Actions.QueryTormentData()` |
| CS | 1250 `REQUEST_LFG_TORMENT_DATA` |
| Service | none: always the queue |
| Arguments | none |
| Body | empty |
| Result | SS 1250 `SEND_LFG_TORMENT_DATA`, event `DungeonFinder` ([SS 1250](decoders-systems.md#ss-1250)) |
| Problems | `BAD_ARGS`: never. `NOT_SENT`: the queue refused. `REFUSED`: never |
| Trap | none |

### SetFinderTier

| | |
| --- | --- |
| Call | `Actions.SetFinderTier(tier)` |
| CS | 1251 `REQUEST_LFG_TORMENT_SET` |
| Service | none: always the queue |
| Arguments | `tier`: integer from 1 (Normal) to the top of the ladder: `ProjectEbonhold.TormentLadderTop` read at **each call** when it is an integer, otherwise 11. Check refuses (`BAD_ARGS`): `the tier must be an integer from 1 (Normal) to <top>` (the message holds the real top, for instance `11`) |
| Body | `tostring(tier)`, for instance `4` |
| Result | SS 1251 `SEND_LFG_TORMENT_RESULT`, event `DungeonFinder`: `ok, status, tier / reason` ([SS 1251](decoders-systems.md#ss-1251)); a success is followed by SS 1250 |
| Problems | `BAD_ARGS` as above. `NOT_SENT`: the queue refused. `REFUSED`: never |
| Traps | PE refuses on its side while the player is queued (`Leave the queue before changing the difficulty.`) and does not send for a locked tier; the action checks neither: the server answers `FAIL` in SS 1251. The name is not `SetTormentTier`, which belongs to the Hardmode family |

### SetFinderMode

| | |
| --- | --- |
| Call | `Actions.SetFinderMode(mode)` |
| CS | 1253 `REQUEST_LFG_MODE_SET` |
| Service | none: always the queue (PE's `DungeonFinder.SelectMode` takes the mode but is not used) |
| Arguments | `mode`: the number `0` (Group) or `1` (Solo). Check refuses (`BAD_ARGS`): `the mode must be 0 (Group) or 1 (Solo)` (a string `"1"` or a boolean is refused) |
| Body | `tostring(mode)`: `0` or `1` |
| Result | SS 1250 `SEND_LFG_TORMENT_DATA` with the full finder state, `mode` field ([SS 1250](decoders-systems.md#ss-1250)); a refusal comes as SS 1251 `FAIL,<reason>` ([SS 1251](decoders-systems.md#ss-1251)) |
| Problems | `BAD_ARGS` as above. `NOT_SENT`: the queue refused. `REFUSED`: never |
| Trap | `DF.SelectMode` sends nothing when the mode is already the one of its state, or while the player is queued; this action always sends |

## GM ticket

### CreateGmTicket

| | |
| --- | --- |
| Call | `Actions.CreateGmTicket(text)` |
| CS | 320 `REQUEST_CREATE_GM_TICKET` |
| Service | `ProjectEbonhold.CustomTicket.Submit` |
| Arguments | `text`: a string that is not empty once the spaces at both ends are removed. Check refuses (`BAD_ARGS`): `the ticket text must be a non-empty string` |
| Body (queue path) | the text trimmed of leading and trailing white space, cut to its first 1990 bytes; a longer body goes through the queue in slices |
| Service call | `Submit(text)` with the text as given: PE trims it and cuts it to 1990 bytes itself, writes `Ticket submitted...` in the chat, and sends with its own splitting |
| Result | SS 520 `SEND_GM_TICKET_CREATE_RESULT`, event `GmTicket`: `{ ok, status, ticketId? / reason? }` ([SS 520](decoders-run.md#ss-520)) |
| Problems | `BAD_ARGS` as above. `REFUSED` (service `Submit`): `Submit` returned `false`, reason `ProjectEbonhold could not submit the ticket (comms not ready)` (empty text, or `sendToServer` missing; PE then writes the cause in the chat). `NOT_SENT`: PE raised, or the queue refused |
| Traps | the cut is made on bytes, so a multi-byte character at the limit can be cut in two (same cut in PE). `Submit` is the only service of this page that returns `false` |

## Instance tracker

### RequestInstanceTracker

| | |
| --- | --- |
| Call | `Actions.RequestInstanceTracker()` |
| CS | 1293 `REQUEST_INSTANCE_TRACKER` |
| Service | none: always the queue |
| Arguments | none |
| Body | empty |
| Result | SS 1293 `SEND_INSTANCE_TRACKER`, event `Instance`: tracker table or `{ hidden = true }` ([SS 1293](decoders-run.md#ss-1293)) |
| Problems | `BAD_ARGS`: never. `NOT_SENT`: the queue refused. `REFUSED`: never |
| Trap | PE sends it only when `IsInInstance()` is true; the action does not check, and outside an instance the server's answer is not guaranteed |

## Torment portals

### RequestPortals

| | |
| --- | --- |
| Call | `Actions.RequestPortals()` |
| CS | 1294 `REQUEST_TORMENT_PORTALS` |
| Service | none: always the queue |
| Arguments | none |
| Body | empty |
| Result | SS 1294 `SEND_TORMENT_PORTALS`, event `Portals`: the list of torment portals ([SS 1294](decoders-world.md#ss-1294)) |
| Problems | `BAD_ARGS`: never. `NOT_SENT`: the queue refused. `REFUSED`: never |

## Raid Finder

All the Raid Finder actions use the queue: PE's `RaidFinder` table exposes only `Refresh`, and its `Send` is local. The state comes back as SS 1258 `SEND_RAID_FINDER_DATA` ([SS 1258](decoders-systems.md#ss-1258)), SS 1259 `SEND_RAID_FINDER_STATE` ([SS 1259](decoders-systems.md#ss-1259)) and SS 1265 `SEND_RAID_FINDER_RESULT` ([SS 1265](decoders-systems.md#ss-1265)).

### RequestRaidFinderData

| | |
| --- | --- |
| Call | `Actions.RequestRaidFinderData()` |
| CS | 1254 `REQUEST_RAID_FINDER_DATA` |
| Service | none: always the queue |
| Arguments | none |
| Body | empty |
| Result | SS 1258 `SEND_RAID_FINDER_DATA` and SS 1259 `SEND_RAID_FINDER_STATE` |
| Problems | `BAD_ARGS`: never. `NOT_SENT`: the queue refused. `REFUSED`: never |
| Trap | PE already asks at `PLAYER_ENTERING_WORLD` and when its tab opens; ask again only to refresh |

### SetRaidFinderRoles

| | |
| --- | --- |
| Call | `Actions.SetRaidFinderRoles(mask)` |
| CS | 1255 `REQUEST_RAID_FINDER_ROLES` |
| Service | none: always the queue |
| Arguments | `mask`: an even integer from 0 to 14, the sum of 2 (tank), 4 (healer) and 8 (damage). Check refuses (`BAD_ARGS`): `the roles mask must be the sum of 2 (tank), 4 (healer) and 8 (damage)` (odd, negative, above 14, decimal) |
| Body | `tostring(mask)`, for instance `10` |
| Result | SS 1258 `SEND_RAID_FINDER_DATA` (`roles`, `classRoles`) |
| Problems | `BAD_ARGS` as above. `NOT_SENT`: the queue refused. `REFUSED`: never |
| Traps | PE refuses a role missing from the class roles and refuses any change while queued or searching; neither is checked here: the server has the last word in SS 1258. The mask 0 is accepted by the check |

### JoinRaidFinder

| | |
| --- | --- |
| Call | `Actions.JoinRaidFinder(maps, tier)` |
| CS | 1256 `REQUEST_RAID_FINDER_JOIN` |
| Service | none: always the queue |
| Arguments | `maps`: one map id, or a list of map ids (`{ 631, 632 }`); each id is an integer greater than 0. `tier`: integer of 0 or more (no upper bound). Check refuses (`BAD_ARGS`): `at least one map id is needed` (empty list); `each map id must be a positive integer`; `the tier must be a non-negative integer` (maps checked first) |
| Body | `<map ids joined by commas>|<tier>`, for instance `631|3` or `631,632|3` |
| Result | SS 1265 `SEND_RAID_FINDER_RESULT`, event: `ok, reason` (`OK` or `FAIL,<reason>`), then SS 1259 for the queue state |
| Problems | `BAD_ARGS` as above. `NOT_SENT`: the queue refused. `REFUSED`: never |
| Traps | the tier bound does not come from PE (its ladder top is `TormentLadderTop`, 11 by default): a tier beyond it is sent and refused by the server. PE tests the level 80, the item level, a locked tier and the group leader before sending; none of that is checked here |

### LeaveRaidFinder

| | |
| --- | --- |
| Call | `Actions.LeaveRaidFinder()` |
| CS | 1257 `REQUEST_RAID_FINDER_LEAVE` |
| Service | none: always the queue |
| Arguments | none |
| Body | empty |
| Result | SS 1259 `SEND_RAID_FINDER_STATE` with the new queue state |
| Problems | `BAD_ARGS`: never. `NOT_SENT`: the queue refused. `REFUSED`: never |
| Trap | none |

### AnswerRaidFinder

| | |
| --- | --- |
| Call | `Actions.AnswerRaidFinder(accept)` |
| CS | 1266 `REQUEST_RAID_FINDER_ANSWER` |
| Service | none: always the queue |
| Arguments | `accept`: a boolean. `true` enters the raid, `false` leaves the queue. Check refuses (`BAD_ARGS`): `accept must be true (enter the raid) or false (leave the queue)` (nil, `0` and `1` are refused) |
| Body | `"1"` for `true`, `"0"` for `false` |
| Result | SS 1259 `SEND_RAID_FINDER_STATE` |
| Problems | `BAD_ARGS` as above. `NOT_SENT`: the queue refused. `REFUSED`: never |
| Trap | none |

### SearchRaidFinderReplacements

| | |
| --- | --- |
| Call | `Actions.SearchRaidFinderReplacements(start)` |
| CS | 1267 `REQUEST_RAID_FINDER_SEARCH` |
| Service | none: always the queue |
| Arguments | `start`: a boolean. `true` starts the search for replacements, `false` stops it. Check refuses (`BAD_ARGS`): `start must be true (start the search) or false (stop it)` |
| Body | `"1"` for `true`, `"0"` for `false` |
| Result | SS 1259 `SEND_RAID_FINDER_STATE` (`searching`) |
| Problems | `BAD_ARGS` as above. `NOT_SENT`: the queue refused. `REFUSED`: never |
| Trap | PE sends it only for the leader of a Raid Finder raid; the action does not check |

### TeleportRaidFinder

| | |
| --- | --- |
| Call | `Actions.TeleportRaidFinder(into)` |
| CS | 1269 `REQUEST_RAID_FINDER_TELEPORT` |
| Service | none: always the queue |
| Arguments | `into`: a boolean. `true` teleports you into the raid, `false` teleports you out of it. Check refuses (`BAD_ARGS`): `into must be true (into the raid) or false (out of the raid)` (nil, `0` and `1` are refused) |
| Body | `"1"` for `true`, `"0"` for `false` |
| Result | no dedicated reply is documented; the server moves the player |
| Problems | `BAD_ARGS` as above. `NOT_SENT`: the queue refused. `REFUSED`: never |
| Trap | the action checks neither the raid nor the group state: the server has the last word |

## Specializations and talents

`SelectSpec`, `ResetTalents` and `PreviewSpecTalents` share one check: `index` is an integer from 1 to 5, otherwise `BAD_ARGS` with `the specialization index must be an integer from 1 to 5`. Their body is `tostring(index)`.

### SelectSpec

| | |
| --- | --- |
| Call | `Actions.SelectSpec(index)` |
| CS | 23 `REQUEST_APPLY_SPECS` |
| Service | `ProjectEbonhold.SpecService.ApplySpec` |
| Arguments | `index`: integer from 1 to 5 (`BAD_ARGS`: `the specialization index must be an integer from 1 to 5`) |
| Body (queue path) | `tostring(index)`, for instance `2` |
| Result | SS 32 `SEND_PLAYER_SPEC_INDEX` (no decoder fields, see [Decoders: echoes](decoders-echoes.md#ss-32)) |
| Problems | `BAD_ARGS` as above. `NOT_SENT`: PE raised (the send is not guarded), or the queue refused. `REFUSED`: never |
| Trap | the service returns nothing: `sent = true` does not say the server changed the specialization |

### QueryCurrentSpec

| | |
| --- | --- |
| Call | `Actions.QueryCurrentSpec()` |
| CS | 24 `REQUEST_CURRENT_SPEC` |
| Service | `ProjectEbonhold.SpecService.RequestCurrentSpec` |
| Arguments | none |
| Body (queue path) | empty |
| Result | SS 32 `SEND_PLAYER_SPEC_INDEX` ([Decoders: echoes](decoders-echoes.md#ss-32)) |
| Problems | `BAD_ARGS`: never. `NOT_SENT`: PE raised, or the queue refused. `REFUSED`: never |
| Notes | PE already sends this request once at `PLAYER_ENTERING_WORLD` |
| Trap | none |

### ResetTalents

| | |
| --- | --- |
| Call | `Actions.ResetTalents(index)` |
| CS | 25 `REQUEST_RESET_TALENT_TREE` |
| Service | `ProjectEbonhold.SpecService.ResetTalents` |
| Arguments | `index`: integer from 1 to 5 (`BAD_ARGS`: `the specialization index must be an integer from 1 to 5`) |
| Body (queue path) | `tostring(index)` |
| Result | no dedicated reply is documented; read the ranks of the specialization with [PreviewSpecTalents](#previewspectalents) (SS 1300) |
| Problems | `BAD_ARGS` as above. `NOT_SENT`: PE raised, or the queue refused. `REFUSED`: never |
| Trap | PE's confirmation lives in its interface, not in the service: this action resets without asking |

### PreviewSpecTalents

| | |
| --- | --- |
| Call | `Actions.PreviewSpecTalents(index)` |
| CS | 1300 `REQUEST_SPEC_TALENTS` |
| Service | none: always the queue |
| Arguments | `index`: integer from 1 to 5 (`BAD_ARGS`: `the specialization index must be an integer from 1 to 5`) |
| Body | `tostring(index)` |
| Result | SS 1300 `SEND_SPEC_TALENTS`, event `Spec`: `{ specIndex, ranks, count }` ([SS 1300](decoders-systems.md#ss-1300)) |
| Problems | `BAD_ARGS` as above. `NOT_SENT`: the queue refused. `REFUSED`: never |
| Traps | SS 1300 has the same number as the CS, so the request is echoed back to the SS 1300 handler; the decoder rejects such an echo (`"2"` has no `|`) as `no_spec`. PE ignores a reply whose `specIndex` is not the spec on display; compare `specIndex` yourself |

### ApplyTalentPlan

| | |
| --- | --- |
| Call | `Actions.ApplyTalentPlan(changes)` |
| CS | 1301 `REQUEST_APPLY_TALENT_PLAN` |
| Service | none: always the queue |
| Arguments | `changes`: a non-empty list of `{ talentId, rank }`; `talentId` an integer greater than 0, `rank` an integer of 0 or more. Check refuses (`BAD_ARGS`), first fault found, in list order: `the list of changes must not be empty` (not a table, or empty); `change <n> has no valid talentId`; `change <n> has no valid rank (integer of 0 or more)` |
| Body | `<talentId>:<rank>` pairs joined by commas, in list order, for instance `4021:1,4022:0` |
| Result | SS 1301 `SEND_TALENT_PLAN_RESULT`, event `Spec`: `{ ok = true }` or `{ ok = false, reason, talentId }` ([SS 1301](decoders-systems.md#ss-1301)); the new ranks arrive first, in SS 1300 |
| Problems | `BAD_ARGS` as above. `NOT_SENT`: the queue refused (a body above 4095 chunks). `REFUSED`: never |
| Traps | PE sends the plan only when it takes points back, as the whole planned build in one message, and refuses in combat; the action does not check the combat state. A long plan exceeds 240 bytes and goes in slices (180 bytes each). PE's plan holds only the nodes that differ from the base build; the action sends the list as given |

[Back to Actions](actions.md)
