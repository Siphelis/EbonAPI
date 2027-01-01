# 🏰 ProjectEbonhold

Find out which parts of ProjectEbonhold are running, and use them without breaking your addon when they are missing.

## What it does

ProjectEbonhold is the addon that ships with the Ebonhold client: perks and echoes, skill tree, Hero's Call Board, Toolbelt, checkpoints, hardmode, orbs. Its content changes with the client's versions, and a player may run without it. EbonAPI checks what is there at login and each time the player enters the world, and gives you:

- **features**: a flag per piece of ProjectEbonhold, with `api:HasFeature(name)` and the `FEATURE_CHANGED` event;
- **`EBONHOLD_READY`**, a sticky event that fires once ProjectEbonhold has built everything it builds when the player enters the world;
- **accessors**: one function per piece of ProjectEbonhold, returning that piece or `nil`, and `Service(name)` for any other;
- a safe way to **hook** its functions, and a way to **send** to the server through its own sender.

## Quick example

```lua title="MyAddon.lua"
local api = EbonAPI:NewAddon("MyAddon", 2, 3)
local Ebonhold = api:Ebonhold()

local L = api:Locale({
  enUS = {
    NO_PERKS = "ProjectEbonhold is not running: perk names are unavailable.",
    TIER = "Torment tier here: %d",
  },
  frFR = {
    NO_PERKS = "ProjectEbonhold n'est pas lancé : les noms des bonus sont indisponibles.",
    TIER = "Palier de Tourment ici : %d",
  },
})

api:On("EBONHOLD_READY", function(event, features)
  if not features.PerkDatabase then
    api:Warn(L.NO_PERKS)
    return
  end

  local frame = Ebonhold.PerkFrame()        -- built by ProjectEbonhold when the player entered the world
  local tier = Ebonhold.EffectiveHardmodeTier()

  if tier then
    api:Debug(string.format(L.TIER, tier))
  end
end)
```

## Features

Each feature says whether one piece of ProjectEbonhold is there. `api:HasFeature(name)` returns the last answer, `true` or `false`; an unknown name gives `false`. `FEATURE_CHANGED(name, available)` fires when an answer differs from the previous one. `Ebonhold.Detect()` checks now and returns a copy of the whole table, feature name to boolean.

The first check has no previous answer, so at login `FEATURE_CHANGED` fires once for every feature, the missing ones included, in the order of the table below.

