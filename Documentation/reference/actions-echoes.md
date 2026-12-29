# Actions: echoes, wishlists and loadouts

The 30 actions of the echo family: drawing, picking, locking, banishing and freezing echoes, tomes, orbs, wishlists, the echo loadouts and the skill-tree loadouts. Each entry gives the client message (CS) it sends, the ProjectEbonhold (PE) service it prefers, its arguments and what it refuses, the body it sends when it goes through EbonAPI's queue, and the reply.

Back to [Actions](actions.md). How an action chooses between the PE service and the queue, what `sent` means and how the result table is built are explained once, in the [Actions guide](../guides/actions.md); this page does not repeat it.

## How to read an entry

- **Service**: the public PE function the action calls first. "queue only" means PE has no public function for this CS, so the action always sends through the queue (`via = "queue"`).
- **Body**: the exact body sent on the queue path (the path taken when the service is absent or the entry is "queue only"). With the service, PE builds its own body.
- **BAD_ARGS**: what `check` refuses, before anything is sent. An action without `check` accepts any arguments and ignores extra ones.
- **REFUSED**: the service answered `false`. The `reason` fact is the text given by the action's `why` helper, or `ProjectEbonhold refused the request` when `why` has nothing to say. Where a `guard` exists it is evaluated before the call and gives the reason directly. Refusals happen on the service path; the one exception is a queue-only action with its own check (DrawMemory), which can refuse before sending.
- **NOT_SENT**: PE raised an error, the queue refused the message, or the body needs more than 4095 chunks (737 100 bytes). A body above 240 bytes is not refused: the queue splits it (see [Limits](limits.md)).
- Every body below is built with plain `tostring`/concatenation: numbers are written in decimal.

## Summary

