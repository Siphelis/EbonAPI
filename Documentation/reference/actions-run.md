# Actions: run, death, checkpoints, trials and more

The reference of the 29 `EbonAPI.Actions` that drive the run, the death screen, saved items, waystone checkpoints, the Trials, the Torment difficulty, the soul anchor, the Reaper, overflow health, prestige, the echo unlearn and the loot cards

[Back to Actions](actions.md) · How to use them: [Actions guide](../guides/actions.md)

## How to read this page

- Every action is `EbonAPI.Actions.<Name>(args...)` and returns `{ sent = bool, problem = Problem|nil, via = "service"|"queue"|nil }`. It never raises. `sent = true` means "handed to ProjectEbonhold (PE) or to EbonAPI's queue", **not** "accepted by the server".
- **Path.** If PE has a public service for the client message (CS), the action calls it (`via = "service"`): PE builds the body itself and sends it once per call. The *Body* line below is what EbonAPI sends only on the **queue** path (`via = "queue"`), which is used when the entry has no service, or when the service is absent. EbonAPI never calls `SendToServer` directly.
- **Long bodies.** On the queue path a payload (`opcode`, a tab, the body) of up to 240 bytes goes in one message; a longer body is cut into 180-byte slices sent through the queue, in order. The only refusal is a body that needs more than 4095 slices, which comes back as `ACTION.NOT_SENT`.
- **Order of checks.** `check` (arguments) first, then, on the service path only, `guard` (a refusal known before the call), then the call itself. On the queue path no `guard` runs and nothing is refused except by `check`.
- **Problem codes** (all raised through `Problems`, fact `action` = the action name):

| Code | Class | Raised when |
| --- | --- | --- |
| `ACTION.BAD_ARGS` | `echec` | `check` returned a reason (fact `reason`); `check` itself raised (`argument check failed: ...`); or the body could not be built (`body not built: ...`) |
| `ACTION.REFUSED` | `refus` | service path only: a `guard` returned a reason, or the service returned `false` (facts `service`, `reason`; the reason comes from `why`, else `ProjectEbonhold refused the request`) |
| `ACTION.NOT_SENT` | `echec` | the service raised (`ProjectEbonhold raised: ...`); the opcode is unknown; the send raised (for example a body over 4095 slices); or the queue refused the message |

- A service that returns nothing counts as accepted: `sent = true` even if PE did nothing. The player texts are `PROBLEM_ACTION_BAD_ARGS`, `PROBLEM_ACTION_REFUSED` and `PROBLEM_ACTION_NOT_SENT`.
- The server answers arrive as server messages (SS), decoded when you subscribe with `api:SubscribeServer(opcode, fn)`; see [Decoders: run, shop and more](decoders-run.md) for SS 12, 13, 14, 21, 800, 900, 950 and [Decoders](decoders.md) for the others. "No reply" means that PE's client defines no handler and EbonAPI no decoder for a dedicated answer.

## Summary

