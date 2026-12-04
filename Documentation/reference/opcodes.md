# Opcodes

The catalogue of every message ProjectEbonhold (PE) sends to the server (CS, client to server) and receives from it (SS, server to client): **90 SS** and **134 CS**, with PE's own names and numbers. Everything is available to any addon, but nothing runs without a request: a body is decoded only when an addon subscribes with `Handle:SubscribeServer`, or calls a getter such as `Handle:ServerState`. See [Decoders](../guides/decoders.md) and [Decoder catalogue](decoders.md).

## How to read it

The catalogue lives in `EbonAPI.Opcodes`. Two tables expose it by name, and a handful of functions look things up:

| What | Does |
| --- | --- |
| `EbonAPI.SS`, `EbonAPI.CS` | name to number. Hold PE's names plus the transitory aliases below |
| `EbonAPI.Opcodes.nameSS(number)`, `nameCS(number)` | number to name (`nil` when unknown). Never returns an alias |
| `EbonAPI.Opcodes.numberSS(name)`, `numberCS(name)` | PE name to number (`nil` for an alias or an unknown name) |
| `EbonAPI.Opcodes.describe(number)` | `"NAME (number)"`, looking in SS first, then CS; `"opcode 123"` when unknown |
| `EbonAPI.Opcodes.list()` | text, one line per number: `  S>C  <number>  <name>` for all SS, then `  C>S  ...` for all CS, each sorted by number |
| `EbonAPI.Opcodes.counts()` | `ss, cs`: how many distinct numbers (not names) each direction has |
| `EbonAPI.Opcodes.rows()` | array of `{ dir = "ss" or "cs", code = number, name = name }`, SS first, each sorted by number |
| `EbonAPI.Opcodes.sync()` | merges PE's own `ProjectEbonhold.SS` / `.CS` tables; returns `false` when the global `ProjectEbonhold` is not a table yet, `true` otherwise |

```lua
local number = EbonAPI.SS.SEND_PLAYER_RUN_DATA      -- 13
print(EbonAPI.Opcodes.nameSS(13))                    -- SEND_PLAYER_RUN_DATA
print(EbonAPI.Opcodes.describe(1220))                -- SEND_ORB_CHARGES (1220)
```

!!! tip "🎮 Try it"
    Print the full list with `EbonAPI.Opcodes.list()`, or the table form with `EbonAPI.Opcodes.rows()`.
Things to know:

- **One name per number.** `nameSS`/`nameCS`, `list`, `rows` and `counts` work on numbers. If two names ever share a number, the name that sorts first alphabetically is the one shown. The tables below have one line per name; today every number has exactly one name (90 SS numbers, 134 CS numbers), so no number is shared and the rule does not apply to any line.
- **PE wins.** The catalogue is static because EbonAPI loads before PE. `sync()` runs once when the file loads and again whenever you call it: for every string name with a numeric value in `ProjectEbonhold.SS` / `.CS`, PE's number replaces EbonAPI's, then the tables are rebuilt. Names that PE lacks are kept, never removed.
- **Aliases.** The old EbonAPI names (`PLAYER_RUN_DATA`, `BUILD_LIST`, ...) still resolve in `EbonAPI.SS` / `EbonAPI.CS` so that code written for them keeps working, but they are transitory: they are left out of `nameSS`, `nameCS`, `list`, `rows` and `counts`, and an alias never overrides a real name. Use PE's names in new code. Aliases are listed in the **Alias** column.
- **Removed numbers.** SS 30, 31 and 701, and SS 101 and 102, no longer exist in the catalogue: `nameSS` returns `nil` for them and `describe` prints `opcode 30`. EbonAPI's own state tracker still listens to SS 30 and SS 701 as raw numbers, so a server that sends them still reaches it.
- **Decoded column.** `decoder` means a decoder registered in `EbonAPI.Decoders` for this number (the file and its mode, `event` or `state`, are given); `State` means EbonAPI's state tracker listens to it and turns it into the events of the **Event** column; `both` is both; `no` means neither. All CS lines are `no`: EbonAPI decodes server answers only, requests are built by [actions](../guides/server.md).
- **Event column.** `SERVER_*` events are emitted by the state tracker (see [Events catalog](events.md)). `(WatchEchoes)` marks events emitted only after `Handle:WatchEchoes` ([Echo state](../guides/echo-state.md)). Decoders emit no event: they call the functions given to `SubscribeServer`, except the `Portals` family (SS 1294 to 1297), whose built-in subscriber emits `SERVER_PORTALS` and `SERVER_PORTAL_USED` (see [Events catalog](events.md)).
- **Family** is the grouping of the PE survey (one per module of PE); decoders of a family are documented in [Decoder catalogue](decoders.md).