| Action | CS | PE service |
| --- | --- | --- |
| [RerollEchoes](#rerollechoes) | 27 `REQUEST_REROLL` | `PerkService.RequestReroll` |
| [LockEcho](#lockecho) | 30 `REQUEST_LOCK_PERK` | `PerkService.LockPerk` |
| [UnlockEcho](#unlockecho) | 31 `REQUEST_UNLOCK_PERK` | `PerkService.UnlockPerk` |
| [BanishEcho](#banishecho) | 203 `REQUEST_BANISH_PERK` | `PerkService.BanishPerk` |
| [FreezeEcho](#freezeecho) | 207 `REQUEST_FREEZE_PERK` | `PerkService.FreezePerk` |
| [CreateWishlist](#createwishlist) | 346 `REQUEST_PERK_LOADOUT_UPLOAD` | `PerkService.UploadServerBuildSlot` |
| [ToggleTome](#toggletome) | 347 `REQUEST_TOME_TOGGLE` | `PerkService.ToggleTomeEcho` |
| [DrawMemory](#drawmemory) | 349 `REQUEST_PERK_MEMORY_DRAW` | queue only |
| [RerollWithOrb](#rerollwithorb) | 1222 `REQUEST_ORB_REROLL` | `OrbService.RerollOffer` |
| [RequestEchoChoice](#requestechochoice) | 16 `REQUEST_PLAYER_PERK_CHOICE` | `PerkService.RequestChoice` |
| [SelectEcho](#selectecho) | 17 `REQUEST_PLAYER_PERK_SELECTION` | `PerkService.SelectPerk` |
| [RequestGrantedEchoes](#requestgrantedechoes) | 18 `REQUEST_PLAYER_GRANTED_PERKS` | `PerkService.RequestGrantedPerks` |
| [AddEchoStack](#addechostack) | 204 `REQUEST_DEV_ADD_PERK_STACK` | queue only |
| [RemoveEchoStack](#removeechostack) | 205 `REQUEST_DEV_REMOVE_PERK_STACK` | queue only |
| [RequestOrbCharges](#requestorbcharges) | 1220 `REQUEST_ORB_CHARGES` | `OrbService.RequestCharges` |
| [SpendOrbs](#spendorbs) | 1221 `REQUEST_ORB_CONSUME` | queue only |
| [UpgradeEcho](#upgradeecho) | 1223 `REQUEST_ORB_UPGRADE` | `OrbService.ConfirmUpgrade` |
| [RequestEchoDiscovery](#requestechodiscovery) | 330 `REQUEST_ECHO_DISCOVERY` | `PerkService.RequestEchoDiscovery` |
| [RequestSharedLoadouts](#requestsharedloadouts) | 331 `REQUEST_ECHO_LOADOUTS_SHARED` | `PerkService.RequestSharedEchoLoadouts` |
| [PublishEchoLoadout](#publishecholoadout) | 332 `REQUEST_ECHO_LOADOUT_PUBLISH` | `PerkService.PublishEchoLoadout` |
| [UnpublishEchoLoadout](#unpublishecholoadout) | 333 `REQUEST_ECHO_LOADOUT_UNPUBLISH` | `PerkService.UnpublishEchoLoadout` |
| [RenamePerkLoadout](#renameperkloadout) | 342 `REQUEST_PERK_LOADOUT_RENAME` | `PerkService.RenameServerBuildSlot` |
| [DeletePerkLoadout](#deleteperkloadout) | 343 `REQUEST_PERK_LOADOUT_DELETE` | `PerkService.DeleteServerBuildSlot` |
| [ActivatePerkLoadout](#activateperkloadout) | 344 `REQUEST_PERK_LOADOUT_ACTIVATE` | `PerkService.ActivateServerBuildSlot` |
| [UnlockPerkLoadoutSlot](#unlockperkloadoutslot) | 345 `REQUEST_PERK_LOADOUT_UNLOCK` | `PerkService.UnlockServerBuildSlot` |
| [SetHiddenVisuals](#sethiddenvisuals) | 350 `REQUEST_HIDDEN_VISUALS_SET` | queue only |
| [RequestPerkLoadouts](#requestperkloadouts) | 340 `REQUEST_PERK_LOADOUTS` | `PerkService.RequestServerBuildSlots` |
| [RequestSkillLoadouts](#requestskillloadouts) | 5 `REQUEST_LOADOUTS` | queue only |
| [CreateSkillLoadout](#createskillloadout) | 7 `REQUEST_CREATE_LOADOUT` | queue only |
| [UpdateSkillLoadout](#updateskillloadout) | 28 `REQUEST_LOADOUT_UPDATE` | queue only |

The reply columns name the SS message; see [Echo decoders](decoders-echoes.md) and [Decoders: run, shop and more](decoders-run.md) for what each decoder gives.

## The draw: reroll, pick, lock, banish, freeze

### RerollEchoes

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RerollEchoes()` |
| CS | 27 `REQUEST_REROLL` |
| Service | `PerkService.RequestReroll` |
| Arguments | none (extra arguments ignored) |
| Body (queue) | empty |
| Reply | the next echo choice, SS 16 (`SEND_PLAYER_PERK_CHOICE`): PE clears its `pendingReroll` there |
| BAD_ARGS | never |
| REFUSED | the service returns `false` when `Perks.pendingReroll` is set; reason `a reroll is already in flight` |
| Pitfall | on the queue path PE does not set `pendingReroll`, so nothing stops two sends in a row |

### LockEcho

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.LockEcho(spellId)` |
| CS | 30 `REQUEST_LOCK_PERK` |
| Service | `PerkService.LockPerk` |
| Arguments | `spellId`: integer > 0 |
| Body (queue) | `tostring(spellId)` |
| Reply | no SS message of its own in the opcode list |
| BAD_ARGS | `the spell id must be a positive integer` (not an integer, NaN, 0 or negative) |
| REFUSED | the service returns `false` only when `spellId` is nil or 0, which `check` already catches: no reason of its own (generic text if it ever happens) |
| Pitfall | PE's function takes a second argument `count`; the action does not pass it |

### UnlockEcho

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.UnlockEcho(spellId)` |
| CS | 31 `REQUEST_UNLOCK_PERK` |
| Service | `PerkService.UnlockPerk` |
| Arguments | `spellId`: integer > 0 |
| Body (queue) | `tostring(spellId)` |
| Reply | no SS message of its own in the opcode list |
| BAD_ARGS | `the spell id must be a positive integer` |
| REFUSED | as LockEcho: only for a nil or 0 id, already caught by `check` |
| Pitfall | none known |

### BanishEcho

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.BanishEcho(index)` |
| CS | 203 `REQUEST_BANISH_PERK` |
| Service | `PerkService.BanishPerk` |
| Arguments | `index`: integer 0, 1 or 2 (the card, counted from 0) |
| Body (queue) | `tostring(index)` |
| Reply | SS 103 (`SEND_BANISH_REPLACEMENT_PERK`), see [SS 103](decoders-echoes.md#ss-103); PE ignores it when no banish is pending |
| BAD_ARGS | `the card index must be 0, 1 or 2` |
| REFUSED | the service returns `false`; the reason is the first that applies, in this order: `banish already in flight` (`Perks.pendingBanishIndex` set), `the guaranteed card cannot be banish` (the card at `index + 1` of `Perks.currentChoice` has `isGuaranteed`), `the banish system is disabled` (`Constants.ENABLE_BANISH_SYSTEM` false), `no banish left` (run data `remainingBanishes` is 0 or nil) |
| Pitfall | on the queue path none of these checks run, and PE does not record the pending banish, so it drops the SS 103 reply (the wording `cannot be banish` is the exact text of the code) |

### FreezeEcho

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.FreezeEcho(index)` |
| CS | 207 `REQUEST_FREEZE_PERK` |
| Service | `PerkService.FreezePerk` |
| Arguments | `index`: integer 0, 1 or 2 |
| Body (queue) | `tostring(index)` |
| Reply | SS 104 (`SEND_FREEZE_PERK_RESULT`), see [SS 104](decoders-echoes.md#ss-104); PE clears `pendingFreezeIndex` there |
| BAD_ARGS | `the card index must be 0, 1 or 2` |
| REFUSED | `freeze already in flight` (`Perks.pendingFreezeIndex` set), `the guaranteed card cannot be freeze`, `no freeze left` (`totalFreezes - usedFreezes <= 0`, missing numbers counted as 0) |
| Pitfall | as BanishEcho: on the queue path the checks and the pending index are missing |

### RequestEchoChoice

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RequestEchoChoice()` |
| CS | 16 `REQUEST_PLAYER_PERK_CHOICE` |
| Service | `PerkService.RequestChoice` |
| Arguments | none |
| Body (queue) | empty |
| Reply | SS 16 (`SEND_PLAYER_PERK_CHOICE`), see [SS 16](decoders-echoes.md#ss-16) |
| BAD_ARGS / REFUSED | never (the service has no refusal) |
| Pitfall | none known |

### SelectEcho

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.SelectEcho(spellId)` |
| CS | 17 `REQUEST_PLAYER_PERK_SELECTION` |
| Service | `PerkService.SelectPerk` |
| Arguments | `spellId`: integer > 0 |
| Body (queue) | `tostring(spellId)` |
| Reply | SS 1000 (`SEND_PLAYER_PERK_SELECTION_RESULT`), see [SS 1000](decoders-echoes.md#ss-1000): event `SERVER_PICK_RESULT`; `State.GetPendingPick()` returns the spell id until then |
| BAD_ARGS | `the spell id must be a positive integer` |
| REFUSED | the service returns `false`; reasons in order: `a pick is already in flight` (`Perks.pendingSelectSpellId` set), `no echo choice on the table` (`Perks.currentChoice` is not a table), otherwise `the spell is not one of the cards on the table` |
| Pitfall | the queue path sends without any of these checks; the order of PE's SS 1000 handler and EbonAPI's listener is not guaranteed, so read `spellId` from `SERVER_PICK_RESULT` rather than from `GetPendingPick` inside a PE handler |

### RequestGrantedEchoes

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RequestGrantedEchoes()` |
| CS | 18 `REQUEST_PLAYER_GRANTED_PERKS` |
| Service | `PerkService.RequestGrantedPerks` |
| Arguments | none |
| Body (queue) | empty |
| Reply | SS 18 (`SEND_PLAYER_PERK_GRANTED`), see [SS 18](decoders-echoes.md#ss-18) |
| BAD_ARGS / REFUSED | never |
| Pitfall | none known |

## Stacks and developer tools

### AddEchoStack

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.AddEchoStack(spellId)` |
| CS | 204 `REQUEST_DEV_ADD_PERK_STACK` |
| Service | queue only (PE sends it directly from its UI) |
| Arguments | `spellId`: integer > 0 |
| Body | `tostring(spellId)` |
| Reply | no SS message of its own in the opcode list |
| BAD_ARGS | `the spell id must be a positive integer` |
| REFUSED | never (no service) |
| Pitfall | PE sends it only on a development realm (`utils.IsDevRealm()`: a realm name containing `(PTR)`); EbonAPI does not check the realm, the server decides |

### RemoveEchoStack

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RemoveEchoStack(spellId)` |
| CS | 205 `REQUEST_DEV_REMOVE_PERK_STACK` |
| Service | queue only |
| Arguments | `spellId`: integer > 0 |
| Body | `tostring(spellId)` |
| Reply | no SS message of its own in the opcode list |
| BAD_ARGS | `the spell id must be a positive integer` |
| REFUSED | never |
| Pitfall | same development-realm rule as AddEchoStack |

## Tomes, memory and orbs

### ToggleTome

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.ToggleTome(spellId, options)` |
| CS | 347 `REQUEST_TOME_TOGGLE` |
| Service | `PerkService.ToggleTomeEcho` (called with `spellId` only) |
| Arguments | `spellId`: integer > 0 (checked on both paths); `options`: nil or a table. On the queue path `options = { tome = integer > 0, enable = boolean }` is required |
| Body (queue) | `<options.tome>\|<1 or 0>` (1 when `enable` is true). `spellId` is checked but is not in this body |
| Reply | the refreshed discovery list, SS 530 (`SEND_ECHO_DISCOVERY`), see [SS 530](decoders-echoes.md#ss-530) |
| BAD_ARGS | `the spell id must be a positive integer`; `options must be a table`; on the queue path without a valid `tome`/`enable`: `body not built: <file and line>: without ProjectEbonhold's service, options = { tome = tome spell id, enable = bool } is required` |
| REFUSED | the service returns `false`: reason `tomes can be enabled or disabled at level 1 only` when `UnitLevel("player")` is not 1, otherwise `the spell is not a tome echo` |
| Pitfall | the meaning differs between the paths: with the service PE flips the state itself (it reads `PerkDatabase[spellId]`, must see `isTome`, and sends `requiredSpell\|enable` where `enable` is 1 when the tome is currently disabled); on the queue path you decide `enable` and nothing is looked up. The refusal reasons are guessed from the two PE conditions, so when the level is 1 the text says "not a tome echo" |

### DrawMemory

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.DrawMemory()` |
| CS | 349 `REQUEST_PERK_MEMORY_DRAW` |
| Service | queue only: PE has no public `RequestMemoryDraw` service |
| Arguments | none |
| Body | empty |
| Reply | the card row is repainted with random cards |
| BAD_ARGS | never |
| REFUSED | checked before anything is sent, even though there is no service: `no echo choice on the table` (no echo choice is open) or `no memory card on the table` (no card of the open choice is the guaranteed one) |
| Pitfall | PE's interface state (`isSelecting`, the disabled cards, the dissolve of the souvenir card) is not set on this path |

### RerollWithOrb

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RerollWithOrb()` |
| CS | 1222 `REQUEST_ORB_REROLL` |
| Service | `OrbService.RerollOffer` |
| Arguments | none |
| Body (queue) | empty |
| Reply | a new choice (SS 16) and the charges (SS 1220, `SEND_ORB_CHARGES`, see [SS 1220](decoders-echoes.md#ss-1220)) |
| BAD_ARGS | never |
| REFUSED | `guard`, evaluated before the call: when `OrbService.CanRerollOffer` exists and returns false, reason `no orb offer on the table or no orb in hand` (PE: an orb offer is pending and at least one charge is held). When that function is absent there is no guard |
| Pitfall | `RerollOffer` returns nothing (not `false`), so the action counts it as sent; on its own PE marks the reroll, lowers the charge count optimistically and asks for the charges (CS 1220). None of this happens on the queue path |

### RequestOrbCharges

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RequestOrbCharges()` |
| CS | 1220 `REQUEST_ORB_CHARGES` |
| Service | `OrbService.RequestCharges` |
| Arguments | none |
| Body (queue) | empty |
| Reply | SS 1220 (`SEND_ORB_CHARGES`, body `<charges>,<appliedDelta>,<pendingOffers>`), see [SS 1220](decoders-echoes.md#ss-1220) |
| BAD_ARGS / REFUSED | never |
| Pitfall | none known |

### SpendOrbs

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.SpendOrbs(spellIds, orbCount)` |
| CS | 1221 `REQUEST_ORB_CONSUME` |
| Service | queue only: PE's `ConfirmSpend(id, orbCount)` takes a single echo and `ConfirmSpendMarked` reads the marks, so neither fits |
| Arguments | `spellIds`: non-empty list of integers > 0; `orbCount`: nil or integer >= 1 (default 1); with more than one echo `orbCount` must be 1 |
| Body | `<orbCount>\|<id>[,<id>...]`, for example `1\|12345,67890` |
| Reply | a new echo choice (SS 16) and the charges (SS 1220); EbonAPI also emits `CLIENT_ORB_SPEND` `{ orbs, spellIds, total }` for this CS |
| BAD_ARGS | `the list of echoes must not be empty`; `echo <n> has no valid spell id`; `the orb count must be an integer of 1 or more`; `a batch spends one orb per echo: the orb count must be 1` |
| REFUSED | never (no service) |
| Pitfall | PE also forces `orbCount = 1` for a batch. The queue path does not lower the charges optimistically, does not request them and does not close the journal |

### UpgradeEcho

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.UpgradeEcho(spellId)` |
| CS | 1223 `REQUEST_ORB_UPGRADE` |
| Service | `OrbService.ConfirmUpgrade` |
| Arguments | `spellId`: integer > 0, the echo you own, not its better version |
| Body | the spell id |
| Reply | the charges (SS 1220) and the granted echoes (SS 18) |
| BAD_ARGS | `the spell id must be a positive integer` |
| Pitfall | nothing checks the price or the balance here. Ask [`EchoCatalog.Upgrade`](echo-catalog.md) for the better version and its price first |

## Discovery, shared loadouts and publication

### RequestEchoDiscovery

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RequestEchoDiscovery()` |
| CS | 330 `REQUEST_ECHO_DISCOVERY` |
| Service | `PerkService.RequestEchoDiscovery` |
| Arguments | none |
| Body (queue) | empty |
| Reply | SS 530 (`SEND_ECHO_DISCOVERY`), see [SS 530](decoders-echoes.md#ss-530) |
| BAD_ARGS / REFUSED | never |
| Pitfall | PE already calls it once at `PLAYER_ENTERING_WORLD` |

### RequestSharedLoadouts

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RequestSharedLoadouts(class)` |
| CS | 331 `REQUEST_ECHO_LOADOUTS_SHARED` |
| Service | `PerkService.RequestSharedEchoLoadouts` |
| Arguments | `class`: nil or a string (a class token such as `WARRIOR`) |
| Body (queue) | the class upper-cased with every character outside A-Z removed; empty = all classes |
| Reply | SS 531 (`SEND_ECHO_LOADOUTS_SHARED`), see [SS 531](decoders-echoes.md#ss-531) |
| BAD_ARGS | `the class filter must be a string (a class token such as WARRIOR) or nil` |
| REFUSED | never (the service has no refusal) |
| Pitfall | none known |

### PublishEchoLoadout

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.PublishEchoLoadout(name, class, echoes)` |
| CS | 332 `REQUEST_ECHO_LOADOUT_PUBLISH` |
| Service | `PerkService.PublishEchoLoadout`, called with one table `{ name, class, echoes }` |
| Arguments | `name`: string; `class`: nil or string (nil = the player's class); `echoes`: non-empty list of `{ spellId = integer > 0, quality = integer >= 0 (default 0), stacks = integer >= 1 (default 1), avoid = bool }` |
| Body (queue) | `<name>\|<CLASS>\|<id>.<quality>.<stacks>[.1],...` where `.1` is added only when `avoid` is set. `<name>`: `\|`, `;`, `:` and `,` removed, spaces trimmed at both ends, cut to 32 characters. `<CLASS>`: upper-cased, only A-Z kept; if that leaves nothing, the player's class token (`UNKNOWN` if the client gives none) |
| Reply | no SS message named for it; the community list comes with SS 531 |
| BAD_ARGS | `the name must be a string`; `the class must be a string or nil`; `the list of echoes must not be empty`; `echo <n> has no valid spellId`; `echo <n> has an invalid quality`; `echo <n> has an invalid stacks count` |
| REFUSED | the service returns `false` only for an empty list, already caught by `check`; no reason of its own |
| Pitfall | neither the action nor the service refuses an empty name (it is sent as an empty field after cleaning). A long list makes a long body, which the queue splits into chunks |

### UnpublishEchoLoadout

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.UnpublishEchoLoadout(name, class)` |
| CS | 333 `REQUEST_ECHO_LOADOUT_UNPUBLISH` |
| Service | `PerkService.UnpublishEchoLoadout`, called with `{ name, class }` |
| Arguments | `name`: non-empty string; `class`: nil or string |
| Body (queue) | `<name>\|<CLASS>`, cleaned as in PublishEchoLoadout |
| Reply | no SS message named for it |
| BAD_ARGS | `the name must be a non empty string`; `the class must be a string or nil` |
| REFUSED | the service returns `false` for an empty name, already caught by `check` |
| Pitfall | the service also removes the player's own entry from PE's local shared list; the queue path does not |

## Server loadouts and wishlists

The server keeps the player's echo loadouts in slots (1 and up, the live loadouts) and designed builds ("wishlists", created with slot 0). The answer to every slot action below is the same message, SS 541 `SEND_PERK_LOADOUT_RESULT` (body `OK,<op>,<detail>` or `FAIL,<op>,<detail>`), see [SS 541](decoders-echoes.md#ss-541). PE's own FAIL texts are keyed on `detail`: `disabled`, `slot`, `empty`, `same`, `combat`, `dead`, `locked`, `max`, `money`, `invalid`, `full`.

For the four actions marked "3 s guard", the service returns `false` while PE's `pendingBuildSlotRequest` is set and less than 3 seconds old (`BuildSlotRequestBusy`); PE clears it at the SS 541 reply or after 3 seconds. The `why` text is then `ProjectEbonhold is busy with another build action (guard of 3 s)`. On the queue path this guard and the pending state are not applied.

### CreateWishlist

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.CreateWishlist(name, echoes, options)` |
| CS | 346 `REQUEST_PERK_LOADOUT_UPLOAD` |
| Service | `PerkService.UploadServerBuildSlot`, called with `(slot, name, echoes)` (`slot` = `options.slot` or 0) |
| Arguments | see "Arguments and bounds" below |
| Body (queue) | `<slot>\|<name>\|<id>.<stacks>.<flag>[,...]`, see "Body" below |
| Reply | SS 541 with `op = "upload"`; delivered to `options.onResult` if you give one (see "onResult") |
| BAD_ARGS | see "Arguments and bounds" |
| REFUSED | 3 s guard (above); also `false` for a negative slot or an empty list, both caught by `check` |
| Pitfall | `sent = true` means handed over, not stored: the real outcome is only in the SS 541 answer |

**Arguments and bounds.** `check` refuses, with reason text:

| Argument | Accepted | Refusal text |
| --- | --- | --- |
| `name` | a string (may be empty; it is cleaned, see Body) | `the name must be a string` |
| `echoes` | a table with at least one entry | `the list of echoes must not be empty` |
| `echoes[i].spellId` | integer > 0 | `echo <i> has no valid spellId` (also when the entry is not a table) |
| `echoes[i].stacks` | nil, or integer >= 1 (default 1) | `echo <i> has an invalid stacks count` |
| `echoes[i].locked` / `.avoid` | not checked; truthy means flag 1 | none |
| `options` | nil or a table | `options must be a table` |
| `options.slot` | nil, or integer >= 0 (default 0; 0 = a new wishlist, an existing designed id overwrites it) | `the slot must be an integer of 0 or more (0 = new wishlist)` |
| `options.onResult` | nil or a function | `onResult must be a function` |

There is no upper bound on the number of echoes or on the slot in the action; the server decides, and an answer with `reason = "full"` means too many wishlists.

**Body.** `<slot>|<name>|<entries>` with `<slot>` in decimal, `<name>` cleaned the way PE does (the characters `|`, `;`, `:` and `,` removed, leading and trailing spaces removed, cut to 32 characters), and each entry `<spellId>.<stacks>.<flag>` joined by commas. `<flag>` is `1` when `echo.avoid` or `echo.locked` is truthy, else `0`. In a wishlist the flag means "this echo is refused", on a live loadout it means a permanent echo. Example: `0|My list|12345.1.0,67890.2.1`. A body above 240 bytes is split by the queue; only above 4095 chunks does the action return `NOT_SENT`.

**onResult.** If `options.onResult` is a function, the action listens to SS 541 for this call and calls it once with a table:

```
result = { ok, status, op, slot, skipped, reason, late }
```

| Field | On an answer (`late = false`) | On a time-out (`late = true`) |
| --- | --- | --- |
| `ok` | `true` for `OK`, else `false` | `false` |
| `status` | `"OK"` or `"FAIL"` | `"TIMEOUT"` |
| `op` | `"upload"` | `"upload"` |
| `slot` | the slot, from an `OK` detail starting with digits | nil |
| `skipped` | the number of echoes dropped (`OK` with detail `slot,skipped`) | nil |
| `reason` | the `detail` text of a `FAIL` | `no answer in 30 s` |
| `late` | `false` | `true` |

- The wait window is `Actions.WINDOW` = 30 seconds, counted from the call; it is checked once per second, so the time-out arrives up to about a second after the deadline.
- Several calls waiting at once are answered first come, first served: each SS 541 whose `op` is `"upload"` goes to the oldest waiting call. SS 541 answers of other operations are ignored by the wait. The `detail` text is not in `result`.
- An answer arriving after the time-out is not delivered: the wait is already removed.
- If nothing could be sent (`sent = false`, whatever the code), the wait is removed and `onResult` is never called; handle the returned `problem` instead.
- `onResult` is called through `Lib.safeCall`, after the wait is removed.
- Without `onResult` nothing is subscribed and no timer runs.
- If `onResult` is given but no decoder is registered for SS 541, the action returns `{ sent = false }` with `ACTION.NO_DECODER` (`the action has no decoder for its reply: no decoder for SS 541: the answer could not be reported`) and sends nothing.

### RenamePerkLoadout

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RenamePerkLoadout(slot, name)` |
| CS | 342 `REQUEST_PERK_LOADOUT_RENAME` |
| Service | `PerkService.RenameServerBuildSlot` (3 s guard) |
| Arguments | `slot`: integer >= 1; `name`: non-empty string |
| Body (queue) | `<slot>\|<name>`, name cleaned and cut to 32 characters (as in CreateWishlist) |
| Reply | SS 541 |
| BAD_ARGS | `the slot must be an integer of 1 or more`; `the name must be a non empty string` |
| REFUSED | 3 s guard text; also `false` when the slot is below 1 or the name is empty, already caught by `check` |
| Pitfall | a name made only of removed characters passes `check` and is sent empty after cleaning |

### DeletePerkLoadout

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.DeletePerkLoadout(slot)` |
| CS | 343 `REQUEST_PERK_LOADOUT_DELETE` |
| Service | `PerkService.DeleteServerBuildSlot` (3 s guard) |
| Arguments | `slot`: integer >= 1 |
| Body (queue) | `tostring(slot)` |
| Reply | SS 541 |
| BAD_ARGS | `the slot must be an integer of 1 or more` |
| REFUSED | 3 s guard text |
| Pitfall | PE's FAIL text for `slot` on a delete is that only wishlists can be deleted (`A loadout cannot be deleted - only wishlists can.`) |

### ActivatePerkLoadout

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.ActivatePerkLoadout(slot)` |
| CS | 344 `REQUEST_PERK_LOADOUT_ACTIVATE` |
| Service | `PerkService.ActivateServerBuildSlot` (3 s guard) |
| Arguments | `slot`: integer >= 0 |
| Body (queue) | `tostring(slot)` |
| Reply | SS 541 (for a live slot PE shows `Now playing loadout ...` on `OK` with `op` = `switch`) |
| BAD_ARGS | `the slot must be an integer of 0 or more` |
| REFUSED | 3 s guard text |
| Pitfall | slot 1 and up switches to that live loadout (any level, alive, out of combat: the server decides); a wishlist id highlights it; 0 clears the highlighted wishlist |

### UnlockPerkLoadoutSlot

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.UnlockPerkLoadoutSlot()` |
| CS | 345 `REQUEST_PERK_LOADOUT_UNLOCK` |
| Service | `PerkService.UnlockServerBuildSlot` (3 s guard) |
| Arguments | none |
| Body (queue) | empty |
| Reply | SS 541 (`OK` with `op` = `unlock` and the slot number; FAIL details `max`, `money`) |
| BAD_ARGS | never |
| REFUSED | 3 s guard text |
| Pitfall | spends gold: it buys the next locked slot, and the unlock is account-wide |

### RequestPerkLoadouts

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RequestPerkLoadouts()` |
| CS | 340 `REQUEST_PERK_LOADOUTS` |
| Service | `PerkService.RequestServerBuildSlots` |
| Arguments | none |
| Body (queue) | empty |
| Reply | SS 540 (`SEND_PERK_LOADOUTS`), see [SS 540](decoders-echoes.md#ss-540) |
| BAD_ARGS / REFUSED | never (no guard on this one) |
| Pitfall | the CS 340 constant is also used by AutoCallboard; the action does not change it |

### SetHiddenVisuals

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.SetHiddenVisuals(echoMode, classMode)` |
| CS | 350 `REQUEST_HIDDEN_VISUALS_SET` |
| Service | queue only: PE has no public `SendState` service |
| Arguments | `echoMode` and `classMode`, each exactly 0 (shown), 1 (hide others) or 2 (hide all) |
| Body | the mask in decimal: `echoMode >= 1` adds 1, `echoMode == 2` adds 2, `classMode >= 1` adds 4, `classMode == 2` adds 8 (so 0 to 15) |
| Reply | none |
| BAD_ARGS | `each mode must be 0 (shown), 1 (hide others) or 2 (hide all)` |
| REFUSED | never |
| Pitfall | the mask is not stored in PE's options, and the server forgets it at disconnect |

## Skill-tree loadouts

These three act on the skill tree loadouts (SS 3, 4, 5), not on echoes. They have no PE service on the public tables: the PE functions sit on the `ProjectEbonhold` root, out of reach of the service lookup, so these actions always use the queue.

A node list is `nodeRanks = { [nodeId] = rank }`. `check` refuses a table whose key is not an integer > 0 (`a node id must be a positive integer`) or whose rank is not an integer >= 0 (`a rank must be an integer of 0 or more`); anything that is not a table gives `nodeRanks must be a table { [nodeId] = rank }`. In the body, nodes of rank 0 are left out and the others are written `<nodeId>:<rank>`, sorted by increasing node id and joined by commas. An empty list is accepted and gives an empty node field.

### RequestSkillLoadouts

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RequestSkillLoadouts()` |
| CS | 5 `REQUEST_LOADOUTS` |
| Service | queue only |
| Arguments | none |
| Body | empty |
| Reply | SS 3 (`SEND_LOADOUTS`), see [SS 3](decoders-run.md#ss-3) |
| BAD_ARGS / REFUSED | never |
| Pitfall | none known |

### CreateSkillLoadout

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.CreateSkillLoadout(name, spendablePoints, nodeRanks)` |
| CS | 7 `REQUEST_CREATE_LOADOUT` |
| Service | queue only |
| Arguments | `name`: non-empty string without a comma; `spendablePoints`: integer >= 0; `nodeRanks`: as above |
| Body | `<name>,<spendablePoints>,<nodeId>:<rank>,...`, for example `Build A,12,101:1,102:3` |
| Reply | SS 4 (`SEND_CREATED_LOADOUT`), see [SS 4](decoders-run.md#ss-4) |
| BAD_ARGS | `the name must be a non empty string`; `the name must not contain a separator of the message`; `the spendable points must be an integer of 0 or more`; the node texts above |
| REFUSED | never |
| Pitfall | the body is rebuilt from PE's code, not captured from the server; the comma separator is deduced, and EbonAPI sorts the nodes where PE follows `pairs` order. Because the name sits first, a comma in it would shift every field, hence the refusal |

### UpdateSkillLoadout

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.UpdateSkillLoadout(loadoutId, name, nodeRanks)` |
| CS | 28 `REQUEST_LOADOUT_UPDATE` |
| Service | queue only |
| Arguments | `loadoutId`: integer >= 0; `name`: non-empty string without `\|` or `,`; `nodeRanks`: as above |
| Body | `<loadoutId>\|<name>\|<nodeId>:<rank>,...` |
| Reply | SS 5 (`SEND_UPDATED_LOADOUT`), see [SS 5](decoders-run.md#ss-5) |
| BAD_ARGS | `the loadout id must be an integer of 0 or more`; `the name must be a non empty string`; `the name must not contain a separator of the message`; the node texts above |
| REFUSED | never |
| Pitfall | same as CreateSkillLoadout: deduced from PE's code, nodes sorted |

## Texts of the problems

The four codes an action can return, with the English text of the player-facing line:

| Code | Text |
| --- | --- |
| `ACTION.BAD_ARGS` | `{addon}: the action {action} was refused because of invalid arguments: {reason}` |
| `ACTION.REFUSED` | `{addon}: the action {action} was refused by the {service} service: {reason}` |
| `ACTION.NOT_SENT` | `{addon}: the action {action} could not be sent: {reason}` |
| `ACTION.NO_DECODER` | `{addon}: the action {action} has no decoder for its reply: {reason}` |

Back to [Actions](actions.md).
