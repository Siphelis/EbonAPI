# Events catalog

Every event EbonAPI emits. Subscribe with `api:On(event, fn)`: the callback receives the event name first, then the arguments listed here, up to six. A sticky event keeps its last value: a function that subscribes later gets it at once. Each group links to its guide.

## Lifecycle

Guide: [Events and tickers](../guides/events.md).

| Event | Arguments | Sticky | Fires when |
| --- | --- | --- | --- |
| `READY` | version | yes | after the player logs in, once EbonAPI's services are enabled |
| `FEATURE_CHANGED` | name, available | no | a ProjectEbonhold feature appeared or disappeared. After login, EbonAPI reports each feature once, present or not. Features are checked at login and at each `PLAYER_ENTERING_WORLD` (twice: at once, and a moment later), not in between |
| `EBONHOLD_READY` | features | yes | once per session, after the first `PLAYER_ENTERING_WORLD` has been handled: ProjectEbonhold's frames built late, such as `ProjectEbonholdPerkFrame`, exist. `features` is a copy of the feature table. See [ProjectEbonhold](../guides/ebonhold.md#when-the-features-are-checked) |

## Connection

Guide: [Connecting your addon](../guides/connection.md).

| Event | Arguments | Sticky | Fires when |
| --- | --- | --- | --- |
| `ADDON_CONNECTED` | addon name | no | an addon got its handle for the first time. The addons connected earlier are in `EbonAPI:AddonNames()` |

## Interface

Guide: [Interface](../guides/interface.md).