Decoded SS opcodes: 85 with a decoder (13 of them also tracked by State), 0 tracked by State only, 5 with neither (SS 1248 is read by `EbonAPI.LootCards` directly, not by a decoder).

## Numbers not found in PE

17 numbers of the catalogue (4 SS, 13 CS) have **no sender and no handler anywhere in PE's files** (`Interface/AddOns/ProjectEbonhold`): PE's table names them, but its code never sends the CS or reads the SS. They are marked `not found in PE` in the tables.

SS:
- SS `0` `SEND_ACKNOWLEDGEMENT` (noyau)
- SS `33` `SEND_WRONG_PATCH` (noyau)
- SS `515` `SEND_UNLEARN_SPELL_RESULT` (spellUnlearn)
- SS `700` `SEND_ACTION_TRACKER_INFO` (noyau)

CS:
- CS `0` `SEND_HI` (noyau)
- CS `1` `REQUEST_SHOP_DATA` (boutique)
- CS `9` `REQUEST_LOADOUT_DELETE` (loadouts)
- CS `10` `REQUEST_LOADOUT_SELECT` (loadouts)
- CS `13` `REQUEST_AVOID_RESET_WITH_SELF_REZ` (run-mort)
- CS `29` `REQUEST_VERSION_CHECK` (noyau)
- CS `341` `REQUEST_PERK_LOADOUT_SAVE` (echos-loadouts)
- CS `348` `REQUEST_PERK_LOADOUT_RECOVER` (echos-loadouts)
- CS `600` `REQUEST_ACTION_TRACKER_INFO` (noyau)
- CS `1110` `REQUEST_SUMMON_MOUNT` (collections)
- CS `1111` `REQUEST_SUMMON_PET` (collections)
- CS `1120` `REQUEST_OUTFITS` (collections)
- CS `1277` `REQUEST_WAYSTONE_USE` (toolbelt)

What this means: none of these SS has a decoder (their lines say `no`), so `SubscribeServer` on them will never receive a decoded value, and none of these CS has an action that sends it. They are listed because PE's table defines them (they may be used by the server side or by the DLL), not because something in the client uses them.

## SS: server to client (90)

Source: `Interface/AddOns/ProjectEbonhold/projectebonhold.lua`, table `SS` (line 210).

