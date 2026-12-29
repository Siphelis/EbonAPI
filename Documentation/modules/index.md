# 🎮 Modules for players

EbonAPI's package ships nine addons of its own, the **modules**. Each is an ordinary addon folder that EbonAPI loads when the player turns it on. These pages are written for players: what each module does on Ebonhold, its settings, its commands and its known limits.

| Module | What it does | Guide |
| --- | --- | --- |
| AutoCallboard | takes the Hero's Call Board contracts you tick or keep in collections, can claim the finished ones (off by default), records and replays routes, switches echo builds | [AutoCallboard](autocallboard.md) |
| EbonBuilds | rates echoes for your builds, picks for you at each echo offer, hunts an echo with your orbs, shares builds and sends wishlists | [EbonBuilds](ebonbuilds.md) |
| SkillTreeAutoLoad | saves Skill Tree configurations and restores one in a click, in every currency | [SkillTreeAutoLoad](skilltreeautoload.md) |
| ActionBars | up to ten extra action bars of twelve buttons, placed in Edit Mode and bound to your own keys | [ActionBars](actionbars.md) |
| EbonSpecs | shows the talent trees and the glyphs other players use, imports and shares trees with the talent calculator of the website | [EbonSpecs](ebonspecs.md) |
| EbonVault | one window for all your bags, and one for each of your banks: bank, Extended Bank, Warband Bank and guild bank, with search and filters | [EbonVault](ebonvault.md) |
| MerchantTabs | opens the merchants with several menus in one window, one tab per menu | [MerchantTabs](merchanttabs.md) |
| ProfessionDailies | hands in the profession quests of the Hero's Call Board as often as your materials allow, and buys the missing ones at the auction house | [ProfessionDailies](professiondailies.md) |
| Toolbelt | windows for the Peddler and the Scavenger's Eye, and `EbonAPI.Toolbelt` to ask which tools you own (`Owned("anvil")`) | [Toolbelt](toolbelt.md) |

The modules ship inside EbonAPI and have no version of their own: each one has EbonAPI's version.

## Installing and turning them on

1. Download the package from [the latest release](https://github.com/Siphelis/EbonAPI/releases/latest) and unzip **all** its folders into `Interface/AddOns/`:
    - `EbonAPI`, the addon itself;
    - the modules: `EbonAPI-ActionBars`, `EbonAPI-AutoCallboard`, `EbonAPI-EbonBuilds`, `EbonAPI-EbonSpecs`, `EbonAPI-EbonVault`, `EbonAPI-MerchantTabs`, `EbonAPI-ProfessionDailies`, `EbonAPI-SkilltreeAutoload` and `EbonAPI-Toolbelt`.
2. In the game, open the EbonAPI window (**Esc → EbonAPI**), page **Modules**, and tick **Enabled** on the modules you want.
3. Click **Reload the interface**.

A module turned off is never loaded: it costs nothing.

## Turning a module on or off

Use either of these two places. They show the same state: changing one changes the other.

- The **Modules** page of the EbonAPI window: the **Enabled** box of the module. The change takes effect when the interface reloads, and a button on the page reloads it.
- The game's **AddOns** list, on the character selection screen.

The page also tells you why a module is not loaded, for example because an older addon with the same name is still installed.

Your modules' saved data is never lost: it is read as soon as you turn the module on.

## Settings

Each module that has settings has its own tab in the EbonAPI window, under **Addons**. The appearance (colors, scale, opacity, window lock) is set once, on EbonAPI's **Appearance** page, for every module at once. The modules speak the language of your game client: English, French, German or Spanish, and English for any other.

## Reporting a problem

Open the **Problems** page of the EbonAPI window, take a screenshot, and join it to your report with the version of EbonAPI.

## See also

- [Modules](../guides/modules.md), the developer guide: how a module is made and how its on or off state comes from the game's addon list.
