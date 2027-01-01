# Echo catalog

Every function of `EbonAPI.EchoCatalog`, the class bits and the shape of an entry. The guide, [Echo catalog](../guides/echo-catalog.md), explains when to use it. The code is `Server/EchoCatalog.lua` in the EbonAPI addon.

Get the object with `api:EchoCatalog()` (defined by the file as a method of the handle, it returns `EbonAPI.EchoCatalog`) or read `EbonAPI.EchoCatalog` directly. Call every function with a dot: `Catalog.Entry(id)`.

This is the static database of all echoes. It is not the discovered-echo catalog (SS 530, `State.GetCatalog()`), see [Echo state](../guides/echo-state.md).

## Rules shared by all functions

- **Source.** The data is the table `Ebonhold.PerkDatabase()` of ProjectEbonhold (the table `ProjectEbonhold.PerkDatabase`, same reference).
- **Source missing.** The source is missing when PE is absent, the table is not a table, or it has no entry. The functions marked "source" below then return `nil, "source_missing"`, and EbonAPI reports the problem `ECHOES.CATALOG_MISSING` (class `echec`) once per episode. When the table comes back, the problem is restored. Calls that give `nil` for a wrong argument never report a problem.
- **Shared tables.** A table marked *shared* is the catalog's own table: read it, never write in it. Several addons get the same one.
- **Order.** The catalog walks the database by increasing spell id. Ties are always won by the smallest spell id.
- **Cache.** Derived tables are built at the first call that needs them and rebuilt when `Database()` returns another table than the one they came from. Adding an entry in the same table does not rebuild them.
- **Argument.** A spell id or a key that is not a number gives `nil` and no problem (and `StripQuality` needs a string).

## Entry shape

Entries are the ones of PE (`perks_data.lua`, where PE documents each field); EbonAPI hands them over unchanged.

| Field | Type | Meaning |
| --- | --- | --- |
| `maxStack` | number | Maximum stack count |
| `classMask` | number | Bit mask of the classes that can play it (see below) |
| `minLevel` | number | Minimum level |
| `quality` | number | 0 Common, 1 Uncommon, 2 Rare, 3 Epic, 4 Legendary |
| `groupId` | number or `nil` | Group of mutually exclusive echoes |
| `requiredSpell` | number | Required spell id, `0` for none |
| `isTome` | `true` or `nil` | `requiredSpell` is taught by a Tome of Echo |
| `comment` | string or `nil` | Name of the echo, usually ending in " - Common", " - Uncommon", " - Rare", " - Epic" or " - Legendary" |
| `families` | list of strings or `nil` | For example `{ "Melee DPS", "Tank" }` |

Example, `Entry(200000)`: `maxStack = 80`, `classMask = 1131`, `minLevel = 1`, `quality = 0`, `groupId = 97`, `requiredSpell = 0`, `comment = "Strength Training"`, `families = { "Melee DPS", "Tank" }`.

## Class bits

`ClassBit(token)` gives the bit of a class token. A bit is set in `classMask` when the class can play the echo.

| Token | Bit |
| --- | --- |
| `WARRIOR` | 1 |
| `PALADIN` | 2 |
| `HUNTER` | 4 |
| `ROGUE` | 8 |
| `PRIEST` | 16 |
| `DEATHKNIGHT` | 32 |
| `SHAMAN` | 64 |
| `MAGE` | 128 |
| `WARLOCK` | 256 |
| `DRUID` | 1024 |

The bit 512 is not used. Test a class with `bit.band(entry.classMask, Catalog.ClassBit("MAGE")) ~= 0` (`bit` is the global of the 3.3.5 client).

## Database access

