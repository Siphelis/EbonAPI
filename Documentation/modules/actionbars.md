# 🎛️ ActionBars

**Module of EbonAPI** (it has EbonAPI's version) · needs EbonAPI · works with ProjectEbonhold's Edit Mode

ActionBars gives you up to ten extra action bars of twelve buttons each. You place each bar where you want, and you bind each button to your own key.

## Getting started

1. Turn ActionBars on in the EbonAPI window, page **Modules**, then reload the interface.
2. Open the Edit Mode of ProjectEbonhold. A section named **Action bars** appears in its panel, with an **Add bar** button.
3. Click **Add bar**. A new bar shows up. Drag it where you want.
4. Drag a spell, an item, a macro or a companion from your bags, spellbook or macro window onto a button of the bar.
5. Bind the buttons: open the game's **Key Bindings** window. Each bar has its own header, **Action bar 1** to **Action bar 10**, with one line per button (**Action bar 1, button 1**, and so on).

## What a button can hold

A button holds one of these:

- a **spell**;
- an **item**;
- a **macro**;
- a **companion** (a mount or a pet).

The button shows the icon, the item count, the cooldown, and a tint when you cannot use it (no mana, or not enough items).

## Filling and emptying buttons

- **Fill a button**: pick up something with the mouse, then drop it on the button or click the button with it, as on the game's own bars. If the button was full, the old content stays on your mouse cursor. A click never leaves a button highlighted.
- **Empty a button**: drag its content away. If the game's **Lock Action Bars** option is on, hold the pick-up key (Shift by default) while you drag.
- **Empty buttons** are hidden. They show while the spellbook is open, while you drag something, when the game's **Always Show Action Bars** option is on, and during Edit Mode.

You cannot fill or empty a button in combat. The game's error frame says so. Try again after the fight.

## Bar settings

In Edit Mode, click a bar to select it. Its settings appear:

| Setting | Values | What it does |
| --- | --- | --- |
| **Scale** | 0.50 to 2.00 | Makes the bar bigger or smaller. |
| **Spacing** | 0 to 20 | Space between buttons. |
| **Columns** | 1 to 12 | Buttons per row. |
| **Shown buttons** | 1 to 12 | How many of the twelve buttons the bar uses. |
| **Button order** | **Normal order** or **Reversed order** | Reversed puts button 12 first and button 1 last. |
| **Show keybind text** | on / off | Shows the key bound to each button. |
| **Visible** | on / off | Hides or shows the whole bar. |
| **Remove bar** | button | Removes the bar (see below). |

The **Action bars** section of the Edit Mode panel shows how many bars you have, for example `3 / 10`. **Add bar** is greyed out at `10 / 10`.

## Removing a bar

**Remove bar** has two results:

- An **empty bar** is deleted for good.
- A bar **with something in it** is only hidden, so you do not lose its buttons. It stays faded in Edit Mode. To bring it back, select it and tick **Visible**.

## In combat

The game does not let addons change secure frames in combat. When you add or remove a bar, or change a setting, during a fight, ActionBars waits and does the work when the fight ends.

## Spellbook marker

A spell you placed on one of these bars no longer shows the game's "not on an action bar" glow in the spellbook.

## Problems

If the Edit Mode panel of ProjectEbonhold has changed and ActionBars cannot add its section, a message appears on the **Problems** page of the EbonAPI window. Example: *Edit Mode panel of ProjectEbonhold: missing EbonholdEditModePanel, the action bars section is not created*. The bars you already have still work. Only the **Add bar** section is missing.

## For addon authors

ActionBars keeps its functions private. It exposes nothing on `EbonAPI` for other addons. It registers itself with `EbonAPI:NewAddon("ActionBars", 2, 1, ...)`, so it is listed as a module and has its own data bucket.

The names you can rely on are:

| Name | What it is |
| --- | --- |
| `EbonAPIActionBars_<bar>_<button>` | The button frames, for example `EbonAPIActionBars_1_1` (bar 1 to 10, button 1 to 12). |
| `EbonAPIActionBars_<bar>` | The frame of a bar, for example `EbonAPIActionBars_2`. |
| `CLICK EbonAPIActionBars_<bar>_<button>:LeftButton` | The key binding of a button. |

Example, in a macro or script, to click the first button of bar 1:

```lua
EbonAPIActionBars_1_1:Click("LeftButton")
```

## Saved data

`EbonAPIActionBarsDB` holds your bars. Each character has its own bars. The position of a bar is saved by Edit Mode, not by ActionBars.

## Try it

1. Turn ActionBars on and reload.
2. Enter Edit Mode and click **Add bar**.
3. Drag a spell from your spellbook onto the first button.
4. Set **Columns** to 4 and **Shown buttons** to 8, and see the bar become two rows of four.
5. Bind a key to **Action bar 1, button 1** in the **Key Bindings** window, and press it.

## See also

- [Modules for players](index.md) for turning modules on.
