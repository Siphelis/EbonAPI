# 🧬 Echo profile

Turn the Echo builds and ban lists of a player into compact texts and back, with the codec of EbonAPI. EbonAPI also announces your builds on the [channel](channel.md) and tells you about the builds of other players.

## What it does

- Encodes the echoes of a build, its locked echoes and ban lists into short texts, and decodes them into lists of spell ids and stacks.
- Gives the class of the player as a number from 1 to 10, and the signature (`hash`) of a text.
- Announces the build slots, the builds and the ban lists of your player on the channel, and fires an event when another player's message arrives (`PROFILE_SLOTS`, `PROFILE_BUILD`, `PROFILE_BANS`).
- Asks the server for the build list when it is missing after a `/reload`.

## Quick example

```lua
local Profile = EbonAPI.Profile

-- A server build text: "<spellId>.<stacks>", separated by commas.
local echoes, count = Profile.EncodeEchoes("200010.2,200011.1")
local ids, stacks, n = Profile.DecodeBuild(echoes)

for i = 1, n do
  print(ids[i] .. " x" .. stacks[i])
end

-- The signature of a text: equal texts have the same signature.
local hash = Profile.Signature(echoes)
```

## How it works

**Texts.** `Profile.EncodeEchoes`, `Profile.EncodeLocked` and `Profile.EncodeBans` turn echoes into the compact texts described below. `Profile.DecodeBuild`, `Profile.DecodeLocked` and `Profile.DecodeBans` turn them back, and return `nil` for a malformed text.

**Announcing your builds.** When at least one addon is registered, EbonAPI sends three kinds of message on the [channel](channel.md) under the letter `EbonAPI`. It sends them when the server's build list changes (`SERVER_BUILDS`) and when the channel is joined (`CHANNEL_JOINED`), and only what changed since the last time:

| Message | Content |
| --- | --- |
| `P` (slots) | `<class>:<slot>.<slot>...`, the build slots you have |
| `E` (build) | `<class>:<slot>:<hash>:<echoes>:<locked>`, one build; `hash` is the signature of `<class>:<slot>:<echoes>:<locked>` |
| `Y` (bans) | `<class>:<hash>:<lists>`, your ban lists joined by `;`; `hash` is the signature of `<class>:<lists>` |

Only complete builds are sent as `E`: a played build (not a wishlist) with `BUILD_STACKS` (85) stacks, `BUILD_LOCKED` (6) locked echoes and no retired echo, the test of `Profile.IsComplete`. The build of the run in progress, a wishlist and an empty slot are not sent. `P` still lists every slot, so that the other players keep the last complete build of a slot while it is played again.

**Receiving.** A valid message from another player fires an event with the sender first (see the table below). The `hash`, `echoes`, `locked` and `lists` arguments are the compact texts: decode them with the functions below.

| Event | Arguments |
| --- | --- |
| `PROFILE_SLOTS` | `sender, class, slots` (a list of slot numbers) |
| `PROFILE_BUILD` | `sender, class, slot, hash, echoes, locked` |
| `PROFILE_BANS` | `sender, class, hash, lists` |

**Ban lists.** Your addon gives its ban lists with `api:SetProfileBans(lists)`, where `lists` is a table of lists of spell ids. It returns `true` when they are queued, and `false` when the player's class is not known yet. It raises an error when `lists` is not a table, or when one entry is not a table: `EbonAPI: MyAddon: SetProfileBans expects a table of lists of echo ids, list 2 is a number`.

**Invalid messages.** A message is rejected, with no event, when it is malformed, has a class outside 1 to 10, a slot outside 1 to 20, too many echoes or lists, or a `hash` that does not match. The reject is logged as the problem `PROFILE.REJECTED` (with the sender, the reason and the first 60 characters), for example `build: signature does not match`.

