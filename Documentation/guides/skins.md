# 🎨 Skins

Change the whole look of the interface in one Lua file: colors, fonts, sizes, textures and sounds. The EbonAPI window, every window built with the Kit and ProjectEbonhold's Hero's Call Board follow it. The player picks the skin in the EbonAPI window, tab **EbonAPI**, box **Skin**.

## What it does

- A skin sets **skin parameters**. Each color, dimension, font, texture and sound has a named skin parameter; [Skin parameters](../reference/skin-parameters.md) is the complete catalog.
- A skin can start from another one, its **parent**, and change only what it wants.
- A skin can replace the **bricks** the interface is built from: the buttons, the tabs, the check boxes, the sliders.
- The player picks a skin under **Esc → EbonAPI**, tab **EbonAPI**, box **Skin**. The EbonAPI window, the pages of the addons, and every window built with the [Kit](kit.md) take its look.
- A skin can **dress ProjectEbonhold's Hero's Call Board**, the whole window, and give it back as it was. See [Dressing the Hero's Call Board](#dressing-the-heros-call-board).

One skin comes with EbonAPI: **Azeroth**, the default, inside EbonAPI itself. It looks like the game's own windows and leaves the Hero's Call Board as ProjectEbonhold draws it.

## Quick example

```lua title="Interface/AddOns/EbonAPI-Skin-Night/Night.lua"
EbonAPI:RegisterSkin("Night", {
  accent = 0x3FA7F5,
  palette = {
    heading = 0x3FA7F5,
    border = { 0x3FA7F5, 0.6 },
  },
  header = {
    height = 32,
    title = { align = "SIDE" },
  },
})
```

```text title="Interface/AddOns/EbonAPI-Skin-Night/EbonAPI-Skin-Night.toc"
## Interface: 30300
## Title: EbonAPI - Skin Night
## X-Part-Of: EbonAPI
## Dependencies: EbonAPI

Night.lua
```

A skin is its own addon: a folder with a `.toc` file that depends on `EbonAPI`, and the Lua file. Enable it, then open **Esc → EbonAPI**, tab **EbonAPI**, choose **Night** in the box **Skin** and press **Reload the interface**.

## How it works

### The skin file

Except Azeroth, a skin is its own addon, such as `Interface/AddOns/EbonAPI-Skin-Night`, with a `.toc` that has `## Dependencies: EbonAPI`, its Lua files and its media.

The file calls `EbonAPI:RegisterSkin(name, values)` once. The name is the one the player sees in the list; two skins cannot share it.

### Values

The table holds skin parameters, written as nested tables that follow their path. These two skins set the same skin parameter, `header.title.align`:

```lua
EbonAPI:RegisterSkin("A", { header = { title = { align = "SIDE" } } })
EbonAPI:RegisterSkin("B", { ["header.title.align"] = "SIDE" })
```

Two keys are not skin parameters: `parent` and `bricks`. Every other key is a skin parameter name, or the start of one.

Skin parameter names are in English and never translated. [Skin parameters](../reference/skin-parameters.md) lists the skin parameters, with the values each one accepts and its value in the default skin.

| Kind | Written as |
| --- | --- |
| color | `0xRRGGBB`, such as `0x3FA7F5`, from `0x000000` to `0xFFFFFF` |
| palette color | `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` with an alpha from 0 to 1 |
| number | a number between the bounds of the parameter; some take whole numbers only |
| choice | one of the words listed for the parameter, such as `"LEFT"` |
| true or false | `true` or `false` |
| palette name | the name of a palette color, such as `"heading"` |
| font role | `"small"`, `"normal"`, `"large"` or `"button"` |
| font | a font file, or `"game"` for the game's font |
| texture | a texture path, or `""` for none |
| sound | a sound file, a game sound name, or `""` for none |
| brick | the name of a brick, see [Bricks](#bricks) |
| list | a list of texts |
| text | any text |

**Media.** A font, texture or sound is used as written. Give the full path, such as `"Interface\\AddOns\\EbonAPI-Skin-Night\\Night.ttf"` or `"Interface\\Buttons\\WHITE8X8"`. A game sound is its name, which has no dot.

A skin with a value that does not fit is refused. Every problem is reported, nothing of the skin is registered, and `EbonAPI:RegisterSkin` returns `false`. The name stays free, so you can register the corrected table under the same name. The messages are listed in [Errors](../reference/errors.md#skins).

### Parents

`parent` names the skin to start from. Every skin parameter and every brick the skin does not set comes from its parent, then from the parent's parent, and at last from the default skin, Azeroth. Without `parent`, a skin starts from Azeroth.

The parent has to exist when the skin is applied. A parent that does not exist, or parents that lead back to each other, are reported and the default skin fills the gaps.

### What the player changes

Eight parameters belong to the player. The tab **EbonAPI** of the window has a control for each one:

| Parameter | Control |
| --- | --- |
| `background` | **Background**, under **Colors** |
| `accent` | **Accent**, under **Colors** |
| `scale` | **Interface scale**, under **Windows** |
| `opacity` | **Background opacity**, under **Windows** |
| `shadow` | **Shadow under windows**, under **Windows** |
| `corners` | **Corners**, under **Windows** |
| `tabs` | **Tabs**, under **Layout** |
| `locked` | **Lock positions**, under **Layout** |

A skin gives their starting values. When the player changes one, the player's value wins over the skin's. The **Defaults** button gives the skin's values back; the addons then apply their own values again. Your addon reads these values with `api:GetParameter`, see [Interface](interface.md#parameters).

The palette follows the background, the accent and the opacity:

| The player changes | Palette colors |
| --- | --- |
| `background` | the background colors take it: `bg`, `bgSoft`, `card`, `checkbox`, `headerBg`, `navBg`, `pageBg`, `footerBg`, `well`, `menuBg`; `text`, `muted` and `title` turn white or black, whichever reads better on it |
| `accent` | every other color takes the new accent, with the same brightness it had against the skin's accent, except `shadow`, `success`, `danger`, `caution`, `selectedText`, `frameFill`, `frameInk`, `readInk`, `readTitle`, `woodFill` and `panelFill`, which do not change; `buttonText` and `buttonDisabledText` take the grey of `contrast.light` |
| `opacity` | the background colors `bg`, `bgSoft`, `card`, `headerBg`, `navBg`, `pageBg`, `footerBg` and `menuBg` become more or less transparent |

The same rules apply to the values the skin itself sets. When your skin sets `background`, `accent` or `opacity` to something other than its parent does, the palette colors it inherits from that parent follow your values. A palette color your skin sets itself stays as written.

While `contrast.enforce` is `true`, EbonAPI lightens or darkens colors until they reach a contrast of `contrast.minimum` against what they are read on, 4.5 to 1 by default: `button` and `buttonHoverFill` against `buttonText`, `selected` against `selectedText`, and `menu` against black. Once the player changed the background or the accent, it does the same for `heading`, `buttonHover`, `checked`, `thumb`, `focus`, `success`, `danger` and `caution` against the background. After a change of background, `muted` becomes more opaque until it reads well.

### Bricks

The interface is built from bricks, one kind per **slot**. Each slot has a parameter that names the brick to use:

| Slot | Chosen by | Bricks that come with EbonAPI | Used by Azeroth |
| --- | --- | --- | --- |
| `close` | `header.close.brick` | `default`, `flat` | `native` |
| `section` | `nav.section.brick` | `default` | `default` |
| `tab` | `nav.tab.brick` | `fill`, `bar`, `text`, `list` | `native` |
| `reset` | `header.reset.brick` | `close` | `close` |
| `button` | `widgets.button.brick` | `default` | `native` |
| `execute` | `widgets.execute.brick` | `default` | `native` |
| `toggle` | `widgets.toggle.brick` | `box`, `switch` | `native` |
| `range` | `widgets.range.brick` | `default` | `native` |
| `select` | `widgets.select.brick` | `default` | `native` |
| `row` | `widgets.menu.brick` | `fill`, `list` | `native` |
| `color` | `widgets.color.brick` | `default` | `default` |
| `input` | `widgets.input.brick` | `default` | `native` |
| `heading` | `widgets.heading.brick` | `default` | `default` |
| `text` | `widgets.text.brick` | `default` | `default` |
| `group` | `widgets.group.brick` | `card`, `plain`, `line` | `card` |
| `scroll` | `widgets.scroll.brick` | `default` | `native` |
| `minimap` | `kit.minimap.brick` | `flat` | `native` |
| `card` | `board.card.brick` | `default` | `default` |
| `cardHeader` | `board.cardHeader.brick` | `default` | `default` |
| `picture` | `board.picture.brick` | `default` | `default` |
| `slot` | `board.slot.brick` | `default` | `default` |

The `native` bricks are Azeroth's own; a skin that starts from Azeroth can choose them by name. A skin also reaches the bricks of its parents by name. The `card`, `cardHeader`, `picture` and `slot` bricks draw the Hero's Call Board in the palette's colors.

Other slots belong to Kit elements: `synthesis` (`widgets.synthesis.brick`, Azeroth uses `slots`), `saves`, `stacked`, `choice`, `pill`, `tile`, `bare`, `counter`, `round`, `zoom`, `miniview`, `tipcard` and `map`, each chosen by `widgets.<slot>.brick` and each with a `default` brick. The `choice` element also has a **reached** look, for the steps the player already passed, under `widgets.choice.segment.reached.*` and `widgets.choice.chips.reached.*`. Their parameters are in [Skin parameters](../reference/skin-parameters.md).

#### Your own bricks

A skin adds bricks under `bricks`, by slot and by name, and chooses them with the slot's parameter:

```lua
EbonAPI:RegisterSkin("Glass", {
  widgets = { button = { brick = "glass" } },
  bricks = {
    button = {
      glass = function(parent, B)
        local button = B.baseButton(parent, function(self)
          local key = self.disabledState and "muted" or (self.hovered and "buttonHover" or "text")

          B.paint(self.label, "SetTextColor", key)
          B.labelFont(self, key)
        end)
        local fill = button:CreateTexture(nil, "BACKGROUND")

        fill:SetTexture(B.media("solid"))
        fill:SetAllPoints(button)
        B.paint(fill, "SetVertexColor", "card")
        button:Visual()

        return button
      end,
    },
  },
})
```

A brick is a function `(parent, B)` that builds a widget on `parent` and returns it. `B` holds the helpers below. The widget must have every method and field of its slot; EbonAPI sets the callbacks and the widget calls them when the player acts. A brick that raises an error, returns something that is not a widget, or returns a widget that misses a method or a field is reported, and the brick of the default skin takes its place. The same happens when a parameter names a brick that no skin provides. Each brick is reported once.

The `button` brick also draws the [secure](../reference/elements.md#secure) elements of the Kit. While it builds one, `B.baseButton` makes the button from the game's secure template, with the element's name, so a brick built on `B.baseButton` needs nothing more. A brick that makes its button another way is not used for them: they keep the flat look of the `default` brick, and stay secure.

| Slot | Methods | Fields | The widget calls |
| --- | --- | --- | --- |
| `button`, `execute` | `SetLabel(text)`, `SetSelected(state)`, `SetDisabledState(state)`, `TextWidth()`, `Fit(width)` | `label` | `self.onClick(self, mouseButton)` when clicked while not disabled. Optional: `SetTone(bg, border)`, which `B.baseButton` gives, keeps two palette names in `toneBg` and `toneBorder` (none clears them) for the visual to show while the button is idle, as the accept button of a dangerous dialog; a brick without it shows no tone |
| `tab` | the same, and `SetPadding(padding)` | `label` | `self.onClick(self, mouseButton)` |
| `close` | `SetLabel(text)`, `SetSelected(state)`, `SetDisabledState(state)`, `TextWidth()` | `label` | `self.onClick(self, mouseButton)`; it may also call `self.onShade(self)`, which rolls the window up |
| `row` | `SetLabel(text)`, `SetSelected(state)`, `SetDisabledState(state)`, `TextWidth()`, `SetTextKey(name)` | `label` | `self.onClick(self, mouseButton)` |
| `section` | `SetLabel(text)` | | |
| `toggle` | `SetLabel(text)`, `SetValue(value)`, `SetDisabledState(state)`, `TextWidth()` | | `self.onToggle(value)` after the player changes it. Optional: `SetTone(name)`, called once, colors the box with a palette name and marks it with a cross |
| `range` | `SetTitle(text)`, `SetRange(min, max, step, percent)`, `SetValue(value)`, `SetDisabledState(state)`, `SetFormat(fn)` | | `self.onCommit(value)` when the player sets a value |
| `select` | `SetTitle(text)`, `SetItems(items)`, `SetValue(key)`, `SetDisabledState(state)` | | `self.onPick(key)` |
| `color` | `SetLabel(text)`, `SetColor(r, g, b, a)`, `SetDisabledState(state)`, `TextWidth()` | | `self.onPick(r, g, b, a)` |
| `input` | `SetTitle(text)`, `SetLines(count)`, `SetValue(text)`, `SetDisabledState(state)` | | `self.onCommit(text)` when the player validates the text or leaves the field |
| `heading` | `SetLabel(text)` | | |
| `text` | `SetContent(text, width, size, color)` | | |
| `group` | `SetLabel(text)`, `SetInnerHeight(height)` | `box`, the frame that holds the content | |
| `scroll` | `SetMode(mode)`, `SetView(width, height)`, `SetContentHeight(height)`, `SetContentWidth(width)`, `Offset()`, `SetOffset(value)`, `HorizontalOffset()`, `SetHorizontalOffset(value)`, `Wheel(delta, horizontal)` | `child`, the scrolled frame; `bar`, `hbar`, the two bars | |
| `minimap` | | `icon` | |
| `card` | `Dress()`, `Undress()`, `SetState(hovered, selected)`, `SetBadge(kind)`, `SetRound(round)`, `SetInset(inset)` | | |
| `cardHeader` | `Dress()`, `Undress()`, `SetInset(inset)` | | |
| `picture` | `Dress()`, `Undress()` | | |
| `slot` | `Dress()`, `Undress()` | | |

What the methods mean:

- `TextWidth()` returns the width the widget needs for its text, in pixels. `Fit(width)` sets the width of a button; without a width, it uses `TextWidth()`. `SetPadding(padding)` sets the space between the edge of a tab and its label.
- `SetItems(items)` receives a list of tables, each with a `key`, the `text` to show, and `disabled = true` for a greyed one. `SetValue(key)` shows the text of the item that has this key, and `onPick(key)` gives back the key of the chosen one. `SetItems(items)` also refreshes the text shown for the current value, so `SetValue(key)` may come before `SetItems(items)`.
- `SetTextKey(name)` gives the label a palette color, or the usual one with `nil`.
- `SetRange(min, max, step, percent)` sets the bounds of a slider; with `percent` set, values show as percentages. `SetFormat(fn)` gives a function that turns a value into the text shown. The number field shows up to six decimals, without trailing zeros. `SetValue(value)` rounds the value to the step, counted from `min`, and keeps it between `min` and `max`; `SetRange` does the same to the value the widget holds. Neither calls `onCommit`. A value the player types is rounded and kept in the range before `onCommit` receives it, and a disabled range ignores what is typed. When the function given to `SetFormat` raises an error, `EbonAPI: range formatter failed: <error>` is reported once, and the value shows with the usual rules.
- `SetContent(text, width, size, color)` fills a `text` brick and returns its height. `size` is `"small"`, `"medium"` or `"large"`; `color` is a palette name.
- `SetMode(mode)` of a `scroll` brick takes `"VERTICAL"`, `"HORIZONTAL"` or `"BOTH"`, and raises `EbonAPI: the scroll brick expects VERTICAL, HORIZONTAL or BOTH, got <mode>` for anything else. `Wheel(delta, horizontal)` returns `true` when the widget used the mouse wheel. A scroll that is frozen passes the wheel to the scroll that holds it, and returns `true` when there is none.
- A `minimap` brick receives the minimap button itself instead of a parent, dresses it and returns it.
- The four bricks of the board receive a frame that already has its regions, draw on it and return a **look**, a table with the methods of the slot. A `card` brick receives a Button that carries `icon` (a texture), `title` and `sub` (two texts): a row of the Hero's Call Board or a [card](../reference/elements.md#card) of the Kit. A `cardHeader` brick receives a frame that carries `text` (a Button for the Kit's headers, a Frame for the board's own), a `slot` brick a Frame that carries `icon` and `count`, a `picture` brick a frame that covers the picture. `Dress()` lays out and styles the regions of the frame and shows what the brick drew; it runs once when the brick is built and again each time the board is dressed again. `Undress()` hides what the brick drew and lets go of the palette; EbonAPI itself gives the regions of ProjectEbonhold back as they were. `SetState(hovered, selected)` paints the card for the mouse and the selection, `SetBadge(kind)` shows the badge `take`, `daily`, `active`, `dailyActive` or `ready`, or none with `nil`, `SetRound(round)` shows the ring of a round icon, and `SetInset(inset)` stops the title, its line under it, or the line of a header, `inset` pixels from the right edge, where a check box can go.

#### Helpers

| Helper | Does |
| --- | --- |
| `B.build(slot, name, parent)` | builds a brick that comes with EbonAPI, to change its look and return it; raises `EbonAPI: Bricks.build: no built-in brick "<name>" for slot "<slot>"` for another name |
| `B.baseButton(parent, visual)` | a button that already has the methods and the `label` of the button slots and calls `onClick`; `visual(button)` runs at every change and reads `button.hovered`, `button.selectedState`, `button.disabledState` and `button.textKey`; `button:Visual()` runs it |
| `B.toggleRow(parent, build)` | a check box row with its label; `build(row)` creates the box and returns it with its width |
| `B.value(key)` | the value of a parameter for the skin in use |
| `B.media(name)` | the texture of `media.<name>`, such as `B.media("solid")` |
| `B.paint(region, method, name)` | calls `region:method(r, g, b, a)` with a palette color, and again each time the palette changes |
| `B.unpaint(region, method)` | stops following the palette |
| `B.font(text, role, outline?)` | sets the font of the text `text` from the font role `role`: `"small"`, `"normal"`, `"large"` or `"button"`; `outline` replaces the role's outline |
| `B.labelFont(button, name)` | the font of the button's label; with the outline `AUTO`, the label is outlined when its color is light |
| `B.unframe(frame)` | removes the border and background a brick put on a frame |
| `B.enterTip(widget)`, `B.hideTip()` | show and hide the tooltip EbonAPI gave the widget |
| `B.placeCard(row, inset)` | lays out the `icon`, `title` and `sub` of a card as the Hero's Call Board lays out its rows: the icon of `board.row.icon` pixels on the left, the two lines beside it, centered in the height of the row, up to `inset` pixels from the right edge |

### Dressing the Hero's Call Board

ProjectEbonhold's Hero's Call Board, the window `EbonholdCallboardFrame`, is built from the game's own art. A skin whose `board.dress` is `true` dresses the whole window; Azeroth's is `false`, and its look is the board's.

| Piece of the board | Dressed with |
| --- | --- |
| frame, portrait, title, cross | a backdrop of `board.frame`, with the window's decor and shadow; the portrait as `board.portrait` says; `board.title.*`; the `close` brick |
| band: item level, caches, resets; cache bar | `board.note.*`; `kit.progress.*` |
| scroll bar of the list | `widgets.scroll.*` |
| group headers, rows | the `cardHeader` and `card` bricks; `board.header.*`, `board.row.*`, placed again when the skin changes their heights or gap |
| color codes in the texts | the palette: `1eff00` becomes `success`, `6fa8ff` `active`, `ff4040` `danger`, `ffd100` `heading`, `888888` `muted`, `ffffff` `text` |
| detail: paper, picture and its frame, title, text, line under it | `board.panel.*`; the `picture` brick (or nothing with `board.art.frame = false`); `board.name.*`, `board.text.*`, the palette's `meta` |
| Objectives and Rewards: band, objectives, reward slots, gold | `board.strip.*`, `board.heading.*`; `board.text.*`, `board.objective.done`; the `slot` brick |
| Accept, Claim All, Close, the tabs under the window | the `button` brick and the `tab` brick laid over them, on a plate of `board.button.idle` or `board.tab.idle` that EbonAPI always puts under the brick, with ProjectEbonhold's text; the clicks and the tooltips stay ProjectEbonhold's |
| tooltips of the board | the skin's colors when `widgets.tooltip.skinned` is `true` |

How it works:

- EbonAPI never writes a function of ProjectEbonhold. It runs after `CallboardUI.Show`, `Refresh` and `RefreshTimers`, through `api:HookEbonhold`: ProjectEbonhold's own function runs first, the dress runs under `pcall`, and an error goes to the game's error display and the trace, never into the chat. An error of the dress never keeps the board from opening or refreshing.
- The window is dressed when it is built, at its first opening, and again after each refresh, since ProjectEbonhold writes its texts, colors and anchors again for each new board and each `QUEST_LOG_UPDATE`. The hover of a row is followed too.
- Every property of a region of ProjectEbonhold that the dress changes is remembered, and EbonAPI can give everything back as it was. The art of ProjectEbonhold is only faded out; what the skin draws are frames and regions of EbonAPI.
- Before it dresses, EbonAPI checks the pieces of the window it knows: their kinds and their textures. When one is missing or changed, after an update of ProjectEbonhold, nothing is dressed, what was dressed is given back, and the board stays ProjectEbonhold's for the session. With **Trace** on, kind `dress` shows `Hero's Call Board not dressed: the piece <piece> is not as known`.
- `EbonAPI:BoardDress()` and `api:BoardDress()` tell where the dress is: `"dressed"`; `"skin"` when the skin does not dress the board; `"cut", piece` when a piece was not as known (`"error"` after an error); `"waiting"` before the first opening; `"absent"` without the board of ProjectEbonhold; `"held"` while EbonAPI itself keeps the dress off.
- `CALLBOARD_UI_CREATED` fires once, when the window is built, and `CALLBOARD_UI_REFRESHED` after each refresh of ProjectEbonhold, once the dress is done, and again each time the dress is done or taken off without a refresh (a change of the palette), since it can move the rows and set the height of the list; both fire whether the skin dresses the board or not. An addon that adds its own parts to the window builds them on the first and places them again on the second.
- What an addon puts on the list, frames or elements of the Kit, is not taken for a row of ProjectEbonhold: only a button with the fields of a row and a frame with a text and a line are, and they must then be as known. See [Events](../reference/events.md#interface).
- `EbonAPI:BoardRowInset(row, inset)` and `api:BoardRowInset(row, inset)` keep room at the right of a row of the board's list for a part of an addon, such as a tick box: the row's title and the line under it stop `inset` pixels from its right edge, whether the board is dressed or not. ProjectEbonhold runs them to 12 pixels from the edge; a dressed row lays them out with its `card` brick. The anchors moved are remembered like the rest of the dress and given back with it. A row that ProjectEbonhold builds later, or one dressed again, starts from the board's own layout: call it again after each `CALLBOARD_UI_REFRESHED`. It returns `false` when `row` is not a row of the board's list or `inset` is not a number of 0 or more.
- `EbonAPI:BoardHeaderInset(header, inset)` and `api:BoardHeaderInset(header, inset)` keep the same room at the right of a group header of the board's list: the header's line stops `inset` pixels from its right edge, whether the board is dressed or not. ProjectEbonhold runs it to 4 pixels from the edge; a dressed header draws its line with its `cardHeader` brick, the line of ProjectEbonhold being faded out. The anchors moved are remembered like the rest of the dress and given back with it. A header that ProjectEbonhold builds later starts from the board's own layout: call it again after each `CALLBOARD_UI_REFRESHED`. It returns `false` when `header` is not a group header of the board's list, a `cardHeader` of the Kit included, or `inset` is not a number of 0 or more. A part placed on a header has the header's height to fit in: 20 pixels in ProjectEbonhold, `board.header.height` once dressed.
- `EbonAPI:BoardHeaderTone(header, r, g, b)` and `api:BoardHeaderTone(header, r, g, b)` colour the text of a group header of the board's list, whether the board is dressed or not, over the skin's colour; without `r, g, b` the header takes its own colour back. The colour is dropped as soon as ProjectEbonhold writes another text on the header: call it again after each `CALLBOARD_UI_REFRESHED`.

A skin that sets `board.dress` to `true` gets the board in its fonts, palette and bricks. The [Board](../reference/skin-parameters.md#board) parameters change the rest.


**Pinned group headers.** Under every skin, Azeroth included, and whether the board is dressed or not, EbonAPI keeps the group header of the board's list being read pinned at the top of the list, as a [stack](../reference/elements.md#stack) does: once a header scrolls past the top, a copy of it stays there while its rows scroll under it, cut `board.header.room` pixels under the header, and the next header pushes it up when it comes. The copy repeats the header's texts and line, under the skin's look; what an addon placed on the real header, such as AutoCallboard's tick box, moves onto the copy while it is pinned and comes back after, so it still works there, anchors included. The copy follows the real header at once when `api:BoardHeaderInset` moves its line or when a Kit `cardHeader` on the list refreshes; otherwise at the next refresh of the board. At rest, at the top of the list, nothing is pinned and nothing moves. To do so, the list of ProjectEbonhold is shown in a frame of EbonAPI that cuts it, while ProjectEbonhold's scroll keeps its bar, its wheel and its range over a frame of the list's height. A Kit `cardHeader` placed on the list by an addon pins like the board's own headers. When the list or its scroll is not as EbonAPI knows it, it is given back to ProjectEbonhold for the session; with **Trace** on, kind `pin` shows `Hero's Call Board list not pinned: ...`.

### The open group of the list

Since the board of 2026-10-13, ProjectEbonhold's group headers are buttons that fold their group on a click. EbonAPI keeps **one group open** in the list, under every skin, Azeroth included: a click on a closed header opens it and closes the others, a click on the open one closes everything. The rows slide over `board.header.fold` seconds, as the stacks of the Kit do, and a pinned header follows. By default the group open is the one ProjectEbonhold chose: the zone of the player (compared by `poiArea`, not by name), else the group of a contract taken, else the first. The choice is kept per tab, for the session. A refresh of the board during the slide ends it at once; with `board.header.fold` at 0 nothing slides.

```lua
local api = EbonAPI:NewAddon("MyAddon")

api:On("CALLBOARD_VOLET_CHANGED", function(key)
  -- key: the open header.key, or false when all are closed
end)

local key = api:BoardVoletActive()   -- the open group, false, or nil while the board decides
api:BoardVoletSet(false)             -- close everything
api:BoardVoletSet(nil)               -- give the choice back to the board
```

`api:BoardVoletActive()` returns the open key, `false` or `nil`. `api:BoardVoletSet(key)` takes a `header.key`, `false` or `nil`; anything else raises an error. A key that is no header of the board closes all its groups and stays active, which is how an addon shows a group of its own below the board's rows. When the list is not as EbonAPI knows it, the open group is cut for the session and ProjectEbonhold's folding is left alone, without a message in the chat.

### A tab of an addon on the board

`api:BoardTab(fields)` adds a tab of your addon after the board's own tabs, with ProjectEbonhold's look, and returns its page. While the tab is chosen, the page takes the place of the board's list and detail, which are hidden, and the board's tabs look not chosen; a click on one of the board's tabs gives the window back to ProjectEbonhold. ProjectEbonhold chooses its own tab again at each refresh: EbonAPI puts the page back after each refresh, before the dress, so the page stays shown through a new board, a `QUEST_LOG_UPDATE`, and when the window is closed and opened again, until the next reload. Nothing of ProjectEbonhold is written but the shown state of its list and its detail and the textures of its tabs, which it writes again itself.

```lua
api:On("CALLBOARD_UI_CREATED", function()
  local page = api:BoardTab({
    key = "MY_TAB",
    tipKey = "MY_TAB_TIP",
    onSelect = function(page) MyAddon.Draw(page) end,
  })

  if page then
    MyAddon.Build(page.list, page.detail)
  end
end)
```

| Field | Effect |
| --- | --- |
| `text`, `key` | the label of the tab: a text, a function that returns it (read again at each refresh of the board), or a key of your translations |
| `tip`, `tipKey` | the text of its tooltip, under the label: a text, a function that returns it, or a key of your translations |
| `onSelect` | `function(page)`, each time the tab is chosen, by the player or by `page:Select()` |
| `onLeave` | `function(page)`, when the page gives the window back: a tab of the board was clicked, or `page:Release()` |
| `full` | `true` for a page that covers the list, the detail and what is above them: draw on the page itself, it has no `page.list`, `page.bar` nor `page.detail` |

Any other field, or a field of another type, raises `EbonAPI: MyAddon: api:BoardTab does not know the field "x"` or `api:BoardTab field "text" does not take number`; anything but a table raises `api:BoardTab expects a table, got nil`. It returns `nil` while the window is not built (call it on `CALLBOARD_UI_CREATED`) or when its list, its detail or its tabs are not there.

| Page | Is |
| --- | --- |
| `page.tab` | the tab, a button named `EbonAPIBoardTab1`, `EbonAPIBoardTab2`... in the order the tabs were added |
| `page.list` | a frame where the board's list is, its scroll bar included |
| `page.bar` | a frame over the right 22 pixels of `page.list`, the column of the board's scroll bar, whose track the window's art draws under a skin that does not dress the board: keep your rows on its left, as the board's rows stay, and put your scroll bar in it |
| `page.detail` | a frame where the board's detail is, with the detail's look: the Dungeon Finder's paper and outlines of ProjectEbonhold under a skin that does not dress the board, `board.panel.*` under one that does |
| `page.edge` | with `full`: the frame at the right of the page, the board's weekly column. Anchor to it what must stay at the right edge of the window |
| `page:SetRail(on)` | with `full`: shows the board's weekly column at the right of the page, or hides it. The window takes the width it needs and its left edge stays in place; the board gets its own width back with the page |
| `page:Select()` | chooses the tab, as a click does |
| `page:IsSelected()` | `true` while the tab is chosen |
| `page:Release()` | takes the tab and its page away for good; the board gets its window back when the page was shown |

The tab is dressed like the board's tabs, with the `tab` brick on a plate of `board.tab.idle`, chosen when its page is shown; everything is given back with the dress. Your page draws on `onSelect` and on `CALLBOARD_UI_REFRESHED` while `page:IsSelected()`: the elements of the Kit, `card` and `cardHeader` above all, take the look of the board's rows.

### Choosing a skin

The player picks the skin under **Esc → EbonAPI**, tab **EbonAPI**, box **Skin**, for the whole account. The list shows the default skin first, then the others in alphabetical order. The new skin applies at the next reload of the interface: the page says `The skin "<name>" applies at the next interface reload.` and shows the **Reload the interface** button next to the list. When the chosen skin is no longer installed, the default skin applies. With **Trace** on, kind `skin` shows `skin <name> is not installed, Azeroth applies`, where `<name>` is the skin that was saved.

## API

| Method | Arguments | Returns | Raises when |
| --- | --- | --- | --- |
| `EbonAPI:RegisterSkin(name, values)` | skin name, table | `true`, or `false` when something in the table did not fit and the skin was refused | name not a non-empty string, values not a table, name already taken |
| `EbonAPI:BoardDress()`, `api:BoardDress()` | | `"dressed"`, `"skin"`, `"waiting"`, `"absent"`, `"held"`, or `"cut"` and the piece that was not as known | |
| `EbonAPI:BoardRowInset(row, inset)`, `api:BoardRowInset(row, inset)` | a row of the board's list, pixels | `true`, or `false` when `row` is not a row of the board's list or `inset` is not a number of 0 or more | |
| `EbonAPI:BoardHeaderInset(header, inset)`, `api:BoardHeaderInset(header, inset)` | a group header of the board's list, pixels | `true`, or `false` when `header` is not a group header of the board's list or `inset` is not a number of 0 or more | |
| `EbonAPI:BoardHeaderTone(header, r, g, b)`, `api:BoardHeaderTone(header, r, g, b)` | a group header of the board's list, a colour (each channel from 0 to 1), or no colour | `true`, or `false` when `header` is not a group header of the board's list or a channel is not a number from 0 to 1 | |
| `api:BoardTab(fields)` | `text` or `key`, `tip` or `tipKey`, `onSelect`, `onLeave` | the page of the new tab, or `nil` while the window is not built or misses its list, detail or tabs | fields not a table, an unknown field, a field of another type |

The parameters the player changes are read with `api:GetParameter`, see [Interface](interface.md#api).

## Events

| Event | Arguments | Sticky | When |
| --- | --- | --- | --- |
| `PARAMETER_CHANGED` | name, value | no | the player changed one of the eight parameters, or pressed **Defaults**; it is not sent when the skin changes. See [Interface](interface.md#api) |
| `CALLBOARD_UI_CREATED` | frame | yes | the window of the Hero's Call Board was built, at its first opening of the session |
| `CALLBOARD_UI_REFRESHED` | frame | no | ProjectEbonhold refreshed the window of the board, and the dress is done; also after the dress is done again or taken off without a refresh |

## Limits

| | Value |
| --- | --- |
| Skin parameters | see [Skin parameters](../reference/skin-parameters.md) |
| Palette colors | 41 |
| Brick slots | 34 |
| Parameters the player changes | 8 |
| Color | a whole number from `0x000000` to `0xFFFFFF`; the alpha of a palette color, from 0 to 1 |
| `contrast.minimum` | 1 to 21, 4.5 in Azeroth |
| Skins | one name each |

!!! tip "🎮 Try it"
    Open **Esc → EbonAPI**, tab **EbonAPI**. Choose **Night** in the box **Skin**, press **Reload the interface** and look at the EbonAPI window. Then change **Accent** under **Colors**: the window repaints at once, and the player's choice passes over your skin's. **Defaults** gives the skin's accent back.

## See also

- [Skin parameters](../reference/skin-parameters.md) for every parameter.
- [Errors](../reference/errors.md#skins) for what a skin can get wrong.
- [Interface](interface.md) for the eight parameters your own windows can read.
- [Kit](kit.md) for the windows that follow the skin.
