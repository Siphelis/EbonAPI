# 📡 Channel

Send a message to the players online who run EbonAPI; those who run your addon receive it. It travels through the hidden chat channel that every EbonAPI addon shares.

## What it does

- Joins the hidden channel for you and keeps it out of every chat window.
- Labels each message with your addon name and an **op**: a short word you choose to say what kind of message it is, such as `ROUTE` or `HELLO`. Only the functions listening to that addon and that op receive it.
- Accepts long bodies and delivers each one to the other players in one piece.
- Never delivers your own messages back to you.

## Quick example

```lua
local api = EbonAPI:NewAddon("MyAddon", 1, 0)

local L = api:Locale({
  enUS = { HELLO_SAID = "%s says: %s" },
  frFR = { HELLO_SAID = "%s dit : %s" },
})

api:OnChannel("HELLO", function(sender, body)
  api:Print(string.format(L.HELLO_SAID, sender, body))
end)

api:On("CHANNEL_JOINED", function()
  api:Say("HELLO", "hi from " .. UnitName("player"))
end)
```

## How it works

```mermaid
sequenceDiagram
    participant Alice as Alice's MyAddon
    participant Bob as Bob's MyAddon
    Alice->>Bob: api:Say("HELLO", body)
    Note over Bob: fn("Alice", body, "MyAddon", "HELLO")
```

**Joining.** EbonAPI joins the channel at every login, even when no addon uses it: this is how it learns that a newer version is out. After login, the client rejoins the channels of the last session by itself, a few seconds later; a join sent before that would register the channel twice and break the player's outgoing chat. So when the channel is already there, restored by the client or kept through a `/reload`, EbonAPI takes it at once, as soon as it appears; otherwise its first join waits: it is sent 30 seconds after login. `CHANNEL_JOINED` then fires with the channel's number; it is sticky, so subscribing late still calls you at once. If the game drops the channel, `CHANNEL_LOST` fires and EbonAPI joins again on its own. If the player already uses every channel slot the game allows, EbonAPI keeps trying, reports it on the **Problems** page, never in the chat: `the Ebonhold channel is not joined after 4 attempts (31 s)`. The report clears by itself once the channel is joined.

**Sending.** `api:Say(op, body)` returns `true` when your body is queued. When nothing is queued it returns `false` and a second value that says why: `"not_joined"` when the channel is not joined yet (your body is not kept; EbonAPI asks to join), or `"full"` when the queue has no room for the whole body. Wait for `CHANNEL_JOINED` before you call it, as the example does. A body that breaks a rule below raises an error whatever the state of the channel. A queued body leaves at one item every 0.15 seconds. An item is one part of a body, so a long body takes several items and a moment to go out.

**What leaves first.** The queue is shared by every addon and works on two rules:

- **A small line is never held behind a long message.** A one-line message goes out between the parts of a long body (and before them), and the players with a message waiting take turns, so a long body of one addon does not block the short messages of the others.
- **The player's chat goes first.** After a message the player sends in a chat window, EbonAPI sends nothing on the channel for 1 second (`CHAT_PAUSE`).

**Receiving.** Your function gets `fn(sender, body, addon, op)`. `sender` is the character name without the realm. A long body is delivered once, complete. If its parts stop arriving for 30 seconds, it is discarded.

**Who receives it.** Every online player whose EbonAPI has joined the channel receives the message. Only the addons listening to your addon name and op are called; for every other player it is ignored.

**When your addon unloads.** Every listener your handle added is removed.

## Rules for the body

- A string, without the `|` character: the client would read it as a formatting code. Numbers and tables need your own encoding.
- Any text, accents included.
- Up to about 3,600 bytes with a short addon name and op. A longer body is a contract error whose message gives the exact limit in bytes.
- Keep the op short: the longer your addon name and op, the less room is left for the body.
- The addon name is always your handle's own name. You cannot send under another name.

## Wire format

On the channel, each line has this form:

```
EA1:<addon>:<op>:<number>/<part>/<total>:<coded body>
```

