# 🧰 Toolbelt

**Module of EbonAPI** (it has EbonAPI's version) · works with ProjectEbonhold · made for ProjectEbonhold 37

The Toolbelt is the set of tools ProjectEbonhold gives your character: the **Vendor** (the Peddler), the **Scavenger's Eye** (loot) and the portable **Anvil**. The Toolbelt module gives the first two a window in EbonAPI's look. EbonAPI itself exposes the `EbonAPI.Toolbelt` table, so any addon can ask what you own and use the tools.

## Getting started

1. Turn Toolbelt on in the EbonAPI window, tab **Addons**, then reload the interface.
2. Open the Peddler or the Scavenger's Eye the usual way, from ProjectEbonhold's toolbelt. The game's own panel closes at once and the Toolbelt window opens in its place.
3. Or type `/ebtrousse marchand` or `/ebtrousse oeil` (see below).

If ProjectEbonhold is not loaded, the Toolbelt is not available. Its windows say so: *ProjectEbonhold is not loaded: the Toolbelt is not available.* If your character does not own a tool, they say: *This character does not own this Toolbelt tool.*

### Fold a window into a bar

- Click the portrait to fold the window into a narrow bar that keeps only its settings and the **+** button. You can switch settings straight from the bar.
- Click the bar's portrait to unfold the window. Drag it to move the bar.
- Both windows can be folded at the same time. Escape does not close a bar: open the tool again from ProjectEbonhold's toolbelt to close it.
- Each character keeps its bars where they were left.

### Hide the type names

The arrow above the item types hides or shows their names. Without the names the window is narrower, and pointing at an icon shows its name. The choice applies to both windows.

## The tools

| Tool name | What it is |
| --- | --- |
| `"vendor"` | The Peddler: sells items and repairs from anywhere. |
| `"loot"` | The Scavenger's Eye: picks up, disenchants or destroys loot by quality, and picks up or leaves it by type. |
| `"anvil"` | The portable Anvil, used to upgrade legendary affixes. |

### Vendor window

- **Sell** and **Repair** switch the two automations on or off.
- The tabs **Type**, **Item** and **Level** choose how items are picked for sale: a whole item type (Weapons, Armor, Trade Goods...), single items from your bags, or equipment below a level.
- In **Type**, click an item type's icon or name to sell all or nothing of that type, or a quality's name to do the same for the whole column. A box changes one type and quality.
- Tips on the buttons: *Sell the selected items*, *Repair equipment*, *Open the merchant*.
- While the state is not yet known, the window shows *Loading state...*
- Items sell by themselves a short moment after your bags change, out of combat. Quest items and items of the highest quality are never offered.
- **Keep unknown affixes** is ticked at first: a weapon or a piece of armor that carries an affix you have not learned at its rank or a higher one is kept, whatever your choices. With rank IV learned, ranks I to IV are sold and rank V stays in your bags until you learn it. While the server has not sent your learned affixes, every item with an affix is kept. Untick it, and your choices alone decide what is sold.
- When the Scavenger's Eye disenchants your rare or epic weapons and armor, ticking the box asks you first: with **OK**, those qualities are looted instead of disenchanted. The box shows unticked while the Scavenger's Eye disenchants both rare and epic.
- When you carry the same item twice, one with an affix you know and one with an affix you do not, only the first is sold. That sale needs a merchant window: it is made when you open one, or at once with the *Sell the selected items* button.

### Scavenger's Eye window

- The **Enable remote looting** switch turns the Scavenger's Eye on or off.
- Click a box to **loot** or **leave** one quality of one item type. Click a quality's name for the whole column, or an item type's icon or name for the whole row.
- While you hover, the boxes that the click changes have a yellow border. In an empty grid, a click takes that one box. The server keeps one list of types and one list of qualities, not single boxes: when you add a type and a quality that do not share a row or a column, the boxes where they cross are added too. When you clear a box, the window picks the change that touches the fewest other boxes.
- Right-click a box or a quality's name to choose **Leave**, **Loot**, **Disenchant** or **Destroy**. Disenchant only works on weapons and armor. While the Vendor keeps the unknown affixes, choosing **Disenchant** for rare or epic asks you first, since those items no longer reach your bags.
- Item types are listed as rows: Weapons, Armor, Consumables, Trade Goods, Gems, Recipes, Glyphs, Containers, Projectiles, Quivers, Reagents, Miscellaneous.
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
| `Toolbelt.BagItems()` | A list of what you carry that can be sold. Each entry has `itemID`, `count`, `quality`, `classID`, `price`, `quest` and `kept`, `true` when `IsKept` is `true` for the item. The same item, kept and not kept, gives two entries. |
| `Toolbelt.IsKept(link)` | `true` when the item carries an affix the player has not learned and the player keeps those (**Keep unknown affixes** in the Vendor window). Without the Toolbelt module, they are always kept. |
| `Toolbelt.ItemClass(item)` | The class number of an item, from its id or link, whether you carry it or not: the same number as `classID` in `BagItems`. A class the auction house does not list counts as 15 (Miscellaneous). `nil` while the game has not loaded the item yet. |
| `Toolbelt.Family(itemID, classID)` | The family an item belongs to: 2 Weapons, 4 Armor, 0 Consumables, 7 Trade Goods, 3 Gems, 9 Recipes, 100 Echo Tomes, 12 Quest Items, and 15 Miscellaneous for everything else. `classID` is optional: pass the one `ItemClass` already gave you to save a lookup. |
| `Toolbelt.Families()` | The family numbers in display order: `{ 2, 4, 0, 7, 3, 9, 100, 12, 15 }`. |
| `Toolbelt.FamilyIcon(family)` | The icon of a family, or `nil` for any other number. |
| `Toolbelt.ClassName(classID)` | The name of a class or family in the player's language, such as "Weapons" or "Quest Items". |
| `Toolbelt.GetAutomation()` | `{ sell = true/false, repair = true/false }`, the two automations, or `nil`. |
| `Toolbelt.SellAtMerchant(itemIDs)` | Sells a list of item ids at a merchant. It opens the merchant for you if none is open. Copies for which `IsKept` is `true` stay in the bags. Returns `true` if it started, `false` if the list was empty or had no valid id. |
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
| `SetToolbeltLoot(fields)` | Sets the Scavenger's Eye. `fields` is a table with any of `on`, `qualityActions` (4 bits per quality: 0 leave, 1 loot, 2 disenchant, 3 destroy), `classMask`, `destroyClassMask`. Missing fields keep their current value. |
| `RepairToolbelt()` | Repairs your equipment. |
| `OpenToolbeltMerchant()` | Opens the merchant window. |
| `OpenToolbeltMail()`, `OpenToolbeltAuction()`, `OpenToolbeltGuildBank()` | Open the mailbox, the auction house, the guild bank. |
| `PlaceToolbeltForge()` | Places the forge. |
| `SetWaystone(slot, checkpointId)` | Sets a waystone slot; `0` clears it. |
| `SellToolbeltList(itemIDs)` | Sells a list of item ids. |

Errors are explained when you call them wrongly. Examples:

- *on must be a boolean*: you passed `on = 1`. Use `true` or `false`.
- *qualityActions: each quality takes 0 (leave), 1 (pick up), 2 (disenchant) or 3 (destroy)*: each group of 4 bits holds one of these four values.
- *classMask must be an integer mask from 0 to 4294967295*.
- *the item ids must be a non-empty list of positive integers*: for example `SellToolbeltList({ 6948 })` works, `SellToolbeltList({})` does not.
- *qualityActions is required: ProjectEbonhold keeps the other settings, but its toolbelt state is not known yet*: wait until the toolbelt state has arrived, or give every field.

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

`EbonAPIToolbeltCharDB` holds the module's settings for each character, including whether each window is folded, where its bar is and whether the type names are hidden.

## See also

- [Modules for players](index.md) for turning modules on.
