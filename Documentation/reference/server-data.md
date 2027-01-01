# Server data: character, affixes, build slots and creations

The read functions of `EbonAPI.Character`, `EbonAPI.Affixes` and `EbonAPI.BuildSlots`, then [`EbonAPI.Crafts`](#ebonapicrafts), which creates the items of a profession contract. The read functions read the character, the items and the server state, and they never send a message. Each one answers from what is already known: when the server or ProjectEbonhold has not answered yet, the function returns `nil` or an empty table, as described below, and does not raise an error. Read these values when you need them; do not keep a copy, since they change with the character and the server.

## EbonAPI.Character

### GetStats()

Returns the stats of the character as one table. It takes no argument.

- **Return.** A table, never `nil`. It is a deep copy: changing it does not change what EbonAPI keeps.
- **Fields.** The fields are grouped below.

| Group | Fields |
| --- | --- |
| Identity | `level`, `classToken` (the class token, for example `"WARRIOR"`), `powerType` |
| Primary stats | `strength`, `agility`, `stamina`, `intellect`, `spirit` (effective values) |
| Attack power | `attackPower`, `rangedAttackPower` (base plus bonus plus malus) |
| Spell power | `spellPower`, a list of seven numbers, one per spell school (index 1 to 7) |
| Defence and resources | `armor` (effective), `health` (maximum), `power` (maximum of the power bar, for example mana) |
| Critical strike | `critMelee`, `critRanged`, `critSpell` (percentages; the spell value is for school 2), `critRatingMelee`, `critRatingRanged`, `critRatingSpell` |
| Other ratings | `hasteRating`, `hastePercent`, `hitRating`, `hitPercent`, `expertiseRating`, `expertisePercent`, `armorPenRating`, `armorPenPercent`, `defenseRating`, `resilienceRating` |
| Weapons | `melee` (`min`, `max`, `speed`, `offMin`, `offMax`, `offSpeed`), `ranged` (`min`, `max`, `speed`) |
| Weapon type | `twoHanded` (boolean, true with a two-handed weapon in the main hand), `titanGrip` (boolean, true when the Titan's Grip spell is known) |

- **Unavailable values.** A rating, a damage value and a speed that the client does not give is `0`. The percentages, the primary stats, `armor`, `health` and `power` are the values the client returned, so they can be `nil` when the client returns nothing. Test them before you do arithmetic on them.
- **When it is recalculated.** The table is rebuilt at the next call after one of these events: `UNIT_STATS`, `UNIT_AURA`, `UNIT_DAMAGE`, `UNIT_ATTACK_SPEED`, `UNIT_ATTACK_POWER`, `UNIT_MAXHEALTH`, `UNIT_MAXPOWER`, `UNIT_LEVEL`, `PLAYER_LEVEL_UP`, `PLAYER_EQUIPMENT_CHANGED`, `COMBAT_RATING_UPDATE`, `SPELLS_CHANGED`. Between these events, the call returns a copy of the same table. No event is emitted for a change of stats.

Example:

```lua
local stats = EbonAPI.Character.GetStats()
print(stats.classToken, stats.spellPower[2], stats.melee.speed)
```

## EbonAPI.Affixes

Affixes are the enchants that ProjectEbonhold adds to items. Each affix has a family (`familyId`) and a rank (`rank`, from 1 to 5). The data comes from `ProjectEbonhold.AffixDatabase`; without ProjectEbonhold, or without this database, the functions below return `nil` or an empty table.

### Item links

An item link is split with `strsplit(":", link)`. The eighth field is the `enchantId`, read as a number. When that number is absent or below `10000`, the item carries no affix, and the functions that take a link return `nil` or leave the item out of their list.

### GetFamilies()

- **Argument.** None.
- **Return.** The `families` table of the database, keyed by `familyId`, or `nil` when there is no database. The table is the database's own table: read it, do not write in it.

### Categories()

- **Argument.** None.
- **Return.** The list of the 5 categories, in the order of their numbers: `{ key, icon, color }`, where `color` is `{ r, g, b }`. The keys are `"offensive"`, `"defensive"`, `"resource"`, `"utility"` and `"mobility"`. The table is shared: read it, do not write in it.

### CategoryName(index)

- **Argument.** `index`, a category number from 1 to 5.
- **Return.** The name of the category in the player's language, or `nil` for any other number.

### Category(enchantId)

- **Argument.** `enchantId`, a number.
- **Return.** The category number of the affix, or `nil` for an unknown enchant.

### GetBySpell(spellId)

- **Argument.** `spellId`, a number.
- **Return.** `{ familyId, rank, family, entry }`, or `nil` when the spell is unknown or the database is missing. `entry` is `nil` when the family has no entry for that rank.

### Rank(enchantId)

- **Argument.** `enchantId`, a number.
- **Return.** The rank of the affix, from `1`, or `nil` for an unknown enchant.

### TopRank()

- **Argument.** None.
- **Return.** The highest rank an affix has, or `0` when the database is missing. It walks the families at each call.

### GetByEnchant(enchantId)

- **Argument.** `enchantId`, a number.
- **Return.** The same table as `GetBySpell`, or `nil` for an unknown enchant.

### GetFamilyName(family)

- **Argument.** `family`, a family table, as returned in the `family` field of `GetBySpell` or `GetByEnchant`.
- **Return.** The name of the family, translated by ProjectEbonhold when it can, otherwise the original name. Returns `nil` when `family` is not a table or has no `name` string.

### RenderText(entry, twoHanded)

- **Argument.** An `entry` table, as returned in the `entry` field of `GetBySpell` or `GetByEnchant`. `twoHanded` is optional; it is passed to the ProjectEbonhold text renderer when it is present.
- **Return.** The text of the entry without its value markers: the content between `@value@` and `@range@` markers is kept, the markers are removed. The text is the one the client shows, or the translated one when ProjectEbonhold has it. Returns `nil` when `entry` is not a table or has no `text` string.

### AllowedCategories(equipLoc)

- **Argument.** `equipLoc`, the inventory token of an item, for example `"INVTYPE_HEAD"`.
- **Return.** The table `{ [category] = true }` from `EbonAPI.AffixSlots` for that token, where the categories are numbers from 1 to 5. Returns `nil` when the token is unknown or the table is missing.

Example:

```lua
local categories = EbonAPI.Affixes.AllowedCategories("INVTYPE_HEAD")
if categories and categories[2] then
  print("head items take category 2")
end
```

### EngraveRules(link)

- **Argument.** `link`, an item link.
- **Return.** The table of categories the item accepts, as in `AllowedCategories`, when an affix can be engraved on it. Otherwise `nil` and the reason: `"quality"` (below rare), `"random"` (it has a random enchantment that is not an affix) or `"slot"` (its type accepts no affix). An item the client has not loaded yet gives `"quality"`.

### GetEquipped()

- **Argument.** None.
- **Return.** A table keyed by inventory slot (1 to 19). Each slot that holds an affixed item gives `{ slot, itemLink, familyId, rank, enchantId, spellId }`. Returns `{}` when no equipped item has an affix. Never `nil`.

### GetBagged()

- **Argument.** None.
- **Return.** A list, in bag order, of the affixed items in the bags (bags 0 to 4). Each entry is `{ bag, slot, itemLink, familyId, rank, enchantId, spellId }`. Returns `{}` when no bag item has an affix. Never `nil`.

Example:

```lua
local equipped = EbonAPI.Affixes.GetEquipped()
for slot, info in pairs(equipped) do
  print(slot, info.familyId, info.rank)
end
```

### GetEngravable()

- **Argument.** None.
- **Return.** A list, in bag order, of the items in the bags that can receive an affix, whether they carry one or not. The entries are those of `GetBagged()`; `familyId`, `rank`, `enchantId` and `spellId` are `nil` when the item has no affix. Returns `{}` when there is none. Never `nil`.

### IsLearnedReceived()

- **Argument.** None.
- **Return.** `true` once the server has sent the list of learned affixes (opcode 513), `false` before. Never `nil`.

### GetLearned()

- **Argument.** None.
- **Return.** `nil` until the list of learned affixes has been received. Then a list of `{ familyId, rank, spellId, enchantId }`, one per learned spell that the database knows. Unknown spell ids are skipped. Returns `{}` when the list is empty.

Use `IsLearnedReceived()` to tell "not received yet" from "none learned".

### IsLearned(enchantId)

- **Argument.** `enchantId`, a number.
- **Return.** `true` when the list of learned affixes has been received and the affix of that enchant is in it at the same rank or a higher one: with rank 1 learned, an item of rank 3 returns `false`. `false` otherwise, including before the list is received, or when the argument is not a number. Never `nil`.

### IsUnlearned(link)

- **Argument.** `link`, an item link.
- **Return.** `true` when the item carries an affix and `IsLearned` is `false` for it, so also before the list of learned affixes is received. `false` when the item has no affix or its affix is learned. Never `nil`.

### ServerPosition(bag, slot)

- **Argument.** `bag` (0 to 4) and `slot`, as in `GetBagged()`. For a worn item, `bag` is `nil` and `slot` is its inventory slot (1 to 19).
- **Return.** Two numbers, the bag and the slot as the server numbers them: `255, slot - 1` for a worn item, `255, 22 + slot` for bag 0, `18 + bag, slot - 1` for the other bags.

### FindTooltipLine(tooltip, enchantId, hint, name)

- **Argument.** `tooltip`, a tooltip frame. `enchantId`, a number. `hint` (optional), a line number to try first. `name` (optional), the tooltip name; by default `tooltip:GetName()`.
- **Return.** `line, text, index`: the left font string of the first tooltip line (line 2 to 7) that shows the text of that affix, its text, and its line number. Returns `nil` when there is no name, the affix is unknown, or no line matches.

### GetFromLink(link)

- **Argument.** `link`, an item link string.
- **Return.** `{ familyId, rank, enchantId, spellId, name, text }`, where `name` is the family name (from `GetFamilyName`) and `text` is the result of `RenderText` for the rank. Returns `nil` when the link is not a string, has no affix, or the affix is unknown.

Example:

```lua
local info = EbonAPI.Affixes.GetFromLink(GetInventoryItemLink("player", 5))
if info then
  print(info.name, info.text)
end
```

### GetEffect(enchantId)

- **Argument.** `enchantId`, a number.
- **Return.** The entry `EbonAPI.AffixEffects[enchantId]` as it is stored: the list of effects of that enchant. Returns `nil` for an unknown enchant or when the effect table is missing. The table has one line per enchant id, so one per rank, with the values as the client text gives them.

### Event AFFIXES_CHANGED

The event is listed with the other events in [Events catalog](events.md). It has no argument; read the affixes again with the functions above in the handler.

It is emitted when the equipped items or the bags change, when the learned list is received, or 0.5 seconds after the server accepts an engraving. The other triggers restart a delay of 0.2 seconds, so a burst of changes gives one event, 0.2 seconds after the last change.

Example:

```lua
EbonAPI:On("AFFIXES_CHANGED", function()
  local equipped = EbonAPI.Affixes.GetEquipped()
end)
```

## EbonAPI.BuildSlots

The build slots are the loadout slots of the server: the builds that the server has for the character.

### GetServerSlots()

- **Argument.** None.
- **Return.** A deep copy of the slots that ProjectEbonhold holds, keyed by slot number. Each entry is `{ slot, name, echoes, verified, missing }`. Returns `nil` when ProjectEbonhold, its `PerkService`, or its slot function is missing, or before the server has sent the slots.

Example:

```lua
local slots = EbonAPI.BuildSlots.GetServerSlots()
if slots and slots[1] and slots[1].verified then
  print(slots[1].name)
end
```

### Export(loadout)

- **Argument.** `loadout`, a table `{ echoes, class, name }` in the format of ProjectEbonhold.
- **Return.** The `EBH1` text of the loadout, as ProjectEbonhold builds it. Returns `""` when `loadout` is `nil`, and `nil` when ProjectEbonhold or its export function is missing.

Example:

```lua
local text = EbonAPI.BuildSlots.Export(loadout)
if text == nil then
  print("ProjectEbonhold is not available")
elseif text ~= "" then
  print(text)
end
```

### Event BUILD_SLOTS_CHANGED

It has no argument. It is emitted at each received list of builds (`SERVER_BUILDS`), not at each answer about the slots. The event does not carry the slots: read them again with `GetServerSlots()` in the handler.

```lua
EbonAPI:On("BUILD_SLOTS_CHANGED", function()
  local slots = EbonAPI.BuildSlots.GetServerSlots()
end)
```

To stop listening, call `EbonAPI:Off("BUILD_SLOTS_CHANGED", fn)` with the same function.

## EbonAPI.Crafts

Creates the items a profession contract of the Hero's Call Board asks for, without opening the window of the profession. One series runs at a time. The page of AutoCallboard uses it: see [Creating the items of a contract](../modules/autocallboard.md#creating-the-items-of-a-contract).

`craft`, in the functions below, is the name of the profession in the language of the game. Get it from the number of its spell, never from a written name: `GetSpellInfo(2259)` for Alchemy.

### Of(questID)

- **Argument.** `questID`, the number of the contract: the `id` of a contract of the [board](../guides/server.md#call-board).
- **Return.** The recipe, or `nil` when EbonAPI knows no recipe for this contract. The table is shared: read it, do not change it.

| Field | Content |
| --- | --- |
| `spell` | the number of the recipe's spell |
| `item` | the number of the item created |
| `made` | how many items one creation gives |
| `parts` | the reagents, a list of `{ item, count }` for one creation |
| `place` | what the player must stand near: `1` for an anvil, `4` for a cooking fire; `nil` when the recipe needs neither |

### Can(recipe, craft)

- **Arguments.** `recipe`, from `Of`; `craft`, the name of the profession.
- **Return.** How many times the reagents in the bags allow the creation. `0` when the character does not have the profession, or when `Start` did not find the recipe. It does not look at `place`: the game refuses the creation when the player is too far.

### Start(recipe, craft, times)

Call it from a click of the player (`OnClick`): the game refuses it anywhere else.

- **Arguments.** `recipe` and `craft`, as above; `times`, how many creations to do in a row.
- **Return.** `true` when the series has started. `false` when another series is running, or when the character has not learned the recipe.
- **Limit.** To find the recipe, it can clear the filters and the search of the profession window.

### Stop()

Finishes the item being created, then stops the series. It does nothing when no series is running.

### Share()

- **Return.** How far the series is, from `0` to `1`, the item being created included. Call it only while `Crafts.run` exists.

### Fields run and missing

| Field | Content |
| --- | --- |
| `Crafts.run` | the series running, `{ recipe, total, done }`, or `nil`. `total` goes down after `Stop` |
| `Crafts.missing[spell]` | `true` when `Start` looked for this recipe and the character has not learned it. It is known only after a call to `Start` |

### Event CRAFT_CHANGED

It has no argument. It is emitted when a series starts, after each creation, when `Stop` is called, and when the series ends: everything is created, a creation failed or was interrupted, or the profession was closed. It is also emitted when `Start` does not find the recipe. Read `Crafts.run` in the handler.

Example, a button that creates all it can, and stops on the next click:

```lua
local Crafts = EbonAPI.Crafts
local alchemy = GetSpellInfo(2259)
local recipe = Crafts.Of(620361)

button:SetScript("OnClick", function()
  if Crafts.run then return Crafts.Stop() end

  local times = Crafts.Can(recipe, alchemy)
  if times > 0 then Crafts.Start(recipe, alchemy, times) end
end)

EbonAPI:On("CRAFT_CHANGED", function()
  local run = Crafts.run
  button:SetText(run and run.done .. "/" .. run.total or "Create")
end)
```
