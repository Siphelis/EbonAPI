# Handle

Every method of the handle returned by `EbonAPI:NewAddon`, grouped by service, followed by the global functions. Each group links to its guide. In the tables, `?` marks an optional argument, and "Raises when" lists the cases where the call stops with an error. The error messages are in [Errors](errors.md). The words sticky, opcode, op, prefix, dataset and stream are explained in the [Glossary](glossary.md).

## Getting the handle

| Function | Returns | Raises when |
| --- | --- | --- |
| `EbonAPI:NewAddon(name, major?, minor?, options?)` | the handle for `name`. The same name always gives the same handle. Returns `nil` when EbonAPI is older than `major.minor`, and shows a notification on screen that says so. `major` defaults to EbonAPI's major version and `minor` to `0`. A lower `major` is accepted, and the patch number is never compared. `options`: see [Connecting your addon](../guides/connection.md) | `name` is not 1 to 32 letters, digits or `_`, `major` or `minor` is given and is not a number, or an option is invalid |
| `api:GetName()` | the addon name | never |
| `api:IsReady()` | `true` after `READY` | never |

## Lifecycle and events

Guide: [Events and tickers](../guides/events.md).

| Method | Returns | Raises when |
| --- | --- | --- |
| `api:On(event, fn)` | `true`, or `false` if your addon already subscribed this `fn` to this event. `fn` is called as `fn(event, a, b, c, d, e, f)`. If the event is sticky and holds a value, `fn` is called at once, inside the `On` call | `event` is not a string or `fn` is not a function |
| `api:Off(event, fn?)` | `true` if something was removed. Without `fn`, it removes all your subscriptions to that event | never |
| `api:OffAll()` | nothing. Removes everything your handle registered, in every service: events, WoW events, tickers, one-shot timers, ProjectEbonhold hooks (made transparent), server, channel and whisper listeners, and your share rule | never |
| `api:Emit(event, a?, b?, c?, d?, e?, f?)` | the number of callbacks called, across all addons. An event carries up to six arguments after its name | never. An error inside a callback is reported and the next callback still runs |
| `api:LastValue(event)` | the six values held by a sticky event (the unused ones are `nil`), or `nil` when it holds nothing | never |
| `api:HasFeature(name)` | `true` when the ProjectEbonhold feature is present | never |
| `api:OnEvent(event, fn)` | `true`, or `false` if your addon already registered `fn` for this WoW event. Another addon can register the same `fn`. `fn` receives the event's arguments, without the event name. An error inside `fn` is reported and the other functions still run | `event` is not a string or `fn` is not a function |
| `api:OffEvent(event, fn)` | `true` if something was removed. It removes only your registration | never |
| `api:Tick(id, every, fn)` | `true`. A ticker with the same `id` in your addon is replaced, and its countdown restarts when `every` is different. `fn(every)` runs about every `every` seconds, starting after one full interval | `id` is not a string, `fn` is not a function, or `every` is not a number above `0` |
| `api:Untick(id)` | `true` if the ticker existed | `id` is not a string |
| `api:After(id, delay, fn)` | `true`. Runs `fn()` once, about `delay` seconds later. A pending timer with the same `id` in your addon is replaced | `id` is not a string, `fn` is not a function, or `delay` is not a number above `0` |
| `api:CancelAfter(id)` | `true` if a pending timer was removed | `id` is not a string |

## Logging

Guide: [Logging](../guides/logging.md).

| Method | Returns | Raises when |
| --- | --- | --- |
| `api:Print(...)` | nothing. Any number of values, joined with one space, shown as a notification on screen and recorded in the trace | never |
| `api:Success(...)` | nothing. Like `api:Print`, in the success color | never |
| `api:Warn(...)` | nothing. A notification in the warning style, also recorded in the trace | never |
| `api:Error(...)` | nothing. Shown in the game's error frame (`UIErrorsFrame`) as `[MyAddon] text`, and recorded in the trace | never |
| `api:Trace(kind, a?, b?)` | nothing. Records one line of kind `kind` in the trace for your addon, never on screen | `kind` is not a non-empty string (`api:Trace: kind must be a non-empty string`) |
| `api:Debug(...)` | nothing. Written to the trace only, never on screen, while debug is on for your addon or for all addons | never |
| `api:SetDebug(enabled)` | the same as `api:IsDebug()` returns right after the change: `true` when debug is on for your addon or for all addons | never |
| `api:IsDebug()` | `true` when debug is on for your addon or for all addons | never |

