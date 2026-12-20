# 🧰 Toolbelt

**Module of EbonAPI** (it has EbonAPI's version) · works with ProjectEbonhold · made for ProjectEbonhold 37

The Toolbelt is the set of tools ProjectEbonhold gives your character: the **Vendor** (the Peddler), the **Scavenger's Eye** (loot) and the portable **Anvil**. The Toolbelt module gives the first two a window in EbonAPI's look. EbonAPI itself exposes the `EbonAPI.Toolbelt` table, so any addon can ask what you own and use the tools.

## Getting started

1. Turn Toolbelt on in the EbonAPI window, page **Modules**, then reload the interface.
2. Open the Peddler or the Scavenger's Eye the usual way, from ProjectEbonhold's toolbelt. The game's own panel closes at once and the Toolbelt window opens in its place.
3. Or type `/ebtrousse marchand` or `/ebtrousse oeil` (see below).

If ProjectEbonhold is not loaded, the Toolbelt is not available. Its windows say so: *ProjectEbonhold is not loaded: the Toolbelt is not available.* If your character does not own a tool, they say: *This character does not own this Toolbelt tool.*

## The tools

| Tool name | What it is |
| --- | --- |
| `"vendor"` | The Peddler: sells items and repairs from anywhere. |
| `"loot"` | The Scavenger's Eye: picks up loot by quality and type, and can destroy the rest. |
| `"anvil"` | The portable Anvil, used to upgrade legendary affixes. |

### Vendor window

- **Sell** and **Repair** switch the two automations on or off.
- The tabs **Type**, **Item** and **Level** choose how items are picked for sale: a whole item type (Weapons, Armor, Trade Goods...), single items from your bags, or equipment below a level.
- Tips on the buttons: *Sell the selected items*, *Repair equipment*, *Open the merchant*.
- While the state is not yet known, the window shows *Loading state...*
- Items sell by themselves a short moment after your bags change, out of combat. Quest items and items of the highest quality are never offered.

### Scavenger's Eye window

- Two switches, **Loot** and **Destroy**.
- Click a quality (Poor, Common, Uncommon, Rare, Epic) to set the **minimum quality looted**. Right-click one to **destroy up to this quality**.
- Item types are listed as columns: Consumables, Containers, Weapons, Gems, Armor, Reagents, Projectiles, Trade Goods, Recipes, Quivers, Miscellaneous, Glyphs.
- You can keep several named **settings** with **Add a setting**, **Edit** (name and icon) and **Delete**.

## Slash command

| Command | What it does |
| --- | --- |
| `/ebtrousse marchand` | Opens the Vendor window. |
| `/ebtrousse oeil` | Opens the Scavenger's Eye window. |
| `/ebtrousse` (anything else) | Prints a short help line in the chat. |

## Calling it from your addon

All of these are on `EbonAPI.Toolbelt`.

| Function | What it gives you |
| --- | --- |
| `Toolbelt.Owned(tool)` | `true` if the character owns the tool, `false` if not, `nil` if it cannot be known yet. `tool` is `"vendor"`, `"loot"` or `"anvil"`; any other name returns `nil`. |
| `Toolbelt.Durability()` | Your equipment durability in percent, or `nil`. |
| `Toolbelt.RepairCost()` | What a repair costs, in copper, or `nil`. |
| `Toolbelt.BagItems()` | A list of what you carry that can be sold. Each entry has `itemID`, `count`, `quality`, `classID`, `price` and `quest`. |
| `Toolbelt.ItemClass(item)` | The class number of an item, from its id or link, whether you carry it or not: the same number as `classID` in `BagItems`. A class the auction house does not list counts as 15 (Miscellaneous). `nil` while the game has not loaded the item yet. |
| `Toolbelt.Family(itemID, classID)` | The family an item belongs to: 2 Weapons, 4 Armor, 0 Consumables, 7 Trade Goods, 3 Gems, 9 Recipes, 100 Echo Tomes, 12 Quest Items, and 15 Miscellaneous for everything else. `classID` is optional: pass the one `ItemClass` already gave you to save a lookup. |
| `Toolbelt.Families()` | The family numbers in display order: `{ 2, 4, 0, 7, 3, 9, 100, 12, 15 }`. |
| `Toolbelt.ClassName(classID)` | The name of a class or family in the player's language, such as "Weapons" or "Quest Items". |
| `Toolbelt.GetAutomation()` | `{ sell = true/false, repair = true/false }`, the two automations, or `nil`. |
| `Toolbelt.SellAtMerchant(itemIDs)` | Sells a list of item ids at a merchant. It opens the merchant for you if none is open. Returns `true` if it started, `false` if the list was empty or had no valid id. |
| `Toolbelt.SetOpener(tool, fn)` | Replaces the game's panel for `"vendor"`, `"loot"` or `"anvil"` with your function. Pass `nil` to remove it. |
| `Toolbelt.EbonholdSellPreview()` | What a sale by the player's own ProjectEbonhold sell options ("Junk Selling": greys, qualities and types, Alt-click lists, "Sell EVERYTHING") would sell: item count and copper, or `nil` without ProjectEbonhold. A seller set by another addon is ignored. |
| `Toolbelt.EbonholdSell()` | Sells by those same options, anywhere, through [SellToolbeltItems](../reference/actions-collections.md#selltoolbeltitems). Use it with `EbonholdSellPreview` so what you show is what is sold. |
| `Toolbelt.Toggle(tool)` | Opens the window of `"vendor"` or `"loot"`, or closes it if it is already open: the window set with `SetOpener` if there is one, the game's own panel if not. Returns `true` if it did, `false` for any other tool or when there is no window to show. |

`Owned` answers `nil` (not `false`) when ProjectEbonhold is not loaded or has not yet sent your toolbelt state. Test with `== true` when you only care about a yes:

```lua
if EbonAPI.Toolbelt.Owned("anvil") == true then
  -- the character has the portable Anvil
end
```

`SetOpener("anvil", fn)`: your function runs when the player opens the Anvil with a left click. A right click still opens the game's own Anvil. If your function returns `false`, the game's Anvil opens instead.

### Actions

These actions, in `EbonAPI.Actions`, change toolbelt settings or ask for a service:

| Action | What it does |
| --- | --- |
| `SetToolbeltAutomation(fields)` | Switches the two automations. `fields` is a table with `sell`, `repair` or both, `true` or `false`. |
| `SetToolbeltLoot(fields)` | Sets the Scavenger's Eye. `fields` is a table with any of `on`, `minQuality`, `classMask`, `destroy`, `destroyMaxQuality`, `destroyClassMask`. Missing fields keep their current value. |
| `RepairToolbelt()` | Repairs your equipment. |
| `OpenToolbeltMerchant()` | Opens the merchant window. |
| `OpenToolbeltMail()`, `OpenToolbeltAuction()`, `OpenToolbeltGuildBank()` | Open the mailbox, the auction house, the guild bank. |
| `PlaceToolbeltForge()` | Places the forge. |
| `SetWaystone(slot, checkpointId)` | Sets a waystone slot; `0` clears it. |
| `SellToolbeltList(itemIDs)` | Sells a list of item ids. |

Errors are explained when you call them wrongly. Examples:

- *on must be a boolean*: you passed `on = 1`. Use `true` or `false`.
- *minQuality must be an item quality of 0 or more*: use a whole number such as `2`.
- *classMask must be an integer mask from 0 to 4294967295*.
- *the item ids must be a non-empty list of positive integers*: for example `SellToolbeltList({ 6948 })` works, `SellToolbeltList({})` does not.
- *minQuality is required: ProjectEbonhold keeps the other settings, but its toolbelt state is not known yet*: wait until the toolbelt state has arrived, or give every field.

## Events

The Toolbelt module and `EbonAPI.Toolbelt` emit no events of their own. Read the state with the functions above when you need it.

## Try it

```
/ebtrousse marchand
/run print(EbonAPI.Toolbelt.Owned("anvil"))
/run print(EbonAPI.Toolbelt.Durability())
```

The first line opens the Vendor window. The others print `true`, `false` or `nil`, and your durability in percent.

## Saved data

`EbonAPIToolbeltCharDB` holds the module's settings for each character.

## See also

- [Modules for players](index.md) for turning modules on.
