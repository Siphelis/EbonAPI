# Actions

The catalogue of the 124 actions of `EbonAPI.Actions`: one call for each client message (CS) of ProjectEbonhold (PE) that an addon may send. This page holds the rules every action shares and the full table; each family page holds the entries (arguments and bounds, body, reply, refusals). How to call an action and read its result is in the [Actions guide](../guides/actions.md).

## How an action works

- An action is `EbonAPI.Actions.<Name>(args...)`. It never raises and returns `{ sent = bool, problem = Problem|nil, via = "service"|"queue"|nil }`. `sent = true` means "handed to PE or to the queue", not "accepted by the server".
- Nothing runs on its own: an action acts only when it is called. There is no timer, no automatic send and nothing queued behind your back.
- A module never builds an opcode or a body: it calls the action, and EbonAPI picks the CS and builds the body.
- `Actions.send(cs, body)` sends any CS, by name or number, through the queue (no service). `Actions.list()` returns the sorted action names, `Actions.cs(name)` the CS name of an action. `Actions.WINDOW` (30) is the number of seconds `CreateWishlist` waits for its answer.

## The path of a call

For every action, in this order:

1. **Check.** `check` validates the arguments. A refusal is `ACTION.BAD_ARGS` and nothing is sent. If `check` itself raises, the reason reads `argument check failed: ...`.
2. **Prepare.** Only `CreateWishlist` has one (it subscribes to SS 541 when you give `onResult`). It fails with `ACTION.NO_DECODER` when no decoder exists for the answer, and with `ACTION.BAD_ARGS` if it raises.
3. **Service of PE first.** If the action names a public PE service and PE exposes it, the action calls it (`via = "service"`). PE builds its own body and sends it, once per call, with its own guards. Before the call, a `guard` (a refusal known in advance) can give `ACTION.REFUSED`. An action with no service can also be refused up front by its `why` helper (same code, no `service` fact). If the service raises, the result is `ACTION.NOT_SENT` (`ProjectEbonhold raised: ...`). If it returns `false`, the result is `ACTION.REFUSED`, with the reason given by the action's `why` helper, else `ProjectEbonhold refused the request`. A service that returns nothing counts as accepted.
4. **Otherwise the queue of EbonAPI.** When the action has no service, or PE does not expose it, the body is built (an error in it is `ACTION.BAD_ARGS`, `body not built: ...`) and sent through the paced queue of EbonAPI (`via = "queue"`).
5. **Never `SendToServer` directly.** No action sends a message straight to the server.

Long bodies: a payload of up to 240 bytes (opcode, tab, body) goes as one message. A longer body is cut into slices of 180 bytes, sent through the queue in order. The only refusal is a body that needs more than 4095 slices (737,100 bytes): `ACTION.NOT_SENT`. See [Limits](limits.md).

## Problem codes

All codes are raised through `Problems`, with the fact `action` set to the action name (or `send` for `Actions.send`).

| Code | Class | Raised when |
| --- | --- | --- |
| `ACTION.BAD_ARGS` | `echec` | `check` refused an argument (fact `reason`); `check` raised; the body could not be built; `prepare` raised |
| `ACTION.REFUSED` | `refus` | a `guard` returned a reason, or the service returned `false` (facts `service`, `reason`); or the `why` helper of an action without service refused (fact `reason` only) |
| `ACTION.NOT_SENT` | `echec` | the service raised; the opcode is unknown; the send raised (a body over 4095 slices); or the queue refused the message |
| `ACTION.NO_DECODER` | `echec` | `CreateWishlist` was given `onResult` but no decoder exists for SS 541 (fact `reason`) |

The player texts are `PROBLEM_ACTION_BAD_ARGS`, `PROBLEM_ACTION_REFUSED`, `PROBLEM_ACTION_NOT_SENT` and `PROBLEM_ACTION_NO_DECODER`; see [Errors](errors.md).

## All 124 actions

Each action links to its entry. The CS number is the one of [Opcodes](opcodes.md). "Queue only" means PE has no public service for this CS, so the action always uses the queue.


### Echoes, wishlists and loadouts (29)

Page: [actions-echoes.md](actions-echoes.md)

