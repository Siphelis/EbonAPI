# 🛒 MerchantTabs

**Module of EbonAPI** (it has EbonAPI's version) · made for ProjectEbonhold 37

Some merchants ask you to go through one or two menus before they show what they sell. MerchantTabs opens them in a single window: each line of the menu becomes a tab, and the items of the first one show right away.

## Getting started

1. Turn MerchantTabs on in the EbonAPI window, page **Modules**, then reload the interface.
2. Talk to a merchant with several menus, such as the ones that sell equipment sets.
3. Click the icons on the left to change menu, and the tabs at the top to change submenu.

The first time you meet some of these merchants, the game's own menu still shows. Go through it once: when the list of items opens, MerchantTabs takes over, and remembers that merchant for all your characters.

## The window

| Part | What it shows |
| --- | --- |
| Title | the name of the merchant and what they say |
| Icons on the left | the lines of the first menu. Point at one to read its name |
| Tabs at the top | the lines of the second menu, when there is one |
| Items | two columns, each item with its price. They are grouped by slot or by weapon type when the list mixes several |
| Small icons beside the items | one per group: click one to jump to it |
| Bottom bar | what you own of each currency this merchant takes |

An item you cannot use is dimmed. A limited stock shows its number.

## Buying

The clicks are the ones of the game's merchant window: right-click to buy, Shift + click to choose a quantity, Ctrl + click to try on. Point at a price to see the currency and how much you have.

## Changing tabs

The game ends the conversation each time a list opens. MerchantTabs talks to the merchant again for you when you click a tab, so keep the merchant **as your target** and **stay in range**.

| Message | What to do |
| --- | --- |
| *Target the NPC and stay in range to change tabs.* | Target the merchant again. |
| *You cannot change tabs in combat.* | Wait for the end of the fight. |
| *Right-click the NPC to open this tab.* | The merchant did not answer: right-click them, and the tab you asked for opens. |
| *This merchant has nothing to sell here.* | This menu is empty. |

Targeting something else closes the window.

A menu line can also do something instead of selling, such as *Sell Legendary Tokens*. A click on its icon shows the game's confirmation, and the tab you were on stays open.

## When the game's window stays

MerchantTabs leaves the game's own windows alone when the NPC also has a quest for you, when the menu has a single line or a line without an icon, or when it has more than 12 lines.

## Settings

MerchantTabs has no setting and no slash command. Its window follows the skin and the appearance chosen in EbonAPI.

## Saved data

EbonAPI keeps the merchants already met in its own saved data, `EbonAPIDB`, for the whole account.

## See also

- [Modules for players](index.md) for turning modules on.
