# Actions: collections, toolbelt and more

The reference for the 38 actions of `EbonAPI.Actions` that cover the **collections** (transmog, illusions, outfits, form look, creature cache), the **toolbelt**, the **void storage**, the **shop**, the **extraction** of affixes (and the legendary upgrade) and the **experience aura**. Back to [Actions](actions.md); how to use an action is in the [actions guide](../guides/actions.md).

All paths below are relative to `Interface/AddOns/EbonAPI/`; the lines of ProjectEbonhold (PE) are in `Interface/AddOns/ProjectEbonhold/`.

## How every entry reads

- An action is `EbonAPI.Actions.<Name>(args...)`. It never raises and returns `{ sent = bool, problem = Problem|nil, via = "service"|"queue"|nil }`. `sent` means "handed to PE or to the queue", not "accepted by the server".
- **Service** is the public service of PE the action calls first (`ProjectEbonhold.<Owner>.<Function>`). When the service exists, PE sends the message itself (`via = "service"`). When it is absent, or when the action is **queue only**, the body below goes through EbonAPI's queue (`via = "queue"`), never through `SendToServer`.
- The arguments are checked first. A refused argument gives `ACTION.BAD_ARGS` with the reason, before any call.
- **Refusals.** `ACTION.BAD_ARGS`: the check refused an argument, or the body could not be built. `ACTION.NOT_SENT`: unknown opcode, the send raised (a body that needs more than 4095 chunks is refused), the queue refused the message ("the queue refused the message"), or the PE service raised. `ACTION.REFUSED`: the PE service returned `false`, or a guard refused before the call (fact `service`, fact `reason`). A queue-only action can never be `REFUSED`. A body longer than 240 bytes is not refused: the queue path cuts it into chunks.
- The **Reply** line names the server message that normally answers and the decoder to subscribe to with `api:SubscribeServer(opcode, fn)`. Nothing is waited for: an action sends and returns.
- Numbers are Lua numbers; "integer" means a number without fraction (`NaN` and decimals are refused).

## Summary

