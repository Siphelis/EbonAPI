# 🎒 EbonVault

**Module of EbonAPI** (it has EbonAPI's version) · works with ProjectEbonhold · made for ProjectEbonhold 37

EbonVault replaces the windows of your bags and of your banks: one window for all your bags, one for your bank, one for the Extended Bank, one for the Warband Bank and one for the guild bank. They all share the same look, the same search and the same filters, and they open side by side.

## Getting started

1. Turn EbonVault on in the EbonAPI window, tab **Addons**, then reload the interface.
2. Open your bags with your usual key: the EbonVault window opens in place of the game's bags.
3. Talk to a banker: the bank opens beside your bags.
4. Drag the bottom right corner of a window to give it the number of columns or rows you want.

## The windows

| Window | When it opens |
| --- | --- |
| **Bags** | with your bag keys, or by itself beside another window (see [Automatic opening](#settings)) |
| **Bank** | at a banker, or from anywhere with the Bank tool of the Toolbelt |
| **Extended Bank**, **Warband Bank** | while the bank is open. One of the two shows at a time: opening one closes the other |
| **Guild Bank** | at a guild banker, or from anywhere with the Guild bank tool of the Toolbelt |

Under the first window, a row of buttons opens and closes each bank. A greyed button tells you in its tooltip what is missing. When you own the matching Toolbelt tool, a click opens the bank from where you stand.

The banks need the bags: closing the bags closes the banks.

### Buttons in the title

| Button | What it does |
| --- | --- |
| Bag column | shows or hides the column of your bags. Point at a bag to light up its slots, click it to hide or show them |
| Sort | sorts with ProjectEbonhold's own sort |
| Key | shows or hides the keyring at the end of the bags (**Bags** only) |
| Settings | opens EbonVault's tab in the EbonAPI window (not on the guild bank) |
| Portrait | opens your character window (not on the guild bank) |

A button whose service is missing from your game client is hidden.

### Columns and rows

Drag the bottom right corner sideways to change the **columns**, or up and down to change the **rows**. The number of slots is fixed by your bags, so the two go together: choose one, and the other follows. The **Columns** and **Rows** sliders of the settings show the same values.

Every slot stays visible. A scroll bar shows only when the screen is too small for the window.

The guild bank has no corner to drag: its tabs always have the same size.

### Filters

The row of buttons under the title highlights your items by **type** (Weapons, Armor, Consumables, Trade Goods, Gems, Recipes, Echo Tomes, Quest Items, Miscellaneous) and by **quality**. The other items fade, they do not move.

- Click a filter to use it alone. Click it again to remove it.
- Hold Ctrl, Shift or Alt while you click to combine several filters.

### Search

Type in the **Search** box of a window. The items that do not match fade, and the bags that hold a match light up in the bag column.

| You type | It finds |
| --- | --- |
| `potion` | items whose name or type holds the word |
| `6948` | the item with that number |
| `q:epic`, `q>=3` | a quality, by name or by number (0 Poor to 5 Legendary) |
| `ilvl>=200` | an item level |
| `lvl:>70` | a required level |
| `t:sword`, `n:hearth` | the type only, or the name only |
| `s:tank` | the items of an equipment set |
| `boe`, `bop`, `bou`, `boa`, `quest` | how the item binds: on equip, on pickup, on use, to the account, or quest item |

Combine them with `&` (and), `|` (or) and `!` (not): `q:epic & !bop` finds the epics you can trade.

### The foot of the window

- The free slots and the total, such as `12 / 96`.
- Your money. In **Bags**, click it to pick up some gold.
- In **Bags**, the currencies you track in the game's currency window.

## Bank

Click a red bag slot of the bag column to buy it, then confirm.

## Extended Bank and Warband Bank

| To | Do this |
| --- | --- |
| Put an item in | right-click it in your bags, or drop it on a slot |
| Take an item out | right-click it; or click it, then click an empty slot of your bags |
| Move an item | click it, then click another slot; or drag it. The pointer shows the item you hold |
| Put back the item you hold | click it again, or click outside the windows |
| Link an item in the chat | Shift + click it |
| Buy a bag slot | click the red slot at the end of the bag column, then confirm. Its tooltip shows the price |
| Place a bag | drop it on an empty bag slot, or Shift + right-click it in your bags |
| Take a bag back | right-click it in the bag column. It must be empty |

When the **Bank** window is open too, a right-click in your bags sends the item to the bank that already holds it and has room for the whole stack. If both do, or neither does, the item goes to the Extended Bank or the Warband Bank. To choose the bank yourself, drop the item on one of its slots.

While a search or a filter is on, the foot of the window also shows the number of results.

The **Warband Bank** is shared by every character of your account, with its bags and its gold. It is locked until you click **Unlock** and pay the price shown. Then **Deposit** and **Withdraw** move gold between your character and the bank.

## Guild bank

- **Click a tab** to show it alone. **Ctrl + click** other tabs to show up to 6 at once. Ctrl + click a shown tab to remove it.
- **Layout** puts the tabs side by side (rows of 3) or stacked (columns of 3). A small screen can hold fewer per row.
- **Right-click an item in your bags** to deposit it. When several tabs are shown, it goes to the one that already holds that item and has room for it, else to the current tab.
- **Right-click a tab** to change its name and icon, when your rank allows it.
- **Deposit** and **Withdraw** move gold. The foot shows the withdrawals you have left today.
- The buttons in the title switch between the slots, the log of the tab, the money log and the tab's information.
- The tooltip of a tab tells your rights on it. When your guild can buy a tab, it shows after the others.

## Vendor buttons

When your character owns the Vendor tool of the Toolbelt, three buttons show under the bags, on the right:

| Button | Click | Right-click |
| --- | --- | --- |
| **Sell** | sells what your Vendor settings choose; the number is how many items | opens the Vendor settings |
| **Repair** | repairs your equipment; the percentage is its condition | opens the Vendor settings |
| **Sell junk** | sells by ProjectEbonhold's "Junk Selling" options | opens or closes the merchant |

Their tooltips show the gold you will receive, or the cost of the repair.

## Settings

In the EbonAPI window, tab **EbonVault**. They are shared by all your characters.

| Box | Settings |
| --- | --- |
| General | **Bags**, **Bank**, **Guild bank**: the windows EbonVault replaces (all on by default). **Lock window positions**. **Let hidden Blizzard bags through**: the game's own bags open when the matching EbonVault window is off |
| Automatic opening | opens the bags with the **Bank**, a **Vendor**, the **Mailbox** and the **Guild bank** (on by default), the **Auction house**, a **Trade**, a **Tradeskill** and the **Character sheet** (off by default). Bags opened this way close with the window that opened them |
| **Bags**, **Bank**, **Extended Bank**, **Warband Bank**, **Guild bank** | one box for each window, see below |
| Colors | **Color item borders by quality**, **Highlight quest items**, **Border opacity**, **Show the empty slot texture**, **Color specialized bags** and its four colors (ammo, profession, soul shard, keyring) |

The boxes of the windows:

| Setting | Values | What it does |
| --- | --- | --- |
| **Scale** | 50 to 200 % | size of the window |
| **Transparency** | 10 to 100 % | 100 % is fully opaque |
| **Columns**, **Rows** | 4 to 100, 1 to 60 | shape of the window. The screen can stop them earlier. **Rows** shows once the window has been opened |
| **Spacing** | -16 to 36 | space between the slots |
| **Show money** | on / off | your money at the foot |
| **Show the bag column** | on / off | same as the button in the title |
| **Reverse order** | on / off | last bag and last slot first |
| **Separate bags** | on / off | starts each bag on a new row |
| **Group by item type** | on / off | one block per type, without moving your items. **Separate bags** no longer applies |
| **Show the filters** | on / off | the row of filters |
| **Show the keyring** | on / off | **Bags** only |
| **Guild bank layout** | **Side by side** or **Stacked** | guild bank only |
| **Open every tab** | on / off | guild bank only: shows every tab you can view as soon as it opens |

The guild bank has no **Columns**, **Rows**, **Spacing**, bag or grouping settings.

EbonVault has no slash command: it answers to the game's own bag keys.

## Saved data

EbonAPI keeps the settings and the position of the windows in its own saved data, `EbonAPIDB`, for the whole account.

## See also

- [Toolbelt](toolbelt.md) for the Vendor settings and the tools your character owns.
- [Modules for players](index.md) for turning modules on.
