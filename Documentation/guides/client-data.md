# 🎨 Client data

Get the classes, the specializations, the echo qualities and the echo families of the game from EbonAPI, with their names, colors and icons, and recognize the zones and the dungeons named in a text in the four languages of the game, with no table of your own to write.

## What it does

Addons that show echoes always need the same small facts: the ten classes with their color, icon and name; the three specializations of each class; the five echo qualities with their color; the echo families. **Client data** gives you all of them in one place.

- **10 classes**, in a fixed order: WARRIOR, PALADIN, HUNTER, ROGUE, PRIEST, DEATHKNIGHT, SHAMAN, MAGE, WARLOCK, DRUID. This is the order of the class bits of Ebonhold.
- **3 specializations** per class, in the order of the talent tabs: 30 in all.
- **5 qualities**, from 0 (Common) to 4 (Legendary).
- **7 families**: Tank, Survivability, Healer, Caster, Melee, Ranged and No family.
- **Zones and dungeons**: every zone of the world map by its number, and the 74 dungeons and raids whose entrance ProjectEbonhold draws, by their LFG number. See [Places and dungeons](#places-and-dungeons).

!!! note "Echo qualities have one palette"
    The color of a quality is the color ProjectEbonhold uses to draw an echo: Common `ffffff`, 1 `19ff19`, 2 `0066ff`, 3 `cc66ff`, 4 `ff8000`. The colors of game items (for example the purple of an Epic item) are not given by this service.

## Quick example

```lua title="MyAddon.lua"
local api = EbonAPI:NewAddon("MyAddon", 2, 3)
local Data = api:ClientData()

-- a class
local druid = Data.Class("DRUID")
api:Debug(druid.name .. ", bit " .. druid.bit) -- Druid, bit 1024

-- its second specialization
local feral = Data.Spec("DRUID", 2)
api:Debug(feral.key .. ", icon " .. feral.icon)
-- Druid - Feral Combat, icon Interface\Icons\Ability_Racial_BearForm

-- a specialization from the text ProjectEbonhold puts in the families of an echo
local arms = Data.SpecByKey("Warrior - Arms")

-- a quality
local epic = Data.Quality(3)
api:Debug(epic.name .. " " .. epic.hex) -- Epic cc66ff

-- a family, as a clean key
api:Debug(Data.Family("Caster DPS")) -- Caster
```

`EbonAPI.ClientData` is the same object as `api:ClientData()`; use whichever you prefer. Every function is called with a dot, not a colon: `Data.Class("DRUID")`.

!!! tip "🎮 Try it"
    Call `/run local d = EbonAPI:NewAddon("Try", 1, 0):ClientData() print(d.Class("MAGE").name, d.Spec("MAGE", 2).name, d.Quality(4).hex)` in game. It prints the name of the class, the name of its second specialization and `ff8000`.

## How it works

**Nothing runs without a reader.** Loading EbonAPI builds nothing. The tables are built at the first call that needs them. No timer and no event is used.

**Shared tables, read only.** `Classes()`, `Class()`, `Spec()`, `SpecByKey()`, `Qualities()`, `Quality()` and `Families()` give you EbonAPI's own tables, not copies. Several addons get the same table. Read them, never write in them: a write changes what every other addon sees. To change something, copy it first.

**Names follow the game.** The name of a class, and the name of a quality, come from the game client, so they are in the language of the player. The name of a specialization follows the language of EbonAPI (see [Localization](localization.md)) and is English when that language has no translation.

**Values when the client gives nothing.** If the client does not provide a color, an icon position or a name, the field takes a neutral value and nothing fails:

| Field | Neutral value |
| --- | --- |
| class `name` | the class token, for example `"DRUID"` |
| class `r`, `g`, `b` | `0.5`, `0.5`, `0.5` |
| class `coords` | `{ 0, 1, 0, 1 }` (left, right, top, bottom) |
| quality `name` | the English name: Common, Uncommon, Rare, Epic, Legendary |

**Wrong arguments give `nil`.** A token that is not a text, an unknown token, a specialization index that does not exist, a quality that is not a whole number from 0 to 4: the function returns `nil`. It never raises an error and never reports a problem. There is no external source, so there is no `source_missing`.

## Functions

| Function | Gives |
| --- | --- |
| `Classes()` | the 10 class cards, in order |
| `Class(token)` | one class card, or `nil` |
| `Spec(token, index)` | one specialization card (index 1 to 3), or `nil` |
| `SpecByKey(key)` | one specialization card from its key, or `nil` |
| `Qualities()` | the 5 quality cards, from Common to Legendary |
| `Quality(q)` | one quality card (`q` is 0 to 4), or `nil` |
| `Families()` | the 7 family cards, in display order |
| `Family(raw)` | the clean key of a family |
| `FamilyName(raw)` | the name of a family in the player's language |
| `ZoneName(key)` | the name of a zone in the language of the game, from its `WorldMapAreaId` or its map file, or `nil` |
| `Dungeon(lfg)` | one dungeon card, or `nil` |
| `CreatureName(npc)` | the name of a creature in the language of the game, or `nil` until the client has met it |
| `CreatureOf(guid)` | the number of the creature a GUID names, or `nil` for a player, a pet or anything else |
| `DungeonNamed(name)` | the LFG number of a dungeon from one of its names, or `nil` |
| `DungeonHere()` | the LFG number of the dungeon you stand in, or `nil` |
| `MapNumber(file)` | the `WorldMapAreaId` of a map file, or `nil` |
| `ItemLink(item)` | the link of an item from its number; `false` while the client is asking for it, `nil` when no answer came |
| `PlaceIn(text)` | the zone and the dungeon a text names: `area, lfg`, each one or both `nil` |
| `FRAME_ART` | not a function: the folder of the ProjectEbonhold frame art (a text ending with a backslash) |

`Family(raw)` never returns `nil`. `nil` or `"None"` gives `"No family"`. `"Caster DPS"`, `"Melee DPS"` and `"Ranged DPS"` give `"Caster"`, `"Melee"` and `"Ranged"`. Any other value comes back unchanged.

The fields of each card are in the [reference](../reference/client-data.md).

## Places and dungeons

Use numeric identifiers to compare places across locales. A zone is identified by its `WorldMapAreaId`; a contract stores it in `poiArea`, while `GetCurrentMapAreaID()` returns that value plus 1. A dungeon is identified by its LFG number from `LFGDungeons.dbc`.

`ZoneName` reads localized zone names from the client's world map lists. EbonAPI caches those names in account data and rebuilds the cache when the map-list signature changes. A dungeon card uses the client's LFG name when available, with names from ProjectEbonhold's world-map entrances as aliases and fallbacks. `EbonAPI.DungeonNames[locale][lfg]` adds localized instance names used in contracts; the table is generated from `Map.dbc` for `frFR`, `deDE` and `esES`.

**`PlaceIn(text)`** removes spaces and punctuation and lowercases the text before matching the localized zone and dungeon names. It does not translate names. It returns the last matching zone and the last matching dungeon separately; within each set, the match that ends latest in the text wins, with the longest match winning ties. For example, in "Kill Vazruden in Hellfire Citadel: Ramparts", the dungeon matches LFG number 136 and no zone is returned. For German text, it also ignores the articles and contractions `der`, `die`, `das`, `den`, `dem`, `des`, `im`, `am`, `vom`, `zum`, `zur`, `beim` and `ins`, and the endings `-e`, `-n`, `-m`, `-r`, `-s`, `-en`, `-em`, `-er` and `-es`. Thus, "in den Sturmgipfeln" matches "Die Sturmgipfel". Results are cached by input text.

**`DungeonHere()`** returns `nil` outside an instance. Inside one, it searches `GetRealZoneText()` first, then the instance name from `GetInstanceInfo()`, using `PlaceIn`.

```lua
local Data = api:ClientData()

local area, lfg = Data.PlaceIn(contract.title .. " " .. contract.objectives)
local zone = area and Data.ZoneName(area)        -- "Hellfire Peninsula", "Péninsule des Flammes infernales"...
local card = lfg and Data.Dungeon(lfg)
if card then
  local door = card.doors[1]                     -- door.area, door.x, door.y
end
if Data.DungeonHere() == lfg then
  -- inside the dungeon of the contract
end
```

## Recipes

### Color a class name

```lua
local card = Data.Class(token)

if card then
  local text = string.format("|cff%02x%02x%02x%s|r",
    card.r * 255, card.g * 255, card.b * 255, card.name)
end
```

### Draw the class icon

```lua
local card = Data.Class("PRIEST")
icon:SetTexture(card.texture)
icon:SetTexCoord(unpack(card.coords)) -- left, right, top, bottom
```

### Normalize the families of an echo

ProjectEbonhold writes the families of an echo as text such as `"Caster DPS"`, `"Tank"` or `"Druid - Feral Combat"`. `Family()` turns the role names into the keys of `Families()`:

```lua
for _, raw in ipairs(entry.families or {}) do
  local key = Data.Family(raw)
  -- "Caster DPS" gives "Caster", "Tank" gives "Tank"
end
```

A text such as `"Druid - Feral Combat"` is not a role. `Family()` gives it back unchanged, and `SpecByKey()` knows it.

## Limits

- The service gives keys of families, not the texts to show. Write your own labels and translate them.
- The icon of a family is `nil` for No family.
- The service does not give item colors, only the palette of the echoes.
- Only the 10 classes and the 30 specializations listed above exist. There is no list of the talents.
- The very first reading of the zones moves the map: while the world map is open it waits, and the zones are `nil` until the map closes. Once read, they are kept in the account data and answer with the map open too.
- The dungeons are known once ProjectEbonhold's world map is loaded, and kept once the client gives their LFG names, a moment after login. Before that, `Dungeon(lfg)` gives the English name and the other dungeon functions give `nil`.
- A text in English on a client in another language (a contract the server did not translate) is recognized by its dungeon, not by its zone: the client gives the zone names in its own language only.

## See also

- [Client data reference](../reference/client-data.md): every function and the fields of each card.
- [Echo catalog](echo-catalog.md): the echoes themselves, with their quality and their classes.
- [Localization](localization.md): the language of EbonAPI.
- [Handle reference](../reference/handle.md): the other methods of the handle.
