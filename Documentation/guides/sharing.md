# 🔄 Sharing

Publish a dataset under a name and a state. EbonAPI spreads it between players until everyone holds the newest version, and tells you when something new arrives.

## What it does

- You publish **datasets**: a name, a **state** (a whole number that grows with each change) and a **text** (the content, up to 32 KB).
- EbonAPI compares what players hold, fetches what is missing or newer, and stores it in the saved data. Every player who runs EbonAPI ends up with every dataset, even for addons they do not have.
- Your addon reads any dataset, its own or another addon's, at any time, and hears `SHARE_RECEIVED` when a new version arrives.

## Quick example

```lua
local api = EbonAPI:NewAddon("MyAddon", 1, 0)

-- Publish, or republish after a change. The state is the time of the change.
local function publishNotes(text)
  api:Share("notes", time(), text)
end

-- Read what we hold, ours or received from another player.
local text, state = api:GetShared("notes")

local L = api:Locale({
  enUS = { NOTES_UPDATED = "Notes updated by %s" },
  frFR = { NOTES_UPDATED = "Notes mises à jour par %s" },
})

-- Learn when a newer version arrived from someone.
api:On("SHARE_RECEIVED", function(event, addon, name, state, sender)
  if addon == "MyAddon" and name == "notes" then
    api:Print(string.format(L.NOTES_UPDATED, sender))
  end
end)
```

## How it works

```mermaid
sequenceDiagram
    participant A as Alice
    participant B as Bob
    participant C as Carol
    Note over A: api:Share("notes", 1700, text)
    A->>B: 5 seconds later, on the channel: the key, the state and the text (U)
    A->>C: the same line, heard by everyone at once
    Note over B,C: stored, SHARE_RECEIVED fires
    Note over A: a text too big for one message: only the key and the state (N)
    B->>A: a request for the text, by whisper
    A->>B: the text
    C->>B: Carol asks Bob, who now holds it too
```

**Sending a change.** A change goes straight out. 5 seconds after the first change (`DIRECT_DELAY`; changes made during that time go out together), EbonAPI sends each changed dataset on the channel as one **`U` message**: the key, the state and the text, which every player who wants it stores at once. A text too big for one channel message (16 packets, `PACKET_MAX`) goes as an **`N` message** instead: the key and the state alone. The players who want it then ask for the text by whisper, **from any of the holders** they have heard of, not only from you: a player who has just received it holds it too and serves the others. A holder serves at most 2 requests at the same time (`SERVE_MAX`); another requester is sent to up to 3 players it already served (`SERVED_LIST`). A player who asks does so after a random wait of up to 10 seconds (`NOTE_DELAY`), so that the requests do not arrive together.

**Fitting one message.** `api:ShareFits(name, state, text)` tells beforehand whether a text goes out as a `U` message. It counts the longest message head, so its answer holds whenever the text is sent. Data that grows can then be published in closed pieces: start a new dataset before the text outgrows one message, and never change a piece once published. Each piece then crosses the channel once, heard by every player at the same time.

**Budget.** The direct messages use at most 48 channel lines per 60 seconds (`DIRECT_BUDGET`, `DIRECT_WINDOW`); a change beyond the budget waits for the window to free. A dataset that changes again before it left goes out once, with its last text.

**Announcing.** The announcement (**`F`**) is sent once: 2 seconds after EbonAPI joins the channel (`JOIN_DELAY`), and when you call `api:SyncShares()`. It carries the versions of your addons (see [Versions](versions.md)) and one digest of everything you hold. It is held back while exchanges are running, at most 60 seconds (`ANNOUNCE_HOLD`). A change does not send an announcement, and a dataset you received is **not announced again**: the sender already told everyone.

**Fetching.** A player whose copy is missing or older asks for it by whisper, at most 4 datasets at a time from the same player (`FETCH_PER_PEER`) and 8 in all (`FETCH_WINDOW`). The datasets of one addon asked from the same player leave in a single message, and the next ones are asked when those have arrived. Players on version 3.4.0 or older are asked for one dataset at a time. If the text does not come within 30 seconds (`FETCH_TIMEOUT`), the request goes to another holder; if none does, your copy stays as it was and is compared again at the next periodic comparison. On the receiving side, your `ShareRule`, if you gave one, decides which datasets are taken.

**Catching up.** A player who logs in, or who missed an exchange, hears the announcements of the others. When a digest differs from theirs, they answer by whisper 1 to 16 seconds later (`REPLY_MIN`, `REPLY_MAX`) and compare their keys, unless they are busy fetching. The wait is drawn so that only a few players answer, however many are connected (`Lib.backoff`); the first answer stops the others. The missing datasets are fetched from several players at once and the answers of the players already known are shared out, so a newcomer does not wait on a single player. Every 2 minutes (`ROUND_INTERVAL`), EbonAPI also compares again with one of the players it has heard who still differs, for 10 minutes after it heard them (`PEER_TTL`). A request of the same kind to the same player is not repeated within 10 seconds (`REQUEST_COOLDOWN`). Sharing is not instant messaging.

