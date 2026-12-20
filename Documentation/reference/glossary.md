# Glossary

The words these pages use. Each has one meaning.

**Addon name**
: The name given to `EbonAPI:NewAddon`. Your identity in every service: message tag, saved data bucket, channel messages, datasets.

**Ash, Soul Ashes**
: The currency of a run. `spendable` is what you can still spend, `committed` what is already committed.

**Body**
: The text carried by a message: a server message, a channel line, a whisper.

**Affix**
: A bonus engraved on a piece of gear. `EbonAPI.Affixes` reads the families and the text of the affixes the game knows. In the Kit, the affix tile and the affix row show one.

**Anvil**
: The Enchanted Anvil, where you upgrade a legendary echo. `Toolbelt.Owned("anvil")` tells whether you carry the portable one. The actions `QueryLegendaryUpgrade` and `UpgradeLegendary` use it, and the refusal `anvilTooFar` means you stand too far from an anvil.

**Brick**
: One kind of control the interface is built from, such as a button or a check box. A skin chooses one brick per slot, or brings its own.

**Brick slot**
: The place of one kind of brick, such as `button` or `toggle`. The slots are listed in [Skins: Bricks](../guides/skins.md#bricks).

**Bridge**
: The service that reads server messages and sends yours: `api:OnServer`, `api:SendServer`.

**Build**
: One slot of Echo builds, as the server describes it: a slot number, a name, its kind (a live loadout or a wishlist) and its echoes. `State.BuildEchoes(build)` gives its echoes.

**BuildMark**
: The mark the build rail draws on a build: one look for the build you selected, one for the build that is active. Each skin has its own (`EbonAPI.BuildMark`, and a version for Azeroth).

**Card**
: The box of an addon under **Connected addons**: its icon, name and version, its notes and author, and its buttons. Not the `card` element of the Kit nor the `card` brick slot, a row of the Hero's Call Board (see [Elements: Board](elements.md#board)), nor the `card` brick of the `group` slot, nor the `card` color of the palette.

**Catalog**
: Two things. The **echo catalog** is the lookup of every echo by spell id, see [Echo catalog](echo-catalog.md). The skin **Catalog** is EbonAPI's list of every skin parameter and brick slot.

**Channel**
: The shared line EbonAPI gives every addon for talking to other players' copies of the same addon. Its messages carry your addon name and an op. EbonAPI joins it by itself once an addon is connected.

**Connection options**
: The fourth argument of `EbonAPI:NewAddon`: `icon`, `url`, `updates` and `version`.

**Consumer**
: An addon registered with `NewAddon`. **Connected addons** lists them.

**Contract error**
: A Lua error raised because a call broke the rules: wrong type, invalid name, body too long. A bug to fix.

**Choice (reached)**
: A Kit element that shows a few options as a segment or as chips. An option can be marked `reached`, for a step the player already got to, and a skin styles it with the `widgets.choice.*.reached.*` parameters.

**Dataset**
: What `api:Share` publishes: a name, a state and a text, sent to the other players as soon as it changes and fetched by those who miss it.

**Development build**
: A version text with a suffix, such as `1.2.0-3`. It is never listed in the announcement as a newer release.

**Dress (of the Hero's Call Board)**
: The look a skin whose `board.dress` is `true` lays over ProjectEbonhold's Hero's Call Board, the window `EbonholdCallboardFrame`. Everything it changes is given back as it was when it is taken off. `api:BoardDress()` tells where it stands. See [Skins: dressing the Hero's Call Board](../guides/skins.md#dressing-the-heros-call-board).

**EbonAPI window**
: EbonAPI's settings window, opened from **Esc → EbonAPI**. Its tabs hold EbonAPI's pages and those of every addon that registered options.

**Echo profile**
: The class, echoes and ban lists of a player's builds, as compact texts that EbonAPI encodes and decodes. They travel as a shared dataset, not as a message of their own. See the [Echo profile](../guides/echo-profile.md) guide.

**Echo, echoes**
: The perks of a build. Each has a spell id, a number of stacks and a locked flag.

**Element**
: One piece of the Kit, such as a button, a list or a table, made with `container:Add` or `api:Create`.

**Feature**
: A flag telling whether a piece of ProjectEbonhold is present: `api:HasFeature`, `FEATURE_CHANGED`.

**Extraction, PeText**
: The service behind the legendary upgrade at the anvil. `EbonAPI.Extraction.PeText(key)` returns a text of ProjectEbonhold by its key.

**Handle**
: The object `EbonAPI:NewAddon` returns, `api` in every example. It carries every service.

**Hero's Call Board**
: The board of ProjectEbonhold 37 that posts contracts (daily, weekly or once) to accept and, once finished, to claim: opcodes 1240 to 1242, the `Callboard` service. It replaced the old Objectives Board and its rerolls. EbonAPI parses it into `SERVER_CALLBOARD` (see [Server: Call Board](../guides/server.md#call-board)), and the skin can dress its window (see **Dress**); AutoCallboard works with it, see [AutoCallboard](../modules/autocallboard.md).

**Hash**
: A short text computed from some content: the same content always gives the same hash. `Profile.Signature` computes one, so you can tell that a text did not change without reading it.

**Key**
: What other players know of a dataset before they have its text: your addon name, the dataset name and its state.

**Kit**
: The windows and elements EbonAPI lends to addons for their own interface.

**Living page, living tree**
: The moving backgrounds of a page and of the skill tree (`EbonAPI.LivingPage`, `EbonAPI.LivingTree`). They are part of EbonAPI's look.

**Live loadout**
: A build the player plays, `kind == "live"`. On ProjectEbonhold 37 its echoes column only keeps what the run owns, and the build itself is its memory.

**Loot cards**
: The cards you pick from when a loot choice opens. `EbonAPI.LootCards` can choose for you and sell the cards you do not take, for example when `IsSellLowerEnabled()` is true.

**Loadout**
: A skill tree layout from the server: an id, a name and the rank of each node.

**Memory**
: The echoes a live loadout keeps between runs, sent by ProjectEbonhold 37 in the sixth column of the build list: a list of `{ spellId, stacks, remaining }`. Called the souvenir in the game.

**Migration**
: A function that runs once, per account or per character, to move saved data to a new layout.

**Minimap button**
: An addon's button around the minimap, from `api:MinimapButton`. The player places it, groups it in EbonAPI's button, or hides it.

**Module**
: An addon shipped in EbonAPI's package. The player turns it on or off on the **Modules** page or in the game's addon list: both show the same state. Examples: AutoCallboard, EbonBuilds, SkillTreeAutoLoad. See [Modules](../guides/modules.md).

**Performance**
: The EbonAPI window page that measures the memory and running frames of every addon. See [Performance](../guides/performance.md).

**Options table**
: The description of an addon's settings, passed to `api:Options`. EbonAPI validates and renders it in its window. Its types and fields are listed in [Interface](../guides/interface.md#the-options-table).

**Op**
: The short alphanumeric word that names a kind of channel line or whisper stream within an addon.

**Opcode**
: The number that names a kind of server message. `EbonAPI.SS` and `EbonAPI.CS` give them names.

**Packet, part**
: A body too long for one message is sent in several pieces and put back together by the receiver.

**Palette**
: The named colors of a skin, such as `heading` or `muted`.

**Parameter**
: One appearance setting offered by EbonAPI: background, accent, scale, opacity, shadow, corners, tabs, locked. In an addon's own windows, the player's choice wins, then the addon's value, then the value of the player's skin.

**Peer**
: Another player exchanging with this one over the channel or by whisper.

**Prefix**
: The label of an addon whisper. Each addon chooses its own.

**Queue**
: The waiting line for everything EbonAPI sends, to the server, to the channel and to other players. Your calls join it, so a send can leave a moment after you call it. It sends one message every 0.15 seconds, groups small channel lines and lets them pass before the parts of a long message.

**Run**
: The current Ebonhold run, as the server describes it: soul points, resurrections, rerolls, banishes, freezes.

**Scope**
: Where a saved value lives: the account, or one character.

**Server state**
: What EbonAPI decoded from the server so far: run, ash and the other currencies, multiplier, builds, loadout, the Hero's Call Board, and, once asked for, the echoes. `api:State()`.

**Service**
: One group of handle methods: events, logging, storage, localization, interface, connection, Kit, minimap button, skins, server, ProjectEbonhold, channel, whispers, sharing, versions, echo profile, performance.

**Session**
: A period of play. A new session starts when a character logs in 10 minutes or more after the last time it was seen.

**Skin**
: A Lua file that sets the look of the interface: its parameters, its palette and its bricks. The player picks one under **Appearance**.

**Skin parameter**
: One value a skin sets, such as `header.height`. All of them are listed in [Skin parameters](skin-parameters.md).

**State (of a dataset)**
: The whole number that says how new a dataset is. By default, a higher state replaces a lower one.

**Sticky event**
: An event that keeps its last value and replays it to every later subscriber.

**Store**
: What `api:DB()` returns: `db.account`, `db.char` and the migration methods.

**Stream**
: A whisper body split into parts and reassembled on the other side, with an op and an id.

**Ticker**
: A function that runs again and again at an interval you choose, set with `api:Tick`.

**Toolbelt**
: The tools of ProjectEbonhold, `vendor`, `loot` and `anvil`. `Toolbelt.Owned(tool)` tells whether you own one.

**Translation table, `L`**
: The live table `api:Locale` returns, English underneath and the active language on top.

**Whisper**
: A message from your addon to one player. It does not show in chat.

**Wishlist**
: A build entry that lists wanted echoes, `kind == "wishlist"`. It is never played. The one highlighted in the game is the `design` of the build list.

**WoW event**
: An event of the game client, such as `PLAYER_ENTERING_WORLD`, listened to with `api:OnEvent`.
