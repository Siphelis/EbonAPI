# 📚 Echo catalog

Look up any echo by spell id: its quality, its classes, its group, its name without the quality suffix, and the lists of every echo sorted by name, with no table of your own to build.

## What it does

ProjectEbonhold (PE) ships a database of every echo of the game: about 1700 entries, one per spell id. EbonAPI wraps it as the **echo catalog**: the entries as PE wrote them, plus the lookups addons always rebuild by hand (the name without " - Common", the group of a spell, the variants of an echo, the lists sorted by name).

The catalog reads PE's table. It never copies it and never changes it.

!!! note "Not the discovered-echo catalog"
    This is the static database of all echoes. The *discovered-echo catalog* (SS 530, `State.GetCatalog()`) is another thing: the echoes the player has found so far, see [Echo state](echo-state.md).

## Quick example

```lua title="MyAddon.lua"
local api = EbonAPI:NewAddon("MyAddon", 2, 3)
local Catalog = api:EchoCatalog()

-- one echo
local entry = Catalog.Entry(200003)

if entry then
  api:Debug(Catalog.BaseName(200003) .. ", quality " .. entry.quality .. ", group " .. Catalog.GroupKey(200003))
  -- Spiritual Fortitude, quality 0, group 88
end

-- the three qualities of one echo, lowest first
for _, spellId in ipairs(Catalog.Variants(200003) or {}) do
  api:Debug(spellId .. " is quality " .. Catalog.Entry(spellId).quality)
end
-- 200003 is quality 0, 200454 is quality 1, 200495 is quality 2

-- the first spell of a group that a Priest can play
local priestSpell = Catalog.GroupSpell(88, "PRIEST") -- 200003
```

`EbonAPI.EchoCatalog` is the same object as `api:EchoCatalog()`; use whichever you prefer. Every function is called with a dot, not a colon: `Catalog.Entry(id)`.

!!! tip "🎮 Try it"
    Call `/run local c = EbonAPI:NewAddon("Try", 1, 0):EchoCatalog() print(c.Count(), c.BaseName(200003))` in game. With ProjectEbonhold loaded it prints the number of echoes and `Spiritual Fortitude`.

## How it works

**Nothing runs without a reader.** Loading the file defines functions and nothing else: no table is built, no PE data is read, no timer is started. Each derived table (groups, names, quality list) is built at the first call that needs it, in one pass over the database, and kept.

**Shared tables, read only.** `Database()`, `Entry()`, `GroupMembers()`, `Names()`, `Variants()`, `NameList()` and `QualityList()` give you the catalog's own tables, not copies. Several addons receive the same table. Read them, never write in them: a write changes what every other addon sees. If you need to change something, copy it first.

**Sorted by spell id.** The catalog walks the database in increasing spell id, never in the order of `pairs`. When two echoes compete (same name and same quality, equal choices in a group), the smallest spell id wins, so the answer is the same on every run and every computer.

**Invalidation by identity.** Each derived table remembers the PE table it was built from. When `ProjectEbonhold.PerkDatabase` is another table (PE reloaded its data), the next call builds again. The check compares the table itself, not its number of entries: if you add an entry *inside* PE's table without replacing it, the derived tables do not notice. Entries of the database (`Entry`, `Count`) always read the live table.

**Source missing.** When PE is absent, or its table is `nil` or empty, the lookups return `nil, "source_missing"` and EbonAPI reports the problem `ECHOES.CATALOG_MISSING` (class `echec`). It is reported once per episode, however many calls fail, and restored when the source comes back. Five functions answer differently when the source is missing: `Count()` returns `0`, `Entry()` and `TomeEcho()` return `nil` without a reason, `GroupKey(spellId)` returns the spell id with the reason, and `HasGroup(spellId)` returns `false` with the reason. A wrong argument (not a number, or not a string for `StripQuality` and `NormalizeName`) never reports a problem.

```lua
local Catalog = api:EchoCatalog()
local names, reason = Catalog.Names()

if not names then
  -- reason == "source_missing": PE is absent or its echo table is empty
  return
end
```

## Functions

| Function | Gives |
| --- | --- |
| `Database()` | PE's table, `[spellId] = entry` |
| `Entry(spellId)` | one entry, or `nil` |
| `Count()` | the number of entries |
| `TomeEcho(itemID, classToken)` | the echo a Tome of Echo item unlocks, or `nil`; `classToken` is optional and picks the echo of that class |
| `StripQuality(text)` | the text without " - Common", " - Uncommon", " - Rare", " - Epic" or " - Legendary" at its end |
| `NormalizeName(text)` | a name in lower case, without its prefix ("tome of ", "scroll of ", ...) and with one quality suffix (common, uncommon, rare, epic, legendary) removed at the end of the name, in any letter case |
| `BaseName(spellId)` | the echo name without its quality suffix |
| `GroupKey(spellId)` | the group of an echo |
| `HasGroup(spellId)` | `true` when the echo belongs to a real group, `false` when it stands alone |
| `GroupMembers(key)` | every spell id of a group, increasing |
| `GroupSpell(key, classToken?)` | the first spell of the group a class can play |
| `Upgrade(spellId, classToken?)` | the next rarity of an echo and its price in orbs, or `nil` |
| `Rating()` | the rating of the echoes and its row of stars, given by EbonBuilds, or `nil` |
| `ClassBit(token)` | the class bit of a class token, as used in `classMask` |
| `Names()` | one record per base name, with the best quality |
| `NameKey(spellId)` | the base name of a spell id |
| `Variants(spellId)` | the spell ids that share its base name, lowest quality first |
| `NameList()` | the records of `Names()` as a list sorted by name |
| `QualityList()` | one line per spell id, sorted by name, quality, spell id |
| `Description(spellId, stacks?)` | the description text PE shows for the echo (for `stacks` stacks, default 1), or `nil` when PE cannot give one |

`Description()` does not need the echo database. It asks PE's text helper, so it returns `nil` (and reports no problem) when PE is absent or the spell id is not a number.

Signatures, return values and edge cases are in the [reference](../reference/echo-catalog.md).

## Limits

- The catalog needs ProjectEbonhold: it is the data of PE, read through `Ebonhold.PerkDatabase()`. Without PE every lookup answers `source_missing`.
- Names come from the `comment` field of each entry. An entry without a comment has no base name and is left out of `Names()`, `Variants()`, `NameList()` and `QualityList()`; `GroupKey()` still covers it.
- The quality of an entry is its `quality` field, not the suffix of its name. In the data one entry, 200314 "Vitality - Common", has quality 1.
- Three names carry two entries of the same quality: Temporal Pressure, Unstable Infusion and Vitality. `Variants()` and `NameKey()` list all of them; `Names()` keeps the smallest spell id in `spellIds[quality]`.
- Derived tables follow the identity of PE's table only (see above).

## See also

- [Echo catalog reference](../reference/echo-catalog.md): every function, the class bits and the shape of an entry.
- [Echo state](echo-state.md): what the server offers and what the player owns, including the discovered-echo catalog.
- [ProjectEbonhold](ebonhold.md): detect PE and reach its services.
- [Handle reference](../reference/handle.md): the other methods of the handle.