- `EA1` is the tag, as before.
- `<number>` identifies the message. `<part>` is the position of this line in the message, starting at 1, and `<total>` is the number of lines the message takes.
- The separator between `<number>` and `<part>` is `/`. Players on the older version wrote a dot there; see [Older versions](#older-versions).

The transport codes the body before it cuts it into lines: each `.` becomes `!0` and each `!` becomes `!1`. The whole body is coded at once, so no line of this format contains a dot. The receiver decodes the whole body after its parts are put together, and your function gets the text exactly as you wrote it. The coding is transparent: `Say` and `OnChannel` work with plain text, dots and exclamation marks included.

Each source `.` or `!` becomes a two-byte token (`!0` or `!1`). That adds one byte to the encoded body relative to the original character and counts toward the body limit; it can also require another packet when the encoded body crosses a packet boundary (see [Limits](../reference/limits.md)). A `!` that is not followed by `0` or `1`, or that ends the body, makes the body invalid: it is not delivered, and it counts as a `code` rejection.

**Reason for encoding.** Some chat filters scan channel messages for URL patterns. EbonAPI payloads can be long strings without spaces; escaping dots keeps literal dots out of the transmitted payloads.

**Channel filter.** EbonAPI registers a `CHAT_MSG_CHANNEL` filter and keeps it first in the filter list. It returns `true` for messages from the EbonAPI channel, recognized by channel number or name, so they are suppressed from chat display. EbonAPI restores the filter's first position while the channel is enabled and removes it when the channel is disabled.

### Older versions

Clients that use the old dot-separated header cannot read the new slash-separated data format. To tell them a newer version exists, EbonAPI relays its version list in the old format: `EA1:EbonAPI:V:<number>.1/1:~~,<versions>`, with the body not coded. The mark `~~,` identifies a relay sent by this version. A relay from an older client carries the mark `~,`; EbonAPI takes it as a relay and passes it on, without reading the versions it contains.

A relay is scheduled when EbonAPI joins the channel, when it receives a version list in the old format and when it hears the announcement of a player on version 3.4.0 or older. A relay heard from another player cancels it. It leaves at most once every 10 minutes, as one old-format line, or as several old-format parts when the line is longer than 255 bytes. Old-format lines are never delivered to `OnChannel` listeners and never counted as rejections.

## API

| Method | Arguments | Returns | Raises when |
| --- | --- | --- | --- |
| `api:OnChannel(op, fn)` | op, `fn(sender, body, addon, op)` | `true`, or `false` if this function is already registered for this op | op is not a string of letters and digits, fn is not a function |
| `api:OffChannel(op, fn)` | op, function | `true` if something was removed | |
| `api:Say(op, body?)` | op, string (empty when omitted) | `true` when queued; otherwise `false` and a reason, `"not_joined"` or `"full"` | op invalid, body not a string, body contains `\|`, body too long, op too long |
| `api:IsChannelJoined()` | | `true` while the channel is joined | |

## Events

| Event | Arguments | Sticky | When |
| --- | --- | --- | --- |
| `CHANNEL_JOINED` | channel number | yes | the channel is joined, at login and after each loss |
| `CHANNEL_LOST` | | no | the game dropped the channel; EbonAPI joins again |
| `SEND_FAILED` | `"channel"`, the raw line EbonAPI tried to send (a part of your body with EbonAPI's header in front) | no | the game refused an item when EbonAPI sent it, or a long body was cut short (also fires for whispers, with the kind `"whisper"`) |

## Limits

| | Value |
| --- | --- |
| Body size | about 3,600 bytes with short names; the error message gives the exact figure |
| Incomplete body | discarded after 30 seconds without a new part |
| First join after login | as soon as the client restores the channel; when it does not, EbonAPI joins 30 seconds after login |
| Queue | 500 waiting items for channel messages and whispers together (`PEER_CAP`; a body takes one item per part), one item leaving every 0.15 seconds (`SEND_INTERVAL`); a body of several parts is refused when the parts of its addon already waiting would pass 250 (`LANE_CAP`) |
| Line size | 255 bytes at most per line (`LINE_MAX`); a body is cut in at most 16 parts |
| After a chat message of the player | 1 second without a channel line (`CHAT_PAUSE`) |

### Error messages

| Message | When |
| --- | --- |
| `EbonAPI.Channel.on expects an alphanumeric op for MyAddon, got <value>` | `OnChannel` with an invalid op |
| `EbonAPI.Channel.on expects a function for MyAddon:HELLO, got <type>` | `OnChannel` without a function |
| `EbonAPI.Channel.say expects a text body for MyAddon:HELLO, got <type>` | `Say` with a body that is not a string |
| `EbonAPI.Channel.say: the body of MyAddon:HELLO contains '\|'` | `Say` with a `\|` in the body |
| `EbonAPI.Channel.say: body of <length> bytes for MyAddon:HELLO, the limit is <limit> bytes` | the body is too long |
| `EbonAPI.Channel.say: op too long for MyAddon:HELLO` | the addon name and op leave no room for a body |

`Say` with an invalid op raises the same op message as `OnChannel`, starting with `EbonAPI.Channel.say`.

!!! tip "🎮 Try it"
    Send problems appear in the **Problems** page; switch on **Show network errors** there to see them on screen.

## See also

- [Whispers](whispers.md) to reach one player instead of everyone.
- [Sharing](sharing.md) when what you want is a dataset that every player ends up with, without writing the exchange yourself.
