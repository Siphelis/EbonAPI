# Client data

Every function of `EbonAPI.ClientData` and the fields of its cards. The guide, [Client data](../guides/client-data.md), explains when to use it.

Get the object with `api:ClientData()` (it returns `EbonAPI.ClientData`) or read `EbonAPI.ClientData` directly. Call every function with a dot: `Data.Class("DRUID")`.

## Rules shared by all functions

- **Lazy.** Nothing is built when EbonAPI loads. The tables are built at the first call that needs them. No timer, no event.
- **Shared tables.** Every table returned is the service's own table: read it, never write in it. Several addons get the same one.
- **No failure.** The service never reports a problem and never returns a reason. When the client gives no value, you get the neutral value.
- **Wrong argument.** A value of the wrong type, an unknown token or key, or an index out of range gives `nil`. No error is raised.
- **Neutral values.** The client provides class names, class colors, icon positions and quality names. When it does not provide one, the field takes the neutral value in the table below.
- **Language.** Class names and quality names are the ones of the game client. The name of a specialization follows the language of EbonAPI, and is English when that language is not translated. A player can start the game in another language: do not save it. Use the key to find a specialization, never the name.

| Field | Neutral value |
| --- | --- |
| class `name` | the class token |
| class `r`, `g`, `b` | `0.5`, `0.5`, `0.5` |
| class `coords` | `{ 0, 1, 0, 1 }` (left, right, top, bottom) |
| quality `name` | Common, Uncommon, Rare, Epic or Legendary |

## Class tokens

In this order, which is also the order of `index`: `WARRIOR` (1), `PALADIN` (2), `HUNTER` (3), `ROGUE` (4), `PRIEST` (5), `DEATHKNIGHT` (6), `SHAMAN` (7), `MAGE` (8), `WARLOCK` (9), `DRUID` (10).

## Class card

