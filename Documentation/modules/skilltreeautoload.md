# 🌳 SkillTreeAutoLoad

**Module of EbonAPI** (it has EbonAPI's version) · needs ProjectEbonhold · made for ProjectEbonhold 37

SkillTreeAutoLoad saves configurations of the Skill Tree and restores one in a click. Each save shows what it costs in every currency of the tree, and can be restored a little at a time, as your currencies allow. It also brings ready-made presets, a dense view of the tree, and codes to share saves.

## Getting started

1. Turn SkillTreeAutoLoad on in the EbonAPI window, page **Modules**, then reload the interface.
2. Open the Skill Tree. SkillTreeAutoLoad's panel sits beside it. It has two tabs: **Saves** and **Presets**.
3. Set the tree the way you want, then use the **+** button of the list (or **New save** in the **...** menu) and give the save a name.
4. Later, click **Activate** on a save: the tree takes its nodes. Then click the game's **Apply Changes** to confirm with the server.

## Saves and groups

The **...** menu of the panel creates a **New save** from the current tree, or a **New group** to sort them. The **...** menu of a save offers **Rename**, **Move to a group** (a second menu lists the groups), **Update from current tree**, **Export** and **Delete**; that of a group, **Rename group** and **Delete group** (its saves go back to **Uncategorized**). A save that would lose nodes on an update asks first. The menus and the name prompts are EbonAPI's.

## Presets

The **Presets** tab lists saves that come with SkillTreeAutoLoad, in groups: **Combat**, **Survival**, **Crafters and essences** and **Classes**. Examples are **Melee DPS**, **Caster DPS**, **Armor** and **Essences**. Presets are read-only. You activate them like any save, in full or progressive mode. A preset line shows the cost that remains.

Click a preset or a save to open it: the dense view moves to its nodes and marks them. To close it, click an empty spot of the tree. Once you move the tree yourself, the view stays where you put it.

## Share a save

Choose **Export** in the menu of a save. A window shows a code that starts with `STAL1:`. Click **Copy**, then press Ctrl+C. To bring a save in, use **Import a save...** (in the **...** menu, or in the settings), paste the code, and click **Import**. A code can hold up to 500 saves, 5000 nodes in a save and names of 255 characters.

An import that fails creates nothing, and says why. Examples:

- *this text is not a STAL code*: you did not paste the whole code. It must start with `STAL1:`.
- *the code is cut or altered*: part of it is missing. Copy it again in full.
- *this code was made by another version of the format*: ask for a code made with the same version.

## What a save costs

The tree is paid in several currencies: Soul Ashes, Soul Shards, Soul Essence and Artisan Soul. Each save shows its cost per currency, with the currency's icon and amount, computed the way ProjectEbonhold computes it, the infinite nodes included. Its line reads `Nodes: 12 - Cost: ...`, and its tooltip gives the progress in nodes and ranks, and what is missing. The gauge of a save counts ranks. A node whose class level is too high is refused with `class level too low`, and a class node whose predecessor is missing from the save with `a class node of the save is missing its predecessor in the series`.

## Activating

**Activate** puts the save's nodes into the tree through the game's own import, takes their cost from your currencies, then asks you to click **Apply Changes**. Each save has a mode:

- **Full mode** waits until the whole save can be activated at once.
- **Progressive mode** (**ON** on the save's line) activates as many nodes as possible now, the cheapest first, with a budget per currency. It goes on past a node it cannot pay, and the line tells what is missing for the next one. Activate again later to go further; green nodes in the tooltip are activated now, amber ones later.

**Activate** is refused, with a message in the game's error frame or on the save's line:

- in combat;
- while the Skill Tree is not ready, its data not yet received from the server: wait until it is fully drawn, then try again;
- when the game's import button is missing; the tooltip of **Activate** says why.

When the server refuses the change after **Apply Changes**, SkillTreeAutoLoad asks it for the tree again: your currencies come back to the server's amounts at once.

When something goes wrong, the message appears on the **Problems** page of the EbonAPI window, and says what to do. Example: *you cannot afford any node of "Armor" yet: balance 120 Soul Ashes, next node costs 300. Nothing was changed; earn more Soul Ashes first*. Another: *the save needs 900 but your balance is only 500 Soul Ashes, so ProjectEbonhold refused the import*. In both cases nothing changed in your tree.

### Automatic add

When **Automatic add** is on, SkillTreeAutoLoad places and applies for you, out of combat, the nodes of your class build that your souls allow. It does it each time your souls change. It is off by default.

## The dense view

When the Skill Tree window is open, SkillTreeAutoLoad shows the tree in its own dense view, with a minimap, an **Apply** button, a **Center of the tree** button and **Go to** buttons for each class. A tooltip on a node gives its rank, its cost, and its state: **Active**, **Available**, **Not enough points**, **Locked** or **State unknown**.

Two shapes stand out: the nodes you keep after a Prestige are octagons, and the infinite nodes are octagons with spikes.

**Full screen.** Use ProjectEbonhold's own button to enlarge the Skill Tree: the dense view, its bottom bar and the save panel follow.

**Your currencies.** The bottom bar shows four medallions: Soul Ashes, Soul Shards, Soul Essence and Artisan Soul. Each gives your balance on the server; the purchases waiting for **Apply** are not taken off yet. During an expedition, a green `+N` beside the Soul Ashes and the Soul Shards is what you earned since it began.

If the dense view fails, it switches itself off and the game's standard tree comes back, with the reason in the **Problems** page.

### Nodes SkillTreeAutoLoad leaves to you

- **Class constellation nodes** and **nodes with several choices** are bought through the game's own class tree. SkillTreeAutoLoad never plans them and ignores them in your saves, without a message.
- A node that **no longer exists in the tree** is ignored when activating, without changing the save. The tooltip shows it, and one notification per save says so at activation.

## The panel

With the **Azeroth** skin, when the panel is on the right, your saves and presets are round seals on a branch beside the tree:

- point at a seal to read its name and its progress;
- click it to open the panel on it, or right-click a save for its menu;
- turn the mouse wheel over the branch, or drag its bead, to see more seals;
- click the arrow button to open or close the panel.

The settings of the panel:

- **Panel side**: left or right of the tree.
- **Compact mode**: a narrower panel over the tree. When the screen has no room for the panel beside the tree, SkillTreeAutoLoad uses the compact layout by itself for that time, without changing your setting.
- **Frame the tree on hover**: hovering a save moves the view onto its nodes, without changing the zoom, then back where it was. The zoom and its mouse wheel are the game's own.
- **Detail at the bottom of the panel**: shows the detail of a save at the bottom of the panel instead of in its line.
- **Panel width**: 200, 240 or 280.
- **Automatic add**: see above.

These settings, with **New group** and **Import a save...**, are in the EbonAPI window, tab **SkillTreeAutoLoad** under **Addons**. SkillTreeAutoLoad has no slash command.

When a newer version is out, an **Update available** button appears in the panel. Click it to get the download link.

## Saved data

`EbonAPISkillTreeAutoLoadAccountDB` holds your saves and settings, shared by all your characters. `EbonAPISkillTreeAutoLoadDB`, per character, is where older versions kept their saves; it is read, then emptied once the saves are on the account.

Saves from the former standalone SkillTreeAutoLoad (variables `SkillTreeAutoLoadAccountDB` and `SkillTreeAutoLoadDB`) are taken over by EbonAPI, then the saves kept per character are moved to the account. Groups are matched by name, identical saves are merged, a save whose name is already taken is renamed, and ranks out of range are repaired (you get a message naming the save).

## Known limits

- A rank above 255 cannot travel through the game's import code, so the import is refused: *the save asks for rank 300 of "Node", which is above 255*. Infinite nodes are not affected: they are placed by clicks.
- In compact mode, the game centres the tree under the whole view, part of it under the panel.
- ProjectEbonhold 37 forgets the ranks waiting for **Apply Changes** when the server updates your currencies: SkillTreeAutoLoad puts them back. A later ProjectEbonhold that fixes this itself would count them twice; this will be checked at its next version.
- Some layouts depend on the screen and cannot be checked outside the game: the choice of the compact layout by resolution and scale, and the framing of the tree on hover.

## License

SkillTreeAutoLoad is licensed under the PolyForm Strict License 1.0.0: see [EbonAPI-SkilltreeAutoload/LICENSE.md](https://github.com/Siphelis/EbonAPI/blob/main/EbonAPI-SkilltreeAutoload/LICENSE.md).

## See also

- [Modules for players](index.md) for turning modules on.
