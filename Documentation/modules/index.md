# 🎮 Modules for players

EbonAPI's package ships five addons of its own, the **modules**. Each is an ordinary addon folder that EbonAPI loads when the player turns it on. These pages are written for players: what each module does on Ebonhold, its settings, its commands and its known limits.

| Module | What it does | Guide |
| --- | --- | --- |
| AutoCallboard | takes the Hero's Call Board contracts you tick or keep in collections, can claim the finished ones (off by default), records and replays routes, switches echo builds | [AutoCallboard](autocallboard.md) |
| EbonBuilds | rates echoes for your builds, picks for you at each echo offer, hunts an echo with your orbs, shares builds and sends wishlists | [EbonBuilds](ebonbuilds.md) |
| SkillTreeAutoLoad | saves Skill Tree configurations and restores one in a click, in every currency | [SkillTreeAutoLoad](skilltreeautoload.md) |
| ActionBars | up to ten extra action bars of twelve buttons, placed in Edit Mode and bound to your own keys | [ActionBars](actionbars.md) |
| Toolbelt | windows for the Peddler and the Scavenger's Eye, and `EbonAPI.Toolbelt` to ask which tools you own (`Owned("anvil")`) | [Toolbelt](toolbelt.md) |

The modules ship inside EbonAPI and have no version of their own: each one has EbonAPI's version.

## Installing and turning them on

1. Download the package from [the latest release](https://github.com/Siphelis/EbonAPI/releases/latest) and unzip its folders, `EbonAPI` and the module folders `EbonAPI-ActionBars`, `EbonAPI-AutoCallboard`, `EbonAPI-EbonBuilds`, `EbonAPI-SkilltreeAutoload` and `EbonAPI-Toolbelt`, into `Interface/AddOns/`.
2. In the game's **AddOns** list (character selection screen), tick the modules you want.

A module turned off is never loaded: it costs nothing.

## Turning a module on or off

You start or stop a module in the game's addon list (the AddOns screen at character selection). EbonAPI has no switch of its own and no default choice: a module is on when that list says it is enabled, and off when it says it is disabled. See [One state: the game's addon list](../guides/modules.md#one-state-the-games-addon-list).

Your modules' saved data is never lost: it is read as soon as you turn the module on.

## Settings

Each module that has settings has its own tab in the EbonAPI window, under **Addons**. The appearance (colors, scale, opacity, window lock) and the language are set once, in EbonAPI's **Appearance** and **General** pages, for every module at once.

## Reporting a problem

Open the **Problems** page of the EbonAPI window, take a screenshot, and join it to your report with the module's version.

## See also

- [Modules](../guides/modules.md), the developer guide: how a module is made and how its on or off state comes from the game's addon list.