| Action | CS | PE service |
| --- | --- | --- |
| [SellJunkItems](#selljunkitems) | 4 `REQUEST_SELL_JUNK_ITEMS` | queue only |
| [SellItemOnDeath](#sellitemondeath) | 11 `REQUEST_DEATH_SELL_ITEM` | queue only |
| [PayForResurrection](#payforresurrection) | 12 `REQUEST_AVOID_RESET_WITH_SOUL_POINTS` | `PlayerRunService.AvoidResetWithSoulPoints` |
| [RequestRunData](#requestrundata) | 14 `REQUEST_PLAYER_RUN_DATA` | queue only |
| [RequestSoulPointsBonus](#requestsoulpointsbonus) | 15 `REQUEST_PLAYER_SOUL_POINTS_ADDITIONAL_PCT` | queue only |
| [RecoverSavedItem](#recoversaveditem) | 19 `REQUEST_PLAYER_ADD_ITEM_ITEM_SAVED` | `KnowledgeBaseService.RecoverItem` |
| [RequestSavedItems](#requestsaveditems) | 20 `REQUEST_PLAYER_ITEMS_SAVED` | `KnowledgeBaseService.RequestSavedItems` |
| [AcceptDeath](#acceptdeath) | 26 `REQUEST_ACCEPT_DEATH` | `PlayerRunService.AcceptDeath` |
| [UnlockPlayer](#unlockplayer) | 202 `REQUEST_UNLOCK_PLAYER` | queue only |
| [RequestCheckpoints](#requestcheckpoints) | 800 `REQUEST_CHECKPOINTS_DATA` | `CheckpointService.RequestCheckpoints` |
| [UseCheckpoint](#usecheckpoint) | 801 `REQUEST_USE_CHECKPOINT` | `CheckpointService.UseCheckpoint` |
| [CancelCheckpoint](#cancelcheckpoint) | 802 `REQUEST_CANCEL_CHECKPOINT` | queue only |
| [QueryTrialState](#querytrialstate) | 1260 `REQUEST_TRIAL_STATE` | `Trials.RequestState` |
| [StartTrial](#starttrial) | 1261 `REQUEST_TRIAL_START` | `Trials.Start` |
| [RetryTrial](#retrytrial) | 1262 `REQUEST_TRIAL_RETRY` | `Trials.Retry` |
| [LeaveTrial](#leavetrial) | 1263 `REQUEST_TRIAL_LEAVE` | `Trials.Leave` |
| [QueryTrialBoard](#querytrialboard) | 1264 `REQUEST_TRIAL_LEADERBOARD` | `Trials.RequestBoard` |
| [RequestHardmodeData](#requesthardmodedata) | 300 `REQUEST_HARDMODE_DATA` | `HardmodeService.RequestHardmodeData` |
| [SetDifficultyTier](#setdifficultytier) | 301 `REQUEST_HARDMODE_SET_DIFFICULTY` | `HardmodeService.SetDifficulty` |
| [AnchorSoul](#anchorsoul) | 1280 `REQUEST_SOUL_ANCHOR` | `Contracts.Anchor` |
| [RequestReaperState](#requestreaperstate) | 1235 `REQUEST_REAPER_STATE` | `Reaper.Request` |
| [SummonReaper](#summonreaper) | 1236 `REQUEST_SUMMON_REAPER` | `Reaper.Summon` |
| [RequestOverflowHealth](#requestoverflowhealth) | 1310 `REQUEST_OVERFLOW_HEALTH` | queue only |
| [RequestPrestigeData](#requestprestigedata) | 1200 `REQUEST_PRESTIGE_DATA` | `PrestigeService.RequestPrestigeData` |
| [DoPrestige](#doprestige) | 1201 `REQUEST_DO_PRESTIGE` | `PrestigeService.DoPrestige` |
| [UnlearnEcho](#unlearnecho) | 315 `REQUEST_UNLEARN_SPELL_ECHOES` | `SpellUnlearnService.RequestUnlearn` |
| [PickLootCard](#picklootcard) | 1246 `REQUEST_LOOT_CARDS_PICK` | queue only |
| [RequestLootCardsOffer](#requestlootcardsoffer) | 1247 `REQUEST_LOOT_CARDS_OFFER` | queue only |
| [SetLootCardsMode](#setlootcardsmode) | 1249 `REQUEST_LOOT_CARDS_MODE` | queue only |

## Run and death

### SellJunkItems

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.SellJunkItems(rules)` |
| CS | 4 `REQUEST_SELL_JUNK_ITEMS` |
| Service | none (queue only): PE's scrap module is not a table of `ProjectEbonhold`, so there is nothing to call |
| Arguments | `rules`: `nil`, or a table `{ qualities, classes, all, never, always }`. `qualities` and `classes`: integer masks of 0 or more (nil = 0). `all`: boolean. `never` and `always`: lists of item ids, each an integer above 0. Anything else is refused |
| Body | `q:<qualities>\|t:<classes>\|all:<0 or 1>\|never:<ids>\|always:<ids>`; the ids are sorted ascending and joined by `,`. Without rules: `q:0\|t:0\|all:0\|never:\|always:` |
| Result | SS 12 `SEND_JUNK_SOLD`, decoded as `{ sold, copper }` (see [decoders-run](decoders-run.md#ss-12)) |
| Problems | `BAD_ARGS`: `the sell rules must be a table`; `qualities must be a non-negative integer mask`; `classes must be a non-negative integer mask`; `all must be a boolean`; `an item id list must be a table`; `an item id must be a positive integer`. `NOT_SENT`: queue failure, or a long list over 4095 slices |
| Notes | PE reads its own settings (`OptionsService`) to build the body; the action takes the rules as an argument instead. In PE, `classes` is the sum of `2^classID`. This body was deduced from PE's code, not captured from the server. A long `never` / `always` list makes a sliced send |

### SellItemOnDeath

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.SellItemOnDeath(bag, slot, entry)` |
| CS | 11 `REQUEST_DEATH_SELL_ITEM` |
| Service | none (queue only) |
| Arguments | `bag`: integer of 0 or more; `slot`: integer above 0; `entry`: item entry, integer above 0 |
| Body | `<bag>,<slot>,<entry>` |
| Result | no reply defined |
| Problems | `BAD_ARGS`: `the bag must be an integer of 0 or more`; `the slot must be a positive integer`; `the item entry must be a positive integer`. `NOT_SENT`: queue failure |
| Notes | PE sends this only while the player is dead or a ghost (`UnitIsDeadOrGhost("player")`); the action does not check it, the server decides. It frees a bag slot at the "accept death" step when bags are full |

### PayForResurrection

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.PayForResurrection()` |
| CS | 12 `REQUEST_AVOID_RESET_WITH_SOUL_POINTS` |
| Service | `PlayerRunService.AvoidResetWithSoulPoints` |
| Arguments | none |
| Body | empty (queue path) |
| Result | no dedicated reply; the server debits the Soul Ashes and Soul Shards of the run and revives at the graveyard. PE notes that the server can still refuse |
| Problems | `NOT_SENT`: service raised, or queue failure. No `BAD_ARGS`, no `guard`: the service returns nothing, so `REFUSED` does not occur |
| Notes | A paid action: EbonAPI asks for no confirmation (PE shows a popup first) |

### RequestRunData

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RequestRunData()` |
| CS | 14 `REQUEST_PLAYER_RUN_DATA` |
| Service | none (queue only): PE's function is local to its UI |
| Arguments | none |
| Body | empty |
| Result | SS 13 `SEND_PLAYER_RUN_DATA` ([decoders-run](decoders-run.md#ss-13)) |
| Problems | `NOT_SENT`: queue failure |
| Notes | PE sends CS 15 right after CS 14; that second message is the separate action `RequestSoulPointsBonus` |

### RequestSoulPointsBonus

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RequestSoulPointsBonus()` |
| CS | 15 `REQUEST_PLAYER_SOUL_POINTS_ADDITIONAL_PCT` |
| Service | none (queue only) |
| Arguments | none |
| Body | empty |
| Result | SS 14 `SEND_PLAYER_SOUL_POINTS_MULTIPLIER` ([decoders-run](decoders-run.md#ss-14)) |
| Problems | `NOT_SENT`: queue failure |
| Notes | Companion of `RequestRunData`; PE always sends the two together |

### RecoverSavedItem

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RecoverSavedItem(guid)` |
| CS | 19 `REQUEST_PLAYER_ADD_ITEM_ITEM_SAVED` |
| Service | `KnowledgeBaseService.RecoverItem` |
| Arguments | `guid`: a non-empty string (the guid of a saved item, as given by SS 21) |
| Body | the guid, unchanged |
| Result | no dedicated reply; the item is given back by the server. Ask again with `RequestSavedItems` to refresh the list (SS 21) |
| Problems | `BAD_ARGS`: `the item guid must be a non-empty string`. `REFUSED` (service path): reason `the item guid was refused as empty`, which the `check` makes unreachable in practice. `NOT_SENT`: service raised, or queue failure |
| Notes | The service also removes the item from PE's local list of saved items before sending; the queue path does not, so PE's own list stays out of date |

### RequestSavedItems

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RequestSavedItems()` |
| CS | 20 `REQUEST_PLAYER_ITEMS_SAVED` |
| Service | `KnowledgeBaseService.RequestSavedItems` |
| Arguments | none |
| Body | empty |
| Result | SS 21 `SEND_PLAYER_ITEMS_SAVED` ([decoders-run](decoders-run.md#ss-21)) |
| Problems | `NOT_SENT`: service raised, or queue failure |
| Notes | none |

### AcceptDeath

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.AcceptDeath(entries)` |
| CS | 26 `REQUEST_ACCEPT_DEATH` |
| Service | `PlayerRunService.AcceptDeath` |
| Arguments | `entries`: `nil`, or a list of item entries to save, each an integer above 0 |
| Body | the entries joined by `,`; empty when `entries` is nil or empty |
| Result | no dedicated reply |
| Problems | `BAD_ARGS`: `an item id list must be a table`; `an item id must be a positive integer`. `NOT_SENT`: service raised, or queue failure |
| Notes | The service receives the **joined string**, not the list (`callArgs`), like PE's own call. Irreversible: the run ends. A long list is sliced on the queue path |

### UnlockPlayer

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.UnlockPlayer()` |
| CS | 202 `REQUEST_UNLOCK_PLAYER` |
| Service | none (queue only) |
| Arguments | none |
| Body | empty |
| Result | no dedicated reply. SS 900 `SEND_PLAYER_IS_BLOCKED` is the opposite signal (the server says the player is stuck while dead) |
| Problems | `NOT_SENT`: queue failure |
| Notes | none |

## Waystone checkpoints

### RequestCheckpoints

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RequestCheckpoints()` |
| CS | 800 `REQUEST_CHECKPOINTS_DATA` |
| Service | `CheckpointService.RequestCheckpoints` |
| Arguments | none |
| Body | empty |
| Result | SS 800 `SEND_CHECKPOINTS_DATA` ([decoders-run](decoders-run.md#ss-800)) |
| Problems | `NOT_SENT`: service raised, or queue failure |
| Notes | none |

### UseCheckpoint

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.UseCheckpoint(checkpointId)` |
| CS | 801 `REQUEST_USE_CHECKPOINT` |
| Service | `CheckpointService.UseCheckpoint` |
| Arguments | `checkpointId`: integer above 0 |
| Body | `<checkpointId>` |
| Result | no direct reply; the server starts the travel cast |
| Problems | `BAD_ARGS`: `the checkpoint id must be a positive integer`. `NOT_SENT`: service raised, or queue failure. The service never returns `false`, so no `REFUSED` |
| Notes | The service returns nothing: `sent = true` even if the server then ignores the request. EbonAPI does not check combat, cooldown or whether the waystone is discovered |

### CancelCheckpoint

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.CancelCheckpoint()` |
| CS | 802 `REQUEST_CANCEL_CHECKPOINT` |
| Service | none (queue only): PE sends it from a `SpellStopCasting` hook |
| Arguments | none |
| Body | empty |
| Result | no reply |
| Problems | `NOT_SENT`: queue failure |
| Notes | PE sends it only when the spell being cast is 905011 or 905018 (the travel spells); the action does not check this, the server decides |

## Trials

The Trials are arena challenges. The trial numbers are those of `Trials.TYPE` in PE: 1 Champion, 3 Crusader.

### QueryTrialState

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.QueryTrialState()` |
| CS | 1260 `REQUEST_TRIAL_STATE` |
| Service | `Trials.RequestState` |
| Arguments | none |
| Body | empty |
| Result | SS 1260 `SEND_TRIAL_STATE` |
| Problems | `NOT_SENT`: service raised, or queue failure |
| Notes | PE already asks for the state itself once, on `PLAYER_ENTERING_WORLD` |

### StartTrial

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.StartTrial(trial)` |
| CS | 1261 `REQUEST_TRIAL_START` |
| Service | `Trials.Start` |
| Arguments | `trial`: exactly `1` (Champion) or `3` (Crusader); required |
| Body | `<trial>` |
| Result | no dedicated reply to the start; SS 1261 `SEND_TRIAL_RESULT` reports an outcome and SS 1260 the state |
| Problems | `BAD_ARGS`: `the trial must be 1 (Champion) or 3 (Crusader)`. `NOT_SENT`: service raised, or queue failure |
| Notes | The action refuses a nil `trial`. Values other than 1 and 3 (including 2) are refused. `Trials.TYPE` lists 1 Champion and 3 Crusader. The meaning of the body (1 or 3) is not confirmed by a capture: the server answers with the trial result |

### RetryTrial

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RetryTrial()` |
| CS | 1262 `REQUEST_TRIAL_RETRY` |
| Service | `Trials.Retry` |
| Arguments | none |
| Body | empty |
| Result | no dedicated reply (state on SS 1260) |
| Problems | `NOT_SENT`: service raised, or queue failure |
| Notes | PE offers it only on the result card; the action does not check the phase, the server decides |

### LeaveTrial

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.LeaveTrial()` |
| CS | 1263 `REQUEST_TRIAL_LEAVE` |
| Service | `Trials.Leave` |
| Arguments | none |
| Body | empty |
| Result | no dedicated reply (state on SS 1260) |
| Problems | `NOT_SENT`: service raised, or queue failure |
| Notes | none |

### QueryTrialBoard

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.QueryTrialBoard(trial, classId)` |
| CS | 1264 `REQUEST_TRIAL_LEADERBOARD` |
| Service | `Trials.RequestBoard` |
| Arguments | `trial`: exactly `1` or `3`. `classId`: optional integer from 0 to 11 |
| Body | for trial 1: `1\|<classId>`, where `classId` is the argument, or the player's class when it is nil; just `1` when the resulting id is 0. For trial 3: `3` (a `classId` is ignored). The player's class comes from `UnitClass("player")`: WARRIOR 1, PALADIN 2, HUNTER 3, ROGUE 4, PRIEST 5, DEATHKNIGHT 6, SHAMAN 7, MAGE 8, WARLOCK 9, DRUID 11 (no 10) |
| Result | SS 1262 `SEND_TRIAL_LEADERBOARD` |
| Problems | `BAD_ARGS`: `the trial must be 1 (Champion) or 3 (Crusader)`; `the class id must be an integer from 0 to 11`. `NOT_SENT`: service raised, or queue failure |
| Notes | Both paths add the player's class to trial 1 when `classId` is nil: the service via `Trials.MyClassId()`, the queue via the table above. Standings are per class for trial 1; trial 3 has a single board |

## Torment difficulty

### RequestHardmodeData

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RequestHardmodeData()` |
| CS | 300 `REQUEST_HARDMODE_DATA` |
| Service | `HardmodeService.RequestHardmodeData` |
| Arguments | none |
| Body | empty |
| Result | SS 500 `SEND_HARDMODE_DATA` |
| Problems | `NOT_SENT`: service raised, or queue failure |
| Notes | none |

### SetDifficultyTier

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.SetDifficultyTier(tier)` |
| CS | 301 `REQUEST_HARDMODE_SET_DIFFICULTY` |
| Service | `HardmodeService.SetDifficulty` |
| Arguments | `tier`: integer of 1 or more (1 = Normal). If PE exposes `ProjectEbonhold.TormentTierData`, the tier must also be at most `#TormentTierData` |
| Body | `<tier>` |
| Result | SS 501 `SEND_HARDMODE_SET_RESULT`; a locked tier comes back as a FAIL from the server |
| Problems | `BAD_ARGS`: `the tier must be an integer from 1 (Normal)`; `the tier is above the top of the ladder (<top>)`. `NOT_SENT`: service raised, or queue failure |
| Notes | The bound applies on both paths. The service itself clamps the tier to 1..max, so it never sends an out-of-range tier. The name `SetTormentTier` belongs to another action (Dungeon Finder). The Soul Ash gate is checked by the server on every switch |

## Soul anchor

### AnchorSoul

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.AnchorSoul(release)` |
| CS | 1280 `REQUEST_SOUL_ANCHOR` |
| Service | `Contracts.Anchor` |
| Arguments | `release`: `nil` or `false` = anchor the soul here (paid); `true` = release the anchor. Any other type is refused |
| Body | `clear` when `release` is true, empty otherwise (queue path) |
| Result | SS 1237 `SEND_CONTRACTS`: the server answers with a fresh push |
| Problems | `BAD_ARGS`: `release must be true (release the anchor) or false/nil (anchor here)`. `REFUSED` (service path, from `guard`): `ProjectEbonhold cannot send to the server (no sendToServer): Contracts.Anchor would do nothing`; `the soul is not anchored here: nothing to release`; `the soul is already anchored here: pass release = true to release it`. `NOT_SENT`: service raised, or queue failure |
| Notes | The service ignores its argument and decides by PE's own `anchorState` (`clear` when it is 1, empty otherwise), so the `guard` refuses a `release` that contradicts that state. Anchoring while `anchorState` is 2 is allowed (it moves the anchor). On the queue path there is no guard: the argument alone decides the body, and the server arbitrates |

## Reaper

### RequestReaperState

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RequestReaperState()` |
| CS | 1235 `REQUEST_REAPER_STATE` |
| Service | `Reaper.Request` |
| Arguments | none |
| Body | empty |
| Result | SS 1235 `SEND_REAPER_STATE` |
| Problems | `NOT_SENT`: service raised, or queue failure |
| Notes | none |

### SummonReaper

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.SummonReaper()` |
| CS | 1236 `REQUEST_SUMMON_REAPER` |
| Service | `Reaper.Summon` |
| Arguments | none |
| Body | empty |
| Result | no dedicated reply; the Reaper's state arrives on SS 1235 |
| Problems | `REFUSED` (service path, from `guard`, reading `ProjectEbonhold.Reaper`): `the Eye of the Reaper is not held` (`hasEye` false); `the Reaper already walks this layer` (`reaperAlive` true). `NOT_SENT`: service raised, or queue failure |
| Notes | Irreversible: it breaks the Eye held in the bags. The service never returns `false` and prints a chat line when it refuses, so the `guard` refuses first and gives a clean reason. On the queue path no guard runs and the server decides; the Eye, an open sky and a living player are checked by the server |

## Overflow health

### RequestOverflowHealth

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RequestOverflowHealth(guid)` |
| CS | 1310 `REQUEST_OVERFLOW_HEALTH` |
| Service | none (queue only): `OverflowHealth:Request` is a method of a table shared by the addon, not a public service of PE |
| Arguments | `guid`: a hexadecimal string, with or without a `0x` / `0X` prefix (`^[0-9A-Fa-f]+$` or `^0[xX][0-9A-Fa-f]+$`); at least one digit. Not a string, empty, or `0x` alone: refused |
| Body | the guid in upper case without the `0X` prefix |
| Result | SS 950 `SEND_RAID_BOSS_OVERFLOW_HEALTH` ([decoders-run](decoders-run.md#ss-950)) |
| Problems | `BAD_ARGS`: `the guid must be a hexadecimal string`. `NOT_SENT`: queue failure |
| Notes | PE asks only for a non-player unit whose `UnitHealthMax` is at least 2 000 000 000, and waits 10 s before asking again for the same unit; outside instances an answer is kept 120 s. The action applies none of these limits |

## Prestige

### RequestPrestigeData

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RequestPrestigeData()` |
| CS | 1200 `REQUEST_PRESTIGE_DATA` |
| Service | `PrestigeService.RequestPrestigeData` |
| Arguments | none |
| Body | empty |
| Result | SS 1200 `SEND_PRESTIGE_DATA` |
| Problems | `NOT_SENT`: service raised, or queue failure |
| Notes | none |

### DoPrestige

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.DoPrestige()` |
| CS | 1201 `REQUEST_DO_PRESTIGE` |
| Service | `PrestigeService.DoPrestige` |
| Arguments | none |
| Body | empty |
| Result | SS 1201 `SEND_PRESTIGE_RESULT`: body `OK,<totalPrestiges>` or `FAIL,<reason>` |
| Problems | `NOT_SENT`: service raised, or queue failure. No `guard`: no `REFUSED` |
| Notes | Irreversible, and EbonAPI asks for no confirmation: do it in your own interface. The server rechecks the threshold, combat and death |

## Echo unlearn

### UnlearnEcho

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.UnlearnEcho(spellId)` |
| CS | 315 `REQUEST_UNLEARN_SPELL_ECHOES` |
| Service | `SpellUnlearnService.RequestUnlearn` |
| Arguments | `spellId`: integer above 0 |
| Body | `<spellId>` |
| Result | none defined: SS 515 `SEND_UNLEARN_SPELL_RESULT` exists in the opcode table, but PE's client has no handler for it and EbonAPI no decoder |
| Problems | `BAD_ARGS`: `the spell id must be a positive integer`. `NOT_SENT`: service raised, or queue failure. The service returns nothing: no `REFUSED` |
| Notes | The service has no guard; PE's confirmation lives in its popup, not in the service, so EbonAPI asks for none. `sent = true` even when nothing happens |

## Loot cards

After a drop, the server can offer up to 3 cards and you pick one. These three actions are the client side of that offer. A card is called by its rank: 0, 1 or 2, from left to right.

### PickLootCard

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.PickLootCard(index)` |
| CS | 1246 `REQUEST_LOOT_CARDS_PICK` |
| Service | none (queue only) |
| Arguments | `index`: the rank of the card, an integer from 0 to 2 |
| Body | `<index>`, for example `1` for the middle card |
| Result | the server answers with a body starting with `OK\|<entry>` (the item you took). If more offers wait, ask for the next one with `RequestLootCardsOffer` |
| Problems | `BAD_ARGS`: `the card rank must be an integer from 0 to 2` (for example `PickLootCard(3)` or `PickLootCard("1")`). `NOT_SENT`: queue failure |
| Notes | The rank starts at 0, not at 1: the first card is `0`. EbonAPI does not check that an offer is open, the server decides. Written in `Server/Actions/LootCards.lua:9` |

### RequestLootCardsOffer

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.RequestLootCardsOffer()` |
| CS | 1247 `REQUEST_LOOT_CARDS_OFFER` |
| Service | none (queue only) |
| Arguments | none |
| Body | empty |
| Result | SS 1248 `SEND_LOOT_CARDS_OFFER`. The body looks like `OFFER\|<cards>\|<n>\|<waiting>`: cards are joined by `;`, and `<waiting>` is the number of offers still waiting. `EbonAPI.LootCards.Parse(body)` turns it into `{ cards = { { entry, item, count } ... }, waiting }` (at most 3 cards) |
| Problems | `NOT_SENT`: queue failure |
| Notes | Use it to get the next offer after a pick, or to ask again for the current one. Written in `Server/Actions/LootCards.lua:21` |

### SetLootCardsMode

| Field | Value |
| --- | --- |
| Call | `EbonAPI.Actions.SetLootCardsMode(mode)` |
| CS | 1249 `REQUEST_LOOT_CARDS_MODE` |
| Service | none (queue only) |
| Arguments | `mode`: an integer from 0 to 2 |
| Body | `<mode>` |
| Result | no dedicated reply |
| Problems | `BAD_ARGS`: `the mode must be an integer from 0 to 2` (for example `SetLootCardsMode(5)`). `NOT_SENT`: queue failure |
| Notes | EbonAPI itself sends mode `0` when you turn on "Automatic: lower pieces are sold" (`EbonAPI.LootCards.SetSellLower(true)`, `Server/LootCards.lua:81`). What the modes 1 and 2 do is decided by the server and is not confirmed here. Written in `Server/Actions/LootCards.lua:25` |