| Field | Type | Meaning |
| --- | --- | --- |
| `token` | string | The class token, for example `"DRUID"` |
| `index` | number | 1 to 10, see above |
| `name` | string | The name of the class in the language of the game |
| `r`, `g`, `b` | numbers | The color of the class, 0 to 1 |
| `bit` | number | The class bit used in the `classMask` of echoes (see [Echo catalog](echo-catalog.md#class-bits)); `1024` for DRUID |
| `texture` | string | The texture that holds the class icons |
| `coords` | table | The position of the class icon in `texture`, an array with indices 1 to 4: `{ left, right, top, bottom }` (for example `coords[1]` is left). Pass it with `unpack(coords)` to `SetTexCoord` |
| `specs` | list | The 3 specialization cards of the class |

## Specialization card

| Field | Type | Meaning |
| --- | --- | --- |
| `class` | string | The class token |
| `index` | number | 1 to 3, the order of the talent tabs |
| `key` | string | `"<Class> - <Specialization>"` in English, for example `"Druid - Feral Combat"`. This is the text ProjectEbonhold uses in the families of an echo |
| `name` | string | The name in the language of EbonAPI. It can differ from `english`, even in English (the Druid specialization 2 is "Feral", its `english` field is "Feral Combat"). When the language has no text, it is `english` |
| `icon` | string | The icon of the specialization |
| `english` | string | The English name, used when the language is not translated |

The 30 keys are: Warrior - Arms, Fury, Protection; Paladin - Holy, Protection, Retribution; Hunter - Beast Mastery, Marksmanship, Survival; Rogue - Assassination, Combat, Subtlety; Priest - Discipline, Holy, Shadow; Death Knight - Blood, Frost, Unholy; Shaman - Elemental, Enhancement, Restoration; Mage - Arcane, Fire, Frost; Warlock - Affliction, Demonology, Destruction; Druid - Balance, Feral Combat, Restoration. Each one is written as `"Class - Specialization"`, with `"Death Knight"` in two words.

## Quality card

| Field | Type | Meaning |
| --- | --- | --- |
| `index` | number | 0 to 4 |
| `name` | string | The quality name in the language of the game |
| `r`, `g`, `b` | numbers | The color, 0 to 1 |
| `hex` | string | The color as 6 characters, without `|cff` |

| Quality | Name | `hex` | `r`, `g`, `b` |
| --- | --- | --- | --- |
| 0 | Common | `ffffff` | 1, 1, 1 |
| 1 | Uncommon | `19ff19` | 0.1, 1, 0.1 |
| 2 | Rare | `0066ff` | 0, 0.4, 1 |
| 3 | Epic | `cc66ff` | 0.8, 0.4, 1 |
| 4 | Legendary | `ff8000` | 1, 0.5, 0 |

The palette is the one ProjectEbonhold uses to draw echoes. The values of `r`, `g`, `b` are rounded here.

## Family card

| Field | Type | Meaning |
| --- | --- | --- |
| `key` | string | The family key |
| `icon` | string or `nil` | The icon of the family, `nil` for No family |

## Dungeon card

| Field | Type | Meaning |
| --- | --- | --- |
| `lfg` | number | The LFG number of the dungeon (`LFGDungeons.dbc`) |
| `name` | string | Its LFG name in the language of the game; the English name of its entrance until the client gives it |
| `raid` | boolean | `true` for a raid |
| `doors` | list | Its entrances: `{ file, area, x, y }`, the map file, its `WorldMapAreaId`, and the position on that map, 0 to 1 |

## Functions

| Function | Parameters | Returns |
| --- | --- | --- |
| `Classes()` | none | A list of the 10 class cards, in the order of the class tokens. *Shared* |
| `Class(token)` | `token`: a class token (string) | The class card, or `nil` when `token` is unknown or not a string. *Shared* |
| `Spec(token, index)` | `token`: a class token; `index`: 1, 2 or 3 | The specialization card, or `nil` when the class is unknown, or `index` is not a number or has no card (0, 4, 1.5). *Shared* |
| `SpecByKey(key)` | `key`: for example `"Druid - Feral Combat"` | The specialization card, or `nil` when `key` is unknown or not a string. *Shared* |
| `Qualities()` | none | A list of the 5 quality cards, in the list positions 1 to 5 for the qualities 0 to 4. *Shared* |
| `Quality(q)` | `q`: a whole number from 0 to 4 | The quality card, or `nil` for any other value (5, -1, 2.5, a text, `nil`). *Shared* |
| `Families()` | none | A list of the 7 family cards, in this order: Tank, Survivability, Healer, Caster, Melee, Ranged, No family. *Shared* |
| `Family(raw)` | `raw`: a family text, or `nil` | The clean key (see below) |
| `FamilyName(raw)` | `raw`: a family text or key, in any letter case, or `nil` | The name of the family in the player's language, or the key itself when it is not one of the 7 families |
| `ZoneName(key)` | `key`: a `WorldMapAreaId` (number) or a map file (string, `"Hellfire"`) | The name of the zone in the language of the game, or `nil` when unknown, or while the world map is open if the zones were never read on this account |
| `Dungeon(lfg)` | `lfg`: an LFG number | The dungeon card, or `nil`. *Shared* |
| `CreatureName(npc)` | `npc`: the number of a creature | Its name as the client knows it, in the language of the game, or `nil`. The client only knows the creatures met since its cache was last cleared, and this call asks the server nothing |
| `CreatureOf(guid)` | `guid`: a GUID of the game (`UnitGUID`, the combat log) | The number of the creature or vehicle, or `nil` for a player, a pet, an object or a value that is not a text |
| `DungeonNamed(name)` | `name`: a name of the dungeon, exactly | Its LFG number, or `nil` |
| `DungeonHere()` | none | The LFG number of the instance the player stands in, or `nil` |
| `OpenMap(file)` | `file`: a map file, with its floor number when it has one (`"Hellfire"`, `"Dalaran1"`) | `true` once the world map is open on that zone. `false` when the file is not a zone of the game. `false` and the message of the client (`ERR_NOT_IN_COMBAT`) in combat while the map is closed: the client then forbids opening it. An open map changes zone in combat too |
| `MapNumber(file)` | `file`: a map file, without floor number (`"Hellfire"`) | Its `WorldMapAreaId`, or `nil` when the file is unknown or ProjectEbonhold is missing |
| `ItemLink(item)` | `item`: the number of an item | Its link. `false` while the client asks the server for an item it has not met yet: the call sends the request, so call again a moment later. `nil` when there is still no answer after 3 seconds |
| `PlaceIn(text)` | `text`: any text, a contract's title and objectives | Two values, `area, lfg`: the last zone and the last dungeon the text names, each `nil` when none |

### Family(raw)

| `raw` | Result |
| --- | --- |
| `"Caster DPS"` | `"Caster"` |
| `"Melee DPS"` | `"Melee"` |
| `"Ranged DPS"` | `"Ranged"` |
| `nil` or `"None"` | `"No family"` |
| `"Tank"`, `"Survivability"`, `"Healer"` | the same text |
| any other value | the same value, unchanged |

`Family()` never returns `nil` and never raises an error. A text that is not a family, such as `"Druid - Feral Combat"`, is given back unchanged. The display texts of the families (what you show to the player) are not provided: translate the keys in your own addon.

### Constant

`FRAME_ART` (string): the folder of the ProjectEbonhold frame art, ending with a backslash. Add a file name to get a texture path.

`EbonAPI.DungeonNames` (table): `[locale][lfg]`, the names of the instances (`Map.dbc`) that the LFG names do not contain, for `frFR`, `deDE` and `esES`. Generated from the client data; do not edit it.

### Examples

```lua
local Data = api:ClientData()

Data.Class("DRUID").bit              -- 1024
Data.Spec("WARRIOR", 1).key          -- "Warrior - Arms"
Data.SpecByKey("Mage - Fire").index  -- 2
Data.Quality(3).hex                  -- "cc66ff"
Data.Quality(5)                      -- nil
Data.Spec("DRUID", 4)                -- nil
Data.Family("Melee DPS")             -- "Melee"
Data.Family(nil)                     -- "No family"
#Data.Families()                     -- 7
Data.ZoneName(465)                   -- "Hellfire Peninsula" (enUS)
Data.PlaceIn("Kill Vazruden in Hellfire Citadel: Ramparts") -- nil, 136
Data.Dungeon(136).doors[1].area      -- 465
```

## See also

- [Client data guide](../guides/client-data.md): examples and recipes.
- [Echo catalog](echo-catalog.md): the echoes, their `quality`, `classMask` and `families`.
- [Handle](handle.md): `api:ClientData()`.