| Event | Arguments | Sticky | Fires when |
| --- | --- | --- | --- |
| `PARAMETER_CHANGED` | name, value | no | the player changed an appearance parameter in the EbonAPI window, or reset the parameters: once for each parameter that had a value of the player, with the skin's value. `value` is the value the player sees: their own, else the skin's. Not fired by `api:SetParameter`, nor when the skin changes |
| `EDIT_MODE` | open | no | ProjectEbonhold's Edit Mode was opened (`true`) or closed (`false`), once a frame was added to it. See [`EbonAPI.EditMode`](modules.md#ebonapieditmode) |
| `MINIMAP_DISPLAY` | addon name, display | no | the place of a minimap button changed: `display` is `"BUTTON"`, `"GROUP"` or `"HIDDEN"` |
| `OPTIONS_CHANGED` | addon name | no | an addon registered its options with `api:Options`, or called `api:RefreshOptions` |
| `WINDOW_PAGE` | owner, key | no | a page of the EbonAPI window was shown. `owner` is `"EbonAPI"` or the name of the addon whose tab it is, `key` the page, such as `"modules"`. EbonAPI uses it to retire its modules notification once the **Modules** page was seen |
| `WINDOW_STACKED` | frame | no | a window moved in front of the others or behind them, and its frame strata or its frame level changed: `frame` is the window. Your own children of the window moved with it; read its level again if you keep one in a variable |
| `CALLBOARD_UI_CREATED` | frame | yes | ProjectEbonhold built the window of its Hero's Call Board (`EbonholdCallboardFrame`), at its first opening of the session: `frame` is the window. It fires whether the skin dresses the board or not. See [Dressing the Hero's Call Board](../guides/skins.md#dressing-the-heros-call-board) |
| `CALLBOARD_UI_REFRESHED` | frame | no | ProjectEbonhold refreshed the window of the board (a new board, `QUEST_LOG_UPDATE`, a tab or a row clicked, an opening), the window being shown, and EbonAPI dressed it again: what you place on the window after this event sits on the window as the player sees it. It also fires each time EbonAPI dresses the shown window again without a refresh (a change of the palette) or takes the dress off, since the dress can move the rows and set the height of the list. It fires whether the skin dresses the board or not, and also while the dress is cut |
| `CALLBOARD_COMPACT_REFRESHED` | frame | no | ProjectEbonhold refreshed the compact window of its Hero's Call Board while it is shown: `frame` is that window |
| `CALLBOARD_VOLET_CHANGED` | the open group key (`string`), or `false` when all are closed | no | the open group of the list of the Hero's Call Board changed, by a click of the player or by `api:BoardVoletSet`. See [Skins: the open group of the list](../guides/skins.md#the-open-group-of-the-list) |
| `TREE_UI_CREATED` | frame | yes | the skill tree window was built, at its first opening of the session: `frame` is the window |
| `TREE_UI_DRESSED` | surface, bottomFrame | yes | EbonAPI dressed the skill tree window (a first time, or again after the dress was cut): `surface` is the dressed area and `bottomFrame` the bottom bar. Place what you add to the tree after this event |
| `TREE_UI_UNDRESSED` | | yes | EbonAPI took the dress off the skill tree window |

## Problems

| Event | Arguments | Sticky | Fires when |
| --- | --- | --- | --- |
| `PROBLEM` | addon name, problem | no | a problem was reported to the error display (a bug, a rejected message, a repair). `problem` is the problem entry: `problem.addon`, `problem.code`, and for a repair or a rejection its `class` |
| `PROBLEM_OPEN` | addon name, key | no | the **Problems** page was opened on one problem. `key` is the problem's key |
| `PROBLEM_CLOSED` | addon name, code | no | a problem left the list: it was repaired, or the list was cleared (once for each problem) |
| `ERRORS_SHOWN` | shown | no | the player changed **Show errors** in the **Problems** page: `shown` is `true` or `false`. See [Logging: what the player sees](../guides/logging.md#what-the-player-sees) |

## Quest log

Guide: [Quest log](../guides/quest-log.md).

| Event | Arguments | Sticky | Fires when |
| --- | --- | --- | --- |
| `QUEST_ABANDONED` | questID, title | no | a quest of a batch started by **Abandon (n)** or `api:AbandonQuests` left the log; `title` is for display only |
| `QUESTS_ABANDON_DONE` | abandoned, failed | no | a batch ended: two lists of questIDs, in the order of the batch; a quest still in the log 3 seconds after its abandon is in `failed` |

## Server

Guide: [Server](../guides/server.md).

| Event | Arguments | Sticky | Fires when |
| --- | --- | --- | --- |
| `SERVER_RUN_DATA` | run | yes | the server sent the run data (opcode 13). Each event carries its own copy: a table you keep is never changed by a later message |
| `SERVER_ASH` | ash | yes | the Soul Ashes changed, or were received for the first time (opcodes 15 and 3). Not fired when they did not change. Each event carries its own copy of `ash` |
| `SERVER_POOLS` | pools | yes | a message carrying the pools (`shard`, `essence`, `artisan`, each `spendable` and `banked`) arrived (opcodes 15 and 3). Each event carries its own copy of `pools`; read them also with `State.GetPools()` |
| `SERVER_MULTIPLIER` | number | yes | the server sent the multiplier (opcode 14), every time. An empty message is ignored; a message that is not a number is rejected |
| `SERVER_BUILDS` | builds | yes | the server sent the build list (opcode 540): live loadouts and wishlists. An empty list means loadouts are off: `builds.enabled` is `false` and `builds.slots` is empty |
| `SERVER_BUILD_ACTIVE` | slot, builds, design | yes | the server sent the active loadout (opcode 542) as `<slot>|<design>`. `slot` is the active live loadout. `builds` is a new table with `active` and `design` updated: the table sent by `SERVER_BUILDS` is never changed. `design` is the highlighted wishlist, `0` for none. Nothing fires, and nothing is kept, while no build list was received; a body that is not `<slot>|<design>`, or a slot the build list does not hold, is rejected. A subscriber that comes late to `SERVER_BUILDS` gets the list as it was received, and `State.GetBuilds()` holds the current one |
| `SERVER_LOADOUT` | loadout | yes | the server sent the loadouts (opcode 3), right after `SERVER_ASH` when the amounts changed |
| `SERVER_CALLBOARD` | board, problem | yes | the server sent the Hero's Call Board (opcode 1240). `board` is `nil` when the body is empty and no board was known yet: the server turned the board off, and a late subscriber then gets `nil` too. An empty body that arrives while a board is known is ignored and fires nothing; so is a body that is not text, which is only counted as rejected. `board` is `nil` and `problem` says what is not recognized, in English, when EbonAPI does not recognize the board (see [Server: the form EbonAPI reads](../guides/server.md#the-form-ebonapi-reads)); `problem` is `nil` otherwise. Every subscriber gets the same copy: sort a list of your own, never `board.quests` |
| `SERVER_CALLBOARD_RESULT` | result | no | the server answered an accept or a claim at the Hero's Call Board (opcode 1241): `result.ok`, `result.op` (`"accept"` or `"claim"`) and the fields of the answer. A body that is not an answer, such as the player's own request coming back, fires nothing |
| `SERVER_PORTALS` | none | no | the list of torment portals changed (SS 1294, 1295, 1296 or 1297); read it with `Ebonhold.OpenPortals()` |
| `SERVER_PORTAL_USED` | id | no | a torment portal was used (SS 1297); `id` is the portal number. The portal has already left `Ebonhold.OpenPortals()`, and `SERVER_PORTALS` fires right after this event |
| `SERVER_PORTAL_ENTERED` | id | no | the player goes into a Demonic Portal: SS 1297 arrived, or the portal closed (SS 1295) less than 100 yards away. Fires before `SERVER_PORTAL_USED` and `SERVER_PORTALS`. Read the state with `Ebonhold.InPortal()` |
| `SERVER_PORTAL_LEFT` | id, fought | no | the player is out of the portal. The server sends no message for this. EbonAPI reads the end of the fight in the countdown the server shows (`CHAT_MSG_RAID_BOSS_EMOTE`, the number of seconds left). After that end, it fires the event one second after a right-click on an object or a friendly NPC that gives no loot, Soul Ashes or Orb charge (the portal out; a conversation or a cast is waited for), more than 40 yards away, or 30 seconds later at the latest. At any time it also fires on death, more than 100 yards away or on another continent. When no countdown was seen, the click counts out of combat, and the limit is five minutes. `fought` is `nil` when the player never fought: another player opened the portal, and the event comes after five seconds |
| `SERVER_RESULT` | kind, ok, problem | no | the server answered an action of the player. `kind` is `"build"` (opcode 541), `"tree"` (6), `"pick"` (1000), `"freeze"` (104) or `"prestige"` (1201). `ok` is `true` when the server accepted, and `problem` is `nil`; otherwise `ok` is `false` and `problem` is a refusal object (`SERVER.BUILD_REFUSED`, `SERVER.TREE_REFUSED`, `SERVER.PICK_REFUSED`, `SERVER.FREEZE_REFUSED`, `SERVER.PRESTIGE_REFUSED`) with the facts of the refusal and a `why` sentence in the player's language. A body of the wrong form fires nothing and is reported as `SERVER.BODY_REJECTED` |
| `SERVER_OFFER` | offer | yes | the echoes on offer changed (opcode 16). Decoded only on request: see [Echo state](../guides/echo-state.md). Fires after `State.WatchEchoes()` or a first getter call, once per valid message, and once at once when a value is already held |
| `SERVER_PERKS` | perks | yes | the owned echoes changed (opcode 18): `{ maxSlots, owned, locked }`. Same condition as `SERVER_OFFER` |
| `SERVER_ORBS` | orbs | yes | the orb charges changed (opcode 1220). Same condition |
| `SERVER_CATALOG` | catalog | yes | the discovered-echo catalog changed (opcode 530). Same condition |
| `CLIENT_ORB_SPEND` | spend | no | the client sent an orb spend (client opcode 1221, `REQUEST_ORB_CONSUME`, body `<orbs>\|<id>[,<id>...]`): `{ orbs, spellIds = {...}, total = orbs * #spellIds }`. Fires for any sender seen by `CLIENT_MESSAGE`, EbonBuilds' spends included. A body of another form fires nothing and is reported as `ECHOES.CLIENT_BODY`. See [Echo state](../guides/echo-state.md#pending-pick-and-orb-spending) |
| `CLIENT_ECHO_GESTURE` | gesture | no | the client sent a gesture on the echo offer: pick (opcode 17), freeze (207), banish (203), reroll (27), orb reroll (1222) or souvenir refused (349): `{ gesture, index, spellId, cards = {...}, by, orb, specDraw }`. `by` is `"player"`, `"addon"` (sent through `EbonAPI.Actions` or the queue) or `"ebonhold"` (ProjectEbonhold's auto-accept of a loadout echo). See [Echo state](../guides/echo-state.md#client_echo_gesture) |
| `SERVER_PICK_RESULT` | result | no | the server answered an echo pick (opcode 1000): `{ ok, count, spellId }`. `ok` is `count > 0`; `spellId` is the pick that was waiting (`State.GetPendingPick()` just before it was cleared), or `nil` when none was seen. `SERVER_RESULT` with kind `"pick"` still fires as before. See [Echo state](../guides/echo-state.md#pending-pick-and-orb-spending) |
| `CLIENT_MESSAGE` | opcode, body, origin | no | a message went to the server. `origin` is `"service"` when ProjectEbonhold's own sender sent it (`sendToServer(opcode, body)`), or `"queue"` when it left EbonAPI's queue. Fired after the original call ran and after the `api:OnClient` functions of that opcode; `body` is `""` when none was sent. A message of the queue is reported once, with its whole body, when its last part has left, never a part. See [Client messages](../guides/client-messages.md) |
| `SERVER_MESSAGE` | opcode, body, sender | no | any complete message from the server arrived, after the listeners of its opcode ran, whether EbonAPI parses it or not. It is not fired for a message the client has just sent |
| `STREAM_TIMEOUT` | opcode, id, received, total | no | a multi-part server message was dropped because no new part arrived within 20 seconds. `id` is a text, `received` and `total` count parts |
| `AFFIXES_CHANGED` | | no | the affixes may have changed: after the equipped pieces changed, after the bags changed, after an affix was engraved, or after the learned affixes were received. Several changes close together give one event, 0.2 seconds after the last one |
| `BUILD_SLOTS_CHANGED` | | no | the server sent a build list (`SERVER_BUILDS`). The event carries no argument: read the slots in the subscriber with `EbonAPI.BuildSlots.GetServerSlots()` |
| `CRAFT_CHANGED` | none | no | a series of `EbonAPI.Crafts` started, created an item, was asked to stop or ended. Read `EbonAPI.Crafts.run` in the subscriber. See [Server data](server-data.md#event-craft_changed) |
| `TALENT_SPEC` | index | no | the server sent the talents of one of the player's specializations, 1 to 5, after a call to `EbonAPI.Talents.SpecRanks(index)` that returned `nil`: call it again to read them |

The fields of `run`, `ash`, `pools`, `builds` and `loadout` are described in the [Server guide](../guides/server.md#parsed-events), those of `board` and `result` in [Call Board](../guides/server.md#call-board). The fields of `offer`, `perks`, `orbs` and `catalog` are in [Echo state](../guides/echo-state.md). Nothing is decoded unless it is asked for: see [Decoders](../guides/decoders.md).

## Channel and whispers

Guides: [Channel](../guides/channel.md) and [Whispers](../guides/whispers.md).

| Event | Arguments | Sticky | Fires when |
| --- | --- | --- | --- |
| `CHANNEL_JOINED` | channel index | yes | the shared channel is joined, the first time and after each loss. The held value is cleared when the channel is lost |
| `CHANNEL_LOST` | | no | the game dropped the channel. Only fired when it was joined. EbonAPI joins again |
| `PEER_OFFLINE` | player name, lines dropped | no | the game reported a player you whispered in the last 5 minutes as not found, outside the 60 seconds that follow an earlier report. `player name` is written as the game reports it. `lines dropped` is the number of whispers to that player that were waiting and were discarded |
| `PLAYERS_CHANGED` | none | no | EbonAPI learned who runs it, or the version or modules of a player. Read them with `EbonAPI:PlayerInfo(name)`. See [Versions](../guides/versions.md#who-runs-what) |
| `SEND_FAILED` | kind, a, b | no | the game refused a queued line. `kind` is `"server"`, `"channel"` or `"whisper"`. `a` is the text of the line that was refused. For `"server"` it is the opcode and body together, and for `"channel"` it is one part of your message, not your `body`. For `"whisper"` it is the prefix. `b` is the target for `"whisper"`, and `nil` otherwise |

## Sharing

Guide: [Sharing](../guides/sharing.md).

| Event | Arguments | Sticky | Fires when |
| --- | --- | --- | --- |
| `SHARE_RECEIVED` | addon, name, state, sender | no | a dataset from another player was accepted and stored, for any addon. A state equal to yours is refused, and so is one your share rule refuses. Fired after `SHARE_KEY_CHANGED` when the key changed |
| `SHARE_KEY_CHANGED` | addon, name, state | no | a key was created, changed or removed on this player, by a call or by a dataset received from another player. `state` is `nil` when the key was removed |
| `QUEST_SPOTS_CHANGED` | none | no | the known places of the quest targets changed: a creature died near the player, the instance was reset, or a place came from another player |
| `TALENTS_SHARED` | none | no | the shared talent trees or glyphs of the player's class changed: read `EbonAPI.Talents.Trees()` and `EbonAPI.Talents.GlyphSets()` again |
| `AFFIX_LOOT_CHANGED` | none | no | the known places where affixes drop changed, by the player's own loot or by the loot of another player. EbonBuilds draws its icons on the world map again |

## Versions

Guide: [Versions](../guides/versions.md).

| Event | Arguments | Sticky | Fires when |
| --- | --- | --- | --- |
| `UPDATE_AVAILABLE` | addon name, latest, own, url | no | a newer release of an addon this player runs is known, and the player has not answered the notice since the character connected; at most once per version at each load, so it can be sent again after a reload. A notice with a button to the link is shown first, where the alerts appear, once the player is in the world (after combat if the player is fighting); nothing goes to the chat. `url` is `nil` when the addon gave none |

## Echo profile

Guide: [Echo profile](../guides/echo-profile.md).

| Event | Arguments | Sticky | Fires when |
| --- | --- | --- | --- |
| `PROFILE_SLOTS` | sender, class, slots | no | another player announced which build slots they hold on the shared channel. `class` is a number from 1 to 10, `slots` a list of slot numbers |
| `PROFILE_BUILD` | sender, class, slot, hash, echoes, locked | no | another player announced one build, and its signature (`hash`) matched. A text that fails the check fires nothing |
| `PROFILE_BANS` | sender, class, hash, lists | no | another player announced their ban lists, and the signature matched |

A player's builds and ban lists for your own addon should still travel as a shared dataset, with `SHARE_RECEIVED` (see [Sharing](../guides/sharing.md)).

## Your own events

`api:Emit(name, ...)` reaches every addon. Prefix the name with your addon name in capitals, and declare it sticky with `EbonAPI:DeclareSticky(name)` before the first `Emit` if late subscribers should get the last value.
