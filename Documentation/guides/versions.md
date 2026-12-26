# 🆕 Versions

Tell players that a newer version of your addon is out. EbonAPI learns it from the other players who run your addon.

## What it does

- You declare your version and a download link, with `api:Version` or with the `updates` and `url` options of `NewAddon`.
- When EbonAPI learns that another player runs a newer release of your addon, the player gets a notice, where EbonAPI's alerts appear, once the world is loaded and until it has been answered since the character connected, with the new version, the installed one and a button that opens your link (it stays until the player answers), and your addon gets `UPDATE_AVAILABLE`. Nothing is written in the chat.
- The newer version also shows on your card in the EbonAPI window, on your minimap button and in the **Updates** count of the window's footer, when the skin has one.

EbonAPI never downloads or installs anything. It tells the player, and the player decides.

## Quick example

```lua title="MyAddon.lua"
local api = EbonAPI:NewAddon("MyAddon", 1, 0)
local L = api:Locale({
  enUS = { UPDATE_BADGE = "New version: %s" },
  frFR = { UPDATE_BADGE = "Nouvelle version : %s" },
})

api:Version(GetAddOnMetadata("MyAddon", "Version"), "https://github.com/you/MyAddon/releases/latest")

local latest = api:AvailableUpdate()
if latest then
  api:Print(string.format(L.UPDATE_BADGE, latest))
end

api:On("UPDATE_AVAILABLE", function(event, name, latest, own, url)
  if name == "MyAddon" then
    api:Print(string.format(L.UPDATE_BADGE, latest))
  end
end)
```

Read the version from your `.toc` with `GetAddOnMetadata`: one number to maintain, and the code can never disagree with the file.

## How it works

### Two ways to declare it

In one call, when you get your handle. The version comes from the `## Version` line of your `.toc`:

```lua
local api = EbonAPI:NewAddon("MyAddon", 1, 0, {
  url = "https://github.com/you/MyAddon/releases/latest",
  updates = true,
})
```

You can give the version yourself with the `version` option (`version = "1.2.0"`). It needs `updates = true`, and it replaces the `.toc` line. A module that EbonAPI loads for you follows EbonAPI's own version, so `updates` registers nothing for it.

Or in two calls, which gives the same result:

```lua
local api = EbonAPI:NewAddon("MyAddon", 1, 0)

api:Version(GetAddOnMetadata("MyAddon", "Version"), "https://github.com/you/MyAddon/releases/latest")
```

Both declare your version for the notices and keep the link, which also shows on your card in the EbonAPI window. If you call both, the last call wins.

They differ on a bad version text. With `updates = true`, `NewAddon` raises an error, because the mistake is in your code or your `.toc`. For example, `updates needs a version, from the version option or ## Version in the .toc, got nil` means your `.toc` has no `## Version` line. `connection option "version" needs updates = true` means you gave `version` without `updates = true`. `api:Version` returns `false` instead, which suits a version you build at run time.

### Format

A version is `major.minor.patch`, such as `1.2.0`: three whole numbers separated by dots, 20 characters at most. A suffix made of a dash and a whole number, such as `1.2.0-3`, marks a development build. Other suffixes such as `-beta` are not versions. It is compared like the others but never announced as the latest, so players are never told to update to a build that is not released.

### The notice

The notice is a window in the player's language: it names your addon, says that a new version is available and gives the new and the installed version numbers (`MyAddon`, `1.3.0`, `1.2.0`). Its main button opens your link, or copies it when the game cannot open one; a second button closes the window. When you gave no link, or the link cannot be opened, the window has only the close button, and the link is written in it when you gave one. It shows once the player is in the world, never during combat (it waits for the combat to end), and one window at a time when several addons are announced. Once the player answers it (the download button, the close button or Escape), it is not shown again for that version until the character connects again. A reload of the interface does not show it again once answered; if the player has not answered, it is shown again after a reload. Logging out and in again, or switching character, shows it again, with no minimum delay. A newer version learned later is announced on its own.

