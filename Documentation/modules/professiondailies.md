# 🔨 ProfessionDailies

**Module of EbonAPI** (it has EbonAPI's version) · needs ProjectEbonhold · by HNDRK

The profession quests of the Hero's Call Board ask for materials, several times a day. ProfessionDailies hands them in with one click, once or as often as your materials allow, and buys what is missing at the auction house.

## Getting started

1. Turn ProfessionDailies on in the EbonAPI window, page **Modules**, then reload the interface.
2. At the auction house, open the tab **Dailies** and click **Buy** on a line, or **Buy All**. Collect the items from your mailbox.
3. Stand next to the Hero's Call Board, open it and click one of the buttons below.

If the addon ProfessionDailies is still installed, the module does not load: remove its folder first.

## On the board

| Button | Where | What it does |
| --- | --- | --- |
| **1x** | the line of the quest | accepts the quest and hands it in once |
| **All 3x** | the line of the quest | repeats that as often as the quest is available and your materials last. |
| **Complete All (n)** | on the right of the search bar, in the tab **Profession**. Without AutoCallboard, at the bottom of the board | does it for every profession quest, one after the other. A second click stops it |

The buttons in the line of a quest change with your materials:

| Your materials | What the line shows |
| --- | --- |
| not enough | only a gray `3/5`: you have 3, one time needs 5 |
| enough for at least one time | **1x** and **All 3x**. The number is how often you can hand in now, limited by your materials and by how often the quest is still available |
| enough, but the quest is used up | only a gray **All 0x** |

**Complete All (n)** is gray when nothing can be handed in, and reads **Stop** while it works.

A notification sums up the run: how many were completed, which were skipped, and why it stopped.

!!! warning
    Materials that were handed in are gone. There is no confirmation and no undo.

- Items you wear do not count as materials.
- Quests that cost gold are left out.
- ProfessionDailies waits for the answer to each request, also to those of AutoCallboard, so nothing is sent twice.

## At the auction house

The tab **Dailies** lists the open profession quests with what they still need, minus what is in your bags and your mailbox.

- **Scan** reads the current prices.
- **Buy** and **Buy All** look for the cheapest mix of stacks and ask before every purchase, with the amount and the price.
- A click on a line shows the auctions of the item in the game's **Browse** tab.

## Known limits

- The board sends the names of the materials in English. On a client in another language, the items in your bags are not recognized.
- The compact view of the board has no buttons; use the large one.
- With AutoCallboard, the buttons are in the list of the tab **Profession**, not in the list of the contracts you chose.

## Settings

ProfessionDailies has no setting and no slash command.

## Saved data

EbonAPI keeps the icons of the materials (for the account) and what waits in the mailbox (per character) in its own saved data, `EbonAPIDB`.

## See also

- [AutoCallboard](autocallboard.md) for the other contracts of the board.
- [Modules for players](index.md) for turning modules on.