| No. | PE name | Family | Decoded | Alias | Event | Note |
| ---: | --- | --- | --- | --- | --- | --- |
| 0 | `SEND_ACKNOWLEDGEMENT` | noyau | `no` (no body in PE) | - | - | not found in PE |
| 1 | `SEND_SHOP_DATA` | boutique | `decoder` (Shop, event) | - | - | - |
| 2 | `SEND_ACCOUNT_DP` | boutique | `decoder` (Shop, event) | - | - | - |
| 3 | `SEND_LOADOUTS` | loadouts | `both` (Loadouts, event) | - | `SERVER_ASH`, `SERVER_POOLS`, `SERVER_LOADOUT` | - |
| 4 | `SEND_CREATED_LOADOUT` | loadouts | `decoder` (Loadouts, event) | - | - | - |
| 5 | `SEND_UPDATED_LOADOUT` | loadouts | `decoder` (Loadouts, event) | - | - | - |
| 6 | `SEND_SKILL_TREE_UPDATE_SPELL_CAST_RESULT` | loadouts | `both` (Loadouts, event) | `SKILL_TREE_UPDATE_SPELL_CAST_RESULT` | `SERVER_RESULT` (`"tree"`) | - |
| 9 | `SEND_INSTANCE_ENTERED` | instance | `decoder` (Instance, event) | `INSTANCE_ENTERED` | - | - |
| 10 | `SEND_INSTANCE_ENCOUNTERS_COMPLETED` | instance | `decoder` (Instance, event) | `INSTANCE_ENCOUNTERS_COMPLETED` | - | - |
| 11 | `SEND_INSTANCE_ENCOUNTERS_HIDE` | instance | `decoder` (Instance, event) | - | - | - |
| 12 | `SEND_JUNK_SOLD` | run-mort | `decoder` (RunDeath, event) | `JUNK_SOLD` | - | - |
| 13 | `SEND_PLAYER_RUN_DATA` | run-mort | `both` (RunDeath, event) | `PLAYER_RUN_DATA` | `SERVER_RUN_DATA` | - |
| 14 | `SEND_PLAYER_SOUL_POINTS_MULTIPLIER` | run-mort | `both` (RunDeath, event) | `SOUL_POINTS_MULTIPLIER` | `SERVER_MULTIPLIER` | - |
| 15 | `SEND_PLAYER_UPDATED_COMMITTED_SOUL_POINTS` | run-mort | `both` (RunDeath, event) | `COMMITTED_SOUL_POINTS` | `SERVER_ASH`, `SERVER_POOLS` | - |
| 16 | `SEND_PLAYER_PERK_CHOICE` | echos-perks | `decoder` (Echoes, state) | `PLAYER_PERK_CHOICE` | `SERVER_OFFER` (WatchEchoes) | - |
| 18 | `SEND_PLAYER_PERK_GRANTED` | echos-perks | `decoder` (Echoes, state) | - | `SERVER_PERKS` (WatchEchoes) | - |
| 21 | `SEND_PLAYER_ITEMS_SAVED` | run-mort | `decoder` (RunDeath, event) | - | - | - |
| 32 | `SEND_PLAYER_SPEC_INDEX` | echos-perks | `decoder` (Echoes, event) | `PLAYER_SPEC_INDEX` | - | - |
| 33 | `SEND_WRONG_PATCH` | noyau | `no` (no body in PE) | - | - | not found in PE |
| 100 | `SEND_CONTENT_VOID_STORAGE` | voidstorage | `decoder` (VoidStorage, event) | - | - | - |
| 103 | `SEND_BANISH_REPLACEMENT_PERK` | echos-perks | `decoder` (Echoes, event) | - | - | - |
| 104 | `SEND_FREEZE_PERK_RESULT` | echos-perks | `both` (Echoes, event) | `FREEZE_PERK_RESULT` | `SERVER_RESULT` (`"freeze"`) | - |
| 500 | `SEND_HARDMODE_DATA` | hardmode | `decoder` (Hardmode, state) | `HARDMODE_DATA` | - | - |
| 501 | `SEND_HARDMODE_SET_RESULT` | hardmode | `decoder` (Hardmode, event) | - | - | - |
| 502 | `SEND_HARDCORE_TIER_UNLOCKED` | hardmode | `decoder` (Hardmode, event) | - | - | - |
| 503 | `SEND_INSTANCE_TORMENT` | hardmode | `decoder` (Hardmode, event) | - | - | - |
| 504 | `SEND_HARDMODE_GM_STATE` | hardmode | `decoder` (Hardmode, event) | - | - | - |
| 510 | `SEND_AFFIX_EXTRACTION_RESULT` | extraction | `decoder` (Extraction, event) | - | - | - |
| 511 | `SEND_AFFIX_EXTRACTION_INFO` | extraction | `decoder` (Extraction, event) | - | - | - |
| 512 | `SEND_AFFIX_APPLY_RESULT` | extraction | `decoder` (Extraction, event) | - | - | - |
| 513 | `SEND_LEARNED_AFFIXES` | extraction | `decoder` (Extraction, event) | - | - | - |
| 514 | `SEND_AFFIX_APPLY_INFO` | extraction | `decoder` (Extraction, event) | - | - | - |
| 515 | `SEND_UNLEARN_SPELL_RESULT` | spellUnlearn | `no` (no body in PE) | - | - | not found in PE |
| 516 | `SEND_LEGENDARY_UPGRADE_INFO` | extraction | `decoder` (Extraction, event) | - | - | - |
| 517 | `SEND_LEGENDARY_UPGRADE_RESULT` | extraction | `decoder` (Extraction, event) | - | - | - |
| 520 | `SEND_GM_TICKET_CREATE_RESULT` | gm-ticket | `decoder` (GmTicket, event) | - | - | - |
| 530 | `SEND_ECHO_DISCOVERY` | echos-loadouts | `decoder` (EchoLoadouts, state) | - | `SERVER_CATALOG` (WatchEchoes) | - |
| 531 | `SEND_ECHO_LOADOUTS_SHARED` | echos-loadouts | `decoder` (EchoLoadouts, event) | - | - | - |
| 540 | `SEND_PERK_LOADOUTS` | echos-loadouts | `both` (EchoLoadouts, state) | `BUILD_LIST` | `SERVER_BUILDS` | - |
| 541 | `SEND_PERK_LOADOUT_RESULT` | echos-loadouts | `both` (EchoLoadouts, event) | - | `SERVER_RESULT` (`"build"`) | - |
| 542 | `SEND_PERK_LOADOUT_ACTIVE` | echos-loadouts | `both` (EchoLoadouts, event) | `BUILD_ACTIVE` | `SERVER_BUILD_ACTIVE` | - |
| 700 | `SEND_ACTION_TRACKER_INFO` | noyau | `no` (no body in PE) | - | - | not found in PE |
| 800 | `SEND_CHECKPOINTS_DATA` | checkpoints | `decoder` (Checkpoints, event) | `CHECKPOINTS_DATA` | - | - |
| 900 | `SEND_PLAYER_IS_BLOCKED` | run-mort | `decoder` (RunDeath, event) | - | - | - |
| 950 | `SEND_RAID_BOSS_OVERFLOW_HEALTH` | instance | `decoder` (Instance, event) | - | - | - |
| 1000 | `SEND_PLAYER_PERK_SELECTION_RESULT` | echos-perks | `both` (Echoes, event) | `PLAYER_PERK_SELECTION_RESULT` | `SERVER_RESULT` (`"pick"`) | - |
| 1100 | `SEND_COLLECTED_MOUNTS` | collections | `decoder` (Collections, event) | - | - | - |
| 1101 | `SEND_COLLECTED_PETS` | collections | `decoder` (Collections, event) | - | - | - |
| 1102 | `SEND_COLLECTED_APPEARANCES` | collections | `decoder` (Collections, event) | - | - | - |
| 1103 | `SEND_TRANSMOG_SLOTS` | collections | `decoder` (Collections, event) | - | - | - |
| 1104 | `SEND_MOUNT_LEARNED` | collections | `decoder` (Collections, event) | - | - | - |
| 1105 | `SEND_PET_LEARNED` | collections | `decoder` (Collections, event) | - | - | - |
| 1106 | `SEND_APPEARANCE_LEARNED` | collections | `decoder` (Collections, event) | - | - | - |
| 1107 | `SEND_TRANSMOG_SLOT_UPDATE` | collections | `decoder` (Collections, event) | - | - | - |
| 1108 | `SEND_TRANSMOG_OUTFITS` | collections | `decoder` (Collections, event) | - | - | - |
| 1109 | `SEND_FORM_LOOK_STATE` | collections | `decoder` (Collections, event) | - | - | - |
| 1200 | `SEND_PRESTIGE_DATA` | prestige | `decoder` (Prestige, event) | - | - | - |
| 1201 | `SEND_PRESTIGE_RESULT` | prestige | `both` (Prestige, event) | `PRESTIGE_RESULT` | `SERVER_RESULT` (`"prestige"`) | - |
| 1210 | `SEND_XP_AURA_BONUS_STATE` | xp aura | `decoder` (Prestige, event) | - | - | - |
| 1220 | `SEND_ORB_CHARGES` | echos-perks | `decoder` (Echoes, state) | `ORBS` | `SERVER_ORBS` (WatchEchoes) | - |
| 1224 | `SEND_PERK_BANISHED` | echos-perks | `decoder` (Echoes, state) | - | - | - |
| 1230 | `SEND_CLASS_TREE_DATA` | arbre de classe | `decoder` (ClassTree, event) | - | - | - |
| 1231 | `SEND_CLASS_NODE_RESULT` | arbre de classe | `decoder` (ClassTree, event) | - | - | - |
| 1232 | `SEND_CLASS_LEVEL_UP` | arbre de classe | `decoder` (ClassTree, event) | - | - | - |
| 1233 | `SEND_CLASS_TREE_PROGRESS` | arbre de classe | `decoder` (ClassTree, event) | - | - | - |
| 1235 | `SEND_REAPER_STATE` | reaper | `decoder` (ReaperContracts, state) | - | - | - |
| 1237 | `SEND_CONTRACTS` | contrats | `decoder` (ReaperContracts, state) | - | - | - |
| 1240 | `SEND_CALLBOARD_DATA` | callboard | `both` (Callboard, state) | - | `SERVER_CALLBOARD` | - |
| 1241 | `SEND_CALLBOARD_RESULT` | callboard | `both` (Callboard, event) | - | `SERVER_CALLBOARD_RESULT` | - |
| 1248 | `SEND_LOOT_CARDS_OFFER` | lootCards | `no` (read by `EbonAPI.LootCards`) | - | - | - |
| 1250 | `SEND_LFG_TORMENT_DATA` | dungeonfinder | `decoder` (DungeonFinder, event) | - | - | - |
| 1251 | `SEND_LFG_TORMENT_RESULT` | dungeonfinder | `decoder` (DungeonFinder, event) | - | - | - |
| 1252 | `SEND_LFG_QUEUE_STATE` | dungeonfinder | `decoder` (DungeonFinder, event) | - | - | - |
| 1258 | `SEND_RAID_FINDER_DATA` | raidFinder | `decoder` (RaidFinder, state) | - | - | - |
| 1259 | `SEND_RAID_FINDER_STATE` | raidFinder | `decoder` (RaidFinder, state) | - | - | - |
| 1260 | `SEND_TRIAL_STATE` | trials | `decoder` (Trials, event) | - | - | - |
| 1261 | `SEND_TRIAL_RESULT` | trials | `decoder` (Trials, event) | - | - | - |
| 1262 | `SEND_TRIAL_LEADERBOARD` | trials | `decoder` (Trials, event) | - | - | - |
| 1265 | `SEND_RAID_FINDER_RESULT` | raidFinder | `decoder` (RaidFinder, event) | - | - | - |
| 1268 | `SEND_LFG_TIER_COUNTS` | dungeonfinder | `decoder` (DungeonFinder, state) | - | - | - |
| 1270 | `SEND_TOOLBELT_STATE` | toolbelt | `decoder` (Toolbelt, state) | - | - | - |
| 1271 | `SEND_TOOLBELT_RESULT` | toolbelt | `decoder` (Toolbelt, event) | - | - | - |
| 1292 | `SEND_RAID_LOOT_LOCKOUTS` | raidLockout | `decoder` (RaidLockout, state) | - | - | - |
| 1293 | `SEND_INSTANCE_TRACKER` | instance | `decoder` (Instance, event) | - | - | - |
| 1294 | `SEND_TORMENT_PORTALS` | portals | `decoder` (Portals, event) | - | `SERVER_PORTALS` | - |
| 1295 | `SEND_TORMENT_PORTAL_STATE` | portals | `decoder` (Portals, event) | - | `SERVER_PORTALS` | - |
| 1296 | `SEND_TORMENT_PORTAL_SEEN` | portals | `decoder` (Portals, event) | - | `SERVER_PORTALS` | - |
| 1297 | `SEND_TORMENT_PORTAL_USED` | portals | `decoder` (Portals, event) | - | `SERVER_PORTAL_USED` (`id`), then `SERVER_PORTALS` | - |
| 1300 | `SEND_SPEC_TALENTS` | talents-spec | `decoder` (Spec, event) | - | - | - |
| 1301 | `SEND_TALENT_PLAN_RESULT` | talents-spec | `decoder` (Spec, event) | - | - | - |