`api:AvailableUpdate()` returns the newer version and your own while one is known, or `nil`.

`UPDATE_AVAILABLE` is sent when a newer version is known and the player has not answered the notice since the character connected, at most once per version each time the interface loads. It can therefore be sent again after a reload until the player answers. Call `api:AvailableUpdate()` when you draw your badge, and use the event to refresh it.

### How versions travel

Versions have no message of their own. Each released version you declared rides in the **announcement** EbonAPI sends once on the channel (the same one [Sharing](sharing.md) uses): the line lists `addon=version` for every declared release, next to the digest of the shared datasets. A player who hears an announcement compares your versions with theirs. When theirs is older than yours for some addon, EbonAPI sends its own announcement back after 2 to 8 seconds (`REPLY_MIN`, `REPLY_MAX`), and never twice within 30 seconds (`REPLY_COOLDOWN`), so a newer version spreads to a player who was already connected without a message per addon. A development build (`1.2.0-3`) is not listed in the announcement.

### What is remembered

The newest release seen is saved for the account, so the notice comes back at the next connection even if no one with that version is online. The version the player has answered is saved for the character and forgotten when the character connects, so once answered, a reload never repeats the notice, while logging out and in again, or switching character, brings it back. A notice not answered comes back after a reload. Once the player has updated, it is cleared at the next login.

### Who runs what

EbonAPI also knows which players run it, with which version and which modules. `EbonAPI:AskPlayers()` sends one short question on the channel; each player running a version that knows the question whispers one line back after 1 to 12 seconds, with their version, class, level and modules. Players with an older version are known only by their presence on the channel, and by their version when their announcement was heard. `PLAYERS_CHANGED` fires each time something is learned.

```lua
EbonAPI:On("PLAYERS_CHANGED", function()
  local info = EbonAPI:PlayerInfo("Bob")
  if info and info.modules then
    for _, module in ipairs(info.modules) do print(module.name, module.active) end
  end
end)

EbonAPI:AskPlayers()
```

| Function | Returns |
| --- | --- |
| `EbonAPI:AskPlayers()` | `true` when the question left, or `false` and `"not_joined"`, `"full"` or `"cooldown"`, the last one with the seconds left |
| `EbonAPI:PlayerInfo(name)` | a table with `version`, `class`, `level` and `modules` (a list of `{ name, active }`), each absent while unknown, or `nil` when the player is not known to run EbonAPI |
| `EbonAPI:ChannelPlayers()` | the sorted names of the other players on the channel, as read at the last call of `AskPlayers` |

The question is sent at most once every 120 seconds, and a player answers the same person at most once in that time.

## API

| Method | Arguments | Returns | Raises when |
| --- | --- | --- | --- |
| `api:Version(text, url?)` | version text, optional link | `true`, or `false` when the text is not a version | |
| `api:AvailableUpdate()` | | `latest, own`, or `nil` | |

`api:Version` also keeps `url` as your addon's link. Without `url`, the notice uses the link given to `NewAddon`. See [Two ways to declare it](#two-ways-to-declare-it) and [Connecting your addon](connection.md).

## Events

| Event | Arguments | Sticky | When |
| --- | --- | --- | --- |
| `UPDATE_AVAILABLE` | addon name, latest, own, url | no | a newer release of an addon this player runs is known, at most once per version at each load, until the player answers the notice since the character connected; `url` is `nil` when you gave none |

## Limits

| | Value |
| --- | --- |
| Version text | `major.minor.patch` or `major.minor.patch-N` (N = digits), 20 characters |
| Notice | once per connection of a character and per version; a reload of the interface does not bring it back once answered |
| Reply to an older version | 2 to 16 seconds later, at most once every 30 seconds |

!!! tip "🎮 Try it"
    **Esc → EbonAPI → Connected addons** shows each declared addon with its version, and the newer version on your card when one was seen.

## See also

- [Connecting your addon](connection.md) for the `updates` and `url` options and your card.
- [Cookbook: update notice](../cookbook/update-notice.md) for a badge that follows `UPDATE_AVAILABLE`.