| Action | CS | Service |
| --- | --- | --- |
| [RequestCollections](#requestcollections) | 1100 `REQUEST_COLLECTIONS` | queue only |
| [ApplyTransmog](#applytransmog) | 1112 `REQUEST_APPLY_TRANSMOG` | queue only |
| [ClearTransmog](#cleartransmog) | 1113 `REQUEST_CLEAR_TRANSMOG` | queue only |
| [ApplyIllusion](#applyillusion) | 1114 `REQUEST_APPLY_ILLUSION` | queue only |
| [UnlockAppearance](#unlockappearance) | 1116 `REQUEST_UNLOCK_APPEARANCE` | queue only |
| [SetFormLook](#setformlook) | 1115 `REQUEST_FORM_LOOK_SET` | queue only |
| [SaveOutfit](#saveoutfit) | 1121 `REQUEST_OUTFIT_SAVE` | queue only |
| [RenameOutfit](#renameoutfit) | 1122 `REQUEST_OUTFIT_RENAME` | queue only |
| [DeleteOutfit](#deleteoutfit) | 1123 `REQUEST_OUTFIT_DELETE` | queue only |
| [ApplyOutfit](#applyoutfit) | 1124 `REQUEST_OUTFIT_APPLY` | queue only |
| [RequestCreatureCache](#requestcreaturecache) | 1130 `REQUEST_CREATURE_CACHE` | queue only |
| [RequestToolbeltState](#requesttoolbeltstate) | 1270 `REQUEST_TOOLBELT_STATE` | `ToolbeltService.Request` |
| [OpenToolbeltBank](#opentoolbeltbank) | 1271 `REQUEST_TOOLBELT_OPEN_BANK` | `ToolbeltService.OpenBank` |
| [SellToolbeltItems](#selltoolbeltitems) | 1272 `REQUEST_TOOLBELT_SELL` | `ToolbeltService.Sell` |
| [RepairToolbelt](#repairtoolbelt) | 1273 `REQUEST_TOOLBELT_REPAIR` | `ToolbeltService.Repair` |
| [OpenToolbeltMail](#opentoolbeltmail) | 1274 `REQUEST_TOOLBELT_OPEN_MAIL` | `ToolbeltService.OpenMailbox` |
| [SetToolbeltLoot](#settoolbeltloot) | 1275 `REQUEST_TOOLBELT_LOOT_SET` | `ToolbeltService.SetLoot` |
| [SetWaystone](#setwaystone) | 1276 `REQUEST_WAYSTONE_SET` | `ToolbeltService.SetWaystone` |
| [OpenToolbeltAuction](#opentoolbeltauction) | 1278 `REQUEST_TOOLBELT_OPEN_AUCTION` | `ToolbeltService.OpenAuctionHouse` |
| [OpenToolbeltGuildBank](#opentoolbeltguildbank) | 1279 `REQUEST_TOOLBELT_GUILD_BANK` | `ToolbeltService.OpenGuildBank` |
| [PlaceToolbeltForge](#placetoolbeltforge) | 1281 `REQUEST_TOOLBELT_FORGE` | `ToolbeltService.PlaceForge` |
| [OpenToolbeltMerchant](#opentoolbeltmerchant) | 1282 `REQUEST_TOOLBELT_OPEN_MERCHANT` | `ToolbeltService.OpenMerchant` |
| [SellToolbeltList](#selltoolbeltlist) | 1272 `REQUEST_TOOLBELT_SELL` | queue only |
| [SetToolbeltAutomation](#settoolbeltautomation) | none (no CS) | `OptionsService.SetSetting` |
| [SetVoidStorageTab](#setvoidstoragetab) | 50 `REQUEST_SET_USING_VOID_STORAGE` | queue only |
| [RetrieveVoidItem](#retrievevoiditem) | 51 `REQUEST_RETRIEVE_VOID_STORAGE_ITEM` | queue only |
| [RequestVoidTab](#requestvoidtab) | 52 `REQUEST_RETRIEVE_ITEMS_FROM_TAB` | queue only |
| [PurchaseShopItem](#purchaseshopitem) | 2 `REQUEST_SHOP_PURCHASE` | queue only |
| [RequestShopDp](#requestshopdp) | 3 `REQUEST_ACCOUNT_DP` | queue only |
| [ExtractAffix](#extractaffix) | 310 `REQUEST_AFFIX_EXTRACTION` | queue only |
| [QueryExtractionCost](#queryextractioncost) | 311 `REQUEST_AFFIX_EXTRACTION_INFO` | queue only |
| [ApplyAffix](#applyaffix) | 312 `REQUEST_AFFIX_APPLY` | queue only |
| [ListLearnedAffixes](#listlearnedaffixes) | 313 `REQUEST_LEARNED_AFFIXES` | queue only |
| [QueryApplyCost](#queryapplycost) | 314 `REQUEST_AFFIX_APPLY_INFO` | queue only |
| [QueryLegendaryUpgrade](#querylegendaryupgrade) | 316 `REQUEST_LEGENDARY_UPGRADE_INFO` | queue only |
| [UpgradeLegendary](#upgradelegendary) | 317 `REQUEST_LEGENDARY_UPGRADE` | queue only |
| [RequestXpAuraState](#requestxpaurastate) | 1210 `REQUEST_XP_AURA_BONUS_STATE` | queue only |
| [SetXpAuraBonus](#setxpaurabonus) | 1211 `REQUEST_XP_AURA_BONUS_SET` | queue only |

"Queue only" means PE has no public service for this message: its own code sends it from a local function or a global (`ezCollections`, `VoidStorageService`, `ExtractionService` are globals, not `ProjectEbonhold.<Owner>` tables). The state of PE's own interface is therefore not updated by these actions.

## Collections

The eleven actions of this section are listed here. Slots are the 0-based equipment slots of the server; the code sets no upper bound on a slot.

### RequestCollections

| | |
| --- | --- |
| Call | `RequestCollections(which)` |
| CS, service | 1100 `REQUEST_COLLECTIONS`; queue only |
| Arguments | `which`: `nil`, `""`, `"mounts"`, `"pets"`, `"appearances"` or `"transmog"` (exact lower case). Anything else: `BAD_ARGS` "the scope must be nil, an empty string, mounts, pets, appearances or transmog" |
| Body | `which`, or `""` when `nil` (all the collections) |
| Reply | the collection snapshots, [SS 1100](decoders-world.md#ss-1100) to [SS 1103](decoders-world.md#ss-1103) (mounts, pets, appearances, transmog slots) |
| Problems | `BAD_ARGS` (scope), `NOT_SENT` |
| Trap | PE's `RequestCollections` is a method of the global `ezCollections`, not a service: the action always uses the queue. |

### ApplyTransmog

| | |
| --- | --- |
| Call | `ApplyTransmog(entries)` |
| CS, service | 1112 `REQUEST_APPLY_TRANSMOG`; queue only |
| Arguments | `entries`: a non empty list of tables `{ slot, item }`. `slot`: integer of 0 or more; `item`: integer of 0 or more (`0` = hide the slot). Each failure names the entry: "entry N must be a table", "entry N: the slot must be an integer of 0 or more", "entry N: item must be an integer of 0 or more"; an empty or non-table list: "the list must hold at least one entry" |
| Body | `slot:item slot:item ...` (pairs joined by one space, in list order) |
| Reply | [SS 1107](decoders-world.md#ss-1107) `SEND_TRANSMOG_SLOT_UPDATE` per slot and [SS 1103](decoders-world.md#ss-1103) `SEND_TRANSMOG_SLOTS` |
| Problems | `BAD_ARGS`, `NOT_SENT` |
| Trap | PE sends a staged removal as a separate CS 1113 per slot and only applies owned appearances; the action sends exactly the pairs it is given, in one message. |

### ClearTransmog

| | |
| --- | --- |
| Call | `ClearTransmog(slot)` |
| CS, service | 1113 `REQUEST_CLEAR_TRANSMOG`; queue only |
| Arguments | `slot`: `nil` (all slots) or an integer of 0 or more. Otherwise `BAD_ARGS` "the slot must be an integer of 0 or more" |
| Body | `""` when `slot` is `nil`, else the slot as text |
| Reply | [SS 1107](decoders-world.md#ss-1107) per cleared slot (`item` -1 = back to the equipped item) or [SS 1103](decoders-world.md#ss-1103) |
| Problems | `BAD_ARGS`, `NOT_SENT` |
| Trap | PE sends one CS per slot; `nil` here asks the server to clear every slot in one message. |

### ApplyIllusion

| | |
| --- | --- |
| Call | `ApplyIllusion(entries)` |
| CS, service | 1114 `REQUEST_APPLY_ILLUSION`; queue only |
| Arguments | `entries`: a non empty list of tables `{ slot, enchant }`. `slot`: integer of 0 or more; `enchant`: integer of 0 or more (`0` = remove the illusion). Messages as for ApplyTransmog, with "enchant id must be an integer of 0 or more" |
| Body | `slot:enchant slot:enchant ...` (one space) |
| Reply | [SS 1107](decoders-world.md#ss-1107) `SEND_TRANSMOG_SLOT_UPDATE` (its `illusion` field) or [SS 1103](decoders-world.md#ss-1103) |
| Problems | `BAD_ARGS`, `NOT_SENT` |

### UnlockAppearance

| | |
| --- | --- |
| Call | `UnlockAppearance(itemId)` |
| CS, service | 1116 `REQUEST_UNLOCK_APPEARANCE`; queue only |
| Arguments | `itemId`: integer above 0, else `BAD_ARGS` "the item id must be a positive integer" |
| Body | `itemId` as text |
| Reply | [SS 1106](decoders-world.md#ss-1106) `SEND_APPEARANCE_LEARNED` when the server accepts (the exact answer is not documented in the code) |
| Problems | `BAD_ARGS`, `NOT_SENT` |

### SetFormLook

| | |
| --- | --- |
| Call | `SetFormLook(hidden)` |
| CS, service | 1115 `REQUEST_FORM_LOOK_SET`; queue only |
| Arguments | `hidden`: a boolean (required). Otherwise `BAD_ARGS` "hidden must be a boolean" |
| Body | `"1"` when `hidden` is `true`, `"0"` when `false` |
| Reply | [SS 1109](decoders-world.md#ss-1109) `SEND_FORM_LOOK_STATE` (sent at login and after every request) |
| Problems | `BAD_ARGS`, `NOT_SENT` |

### SaveOutfit

| | |
| --- | --- |
| Call | `SaveOutfit(id, name, entries)` |
| CS, service | 1121 `REQUEST_OUTFIT_SAVE`; queue only |
| Arguments | `id`: `nil` (new outfit, sent as 255) or an integer from 0 to 255, else "the outfit id must be an integer from 0 to 255". `name`: a non empty string without `\|`, else "the name must be a non empty string" / "the name must not contain a vertical bar". `entries`: `nil` or a list of tables `{ slot, entry }` (`slot` integer of 0 or more; `entry` integer above 0, else "entry N: the entry must be a positive integer"); a non-list: "the entries must be a list" |
| Body | `id\|name\|slot:entry,slot:entry` (id `255` when `nil`; pairs joined by a comma; the last field is empty when `entries` is `nil` or empty) |
| Reply | [SS 1108](decoders-world.md#ss-1108) `SEND_TRANSMOG_OUTFITS` |
| Problems | `BAD_ARGS`, `NOT_SENT` |
| Trap | The name is not truncated. PE falls back to the name "Outfit"; the action requires a name. With a long outfit the body goes in several chunks. |

### RenameOutfit

| | |
| --- | --- |
| Call | `RenameOutfit(id, name)` |
| CS, service | 1122 `REQUEST_OUTFIT_RENAME`; queue only |
| Arguments | `id`: integer from 0 to 255 (required); `name`: non empty string without `\|` (same messages as SaveOutfit) |
| Body | `id\|name` |
| Reply | [SS 1108](decoders-world.md#ss-1108) |
| Problems | `BAD_ARGS`, `NOT_SENT` |

### DeleteOutfit

| | |
| --- | --- |
| Call | `DeleteOutfit(id)` |
| CS, service | 1123 `REQUEST_OUTFIT_DELETE`; queue only |
| Arguments | `id`: integer from 0 to 255 (required) |
| Body | `id` as text |
| Reply | [SS 1108](decoders-world.md#ss-1108) |
| Problems | `BAD_ARGS`, `NOT_SENT` |

### ApplyOutfit

| | |
| --- | --- |
| Call | `ApplyOutfit(id)` |
| CS, service | 1124 `REQUEST_OUTFIT_APPLY`; queue only |
| Arguments | `id`: integer from 0 to 255 (required) |
| Body | `id` as text |
| Reply | [SS 1108](decoders-world.md#ss-1108) (its `activeId`), and the slot updates of [SS 1107](decoders-world.md#ss-1107) |
| Problems | `BAD_ARGS`, `NOT_SENT` |

### RequestCreatureCache

| | |
| --- | --- |
| Call | `RequestCreatureCache(creatureId)` |
| CS, service | 1130 `REQUEST_CREATURE_CACHE`; queue only |
| Arguments | `creatureId`: integer above 0, else "the creature id must be a positive integer" |
| Body | `creatureId` as text |
| Reply | none: the answer is a plain creature-query response absorbed by the game client |
| Problems | `BAD_ARGS`, `NOT_SENT` |
| Trap | PE's function sits on the root table, not on a service, and PE asks only once per creature and per session; the action does not de-duplicate: every call is queued. |

## Toolbelt

The thirteen actions of this section are listed here. Every one except [SetToolbeltAutomation](#settoolbeltautomation) calls `ProjectEbonhold.ToolbeltService.<Function>` when it exists, and queues the body otherwise. The toolbelt state read by the actions below is the last [SS 1270](decoders-systems.md#ss-1270) (`state` mode); the results are [SS 1271](decoders-systems.md#ss-1271) `SEND_TOOLBELT_RESULT`, whose `FAIL` kind carries the reasons `locked`, `dead`, `goldcap`, `invalid`, `empty`, `refused` and `noguild`.

The eight actions without arguments (RequestToolbeltState, OpenToolbeltBank, RepairToolbelt, OpenToolbeltMail, OpenToolbeltAuction, OpenToolbeltGuildBank, PlaceToolbeltForge, OpenToolbeltMerchant) check nothing and send an empty body `""`. They have no guard, so `REFUSED` only comes from a service returning `false`, which none of these PE functions does.

`EbonAPI.Toolbelt.Owned(tool)` reads the `owned` part of the last SS 1270 state. `tool` is `"vendor"`, `"loot"` or `"anvil"`. It returns `true` or `false` for the tool, or `nil` when `tool` is another name, when ProjectEbonhold has no `ToolbeltService`, or while no SS 1270 state has been decoded. It sends nothing.

### RequestToolbeltState

| | |
| --- | --- |
| Call | `RequestToolbeltState()` |
| CS, service | 1270 `REQUEST_TOOLBELT_STATE`; `ToolbeltService.Request` |
| Arguments | none |
| Body | `""` |
| Reply | [SS 1270](decoders-systems.md#ss-1270) `SEND_TOOLBELT_STATE` (`owned`, `loot`, `repairCost`, `waystones`) |
| Problems | `NOT_SENT` |

### OpenToolbeltBank

| | |
| --- | --- |
| Call | `OpenToolbeltBank()` |
| CS, service | 1271 `REQUEST_TOOLBELT_OPEN_BANK`; `ToolbeltService.OpenBank` |
| Arguments | none |
| Body | `""` |
| Reply | the server opens the bank; failures arrive as [SS 1271](decoders-systems.md#ss-1271) `FAIL` |
| Problems | `NOT_SENT` |
| Trap | CS 1271 and SS 1271 share a number but are two different messages (client to server, server to client). |

### SellToolbeltItems

| | |
| --- | --- |
| Call | `SellToolbeltItems(rules)` |
| CS, service | 1272 `REQUEST_TOOLBELT_SELL`; `ToolbeltService.Sell` |
| Arguments | `rules`: optional. With the service, **any** `rules` other than `nil` is refused (see below). The table is still checked first. `rules` must be a table `{ quality, types, all, never, always }`, else "the rules must be a table { quality, types, all, never, always }". `quality`: integer from 0 to 15, a mask of 1 (poor), 2 (common), 4 (uncommon), 8 (rare). `types`: integer mask from 0 to 4294967295 (2 to the power of the item class). `all`: boolean. `never`, `always`: lists of positive integer item ids ("never must be a list of item ids", "never must hold positive integer item ids"; same for `always`). Every field is optional |
| Body | **queue path only.** `q:%d\|t:%d\|all:%d\|never:<ids>\|always:<ids>`: `quality` (0 when absent), `types` (0), `all` (1 or 0), then the ids of `never` and `always` joined by commas, in list order. `rules == nil` (or not a table) gives `""` |
| Reply | [SS 1271](decoders-systems.md#ss-1271) kind `SELL` (`count`, `copper`), or `FAIL` (`goldcap`, `dead`...) |
| Problems | `BAD_ARGS` (rules invalid, checked before the service); `REFUSED` with the service when `rules ~= nil`, reason "ToolbeltService.Sell takes no rules and sells with the ProjectEbonhold options: call it without rules" (guard, even for `{}`); `REFUSED` when the service returns `false`, reason "nothing left to sell, or the items were already sent"; `NOT_SENT` |
| Trap | The service is called with **no argument** and sells by the options of PE (Scrap settings, Alt-click lists); `rules` only shapes the body of the queue path, so the two paths do not sell the same things. PE's `Sell` returns `false` when nothing is left to sell and remembers each item it sent, so calling it twice does not send the same item twice. The body does not come from a server capture. |

### RepairToolbelt

| | |
| --- | --- |
| Call | `RepairToolbelt()` |
| CS, service | 1273 `REQUEST_TOOLBELT_REPAIR`; `ToolbeltService.Repair` |
| Arguments | none |
| Body | `""` |
| Reply | [SS 1271](decoders-systems.md#ss-1271) kind `REPAIR` (`spent`, `remaining`) |
| Problems | `NOT_SENT` |

### OpenToolbeltMail

| | |
| --- | --- |
| Call | `OpenToolbeltMail()` |
| CS, service | 1274 `REQUEST_TOOLBELT_OPEN_MAIL`; `ToolbeltService.OpenMailbox` |
| Arguments | none |
| Body | `""` |
| Reply | the server opens the mailbox; failures arrive as [SS 1271](decoders-systems.md#ss-1271) `FAIL` |
| Problems | `NOT_SENT` |

### SetToolbeltLoot

| | |
| --- | --- |
| Call | `SetToolbeltLoot(fields)` |
| CS, service | 1275 `REQUEST_TOOLBELT_LOOT_SET`; `ToolbeltService.SetLoot(fields)` |
| Arguments | `fields`: a table (required), else "the fields must be a table { on, qualityActions, classMask, destroyClassMask }". The four keys of `LOOT_FIELDS`, all optional when the state is known: `on` boolean ("on must be a boolean"); `qualityActions`: integer from 0 to 4294967295, 4 bits per item quality (quality q in bits 4q to 4q+3), each quality 0 (leave on the corpse), 1 (pick up), 2 (disenchant) or 3 (destroy) ("qualityActions must be an integer from 0 to 4294967295, 4 bits per item quality", "qualityActions: each quality takes 0 (leave), 1 (pick up), 2 (disenchant) or 3 (destroy)"); `classMask` and `destroyClassMask`: integer from 0 to 4294967295 ("<key> must be an integer mask from 0 to 4294967295"). Other keys are ignored |
| Absent fields | **With the service:** an absent field keeps its current value; PE fills it from its own state (`State.loot`, defaults `on = false`, `qualityActions = 286331153` (every quality picked up), `classMask = 4294967295`, `destroyClassMask = 4294967295`). **Without the service (queue):** an absent field is taken from the last SS 1270 (`Decoders.get(1270).loot`); if no SS 1270 has been decoded, **all four** fields are required and the first missing one gives `BAD_ARGS` "<key> is required: ProjectEbonhold keeps the other settings, but its toolbelt state is not known yet (no SS 1270 received)" |
| Body | **queue path.** `on:%d\|qa:%.0f\|t:%.0f\|dt:%.0f`: `on` as 1 or 0, then `qualityActions`, `classMask`, `destroyClassMask` (written with `%.0f`, so a mask at or above 2^31 is sent whole) |
| Reply | the full state: [SS 1270](decoders-systems.md#ss-1270) (`loot` table) |
| Problems | `BAD_ARGS`, `NOT_SENT`; `REFUSED` never (no guard; PE's `SetLoot` returns nothing) |
| Trap | `fields` is passed to PE as given, so a `false` for `on` is kept (PE tests `== nil`), whereas a field of 0 is a real 0. Server rule (ProjectEbonhold, `ToolbeltMgr::DecideLootAction`): the quality actions apply to weapons and armor; other item types follow their `classMask` bit, except Poor items, which follow the Poor action. Destroy still applies to types left out of `classMask`. Disenchant needs Enchanting; an upgrade, or an item that cannot be disenchanted, goes to the bags. |

### SetWaystone

| | |
| --- | --- |
| Call | `SetWaystone(slot, checkpointId)` |
| CS, service | 1276 `REQUEST_WAYSTONE_SET`; `ToolbeltService.SetWaystone(slot, checkpointId)` |
| Arguments | `slot`: integer of 0 or more, else "the slot must be a non-negative integer". `checkpointId`: `nil` (sent as 0) or an integer of 0 or more, else "the checkpoint id must be a non-negative integer (0 clears the slot)". `0` clears the slot. No upper bound on the slot |
| Body | `slot:checkpointId` (`%d:%d`) |
| Reply | [SS 1270](decoders-systems.md#ss-1270) (`waystones`); refusals as [SS 1271](decoders-systems.md#ss-1271) `FAIL` (`WAYSTONE,locked` = waystone not discovered, `invalid` = invalid slot) |
| Problems | `BAD_ARGS`, `NOT_SENT` |

### OpenToolbeltAuction

| | |
| --- | --- |
| Call | `OpenToolbeltAuction()` |
| CS, service | 1278 `REQUEST_TOOLBELT_OPEN_AUCTION`; `ToolbeltService.OpenAuctionHouse` |
| Arguments | none |
| Body | `""` |
| Reply | the server opens the auction house; failures arrive as [SS 1271](decoders-systems.md#ss-1271) `FAIL` |
| Problems | `NOT_SENT` |

### OpenToolbeltGuildBank

| | |
| --- | --- |
| Call | `OpenToolbeltGuildBank()` |
| CS, service | 1279 `REQUEST_TOOLBELT_GUILD_BANK`; `ToolbeltService.OpenGuildBank` |
| Arguments | none |
| Body | `""` |
| Reply | the server pushes the bank contents, then answers [SS 1271](decoders-systems.md#ss-1271) kind `GBANK` (PE shows the guild bank frame then); `FAIL,noguild` without a guild |
| Problems | `NOT_SENT` |
| Trap | PE opens the frame only on the `GBANK` reply, not on the send. |

### PlaceToolbeltForge

| | |
| --- | --- |
| Call | `PlaceToolbeltForge()` |
| CS, service | 1281 `REQUEST_TOOLBELT_FORGE`; `ToolbeltService.PlaceForge` |
| Arguments | none |
| Body | `""` |
| Reply | [SS 1271](decoders-systems.md#ss-1271) kind `FORGE` (`seconds`) |
| Problems | `NOT_SENT` |

### OpenToolbeltMerchant

| | |
| --- | --- |
| Call | `OpenToolbeltMerchant()` |
| CS, service | 1282 `REQUEST_TOOLBELT_OPEN_MERCHANT`; `ToolbeltService.OpenMerchant` |
| Arguments | none |
| Body | `""` |
| Reply | the server opens the merchant; failures arrive as [SS 1271](decoders-systems.md#ss-1271) `FAIL` |
| Problems | `NOT_SENT` |

### SellToolbeltList

| | |
| --- | --- |
| Call | `SellToolbeltList(itemIDs)` |
| CS, service | 1272 `REQUEST_TOOLBELT_SELL`; queue only (no service) |
| Arguments | `itemIDs`: a non-empty list of positive integer item ids, else "the item ids must be a non-empty list of positive integers" (an id that is not a positive integer gives "the item ids must hold positive integer item ids") |
| Body | `q:0\|t:0\|all:0\|never:\|always:<ids>`: your ids without duplicates, sorted from low to high, joined by commas. Example: `{ 6948, 2589, 6948 }` sends `q:0\|t:0\|all:0\|never:\|always:2589,6948` |
| Reply | [SS 1271](decoders-systems.md#ss-1271) kind `SELL` (`count`, `copper`), or `FAIL` (`goldcap`, `dead`...) |
| Problems | `BAD_ARGS`, `NOT_SENT`; `REFUSED` never (queue only) |
| Trap | It sends CS 1272 like [SellToolbeltItems](#selltoolbeltitems), but it always goes through the queue and sells exactly the ids you give, not the ProjectEbonhold options. |

### SetToolbeltAutomation

| | |
| --- | --- |
| Call | `SetToolbeltAutomation(fields)` |
| CS, service | none: it sends no message. It writes the ProjectEbonhold options `vendorAutoSell` and `vendorAutoRepair` through `OptionsService.SetSetting` |
| Arguments | `fields`: a table `{ sell = bool, repair = bool }`. Give `sell`, `repair` or both. An absent field is left as it is. Refused: `fields` not a table ("the fields must be a table { sell, repair }"), `sell` or `repair` not a boolean ("sell must be a boolean", "repair must be a boolean"), neither given ("sell or repair is required") |
| Body | none |
| Reply | none. A success is `{ sent = true, via = "service" }` |
| Problems | `BAD_ARGS`; `NOT_SENT` when ProjectEbonhold is not loaded or has no options service, or when `SetSetting` raises |
| Example | `EbonAPI.Actions.SetToolbeltAutomation({ sell = true, repair = false })` turns automatic selling on and automatic repair off |

## Void storage

The three actions are listed here. All are queue only (`VoidStorageService` is a global of PE) and none touches PE's local state (`currentOpenTab`, `loadedTabs`, the displayed items, the bag-space check).

### SetVoidStorageTab

| | |
| --- | --- |
| Call | `SetVoidStorageTab(tabIndex)` |
| CS, service | 50 `REQUEST_SET_USING_VOID_STORAGE`; queue only |
| Arguments | `tabIndex`: integer of 0 or more, else "the tab index must be a non-negative integer (0 closes the storage)" |
| Body | `tabIndex` as text (PE passes the number itself) |
| Reply | [SS 100](decoders-run.md#ss-100) `SEND_CONTENT_VOID_STORAGE` |
| Problems | `BAD_ARGS`, `NOT_SENT` |

### RetrieveVoidItem

| | |
| --- | --- |
| Call | `RetrieveVoidItem(slotIndex)` |
| CS, service | 51 `REQUEST_RETRIEVE_VOID_STORAGE_ITEM`; queue only |
| Arguments | `slotIndex`: integer of 1 or more, else "the slot index must be a positive integer" |
| Body | `slotIndex` as text |
| Reply | [SS 100](decoders-run.md#ss-100) |
| Problems | `BAD_ARGS`, `NOT_SENT` |
| Trap | PE first checks for bag space and removes the item from its display; the action does neither. The lower bound 1 is the action's own. |

### RequestVoidTab

| | |
| --- | --- |
| Call | `RequestVoidTab(tabIndex)` |
| CS, service | 52 `REQUEST_RETRIEVE_ITEMS_FROM_TAB`; queue only |
| Arguments | `tabIndex`: integer of 1 or more, else "the tab index must be a positive integer" |
| Body | `tabIndex` as text |
| Reply | [SS 100](decoders-run.md#ss-100) (the content of the tab) |
| Problems | `BAD_ARGS`, `NOT_SENT` |
| Trap | PE does not ask a tab twice; the action asks every time. |

## Shop

The two actions are listed here and are queue only.

### PurchaseShopItem

| | |
| --- | --- |
| Call | `PurchaseShopItem(itemId)` |
| CS, service | 2 `REQUEST_SHOP_PURCHASE`; queue only |
| Arguments | `itemId`: integer above 0 (the id of a shop entry), else "the shop entry id must be a positive integer" |
| Body | `itemId` as text |
| Reply | none identified in the client; the balance is read again with [SS 2](decoders-run.md#ss-2) (RequestShopDp) |
| Problems | `BAD_ARGS`, `NOT_SENT` |
| Trap | **A real purchase of Donation Points.** EbonAPI adds no guard (no balance check, no confirmation): the caller must ask the player first. |

### RequestShopDp

| | |
| --- | --- |
| Call | `RequestShopDp()` |
| CS, service | 3 `REQUEST_ACCOUNT_DP`; queue only |
| Arguments | none |
| Body | `""` |
| Reply | [SS 2](decoders-run.md#ss-2) `SEND_ACCOUNT_DP` (`balance`) |
| Problems | `NOT_SENT` |

## Extraction and legendary upgrade

The seven actions are queue only. `bag` and `slot` are **server positions** (TrinityCore `GetItemByPos`), not client bag numbers: PE converts them (backpack: bag 255, slot 22 + the client slot; bags 1 to 4: bag 18 + N, slot - 1) and engraves equipped items with bag 255 and slot 0 to 18. The action refuses only negative or fractional values, with no upper bound. The messages: "the bag must be an integer of 0 or more", "the slot must be an integer of 0 or more", "the spell id must be a positive integer".

### ExtractAffix

| | |
| --- | --- |
| Call | `ExtractAffix(bag, slot)` |
| CS, service | 310 `REQUEST_AFFIX_EXTRACTION`; queue only |
| Arguments | `bag`, `slot`: integers of 0 or more |
| Body | `bag,slot` |
| Reply | [SS 510](decoders-systems.md#ss-510) `SEND_AFFIX_EXTRACTION_RESULT` (`ok`, `reason`) |
| Problems | `BAD_ARGS`, `NOT_SENT` |

### QueryExtractionCost

| | |
| --- | --- |
| Call | `QueryExtractionCost(bag, slot)` |
| CS, service | 311 `REQUEST_AFFIX_EXTRACTION_INFO`; queue only |
| Arguments | `bag`, `slot`: integers of 0 or more |
| Body | `bag,slot` |
| Reply | [SS 511](decoders-systems.md#ss-511) `SEND_AFFIX_EXTRACTION_INFO` (`cost`, in copper) |
| Problems | `BAD_ARGS`, `NOT_SENT` |

### ApplyAffix

| | |
| --- | --- |
| Call | `ApplyAffix(spellId, bag, slot)` |
| CS, service | 312 `REQUEST_AFFIX_APPLY`; queue only |
| Arguments | `spellId`: integer above 0 (checked first); `bag`, `slot`: integers of 0 or more |
| Body | `spellId,bag,slot` |
| Reply | [SS 512](decoders-systems.md#ss-512) `SEND_AFFIX_APPLY_RESULT` (`ok`, `reason`, and `pattern = "anvilTooFar"` when the anvil is too far) |
| Problems | `BAD_ARGS`, `NOT_SENT` |
| Trap | The spell id comes first in the body, before the position. |

### ListLearnedAffixes

| | |
| --- | --- |
| Call | `ListLearnedAffixes()` |
| CS, service | 313 `REQUEST_LEARNED_AFFIXES`; queue only |
| Arguments | none |
| Body | `""` |
| Reply | [SS 513](decoders-systems.md#ss-513) `SEND_LEARNED_AFFIXES` |
| Problems | `NOT_SENT` |

### QueryApplyCost

| | |
| --- | --- |
| Call | `QueryApplyCost(spellId)` |
| CS, service | 314 `REQUEST_AFFIX_APPLY_INFO`; queue only |
| Arguments | `spellId`: integer above 0 |
| Body | `spellId` as text |
| Reply | [SS 514](decoders-systems.md#ss-514) `SEND_AFFIX_APPLY_INFO` (`cost`, engraving cost in copper) |
| Problems | `BAD_ARGS`, `NOT_SENT` |

### QueryLegendaryUpgrade

| | |
| --- | --- |
| Call | `QueryLegendaryUpgrade(bag, slot, target)` |
| CS, service | 316 `REQUEST_LEGENDARY_UPGRADE_INFO`; queue only |
| Arguments | `bag`, `slot`: integers of 0 or more. `target`: optional, `nil` (the server picks) or an integer from 1 to 4, else `BAD_ARGS` "the target bracket must be an integer from 1 to 4, or nil for the server's default" |
| Body | `bag,slot`, or `bag,slot,target` when `target` is given |
| Reply | [SS 516](decoders-systems.md#ss-516) `SEND_LEGENDARY_UPGRADE_INFO` (`none = true`, or `tokenId`, `needed`, `held`, `nextEntry`, `label`, `bracket`) |
| Problems | `BAD_ARGS`, `NOT_SENT` |

### UpgradeLegendary

| | |
| --- | --- |
| Call | `UpgradeLegendary(bag, slot, target)` |
| CS, service | 317 `REQUEST_LEGENDARY_UPGRADE`; queue only |
| Arguments | `bag`, `slot`: integers of 0 or more. `target`: optional, `nil` or an integer from 1 to 4 (same message as QueryLegendaryUpgrade) |
| Body | `bag,slot`, or `bag,slot,target` when `target` is given |
| Reply | [SS 517](decoders-systems.md#ss-517) `SEND_LEGENDARY_UPGRADE_RESULT`: `{ ok = true, newEntry }` or `{ ok = false, reason, pattern }` |
| Problems | `BAD_ARGS`, `NOT_SENT` |
| Refusal | The server refuses with `FAIL,<text>`. The text "You need to be close to an Enchanted Anvil." (colour codes ignored) sets `pattern = "anvilTooFar"`: the player stands too far from the anvil. Example: `if not result.ok and result.pattern == "anvilTooFar" then print("Walk to the anvil") end`. Any other text leaves `pattern` empty; read `reason`. |

`EbonAPI.Extraction.PeText(key)` returns the text ProjectEbonhold holds under `key` in its own table `ProjectEbonhold.L`, when that text is a string. Otherwise it returns `key` itself. It raises no error and sends nothing.

## Experience aura

The two actions are listed here and are queue only (PE sends them from a menu entry, not from a service).

### RequestXpAuraState

| | |
| --- | --- |
| Call | `RequestXpAuraState()` |
| CS, service | 1210 `REQUEST_XP_AURA_BONUS_STATE`; queue only |
| Arguments | none |
| Body | `""` |
| Reply | [SS 1210](decoders-world.md#ss-1210) `SEND_XP_AURA_BONUS_STATE` (`bonusesOff`) |
| Problems | `NOT_SENT` |
| Trap | CS 1210 and SS 1210 share a number: two different messages. |

### SetXpAuraBonus

| | |
| --- | --- |
| Call | `SetXpAuraBonus(enabled)` |
| CS, service | 1211 `REQUEST_XP_AURA_BONUS_SET`; queue only |
| Arguments | `enabled`: a boolean (required), else "enabled must be a boolean" |
| Body | `"0"` when `enabled` is `true` (bonuses active), `"1"` when `false` (bonuses switched off) |
| Reply | [SS 1210](decoders-world.md#ss-1210) (sent after every request) |
| Problems | `BAD_ARGS`, `NOT_SENT` |
| Trap | The digit is the opposite of the intuition: `0` means the bonuses are on. Turning them back on resets the contract bonus of the Reaper to zero on the server; PE asks the player to confirm when the Reaper gauge is above 0, the action does not: ask first. |