## Storage

Guide: [Storage](../guides/storage.md).

| Method | Returns | Raises when |
| --- | --- | --- |
| `api:DB(defaults?)` | your store, the same table on every call. `defaults` is `{ account = {...}, character = {...} }` | `defaults` is given and is not a table, or its `account` or `character` part is given and is not a table. The error comes at the call, before any store exists |

The store gives you `db.account` and `db.char`, and these methods:

| Method | Returns | Raises when |
| --- | --- | --- |
| `db:CharacterKeys()` | sorted list of the character keys (`Name-Realm`) known to your store | never |
| `db:CharacterAt(key)` | the saved table of that character, or `nil` | never |
| `db:ResetCharacter()` | `true` after emptying the current character's data and applying your defaults again. `db.char` and `db.account` stay the same tables. `false` when the character is not known yet | never |
| `db:MigrateOnce(key, legacy, fn)` | `false` when the migration was already done, when `fn` failed or when `fn` returned `nil` or `false` (it runs again next time). Otherwise `true` and the result of `fn`, which is called as `fn(db, legacy, characterName, characterKey)` | `key` is not a string or `fn` is not a function |
| `db:MigrateOncePerCharacter(key, legacy, fn)` | the same, once per character. `false` without running anything while the character is not known yet | the same as `MigrateOnce` |
| `db:IsMigrated(key, perCharacter?)` | `true` when that migration is done. Pass `true` to ask about the current character | `key` is `nil` |

## Localization

Guide: [Localization](../guides/localization.md).

| Method | Returns | Raises when |
| --- | --- | --- |
| `api:Locale(translations)` | your live `L` table. `translations` is `{ [languageCode] = { KEY = "text" } }`. Entries that are not tables are ignored. A second call adds keys and replaces the ones that exist, and never removes any | `translations` is not a table |
| `api:L()` | the same table, or `nil` if `api:Locale` was never called | never |
| `api:Localized(widget, key)` | the widget, with its text bound to the key | `key` is not a string, or `widget` has no `SetText` method |
| `api:GetLanguage()` | the active language code | never |

## Interface

Guide: [Interface](../guides/interface.md).

| Method | Returns | Raises when |
| --- | --- | --- |
| `api:Options(options)` | the same options table, drawn in the EbonAPI window. A second call replaces the first tree | `options` is not a valid options table |
| `api:RefreshOptions()` | nothing. The window redraws your options | never |
| `api:OpenOptions(key?)` | the EbonAPI window, open on your tab or on the group `key`. An unknown or hidden `key` opens your main page | your addon has no options yet |
| `api:GetParameter(name)` | the value that applies to your addon: the player's, else the one you set with `api:SetParameter`, else the skin's | `name` is not one of the eight parameters |
| `api:GetParameters()` | a new table, parameter name to value, with the same rule | never |
| `api:SetParameter(name, value)` | the value that applies after the change. The player's own value always wins, so it can differ from `value`. Pass `nil` to remove your value. `PARAMETER_CHANGED` is not emitted | `name` is unknown or `value` is not valid for it |