**Comparing.** The keys of an addon are spread over 16 packets of 16 groups each. Two players compare the digests of the 16 packets, then those of the groups in the packets that differ, and send only the names and states of the groups that differ. A list leaves in slices of about 3,500 bytes, each one after the previous has been sent, so its length has no limit and never fills the queue.

**Players on an older version.** The exchange carries a level (`Share.LEVEL`, 5). A player on version 3.4.0 or older does not compare keys with the newer ones, but the changes still travel between them: a `U` or `N` message is read by both. EbonAPI tells these players that a newer version exists, with one channel line at most every 10 minutes for everyone.

**Empty builds.** A shared build text of EbonBuilds that holds no build, only builds with [retired echoes](echo-profile.md#retired-echoes), or in a format that is no longer read, is not stored when nothing is held for that player yet, and the ones already saved are removed once at the first login, and again when `Profile.ERA` rises. An empty text that replaces builds is kept: it tells everyone that the player removed them. The names that start with `d_`, the echo draws that EbonBuilds shared up to version 3.4.0, are refused, and removed once at the first login. The datasets of the other addons are never filtered.

**Keeping.** Datasets are saved for the account. They survive reloads and log-outs. A player keeps and passes on the datasets of addons they do not have installed. When your addon unloads, only its `ShareRule` is removed; the datasets stay.

## The state

The state is a whole number from 0 to 9,007,199,254,740,991, given as a number or as a string of digits. `5`, `"5"` and `5.0` are the same state. It comes back as a string of digits: compare with `tonumber`.

The default rule: a player fetches a dataset they do not hold, or hold in a lower state. Two equal states mean the same content, so **raise the state every time the text changes**: a new text under the same state is not sent, and other players do not take it. The time of the change, `time()`, is the simplest choice; a counter works too. `api:NextShareState(previous)` gives it: `time()`, or `previous + 1` when `previous` is not older, so two changes within the same second still get two states.

To decide yourself, give a rule:

```lua
api:ShareRule(function(name, theirState, myState)
  if name == "notes" then
    return myState == nil or tonumber(theirState) > tonumber(myState)
  end

  return false     -- never fetch the other datasets of this addon
end)
```

The rule runs on the receiving side, for your addon's datasets only, and only when the state another player sends or announces differs from yours. Both states are strings of digits; `myState` is `nil` when you hold nothing. The rule returns `true` to fetch. An error inside the rule is reported and counts as `false`. `api:ShareRule(nil)` brings the default rule back.

## Retiring a dataset

`api:Unshare(name)` removes your copy and your key. Other players keep theirs, and the default rule fetches it back for you at the next exchange, since you no longer hold it.

To retire a dataset for everyone, publish an empty text with a higher state. Every player fetches the empty version.

To let go of many datasets that your addon no longer reads, call `api:ForgetShared(name)` on each one. It erases the text from your copy and keeps the key: your lists stay equal to those of the other players, so nothing is sent and nobody gives you the text back. A player who asks you for such a dataset receives an empty text. A text published later in a higher state arrives as usual.

## Reading other addons

Datasets are readable across addons. This is how EbonAPI links what each addon knows:

```lua
local text, state = api:GetShared("routes", "AutoCallboard")

for _, name in ipairs(api:SharedNames("AutoCallboard")) do
  api:Debug("AutoCallboard shares " .. name)
end
```

Only the addon that owns a dataset publishes it. Reading is open to all.

## Keys without text

A **key** is a dataset's name and state, without its text. `api:Share` sets both. `api:SetShareKey(name, state)` sets a key alone, `api:RemoveShareKey(name)` removes one, and `api:GetShareKey(name, addon?)` reads the state of one. `SHARE_KEY_CHANGED` fires when a key changes.

When the whole content fits in the 32 characters of the name, the key is enough: no text is ever asked for. `EbonAPI.Keys.setApart(addon)` puts such a list apart: it is left out of the comparison that every player makes, so it costs nothing to those who do not use it. `EbonAPI.Share.follow(addon, rule)` declares the one list apart that this player follows: a key that `rule(name, theirState, myState)` accepts is kept as it arrives, and `SHARE_RECEIVED` fires without text.

EbonAPI shares the talent trees and the glyphs this way, with one list per class; a player follows only the list of their own class. One entry stands for one combination, whatever the number of players who use it. Its state holds the number of the current 15-day period and the number of players; an entry that nobody has used for two full periods is removed. A followed list is compared once, when the player joins the channel, with a single partner. A change of tree or glyphs is announced 5 minutes after the last one.

When two lists differ, the players exchange short references of 6 characters instead of whole names, then only the entries that one of them lacks or holds in an older state. This applies to every shared dataset, not only to the lists apart.

## API

| Method | Arguments | Returns | Raises when |
| --- | --- | --- | --- |
| `api:Share(name, state, text)` | name, whole number, string | `true` when the text or the state changed, `false` when both are the same as before | name invalid, state not a whole number in range, text not a string or over 32,768 bytes |
| `api:ShareFits(name, state, text)` | name, whole number, string | `true` when `api:Share(name, state, text)` would go out in one channel message (`U`), `false` when it would go as key and state (`N`) | name or state invalid, text not a string |
| `api:NextShareState(previous)` | state or `nil` | `time()`, or `previous + 1` when `previous` is not older than `time()` | |
| `api:Unshare(name)` | name | `true` if the key existed | |
| `api:ForgetShared(name)` | name | `true` if a text was erased; the key and its state stay | |
| `api:GetShared(name, addon?)` | name, optional addon name | `text, state`; `nil` for each one that is missing | |
| `api:SharedNames(addon?)` | optional addon name | list of names, sorted | |
| `api:ShareRule(fn)` | `fn(name, theirState, myState)` or `nil` | `true` | fn is neither a function nor `nil` |
| `api:SyncShares()` | | `true` when announced, `false` within 30 seconds (`MANUAL_COOLDOWN`) of the last call, when the channel is not joined or when the announcement could not be queued | |
| `api:SetShareKey(name, state)` | name, whole number | `true` when the key was created or its state changed | name or state invalid |
| `api:RemoveShareKey(name)` | name | `true` if it existed | |
| `api:GetShareKey(name, addon?)` | name, optional addon name | state as a string of digits, or `nil` | |

## Events

| Event | Arguments | Sticky | When |
| --- | --- | --- | --- |
| `SHARE_RECEIVED` | addon, name, state, sender | no | a dataset arrived from another player and was stored; fires for every addon's datasets |
| `SHARE_KEY_CHANGED` | addon, name, state or `nil` | no | a key was created, changed or removed, by your call or by a fetch; `state` is `nil` for a removal |

## Limits

| | Value |
| --- | --- |
| Dataset name | 1 to 32 characters, letters, digits and `_` |
| State | whole number, 0 to 9,007,199,254,740,991 |
| Text | 32,768 bytes |
| Direct sending of a change | 5 seconds after the first change (`DIRECT_DELAY`); a text that fits in 16 packets goes with it (`U`), a bigger one goes as key and state (`N`) |
| Direct budget | 48 channel lines per 60 seconds (`DIRECT_BUDGET`, `DIRECT_WINDOW`) |
| Announcement | once, 2 seconds after joining the channel; held at most 60 seconds while exchanges run |
| `api:SyncShares()` | once every 30 seconds (`MANUAL_COOLDOWN`) |
| Fetching | 8 at a time (`FETCH_WINDOW`), 4 per player in one message (`FETCH_PER_PEER`), 1 from a player on version 3.4.0 or older, 30 seconds before asking another holder |
| Serving | 2 requests at a time per holder (`SERVE_MAX`) |
| Catching up | every 2 minutes, with one player who still differs |

### Error messages

`MyAddon` stands for your addon name and `notes` for the dataset name.

| Message | When |
| --- | --- |
| `EbonAPI: MyAddon: share key name must be a string, got <type>` | the name is not a string |
| `EbonAPI: MyAddon: share key name is empty` | the name is `""` |
| `EbonAPI: MyAddon: share key "my notes" contains a space (allowed: letters, digits and "_")` | the name has a character outside letters, digits and `_`; the message names the offender: `a space`, `a control character (byte <n>)` or `the character "<c>"` |
| `EbonAPI: MyAddon: share key "<name>" is <n> characters long (maximum 32)` | the name is over 32 characters |
| `EbonAPI: MyAddon: share key "notes": state must be a whole number, got <type>` | the state is neither a number nor a string |
| `EbonAPI: MyAddon: share key "notes": state <shown> is not a whole number (0 to 9007199254740991)` | the state is negative, fractional, too large or not all digits |
| `EbonAPI: MyAddon: share "notes": text must be a string, got <type>` | `api:Share` with a text that is not a string |
| `EbonAPI: MyAddon: share "notes": text is <n> bytes long (maximum 32768)` | the text is over 32,768 bytes |
| `EbonAPI: MyAddon: ShareRule expects a function or nil, got <type>` | `api:ShareRule` with something else |

!!! tip "🎮 Try it"
    If a shared value is late, switch on **Show network errors** in the **Problems** page to see the alert on screen; it is always recorded there.

## See also

- [Cookbook: shared dataset](../cookbook/shared-dataset.md) for a complete example with a state, a rule and a reader.
- [Channel](channel.md) and [Whispers](whispers.md) for exchanges you write yourself.