| Function | Returns | Source | Shared |
| --- | --- | --- | --- |
| `Database()` | the PE table, `[spellId] = entry`; or `nil, "source_missing"` | yes | yes (PE's own table) |
| `Entry(spellId)` | the entry of `spellId`, or `nil` when the id is not in the database or not a number | yes, but returns `nil` without reason | yes |
| `Count()` | the number of entries (the count depends on the data of the server); `0` when the source is missing | yes, but returns `0` | no |
| `TomeEcho(itemID, classToken)` | the spell id of the echo that the item `itemID` unlocks: the entry with `isTome` whose `requiredSpell` is `itemID`. One tome can unlock several echoes: the smallest spell id wins, or the smallest one that `classToken` can use when you pass a class token. `nil` when the item is not a tome or `itemID` is not a number | yes, but returns `nil` without reason | no |

`Count()` walks the table at each call. `Entry` and `Count` read the live table, they do not use the derived caches. `TomeEcho` uses a derived cache, built at its first call.

## Names

| Function | Returns | Source | Shared |
| --- | --- | --- | --- |
| `StripQuality(text)` | `text` without a trailing " - Common", " - Uncommon", " - Rare", " - Epic" or " - Legendary" (tried in that order; the first that matches, with at least one character before it). Any other text is returned whole. Not a string: `nil, "not_a_string"` | no, works without PE | no |
| `NormalizeName(text)` | `text` in lower case, without its first matching prefix ("tome of ", "codex of ", "scroll of ", "manual of ", "grimoire of ", "libram of " or "tablet of "). One quality suffix (common, uncommon, rare, epic, legendary) is removed at the end of the name, in any letter case. An empty text gives an empty text. Not a string: `nil, "not_a_string"` | no, works without PE | no |
| `BaseName(spellId)` | the `comment` of the entry without its quality suffix. `nil` when the id is unknown, or its `comment` is missing or empty; `nil, "source_missing"` when the source is missing | yes | no |
| `NameKey(spellId)` | the base name of the entry (same as `BaseName`, taken from the names cache). `nil` when the id is unknown or has no comment; `nil, "source_missing"` when the source is missing | yes | no |

```lua
Catalog.StripQuality("Vitality - Common")  -- "Vitality"
Catalog.StripQuality("Foo - Bar")          -- "Foo - Bar"
Catalog.StripQuality(5)                    -- nil, "not_a_string"
Catalog.NormalizeName("Tome of Fire")      -- "fire"
Catalog.NormalizeName("Fire - Epic")       -- "fire"
Catalog.NormalizeName("Fire - Rare - Epic") -- "fire - rare"
Catalog.NormalizeName("")                  -- ""
Catalog.NormalizeName(5)                   -- nil, "not_a_string"
Catalog.BaseName(200003)                   -- "Spiritual Fortitude"
Catalog.BaseName(200000)                   -- "Strength Training" (no suffix)
```

## Groups

Echoes of one group exclude each other. The key of a group is its `groupId` when it is a number above 0, otherwise the spell id itself (a group of one).

| Function | Returns | Source | Shared |
| --- | --- | --- | --- |
| `GroupKey(spellId)` | the group key. An unknown id gives the id itself. Not a number: `nil`. Source missing: `spellId, "source_missing"` (the id, plus the reason) | yes | no |
| `HasGroup(spellId)` | `true` when the entry exists and its `groupId` is a number above 0, `false` otherwise (an unknown id, no `groupId`, or `0`). A group id can equal the spell id of its entry: the entry still has a group. Not a number: `nil`. Source missing: `false, "source_missing"` | yes | no |
| `GroupMembers(key)` | the list of spell ids of the group, in increasing order; `nil` when no group has this key; `nil, "source_missing"` when the source is missing | yes | yes |
| `GroupSpell(key, classToken?)` | the first spell id of the group, in increasing order, that the class can play: its `classMask` is `0` or contains the class bit. Without `classToken`, or with an unknown token, the first member. A key with no group gives `key` itself. When no member suits the class, the first member. `nil, "source_missing"` when the source is missing | yes | no |
| `Upgrade(spellId, classToken?)` | the spell id of the next rarity of the same group and its price in orbs: 250 for an uncommon one, 500 for a rare one. A copy for the class comes first, otherwise the lowest id. `nil` when there is none, when it is disabled, or when the character's level is under its `minLevel`. `nil, "source_missing"` when the source is missing | yes | no |

```lua
Catalog.GroupKey(200003)             -- 88
Catalog.GroupKey(1)                  -- 1 (unknown id)
Catalog.HasGroup(200003)             -- true
Catalog.HasGroup(1)                  -- false (unknown id)
Catalog.HasGroup("x")                -- nil
Catalog.GroupMembers(88)             -- { 200003, 200454, 200495 }
Catalog.GroupSpell(88, "PRIEST")     -- 200003
Catalog.GroupSpell(99999999, "MAGE") -- 99999999
Catalog.ClassBit("DRUID")            -- 1024
Catalog.ClassBit("NOPE")             -- nil
```

`ClassBit(token)` returns the bit (see the table above) or `nil` for any other value, whatever it is. It needs no PE data and never reports a problem.

## Names records

Entries without a `comment` (or with an empty one) are ignored by the functions of this section.

### `Names()`

Returns a shared table, base name to record, or `nil, "source_missing"`. The record is:

| Field | Meaning |
| --- | --- |
| `spellId` | the spell id of the highest quality; among equal highest qualities, the smallest id |
| `quality` | that highest quality |
| `qualities` | `{ [quality] = true }` for every quality of the name |
| `families` | the `families` of the entry chosen for `spellId`, or an empty list when it has none |
| `classMask` | the `classMask` of all entries of the name, combined with OR |
| `spellIds` | `{ [quality] = spellId }`, the smallest id of each quality |

```lua
local record = Catalog.Names()["Spiritual Fortitude"]
-- record.spellId == 200495, record.quality == 2, record.classMask == 1490
-- record.qualities[0] == true
-- record.spellIds[0] == 200003, record.spellIds[1] == 200454, record.spellIds[2] == 200495
Catalog.Names()["Nope"]  -- nil
```

The `families` list of a record is shared with the entry it comes from.

### `Variants(spellId)`

Returns the shared list of every spell id with the same base name as `spellId`, sorted by quality then spell id. `nil` when the id is unknown or has no base name. `nil, "source_missing"` when the source is missing.

```lua
Catalog.Variants(200003)  -- { 200003, 200454, 200495 }
Catalog.Variants(200314)  -- { 200314, 201232, 201233 }
```

All the ids of a name are listed, including the ones that share a quality: 200314 and 201232 are both quality 1 for "Vitality", so `Names()["Vitality"].spellIds[1]` is `200314` while `Variants` has both, and `NameKey(201232)` is `"Vitality"`. The same holds for Temporal Pressure and Unstable Infusion. Every id of one name gives the same list table.

### `NameList()`

Returns a shared list with one record per base name, sorted by name (Lua string comparison, `<` on the name), or `nil, "source_missing"`. Each element has the fields of the `Names()` record plus `name` (the base name) and `lname` (`name:lower()`, for searches and filters). The `qualities`, `families` and `spellIds` tables are those of `Names()`. The count depends on the data of the server.

### `QualityList()`

Returns a shared list with one element per spell id that has a `comment`, sorted by name, then quality, then spell id, or `nil, "source_missing"`. The elements are `{ spellId, name, lname, quality, classMask }`: `name` is the base name, `lname` is `name:lower()`, `classMask` is `0` when the entry has none. The first one is `{ spellId = 1076006, name = "Absolute Zero", quality = 0, classMask = 128 }`.

### `Description(spellId, stacks?)`

Returns the description text of an echo, as ProjectEbonhold writes it. `stacks` is the stack count to show, `1` if you give none. It returns `nil` when `spellId` is not a number, when ProjectEbonhold is not loaded, or when no text is available. It does not need the catalog table and never reports a problem.

```lua
local text = Catalog.Description(200000, 3)  -- the text for 3 stacks, or nil
```

### `Rating()`

Returns the rating of the echoes, or `nil` when no module gives one. EbonBuilds gives it. It is a table:

| Field | What it is |
| --- | --- |
| `Stars(spellId)` | the stars of an echo for your class, from `0` to `5`, or `nil` when the echo has no rating |
| `Row.Create(parent, size, gap, layer?)` | a row of five stars, hidden until it has a count |
| `Row.Place(row, ...)` | anchors the middle star of the row, with the arguments of `SetPoint` |
| `Row.Set(row, count)` | shows `count` lit stars out of five; `nil` hides the row |

```lua
local rating = Catalog.Rating()
local stars = rating and rating.Stars(200000)
```

### `SetRating(provider)`

Gives the rating that `Rating()` returns: a table with a function `Stars` and a table `Row`. Anything else raises an error. The last one given wins.

## Problem

| Code | Class | When | Cleared when |
| --- | --- | --- | --- |
| `ECHOES.CATALOG_MISSING` | `echec` | a function marked "source" is called while the source is missing; field `reason = "source_missing"` | the next call that finds the source |

The player text is the key `PROBLEM_ECHOES_CATALOG_MISSING` of the locale files, in four languages.

## See also

- [Echo catalog guide](../guides/echo-catalog.md): how the catalog works and when to use it.
- [Echo state](../guides/echo-state.md): the discovered-echo catalog and the other echo getters.
- [Handle](handle.md): `api:EchoCatalog()` and the other methods of the handle.
- [Modules](modules.md): the other public objects of EbonAPI.