The eight parameters are `background`, `accent`, `scale`, `opacity`, `shadow`, `corners`, `tabs` and `locked`. Their ranges are in [Limits](limits.md#interface).

## Connection

Guide: [Connecting your addon](../guides/connection.md).

| Method | Returns | Raises when |
| --- | --- | --- |
| `api:Link()` | the project link of your addon: the `url` option, or the `url` of your latest valid `api:Version` call, or `nil` | never |
| `api:Icon()` | the full path of your icon, built from the `icon` option, or `nil` | never |
| `api:OpenLink(url)` | `"open"` when the game opens the address, `"copy"` when it copies it, or `nil` when it can do neither, or when the game's function failed (the error is reported, not raised) | `url` is not a non-empty string |
| `api:LinkMethod()` | `"open"`, `"copy"` or `nil` | never |
| `api:LinkTip()` | the sentence that explains the method, in the player's language, or `nil` | never |

## Kit

Guide: [Kit](../guides/kit.md). Every element: [Elements](elements.md).

| Method | Returns | Raises when |
| --- | --- | --- |
| `api:Window(id, fields?)` | the window `id` of your addon. The same `id` gives the same window, and the fields of later calls are ignored | `id` is not a string of letters, digits and `_`, `fields` is not a table, or a field is invalid, for example `scroll` is not `NONE`, `VERTICAL`, `HORIZONTAL` or `BOTH`. See [Errors](errors.md) |
| `api:Create(kind, parent?, fields?)` | a new element. Without `parent`, it is placed on the screen | `kind` or `fields` is invalid. Every field is checked before the element is built, see [Errors](errors.md) |
| `api:Elements()` | sorted list of the element kinds | never |
| `api:RefreshUI()` | nothing. Refreshes every element of your addon | never |
| `api:Dialog(fields)` | the dialog. There is one dialog at a time: opening one cancels the open one | `fields` is not a table, a choice is not a table, or `content` is not a function |
| `api:Confirm(text, onYes?, onNo?)` | the dialog, with **Yes** and **No** | never |
| `api:Prompt(text, default?, onAccept?, onCancel?)` | the dialog, with a text field that starts with `default` | never |
| `api:Copy(text, title?)` | `true` when the text is in the clipboard, `false` when the client cannot copy by itself and `api:CopyBox` was opened | never |
| `api:CopyBox(text, title?)` | the dialog, with the text in a field the player can select and copy | never |
| `api:OpenMenu(items, anchor?)` | `true`, or `false` when `items` is not a table. Without `anchor`, the menu opens at the cursor, and a menu that is already open closes first. A click outside the menu closes it | never |
| `api:Notify(text, fields?)` | the notification | `fields` is given and is not a table |
| `api:GetShortcut(id)` | the key of a shortcut, or `nil` | never |
| `api:SetShortcut(id, key)` | `true` when saved, `false` when your saved data is not ready yet. `key` `nil` clears the shortcut | `id` is not letters, digits and `_` |
| `api:AfterCombat(fn)` | `true` when `fn` ran now, `false` when it waits for the end of combat. An error inside `fn` is reported and never reaches your call | `fn` is not a function |

## Minimap button

Guide: [Minimap button](../guides/minimap.md).

| Method | Returns | Raises when |
| --- | --- | --- |
| `api:MinimapButton(fields?)` | your addon's button. A second call updates the same button and returns it | `fields` is not a table, or `display` is not `BUTTON`, `GROUP` or `HIDDEN` |

## Quest log

Guide: [Quest log](../guides/quest-log.md).

| Method | Returns | Raises when |
| --- | --- | --- |
| `api:QuestLog()` | the categories of the game's quest log, collapsed ones included: `{ rank, title, collapsed, quests }`, each quest `{ questID, title, level, complete, daily }` | never |
| `api:CheckedQuests()` | the questIDs checked in the log, in the order of the log | never |
| `api:CheckQuests(ids, on)` | nothing. Checks the quests of `ids`, or unchecks them when `on` is `false`; a questID not in the log is ignored | never |
| `api:IsAbandoning()` | `true` while a batch of abandons runs | never |
| `api:CancelAbandon()` | `true` when a running batch was stopped: no later quest of it is abandoned. `false` when no batch runs | never |
| `api:AbandonQuests(ids, skipConfirm)` | `true` when the confirmation opens, or the batch starts with `skipConfirm`; `false, "busy"` while a batch runs; `false, "empty"` when no quest of `ids` is in the log | never |

## Skins

Guide: [Skins](../guides/skins.md#dressing-the-heros-call-board).

| Method | Returns | Raises when |
| --- | --- | --- |
| `api:BoardDress()` | `state, reason`: where the skin's dress of ProjectEbonhold's Hero's Call Board stands. `"dressed"`; `"skin"` when the skin does not dress the board (`board.dress` is `false`, as in Azeroth); `"cut"` and the piece of the window that was not as known, such as `"row"` or `"header"`, or `"error"` after an error: the board then stays ProjectEbonhold's for the session; `"waiting"` before the window is first dressed; `"absent"` without the board of ProjectEbonhold; `"held"` while EbonAPI itself keeps the dress off. `reason` is `nil` except with `"cut"` | never |
| `api:BoardRowInset(row, inset)` | `true` once the row's title and the line under it stop `inset` pixels from its right edge, room for a part of your addon such as a tick box, whether the board is dressed or not; `false` when `row` is not a row of the board's list (an element of the Kit included) or `inset` is not a number of 0 or more. What it moves is given back with the dress; call it again after each `CALLBOARD_UI_REFRESHED` | never |
| `api:BoardHeaderInset(header, inset)` | `true` once the line of a group header of the board's list stops `inset` pixels from its right edge, the same room on a header, whether the board is dressed or not; `false` when `header` is not a group header of the board's list (a `cardHeader` of the Kit included) or `inset` is not a number of 0 or more. What it moves is given back with the dress; call it again after each `CALLBOARD_UI_REFRESHED` | never |
| `api:BoardHeaderTone(header, r, g, b)` | `true` once the text of a group header of the board's list shows in the colour `r, g, b` (each from 0 to 1), whether the board is dressed or not, over the skin's colour; `api:BoardHeaderTone(header)` gives the header its own colour back. The colour holds only for the text it was given on: when ProjectEbonhold writes another text on the header, the colour is dropped. `false` when `header` is not a group header of the board's list or a channel is not a number from 0 to 1. Call it again after each `CALLBOARD_UI_REFRESHED`. AutoCallboard gives each zone header of Open World the quest log's colour for its highest contract (grey, green, yellow, orange, red) | never |
| `api:BoardTab(fields)` | the page of a new tab of your addon after the board's own tabs, or `nil` while the window is not built or misses its list, detail or tabs. While the tab is chosen, the page (`page.list`, `page.detail`) takes the place of the board's list and detail, and `page.bar` is the column of the board's scroll bar at the right of `page.list`; a click on a tab of the board gives the window back. `fields`: `text` or `key`, `tip` or `tipKey`, `onSelect(page)`, `onLeave(page)`. The page has `Select()`, `IsSelected()` and `Release()`. See [Skins: a tab of an addon on the board](../guides/skins.md#a-tab-of-an-addon-on-the-board) | fields not a table, an unknown field, a field of another type |
| `api:BoardVoletActive()` | the key of the open group of the board's list (a `header.key` of ProjectEbonhold, or the key an addon gave), `false` when all are closed, `nil` while the board's own rule decides. See [Skins: the open group of the list](../guides/skins.md#the-open-group-of-the-list) | never |
| `api:BoardVoletSet(key)` | opens the group of `key` and closes the others over `board.header.fold` seconds; `false` closes all; `nil` gives the choice back to the board's rule. A key that is no header of the board closes all its groups and stays active (AutoCallboard uses `"acb:off"` for **Not on the board now**). Fires `CALLBOARD_VOLET_CHANGED` | `key` not a string, `false` or `nil` |

## Server

Guide: [Server](../guides/server.md).

| Method | Returns | Raises when |
| --- | --- | --- |
| `api:OnServer(opcode, fn)` | `true`, or `false` if this `fn` is already registered for this opcode. `fn` is called as `fn(body, opcode, sender, distribution)` | `opcode` is not a number or `fn` is not a function |
| `api:OffServer(opcode, fn)` | `true` if something was removed. It removes only a listener that your addon added with `api:OnServer`. For any other listener it returns `false` and leaves it registered | never |
| `api:SubscribeServer(opcode, fn)` | `true` when `fn` is subscribed to the decoded messages of `opcode`. `false` when no decoder exists for that opcode, or this `fn` is already subscribed to it. `fn(value, opcode, body)` is called with the decoded table; a rejected message is not delivered. The first subscriber starts the decoding of that opcode. See [Decoders](../guides/decoders.md) | `opcode` is not a number or `fn` is not a function: `EbonAPI.Decoders.subscribe expects (opcode, function)` |
| `api:UnsubscribeServer(opcode, fn)` | `true` if something was removed. It removes only a function your addon subscribed; for any other it returns `false`. Your subscriptions are also removed when your addon is torn down | never |
| `api:ServerState(opcode)` | `value, body`: the last message of a decoder in `state` mode, decoded on this call (once per message), with its raw body. `nil` for a decoder in `event` mode, for an opcode without a decoder, when no message arrived yet, and when the last one was rejected | never |
| `api:OnClient(opcode, fn)` | `true`, or `false` if this `fn` is already registered for this opcode. `fn(body, opcode, origin)` is called each time that opcode goes to the server: after ProjectEbonhold's own sender ran (`origin` is `"service"`), or when a message of EbonAPI's queue has fully left (`origin` is `"queue"`); `body` is `""` when none was sent. See [Client messages](../guides/client-messages.md) | `opcode` is not a number (`EbonAPI: <addon>: api:OnClient expects a numeric opcode, got <type>`) or `fn` is not a function (`EbonAPI: <addon>: api:OnClient expects a function for opcode <n>, got <type>`) |
| `api:OffClient(opcode, fn)` | `true` if something was removed. It removes only a function your addon registered with `api:OnClient`; your functions are also removed when your addon is torn down | never |
| `api:SendServer(opcode, body?)` | `true`: the message is queued (server messages are never refused for lack of room). `body` is text, a number or `nil`. When the opcode, a tab and the body come to more than 240 bytes, the body is cut in slices of 180 bytes and every slice is queued, in order; a refusal comes only beyond 4095 slices (737,100 bytes). See [Limits](limits.md#server) | `opcode` is not a number (`EbonAPI.Bridge.send expects a numeric opcode, got <type>`), `body` is not text, a number or `nil` (`EbonAPI.Bridge.send expects a string body, got <type>`), or the body needs more than 4095 slices (`EbonAPI.Bridge.send: body of <n> bytes for opcode <opcode> needs <m> chunks, the limit is 4095 chunks (737100 bytes)`) |
| `api:RequestServer(opcode, body, minInterval)` | `false` when the same request (same opcode and body, from any addon) was accepted less than `minInterval` seconds ago. Otherwise the result of `SendServer`. A `minInterval` of `0` or less, or none, never throttles | the same as `SendServer` |
| `api:State()` | the `EbonAPI.State` object, see [Modules](modules.md). The getters of the echoes and `State.WatchEchoes()` (which returns `true`) are functions of this object, not methods of the handle: see [Echo state](../guides/echo-state.md) | never |
| `api:EchoCatalog()` | the `EbonAPI.EchoCatalog` object: the echo catalog read from ProjectEbonhold's table. See [Echo catalog](echo-catalog.md) | never |
| `api:ClientData()` | the `EbonAPI.ClientData` object: the classes, specializations, echo qualities and echo families of the game, with their names, colors and icons. See [Client data](client-data.md) | never |

## ProjectEbonhold

Guide: [ProjectEbonhold](../guides/ebonhold.md).

| Method | Returns | Raises when |
| --- | --- | --- |
| `api:Ebonhold()` | the `EbonAPI.Ebonhold` object, see [Modules](modules.md) | never |
| `api:HookEbonhold(path, key, wrapper)` | `true` when the hook is in place, otherwise `false` and a `PE.HOOK_FAILED` problem object (target missing, no wrapper, or the same wrapper twice). `wrapper(original, ...)` belongs to your addon: `api:OffAll()` makes it transparent. The only way to hook a function of ProjectEbonhold | never |

## Channel

Guide: [Channel](../guides/channel.md).

| Method | Returns | Raises when |
| --- | --- | --- |
| `api:OnChannel(op, fn)` | `true`, or `false` if this `fn` is already registered for this `op`. `fn` is called as `fn(sender, body, addon, op)`. | `op` is not letters and digits, or `fn` is not a function |
| `api:OffChannel(op, fn)` | `true` if something was removed | never |
| `api:Say(op, body?)` | `true` when queued. Otherwise `false` and a reason: `"not_joined"` when the channel is not joined yet (nothing is queued, and joining is requested), or `"full"` when the queue has no room for the message. The arguments are checked first, whatever the state of the channel | `op` is not letters and digits, `body` is not a string, contains `\|`, or is too long |
| `api:IsChannelJoined()` | `true` while EbonAPI is in the shared channel | never |

## Whispers

Guide: [Whispers](../guides/whispers.md).

| Method | Returns | Raises when |
| --- | --- | --- |
| `api:OnWhisper(prefix, fn)` | `true`, or `false` if this `fn` is already registered for this prefix. `fn` is called as `fn(sender, text, distribution, prefix)` | `prefix` is not a non-empty string, or `fn` is not a function |
| `api:OffWhisper(prefix, fn)` | `true` if something was removed | never |
| `api:Whisper(prefix, target, text)` | `true` when queued. `false` when `target` is not a usable name, is known to be offline, or the queue is full | `prefix` is not a non-empty string, or `text` is not a string or is too long |
| `api:WhisperAll(prefix, target, parts, count?)` | `true` when every part is queued (also when `count` is `0`). `false`, with nothing queued, when `target` is unusable or offline or the queue lacks room for all of them. `count` defaults to `#parts` | `prefix` is not a non-empty string, or a part is not a string or is too long. Every part is checked before anything is queued |
| `api:OnWhisperStream(prefix, op, fn, onPart?)` | `true`, or `false` if this `fn` is already registered for this prefix and op. `fn(sender, body, id, op)` runs when a stream is complete, and `onPart(sender, id, op)` on each part that does not complete it | `prefix` is invalid, `op` is not letters and digits, or `fn` is not a function |
| `api:OffWhisperStream(prefix, op, fn)` | `true` if something was removed. The `onPart` function registered with `fn` is removed with it | never |
| `api:WhisperStream(prefix, target, op, id, body)` | `true` when queued. `false` when `target` is unusable or offline, or the queue lacks room. `id` is `nil` (EbonAPI picks one) or a non-empty string without `:` | `prefix`, `op` or `id` is invalid, `body` is not a string, or `body` needs more than 400 parts |

## Sharing

Guide: [Sharing](../guides/sharing.md).

| Method | Returns | Raises when |
| --- | --- | --- |
| `api:Share(name, state, text)` | `true` when the text or the state changed, `false` when both are the same as before | `name` or `state` is invalid, `text` is not a string or is over 32,768 bytes, or the `state` is the same as before and the `text` is different (raise the state to share a new text) |
| `api:Unshare(name)` | `true` if the dataset existed | never |
| `api:ForgetShared(name)` | `true` if a text was erased. The share key stays: nothing is sent to the other players | never |
| `api:GetShared(name, addon?)` | `text, state`. `text` is `nil` when only a share key exists (`api:SetShareKey`). Both are `nil` when nothing is stored. The state is a string of digits. `addon` defaults to your addon | never |
| `api:SharedNames(addon?)` | sorted list of the names of your datasets and share keys. `addon` defaults to your addon | never |
| `api:ShareFits(name, state, text)` | `true` when `api:Share(name, state, text)` would go out in one channel message, heard by every player at once; `false` when it would go as key and state, each player then fetching the text by whisper. Counts the longest message head | `name` or `state` is invalid, or `text` is not a string |
| `api:NextShareState(previous)` | `time()`, or `previous + 1` when `previous` (a state, or `nil`) is not older than `time()` | never |
| `api:ShareRule(fn)` | `true`. `fn(name, theirs, mine)` returns a true value to fetch the data of another player. `theirs` is the state they offer and `mine` your state (or `nil`), both as strings of digits. Pass `nil` to restore the default rule | `fn` is neither `nil` nor a function |
| `api:SyncShares()` | `true` when the announcement (the versions of your addons and the digest of the datasets) was queued; the other players then compare and fetch what differs. `false` within 30 seconds (`MANUAL_COOLDOWN`) of the previous call, when the channel is not joined, or when the announcement could not be queued | never |
| `api:SetShareKey(name, state)` | `true` when the key was created or its state changed | `name` or `state` is invalid |
| `api:RemoveShareKey(name)` | `true` if the key existed | never |
| `api:GetShareKey(name, addon?)` | the state as a string of digits, or `nil` | never |

## Versions

Guide: [Versions](../guides/versions.md).

| Method | Returns | Raises when |
| --- | --- | --- |
| `api:Version(text, url?)` | `true`, or `false` when `text` is not a version: `major.minor.patch`, optionally followed by `-` and digits, at most 20 characters. A version with the `-digits` ending is registered but not announced to other players. `url` becomes your addon's link only when `text` is a version | never |
| `api:AvailableUpdate()` | `latest, own`, or `nil` when nothing newer is known or your addon registered no version | never |

## Echo profile

Guide: [Echo profile](../guides/echo-profile.md).

The handle has one method for the profile, below. The functions of `EbonAPI.Profile` (encoding, decoding, class) are listed in the guide, and the builds travel as a shared dataset (`api:Share`).

| Method | Returns | Raises when |
| --- | --- | --- |
| `api:SetProfileBans(lists)` | `true` when your ban lists were saved for the player's class. `false` when the class is not known yet. `lists` is a list of lists of echo ids | `lists` is not a table, or one of its items is not a table (`EbonAPI: <addon>: SetProfileBans expects a table of lists, got <type>`) |

## Performance

Guide: [Performance](../guides/performance.md).

| Method | Returns | Raises when |
| --- | --- | --- |
| `api:Track(name, frame)` | `true`, or `false` if `frame` is not a table. Tracking the same frame again only renames the entry | never |
| `api:TrackFunction(name, fn)` | `true`, or `false` if `fn` is not a function. Tracking the same function again only renames the entry | never |
| `api:Perf(label?)` | the lines of the report. The report is also shown on screen, recorded in the trace and saved | never |

## Problems

Use these to declare and report the problems of your addon. A problem has a code such as `MYADDON.NO_ROOM`, a class, and facts (a table of values). The classes are `refus`, `echec`, `partiel`, `panne`, `bug`, `rejet` and `reparation`.

| Method | Returns | Raises when |
| --- | --- | --- |
| `api:Problems(prefix, catalogue, options?)` | nothing. Declares your catalogue once. `prefix` is capital letters (`"MYADDON"`); if another addon has it, EbonAPI adds a suffix. `catalogue` is `{ [name] = { class = "echec", key = "factName"? } }`. `options` is `{ alert?, line?, center?, badge? }`, booleans | `prefix` is not capital letters, `catalogue` or `options` is not a table, a class is unknown, an option is unknown or not a boolean, or you declare a second, different prefix |
| `api:Problem(name, facts?, cause?)` | a problem object, not yet reported. `cause` is another problem object or a text | `name` is not in your catalogue (`EbonAPI: <addon>: unknown problem code "<name>"`) |
| `api:Report(problem)` | the problem, reported. Reporting the same object twice does nothing | never |
| `api:Degrade(problem)` | the problem, reported as class `panne` and kept open until `api:Restore` | never |
| `api:Restore(name)` | nothing. Closes the open problem `name` of your addon and emits `PROBLEM_CLOSED` | `name` is not in your catalogue |
| `api:Reject(name, facts?)` | the problem, reported with class `rejet` | `name` is not in your catalogue |
| `api:Repaired(name, facts?, old?)` | the problem, reported with class `reparation`. `old` is the value that was replaced | `name` is not in your catalogue |
| `api:Guard(step, fn, ...)` | the results of `fn(...)`. If `fn` fails, it returns `nil` and the reported `bug` problem instead of raising | never |
| `api:Requires(pieces)` | nothing. Records the list of pieces your addon needs | `pieces` is not a table (`EbonAPI: <addon>: api:Requires expects a list, got <type>`) |
| `api:ProblemText(problem)` | the readable sentence of a problem | never |
| `api:ActiveProblems()` | list of your open problems, oldest first | never |

## Toolbelt

`EbonAPI.Toolbelt` is not a handle method: you call it on `EbonAPI` itself. It reads the Toolbelt of ProjectEbonhold. `Owned`, `Durability`, `RepairCost` and `GetAutomation` return `nil` when ProjectEbonhold has no Toolbelt, or when no state has arrived yet (opcode 1270, see [Decoders](decoders-systems.md#ss-1270)).

| Function | Returns |
| --- | --- |
| `EbonAPI.Toolbelt.Owned(tool)` | `true` when the player owns that tool, `false` when not, `nil` when unknown. `tool` is `"vendor"`, `"loot"` or `"anvil"`. Any other `tool` gives `nil` |
| `EbonAPI.Toolbelt.Durability()` | the durability of the gear in percent, or `nil` |
| `EbonAPI.Toolbelt.RepairCost()` | the repair cost in copper, or `nil` |
| `EbonAPI.Toolbelt.BagItems()` | list of the sellable items in the bags |
| `EbonAPI.Toolbelt.IsKept(link)` | `true` when the item carries an affix the player has not learned and the player keeps those, `false` otherwise |
| `EbonAPI.Toolbelt.ItemClass(item)` | the class number of an item, from its id or link, the same as `classID` in `BagItems`, or `nil` while the game has not loaded the item |
| `EbonAPI.Toolbelt.Family(itemID, classID)` | the family of an item: its class for 2, 4, 0, 7, 3, 9 and 12, 100 for an Echo Tome, 15 for everything else; `classID` is optional |
| `EbonAPI.Toolbelt.Families()` | the family numbers in display order |
| `EbonAPI.Toolbelt.FamilyIcon(family)` | the icon of a family, or `nil` |
| `EbonAPI.Toolbelt.ClassName(classID)` | the name of a class or family in the player's language |
| `EbonAPI.Toolbelt.GetAutomation()` | `{ sell, repair }`, two booleans: the Toolbelt's auto-sell and auto-repair settings, or `nil` |
| `EbonAPI.Toolbelt.SellAtMerchant(itemIDs)` | `false` when `itemIDs` is not a non-empty list of item ids; otherwise the sale is requested |

```lua
if EbonAPI.Toolbelt.Owned("anvil") then
  api:Print("You own the Anvil.")
elseif EbonAPI.Toolbelt.Owned("anvil") == false then
  api:Print("You do not own the Anvil yet.")
end
```

## Global functions

Calls that belong to no addon. They are made on `EbonAPI` itself.

| Function | Returns | Raises when |
| --- | --- | --- |
| `EbonAPI:GetVersion()` | `"x.y.z", x, y, z`: the version as text, then its major, minor and patch numbers | never |
| `EbonAPI:IsReady()` | `true` after `READY` | never |
| `EbonAPI:AddonNames()` | sorted list of the connected addon names | never |
| `EbonAPI:Modules()` | the installed modules (`## X-EbonAPI-Module: 1`), sorted by name, each `{ name, title, version, enabled, loaded, reason }`. See [Modules](../guides/modules.md) | never |
| `EbonAPI:IsModuleEnabled(name)` | `true` when the game's addon list has the module turned on, otherwise `false` (also for a name that is not a module). The game's addon list is the only state: EbonAPI keeps no switch of its own | never |
| `EbonAPI:SetModuleEnabled(name, enabled)` | `true` when the state in the game's addon list changed, `false` when it did not, `false, "unknown_module"` for a name that is not a module. It turns the addon on or off in the game's list (`EnableAddOn` or `DisableAddOn`). Takes effect at the next reload | never |
| `EbonAPI:On(event, fn)`, `EbonAPI:Off(event, fn?)` | like the handle's, owned by EbonAPI itself. Prefer the handle | like the handle's `On` |
| `EbonAPI:Emit(event, ...)` | like `api:Emit` | never |
| `EbonAPI:LastValue(event)` | like `api:LastValue` | never |
| `EbonAPI:DeclareSticky(event)` | nothing. Makes an event sticky. Declare it before the first `Emit` of that event | never |
| `EbonAPI:ClearSticky(event?)` | nothing. Forgets the held value of one event, or of all events | never |
| `EbonAPI:AddTeardown(fn)` | nothing. `fn(handle)` runs each time a handle calls `OffAll` | never |
| `EbonAPI:RegisterFeature(name, available)` | nothing. Sets a feature flag. Emits `FEATURE_CHANGED` when the value differs from the stored one, and on the first registration | never |
| `EbonAPI:HasFeature(name)` | `true` or `false` | never |
| `EbonAPI:Features()` | a copy of the feature table, name to `true` or `false` | never |
| `EbonAPI:GetLanguage()` | the active language code | never |
| `EbonAPI:OpenOptions(addon?, key?)` | the EbonAPI window, open on the tab of `addon`. Without `addon`, the window opens on the page already shown | `addon` is given and has no options registered with `api:Options`, an unknown name included |
| `EbonAPI:GetParameter(name)` | the value of a parameter in the EbonAPI window: the player's, else the skin's. No addon's own value counts | `name` is not one of the eight parameters |
| `EbonAPI:AddonLink(name)` | the project link of an addon: its `url` option, or the `url` of its latest `Version` call, or `nil` | never |
| `EbonAPI:AddonIcon(name)` | the full path of an addon's icon, or `nil` | never |
| `EbonAPI:OpenLink(url)`, `EbonAPI:LinkMethod()`, `EbonAPI:LinkTip()` | like the handle's | like the handle's `OpenLink` |
| `EbonAPI:RegisterSkin(name, values)` | `true` when nothing was wrong. `false` when at least one problem was found: the skin is still registered, without the faulty entries, and each problem is reported. See [Skins](../guides/skins.md) | `name` is not a non-empty string, `values` is not a table, or the name is already registered |
| `EbonAPI:BoardDress()` | like `api:BoardDress()` | never |
| `EbonAPI:BoardVoletActive()`, `EbonAPI:BoardVoletSet(key)` | like `api:BoardVoletActive` and `api:BoardVoletSet` | like the handle's |
| `EbonAPI:TreeDress()` | the state of the skill tree's dress | never |
| `EbonAPI:BoardRowInset(row, inset)`, `EbonAPI:BoardHeaderInset(header, inset)`, `EbonAPI:BoardHeaderTone(header, r, g, b)` | like `api:BoardRowInset`, `api:BoardHeaderInset` and `api:BoardHeaderTone` | never |

Constants: `EbonAPI.version` (the version as text, from the `## Version` line of `EbonAPI.toc`), `EbonAPI.MAJOR`, `EbonAPI.MINOR`, `EbonAPI.PATCH`, `EbonAPI.NAME_MAX` (32).