## CS: client to server (134)

Source: `Interface/AddOns/ProjectEbonhold/projectebonhold.lua`, table `CS` (line 8). Aliases below are accepted by name only.

| No. | PE name | Family | Decoded | Alias | Event | Note |
| ---: | --- | --- | --- | --- | --- | --- |
| 0 | `SEND_HI` | noyau | `no` | - | - | not found in PE |
| 1 | `REQUEST_SHOP_DATA` | boutique | `no` | - | - | not found in PE |
| 2 | `REQUEST_SHOP_PURCHASE` | boutique | `no` | - | - | - |
| 3 | `REQUEST_ACCOUNT_DP` | boutique | `no` | - | - | - |
| 4 | `REQUEST_SELL_JUNK_ITEMS` | run-mort | `no` | - | - | - |
| 5 | `REQUEST_LOADOUTS` | loadouts | `no` | - | - | - |
| 7 | `REQUEST_CREATE_LOADOUT` | loadouts | `no` | - | - | - |
| 9 | `REQUEST_LOADOUT_DELETE` | loadouts | `no` | - | - | not found in PE |
| 10 | `REQUEST_LOADOUT_SELECT` | loadouts | `no` | - | - | not found in PE |
| 11 | `REQUEST_DEATH_SELL_ITEM` | run-mort | `no` | - | - | - |
| 12 | `REQUEST_AVOID_RESET_WITH_SOUL_POINTS` | run-mort | `no` | - | - | - |
| 13 | `REQUEST_AVOID_RESET_WITH_SELF_REZ` | run-mort | `no` | - | - | not found in PE |
| 14 | `REQUEST_PLAYER_RUN_DATA` | run-mort | `no` | - | - | - |
| 15 | `REQUEST_PLAYER_SOUL_POINTS_ADDITIONAL_PCT` | run-mort | `no` | - | - | - |
| 16 | `REQUEST_PLAYER_PERK_CHOICE` | echos-perks | `no` | - | - | - |
| 17 | `REQUEST_PLAYER_PERK_SELECTION` | echos-perks | `no` | `PERK_SELECT` | - | - |
| 18 | `REQUEST_PLAYER_GRANTED_PERKS` | echos-perks | `no` | - | - | - |
| 19 | `REQUEST_PLAYER_ADD_ITEM_ITEM_SAVED` | run-mort | `no` | - | - | - |
| 20 | `REQUEST_PLAYER_ITEMS_SAVED` | run-mort | `no` | - | - | - |
| 23 | `REQUEST_APPLY_SPECS` | talents-spec | `no` | - | - | - |
| 24 | `REQUEST_CURRENT_SPEC` | talents-spec | `no` | - | - | - |
| 25 | `REQUEST_RESET_TALENT_TREE` | talents-spec | `no` | - | - | - |
| 26 | `REQUEST_ACCEPT_DEATH` | run-mort | `no` | - | - | - |
| 27 | `REQUEST_REROLL` | echos-perks | `no` | - | - | - |
| 28 | `REQUEST_LOADOUT_UPDATE` | loadouts | `no` | - | - | - |
| 29 | `REQUEST_VERSION_CHECK` | noyau | `no` | - | - | not found in PE |
| 30 | `REQUEST_LOCK_PERK` | echos-perks | `no` | - | - | - |
| 31 | `REQUEST_UNLOCK_PERK` | echos-perks | `no` | - | - | - |
| 50 | `REQUEST_SET_USING_VOID_STORAGE` | voidstorage | `no` | - | - | - |
| 51 | `REQUEST_RETRIEVE_VOID_STORAGE_ITEM` | voidstorage | `no` | - | - | - |
| 52 | `REQUEST_RETRIEVE_ITEMS_FROM_TAB` | voidstorage | `no` | - | - | - |
| 202 | `REQUEST_UNLOCK_PLAYER` | run-mort | `no` | - | - | - |
| 203 | `REQUEST_BANISH_PERK` | echos-perks | `no` | - | - | - |
| 204 | `REQUEST_DEV_ADD_PERK_STACK` | echos-perks | `no` | - | - | - |
| 205 | `REQUEST_DEV_REMOVE_PERK_STACK` | echos-perks | `no` | - | - | - |
| 207 | `REQUEST_FREEZE_PERK` | echos-perks | `no` | - | - | - |
| 300 | `REQUEST_HARDMODE_DATA` | hardmode | `no` | - | - | - |
| 301 | `REQUEST_HARDMODE_SET_DIFFICULTY` | hardmode | `no` | - | - | - |
| 310 | `REQUEST_AFFIX_EXTRACTION` | extraction | `no` | - | - | - |
| 311 | `REQUEST_AFFIX_EXTRACTION_INFO` | extraction | `no` | - | - | - |
| 312 | `REQUEST_AFFIX_APPLY` | extraction | `no` | - | - | - |
| 313 | `REQUEST_LEARNED_AFFIXES` | extraction | `no` | - | - | - |
| 314 | `REQUEST_AFFIX_APPLY_INFO` | extraction | `no` | - | - | - |
| 315 | `REQUEST_UNLEARN_SPELL_ECHOES` | spellUnlearn | `no` | - | - | - |
| 316 | `REQUEST_LEGENDARY_UPGRADE_INFO` | extraction | `no` | - | - | - |
| 317 | `REQUEST_LEGENDARY_UPGRADE` | extraction | `no` | - | - | - |
| 320 | `REQUEST_CREATE_GM_TICKET` | gm-ticket | `no` | - | - | - |
| 330 | `REQUEST_ECHO_DISCOVERY` | echos-loadouts | `no` | `REFRESH_PERKS` | - | - |
| 331 | `REQUEST_ECHO_LOADOUTS_SHARED` | echos-loadouts | `no` | - | - | - |
| 332 | `REQUEST_ECHO_LOADOUT_PUBLISH` | echos-loadouts | `no` | - | - | - |
| 333 | `REQUEST_ECHO_LOADOUT_UNPUBLISH` | echos-loadouts | `no` | - | - | - |
| 340 | `REQUEST_PERK_LOADOUTS` | echos-loadouts | `no` | `REFRESH_BUILDS` | - | - |
| 341 | `REQUEST_PERK_LOADOUT_SAVE` | echos-loadouts | `no` | `BUILD_SAVE` | - | not found in PE |
| 342 | `REQUEST_PERK_LOADOUT_RENAME` | echos-loadouts | `no` | - | - | - |
| 343 | `REQUEST_PERK_LOADOUT_DELETE` | echos-loadouts | `no` | - | - | - |
| 344 | `REQUEST_PERK_LOADOUT_ACTIVATE` | echos-loadouts | `no` | `BUILD_SELECT` | - | - |
| 345 | `REQUEST_PERK_LOADOUT_UNLOCK` | echos-loadouts | `no` | - | - | - |
| 346 | `REQUEST_PERK_LOADOUT_UPLOAD` | echos-loadouts | `no` | - | - | - |
| 347 | `REQUEST_TOME_TOGGLE` | echos-loadouts | `no` | - | - | - |
| 348 | `REQUEST_PERK_LOADOUT_RECOVER` | echos-loadouts | `no` | - | - | not found in PE |
| 349 | `REQUEST_PERK_MEMORY_DRAW` | echos-perks | `no` | - | - | - |
| 350 | `REQUEST_HIDDEN_VISUALS_SET` | echos-loadouts | `no` | - | - | - |
| 600 | `REQUEST_ACTION_TRACKER_INFO` | noyau | `no` | - | - | not found in PE |
| 800 | `REQUEST_CHECKPOINTS_DATA` | checkpoints | `no` | - | - | - |
| 801 | `REQUEST_USE_CHECKPOINT` | checkpoints | `no` | - | - | - |
| 802 | `REQUEST_CANCEL_CHECKPOINT` | checkpoints | `no` | - | - | - |
| 1100 | `REQUEST_COLLECTIONS` | collections | `no` | - | - | - |
| 1110 | `REQUEST_SUMMON_MOUNT` | collections | `no` | - | - | not found in PE |
| 1111 | `REQUEST_SUMMON_PET` | collections | `no` | - | - | not found in PE |
| 1112 | `REQUEST_APPLY_TRANSMOG` | collections | `no` | - | - | - |
| 1113 | `REQUEST_CLEAR_TRANSMOG` | collections | `no` | - | - | - |
| 1114 | `REQUEST_APPLY_ILLUSION` | collections | `no` | - | - | - |
| 1115 | `REQUEST_FORM_LOOK_SET` | collections | `no` | - | - | - |
| 1116 | `REQUEST_UNLOCK_APPEARANCE` | collections | `no` | - | - | - |
| 1120 | `REQUEST_OUTFITS` | collections | `no` | - | - | not found in PE |
| 1121 | `REQUEST_OUTFIT_SAVE` | collections | `no` | - | - | - |
| 1122 | `REQUEST_OUTFIT_RENAME` | collections | `no` | - | - | - |
| 1123 | `REQUEST_OUTFIT_DELETE` | collections | `no` | - | - | - |
| 1124 | `REQUEST_OUTFIT_APPLY` | collections | `no` | - | - | - |
| 1130 | `REQUEST_CREATURE_CACHE` | collections | `no` | - | - | - |
| 1200 | `REQUEST_PRESTIGE_DATA` | prestige | `no` | - | - | - |
| 1201 | `REQUEST_DO_PRESTIGE` | prestige | `no` | - | - | - |
| 1210 | `REQUEST_XP_AURA_BONUS_STATE` | xp aura | `no` | - | - | - |
| 1211 | `REQUEST_XP_AURA_BONUS_SET` | xp aura | `no` | - | - | - |
| 1220 | `REQUEST_ORB_CHARGES` | echos-perks | `no` | `ORBS` | - | - |
| 1221 | `REQUEST_ORB_CONSUME` | echos-perks | `no` | `ORB_FORGET` | - | - |
| 1222 | `REQUEST_ORB_REROLL` | echos-perks | `no` | - | - | - |
| 1230 | `REQUEST_CLASS_TREE_DATA` | arbre de classe | `no` | - | - | - |
| 1231 | `REQUEST_CLASS_NODE_BUY` | arbre de classe | `no` | - | - | - |
| 1235 | `REQUEST_REAPER_STATE` | reaper | `no` | - | - | - |
| 1236 | `REQUEST_SUMMON_REAPER` | reaper | `no` | - | - | - |
| 1237 | `REQUEST_CONTRACTS` | contrats | `no` | - | - | - |
| 1238 | `REQUEST_CONTRACT_ACTION` | contrats | `no` | - | - | - |
| 1239 | `REQUEST_SOUL_BANK` | contrats | `no` | - | - | - |
| 1240 | `REQUEST_CALLBOARD_DATA` | callboard | `no` | - | - | - |
| 1241 | `REQUEST_CALLBOARD_ACCEPT` | callboard | `no` | - | - | - |
| 1242 | `REQUEST_CALLBOARD_CLAIM` | callboard | `no` | - | - | - |
| 1243 | `REQUEST_CALLBOARD_START_ZONE` | callboard | `no` | - | - | - |
| 1246 | `REQUEST_LOOT_CARDS_PICK` | lootCards | `no` | - | - | - |
| 1247 | `REQUEST_LOOT_CARDS_OFFER` | lootCards | `no` | - | - | - |
| 1249 | `REQUEST_LOOT_CARDS_MODE` | lootCards | `no` | - | - | - |
| 1250 | `REQUEST_LFG_TORMENT_DATA` | dungeonfinder | `no` | - | - | - |
| 1251 | `REQUEST_LFG_TORMENT_SET` | dungeonfinder | `no` | - | - | - |
| 1253 | `REQUEST_LFG_MODE_SET` | dungeonfinder | `no` | - | - | - |
| 1254 | `REQUEST_RAID_FINDER_DATA` | raidFinder | `no` | - | - | - |
| 1255 | `REQUEST_RAID_FINDER_ROLES` | raidFinder | `no` | - | - | - |
| 1256 | `REQUEST_RAID_FINDER_JOIN` | raidFinder | `no` | - | - | - |
| 1257 | `REQUEST_RAID_FINDER_LEAVE` | raidFinder | `no` | - | - | - |
| 1260 | `REQUEST_TRIAL_STATE` | trials | `no` | - | - | - |
| 1261 | `REQUEST_TRIAL_START` | trials | `no` | - | - | - |
| 1262 | `REQUEST_TRIAL_RETRY` | trials | `no` | - | - | - |
| 1263 | `REQUEST_TRIAL_LEAVE` | trials | `no` | - | - | - |
| 1264 | `REQUEST_TRIAL_LEADERBOARD` | trials | `no` | - | - | - |
| 1266 | `REQUEST_RAID_FINDER_ANSWER` | raidFinder | `no` | - | - | - |
| 1267 | `REQUEST_RAID_FINDER_SEARCH` | raidFinder | `no` | - | - | - |
| 1269 | `REQUEST_RAID_FINDER_TELEPORT` | raidFinder | `no` | - | - | - |
| 1270 | `REQUEST_TOOLBELT_STATE` | toolbelt | `no` | - | - | - |
| 1271 | `REQUEST_TOOLBELT_OPEN_BANK` | toolbelt | `no` | - | - | - |
| 1272 | `REQUEST_TOOLBELT_SELL` | toolbelt | `no` | - | - | - |
| 1273 | `REQUEST_TOOLBELT_REPAIR` | toolbelt | `no` | - | - | - |
| 1274 | `REQUEST_TOOLBELT_OPEN_MAIL` | toolbelt | `no` | - | - | - |
| 1275 | `REQUEST_TOOLBELT_LOOT_SET` | toolbelt | `no` | - | - | - |
| 1276 | `REQUEST_WAYSTONE_SET` | toolbelt | `no` | - | - | - |
| 1277 | `REQUEST_WAYSTONE_USE` | toolbelt | `no` | - | - | not found in PE |
| 1278 | `REQUEST_TOOLBELT_OPEN_AUCTION` | toolbelt | `no` | - | - | - |
| 1279 | `REQUEST_TOOLBELT_GUILD_BANK` | toolbelt | `no` | - | - | - |
| 1280 | `REQUEST_SOUL_ANCHOR` | soulAnchor | `no` | - | - | - |
| 1281 | `REQUEST_TOOLBELT_FORGE` | toolbelt | `no` | - | - | - |
| 1282 | `REQUEST_TOOLBELT_OPEN_MERCHANT` | toolbelt | `no` | - | - | - |
| 1293 | `REQUEST_INSTANCE_TRACKER` | instance | `no` | - | - | - |
| 1294 | `REQUEST_TORMENT_PORTALS` | portals | `no` | - | - | - |
| 1300 | `REQUEST_SPEC_TALENTS` | talents-spec | `no` | - | - | - |
| 1301 | `REQUEST_APPLY_TALENT_PLAN` | talents-spec | `no` | - | - | - |
| 1310 | `REQUEST_OVERFLOW_HEALTH` | overflowhealth | `no` | - | - | - |

## See also

- [Decoder catalogue](decoders.md) and [Decoders guide](../guides/decoders.md)
- [Events catalog](events.md)
- [Server messages](../guides/server.md)
- [Echo state](../guides/echo-state.md)