| Action | CS | PE service |
| --- | --- | --- |
| [RerollEchoes](actions-echoes.md#rerollechoes) | 27 `REQUEST_REROLL` | `PerkService.RequestReroll` |
| [LockEcho](actions-echoes.md#lockecho) | 30 `REQUEST_LOCK_PERK` | `PerkService.LockPerk` |
| [UnlockEcho](actions-echoes.md#unlockecho) | 31 `REQUEST_UNLOCK_PERK` | `PerkService.UnlockPerk` |
| [BanishEcho](actions-echoes.md#banishecho) | 203 `REQUEST_BANISH_PERK` | `PerkService.BanishPerk` |
| [FreezeEcho](actions-echoes.md#freezeecho) | 207 `REQUEST_FREEZE_PERK` | `PerkService.FreezePerk` |
| [CreateWishlist](actions-echoes.md#createwishlist) | 346 `REQUEST_PERK_LOADOUT_UPLOAD` | `PerkService.UploadServerBuildSlot` |
| [ToggleTome](actions-echoes.md#toggletome) | 347 `REQUEST_TOME_TOGGLE` | `PerkService.ToggleTomeEcho` |
| [DrawMemory](actions-echoes.md#drawmemory) | 349 `REQUEST_PERK_MEMORY_DRAW` | queue only |
| [RerollWithOrb](actions-echoes.md#rerollwithorb) | 1222 `REQUEST_ORB_REROLL` | `OrbService.RerollOffer` |
| [RequestEchoChoice](actions-echoes.md#requestechochoice) | 16 `REQUEST_PLAYER_PERK_CHOICE` | `PerkService.RequestChoice` |
| [SelectEcho](actions-echoes.md#selectecho) | 17 `REQUEST_PLAYER_PERK_SELECTION` | `PerkService.SelectPerk` |
| [RequestGrantedEchoes](actions-echoes.md#requestgrantedechoes) | 18 `REQUEST_PLAYER_GRANTED_PERKS` | `PerkService.RequestGrantedPerks` |
| [AddEchoStack](actions-echoes.md#addechostack) | 204 `REQUEST_DEV_ADD_PERK_STACK` | queue only |
| [RemoveEchoStack](actions-echoes.md#removeechostack) | 205 `REQUEST_DEV_REMOVE_PERK_STACK` | queue only |
| [RequestOrbCharges](actions-echoes.md#requestorbcharges) | 1220 `REQUEST_ORB_CHARGES` | `OrbService.RequestCharges` |
| [SpendOrbs](actions-echoes.md#spendorbs) | 1221 `REQUEST_ORB_CONSUME` | queue only |
| [UpgradeEcho](actions-echoes.md#upgradeecho) | 1223 `REQUEST_ORB_UPGRADE` | `OrbService.ConfirmUpgrade` |
| [RequestEchoDiscovery](actions-echoes.md#requestechodiscovery) | 330 `REQUEST_ECHO_DISCOVERY` | `PerkService.RequestEchoDiscovery` |
| [RequestSharedLoadouts](actions-echoes.md#requestsharedloadouts) | 331 `REQUEST_ECHO_LOADOUTS_SHARED` | `PerkService.RequestSharedEchoLoadouts` |
| [PublishEchoLoadout](actions-echoes.md#publishecholoadout) | 332 `REQUEST_ECHO_LOADOUT_PUBLISH` | `PerkService.PublishEchoLoadout` |
| [UnpublishEchoLoadout](actions-echoes.md#unpublishecholoadout) | 333 `REQUEST_ECHO_LOADOUT_UNPUBLISH` | `PerkService.UnpublishEchoLoadout` |
| [RenamePerkLoadout](actions-echoes.md#renameperkloadout) | 342 `REQUEST_PERK_LOADOUT_RENAME` | `PerkService.RenameServerBuildSlot` |
| [DeletePerkLoadout](actions-echoes.md#deleteperkloadout) | 343 `REQUEST_PERK_LOADOUT_DELETE` | `PerkService.DeleteServerBuildSlot` |
| [ActivatePerkLoadout](actions-echoes.md#activateperkloadout) | 344 `REQUEST_PERK_LOADOUT_ACTIVATE` | `PerkService.ActivateServerBuildSlot` |
| [UnlockPerkLoadoutSlot](actions-echoes.md#unlockperkloadoutslot) | 345 `REQUEST_PERK_LOADOUT_UNLOCK` | `PerkService.UnlockServerBuildSlot` |
| [SetHiddenVisuals](actions-echoes.md#sethiddenvisuals) | 350 `REQUEST_HIDDEN_VISUALS_SET` | queue only |
| [RequestPerkLoadouts](actions-echoes.md#requestperkloadouts) | 340 `REQUEST_PERK_LOADOUTS` | `PerkService.RequestServerBuildSlots` |
| [RequestSkillLoadouts](actions-echoes.md#requestskillloadouts) | 5 `REQUEST_LOADOUTS` | queue only |
| [CreateSkillLoadout](actions-echoes.md#createskillloadout) | 7 `REQUEST_CREATE_LOADOUT` | queue only |
| [UpdateSkillLoadout](actions-echoes.md#updateskillloadout) | 28 `REQUEST_LOADOUT_UPDATE` | queue only |

### Collections, toolbelt and more (38)

Page: [actions-collections.md](actions-collections.md)

| Action | CS | PE service |
| --- | --- | --- |
| [RequestCollections](actions-collections.md#requestcollections) | 1100 `REQUEST_COLLECTIONS` | queue only |
| [ApplyTransmog](actions-collections.md#applytransmog) | 1112 `REQUEST_APPLY_TRANSMOG` | queue only |
| [ClearTransmog](actions-collections.md#cleartransmog) | 1113 `REQUEST_CLEAR_TRANSMOG` | queue only |
| [ApplyIllusion](actions-collections.md#applyillusion) | 1114 `REQUEST_APPLY_ILLUSION` | queue only |
| [UnlockAppearance](actions-collections.md#unlockappearance) | 1116 `REQUEST_UNLOCK_APPEARANCE` | queue only |
| [SetFormLook](actions-collections.md#setformlook) | 1115 `REQUEST_FORM_LOOK_SET` | queue only |
| [SaveOutfit](actions-collections.md#saveoutfit) | 1121 `REQUEST_OUTFIT_SAVE` | queue only |
| [RenameOutfit](actions-collections.md#renameoutfit) | 1122 `REQUEST_OUTFIT_RENAME` | queue only |
| [DeleteOutfit](actions-collections.md#deleteoutfit) | 1123 `REQUEST_OUTFIT_DELETE` | queue only |
| [ApplyOutfit](actions-collections.md#applyoutfit) | 1124 `REQUEST_OUTFIT_APPLY` | queue only |
| [RequestCreatureCache](actions-collections.md#requestcreaturecache) | 1130 `REQUEST_CREATURE_CACHE` | queue only |
| [RequestToolbeltState](actions-collections.md#requesttoolbeltstate) | 1270 `REQUEST_TOOLBELT_STATE` | `ToolbeltService.Request` |
| [OpenToolbeltBank](actions-collections.md#opentoolbeltbank) | 1271 `REQUEST_TOOLBELT_OPEN_BANK` | `ToolbeltService.OpenBank` |
| [SellToolbeltItems](actions-collections.md#selltoolbeltitems) | 1272 `REQUEST_TOOLBELT_SELL` | `ToolbeltService.Sell` |
| [RepairToolbelt](actions-collections.md#repairtoolbelt) | 1273 `REQUEST_TOOLBELT_REPAIR` | `ToolbeltService.Repair` |
| [OpenToolbeltMail](actions-collections.md#opentoolbeltmail) | 1274 `REQUEST_TOOLBELT_OPEN_MAIL` | `ToolbeltService.OpenMailbox` |
| [SetToolbeltLoot](actions-collections.md#settoolbeltloot) | 1275 `REQUEST_TOOLBELT_LOOT_SET` | `ToolbeltService.SetLoot` |
| [SetWaystone](actions-collections.md#setwaystone) | 1276 `REQUEST_WAYSTONE_SET` | `ToolbeltService.SetWaystone` |
| [OpenToolbeltAuction](actions-collections.md#opentoolbeltauction) | 1278 `REQUEST_TOOLBELT_OPEN_AUCTION` | `ToolbeltService.OpenAuctionHouse` |
| [OpenToolbeltGuildBank](actions-collections.md#opentoolbeltguildbank) | 1279 `REQUEST_TOOLBELT_GUILD_BANK` | `ToolbeltService.OpenGuildBank` |
| [PlaceToolbeltForge](actions-collections.md#placetoolbeltforge) | 1281 `REQUEST_TOOLBELT_FORGE` | `ToolbeltService.PlaceForge` |
| [OpenToolbeltMerchant](actions-collections.md#opentoolbeltmerchant) | 1282 `REQUEST_TOOLBELT_OPEN_MERCHANT` | `ToolbeltService.OpenMerchant` |
| [SellToolbeltList](actions-collections.md#selltoolbeltlist) | 1272 `REQUEST_TOOLBELT_SELL` | queue only |
| [SetToolbeltAutomation](actions-collections.md#settoolbeltautomation) | none (no CS) | `OptionsService.SetSetting` |
| [SetVoidStorageTab](actions-collections.md#setvoidstoragetab) | 50 `REQUEST_SET_USING_VOID_STORAGE` | queue only |
| [RetrieveVoidItem](actions-collections.md#retrievevoiditem) | 51 `REQUEST_RETRIEVE_VOID_STORAGE_ITEM` | queue only |
| [RequestVoidTab](actions-collections.md#requestvoidtab) | 52 `REQUEST_RETRIEVE_ITEMS_FROM_TAB` | queue only |
| [PurchaseShopItem](actions-collections.md#purchaseshopitem) | 2 `REQUEST_SHOP_PURCHASE` | queue only |
| [RequestShopDp](actions-collections.md#requestshopdp) | 3 `REQUEST_ACCOUNT_DP` | queue only |
| [ExtractAffix](actions-collections.md#extractaffix) | 310 `REQUEST_AFFIX_EXTRACTION` | queue only |
| [QueryExtractionCost](actions-collections.md#queryextractioncost) | 311 `REQUEST_AFFIX_EXTRACTION_INFO` | queue only |
| [ApplyAffix](actions-collections.md#applyaffix) | 312 `REQUEST_AFFIX_APPLY` | queue only |
| [ListLearnedAffixes](actions-collections.md#listlearnedaffixes) | 313 `REQUEST_LEARNED_AFFIXES` | queue only |
| [QueryApplyCost](actions-collections.md#queryapplycost) | 314 `REQUEST_AFFIX_APPLY_INFO` | queue only |
| [QueryLegendaryUpgrade](actions-collections.md#querylegendaryupgrade) | 316 `REQUEST_LEGENDARY_UPGRADE_INFO` | queue only |
| [UpgradeLegendary](actions-collections.md#upgradelegendary) | 317 `REQUEST_LEGENDARY_UPGRADE` | queue only |
| [RequestXpAuraState](actions-collections.md#requestxpaurastate) | 1210 `REQUEST_XP_AURA_BONUS_STATE` | queue only |
| [SetXpAuraBonus](actions-collections.md#setxpaurabonus) | 1211 `REQUEST_XP_AURA_BONUS_SET` | queue only |

### Run, death, checkpoints, trials, loot cards and more (29)

Page: [actions-run.md](actions-run.md)

| Action | CS | PE service |
| --- | --- | --- |
| [SellJunkItems](actions-run.md#selljunkitems) | 4 `REQUEST_SELL_JUNK_ITEMS` | queue only |
| [SellItemOnDeath](actions-run.md#sellitemondeath) | 11 `REQUEST_DEATH_SELL_ITEM` | queue only |
| [PayForResurrection](actions-run.md#payforresurrection) | 12 `REQUEST_AVOID_RESET_WITH_SOUL_POINTS` | `PlayerRunService.AvoidResetWithSoulPoints` |
| [RequestRunData](actions-run.md#requestrundata) | 14 `REQUEST_PLAYER_RUN_DATA` | queue only |
| [RequestSoulPointsBonus](actions-run.md#requestsoulpointsbonus) | 15 `REQUEST_PLAYER_SOUL_POINTS_ADDITIONAL_PCT` | queue only |
| [RecoverSavedItem](actions-run.md#recoversaveditem) | 19 `REQUEST_PLAYER_ADD_ITEM_ITEM_SAVED` | `KnowledgeBaseService.RecoverItem` |
| [RequestSavedItems](actions-run.md#requestsaveditems) | 20 `REQUEST_PLAYER_ITEMS_SAVED` | `KnowledgeBaseService.RequestSavedItems` |
| [AcceptDeath](actions-run.md#acceptdeath) | 26 `REQUEST_ACCEPT_DEATH` | `PlayerRunService.AcceptDeath` |
| [UnlockPlayer](actions-run.md#unlockplayer) | 202 `REQUEST_UNLOCK_PLAYER` | queue only |
| [RequestCheckpoints](actions-run.md#requestcheckpoints) | 800 `REQUEST_CHECKPOINTS_DATA` | `CheckpointService.RequestCheckpoints` |
| [UseCheckpoint](actions-run.md#usecheckpoint) | 801 `REQUEST_USE_CHECKPOINT` | `CheckpointService.UseCheckpoint` |
| [CancelCheckpoint](actions-run.md#cancelcheckpoint) | 802 `REQUEST_CANCEL_CHECKPOINT` | queue only |
| [QueryTrialState](actions-run.md#querytrialstate) | 1260 `REQUEST_TRIAL_STATE` | `Trials.RequestState` |
| [StartTrial](actions-run.md#starttrial) | 1261 `REQUEST_TRIAL_START` | `Trials.Start` |
| [RetryTrial](actions-run.md#retrytrial) | 1262 `REQUEST_TRIAL_RETRY` | `Trials.Retry` |
| [LeaveTrial](actions-run.md#leavetrial) | 1263 `REQUEST_TRIAL_LEAVE` | `Trials.Leave` |
| [QueryTrialBoard](actions-run.md#querytrialboard) | 1264 `REQUEST_TRIAL_LEADERBOARD` | `Trials.RequestBoard` |
| [RequestHardmodeData](actions-run.md#requesthardmodedata) | 300 `REQUEST_HARDMODE_DATA` | `HardmodeService.RequestHardmodeData` |
| [SetDifficultyTier](actions-run.md#setdifficultytier) | 301 `REQUEST_HARDMODE_SET_DIFFICULTY` | `HardmodeService.SetDifficulty` |
| [AnchorSoul](actions-run.md#anchorsoul) | 1280 `REQUEST_SOUL_ANCHOR` | `Contracts.Anchor` |
| [RequestReaperState](actions-run.md#requestreaperstate) | 1235 `REQUEST_REAPER_STATE` | `Reaper.Request` |
| [SummonReaper](actions-run.md#summonreaper) | 1236 `REQUEST_SUMMON_REAPER` | `Reaper.Summon` |
| [RequestOverflowHealth](actions-run.md#requestoverflowhealth) | 1310 `REQUEST_OVERFLOW_HEALTH` | queue only |
| [RequestPrestigeData](actions-run.md#requestprestigedata) | 1200 `REQUEST_PRESTIGE_DATA` | `PrestigeService.RequestPrestigeData` |
| [DoPrestige](actions-run.md#doprestige) | 1201 `REQUEST_DO_PRESTIGE` | `PrestigeService.DoPrestige` |
| [UnlearnEcho](actions-run.md#unlearnecho) | 315 `REQUEST_UNLEARN_SPELL_ECHOES` | `SpellUnlearnService.RequestUnlearn` |
| [PickLootCard](actions-run.md#picklootcard) | 1246 `REQUEST_LOOT_CARDS_PICK` | queue only |
| [RequestLootCardsOffer](actions-run.md#requestlootcardsoffer) | 1247 `REQUEST_LOOT_CARDS_OFFER` | queue only |
| [SetLootCardsMode](actions-run.md#setlootcardsmode) | 1249 `REQUEST_LOOT_CARDS_MODE` | queue only |

### World: Call Board, class tree, finders, specs (27)

Page: [actions-world.md](actions-world.md)

| Action | CS | PE service |
| --- | --- | --- |
| [RequestCallboard](actions-world.md#requestcallboard) | 1240 `REQUEST_CALLBOARD_DATA` | `Callboard.Request` |
| [AcceptCallboardQuest](actions-world.md#acceptcallboardquest) | 1241 `REQUEST_CALLBOARD_ACCEPT` | `Callboard.Accept` |
| [ClaimCallboardQuest](actions-world.md#claimcallboardquest) | 1242 `REQUEST_CALLBOARD_CLAIM` | `Callboard.Claim` |
| [ChooseCallboardStartZone](actions-world.md#choosecallboardstartzone) | 1243 `REQUEST_CALLBOARD_START_ZONE` | `Callboard.ChooseStartZone` |
| [RequestClassTree](actions-world.md#requestclasstree) | 1230 `REQUEST_CLASS_TREE_DATA` | `ClassTree.Request` |
| [BuyClassNode](actions-world.md#buyclassnode) | 1231 `REQUEST_CLASS_NODE_BUY` | queue only |
| [RequestContracts](actions-world.md#requestcontracts) | 1237 `REQUEST_CONTRACTS` | `Contracts.Request` |
| [ActOnContract](actions-world.md#actoncontract) | 1238 `REQUEST_CONTRACT_ACTION` | `Contracts.Act` |
| [BankSoul](actions-world.md#banksoul) | 1239 `REQUEST_SOUL_BANK` | `Contracts.Bank` |
| [QueryTormentData](actions-world.md#querytormentdata) | 1250 `REQUEST_LFG_TORMENT_DATA` | queue only |
| [SetFinderTier](actions-world.md#setfindertier) | 1251 `REQUEST_LFG_TORMENT_SET` | queue only |
| [SetFinderMode](actions-world.md#setfindermode) | 1253 `REQUEST_LFG_MODE_SET` | queue only |
| [CreateGmTicket](actions-world.md#creategmticket) | 320 `REQUEST_CREATE_GM_TICKET` | `CustomTicket.Submit` |
| [RequestInstanceTracker](actions-world.md#requestinstancetracker) | 1293 `REQUEST_INSTANCE_TRACKER` | queue only |
| [RequestPortals](actions-world.md#requestportals) | 1294 `REQUEST_TORMENT_PORTALS` | queue only |
| [RequestRaidFinderData](actions-world.md#requestraidfinderdata) | 1254 `REQUEST_RAID_FINDER_DATA` | queue only |
| [SetRaidFinderRoles](actions-world.md#setraidfinderroles) | 1255 `REQUEST_RAID_FINDER_ROLES` | queue only |
| [JoinRaidFinder](actions-world.md#joinraidfinder) | 1256 `REQUEST_RAID_FINDER_JOIN` | queue only |
| [LeaveRaidFinder](actions-world.md#leaveraidfinder) | 1257 `REQUEST_RAID_FINDER_LEAVE` | queue only |
| [AnswerRaidFinder](actions-world.md#answerraidfinder) | 1266 `REQUEST_RAID_FINDER_ANSWER` | queue only |
| [SearchRaidFinderReplacements](actions-world.md#searchraidfinderreplacements) | 1267 `REQUEST_RAID_FINDER_SEARCH` | queue only |
| [TeleportRaidFinder](actions-world.md#teleportraidfinder) | 1269 `REQUEST_RAID_FINDER_TELEPORT` | queue only |
| [SelectSpec](actions-world.md#selectspec) | 23 `REQUEST_APPLY_SPECS` | `SpecService.ApplySpec` |
| [QueryCurrentSpec](actions-world.md#querycurrentspec) | 24 `REQUEST_CURRENT_SPEC` | `SpecService.RequestCurrentSpec` |
| [ResetTalents](actions-world.md#resettalents) | 25 `REQUEST_RESET_TALENT_TREE` | `SpecService.ResetTalents` |
| [PreviewSpecTalents](actions-world.md#previewspectalents) | 1300 `REQUEST_SPEC_TALENTS` | queue only |
| [ApplyTalentPlan](actions-world.md#applytalentplan) | 1301 `REQUEST_APPLY_TALENT_PLAN` | queue only |

## Related

- [Actions guide](../guides/actions.md): call an action, read its result, handle the problems
- [Opcodes](opcodes.md), [Decoders](decoders.md): the numbers, and the decoders of the answers
- [Limits](limits.md), [Errors](errors.md), [Client messages guide](../guides/client-messages.md)