| Feature | Present when |
| --- | --- |
| `ProjectEbonhold` | the client addon is loaded |
| `Objectives` | its Objectives service exists (the old Objectives Board; the Hero's Call Board replaced it) |
| `Checkpoints` | its checkpoints exist |
| `Hardmode` | its hardmode exists |
| `Perks` | its perks exist |
| `PerkDatabase` | its perk database exists |
| `PerkUI` | its perk window logic exists |
| `Orbs` | its orbs exist |
| `EchoJournal` | its echo journal exists |
| `PlayerRun` | its run exists |
| `SkillTree` | its skill tree exists |
| `SkillTreeFrame` | the skill tree window exists |
| `TalentDatabase` | the talent database is loaded with its nodes |
| `Utils` | its encoding helpers exist |
| `RequestLoadout` | it can ask the server for the loadouts |
| `sendToServer` | it can send messages to the server |
| `openLink` | the client can open a link in the browser, or copy it; see [Connecting your addon](connection.md#links) |

There is no feature for the Hero's Call Board, the Toolbelt, the perk window frame or the collections window: reach those through `Ebonhold.Callboard()`, `Ebonhold.Service("ToolbeltService")` or `Ebonhold.PerkFrame()`, and test the result.

### When the features are checked

| Moment | What happens |
| --- | --- |
| `PLAYER_LOGIN`, before `READY` | the first check; `FEATURE_CHANGED` once per feature |
| each `PLAYER_ENTERING_WORLD` (a loading screen) | a check at once, and a second one a moment later, once every handler of that event has run; `FEATURE_CHANGED` for each answer that differs from the previous one |
| the first of those second checks in the session | `EBONHOLD_READY(features)` |

The check is not continuous: a piece ProjectEbonhold creates in the middle of the session is seen at the next loading screen, not at once. ProjectEbonhold sets up its services when it loads, so the answers at `EBONHOLD_READY` hold for the session.

### Frames born late

ProjectEbonhold builds some of its frames in its own `PLAYER_ENTERING_WORLD` handler, after `READY`: `ProjectEbonholdPerkFrame` is one of them. At `READY`, `Ebonhold.PerkFrame()` may still be `nil`. Look such frames up in `EBONHOLD_READY`, with their accessor or `Ebonhold.Frame(name)`: it is sticky, so a module loaded late still gets it, and the frames exist by then.

## Accessors

`api:Ebonhold()` returns the module; `EbonAPI.Ebonhold` is the same table. Most accessors return the object or `nil`; the table below says what each one returns. `PerkFrame()`, `SkillTreeImportButton()` and `SkillTreeFrame()` return the game's own object as it is when it is a table, and `nil` otherwise. Test the result, or test the feature first.

| Function | Returns |
| --- | --- |
| `IsPresent()` | `true` when ProjectEbonhold is loaded |
| `Raw()` | the `ProjectEbonhold` table itself, or `nil` |
| `ServiceFunction(owner, name)` | the function `name` of the service `owner` (`"PerkService"`, for example), or `nil`. It is silent: a missing service is a normal case here, not a reported problem |
| `Service(name)` | any entry of the `ProjectEbonhold` table that is a table, by its own name, such as `"Callboard"`, `"ToolbeltService"` or `"PerkService"`; `nil` otherwise |
| `Frame(name)` | any frame of ProjectEbonhold by its global name, such as `"skillTreeScroll"`; `nil` until ProjectEbonhold creates it. It reads the global without triggering anything, so it is safe to call early |
| `Callboard()` | the Hero's Call Board service, with `Request()`, `Accept(questId)`, `Claim(questId)`, `ClaimAll()` and `Abandon(questId)`. EbonAPI decodes the board itself, and gives its categories in the order of its tabs, its states, its cadences and the zone of a contract: see [Server: Call Board](server.md#call-board) |
| `CallboardUI()` | the Hero's Call Board window logic; its frame is `EbonholdCallboardFrame` |
| `Checkpoints()` | the checkpoints |
| `Hardmode()` | the hardmode |
| `CurrentHardmodeTier()` | the player's own Torment tier, as ProjectEbonhold holds it (its `currentHardmodeTier` field); `nil` when ProjectEbonhold is absent (see below) |
| `EffectiveHardmodeTier()` | the tier of the content the player stands in: the instance's when the instance has its own, such as a Dungeon Finder group at its leader's tier, else `CurrentHardmodeTier()` |
| `Perks()`, `PerkDatabase()`, `PerkUI()`, `PerkFrame()` | the perks, the perk database, the perk window logic, the perk window frame |
| `PerkDropSources()`, `PerkDropSourceByGroup()` | the `PerkDropSources` and `PerkDropSourceByGroup` entries of ProjectEbonhold |
| `PlayerRun()`, `PublishedRunData()` | the run service, and the run it publishes; `PublishedRunData()` is `nil` until ProjectEbonhold read a run message (a table with a `soulPoints` number) |
| `SkillTree()`, `SkillTreeFrame()`, `SkillTreeImportButton()`, `TalentDatabase()` | the skill tree, its window, its import button, the talent database |
| `WorldMapBounds()` | the `WorldMapBounds` entry of ProjectEbonhold |
| `Orbs()` | the orbs |
| `EchoJournal()` | the `EchoJournal` entry of ProjectEbonhold |
| `OptionsService()` | the options |
| `Utils()` | encoding helpers, with `EncodeVarInt` and `Base64Encode` |
| `CanRequestLoadout()`, `RequestLoadout()` | whether loadouts can be requested, and the request itself |
| `OpcodeCS(name)` | the number ProjectEbonhold uses for one of its outgoing opcodes, or `nil` |
| `LinkMethod()`, `OpenLink(url)`, `LinkTip()` | what the client can do with a link (`"open"`, `"copy"` or `nil`), doing it, and the sentence that explains it to the player |
| `Detect()` | probes now, returns a copy of the feature table |
| `Summary()` | two lists, each sorted by name: features present, features missing |
| `Objectives()`, `ObjectivesUI()` | the old Objectives Board service and window, or `nil` when ProjectEbonhold has none |
| `CallboardStartZone()` | the service that picks the start zone of the Hero's Call Board, or `nil` |
| `Text(english)` | the player's-language text ProjectEbonhold holds for that English text; the English text itself when it has none or is absent |

**The Torment tier.** Until the server answers, ProjectEbonhold may hold tier 1 as a placeholder, after a `/reload` too. `CurrentHardmodeTier()` returns what it holds without any check, so a `1` can be that placeholder. Send nothing that depends on the tier before the server has given it, and read it again when it matters.

!!! note
    These objects belong to ProjectEbonhold. Their contents follow the client's own versions. EbonAPI guarantees that the features tell you what is there; it does not document what is inside.

## Services

The accessors return the services of ProjectEbonhold, and `Ebonhold.Service(name)` reaches every one, the ones without an accessor of their own included, such as `"ToolbeltService"`:

```lua
local callboard = Ebonhold.Callboard()   -- the same table as Ebonhold.Service("Callboard")

if callboard and type(callboard.Request) == "function" then
  callboard.Request()
end
```

When ProjectEbonhold has a function for what you want, call it rather than sending the opcode yourself: it updates the game's own windows and keeps its own state right. The modules of EbonAPI work this way: AutoCallboard goes through the `Callboard` service, EbonBuilds through `PerkService` and `OrbService`. Test each function before you call it, as above: a client version may lack it.

`Ebonhold.PlayerPosition()` gives where the player stands. On success it returns a new table `{ north = number, west = number, height = number or nil, serverMap = number or nil, source = "client" or "map" }`: `north` and `west` are the world coordinates on the north and west axes, as ProjectEbonhold uses them, `height` is the altitude in the same unit, `nil` when `source` is `"map"`, and `serverMap` is the server's map ID (0, 1, 530, 571...), `nil` while it is unknown (inside an instance, or when the world map shows another continent). `source` is `"client"` when the client's own position function answered, and `"map"` when the position was converted from the displayed map (outside instances only). On failure it returns `nil` and a table `{ tried = { ... }, indoors = boolean }`. `tried` is a list of stable codes, one per path attempted, in order: `client:absent` (client function missing), `client:no-numbers` (client function gave no numbers), `map:no-position` (map shown without a position, or at (0, 0)), `map:no-bounds` (shown map missing from `WorldMapBounds`), and `map:indoors` (inside an instance). No localized text is ever in that value. `indoors` is `true` inside an instance. It never raises an error. The client path is tried first, then the displayed map; the server map ID never comes from the client function, but from the fifth field of `WorldMapBounds` once the map is confirmed, and it is reset at each `PLAYER_ENTERING_WORLD`. When the zone's bounds are unknown, or do not confirm the position, a forced search runs: `SetMapToCurrentZone`, then `SetMapZoom(GetCurrentMapContinent())` if that value is above 0. The map is then set back to the zone with `SetMapToCurrentZone`, even when the confirmation fails. This forced search runs once per world entry, only outside instances, only while the world map is closed, and only when `WorldMapBounds` is loaded; otherwise it stays available for the next read. A read never triggers the search while the world map is open. When the zone has no bounds, the position is read on the continent map, converted with that map's bounds, and the map is then set back to the zone. It is never `(0, 0)`. Modules call this entry and never ProjectEbonhold or the client directly.

## Acting through ProjectEbonhold

These functions call ProjectEbonhold's own services. Each returns `true` when the call went through. Otherwise it returns `false` and a problem object. None raises an error.

| Function | What it does | Problems |
| --- | --- | --- |
| `Ebonhold.SelectPerk(spellId)` | chooses one of the echoes offered now | `PE.PERK_BAD_ID` (not a positive number), `PE.PERK_BUSY` (the previous choice is not answered yet), `PE.PERK_NO_OFFER` (nothing is offered), `PE.PERK_NOT_OFFERED` (that echo is not among the offered ones), `PE.PERK_REFUSED` (refused without a reason), `PE.CALL_FAILED` |
| `Ebonhold.UseCheckpoint(checkpointId)` | uses a checkpoint | `PE.CHECKPOINT_INVALID` (not a positive number), `PE.MISSING`, `PE.CALL_FAILED` |
| `Ebonhold.ConfirmSpend(spellId, orbs, stay)` | confirms spending `orbs` orbs on an echo. ProjectEbonhold then closes the echoes window; with `stay` true, the window stays open | `PE.SPEND_INVALID` (`spellId` not a positive number, or `orbs` not a whole number of 1 or more), `PE.MISSING`, `PE.CALL_FAILED` |
| `Ebonhold.ShowEchoes(shown)` | shows or hides the echo collections window (`shown` is true or false) | returns `false` alone when ProjectEbonhold or that function is absent |
| `Ebonhold.OpenHardmode()` | opens the difficulty window of ProjectEbonhold, the one its skull icon opens; when it is already open, brings it in front | returns nothing when ProjectEbonhold or its skull icon is absent |
| `Ebonhold.SetSpendBlocker(fn)` | `fn(spellId)` runs before each orb spend; when it returns true, the spend is dropped. One blocker at a time; a new one replaces the old | `PE.SPEND_INVALID` when `fn` is not a function |
| `Ebonhold.OnSpendRequest(fn)` | adds a listener `fn(spellId)` called before each orb spend; when it returns true, the spend is dropped. A listener that raises an error is reported as `PE.CALL_FAILED` and ignored | `PE.SPEND_INVALID` when `fn` is not a function; `PE.MISSING` when the orb service is absent |

Reading helpers, with no problem object:

- `Ebonhold.HasMemoryCard()` returns `true` when one of the echoes offered now is guaranteed.
- `Ebonhold.HasNoGrantedPerk()` returns `true` when the player holds no echo, `false` when they hold some, and `nil` when it cannot be known.
- `Ebonhold.IsOfferPending()` returns `true` or `false`; `nil` and a problem object when the orb service is absent or raised an error.

Example of a message you can meet: `the echo 12345 is not among the echoes offered, so no echo was chosen`. It means `SelectPerk(12345)` was refused because that echo is not in the current offer. Read the offer again, then retry.

## Opening a link

`api:OpenLink(url)` opens the link in the player's browser when the client offers it, or copies it when the client can only copy. It returns `"open"`, `"copy"`, or `nil` when the client can do neither and nothing happens, or when the client's function raised an error (the error is reported, not raised). `api:LinkMethod()` tells which one applies to a web address without acting. `api:LinkTip()` returns the sentence to show the player next to your link, in their language, or `nil` when nothing applies:

| Method | English text of `api:LinkTip()` |
| --- | --- |
| `"open"` | Opens this link in your browser. |
| `"copy"` | Copies this link: paste it into your browser. |

`api:OpenLink` raises `EbonAPI: <addonName>: api:OpenLink expects a URL text, got <type>` when `url` is not a non-empty text; for an empty text the message ends with `got an empty string`. `EbonAPI:OpenLink(url)`, `EbonAPI:LinkMethod()` and `EbonAPI:LinkTip()` do the same without a handle; the error then reads `EbonAPI:OpenLink expects a URL text, got <type>` or `got an empty string`.

## Hooking a function

Hook ProjectEbonhold through `api:HookEbonhold`, never by replacing its functions yourself or with `hooksecurefunc`:

```lua
api:HookEbonhold("PerkUI", "Show", function(original, ...)
  api:Debug("perk window opening")
  return original(...)
end)
```

`api:HookEbonhold(path, key, wrapper)` replaces `target[key]` with a function that calls your wrapper, giving it the original function first, and returns whatever your wrapper returns. It returns `true` when the hook is in place. Otherwise it returns `false` and a `PE.HOOK_FAILED` problem object, whose `reason` fact is `"the function to hook does not exist"` when the target is missing or `target[key]` is not a function, `"no wrapper function was given"` when `wrapper` is not a function (nothing is replaced), and `"already hooked"` when this same wrapper is already registered on that function. The first two failures are also kept in the diagnostics until a later hook of the same function succeeds. EbonAPI checks the hooks at each loading screen. When another function has taken the place of the hook, EbonAPI watches the next calls: an addon that still calls the hook changes nothing, and a call that no longer reaches it is reported as `PE.HOOK_REPLACED`. Adding or removing a wrapper never removes what another addon placed on the same function.

The wrapper belongs to your addon: `api:OffAll()` makes it transparent. It stays in the chain but only passes the call on to `original`, so the other addons' hooks keep working. `Ebonhold.Hook(path, key, wrapper)` does the same without an owner; nothing ever removes such a hook.

Hooks chain. Several addons can hook the same function: the wrappers run in the order they were registered, each with the same signature `wrapper(original, ...)`. The `original` a wrapper receives calls the next wrapper in the chain, and the last one calls ProjectEbonhold's own function. A wrapper that does not call `original` stops the chain there.

`path` is one of these:

- `nil`, for the `ProjectEbonhold` table itself;
- a text, the name of an entry of the `ProjectEbonhold` table, such as `"PerkUI"` or `"PerkService"`. It is the entry's own name, not the accessor's: the perk service is `"PerkService"`, while its accessor is `Perks()`;
- any table, such as `_G` for a global function of ProjectEbonhold.

`Ebonhold.IsHooked(path, key)` tells you whether a hook is in place. `Ebonhold.Unhook(owner)` takes back every wrapper an addon name owns; EbonAPI calls it when that addon is torn down, so you do not need to.

## Sending through ProjectEbonhold

```lua
local name = "REQUEST_PERK_LOADOUTS"

if Ebonhold.OpcodeCS(name) then
  local ok, reason = Ebonhold.SendToServer(name, "")
end
```

This uses ProjectEbonhold's own sender and its own opcode names. It returns `true` when the call went through. Otherwise it returns `false` and a problem object: `SERVER.NO_SEND` when ProjectEbonhold has no sender or does not know that opcode name (its `reason` fact says which), `PE.MISSING` when ProjectEbonhold is absent, and `PE.CALL_FAILED` when ProjectEbonhold's sender raised an error (the error text is reported). None is raised. Prefer a function of the service concerned (see [Services](#services)), or `api:SendServer` with `EbonAPI.CS`; keep this path for opcodes EbonAPI does not list.

`Ebonhold.RequestLoadout()` asks the server for the loadouts through ProjectEbonhold. It returns `true` when the request was made, and otherwise `false` and a problem object: `PE.MISSING` when ProjectEbonhold or its request function is absent, `PE.CALL_FAILED` when it raised an error (the error is reported).

## API

| Method | Arguments | Returns | Raises when |
| --- | --- | --- | --- |
| `api:Ebonhold()` | | the module | never |
| `api:HasFeature(name)` | feature name | `true` or `false` | never |
| `api:OpenLink(url)` | non-empty text | `"open"`, `"copy"` or `nil` | `EbonAPI: <addonName>: api:OpenLink expects a URL text, got <type>` |
| `api:LinkMethod()` | | `"open"`, `"copy"` or `nil` | never |
| `api:LinkTip()` | | the sentence for the player, or `nil` | never |
| `api:HookEbonhold(path, key, wrapper)` | `nil`, text or table; function name; `wrapper(original, ...)` | `true` when hooked, otherwise `false` and a `PE.HOOK_FAILED` problem (target missing, no wrapper, or the same wrapper twice); the wrapper belongs to your addon and `api:OffAll()` makes it transparent | never |
| `Ebonhold.Hook(path, key, wrapper)` | the same | the same, without an owner | never |
| `Ebonhold.IsHooked(path, key)` | same path and key | `true` or `false` | never |
| `Ebonhold.Service(name)` | the name of an entry of `ProjectEbonhold` | that entry when it is a table, else `nil` | never |
| `Ebonhold.PlayerPosition()` | | a new table `{ north, west, height, serverMap, source }`, or `nil` and a table `{ tried, indoors }` when no path gives the position (`tried` is a list of stable codes, not text) | never |
| `Ebonhold.PlayerSpot()` | | three values, `north, west, height`, or `nil` when the client's own position function does not answer. No table is made: use it when you read the position on every frame | never |
| `Ebonhold.ToScreen(north, west, height)` | a world position, as `PlayerSpot` returns it | four values, `x, y, depth, range`, or `nil` when the client cannot tell. `x` and `y` go from -1 to 1 across the 3D view, from left to right and from bottom to top; `depth` is the distance in front of the camera, in yards, and `range` the straight distance to it. A point behind the camera has a `depth` of 0 or less | never |
| `Ebonhold.WorldPoint(file, x, y)` | `file`: a map file (`"Hellfire"`, `"Dalaran1"`); `x`, `y`: a position on that map, 0 to 1 | three values, `north, west, serverMap`, in the same world coordinates as `PlayerPosition`, or `nil` when `WorldMapBounds` does not know the map | never |
| `Ebonhold.MapPoint(file, north, west, serverMap)` | `file`: a zone or continent map file (`"Durotar"`, `"Kalimdor"`); a world position, as `WorldPoint` returns it | two values, `x, y`, from 0 to 1 on that map, or `nil` when the point is not on it. The Blood Elf and Draenei starting zones are placed on the continent where the game draws them | never |
| `Ebonhold.SendToServer(name, body)` | opcode name, string | `true`, or `false` and a problem object (`SERVER.NO_SEND`, `PE.MISSING`, `PE.CALL_FAILED`) | never |
| `Ebonhold.RequestLoadout()` | | `true` when the request was made, otherwise `false` and a problem object (`PE.MISSING` or `PE.CALL_FAILED`) | never |
| `Ebonhold.OpenPortals()` | | nil before the first list, else the array { id, map, area, x, y } of the open portals, and the continent map | never |
| `Ebonhold.InPortal()` | | the id of the Demonic Portal the player is inside, or nil. `SERVER_PORTAL_ENTERED` and `SERVER_PORTAL_LEFT` tell when it changes | never |
| `Ebonhold.RequestPortals()` | | nothing (the answer comes as SERVER_PORTALS) | never |
| `Ebonhold.ShowOpenPortals(shown)` | `true` or `false` | `true`, or `false` and a problem object (`PE.MISSING`, `PE.CALL_FAILED`). With `true`, the server's own pins on the zone maps show every open portal of the player's continent, found or not; nothing is written in the server's saved data. The continent map gets one icon per zone with the number of open portals. The map filter of the server still applies | never |
| `Ebonhold.SetPortalClick(fn, hint)` | `fn(portal)`: called when the player clicks a portal pin of a zone map; `hint(portal)`: the line to add to its tooltip, or `nil`. `portal` is `{ id, map, area, x, y }`, as in `OpenPortals`; do not change it | `true`, or `false` when the server's portal pins are missing. The last caller wins | never |
| `Ebonhold.MarkPortal(portal)` | a portal, or `nil` | nothing. Draws a blue ring around the pin of that portal on its zone map; `nil` removes it | never |
| `Ebonhold.ShowQuestTargets(colors)` | a list of colors, each a number `0xRRGGBB`: the first is for the first objective, and they start again after the last | nothing. Shows the targets of the player's quests on the maps of the dungeons and raids. Call it again to change the colors. The quest objectives filter of the map still applies | never |
| `Ebonhold.SelectPerk(spellId)` | echo spell ID | `true`, or `false` and a problem object (see [Acting through ProjectEbonhold](#acting-through-projectebonhold)) | never |
| `Ebonhold.UseCheckpoint(checkpointId)` | checkpoint ID | the same | never |
| `Ebonhold.ConfirmSpend(spellId, orbs, stay)` | echo spell ID, whole number of orbs, true to keep the echoes window open (optional) | the same | never |
| `Ebonhold.ShowEchoes(shown)` | true or false | `true`, or `false` | never |
| `Ebonhold.OpenHardmode()` | none | `true`, or `false` when the window fails to open; nothing when it was already open | never |
| `Ebonhold.SetSpendBlocker(fn)`, `Ebonhold.OnSpendRequest(fn)` | `fn(spellId)` | `true`, or `false` and a problem object | never |
| `Ebonhold.HasMemoryCard()`, `Ebonhold.HasNoGrantedPerk()`, `Ebonhold.IsOfferPending()` | | `true` or `false` (`nil` when unknown) | never |
| `Ebonhold.Detect()` | | copy of the feature table | never |
| `Ebonhold.Summary()` | | list of features present, list of features missing | never |
| `Ebonhold.Unhook(owner)` | an addon name | nothing; takes back that addon's wrappers | never |

## Events

| Event | Arguments | Sticky | When |
| --- | --- | --- | --- |
| `FEATURE_CHANGED` | name, available | no | a feature appeared or disappeared, and once per feature at login |
| `EBONHOLD_READY` | features | yes | once per session, after the first `PLAYER_ENTERING_WORLD` has been handled; ProjectEbonhold's late frames exist |

`features` is a copy of the feature table, feature name to boolean.

## See also

- [Server](server.md) for the messages the server sends, decoded by EbonAPI.
- [Client messages](client-messages.md) for what ProjectEbonhold's own sender passes through.
- [Connecting your addon](connection.md#links) for links.
- [Events catalog](../reference/events.md) for every event.
