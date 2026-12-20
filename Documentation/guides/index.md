# Guides

One page per service. Each page starts with what the service does and a short example, then lists its methods, and ends with a See also list of related pages; it adds how it works, events and limits when the service has them.

| Guide | Read it when you want to |
| --- | --- |
| [Events and tickers](events.md) | React to `READY`, to what EbonAPI learns, to the game client, or run code every few seconds or once after a delay |
| [Logging](logging.md) | Talk to the player with notifications on screen, report refusals, keep debug output in the trace |
| [Storage](storage.md) | Save settings per account or per character, apply defaults, migrate old data |
| [Localization](localization.md) | Translate your addon and follow the language of the game client |
| [Connecting your addon](connection.md) | Give your icon and project link, and open links in the player's browser |
| [Interface](interface.md) | Put your settings in the EbonAPI window, or follow the player's appearance in your own |
| [Kit](kit.md) | Build your own windows from EbonAPI's elements |
| [Minimap button](minimap.md) | Put a button around the minimap |
| [Quest log](quest-log.md) | Let the player abandon several quests at once, and read, check and abandon quests by number |
| [Skins](skins.md) | Write a skin that changes the whole look of the interface |
| [Server](server.md) | Receive run data, Soul Ashes, builds, loadouts and the Hero's Call Board; send requests by opcode |
| [Decoders](decoders.md) | Turn a server message into a table, only when you ask for it |
| [Client messages](client-messages.md) | See what ProjectEbonhold sends to the server with `CLIENT_MESSAGE` and `api:OnClient` |
| [Actions](actions.md) | Ask the server for something with one call: lock, banish, wishlists, run and world requests, and read the result and the refusals |
| [Echo state](echo-state.md) | Read the current echo offer, the echoes you own, the orbs and the catalogue |
| [Echo catalog](echo-catalog.md) | Look up any echo by spell id: quality, classes, group, base name, variants and sorted lists |
| [Client data](client-data.md) | Get the classes, specializations, echo qualities and echo families, with their names, colors and icons |
| [ProjectEbonhold](ebonhold.md) | Detect the Ebonhold client and reach its services without crashing when they are absent |
| [Channel](channel.md) | Broadcast a line to every player who runs your addon |
| [Whispers](whispers.md) | Send a line, or a long stream, to one player |
| [Sharing](sharing.md) | Publish a dataset and let EbonAPI spread it between players |
| [Versions](versions.md) | Tell players when a newer version of your addon is out |
| [Echo profile](echo-profile.md) | Learn the class, build slots and ban lists of other players |
| [Performance](performance.md) | Measure your addon's memory, CPU and running frames |
| [Modules](modules.md) | Ship your addon as a module of EbonAPI, loaded on demand when the player turns it on |

For a first addon, read Events, Logging, Storage and Localization. Add the others as you need them: each one works on its own.
