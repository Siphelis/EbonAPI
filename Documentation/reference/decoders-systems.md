# Server decoders: systems

Field-by-field catalogue of the 27 decoders in the **systems** families: Dungeon Finder, Trials, Raid Finder, Raid Lockout, Spec, Extraction, Hardmode and Toolbelt. For the shared model (modes, rejections, how to subscribe) see [decoders](decoders.md) and the [decoders guide](../guides/decoders.md).

Nothing is decoded until someone asks: an `event` decoder runs only while it has a subscriber (`Handle:SubscribeServer`), a `state` decoder keeps the last raw body and decodes it on the first `Handle:ServerState` call (or as soon as it has a subscriber).

A decoder is a pure function: raw body (a string) in, a table out, or `nil, reason` when the body is rejected. Nothing is read from ProjectEbonhold at run time. `nil` reasons are the exact strings listed under each decoder. A non-string body is always rejected.

PE paths below are relative to `Interface/AddOns/ProjectEbonhold/`. `P` = `projectebonhold.lua`.

## Summary

| SS | PE name | Family | Mode | Returns | Rejections |
|---|---|---|---|---|---|
| [1250](#ss-1250) | SEND_LFG_TORMENT_DATA | DungeonFinder | event | `selected, maxQueueable, maxTier, minGroupSize, firstRunDone, release, mode` | `empty`, `no_number` |
| [1251](#ss-1251) | SEND_LFG_TORMENT_RESULT | DungeonFinder | event | `ok, status, tier / reason` | `empty`, `echo`, `no_status` |
| [1252](#ss-1252) | SEND_LFG_QUEUE_STATE | DungeonFinder | event | `players, secondsLeft, min, max, proposed, tier, mode` | `empty`, `no_number` |
| [1268](#ss-1268) | SEND_LFG_TIER_COUNTS | DungeonFinder | state | `waiting` | `empty` |
| [1260](#ss-1260) | SEND_TRIAL_STATE | Trials | event | `enabled, trial, phase, remainingMs, ...` | `not_string`, `bad_trial` |
| [1261](#ss-1261) | SEND_TRIAL_RESULT | Trials | event | `trial, score, rank, total, topPct, ...` | `empty`, `bad_trial` |
| [1262](#ss-1262) | SEND_TRIAL_LEADERBOARD | Trials | event | `trial, classFilter, season, ..., rows` | `bad_trial` |
| [1258](#ss-1258) | SEND_RAID_FINDER_DATA | RaidFinder | state | `release, maxQueueable, maxTier, roles, classRoles, maps` | `corps non chaine`, `champ N (name) non entier` |
| [1259](#ss-1259) | SEND_RAID_FINDER_STATE | RaidFinder | state | `status` + variant fields | `corps non chaine`, `statut inconnu`, `champ N (name) non entier`, `champ refill non entier` |
| [1265](#ss-1265) | SEND_RAID_FINDER_RESULT | RaidFinder | event | `ok, reason` | `corps non chaine`, `corps ni OK ni FAIL` |
| [1292](#ss-1292) | SEND_RAID_LOOT_LOCKOUTS | RaidLockout | state | `locks, remaining` | `body is not a string` |
| [1300](#ss-1300) | SEND_SPEC_TALENTS | Spec | event | `specIndex, ranks, count` | `empty`, `no_spec` |
| [1301](#ss-1301) | SEND_TALENT_PLAN_RESULT | Spec | event | `ok, reason, talentId` | `empty`, `bad_result` |
| [510](#ss-510) | SEND_AFFIX_EXTRACTION_RESULT | Extraction | event | `ok, reason` | `corps non chaine`, `corps ni OK ni FAIL[,raison]` |
| [511](#ss-511) | SEND_AFFIX_EXTRACTION_INFO | Extraction | event | `cost` | `corps non chaine`, `cout non numerique` |
| [512](#ss-512) | SEND_AFFIX_APPLY_RESULT | Extraction | event | `ok, reason, pattern` | same as 510 |
| [513](#ss-513) | SEND_LEARNED_AFFIXES | Extraction | event | `spellIds` | `corps non chaine`, `caractere inattendu dans la liste d'ids` |
| [514](#ss-514) | SEND_AFFIX_APPLY_INFO | Extraction | event | `cost` | same as 511 |
| [516](#ss-516) | SEND_LEGENDARY_UPGRADE_INFO | Extraction | event | `none` / `tokenId, needed, held, nextEntry, label, bracket` | `corps non chaine`, `corps ni NONE ni tokenId,needed,held,nextEntry,label` |
| [517](#ss-517) | SEND_LEGENDARY_UPGRADE_RESULT | Extraction | event | `ok, newEntry / reason, pattern` | `corps non chaine`, `OK sans entree numerique`, `statut inconnu` |
| [500](#ss-500) | SEND_HARDMODE_DATA | Hardmode | state | `tier` | `body is not a string`, `empty body (ignored by PE)` |
| [501](#ss-501) | SEND_HARDMODE_SET_RESULT | Hardmode | event | `ok, tier / reason` | `body is not a string`, `empty body (ignored by PE)` |
| [502](#ss-502) | SEND_HARDCORE_TIER_UNLOCKED | Hardmode | event | `ranks` | `body is not a string`, `empty body (ignored by PE)`, `no rank (ignored by PE)` |
| [503](#ss-503) | SEND_INSTANCE_TORMENT | Hardmode | event | `tier, foreign` | `body is not a string` |
| [504](#ss-504) | SEND_HARDMODE_GM_STATE | Hardmode | event | `state` | `body is not a string` |
| [1270](#ss-1270) | SEND_TOOLBELT_STATE | Toolbelt | state | `owned, loot, repairCost, waystones` | `body is not a string` |
| [1271](#ss-1271) | SEND_TOOLBELT_RESULT | Toolbelt | event | `kind` + variant fields | `body is not a string` |

Notes that apply to the whole page:

- **Reason strings keep their original spelling.** Some are French or mixed (`corps non chaine`, `cout non numerique`), some English. They are matched literally; copy them exactly.
- **No gap with `State`.** None of these 27 opcodes is read by `Server/State.lua`; the decoders are the only consumers of these bodies. Where a decoder is stricter than PE on purpose, the entry says so under "Differences from PE".
- **SS 515 does not exist** in PE and has no decoder; PE has no opcode for the extraction bank.
- **CS and SS share numbers in places** (1250, 1251, 1260-1262, 1300, 1301). A client message sent to the server is echoed back as a self-whisper under the same number, so a decoder can receive its own request. 1251 and 1300 reject such echoes (see below); the others see a harmless or unparsable body.

---

## Dungeon Finder

Source: `modules/dungeonFinder/dungeon_finder.lua`. Tier numbering: `1` = Normal, `T+1` = Torment T. Mode: `0` = Group, `1` = Solo.

<a id="ss-1250"></a>
## SS 1250 SEND_LFG_TORMENT_DATA {: #ss-1250 }

- **Family / mode:** DungeonFinder, `event`. **PE:** `dungeon_finder.lua:758-770` (table P:163 for the matching CS 1250 request).
- **Body:** `selected|maxQueueable|maxTier|minGroupSize|firstRunDone|release|mode`, separator `|`, empty fields kept. Extra fields are ignored.

| Field | Type | Meaning | If missing or not a number |
|---|---|---|---|
| `selected` | number | chosen tier (1 = Normal, T+1 = Torment T) | `1` |
| `maxQueueable` | number | maximum number of queueable entries | `1` |
| `maxTier` | number | highest tier available | `nil` |
| `minGroupSize` | number | minimum group size | `2` |
| `firstRunDone` | boolean | `true` only if the field is exactly `"1"` | `false` |
| `release` | number | release counter | `nil` |
| `mode` | number | 0 = Group, 1 = Solo | `1` (Solo) |

- **Rejections:** `nil, "empty"` for an empty or non-string body (PE ignores an empty body); `nil, "no_number"` if none of fields 1-7 is numeric.
- **Differences from PE:** PE defaults are `selected 1, maxQueueable 1, minGroupSize 2, mode 1`; for `maxTier` and `release` PE keeps its previous state (11 and 5 at start). A pure decoder has no previous state, so these two are `nil` when absent. The `no_number` check is stricter than PE.
- **Example:** `"3|2|11|2|1|5|0"` -> `{ selected = 3, maxQueueable = 2, maxTier = 11, minGroupSize = 2, firstRunDone = true, release = 5, mode = 0 }`.

<a id="ss-1251"></a>
## SS 1251 SEND_LFG_TORMENT_RESULT {: #ss-1251 }

- **Family / mode:** DungeonFinder, `event`. **PE:** `dungeon_finder.lua:773-787` (CS 1251 request at `:275`).
- **Body:** `OK,<tier>` or `FAIL,<reason>`, matched with `^(%a+),(.*)$`. The reason is free text that PE prints in red in chat.
- **Returns:**
  - `{ ok = true, status = "OK", tier = <number or nil> }`: `tier` is `tonumber(payload)`, `nil` if not numeric.
  - `{ ok = false, status = <word>, reason = <text> }` for **any** status other than exactly `"OK"` (PE does the same, `:781-783`; matching is case sensitive, so `ok,3` is a failure with reason `"3"`).
- **Rejections:**
  - `nil, "empty"`: empty or non-string body.
  - `nil, "echo"`: the body is only digits (`^%d+$`, e.g. `"3"`). This is the self-whisper echo of CS 1251, which PE ignores (`:776-779`).
  - `nil, "no_status"`: no `<letters>,` prefix. Note that a bare `"OK"` or `"FAIL"` without a comma lands here.
- **Example:** `"FAIL,Queue is full"` -> `{ ok = false, status = "FAIL", reason = "Queue is full" }`; `"OK,3"` -> `{ ok = true, status = "OK", tier = 3 }`.

<a id="ss-1252"></a>
## SS 1252 SEND_LFG_QUEUE_STATE {: #ss-1252 }

- **Family / mode:** DungeonFinder, `event`. **PE:** `dungeon_finder.lua:788-801`. Sent on every queue tick.
- **Body:** `players|secondsLeft|min|max|proposed|tier|mode`, separator `|`.

| Field | Type | Meaning | Default |
|---|---|---|---|
| `players` | number | players in the queue | `0` |
| `secondsLeft` | number (seconds) | time left | `-1` |
| `min` | number | minimum, `nil` if absent (PE keeps the previous value) | `nil` |
| `max` | number | maximum, `nil` if absent (same) | `nil` |
| `proposed` | boolean | `"1"` = a group is proposed | `false` |
| `tier` | number | tier | `1` |
| `mode` | number | 0 = Group, 1 = Solo | `1` |

- **Rejections:** `nil, "empty"` (empty or non-string); `nil, "no_number"` (none of fields 1-7 numeric).
- **Example:** `"4|120|2|5|1|1|1"` -> `{ players = 4, secondsLeft = 120, min = 2, max = 5, proposed = true, tier = 1, mode = 1 }`.

<a id="ss-1268"></a>
## SS 1268 SEND_LFG_TIER_COUNTS {: #ss-1268 }

- **Family / mode:** DungeonFinder, `state`. It keeps the last body and decodes it when you call `Handle:ServerState`.
- **Body:** one count per tier, separator `|`. The first count is tier 1 (Normal), the second is tier 2 (Torment 1), and so on.
- **Returns:** `{ waiting = { [tier] = count, ... } }`. Each count is a number. A field that is not a number counts as `0`.
- **Rejections:** `nil, "empty"` (empty or non-string body).
- **Example:** `"3|0|5"` -> `{ waiting = { 3, 0, 5 } }`; `"3|x"` -> `{ waiting = { 3, 0 } }`.

---

## Trials

Source: `modules/trials/trials_service.lua`. Trial types (`Trials.TYPE`, `:43`): `0` none, `1` CHAMPION, `3` CRUSADER. Phases: `0` none, `1` entering, `2` prep, `3` running, `4` result. (A comment in P:178 mentions "Destruction / Endurance" for CS 1261; the service itself uses types 1 and 3.)

<a id="ss-1260"></a>
## SS 1260 SEND_TRIAL_STATE {: #ss-1260 }

- **Family / mode:** Trials, `event`. **PE:** `trials_service.lua:200-225` (CS 1260 request at `:86`). Sent once per second while in the arena.
- **Body:** `trial|phase|remainingMs|errors|maxErrors|score|elapsedMs|attempt|partnerName|wave|wavesCleared|alive|teamSize|downed|startWave`, separator `|`. Trailing fields are optional. Field 9 (`partnerName`, the removed duo) is ignored.
- **Empty body** means Trials is off: returns `{ enabled = false }` (PE: `enabled = false`, `state = nil`). No other field is present in that case.

| Field | Type | Meaning | Default |
|---|---|---|---|
| `enabled` | boolean | always `true` for a non-empty body | n/a |
| `trial` | number | trial type (1, 3) | required |
| `phase` | number | 0-4, see above | `0` |
| `remainingMs` | number (ms) | time remaining | `0` |
| `errors` | number | errors so far | `0` |
| `maxErrors` | number | error limit | `0` |
| `score` | number | current score | `0` |
| `elapsedMs` | number (ms) | elapsed time | `0` |
| `attempt` | number | attempt counter | `0` |
| `wave` | number | current wave (field 10) | `0` |
| `wavesCleared` | number | waves cleared (field 11) | `0` |
| `alive` | number | players alive (field 12) | `0` |
| `teamSize` | number | team size (field 13) | `0` |
| `downed` | boolean | field 14 equals `1` | `false` |
| `startWave` | number | wave the run started at (field 15) | `1` |

- **Rejections:** `nil, "not_string"` (non-string body); `nil, "bad_trial"` (field 1 not numeric). The `bad_trial` check is stricter than PE.
- **Example:** `"3|3|90000|0|3|120|15000|1||4|3|1|1|0|1"` -> `{ enabled = true, trial = 3, phase = 3, remainingMs = 90000, errors = 0, maxErrors = 3, score = 120, elapsedMs = 15000, attempt = 1, wave = 4, wavesCleared = 3, alive = 1, teamSize = 1, downed = false, startWave = 1 }`. `""` -> `{ enabled = false }`.

<a id="ss-1261"></a>
## SS 1261 SEND_TRIAL_RESULT {: #ss-1261 }

- **Family / mode:** Trials, `event`. **PE:** `trials_service.lua:230-255` (CS 1261 starts a trial at `:90`).
- **Body:** `trial|score|rank|total|topPermilleX10|pb|previousBest|reason|elapsedMs|classId|wavesCleared|teamSize|startWave`, separator `|`.

| Field | Type | Meaning | Default |
|---|---|---|---|
| `trial` | number | trial type | required |
| `score` | number | final score | `0` |
| `rank` | number | rank on the board (0 for training runs) | `0` |
| `total` | number | entries on the board (0 for training runs) | `0` |
| `topPct` | number (percent) | field 5 divided by 100 | `100` (field 5 = 10000) |
| `personalBest` | boolean | field 6 equals `1` | `false` |
| `previousBest` | number | previous best score | `0` |
| `reason` | number | 0 = time, 1 = death, 2 = abandon | `0` |
| `elapsedMs` | number (ms) | run time | `0` |
| `classId` | number | class id | `0` |
| `wavesCleared` | number | field 11; if absent, decoded from the score as `floor(score / 1e8)` (`Trials.DecodeCrusader`) | decoded |
| `teamSize` | number | team size | `0` |
| `startWave` | number | start wave; above 1 means a training run (rank and total are 0) | `1` |

- **Rejections:** `nil, "empty"` (empty or non-string; PE would decode zeros); `nil, "bad_trial"` (field 1 not numeric).
- **Differences from PE:** on purpose, PE replaces `classId` 0 with the player's class for trial 1 (`MyClassId`); the decoder is pure, so `classId` stays `0`.
- **Example:** `"1|5400|12|300|250|1|5000|0|61000|4|||1"` -> `{ trial = 1, score = 5400, rank = 12, total = 300, topPct = 2.5, personalBest = true, previousBest = 5000, reason = 0, elapsedMs = 61000, classId = 4, wavesCleared = 0, teamSize = 0, startWave = 1 }`.

<a id="ss-1262"></a>
## SS 1262 SEND_TRIAL_LEADERBOARD {: #ss-1262 }

- **Family / mode:** Trials, `event`. **PE:** `trials_service.lua:257-300` (CS 1264 request at `:112`).
- **Body:** sections separated by `;`. Section 1 is the header (`|` separated), the others are rows (`~` separated).
  - Header with **7 or more** fields: `trial|classFilter|season|seasonName|myRank|myBest|total`.
  - Header with **fewer than 7** fields (old server): `trial|season|seasonName|myRank|myBest|total`, and `classFilter` is `0`.
  - Row: `rank~name~class~score~teamSize`. Rows with fewer than 4 fields are skipped.
- **Returns:** `{ trial, classFilter, season, seasonName, myRank, myBest, total, rows }`.

| Field | Type | Default |
|---|---|---|
| `trial` | number | required |
| `classFilter` | number (0 = all) | `0` |
| `season` | number | `0` |
| `seasonName` | string | `""` |
| `myRank`, `myBest`, `total` | number | `0` |
| `rows[i].rank` | number | `0` |
| `rows[i].name` | string | `""` |
| `rows[i].class` | number | `0` |
| `rows[i].score` | number | `0` |
| `rows[i].teamSize` | number | `1` |

- **Rejections:** `nil, "bad_trial"` for an empty or non-string body or a non-numeric trial (also the reason when the header is empty, e.g. a body starting with `;`).
- **Differences from PE:** PE replaces `classFilter` 0 with `MyClassId()` for trial 1; here it stays as received. For trial 3 the server sends `classFilter` 0.
- **Example:** `"3|0|2|Season 2|5|900|40;1~Alice~4~1200~1;2~Bob~9~1100~2"` -> `{ trial = 3, classFilter = 0, season = 2, seasonName = "Season 2", myRank = 5, myBest = 900, total = 40, rows = { {rank=1, name="Alice", class=4, score=1200, teamSize=1}, {rank=2, name="Bob", class=9, score=1100, teamSize=2} } }`.

---

## Raid Finder

Source: `modules/raidFinder/raid_finder.lua` (`RF`). Fields are split on `|` with a plain find (`RF:786-799`), empty fields kept. Role masks: `2` tank, `4` healer, `8` damage. Fields are parsed as **integers** (`^%-?%d+$`); a non-integer is a rejection (PE would fall back to a previous value).

<a id="ss-1258"></a>
## SS 1258 SEND_RAID_FINDER_DATA {: #ss-1258 }

- **Family / mode:** RaidFinder, **`state`**: a full snapshot that the panel rereads on open; a late subscriber reads the last body. **PE:** handler `OnData` `RF:805`, registered `RF:868` (P:324). Requested by CS 1254.
- **Body:** `release|maxQueueable|maxTier|roles|classRoles|<map>,<lootable>,<total>;...`

| Field | Type | Meaning |
|---|---|---|
| `release` | integer | release counter |
| `maxQueueable` | integer | maximum queueable entries |
| `maxTier` | integer | highest tier |
| `roles` | integer mask | roles the player has selected (2 tank, 4 healer, 8 damage) |
| `classRoles` | integer mask | roles the class can take |
| `maps` | list | one `{ mapId, lootable, total }` per entry, in body order |

  Field 6 is split on `;`; each entry must match `^(%d+),(%d+),(%d+)$` (`mapId`, bosses still lootable this week, total bosses). Invalid entries are skipped silently, as in PE (`RF:815-819`). A missing field 6 gives an empty `maps`. Duplicate map ids are kept (PE keys by map id and would keep the last).
- **Rejections:** `nil, "corps non chaine"` (non-string); `nil, "champ N (name) non entier"` where `N` is 1-5 and `name` one of `release`, `maxQueueable`, `maxTier`, `roles`, `classRoles`.
- **Example:** `"5|1|11|14|10|533,2,15;603,0,14"` -> `{ release = 5, maxQueueable = 1, maxTier = 11, roles = 14, classRoles = 10, maps = { {mapId=533, lootable=2, total=15}, {mapId=603, lootable=0, total=14} } }`.

<a id="ss-1259"></a>
## SS 1259 SEND_RAID_FINDER_STATE {: #ss-1259 }

- **Family / mode:** RaidFinder, **`state`** (the player's queue state). **PE:** `OnState` `RF:823`, registered `RF:869` (P:325).
- **Body:** field 1 is the status; fields 2-7 are common to statuses 1-3; the rest depend on the status. All integers.

| Status | Meaning | Body |
|---|---|---|
| `0` | nothing | `0` (anything after is ignored) |
| `1` | in queue | `1\|map\|tier\|tank\|healer\|damage\|players\|soakLeft\|inRaid\|queuedSecs` |
| `2` | invitation | `2\|map\|tier\|tank\|healer\|damage\|players\|secondsLeft\|accepted\|total\|answered\|myRole\|refill` |
| `3` | in a formed raid | `3\|map\|tier\|tank\|healer\|damage\|players\|target\|searching\|leader\|searchSecs` |

| Field | Type / unit | Meaning |
|---|---|---|
| `status` | number 0-3 | see above |
| `map`, `tier` | number | raid map id, tier |
| `tank`, `healer`, `damage` | number | counts per role |
| `players` | number | players |
| `soakLeft`, `secondsLeft`, `queuedSecs`, `searchSecs` | number (seconds) | time values |
| `inRaid`, `answered`, `searching`, `leader`, `refill` | boolean | `value ~= 0` |
| `accepted`, `total` | number | invitation counters |
| `myRole` | number mask | the player's role (2/4/8) |
| `target` | number | target raid size (PE default 5) |

  `refill` is optional (status 2 only): absent or empty gives `false` (PE: `tonumber(f[13]) or 0`, `RF:834`). Unlisted fields are absent from the table (for example `soakLeft` only exists for status 1).
- **Rejections:** `nil, "corps non chaine"`; `nil, "statut inconnu"` (status missing, not an integer, below 0 or above 3; PE would treat it as "nothing"); `nil, "champ N (name) non entier"` (field `N` 2-12 is missing or not an integer); `nil, "champ refill non entier"` (field 13 present but not an integer).
- **Example:** `"3|533|2|2|3|5|10|10|0|1|0"` -> `{ status = 3, map = 533, tier = 2, tank = 2, healer = 3, damage = 5, players = 10, target = 10, searching = false, leader = true, searchSecs = 0 }`.

<a id="ss-1265"></a>
## SS 1265 SEND_RAID_FINDER_RESULT {: #ss-1265 }

- **Family / mode:** RaidFinder, `event`. **PE:** `OnResult` `RF:845`, registered `RF:870` (P:326). Answer to CS 1256 (join).
- **Body:** `OK` or `FAIL,<reason>`, matched with `^(%u+),?(.*)$` (uppercase letters, optional comma, rest).
- **Returns:** `{ ok = true }` for head `OK` (any rest is ignored); `{ ok = false, reason = <text or nil> }` for head `FAIL` (empty reason becomes `nil`). PE shows the reason in red in `UIErrorsFrame` and does nothing else.
- **Rejections:** `nil, "corps non chaine"`; `nil, "corps ni OK ni FAIL"` (any other head, an empty body, lowercase text). Because the comma is optional, `FAILED` is a rejection but `FAILx` is `FAIL` with reason `x`.
- **Example:** `"FAIL,Not eligible"` -> `{ ok = false, reason = "Not eligible" }`.

---

## Raid Lockout

<a id="ss-1292"></a>
## SS 1292 SEND_RAID_LOOT_LOCKOUTS {: #ss-1292 }

- **Family / mode:** RaidLockout, **`state`**: every message replaces the whole list, so a late subscriber must read the last one. **PE:** `modules/raidLockout/raid_lockout.lua:222` (guard `:221`, `wipe(locks)` `:223`; P:341). Pushed at login, on each new lockout and on `RequestRaidInfo()`. A lockout lasts until Tuesday 03:00 UTC (`:2-3`).
- **Body:** pairs `<encounterId>:<secondsRemaining>` separated by `;`, matched with `(%d+):(%d+)` anywhere in the body (everything not matching is ignored, as PE does). An empty body means no lockout (legal, not a rejection).
- **Returns:** `{ locks, remaining }`.
  - `locks`: list of `{ encounter = integer, seconds = integer }`, in body order (duplicates kept).
  - `remaining`: map `[encounter] = seconds`; with a duplicate, the last one wins (as in PE).
  - `seconds` is a plain duration in seconds. PE stores `GetTime() + seconds`; the decoder keeps the raw value, you must add your own clock.
- **Rejections:** `nil, "body is not a string"` only.
- **Example:** `"1087:86400;1088:3600"` -> `{ locks = { {encounter=1087, seconds=86400}, {encounter=1088, seconds=3600} }, remaining = { [1087]=86400, [1088]=3600 } }`; `""` -> `{ locks = {}, remaining = {} }`.

---

## Spec

Source: `modules/talents/talent_frame.lua`. CS 1300 and 1301 carry the same numbers as these SS (self-whisper), so the decoders can see their own echo.

<a id="ss-1300"></a>
## SS 1300 SEND_SPEC_TALENTS {: #ss-1300 }

- **Family / mode:** Spec, `event`. **PE:** `talent_frame.lua:1097-1107` (CS 1300 request `:1093`).
- **Body:** `specIndex|talentId:rank,talentId:rank,...`, matched with `^(%d+)|(.*)$`, then `(%d+):(%d+)` for each pair. Ranks start at 1. Malformed pairs are ignored, as in PE. An empty list (`"2|"`) is valid.
- **Returns:** `{ specIndex = number, ranks = { [talentId] = rank }, count = number }`. `count` is the number of **distinct** talent ids; a repeated id keeps its last rank and counts once.
- **Rejections:** `nil, "empty"` (empty or non-string); `nil, "no_spec"` (no `<digits>|` prefix). A CS echo such as `"2"` has no `|` and lands in `no_spec`.
- **Trap:** PE ignores the message when `specIndex` differs from the spec currently viewed; the decoder does not, so the subscriber must compare `specIndex` itself.
- **Example:** `"2|101:1,102:3"` -> `{ specIndex = 2, ranks = { [101]=1, [102]=3 }, count = 2 }`.

<a id="ss-1301"></a>
## SS 1301 SEND_TALENT_PLAN_RESULT {: #ss-1301 }

- **Family / mode:** Spec, `event`. **PE:** `talent_frame.lua:545-560` (CS 1301 sends the plan at `:587`).
- **Body:** `OK` (or `OK,...`) or `FAIL,reason,talentId`. The reason is read with `^FAIL,(%a+)` and the id with `^FAIL,%a+,(%d+)`. In PE only the reason `learn` has special handling; the other reasons map to PE's own error list, else "invalid".
- **Returns:** `{ ok = true }`, or `{ ok = false, reason = <letters>, talentId = <number or nil> }` (`talentId` is `nil` when no id follows).
- **Rejections:** `nil, "empty"` (empty or non-string); `nil, "bad_result"` for anything else (including `OKAY`, `FAIL` without letters after the comma, lowercase `fail,...`).
- **Differences from PE:** PE treats any body that is not `FAIL,<letters>` as success; the decoder only accepts `OK` / `OK,...` and `FAIL,<letters>...`. PE also ignores the message when no plan is being applied; the decoder does not.
- **Example:** `"FAIL,learn,4021"` -> `{ ok = false, reason = "learn", talentId = 4021 }`; `"OK"` -> `{ ok = true }`.

---

## Extraction

Source: `modules/extraction/extraction_service.lua` (`ES`). All `event`. SS 515 does not exist. `OK`/`FAIL` bodies: PE treats every body other than `OK` as a failure; the decoders **reject** a body that is neither `OK` nor `FAIL[,reason]`.

<a id="ss-510"></a>
## SS 510 SEND_AFFIX_EXTRACTION_RESULT {: #ss-510 }

- **PE:** `ES:47` (P:246). After `OK` PE requests the learned affixes (CS 313).
- **Body:** `OK` or `FAIL` or `FAIL,<reason>`. The reason is the second capture of `^([^,]+),(.+)$`, so it may contain commas and is `nil` when absent (`ES:50-52`).
- **Returns:** `{ ok = true }` or `{ ok = false, reason = <text or nil> }`.
- **Rejections:** `nil, "corps non chaine"`; `nil, "corps ni OK ni FAIL[,raison]"` (any other body, including `OK,x`, `FAIL,` and an empty body).
- **Example:** `"FAIL,No affix"` -> `{ ok = false, reason = "No affix" }`.

<a id="ss-511"></a>
## SS 511 SEND_AFFIX_EXTRACTION_INFO {: #ss-511 }

- **PE:** `ES:36` (P:247). Answer to CS 311.
- **Body:** the extraction cost in copper, read with `tonumber`.
- **Returns:** `{ cost = number }` (copper). Note `tonumber` also accepts forms like `" 12 "`, `0x10` or `1e3`.
- **Rejections:** `nil, "corps non chaine"`; `nil, "cout non numerique"` (including an empty body).
- **Example:** `"15000"` -> `{ cost = 15000 }`.

<a id="ss-512"></a>
## SS 512 SEND_AFFIX_APPLY_RESULT {: #ss-512 }

- **PE:** `ES:157` (P:248). Same body, returns and rejections as [SS 510](#ss-510): `{ ok = bool, reason = string or nil }`.
- **`pattern`:** unlike SS 510, a `FAIL` whose reason is `You need to be close to an Enchanted Anvil.` (colour codes and spaces at the ends removed) also has `pattern = "anvilTooFar"`. It means you are too far from the anvil: walk closer and try again. Other reasons have no `pattern`. SS 510 never sets `pattern`.
- **Example:** `"OK"` -> `{ ok = true }`; `"FAIL,You need to be close to an Enchanted Anvil."` -> `{ ok = false, reason = "You need to be close to an Enchanted Anvil.", pattern = "anvilTooFar" }`.

<a id="ss-513"></a>
## SS 513 SEND_LEARNED_AFFIXES {: #ss-513 }

- **PE:** `ES:120` (P:249). Answer to CS 313.
- **Body:** spell ids (integers) separated by commas; an empty body means none. PE reads `(%d+)` repeatedly and ignores ids missing from `AffixDatabase` (`ES:111-117`); **the decoder does not filter**.
- **Returns:** `{ spellIds = { n, ... } }` in body order (empty table for an empty body).
- **Rejections:** `nil, "corps non chaine"`; `nil, "caractere inattendu dans la liste d'ids"` if the body contains anything other than digits, commas and whitespace (a minus sign or a decimal point is rejected).
- **Example:** `"1001,1002, 1003"` -> `{ spellIds = { 1001, 1002, 1003 } }`.

<a id="ss-514"></a>
## SS 514 SEND_AFFIX_APPLY_INFO {: #ss-514 }

- **PE:** `ES:172` (P:250). Answer to CS 314. Same as [SS 511](#ss-511) but the number is the engraving cost in copper: `{ cost = number }`, same rejections.

<a id="ss-516"></a>
## SS 516 SEND_LEGENDARY_UPGRADE_INFO {: #ss-516 }

- **PE:** `ES:194` (P:254). Answer to CS 316.
- **Body:** `NONE`, or `tokenId,needed,held,nextEntry,label`, matched with `^(%d+),(%d+),(%d+),(%d+),(.+)$` (four integers and a text label, which may contain commas).
- **Returns:** `{ none = true }` or `{ none = false, tokenId, needed, held, nextEntry, label }` (the first four numbers, `label` a string), plus `bracket = floor(nextEntry / 1000000)` (the upgrade bracket of the next entry).
- **Rejections:** `nil, "corps non chaine"`; `nil, "corps ni NONE ni tokenId,needed,held,nextEntry,label"`.
- **Example:** `"4400,10,3,57,Mythic Echo"` -> `{ none = false, tokenId = 4400, needed = 10, held = 3, nextEntry = 57, label = "Mythic Echo" }`.

<a id="ss-517"></a>
## SS 517 SEND_LEGENDARY_UPGRADE_RESULT {: #ss-517 }

- **PE:** `ES:214` (P:255). Answer to CS 317.
- **Body:** `OK,<newEntry>` (integer) or `FAIL[,<reason>]`, matched with `^([^,]+),?(.*)$`.
- **Returns:** `{ ok = true, newEntry = number }` or `{ ok = false, reason = <text or nil> }` (an empty reason becomes `nil`; a reason may contain commas).
- **`pattern`:** a `FAIL` whose reason is `You need to be close to an Enchanted Anvil.` (after the colour codes and the spaces at the ends are removed) also has `pattern = "anvilTooFar"`. Other reasons have no `pattern`.
- **Rejections:** `nil, "corps non chaine"`; `nil, "OK sans entree numerique"` (`OK` with no numeric entry); `nil, "statut inconnu"` (any other status, including an empty body or `OK5`).
- **Example:** `"OK,58"` -> `{ ok = true, newEntry = 58 }`.

---

## Hardmode (Torment)

Source: `modules/torment/hardmode_service.lua` (`HS`). Each decoder reproduces PE's parsing: `tonumber` defaults are kept, and inputs that PE silently ignores are rejections here. Tier `1` is Normal.

<a id="ss-500"></a>
## SS 500 SEND_HARDMODE_DATA {: #ss-500 }

- **Family / mode:** Hardmode, **`state`** (current tier; a late subscriber reads the last body). **PE:** `HS:204` (P:236). Requested by CS 300.
- **Body:** one number, the current tier.
- **Returns:** `{ tier = tonumber(body) or 1 }`.
- **Rejections:** `nil, "body is not a string"`; `nil, "empty body (ignored by PE)"`.
- **Example:** `"4"` -> `{ tier = 4 }`; `"abc"` -> `{ tier = 1 }`.

<a id="ss-501"></a>
## SS 501 SEND_HARDMODE_SET_RESULT {: #ss-501 }

- **Family / mode:** Hardmode, `event`. **PE:** `HS:239` (P:237). Answer to CS 301.
- **Body:** `OK,<tier>` or `FAIL,<reason>`, matched with `^(%a+),(.+)$`. Any status other than `OK`, or a body without the pattern, is a failure (as in PE). The reason is free text.
- **Returns:** `{ ok = true, tier = tonumber(payload) or 1 }`, or `{ ok = false, reason = <payload> }`; `reason` is `nil` when the body did not match the pattern.
- **Trap:** a bare `"OK"` (no comma and tier) does not match the pattern, so it comes out as a **failure** with no reason.
- **Rejections:** `nil, "body is not a string"`; `nil, "empty body (ignored by PE)"`.
- **Example:** `"OK,3"` -> `{ ok = true, tier = 3 }`; `"FAIL,Not enough souls"` -> `{ ok = false, reason = "Not enough souls" }`.

<a id="ss-502"></a>
## SS 502 SEND_HARDCORE_TIER_UNLOCKED {: #ss-502 }

- **Family / mode:** Hardmode, `event`. **PE:** `HS:281` (P:241). Sent only when a rank is crossed (comment `HS:272-279`).
- **Body:** ascending ranks separated by commas, read with `%d+` (e.g. `"1"` or `"3,4"`).
- **Returns:** `{ ranks = { integers } }`. Every digit run counts, so `-3` gives `3` and `1.5` gives `1, 5`.
- **Rejections:** `nil, "body is not a string"`; `nil, "empty body (ignored by PE)"`; `nil, "no rank (ignored by PE)"` (no digits at all).
- **Example:** `"3,4"` -> `{ ranks = { 3, 4 } }`.

<a id="ss-503"></a>
## SS 503 SEND_INSTANCE_TORMENT {: #ss-503 }

- **Family / mode:** Hardmode, `event`. **PE:** `HS:326` (P:242). Sent on every map change.
- **Body:** the tier of the instance if it differs from the player's, otherwise `0`.
- **Returns:** `{ tier = tonumber(body) or 0, foreign = tier > 0 }`. An empty body is `0` (PE does not ignore it).
- **Rejections:** `nil, "body is not a string"` only.
- **Example:** `"5"` -> `{ tier = 5, foreign = true }`; `"0"` -> `{ tier = 0, foreign = false }`.

<a id="ss-504"></a>
## SS 504 SEND_HARDMODE_GM_STATE {: #ss-504 }

- **Family / mode:** Hardmode, `event`. **PE:** `HS:227` (P:243). Sent with SS 500 and on `.gm on` / `.gm off`.
- **Body:** `0` player, `1` GM account with `.gm off`, `2` GM account with `.gm on`.
- **Returns:** `{ state = tonumber(body) or 0 }` (an empty body gives `0`).
- **Rejections:** `nil, "body is not a string"` only.
- **Example:** `"2"` -> `{ state = 2 }`.

---

## Toolbelt

Source: `modules/toolbelt/toolbelt_service.lua` (`TS`).

<a id="ss-1270"></a>
## SS 1270 SEND_TOOLBELT_STATE {: #ss-1270 }

- **Family / mode:** Toolbelt, **`state`** (the belt's state; a late subscriber reads the last body). **PE:** handler `TS:242`, `ParseState` `TS:57-92` (P:337). Requested by CS 1270.
- **Body:** `key:value` fields separated by `|`. Parts are split with `([^|]+)` and read with `^(%w+):(.*)$`; parts that do not match are ignored; a duplicate key keeps the last value. An **empty body is accepted** and gives all false / default values (as in PE).
- **Keys:**

| Key | Becomes | Type / unit | Default |
|---|---|---|---|
| `bank` | `owned.bank` | boolean (`"1"` = owned) | `false` |
| `vendor` | `owned.vendor` | boolean | `false` |
| `loot` | `owned.loot` | boolean | `false` |
| `mail` | `owned.mail` | boolean | `false` |
| `ah` | `owned.auction` | boolean | `false` |
| `gbank` | `owned.guildBank` | boolean | `false` |
| `cb` | `owned.callboard` | boolean | `false` |
| `anvil` | `owned.anvil` | boolean | `false` |
| `forge` | `owned.forge` | boolean | `false` |
| `on` | `loot.on` | boolean (0/1) | `false` |
| `q` | `loot.minQuality` | number, minimum quality | `0` |
| `t` | `loot.classMask` | number, item-class mask | `4294967295` |
| `d` | `loot.destroy` | boolean (0/1) | `false` |
| `dq` | `loot.destroyMaxQuality` | number, maximum destroyed quality | `0` |
| `dt` | `loot.destroyClassMask` | number, item-class mask | `4294967295` |
| `repair` | `repairCost` | number (copper) | `0` |
| `ways` | `waystones` | `slot=id,slot=id`, read with `(%d+)=(%d+)` | `{}` |

- **Returns:** `{ owned = {...9 booleans}, loot = {...6 fields}, repairCost, waystones = { [slot] = checkpointId } }`. Booleans are true only for the exact string `"1"`.
- **Shortcut:** to test one tool without a decoder, call `EbonAPI.Toolbelt.Owned("anvil")` (`"vendor"`, `"loot"` and `"anvil"` only). It returns `true` or `false` from the `owned` table above, or `nil` for any other name, when ProjectEbonhold is not loaded, or before the belt state is known (`Server/Toolbelt.lua:49-60`).
- **Rejections:** `nil, "body is not a string"` only.
- **Example:** `"bank:1|vendor:1|on:1|q:2|repair:350|ways:1=12,2=15"` -> `owned.bank = true, owned.vendor = true` (others false), `loot = { on = true, minQuality = 2, classMask = 4294967295, destroy = false, destroyMaxQuality = 0, destroyClassMask = 4294967295 }`, `repairCost = 350`, `waystones = { [1]=12, [2]=15 }`.

<a id="ss-1271"></a>
## SS 1271 SEND_TOOLBELT_RESULT {: #ss-1271 }

- **Family / mode:** Toolbelt, `event`. **PE:** `TS:257-297` (P:338). Answer to the toolbelt requests (CS 1271-1281).
- **Body:** fields separated by commas. PE splits `body .. ","` with `([^,]*),` so each field ends in a comma and empty fields are kept (a plain `([^,]*)` shifts fields in WoW's Lua 5.1). The first field is the `kind`.

| Body | Returns |
|---|---|
| `SELL,<n>,<copper>` | `{ kind = "SELL", count, copper }` |
| `REPAIR,<spent>,<remaining>` | `{ kind = "REPAIR", spent, remaining }` (copper) |
| `GBANK` | `{ kind = "GBANK" }` |
| `FORGE,<seconds>` | `{ kind = "FORGE", seconds }` |
| `FAIL,<what>,<reason>` | `{ kind = "FAIL", what, reason }` (strings, `nil` if absent) |
| anything else, or empty | `{ kind = <first field>, raw = <whole body> }` |

  Numbers are `tonumber(x) or 0` (as in PE). `FAIL` reasons seen in PE (`TS:247`): `locked` (not unlocked on this character, sold in the shop), `dead`, `goldcap` (too much gold to sell), `invalid` (bad waystone slot), `empty` (empty waystone slot), `refused` (cannot travel now), `noguild`. `FAIL,WAYSTONE,locked` means the account has not discovered that waystone (`TS:293`).
- **Rejections:** `nil, "body is not a string"` only. An unknown or empty kind is **not** rejected (PE does nothing and raises no error): you get the `raw` body.
- **Example:** `"SELL,12,53000"` -> `{ kind = "SELL", count = 12, copper = 53000 }`; `"FAIL,WAYSTONE,locked"` -> `{ kind = "FAIL", what = "WAYSTONE", reason = "locked" }`; `"HELLO"` -> `{ kind = "HELLO", raw = "HELLO" }`.

---

## See also

- [Server decoders (catalogue home)](decoders.md)
- [Decoders guide](../guides/decoders.md)
- [Opcodes](opcodes.md)
- [Echoes decoders](decoders-echoes.md), [run decoders](decoders-run.md), [world decoders](decoders-world.md)
- [Handle reference](handle.md), [Events](events.md)