**Build list.** ProjectEbonhold asks for the build list at the first login message only; after a `/reload` nobody asks. When the list is still missing `REQUEST_DELAY` (10) seconds after the interface loads, EbonAPI asks the server for it (`CS.REQUEST_PERK_LOADOUTS`), at most once every `REQUEST_INTERVAL` (30) seconds (see [Server](server.md#builds)).

**Class.** The class travels as a number from 1 to 10, in this order: warrior, paladin, hunter, rogue, priest, death knight, shaman, mage, warlock, druid. `Profile.ClassToken(index)` gives the WoW token, `Profile.ClassIndex(token)` the number, `Profile.PlayerClass()` the player's own.

**Invalid texts.** A decoder returns `nil` for a text that does not fit its limits; your addon decides what to do.

## Retired echoes

A build made before the last overhaul of the server holds echoes that no longer exist. `RETIRED_RANGES`, in `Net/Profile.lua`, lists them as pairs, first and last, counted from `Profile.ECHO_BASE`. The list is fixed: an echo that a later client disables, or that an older client does not know yet, never removes a build by itself.

`Profile.ERA` is the number of that overhaul. The saved data is cleaned once per number. After a new overhaul, add its echoes to the list and raise `Profile.ERA` by one: each player is then cleaned at the next login.

## Decoding

| Function | Arguments | Returns |
| --- | --- | --- |
| `Profile.DecodeBuild(echoes)` | the echoes text of a build | `ids, stacks, count`, or `nil` for a malformed text |
| `Profile.DecodeLocked(locked)` | the locked-echoes text of a build | `ids, count`, or `nil` for a malformed or missing text |
| `Profile.IsComplete(echoes, locked)` | the echoes and locked-echoes texts of a build | `true` when the build has `Profile.BUILD_STACKS` (85) stacks, `Profile.BUILD_LOCKED` (6) locked echoes and no retired echo, `false` otherwise or for a malformed text |
| `Profile.IsRetired(echoes)` | the echoes text of a build | `true` when the build holds an echo the server withdrew at its last overhaul, `false` otherwise or for a malformed text |
| `Profile.DecodeBans(lists)` | the ban lists text | a list of lists of spell ids (empty for `""`), or `nil` for a malformed text |
| `Profile.ClassToken(index)` | 1 to 10 | `"WARRIOR"`, `"MAGE"`, ... ; `nil` for another number |
| `Profile.ClassIndex(token)` | WoW class token | 1 to 10, or `nil` for another token |
| `Profile.PlayerClass()` | | the player's class index, or `nil` when it is not known |
| `Profile.EncodeEchoes(raw)` | raw text of `<spellId>.<stacks>` pairs | `text, count` |
| `Profile.EncodeLocked(ids)` | list of spell ids | `text, count` |
| `Profile.EncodeBans(lists)` | list of lists of spell ids | `text, count` (empty lists dropped) |
| `Profile.Signature(text)` | text | the `hash` of the text |
| `Profile.Digits(value, count)` | whole number, 1 to 5 letters | the number written in `count` letters of the compact alphabet, or `nil` when it is negative, not whole, or `64 ^ count` or more |
| `Profile.ReadDigits(text, at, count)` | text, position of the first letter, 1 to 5 letters | the number held by the `count` letters from `at`, or `nil` when a letter is missing or outside the alphabet |
| `api:SetProfileBans(lists)` | list of lists of spell ids | `true`, or `false` when the class is not known |

### Compact texts

A compact text uses the letters `0-9 A-Z a-z - _`. It holds echoes with a spell id from 200000 to 16977215, which covers the class echoes (1000000 and up):

- In a build, each echo takes five letters: four for the spell id, then one for the stacks (0 to 63).
- In a locked or ban list, each id takes four letters.
- `Profile.Digits` and `Profile.ReadDigits` write and read any whole number in the same letters, for an addon that builds its own compact text.
- The encoder sorts the echoes, so equal builds give equal texts and the same `hash`.
- An echo outside 200000 to 16977215 is left out. Stacks above 63 are capped at 63.
- `Profile.EncodeBans` keeps lists while their text stays within 3600 letters (`BANS_LETTERS_MAX`), so the `Y` message always fits in the 16 packets of the channel; a `Y` message with a longer text is rejected.
- A ban text joins its lists with `;`.

## Limits

| | Value |
| --- | --- |
| Classes | 1 to 10 |
| Echoes per build | 150 (`BUILD_ECHOES_MAX`); extra echoes are ignored |
| Locked echoes per build | 150; extra ids are ignored |
| Ban lists | 20 lists (`BAN_LISTS_MAX`) of 150 echoes (`LIST_ECHOES_MAX`); extra lists and ids are ignored |
| Slots | 1 to 20 |
| Echo spell ids | 200000 to 16977215 |
| Ban lists text | 3600 letters (`BANS_LETTERS_MAX`); extra lists are ignored |
| Stacks | up to 63 (an encoder caps larger values) |
| Build list request | 10 seconds after the interface loads (`REQUEST_DELAY`), at most once every 30 seconds (`REQUEST_INTERVAL`) |

## See also

- [Channel](channel.md) for how the messages travel.
- [Sharing](sharing.md) for another way to send texts between players.
- [Server](server.md) for `SERVER_BUILDS`, the source of your own profile.
