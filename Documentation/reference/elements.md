# Elements

The 64 kinds of the [Kit](../guides/kit.md), with the fields each one takes on top of the [fields every element takes](../guides/kit.md#fields-every-element-takes) (the click fields `onClick`, `menu` and `shortcut` are listed there apart: 15 kinds take `onClick` and `shortcut`, `button`, `secure`, `icon`, `slot`, `round`, `handle`, `card`, `cardHeader`, `echoTile`, `railDisc`, `emblem`, `tabs`, `itemCell`, `medal` and `picture`; the first 8 of them also take `menu`; `link` works on every kind), its callbacks and its methods. Create them with `container:Add(kind, fields)` or `api:Create(kind, parent, fields)`.

Sizes marked "the skin's" come from the player's skin; the value given is the one of the default skin. A **unit** is the skin's `page.unit`, 170 pixels by default.

The fields are checked when the element is created: a value of the wrong type, an unknown name (a `frame` that is not `flat`, `small` or `large`, a `color` that is not a palette name), a number out of range (`step` of 0 or less, `min` not below `max`, `columns` below 1) or a `name` already used by a live frame raises `EbonAPI: MyAddon: ...` at the line of your call. `onClick`, `menu` and `shortcut` on a kind that does not list them raise `element "text" does not handle onClick` (`menu` is also accepted on `list`, `tree` and `table`; `link` is accepted everywhere). `disabled` on a kind that cannot be greyed (`heading`, `text`, `status`, `bar`, `grid`, `group`, `panel`, `tabs`) raises `element "text" cannot be disabled`. A `hidden` or `disabled` function that returns `nil` means visible, enabled.

A callback field of an element is called with the element first; the callbacks and functions of an item or a row start with the item or the row, as their signatures show. An error it raises is reported to the game's error display without breaking the element. A field that accepts a function (such as `get`, `items` or `text`) calls it again at every refresh; see [Refreshing](../guides/kit.md#refreshing).

The examples on this page add their elements to `win`, a window created with `api:Window`. They show their texts through `key` and these translations:

```lua
api:Locale({
  enUS = {
    ROUTES = "Routes",
    BUILDS = "Builds",
    NO_ROUTE = "No route yet",
    ROUTE = "Route",
    ASHES = "Ashes",
    NEXT_RESET = "Next reset: %s",
    NO_ITEM = "Nothing to show",
    RESET_DONE = "Reset!",
    CLOSED = "Closed this week",
  },
  frFR = {
    ROUTES = "Routes",
    BUILDS = "Builds",
    NO_ROUTE = "Aucune route pour le moment",
    ROUTE = "Route",
    ASHES = "Cendres",
    NEXT_RESET = "Prochaine réinitialisation : %s",
    NO_ITEM = "Rien à afficher",
    RESET_DONE = "Réinitialisation terminée !",
    CLOSED = "Fermée cette semaine",
  },
})
```

| Family | Kinds |
| --- | --- |
| Actions | [button](#button), [secure](#secure), [icon](#icon), [shortcut](#shortcut) |
| Values | [toggle](#toggle), [range](#range), [select](#select), [color](#color), [input](#input) |
| Text | [heading](#heading), [text](#text), [status](#status), [timer](#timer) |
| Containers | [bar](#bar), [grid](#grid), [group](#group), [panel](#panel), [tabs](#tabs) |
| Collections | [list](#list), [tree](#tree), [table](#table) |
| Display | [progress](#progress), [chart](#chart), [arrow](#arrow), [model](#model) |
| Moving things | [slot](#slot), [handle](#handle) |
| Board | [card](#card), [cardHeader](#cardheader), [stack](#stack) |
| Pieces | [echoTile](#echotile), [affixTile](#affixtile), [affixSlot](#affixslot), [checkBox](#checkbox), [weightRow](#weightrow), [codeBox](#codebox), [buildCard](#buildcard), [buildRow](#buildrow), [railDisc](#raildisc) |

## Actions

### button

A button with a text. Its width follows the text unless you give `width`.

| Field | Effect |
| --- | --- |
| `minWidth` | the smallest width |
| `glyph` | the name of an icon from the EbonAPI icon sheet. When set, the button is square, shows only the icon, and has no text. |

The icon takes the color of your skin. An unknown icon name raises an error.

Names for `glyph`: `list`, `grid`, `gauge`, `import`, `sort`, `plus`, `close`, `check`, `play`, `half`, `lock`, `warn`, `cross`, `bolt`, `dots`, `left`, `right`, `star`, `starOn`, `share`, `bag`, `book`.

`share`: two arrows over a tray, for a button that opens import and export.

```lua
win:Add("button", { glyph = "plus", onClick = addEcho })
win:Add("button", { glyph = "import", tip = "Import", onClick = importBuild })
```

`onClick(element, mouseButton)` receives `"LeftButton"` or `"RightButton"`; with a `menu`, the right-click opens the menu instead.

### secure

A button that casts a spell, uses an item or runs a macro when the player clicks it with the left button. `onClick` is still called after a click; with a `menu`, the right-click opens the menu instead. It looks like a [button](#button): the skin's `button` brick draws both (see [Skins: Bricks](../guides/skins.md#bricks)).

| Field | Effect |
| --- | --- |
| `spell`, `item` or `macro` | the action: a spell name, an item name, or the text of a macro |
| `name` | a global name for the button, so that a macro can `/click` it: letters, digits or `_`; a name already held by a live frame or by a global of another addon raises an error |
| `preClick` | `function(element, mouseButton)`, called just before the action |
| `disabled` | greys the button and blocks the action |
| `minWidth` | the smallest width |

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetDisabledState(disabled)` | nothing | greys the button and blocks the action, or restores it; during combat the change waits for the end of the fight |
| `element:SetAction({ spell = ... })` | the element | another action, with `macro`, `spell` or `item` (strings); if the table holds several, the macro wins, then the spell, then the item; an empty macro counts as none; a table with none of them removes the action; during combat the change waits for the end of the fight |

`SetAction` with `nil` or anything but a table raises `EbonAPI: MyAddon: SetAction expects a table with macro, spell or item, got nil`. A secure element may be created without any action.

A secure element cannot be created during combat: the call raises `EbonAPI: MyAddon: a secure element cannot be created during combat`. See [Combat](../guides/kit.md#combat).

### icon

A square icon, with a count, a cooldown and a checked state. With `spell`, `item` or `macro`, it becomes a secure button like [secure](#secure), with the same `name` and `preClick` fields; it cannot be created during combat either.

| Field | Default | Effect |
| --- | --- | --- |
| `icon` | a question mark | a name from `Interface\Icons` or a texture path, or a function that returns it |
| `size` | the skin's, 32 | width and height |
| `count` | | a text or number in the lower right corner; `nil` clears it |
| `checked` | | `true` highlights the border, `false` removes the highlight; a function that returns `nil` removes it too |
| `cooldown` | | `{ start, duration }`, as `GetSpellCooldown` returns them; `{ 0, 0 }` hides it; a function that returns `nil` hides it too |
| `glow` | `false` | `true` shows the game's blue glow under the mouse instead of changing the border color: at once, then a fade when the mouse leaves; a checked icon keeps its border color |

A fixed `checked` or `cooldown` is read at the first refresh only; after that, `SetCheckedState` and `SetCooldown` decide. A function is read again at every refresh.

The border changes color when the mouse is over the icon, unless `glow` is set, and when it is checked.

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetCooldown(start, duration)` | the element | shows a cooldown; a `start` or a `duration` of 0 hides it |
| `element:SetCheckedState(state)` | the element | highlights the border or not |
| `element:SetDisabledState(disabled)` | nothing | greys the icon and makes it fainter |
| `element:SetAction(action)` | the element | another action, for a secure icon; same rules as [secure](#secure); on an icon without `macro`, `spell` or `item` it raises `element "icon" is not secure, give it macro, spell or item to accept SetAction` |

### shortcut

A button that lets the player choose the key of a [keyboard shortcut](../guides/kit.md#keyboard-shortcuts). Its text is the key, or `label: key` when you give `text` or `key`; it reads **None** while no key is chosen and **Press a key...** while it waits.

| Field | Effect |
| --- | --- |
| `target` | required: the id of the shortcut, the one given as `shortcut` to the element to click; without it the call raises `shortcut expects a target, the shortcut name of the element it binds, got nil` |
| `text`, `key` | a label before the key |
| `minWidth` | the smallest width |

A click waits for a key, a right-click removes the key, **Esc** cancels. The modifier keys **Shift**, **Ctrl** and **Alt** alone do not count: hold them while you press the key, and the shortcut is saved as, for example, `ALT-CTRL-K`. The tooltip reads "Click, then press the key to use. Right-click removes it."

## Values

Each value element reads its value from `get`, a function called at every refresh, or starts with `value`. It tells you about a change through `onChange`, only when the player changes it: changing the value from your code does not call `onChange`. `text` or `key` is its label.

### toggle

A check box with its label.

| Field | Effect |
| --- | --- |
| `get`, `value` | `true` or `false` |
| `onChange` | `function(element, value)` |
| `tone` | a palette name, such as `"danger"`: the box takes this color and is marked with a cross. Read when the element is created; it needs a skin whose `toggle` brick has `SetTone`, as Azeroth's |

### range

A slider with a number field.

| Field | Default | Effect |
| --- | --- | --- |
| `min`, `max` | `0`, `1` | the bounds |
| `step` | `1` when `max - min` is 10 or more, else `0.01` | the increment |
| `percent` | | `true` shows the value as a percentage |
| `format` | | `function(value)` returning the text shown; if it raises, the error is reported and the number is shown |
| `get`, `value` | `min` | the value |
| `onChange` | | `function(element, value)`, when the player releases the slider or types a number and presses **Enter** |
| `width` | one unit | |
| `inline` | | `true` puts the slider on one line: the `min` mark at the left end, the `max` mark at the right end, centred vertically; the title and the number field are hidden, and the slider takes the room between the marks |
| `height` | the bar's height, with `inline` | the height of the line when `inline` is `true` (`inline` is ignored otherwise) |
| `bubble` | | `function(value)` returning the text, then optionally the red, green and blue values (0 to 1) of its colour (the text colour by default); a bubble above the thumb shows while the player drags the slider and while the pointer is over the bar, and it replaces the element's description tooltip; if it raises, the error is reported once and no bubble is shown |

The value is rounded to `step` and kept between `min` and `max`. `onChange` is not called when the value did not change. A number typed in the field may use a comma, and a `%` sign is ignored; **Esc** puts the previous value back.

### select

A drop-down list.

| Field | Effect |
| --- | --- |
| `values` | a table `{ key = text }`, shown sorted by text (equal texts by key), or a list shown in its order, or a function that returns one of them. A list holds strings (each is the key and the text) or `{ value = ..., text = ... }` items; `textKey` can replace `text`, in the table form too; an item without text shows its key |
| `get`, `value` | the key chosen |
| `onChange` | `function(element, key)` |
| `width` | one unit by default |

### color

A color swatch with its label. A click opens the game's color picker.

| Field | Effect |
| --- | --- |
| `get`, `value` | a list of four numbers from 0 to 1: red, green, blue and opacity, such as `{ 1, 0.5, 0, 1 }`; a `get` that returns `false` is not replaced by `value` |
| `alpha` | `true` lets the player choose the opacity too; without it, the picker has no opacity slider |
| `onChange` | `function(element, r, g, b, a)` |

### input

A text field with a title.

| Field | Effect |
| --- | --- |
| `lines` | a number of lines above 1: the field becomes multi-line and scrolls |
| `get`, `value` | the text |
| `onChange` | `function(element, text)` |
| `onInput` | `function(element, text)`, with the whole text, each time the player changes it |
| `hint` | the grey text shown while the field is empty, or a function that returns it; it is looked up in the translations of your addon and shown as it is when there is none |
| `width` | one unit by default |

A one-line field calls `onChange` on **Enter**; **Esc** puts the previous text back. A multi-line field calls it when it loses the focus; **Enter** goes to the next line. `onChange` is not called when the text did not change.

### choice

A row of options, one button each: equal segments, a switch, or chips that wrap to the next line.

| Field | Effect |
| --- | --- |
| `shape` | `"segment"` (equal segments on one line), `"switch"` (the same, joined in one frame, with the selected option filled) or `"chips"` (chips that wrap); any other value raises an error |
| `items` | a list of `{ id, text, count?, reached? }`: `id` (a string or a number, unique in the list), `text` (a string), `count` (a number, shown after the text of a chip), `reached` (a boolean) |
| `value` | the `id` selected at first; an `id` that is not in `items` raises an error |
| `onChange` | `function(id)`, after the player picks an option |

An item with `reached = true` is an option already reached: it cannot be picked, it shows a check mark before its text, and it takes the skin's `reached` colours instead of the selected ones. A click on the selected option, or on a reached one, does nothing. `onChange` is not called for it.

A `reached` that is not a boolean raises `EbonAPI: MyAddon: choice item 2 reached expects a boolean, got yes`. The look of a reached option comes from the skin keys `widgets.choice.segment.reached.*` and `widgets.choice.chips.reached.*` (`frame`, `fill`, `border`, `text`).

## Text

### heading

A title line across the content, two units wide by default. It takes `text` or `key`.

### text

A paragraph.

| Field | Default | Effect |
| --- | --- | --- |
| `size` | `"small"` | `"small"`, `"medium"` or `"large"` |
| `color` | the text color | a palette name |
| `width` | two units | the text wraps at this width |

### status

A [text](#text) in the muted color, for a secondary line. Same fields.

### timer

A countdown. Its text shows the time left, rounded up to whole seconds, such as `1h 2m`, `3m 5s` or `45s`.

```lua
local reset = win:Add("timer", {
  key = "NEXT_RESET",
  onDone = function(element) api:Print(api:L().RESET_DONE) end,
})
reset:Start(90)
```

| Field | Default | Effect |
| --- | --- | --- |
| `text`, `key` | | a label: with `%s`, the time replaces it, otherwise it follows the label; `%%` shows one `%`, and any other `%` is shown as written |
| `size` | the skin's, `"small"` | as for [text](#text) |
| `color` | | a palette name |
| `width` | one unit | |
| `onDone` | | `function(element)`, when the time is up |

| Method | Returns | Effect |
| --- | --- | --- |
| `element:Start(seconds, onDone?)` | the element | starts the countdown, or restarts it; the text updates at once; `onDone(element)` runs once when it ends, before the `onDone` field; a `Start` without a function keeps the one of the previous `Start` until the countdown ends or is stopped |
| `element:Stop()` | the element | stops it and forgets the function given to `Start` |
| `element:Remaining()` | a number | the seconds left, `0` when stopped |

## Containers

A container has the methods `Add`, `Clear`, `Children`, `SetOrientation` and `Layout` of a window, and the fields `layout`, `spacing`, `columns` and `wrap`, read again at every layout. `SetOrientation(direction)` takes `VERTICAL`, `HORIZONTAL`, `GRID`, `FLOW` or `NONE`; anything else raises `SetOrientation expects VERTICAL, HORIZONTAL, GRID, FLOW or NONE, got x`. `Clear` also removes the shortcuts and stops the timers of the elements it removes; removed secure elements are hidden after combat. See [Windows](../guides/kit.md#windows) and [Layouts](../guides/kit.md#layouts). The `tabs` element is not itself a container: add elements to the pages that `AddTab` returns.

### bar

Elements side by side. Its size fits its content unless you give `width` or `height`.

| Field | Effect |
| --- | --- |
| `frame` | a frame around it: `"LARGE"`, `"SMALL"` or `"FLAT"`, in any case |
| `padding` | the margin inside the frame, the skin's by default (8 with a frame, 0 without) |
| `color`, `border` | palette names for the background and the border of the frame, `kit.bar.color` and `kit.bar.border` of the skin by default; any other name raises `EbonAPI: MyAddon: color expects a palette color, got <value> (known: ...)` or the same for `border` |

### grid

A [bar](#bar) that places its elements in rows of `columns`, 4 by default. Each column is as wide as its widest element. `columns` is a whole number, 1 or more.

### group

A titled box. Its title is `text` or `key`. It takes `scroll`, with `width` and `height` for the visible part; `height` also applies without scroll.

### panel

A box that the player folds and unfolds by clicking its title, which is `text` or `key`.

| Field | Default | Effect |
| --- | --- | --- |
| `expanded` | `true` | unfolded at first |
| `onToggle` | | `function(element, expanded)`, when the player or `SetExpanded` folds or unfolds it |
| `scroll` | `"NONE"` | see [Scrolling](../guides/kit.md#scrolling) |
| `height` | | the height, also without scroll |

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetExpanded(state)` | the element | folds or unfolds it; with the state it already has, it does nothing and `onToggle` is not called; during combat, if it holds a secure element, it waits for the end of the fight |

### tabs

A row of tabs, each with its own page. The element is as wide as its widest page and as high as the strip plus the page shown, unless you give `width` or `height`.

```lua
local tabs = win:Add("tabs", { onSelect = function(element, id) api:Debug("tab " .. id) end })
local routes = tabs:AddTab("routes", { key = "ROUTES" })

routes:Add("text", { key = "NO_ROUTE" })
tabs:AddTab("builds", { key = "BUILDS" })
```

| Method | Returns | Effect |
| --- | --- | --- |
| `element:AddTab(id, fields)` | the page, a container | adds a tab; `id` is a string or a number, and one already used raises `AddTab id "x" is already used`; `fields` takes `text` or `key` for its label (the id by default), `hidden` (`true`, `false` or a function), `disabled` (`true` or a function: its button is greyed and ignores clicks), `tip` (a text, or a function that returns it) or `tipKey` (a translation key) for the tooltip of its button, `marked` (`true` or a function: its button is lit even when the tab is not shown) and the fields of a container, `width` and `height` included |
| `element:Select(id)` | the element | shows that tab; an unknown id does nothing; during combat, if the tabs hold a secure element, it waits for the end of the fight |
| `element:Selected()` | the id | the id of the tab shown, `nil` without tabs |
| `element:StripHeight()` | the height | the height of the row of buttons, all its lines included |

`onSelect(element, id)` is called every time a tab is chosen, by the player or by `Select`, even when it is already shown. The first tab added is shown first. A tab with `hidden` shows neither its button nor its page, and `Select` cannot choose it; `hidden` is read again at every `AddTab`, `Select` and refresh. With `wrap = true` and a numeric `width`, buttons that do not fit on one line go onto the next line and the pages start under the whole strip; without `wrap`, the buttons stay on a single line.

With `manual = true`, the tabs show no page: a click on a tab calls `onClick(element, id)` and selects nothing, and a button is lit only while its `marked` is true. Use it for a row of buttons that looks like tabs.

## Collections

### list

Rows that the player selects, checks, drags, or right-clicks. Two units wide and 200 pixels high by default; it scrolls.

```lua
win:Add("list", {
  emptyKey = "NO_ITEM",
  items = {
    { text = "Frostfire", checked = true },
    { text = "Ashfall", checked = false, tip = api:L().CLOSED },
  },
  onSelect = function(element, item) api:Print(item.text) end,
  onCheck = function(element, item, checked) api:Print(item.text, checked) end,
})
```

| Field | Effect |
| --- | --- |
| `items` | the list of items, or a function that returns it; a list is read at the first refresh only, a function at every refresh |
| `rowHeight` | the height of a row, the skin's by default (20); it wins over `size` |
| `size` | `"small"`, `"medium"` or `"large"`, in any case: the height and the font of the rows, from `kit.rows.medium.*` and `kit.rows.large.*` of the skin (24 pixels in the normal font, 30 in the large one, in the default skin); `"small"` is the default look; anything else raises `EbonAPI: MyAddon: size expects small, medium or large, got <value>` |
| `frame` | `"LARGE"`, `"SMALL"` or `"FLAT"`, in any case: the list sits on the skin's collection background (`kit.collection.color` and `.border`), its rows inside a margin of `kit.collection.padding` (4), counted in the height that `maxRows` gives; anything else raises `EbonAPI: MyAddon: frame expects flat, small or large, got <value>` |
| `maxRows` | a whole number of at least 1: the list is as tall as its visible rows, up to `maxRows` rows, then it scrolls; `height` is ignored; a tree that opens or closes a branch changes its height and its container is laid out again; anything else raises `EbonAPI: MyAddon: maxRows expects a number, got <value>` or `EbonAPI: MyAddon: maxRows expects a whole number of at least 1, got <value>` |
| `empty`, `emptyKey` | the text shown when there is no item; `emptyKey` is a key of your translations |
| `menu` | the menu of a right-click on an item: a list, or `function(item)` that returns one; an error in the function is reported and the click goes on as a normal click; a disabled item has no menu |
| `drag` | `function(item)` returning what the item carries when dragged; `nil` or `false` means it cannot be dragged; if it raises, the error is reported and only that item cannot be dragged |
| `onSelect` | `function(element, item, mouseButton)`, after a click on an item that is not disabled; not called when the right-click opened a menu |
| `onCheck` | `function(element, item, checked)` |
| `onDrop` | see [Drag and drop](../guides/kit.md#drag-and-drop) |
| `width`, `height` | two units by 200 pixels by default |

| Item field | Effect |
| --- | --- |
| `text`, `key` | the label |
| `color` | a palette name for the label, or a color of the game, `{ r = 1, g = 0.82, b = 0 }` (0 to 1), for the label and the prefix; the selected and the disabled rows keep the skin's colors; any other name raises `EbonAPI: MyAddon: list item color "x" is not a palette color (known: ...)`, and a table that is not a color raises `EbonAPI: MyAddon: list item color is not a palette color or an { r, g, b } color (r, g and b are numbers from 0 to 1)`, at creation and in `SetItems` or `SetNodes`, before anything is stored |
| `prefix` | a short text or a number before the label, after the check box; the prefixes of all the rows share one column, as wide as the widest of them, measured; a row without prefix keeps its label where it was; a prefix of another type raises `EbonAPI: MyAddon: list item prefix expects a text or a number, got <value>` |
| `suffix` | a text or a number at the right end of the row, the label stops before it; another type raises `EbonAPI: MyAddon: list item suffix expects a text or a number, got <type>` |
| `suffixColor` | a palette name or an `{ r, g, b }` color (0 to 1) for the suffix, `muted` by default; anything else raises `EbonAPI: MyAddon: list item suffixColor expects a palette color or { r, g, b } from 0 to 1, got <value>` |
| `tag` | a short text or a number in a pill at the right end of the row, such as a count or a state; the suffix moves to its left and the label stops before both; another type raises `EbonAPI: MyAddon: list item tag expects a text or a number, got <value>` |
| `tagColor` | a palette name for the pill, `kit.tag.color` of the skin by default; its text takes `kit.tag.text`; any other name raises `EbonAPI: MyAddon: list item tagColor "x" is not a palette color (known: ...)` |
| `checked` | `true` or `false` shows a check box before the label; the list writes the new value back into the item |
| `disabled` | `true` greys the item and ignores its clicks |
| `tip` | the tooltip text of the row |
| `menu` | the menu of a right-click on this item, instead of the list's |
| `drag` | what this item carries when dragged, instead of the list's |
| `onClick` | `function(item, mouseButton)`, called before `onSelect` |
| `onCheck` | `function(item, checked)`, called before the list's `onCheck` |

The list keeps the selection while the same item table is still in the list. When you give new items, a selected item that is gone is replaced by the first new item that shows the same line (the same key text, else the same text), or nothing is selected. The list writes nothing into your item tables except `checked`, so the same tables can feed a list and a tree.

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetItems(items)` | the element | new items; `nil` empties the list; a refresh does not undo them |
| `element:Selected()` | the item | the item selected, your own table, or `nil` |
| `element:Select(item)` | the element | selects an item (`nil` clears the selection); does not call `onSelect` |

### tree

A [list](#list) whose items hold other items. Same fields, same methods; its items also take:

| Item field | Effect |
| --- | --- |
| `children` | the list of items under this one |
| `expanded` | `true` shows them at first; the tree keeps the state itself and does not write it into the item |

A click on an item that has children opens or closes it, and selects it. With no menu, a right-click does the same as a left-click. `element:SetNodes(items)` gives new items, like `SetItems`.

### table

Rows under column headers. A click on a header sorts the rows; a second click reverses the order. Three units wide and 200 pixels high by default; it scrolls.

```lua
win:Add("table", {
  columns = {
    { id = "name", key = "ROUTE" },
    { id = "ashes", key = "ASHES", width = 60, align = "RIGHT" },
  },
  rows = {
    { name = "Frostfire", ashes = 1200 },
    { name = "Ashfall", ashes = 850 },
  },
  onSelect = function(element, row) api:Print(row.name) end,
})
```

| Field | Effect |
| --- | --- |
| `columns` | the list of columns, set when the table is created: `id`, `text` or `key` for the header (the id by default), `width`, `align` (`"LEFT"`, `"CENTER"`, `"RIGHT"`), `sort = false` to keep a column from sorting, `format` (`function(value, row)` that returns the text to show; the column still sorts by the value itself; an error in it is reported and the value is shown as it is) |
| `rows` | the list of rows, or a function that returns it; a list is read at the first refresh only, a function at every refresh; each row holds one value per column `id` |
| `menu` | the menu of a right-click on a row: a list, or `function(row)` that returns one; an error in it is reported and the click goes on as a normal click |
| `onSelect` | `function(element, row, mouseButton)` |
| `width`, `height` | three units by 200 pixels by default |

A row may also hold `tip` (the tooltip text, titled with the first cell), `menu` (instead of the table's) and `onClick(row, mouseButton)`, called before `onSelect`. Columns without `width` share the room left, at least 20 pixels each. Values that can be read as numbers come first and sort as numbers; the others follow, as text without regard to case; equal rows keep the order of `rows`, in both directions. When you give new rows, the selected row is replaced by the first new row with the same text in every column, or nothing is selected. A right-click on a row that has a menu opens the menu and does not select the row.

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetRows(rows)` | the element | new rows; `nil` empties the table |
| `element:SortBy(id)` | the element | sorts by a column; the same id again reverses the order |
| `element:Sorted()` | a list | a copy of the rows in the order shown |
| `element:Selected()` | the row | the row selected, your own table, or `nil` |

## Display

### progress

A bar that fills from left to right, with its text in the middle. One unit wide and 14 pixels high by default.

| Field | Default | Effect |
| --- | --- | --- |
| `value`, `max` | `0`, `1` | the amount, or functions that return it; a number is read at the first refresh only, a function at every refresh |
| `color` | the skin's | a palette name for the fill |
| `text`, `key` | | the text in the middle |
| `width`, `height` | | the size |

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetValue(value, max?)` | the element | sets the amount; an invalid `max` keeps the previous maximum; an invalid `value` gives 0 |

The fill is the share `value / max`, kept between empty and full.

### chart

Bars from left to right, scaled to the largest value. Two units wide and 60 pixels high by default.

| Field | Effect |
| --- | --- |
| `values` | a list of numbers, or a function that returns it; a list is read at the first refresh only, a function at every refresh |
| `color` | a palette name for the bars |
| `gap` | the space between two bars, in pixels |
| `width`, `height` | the size |

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetValues(values)` | the element | draws new values; `nil` draws none |

### arrow

An arrow that points to a place on the map, or in a fixed direction, with a text under it.

| Field | Default | Effect |
| --- | --- | --- |
| `size` | the skin's, 48 | width and height |
| `color` | `"heading"` | a palette name |
| `text`, `key` | | the text under the arrow |

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetTarget(x, y)` | the element | points to a position on the current map, from 0 to 1 as `GetPlayerMapPosition` gives it; follows the player as they move and turn |
| `element:SetAngle(radians)` | the element | points in a fixed direction; `0` is the arrow as drawn |
| `element:ClearTarget()` | the element | hides the arrow |

The arrow is hidden at creation and while it has no target, after `SetTarget(nil)` or `ClearTarget`; `SetTarget` with a target, or `SetAngle`, shows it. With `SetTarget`, the arrow hides while the player's position on the map is unknown.

### model

A 3D model that the player turns by dragging and zooms with the mouse wheel; the skin sets the turning speed and the zoom limits. Dragging stops when the player releases the mouse button, even outside the model.

| Field | Default | Effect |
| --- | --- | --- |
| `unit` | | a unit, such as `"player"` or `"target"`, or a function that returns it |
| `creature` | | a creature id, or a function that returns it |
| `model` | | a model file, or a function that returns it |
| `dress` | | `true` gives a model that can wear items, like the dressing room |
| `width`, `height` | the skin's, 160 by 220 | |

## Moving things

### slot

A row with an optional icon that can be dragged and that receives what is dropped on it. One unit wide and 24 pixels high by default.

| Field | Effect |
| --- | --- |
| `text`, `key` | the label |
| `icon` | an icon before the text: a name from `Interface\Icons` or a texture path, or a function that returns it; it appears at the first refresh where it is not `nil` |
| `drag` | what the slot carries when dragged, or a function that returns it; `nil` or `false` means it cannot be dragged |
| `onDrop` | `function(element, payload, source, item)` when another element of your addon is dropped on it; the same four arguments when the player drops a spell or an item carried on the cursor, with `payload` the `{ kind, id, detail }` of the cursor and `source` and `item` `nil`; see [Drag and drop](../guides/kit.md#drag-and-drop) |
| `width`, `height` | the size |

### handle

A round grip. Dragging it with the left button moves the window that holds it, unless the window's `move` is `"NONE"`. The player's **Lock positions** still applies, and a window that holds a secure element does not move during combat.

| Field | Default | Effect |
| --- | --- | --- |
| `size` | the skin's, 12 | width and height |

## Board

The rows and the group headers of ProjectEbonhold's Hero's Call Board, as the Kit builds them. They are drawn by the skin's `card` and `cardHeader` bricks, the very bricks that dress the board's own rows (see [Dressing the Hero's Call Board](../guides/skins.md#dressing-the-heros-call-board)): under Azeroth they have the board's art, under a skin that dresses the board they look like its dressed rows. Their sizes are the skin's `board.row.*` and `board.header.*`.

```lua
api:Create("card", EbonholdCallboardFrame.content, {
  width = 292,
  icon = "Interface\\LFGFrame\\LFGICON-KALIMDOR",
  round = true,
  badge = "daily",
  title = "Bounty: Razormane Battleguard",
  sub = "Daily 0/4",
  checked = false,
  onCheck = function(element, checked) api:Debug("take", checked) end,
  menu = { { key = "ROUTE", onClick = function() end } },
})
```

### card

A row of the board: an icon, round or square, with a state badge, a title, a line under it, and an optional check box on the right. Two units wide and the skin's `board.row.height` high, 46 pixels by default. The title and the line under it stop before the check box. The check box is never taller than the card: a skin's box taller than it is made smaller, keeping its proportions. It hands the mouse back to the card, so the card keeps its hover while the mouse is on the box.

| Field | Default | Effect |
| --- | --- | --- |
| `icon` | a question mark | a name from `Interface\Icons` or a texture path, or a function that returns it |
| `round` | | `true` draws the icon round, like the portraits of the board, in the ring of the brick; otherwise square and trimmed |
| `badge` | | `"take"`, `"daily"`, `"active"`, `"dailyActive"` or `"ready"`, the badges of the board (! to take, blue when daily, ? in progress, a check ready to claim), or a function that returns one; `nil` shows none. Any other text raises `EbonAPI: MyAddon: badge expects take, daily, active, dailyActive or ready, got x` |
| `title` | the text of `text` or `key` | the title, or a function that returns it; it is also the title of the tooltip |
| `sub` | | the line under the title, or a function that returns it; it may hold color codes |
| `checked` | | `true` or `false` shows the check box, checked or not, or a function that returns it; a fixed value is read at the first refresh only |
| `selected` | | `true` draws the card selected, or a function that returns it; a fixed value is read at the first refresh only |
| `onCheck` | | `function(element, checked)` after the player clicks the check box |
| `drag` | | what the card carries when dragged with the left button, or a function that returns it; `nil` or `false` means it cannot be dragged, and so does a disabled card; see [Drag and drop](../guides/kit.md#drag-and-drop) |
| `onDrop` | | `function(element, payload, source, item)` when another element of your addon is dropped on the card |
| `width`, `height` | | the size |

`onClick(element, mouseButton)` receives `"LeftButton"` or `"RightButton"`; with a `menu`, the right-click opens the menu instead. A disabled card is fainter and ignores its clicks.

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetSelected(selected)` | the element | draws the card selected or not |
| `element:SetChecked(checked)` | the element | checks the box or not, without calling `onCheck` |
| `element:SetDisabledState(disabled)` | nothing | greys the card and its check box |

### cardHeader

A group header of the board's list: its text and a line after it, with an optional check box on the right and an optional count on the left of the box; the line stops 4 pixels before them. Two units wide and the skin's `board.header.height` high, 20 pixels by default. The check box is never taller than the header: Azeroth's box of 26 pixels is made 20 pixels high, keeping its proportions.

| Field | Effect |
| --- | --- |
| `text`, `key` | the text |
| `checked` | `true` or `false` shows the check box, or a function that returns it; a fixed value is read at the first refresh only |
| `count` | a short text or a number shown in the muted color on the left of the check box, such as `3/12`, or a function that returns it, read at every refresh; `nil` or `""` shows none |
| `onCheck` | `function(element, checked)` after the player clicks the check box |
| `drag` | what the header carries when dragged with the left button, or a function that returns it; `nil` or `false` means it cannot be dragged; see [Drag and drop](../guides/kit.md#drag-and-drop) |
| `onDrop` | `function(element, payload, source, item)` when another element of your addon is dropped on the header. With `drag` or `onDrop`, the header takes the mouse |
| `open` | `true` or `false` shows the chevron of a fold before the text, turned down when open and right when closed, or a function that returns it, read at every refresh; `nil` shows none. The chevron is the `media.chevron` of the trees, `nav.tree.chevron` pixels wide, in the color of the header's text |
| `onClick` | `function(element, mouseButton)` on a click, `"LeftButton"` or `"RightButton"`; with a `menu`, the right-click opens the menu instead. A click that ends a drag of the header does not count |
| `menu` | the menu of a right-click, as for a [button](#button) |
| `width`, `height` | the size |

The header is a Button. It takes the mouse when it has `drag`, `onDrop`, `onClick` or `menu`. A header with `open` does not fold anything by itself: your `onClick` changes what you show, a [stack](#stack) for instance.

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetChecked(checked)` | the element | checks the box or not, without calling `onCheck` |
| `element:SetDisabledState(disabled)` | nothing | greys the check box |

### stack

A list that stacks cards and headers one under the other, as the board stacks its rows, scrolls, and keeps the header of the group being read pinned at the top, like `position: sticky` in CSS. You hand it items in their order; it builds an element for each one with the function of its kind, places it, and reuses it at the next `SetItems`.

```lua
local stack = api:Create("stack", page.list, {
  kinds = {
    header = function(parent) return api:Create("cardHeader", parent, { text = function(e) return e.label end }) end,
    card = function(parent) return api:Create("card", parent, { title = function(e) return e.label end }) end,
  },
  fill = function(element, item) element.label = item.label end,
})
stack:SetPoint("TOPLEFT", page.list, "TOPLEFT", 0, 0)
stack:SetPoint("BOTTOMRIGHT", page.list, "BOTTOMRIGHT", 0, 0)
stack:SetView(290, 440)
stack:SetItems({
  { key = "daily", kind = "header", header = true, label = "Daily" },
  { key = 7001, kind = "card", label = "Bounty: Razormane Battleguard" },
})
```

| Field | Default | Effect |
| --- | --- | --- |
| `kinds` | required | the kinds of items, each a `function(parent)` that builds an element of the Kit, or any frame with a `Refresh` method, on `parent` |
| `fill` | | `function(element, item)` before the element is refreshed: give it what it shows from the item |
| `finish` | | `function(element, item)` after the element is refreshed |
| `pin` | `true` | `false` never pins a header |
| `spacing` | `board.row.gap` | pixels between two elements |
| `width`, `height` | | the size of the stack; the view is given by `SetView` |

An item is a table with a `key`, unique in the list, and a `kind` of `kinds`; `header = true` makes it a header that pins; every other field is yours and reaches `fill`. A stack without `kinds`, or with a `kinds` that is not a table of functions, raises `EbonAPI: MyAddon: stack expects kinds, a table of functions that build an element`; an item without a key or a kind raises `EbonAPI: MyAddon: SetItems: item 3 needs a key and a kind`, two items with the same key `EbonAPI: MyAddon: SetItems: item 4 has the key of item 2`, and an item of a kind not in `kinds`, `EbonAPI: MyAddon: stack item kind "x" is not in kinds`. A refused `SetItems` changes nothing.

**Pinned headers.** Once a header reaches the top of the view, it stays there while its group scrolls under it; when the next header comes up to it, the next one pushes it up and takes its place. What scrolls under the pinned header is cut `board.header.room` pixels under it, 8 by default, so the header keeps its own look, transparent, under every skin: no band of color is laid under it. That room opens as the header starts to pin, one pixel per pixel scrolled, so nothing jumps. The pinned header is a copy, built with the function of its kind and filled with the same item, so its clicks, its check box, its tooltip, its drag and its drop do what the real one does; the real one is the one that scrolled away above the view. While the next header pushes, a second copy stands in its place and the real one is faded out. Before the first header, nothing is pinned. The bar of the scroll and its wheel stay those of the skin's `scroll` brick, over the whole height of the stack.

**Folding.** `SetItems(items, { animate = true })` moves from what was shown to the new items in `board.header.fold` seconds, 0.3 by default, fast at first and slower at the end: the elements kept slide to their new place, the ones gone leave at once, the new ones appear at the end. That is how a group folds: hand the items without the cards of the group closed. A stack that is hidden, or a `board.header.fold` of 0, places everything at once. A `SetItems` without `animate` while a fold moves, with the same keys in the same order and the same heights, only refreshes what the elements show and lets the fold end; any other `SetItems` ends the fold at once first. `offset` names the place to scroll to, in pixels from the top of the stack, or a `function(stack)` that returns it once the new items are placed, with `stack:LayoutTop(key)`; the scroll moves there with the rest.

| Method | Returns | Effect |
| --- | --- | --- |
| `stack:SetItems(items, options)` | the stack | shows the items; `options.animate`, `options.offset`, and `options.tail`, pixels of room the scroll keeps under the items for a mark of your own, such as a note under the last card |
| `stack:SetView(width, height)` | the stack | the size of the view, without the room of the bar; the elements take `width` |
| `stack:Elements()` | a table | the elements shown, in their order, without the copies |
| `stack:Element(key)` | an element or `nil` | the element of an item |
| `stack:LayoutTop(key)` | a number or `nil` | the place of an item in the stack once placed, in pixels from its top |
| `stack:TopOf(element)` | a number | the place of an element, or of a pinned copy where it stands, in pixels from the top of the stack |
| `stack:BottomOf(element)` | a number | where its bottom is; for the copy pinned at the top, the line of the cut under it, the first place that shows |
| `stack:Pinned(index)` | a frame and its header, or `nil` | the copy pinned at the top (`1`) or the one pushing it (`2`) |
| `stack:PinState()` | a table or `nil` | `index`, `key`, `push`, `top`, `offset`, `coming`: the header pinned, how far it is pushed, the height of the cut |
| `stack:Offset()`, `stack:SetOffset(value)` | a number, the stack | where it is scrolled |
| `stack:ContentHeight()` | a number | the height of the items |
| `stack:Animating()`, `stack:Finish()` | a boolean, the stack | whether a fold moves, and ends it at once |

`stack.child` is the frame the elements sit on, to draw your own marks among them, such as the line of a drop.

## Pieces

Ready-made pieces for the build and echo windows of an addon: tiles, rows and cards that draw the same way under every skin. They take the same creation and refresh rules as the other kinds of this page.

### echoTile

A square tile for one echo: its icon, its name under it, a ring in the color of its quality, a padlock and a mark for the locked and marked echoes, and a stack count. 60 by 70 pixels.

| Field | Default | Effect |
| --- | --- | --- |
| `state` | `normal` | `normal`, `dim` (faded) or `missing` (red fill and border); another text raises an error |
| `icon` | a question mark | a texture path |
| `name` | | the name under the icon |
| `quality` | | a number from 0 to 6, the color of the ring by rarity: grey, white, green, blue, purple, orange, gold |
| `locked` | `false` | `true` shows a padlock |
| `marked` | `false` | `true` shows a mark; `markKind` chooses it: `"bag"` for a bag, anything else a book |
| `stacks` | | a number shown in the lower left corner; `0` or nothing hides it |
| `tip`, `tipTitle` | | the text and the title of the tooltip; the title defaults to `name` |
| `onClick` | | `function(element, mouseButton)` |
| `onEnter`, `onLeave` | | `function(element)` when the mouse comes over the tile and when it leaves |

The data fields can be given at creation or later with `SetData`.

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetData(data)` | the element | sets the fields given in `data`, keeps the others, and lays the tile out again |
| `element:GetData()` | a table | the data of the tile |
| `element:SetState(state)` | the element | `normal`, `dim` or `missing`; another text raises an error |
| `element:GetState()` | a text | the current state |

```lua
local tile = win:Add("echoTile", { name = "Example echo", quality = 4, locked = true, onClick = function(element, mouseButton) end })
tile:SetData({ icon = "Interface\\Icons\\INV_Misc_Gem_01", marked = true, markKind = "bag", stacks = 3 })
tile:SetState("dim")
```

### affixTile

A round tile for one affix: a ring in the color of its category, its rank as a Roman numeral from I to V, and its name under it. An affix is learned when it has a valid rank; otherwise the tile is faded. Two marks can show at the same time, whatever the rank: a green check in the upper left corner for an affix carried by an equipped item, and a gold square in the upper right corner for one carried in the bags. 62 by 78 pixels.

| Field | Default | Effect |
| --- | --- | --- |
| `category` | neutral grey | `offensive`, `defensive`, `resource`, `utility` or `mobility`, in any case; another text gives the neutral grey |
| `rank` | | the highest learned rank, from 1 to 5; without it the affix is not learned |
| `equipped` | `false` | `true` shows the green check |
| `bagged` | `false` | `true` shows the gold square |
| `state` | | the former single parameter, still accepted: `equipped`, `learned`, `bag` (or `bagged`) or `unlearned`; it is ignored for `equipped` and `bagged` when those are given |
| `text`, `label` | | the name shown; `text` is taken first |

| Method | Effect |
| --- | --- |
| `element:SetCarried(equipped, bagged)` | sets the two marks |
| `element:SetRank(rank)` | sets the rank, from 1 to 5, or `nil` for none |
| `element:SetCategory(category)` | sets the category |
| `element:SetName(text)` | sets the name |
| `element:SetState(state)` | the former single parameter; it replaces the two marks |
| `element:Refresh()` | draws the tile again |

```lua
local tile = win:Add("affixTile", { category = "offensive", rank = 3, equipped = true, bagged = false, text = "Damage +5%" })
tile:SetCarried(true, true)
tile:SetRank(4)
tile:SetCategory("mobility")
tile:SetName("Haste")
```

### affixSlot

A line for one slot of worn gear: the name of the slot on the left, the affix it carries on the right, in the color of its category. When the slot is empty, the right side shows `none`. The line is 26 pixels high and turns a thin gold outline on mouse over. It has no method of its own: its fields are read at each refresh (see [Refreshing](../guides/kit.md#refreshing)).

| Field | Default | Effect |
| --- | --- | --- |
| `label` | | the name of the slot |
| `value` | | the name of the affix; `nil` or an empty text shows `none` |
| `category` | | the category of the affix, as for [affixTile](#affixtile), or a table of three numbers from 0 to 1 for the color |
| `none` | the translated `none` | the text shown when there is no affix |
| `slot` | | a number from 1 to 15, kept on the element as `element.slot` |
| `width` | 280 | the width |

```lua
win:Add("affixSlot", { slot = 1, label = "Head", value = "Damage +5%", category = "offensive" })
win:Add("affixSlot", { slot = 2, label = "Neck", category = "defensive", none = "empty" })
```

### checkBox

A small check box, 11 pixels square, with an optional label on its right. It has no skin of its own: its colors come from the palette.

| Field | Default | Effect |
| --- | --- | --- |
| `text`, `key` | | the label |
| `get` | | `true` or `false`, or a function that returns it, read at every refresh |
| `value`, `checked` | | the first state, when `get` gives nothing |
| `onChange` | | `function(checked)`, after a click on the box; it is not called by `SetChecked` |
| `enabled` | `true` | `false` greys the box and ignores its clicks; a function is read at every refresh |
| `width`, `height` | | the size; without them, the width of the box and the label, and the taller of the box and the text |

A click flips the box and then calls `onChange`. A box without `get` keeps the state you give it with `SetChecked`.

| Method | Effect |
| --- | --- |
| `element:SetChecked(value)` | checks the box or not, without calling `onChange` |
| `element:GetChecked()` | `true` or `false` |
| `element:SetDisabledState(disabled)` | greys the box, or restores it |

```lua
local box = win:Add("checkBox", { text = "Show all", get = function() return showAll end, onChange = function(checked) showAll = checked end })
box:SetChecked(true)
local on = box:GetChecked()
box:SetDisabledState(false)
```

### weightRow

A line of a weight list: an icon, a name, five stars, four scores and an editable weight. The line is 1070 by 42 pixels, whatever the width you give.

| Field | Default | Effect |
| --- | --- | --- |
| `icon` | | a texture path or a texture number |
| `name` | | the name |
| `stars` | 0 | a number, kept between 0 and 5 |
| `scores` | | a table of four numbers, shown as `30 - 45 - 60 - 80`; a missing one shows 0 |
| `weight` | | the number shown in the field |
| `state` | `none` | `none`, `locked` or `banned`; another text raises an error |
| `onStars` | | `function(index)`, with the number of the star clicked, from 1 to 5; a click on a star does not lower it by itself, your function decides |
| `onWeight` | | `function(value)`, when the player types a different number in the field and presses **Enter**; a number that is not valid brings the old value back |

| State | Look |
| --- | --- |
| `none` | the name in the normal color, the field can be edited |
| `locked` | the name in the title color, the label `Locked`, the field greyed and not editable |
| `banned` | the name muted, the label `Banned`, the field greyed and not editable |

| Method | Effect |
| --- | --- |
| `element:SetState(state)` | `none`, `locked` or `banned` |
| `element:GetState()` | the state |
| `element:SetStars(value)` | sets the stars, kept between 0 and 5 |
| `element:SetScores(scores)` | sets the four scores |
| `element:SetWeight(value)` | sets the number in the field |
| `element:GetWeight()` | the number in the field |
| `element:SetName(text)` | sets the name |
| `element:SetIcon(texture)` | sets the icon |
| `element:Refresh()` | draws the line again |

```lua
local row = win:Add("weightRow", { name = "Example echo", icon = "Interface\\Icons\\INV_Misc_Gem_01", stars = 3, scores = { 30, 45, 60, 80 }, weight = 12, onStars = function(index) end, onWeight = function(value) end })
row:SetStars(4)
row:SetWeight(25)
row:SetState("locked")
```

### codeBox

A text box for a code, such as an export string: a black box with a gold border, several lines, and an optional footer with the copy hint. 600 by 250 pixels by default. Only whole lines are shown; the box scrolls to the others.

| Field | Default | Effect |
| --- | --- | --- |
| `width`, `height` | 600, 250 | the size |
| `text` | | the text, or a function that returns it; read at every refresh |
| `hint` | | the text shown while the box is empty, or a function that returns it; it is looked up in the translations of your addon and shown as it is when there is none |
| `readOnly` | `false` | `true` ignores the keys typed, and the text can still be selected and copied; the footer is shown |
| `copyHint` | `false` | `true` shows `Ctrl+C to copy` in the footer, as `readOnly` does |
| `onChange` | | `function(text)`, with the text after the player types in the box; not called by `SetText` |

The box is empty, filled, selected (after `SelectAll` or a click in it), or read-only.

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetText(text)` | nothing | sets the text |
| `element:GetText()` | a text | the text |
| `element:SelectAll()` | nothing | selects the whole text |

```lua
local box = win:Add("codeBox", { width = 600, height = 55, readOnly = true, copyHint = true, text = function() return exportCode end })
box:SetText("ABC:example")
box:SelectAll()
local code = box:GetText()
```

### buildCard

A card for one build in a list: an avatar in the color of the class, the name, a line under it, six echo slots with a lock mark for the locked ones, and the number of missing echoes. 250 by 50 pixels.

| Field | Default | Effect |
| --- | --- | --- |
| `name` | | the name of the build |
| `classColor` | grey | a color `{ r, g, b, a }` |
| `subtitle` | | the line under the name; it takes the place of `count` |
| `count` | | a number, shown as the count of echoes when there is no `subtitle` |
| `echoes` | | a list of up to six entries, each `{ color = { r, g, b, a }, locked = true or false, icon = texture }`; `icon` is optional |
| `missing` | | a number, shown as a line of missing echoes when it is above 0 |
| `selected` | `false` | `true` draws the card selected |
| `onClick` | | `function(spec)`, with the table you gave, on a click |

| State | Look |
| --- | --- |
| `normal` | the usual background |
| `selected` | a dark blue background with a gold outline |

| Method | Effect |
| --- | --- |
| `element:SetState(state)` | `normal` or `selected` |
| `element:GetState()` | the state |
| `element:SetSpec(spec)` | replaces the fields and sets the state from `selected` |
| `element:Refresh()` | draws the card again |

```lua
local card = win:Add("buildCard", { name = "Example build", classColor = { 0.96, 0.55, 0.73, 1 }, subtitle = "36 echoes, 6 locked", echoes = echoList, missing = 3, onClick = function(spec) end })
card:SetState("selected")
card:SetSpec({ name = "Other build", echoes = {}, selected = false })
card:Refresh()
```

### buildRow

A compact line for a build in a list of recovered builds: a round avatar with initials, a name, six small echo icons, and the number of missing echoes. 50 pixels high. Its width is 1200 pixels unless you give `width`.

| Field | Default | Effect |
| --- | --- | --- |
| `name` | | the name |
| `classColor` | grey | a color `{ r, g, b, a }` |
| `initials` | | the text in the avatar |
| `echoes` | | a list of up to six entries, each `{ color = { r, g, b, a }, locked = true or false }` |
| `missing` | | a number, shown when it is above 0 |
| `missingText` | the translated line | a text with one `%d`, the line of missing echoes; it replaces the translated one |
| `selected` | `false` | `true` draws the row selected |
| `width` | 1200 | the width |
| `onClick` | | `function(element, data)` on a click, with the data of the row |

| State | Look |
| --- | --- |
| `normal` | a dark background with a brown outline |
| `selected` | a blue background |

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetData(data)` | the element | sets the fields given in `data`, keeps the others, and lays the row out again |
| `element:SetState(state)` | nothing | `normal` or `selected` |
| `element:GetState()` | a text | the state |
| `element:SetWidth(width)` | nothing | sets the width |
| `element:Refresh()` | nothing | draws the row again |
| `element:PreferredHeight()` | a number | 50 |

```lua
local line = win:Add("buildRow", { name = "Example build", classColor = { 0.96, 0.55, 0.73, 1 }, initials = "PA", echoes = echoList, missing = 2, width = 250 })
line:SetData({ name = "Other build", echoes = echoList2, missing = 0 })
line:SetState("selected")
line:SetWidth(250)
```

### railDisc

A round button for a rail, 60 by 60 pixels: a disc in the color of a class with its initials under it. It shows a gold ring when it is active, and a dark disc with the word for free when it is free.

| Field | Default | Effect |
| --- | --- | --- |
| `classColor` | a neutral grey | a color `{ r, g, b, a }` |
| `color` | | a color that takes the place of `classColor` |
| `initials` | | the text under the disc, or a function that returns it |
| `active` | `false` | `true`, or a function that returns it, draws the gold ring |
| `free` | `false` | `true`, or a function that returns it, draws the disc empty; it wins over `active` |
| `onClick` | | `function(element, mouseButton)` on a click, `"LeftButton"` or `"RightButton"` |

| State | Look |
| --- | --- |
| `idle` | the disc in its color, no ring |
| `active` | the disc with a gold ring |
| `free` | a dark disc with the word for free |

| Method | Effect |
| --- | --- |
| `element:SetState(state)` | `idle`, `active` or `free` |

```lua
local disc = win:Add("railDisc", { classColor = { 0.96, 0.55, 0.73, 1 }, initials = "PA", active = true, free = false, onClick = function() end })
disc:SetState("free")
disc:SetState("active")
```

## More kinds

These kinds work like the others: `container:Add(kind, fields)`. A wrong value raises `EbonAPI: MyAddon: <kind> <field> expects ..., got x`.

### band

A red strip that appears by itself when your addon has a serious problem (see the Problems page). It stays hidden while there is none. Click it to open the problem. The window of an addon already shows one in its header; you add your own only for a special place.

| Field | Default | Effect |
| --- | --- | --- |
| `addon` | your addon | the addon whose problems it shows |
| `onToggle` | | `function(shown)` when the strip appears or goes away |

### portrait

A small picture with an optional ring, round or square.

| Field | Default | Effect |
| --- | --- | --- |
| `size` | the skin's icon size | width and height |
| `round` | `true` | `false` draws a square, trimmed picture |
| `inset`, `ringInset` | 0 | pixels between the frame and the picture, and between the picture and the ring |

| Method | Effect |
| --- | --- |
| `element:SetIcon(path)` | shows a texture path; `nil` hides it |
| `element:SetRing(colorName)` | colors the ring with a palette name; `nil` hides it |
| `element:SetSize(size)` | sets width and height |
| `element:SetGameRing(on)` | draws the ring of the game art when the skin has one |

### bare

An empty frame that takes the look of the skin.

| Field | Default | Effect |
| --- | --- | --- |
| `frame` | the skin's | `"flat"`, `"small"` or `"large"`; anything else raises `bare frame expects flat, small or large, got x` |
| `fill`, `border` | the skin's | palette names |
| `borderSize` | the skin's | border width of a `flat` frame |
| `width`, `height` | | the size |

`element:SetFrameStyle(style)` changes the frame the same way.

### counter

A small box with a colored dot (or an icon) and a value, like a money line.

| Field | Default | Effect |
| --- | --- | --- |
| `token` | `"gold"` | the color: `gold`, `silver`, `copper`, `ash`, `shard`, `essence` or `artisan`; anything else raises `counter token expects one of gold, silver, ..., got x` |
| `value` | | a text, a number, or a function that returns one |
| `icon` | | a texture path shown in place of the dot |
| `label`, `tip` | | title and text of the tooltip |
| `look` | the plain box | `"medal"` draws a round medal with the icon in its middle, the value beside it and an optional caption under the value; absent keeps the plain box |
| `caption` | | with the `medal` look, a small text under the value, or a function that returns one |
| `gain` | | with the `medal` look, a small text after the value, or a function that returns one; `nil` shows nothing |

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetValue(value)` | nothing | changes the value; the box resizes to fit |
| `element:SetToken(name)` | nothing | changes the color; anything else than a known token raises `counter SetToken expects one of gold, silver, ..., got x` |
| `element:SetIcon(path)` | nothing | shows an icon; `nil` brings the dot back |
| `element:SetTip(title, body)` | nothing | changes the title and the text of the tooltip |
| `element:SetCaption(text)` | nothing | changes the caption of the `medal` look; `nil` empties it |
| `element:SetGain(text)` | nothing | changes the gain text of the `medal` look; `nil` empties it |
| `element:SetCompact(on)` | nothing | with `true`, the `medal` look hides its caption and the box gets narrower |
| `element:SetSmall(on)` | nothing | with `true`, the `medal` look draws its medal at `widgets.counter.medal.smallSize` instead of `size` |
| `element:Pulse()` | nothing | makes the medal glow and fade; does nothing without the `medal` look or when animations are off |
| `element:Value()` | text | the shown text |
| `element:PreferredWidth()` | number | the width the box needs |

### pill

A small label in a rounded box, hidden while its text is empty.

| Field | Default | Effect |
| --- | --- | --- |
| `level` | `"info"` | `"ok"`, `"warn"`, `"bad"` or `"info"` (the text color), or a function that returns one |
| `text` | | the text, or a function that returns it |
| `key` | | a translation key, used when there is no `text` |

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetState(level, text)` | nothing | sets both; an empty text hides the pill; a bad level raises `pill SetState expects ok, warn, bad or info, got x` |
| `element:Level()` | text | the current level |
| `element:TextWidth()` | number | width of the text |

### round

A round button with an icon or one glyph.

| Field | Default | Effect |
| --- | --- | --- |
| `icon` | | a texture path |
| `glyph` | | a short text shown when there is no icon |
| `portrait` | `false` | `true` cuts the icon round, like a unit portrait |
| `size` | the skin's | width and height |
| `active` | `false` | `true` draws it pressed in |
| `label`, `tip` | | title and text of the tooltip |
| `onClick` | | `function(element, mouseButton)` |

Methods, each returning the element: `SetActive(active)`, `SetIcon(path)`, `SetGlyph(text)`, `SetSize(size)` (a number above 0, otherwise `round SetSize expects a positive number, got x`).

### medal

A round medal that looks like the bag buttons of ProjectEbonhold's bag window, with the same ring and the same light. Use it for a button that opens or shows bags. It is empty when ProjectEbonhold's bag window is not there: check `EbonAPI.BagPieces.Available()`, in `hidden` for instance.

| Field | Default | Effect |
| --- | --- | --- |
| `icon` | | a name from `Interface\Icons` or a texture path, or a function that returns it |
| `count` | | a text or number in the corner, or a function that returns it; `nil` hides it |
| `checked` | | `true`, or a function that returns it, lights the ring |
| `size` | the skin's `kit.icon.size`, 32 | width and height |
| `onClick` | | `function(element, mouseButton)` |

### tile

A box with a label, a big value, a line under it, and an optional gauge, for a figure on a page. The fields are those of the item below; you can also pass `width`.

| Field | Default | Effect |
| --- | --- | --- |
| `label`, `value`, `sub` | | texts |
| `tip` | | text of the tooltip |
| `level` | `"ok"` | `"ok"`, `"warn"` or `"bad"`: the color of the gauge, or of the value when there is no gauge; anything else raises `tile level expects ok, warn or bad, got x` |
| `gauge` | | a number from 0 to 1 draws a bar under the texts |
| `accent` | | `true` draws the value with the accent color |
| `width` | | the width |

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetItem(item)` | the element | replaces the fields with a table of the same fields |
| `element:GetItem()` | table | the fields now shown |
| `element:SetWidth(width)` | the element | sets the width |
| `element:PreferredHeight()` | number | the height the content needs |

### tipcard

A floating card with a title, a text and lines of two columns. You fill and show it yourself; its only field is `groundAlpha` (any unknown field raises `tipcard has no spec field x`).

| Field | Type | Effect |
| --- | --- | --- |
| `groundAlpha` | number above 0 and up to 1, or nil | replaces the background of the frame by a plain fill of the `widgets.tipcard.fill` colour at that opacity (`1` is opaque); without it the card keeps the background of its frame, which is see-through under the game art of Azeroth |

| Method | Effect |
| --- | --- |
| `element:Show(anchor, data)` | fills the card and puts it at the right of `anchor`; `data` is `{ title = text, body = text, lines = { { left, right }, ... } }` |
| `element:Show()` | shows it again where it was |
| `element:Hide()` | hides it |
| `element:IsShown()` | `true` or `false` |

### Tooltip service

Every tooltip of EbonAPI and its modules goes through `EbonAPI.Tip` (see [Modules](modules.md#ebonapitip)), so it follows what changes under the pointer.

| Call | Effect |
| --- | --- |
| `Bricks.tip(owner, title, body, anchor)` | shows a titled tooltip on `owner` through the service; nothing when both texts are nil |
| `Bricks.tipText(tooltip, title, body)` | adds the title (heading colour) and the wrapped body (text colour) to a tooltip, to use inside a `fill` function |
| `Bricks.tipOf(read, anchor)` | a definition for `EbonAPI.Tip.bind`: `read(element)` returns the title and the body; the key is made of both |
| `Bricks.enterTip(element)`, `Bricks.hideTip()` | show the `tipTitle` and `tipBody` of `element`; close the tooltip |

### zoom

A `-` button, a percent readout and a `+` button. Each click multiplies or divides the value by `step`.

| Field | Default | Effect |
| --- | --- | --- |
| `value` | 0 | the start value (1 is 100 %) |
| `min`, `max` | 0 and 1 | limits; `min` above `max` raises `zoom min 2 is above max 1` |
| `step` | 1 | the factor of one click; 0 or less raises `zoom step expects a number above 0, got 0` |
| `onChange` | | `function(value)` when a click changes the value |
| `width` | | the full width |

Methods: `SetValue(number)`, `Value()`, `SetRange(min, max, step)`. The buttons grey out at the limits.

### miniview

A small map with a movable viewport frame, for a large area you draw yourself.

| Field | Default | Effect |
| --- | --- | --- |
| `width`, `height` | the skin's | the size |
| `draw` | | `function(canvas, element)` called at every refresh; draw in `canvas` |
| `onPan` | | `function(x, y)` when the player clicks or drags; `x` and `y` run from 0 to 1 |

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetViewport(x, y, width, height)` | nothing | the frame shown over the map, four numbers from 0 to 1 |
| `element:GetViewport()` | four numbers | the same |
| `element:Canvas()` | frame | the frame to draw in |
| `element:PixelToUnit(px, py)` | two numbers | a position in pixels to 0..1 |
| `element:Refresh()` | nothing | calls `draw` again |

### treemap

Rectangles whose areas follow your values.

| Field | Default | Effect |
| --- | --- | --- |
| `items` | | a list of `{ id = anything, value = number, label = text, tone = "accent" or "gray", heat = number }`; an item without `id` raises `treemap item 2 expects a table with an id`; another `tone` raises `treemap tone expects accent or gray, got x` |
| `width`, `height` | | positive numbers |

A `gray` item gets a shade between two colors of the skin according to `heat` (0 to 1). A label shows only when its rectangle is big enough.

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetItems(items)` | the element | replaces the items |
| `element:SetSize(width, height)` | the element | resizes and lays out again |
| `element:Cells()` | list | one `{ id, x, y, w, h, frame, tone, color, labelShown }` per drawn rectangle |
| `element:Refresh()` | the element | lays out again |

### stacked

Bars over time, each bar a stack of colored segments, one per module. The Performance page uses it.

| Field | Default | Effect |
| --- | --- | --- |
| `series` | | the data below, or a function that returns it; a function is called again at every refresh. Anything else raises `stacked series expects a table or a function, got x` |
| `width`, `height` | | the size |

`series` is a table with: `slices` (a list, oldest first; each slice a list of `{ module = name, value = number }`, or `{ others = true, value = n }`), `ceiling` (fixed top of the scale; without it the scale follows the highest bar), `labels` (`{ unit = "ms/s", first = text, last = text }`), `modules` (the order of the colors; only the first 5 get their own color, the others join "Others") and `tips` (one `{ title, body }` per slice, or a function `(index, slice)`).

Methods: `element:SetSeries(data)`, `element:Modules()` (the colored module names), `element:ColorOf(module)` (r, g, b).

### saves

A list of saved items (builds, for example) in groups, with a tool bar, a detail drawer, a status line and the keyboard.

| Field | Default | Effect |
| --- | --- | --- |
| `view` | | `"list"`, `"grid"` or `"gauge"` |
| `detail` | | `"inline"` or `"dock"`, where the drawer of the selected item opens |
| `sort` | `"name"` | `"name"`, `"pct"` or `"cost"` |
| `grouped` | `true` | `true` or `false` |
| `empty` | | the text shown when there is no item |
| `width` | | the width |
| `onActivate`, `onMode`, `onMenu`, `onGroupMenu`, `onHover`, `onLeave`, `onNew`, `onSelect`, `onOpen`, `onView`, `onSort` | | callbacks; each must be a function |

A wrong choice raises, for example, `EbonAPI: MyAddon: saves view expects list, grid or gauge, got table`.

| Method | Effect |
| --- | --- |
| `element:SetModel(model)` | gives the data (`model.groups`, each with `items`, each item with an `id`); a bad model is reported to the error display, not raised |
| `element:SetView(view)`, `SetDetail(detail)`, `SetSort(sort, grouped)` | change the look; a bad name raises `EbonAPI: saves: SetView expects list, grid or gauge, got x` |
| `element:SetStatus(message, kind)` | writes the status line; an empty message clears it |
| `element:Select(id)`, `element:Selected()` | select an item, read the selection |
| `element:SetHeight(height)`, `SetWidth(width)`, `PreferredWidth()`, `Refresh()` | size and redraw |

### emblem

A round button with an animated mark drawn by the skin: `get` says whether it is on. It needs a provider of the skin.

| Field | Default | Effect |
| --- | --- | --- |
| `name` | required | the emblem name; without a provider for it on the active skin, creation raises `EbonAPI: MyAddon: no emblem provider for x on the active skin` |
| `size` | required | width and height in pixels, above 0 |
| `get` | required | a function that returns `true` when on; it is read at every refresh |
| `onClick` | | `function()` |
| `tip` | | the tooltip |

Methods: `element:SetActive(on)`, `element:Refresh()`. `element.pace` multiplies the speed of the animation: 1 when absent. Skins add a provider with `EbonAPI.Emblem.register(name, skinName, { build = function(button, size, on) ... end })`; a bad `name` or `skinName` raises `EbonAPI: Emblem.register: name expects a non-empty string, got x`, and a provider without `build` raises `provider expects a table with a build function`. `EbonAPI.Emblem.available(name)` is `true` when the active skin has one.

### picture

A picture you click, without a frame: in color when it is on, gray when it is off. It brightens under the pointer.

| Field | Default | Effect |
| --- | --- | --- |
| `icon` | | the picture: a path or an icon name, or a function that returns it |
| `glyph` | none | a short text on the picture, or alone without `icon`: a text or a function that returns it; gold when it is on, gray when it is off |
| `coords` | the whole picture | the part to show, `{ left, right, top, bottom }`, or a function that returns it |
| `round` | `false` | cuts the picture into a disc; not with `coords` |
| `size` | the size of an `icon` | width and height in pixels |
| `lit` | on | `true` or `false`, or a function that returns it, read at every refresh |
| `tint` | none | colors the picture: `{ r, g, b }`, 0 to 1 |
| `onClick` | | `function(element, mouseButton)`, left click only |

```lua
win:Add("picture", {
  icon = "INV_Misc_Book_09", size = 30,
  lit = function() return MyAddonDB.books end,
  onClick = function(self) MyAddonDB.books = not MyAddonDB.books; self:Refresh() end,
})
```

### dial

A round dial of ticks, open at the bottom, with a title and a caption at its center. Each tick has its own color. The player clicks or drags on the ring to reach a tick.

| Field | Default | Effect |
| --- | --- | --- |
| `count` | `0` | the number of ticks, or a function that returns it |
| `tick` | required | `function(element, index)`: returns red, green and blue from 0 to 1, then `true` for a long tick |
| `size` | 158 | width and height in pixels |
| `icon` | | a picture shown in the center disc, darkened when the dial has a `title` |
| `coords` | | the part of the picture to show: `{ left, right, top, bottom }`, from 0 to 1. Use it for a picture that is already round, such as a class icon |
| `title`, `caption` | | the large text of the center and the small one under it |
| `mark` | | the tick a small mark points at, or `nil` for none |
| `onPick` | | `function(index, element)`, on a click and at each new tick of a drag |
| `onWheel` | | `function(delta, element)`: 1 up, -1 down |

`count`, `icon`, `coords`, `title`, `caption` and `mark` may be functions, read at every refresh. `element:SetMark(index)` moves the mark without a refresh, `element.disc` and `element.ring` are the center disc and its gold ring, and `element.at` is the tick under the pointer, or `nil`: a `tip` function can read it, and the tooltip follows the pointer from tick to tick.

```lua
win:Add("dial", {
  count = 10,
  tick = function(_, index)
    if index <= MyAddonDB.orbs then return 1, 0.8, 0.3, true end
    return 0.25, 0.2, 0.15
  end,
  title = function() return MyAddonDB.orbs end,
  onPick = function(index, self) MyAddonDB.orbs = index; self:Refresh() end,
})
```

### boardtravel and boardpaper

Two pieces the board of Dress builds for itself: a travel icon on a board button (`SetPicture(path, trim, grey)`) and the paper background of the detail pane. They take no field. Do not use them in your own windows.

### boardtab

A tab of the game, the one that hangs under the character window, as wide as its text. Its one field is `onClick`, a `function(tab)`. `tab:SetLabel(text, selected)` writes the text and shows the tab as the open one or not. Place it with `SetPoint`, its top edge against the bottom edge of the window.

### itemSlot

A square slot that shows one item of your bags, your bank or the guild bank: its icon, its count, a border in the color of its quality and its cooldown. EbonVault draws its bags with it. It takes the skin's `kit.icon.*` values: `size`, `inset` (room between the border and the icon), `trim`, `color` (the fill) and `border`.

`mode` decides what the slot does:

| `mode` | What the slot does |
| --- | --- |
| `"container"` | A real slot of the game's bags. The game handles the clicks, the drag, using the item, selling it at a vendor and the tooltip, as in its own bags. `SetSlot(bag, slot)` says which slot it is. |
| `"guild"` | A slot of the guild bank. `SetSlot(tab, slot)` says which one. Left click or drag picks the item up, and dropping an item on the slot puts it there. Right click moves the item to your bags, a modified click (such as Shift + click to link it in the chat) works as in the game, and the split key (Shift by default) opens the game's split window on a stack. The tooltip is the game's guild bank tooltip. |
| `"display"`, or any other text | It only shows the item. Clicks do nothing: add your own scripts. The tooltip shows the `link` given to `SetItem`, once `SetSlot` has been called. |

| Field | Default | Effect |
| --- | --- | --- |
| `mode` | `"container"` | see above |
| `bag` | `0` | in `"container"` mode, the bag of the slot when you create it; give `-1` for the main slots of the bank, which then use the game's bank button |
| `size` | the skin's `kit.icon.size`, 32 | width and height |

These three fields are not checked: a `mode` that is not `"container"` or `"guild"` gives a `"display"` slot.

Every method returns the element.

| Method | Effect |
| --- | --- |
| `element:SetSlot(bag, slot)` | the slot it stands for: a bag and a slot number of your bags (`0` is the backpack, `-1` the bank), or a tab and a slot of the guild bank |
| `element:SetItem(texture, count, locked, quality, link)` | shows an item: its icon, its count when above 1, a grey icon while `locked` is `true`, and a border in the color of `quality` (a number, 0 for Poor and up). `link` is the item link: the tooltip of a `"display"` slot, the modified clicks of a `"guild"` slot and `UpdateCooldown` use it. It also ends `SetPreview` and `SetUnusable`. |
| `element:SetEmpty(showTexture)` | shows an empty slot. `true` draws the game's picture of an empty bag slot, in the color of `SetSlotColor`; otherwise the slot is blank. It clears the item, its count, `locked`, quality, quest marks, `SetMoving`, red tint, cooldown and preview. The mark of `SetLock`, the fade of `SetSearchMatch`, the ghost and the zone stay. |
| `element:SetQuest(isQuest, starter)` | `isQuest` `true` draws a gold border in place of the quality border. `starter` `true` adds the game's yellow `!` at the top left, for an item that starts a quest. |
| `element:SetLock(texture, r, g, b, a)` | a small 12-pixel mark in the top right corner, such as a padlock. The color is optional, each value from 0 to 1, white by default. `nil` hides it. |
| `element:SetUnusable(flag)` | `true` tints the icon red, like the game does for an item you cannot use |
| `element:SetSearchMatch(match)` | `false` fades the slot (40% opacity) and greys its icon, for an item that does not match a search; `true` or `nil` shows it normally |
| `element:SetMoving(flag)` | `true` greys the icon, for an item on its way to another slot |
| `element:SetBorderAlpha(alpha)` | opacity of the quality and quest border, from 0 to 1 (1 by default) |
| `element:SetSlotColor(r, g, b)` | color of the empty slot picture, such as the color of a special bag |
| `element:UpdateCooldown()` | reads the cooldown of the item in its bag slot and shows it on the icon. A `"guild"` slot, or a slot without `SetSlot` or without a `link`, shows none. |
| `element:SetPreview(value, showTexture)` | shows what the slot would hold, without touching the item; see below |
| `element:SetGhost(texture)` | a faint picture of the item that belongs in an empty slot; see below |
| `element:SetZone(r, g, b, sides, pad, plain, onFilled)` | colors the slot as part of a group of slots; see below |

In `"guild"` mode, the game's split window calls `element:SplitStack(amount)`, which splits the stack in the guild bank.

**`SetPreview(value, showTexture)`** shows, in place of the item, what the slot would hold, without touching the item. Use it to show where items will go before you move them. While a preview is on, the real icon, the count and the quality or quest border are hidden.

- `value` is a texture path: the slot shows that picture.
- `value` is `false`: the slot looks empty. With `showTexture` `true`, it shows the empty bag slot picture in the color of `SetSlotColor`; otherwise it is blank. The ghost of `SetGhost` shows too, even when an item is in the slot.
- `value` is `nil`: the preview ends and the item comes back.

`SetItem` and `SetEmpty` also end the preview.

**`SetGhost(texture)`** draws a faint picture (35% opacity) of an item in the slot while the slot is empty, or while `SetPreview(false)` shows it empty. It disappears when an item is in the slot. Use it to show which item belongs in a slot. The ghost stays through `SetItem` and `SetEmpty`: `SetGhost(nil)` removes it.

**`SetZone(r, g, b, sides, pad, plain, onFilled)`** marks the slot as part of a zone, a group of slots that belong together. `r`, `g` and `b` are the color, each from 0 to 1. `nil` for `r` removes the zone.

- The color covers the slot at the opacity of the skin's `kit.slot.zone.tint` (0.3 by default), only while the slot is empty. `onFilled` `true` keeps it over an item too. `plain` `true` draws no color over the slot, only the lines.
- `sides` is a table such as `{ top = true, left = true }`. Each side set to `true` gets a line in the zone color, fully opaque and `kit.slot.zone.edge` pixels thick (1 by default), just outside the slot. Without `sides`, there is no line.
- `pad` is the room in pixels between the slot and its lines, 0 by default. The lines also grow by `pad` at each end: with slots `2 × pad` apart, the lines of neighboring slots join.
- Give lines only to the outer sides of the slots at the edge of the group: the group then gets one frame around it.
- The tint is read again at each `SetItem`, `SetEmpty` and `SetZone`, the line thickness only at `SetZone`. After the player changes skin, call `SetZone` again.

```lua
local slot = api:Create("itemSlot", myFrame, { mode = "display" })
local texture, count, locked, quality = GetContainerItemInfo(0, 1)

slot:SetPoint("TOPLEFT", myFrame, "TOPLEFT", 8, -8)
slot:SetSlot(0, 1)

if texture then
  slot:SetItem(texture, count, locked, quality, GetContainerItemLink(0, 1))
else
  slot:SetEmpty(true)
end

slot:SetZone(0.2, 0.6, 1, { top = true, left = true }, 1)
```

### itemCell

A row for one item, like a line of a vendor's list: the icon in a dark box, the name, and the costs at the bottom right. EbonAPI-MerchantTabs draws its vendor window with it. The row is `itemCell.height` pixels high (48 by default): give it its width with `width`. Its border turns to the `heading` color while the mouse is over the row or over one of its costs.

| Field | Effect |
| --- | --- |
| `onClick` | `function(element, mouseButton)` after a left or right click on the row or on one of its costs |
| `onDrag` | `function(element)` when the player starts to drag the row with the left button |
| `onEnter`, `onLeave` | `function(element)` when the mouse enters or leaves the row |
| `onCostEnter`, `onCostLeave` | `function(element, frame, cost)` when the mouse enters or leaves a cost. `frame` is the cost's frame, to anchor a tooltip; `cost` is the table you gave in `costs`. Without `onCostEnter`, the costs do not take the mouse. |

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetItem(info)` | the element | shows an item, from the table `info` below |
| `element:Clear()` | the element | empties the row, like `SetItem(nil)` |

Every field of `info` is optional:

| Field | Effect |
| --- | --- |
| `texture` | the icon; without it, the box stays empty |
| `name` | the name, on one line; a name too long is cut |
| `color` | `{ r, g, b }`, each value from 0 to 1: the color of the name. Without it, the name takes the `heading` color. |
| `count` | a number shown at the bottom right of the icon when it is above 1 |
| `stock` | a text or a number shown at the top left of the icon, such as how many the vendor has left |
| `dimmed` | `true` tints the icon with the skin's `itemCell.dimmed.color` (`danger` by default), for example for an item you cannot use |
| `costs` | a list of `{ texture = path, amount = text or number, plain = true or nil }`, shown in that order at the bottom right. Each cost shows its amount, then its icon in a small frame. A `plain` cost, such as a gold, silver or copper coin, has its icon at the skin's `itemCell.cost.coin` size, without frame, and never takes the mouse. You can add your own fields to a cost: `onCostEnter` gets the same table. |

```lua
local row = api:Create("itemCell", myFrame, {
  width = 240,
  onClick = function(element, mouseButton)
    print(mouseButton)
  end,
})

row:SetPoint("TOPLEFT", myFrame, "TOPLEFT", 8, -8)
row:SetItem({
  texture = "Interface\\Icons\\INV_Misc_QuestionMark",
  name = "Mystery box",
  count = 5,
  costs = { { texture = "Interface\\MoneyFrame\\UI-GoldIcon", amount = 2, plain = true } },
})
```

### iconTabs

A column of square tabs, one icon each, from top to bottom. The selected tab and the tab under the mouse light up. The column is as wide as one tab.

| Field | Default | Effect |
| --- | --- | --- |
| `size` | | `"small"` takes the skin's `iconTabs.small.*` sizes; without it, the `iconTabs.*` sizes |
| `onSelect` | | `function(element, id)` after a click on a tab that is not disabled; the tab is already selected |
| `onHot` | | `function(element, id)` when the mouse enters a tab, and with `id` `nil` when it leaves |
| `passive` | `false` | `true`: the tabs do not take the mouse, so the frame under them keeps it. They follow the mouse themselves and answer only while it is over the game world or over a frame that does not take the mouse. Pressing the left button over a tab selects it. |

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetTabs(list)` | the element | builds the tabs, in order. Each entry is `{ id = any value, icon = texture path, tip = text, disabled = true or nil }`. `tip` shows in a tooltip. |
| `element:Select(id)` | the element | selects the tab with this `id`, without calling `onSelect`; `nil` selects none |
| `element:Selected()` | id | the `id` of the selected tab, or `nil` |
| `element:Hot()` | id | the `id` of the tab under the mouse, or `nil` |
| `element:SetDisabled(disabled)` | the element | `true` disables every tab |
| `element:SetRoom(height)` | the element | the most height the column may take. When the tabs need more, they shrink, with their icons, to fit. `nil` removes the limit. |

A disabled tab cannot be selected. Its icon turns grey and darker, by the skin's `iconTabs.disabled.tint`.

### tabRow

A row of text tabs on a line, like the tabs at the top of a window. The selected tab is filled and drops onto the line. The row is `tabRow.height` pixels high (22 by default). A row that is not anchored yet takes the width of its parent: once you anchor it, set its width with `SetWidth` or anchor both its sides. When the parent has no width yet (a window that was never opened), a row held by one side takes the width of its tabs. When the tabs do not fit, the widest ones shrink to share the room and their text is cut; their tooltip then shows `tip`, or the full text.

| Field | Default | Effect |
| --- | --- | --- |
| `onSelect` | | `function(element, id)` after a click on a tab that is not disabled; the tab is already selected |
| `onHot` | | `function(element, id)` when the mouse enters a tab, and with `id` `nil` when it leaves |
| `passive` | `false` | as for [iconTabs](#icontabs) |

| Method | Returns | Effect |
| --- | --- | --- |
| `element:SetTabs(list)` | the element | builds the tabs, in order. Each entry is `{ id = any value, text = text, tip = text, disabled = true or nil, tone = palette name or nil }`. `tip` shows in a tooltip when it is not the same as `text`. `tone` colors the tab and its lines, such as `"danger"` for a tab that leads to a choice that cannot be undone. |
| `element:Select(id)` | the element | selects the tab with this `id`, without calling `onSelect`; `nil` selects none |
| `element:Selected()` | id | the `id` of the selected tab, or `nil` |
| `element:Hot()` | id | the `id` of the tab under the mouse, or `nil` |
| `element:SetDisabled(disabled)` | the element | `true` disables every tab |

A disabled tab cannot be selected and its text is greyed.

```lua
local tabs = api:Create("tabRow", myFrame, {
  onSelect = function(element, id)
    print(id)
  end,
})

tabs:SetPoint("TOPLEFT", myFrame, "TOPLEFT", 8, -8)
tabs:SetWidth(300)
tabs:SetTabs({
  { id = "buy", text = "Buy" },
  { id = "sell", text = "Sell" },
  { id = "repair", text = "Repair", disabled = true },
})
tabs:Select("buy")
```

### swatch

A small square filled with one color.

| Field | Default | Effect |
| --- | --- | --- |
| `color` | white | `{ r, g, b }` with each value from 0 to 1, or a function that returns `r, g, b`, called again at each refresh. Here `color` is not a palette name. Anything else raises `EbonAPI: MyAddon: swatch color expects a function returning r, g, b or { r, g, b } from 0 to 1, got x`. |
| `size` | the skin's `kit.swatch.size`, 10 | width and height |

`element:SetColor(r, g, b)` paints the square and returns the element; a missing value counts as 0. With a `color` field, the next refresh puts that color back.

## Marks

Two services draw a small animated mark on a button you already have. They are not Kit kinds: you call them on `EbonAPI`. Each one draws only when the player's skin has a provider for it. Without one, `set` returns `false` and nothing is drawn. Skins add a provider with `register(skinName, { build = function(mark) ... end })`; a `skinName` that is not a text, or a provider without a `build` function, raises `EbonAPI: BuildMark.register: Azeroth: provider expects a table with a build function` (a bad name raises `EbonAPI: BuildMark.register: skinName expects a non empty text`; the messages start with `EchoMark.` for the other service).

### BuildMark

Marks a build button as selected, active or both.

| Call | Effect |
| --- | --- |
| `EbonAPI.BuildMark.attach(button, anchor, size, ticks, quarters, rise)` | prepares the button; `anchor` is the frame the mark follows (the button by default), `size` is its width in pixels (32 by default). `ticks`, a multiple of 4, changes the number of ticks of the ring (the skin's by default). `quarters` colors the ring by quarters: a list of four tables, clockwise from the top, each with `color` (`{ r, g, b }`, 0 to 1), `lit` (dimmed when it is not `true`), `hover` (lighter) and `replay` (`true` plays the lighting again once). Change these tables, then call `set`. `rise` is the time in seconds the ring takes to close, at an even pace and without a flash at the start |
| `EbonAPI.BuildMark.set(button, selected, active)` | shows or clears the mark; returns `true` when it is done, `false` when the button was not attached or the skin has no provider |
| `EbonAPI.BuildMark.fill(button, part)` | closes the ring only up to `part`, from `0` to `1`, while the button is selected; `nil` closes it entirely again. Use it to show progress |
| `EbonAPI.BuildMark.burst(button)` | plays one flash, then the ring goes away |
| `EbonAPI.BuildMark.state(button)` | returns `selected, active` as two booleans (`false, false` for a button that was not attached) |
| `EbonAPI.BuildMark.available()` | `true` when the active skin has a provider |

```lua
local BuildMark = EbonAPI.BuildMark
BuildMark.attach(disc, disc, 40)
BuildMark.set(disc, true, false)
BuildMark.set(disc, false, false)
```

The mark moves only while the `animationQuality` parameter is not `"off"`; otherwise it shows still.

### EchoMark

Marks an Echo button as wanted or dropped. A dropped Echo is also dimmed.

| Call | Effect |
| --- | --- |
| `EbonAPI.EchoMark.attach(button, anchor, size, icon)` | prepares the button; `icon` is the texture to dim for `"drop"` |
| `EbonAPI.EchoMark.set(button, role)` | `role` is `"want"`, `"drop"` or `nil` to clear; returns `true` when it is done, `false` when the button was not attached or the skin has no provider |
| `EbonAPI.EchoMark.role(button)` | returns the current role, or `nil` |
| `EbonAPI.EchoMark.available()` | `true` when the active skin has a provider |

Any other `role` raises `EbonAPI: EchoMark.set: role expects want, drop or nil, got maybe`. The mark moves only while the `animationQuality` parameter is not `"off"`; otherwise it shows still.

```lua
local EchoMark = EbonAPI.EchoMark
EchoMark.attach(tile, tile, 40, tile.icon)
EchoMark.set(tile, "want")
EchoMark.set(tile, nil)
```

## Living services

`EbonAPI.LivingPage` and `EbonAPI.LivingTree` are services, not Kit kinds: you do not create them with `Add`. They draw the living background of the Dress pages (an animated scene behind the page, in paper style). They draw only while the `animationQuality` parameter is not `"off"` (`"low"`, `"normal"`, `"high"` set the frame rate and particle count); otherwise the scene stays still. On the Echoes page, `"low"` and `"normal"` move the light only after you point at, click, search, filter or scroll, and the page is still at rest; only `"high"` keeps light drifting along the threads at rest.

### EbonAPI.LivingPage

| Call | Effect |
| --- | --- |
| `EbonAPI.LivingPage.add(name, page)` | registers a scene; `page` is a table with the functions `build`, `open`, `update` and `close` |
| `EbonAPI.LivingPage.page(name, fond, art)` | shows the scene `name` behind a page and hides the one shown before; `nil` or an unknown name hides the scene. `art` is the page's own picture; it moves to the `BORDER` layer while a scene is shown |
| `EbonAPI.LivingPage.scene(parts)` | tells the scene which frames of the prestige page it must follow (`page`, `previous`, `next`, `bar`, `circle`, `button`, `emblem`); the keys you give replace the ones given before |
| `EbonAPI.LivingPage.model(model)` | marks a 3D model as part of the scene |
| `EbonAPI.LivingPage.closeScene()` | clears the scene and hides its front layer |
| `EbonAPI.LivingPage.levels()` | puts the front layer just under the page again, after you changed the page's frame level |
| `EbonAPI.LivingPage.kit` | a table of drawing helpers for scenes: `draw`, `pin`, `media`, `shelf`, `level`, `sparks`, `quench`, `smooth`, `follow`, `moving`, `glowGrid`, `cell` |

Nothing is shown while the active skin has no art folder for it (`page` then does nothing). The prestige reward calls `reward(model)`, `restLine(reward)` and `cast(model, reward, name, view)` belong to the prestige page itself; do not call them.

### EbonAPI.LivingTree

The scene named `ashTree`, registered with `LivingPage.add`. It is the ash tree behind the tree page.

| Call | Returns | Effect |
| --- | --- | --- |
| `EbonAPI.LivingTree.raise(level, strata, trim, trunk)` | nothing | lifts the front of the scene to a frame level, so your frames can stand over or under it. With `trunk`, the front carries the trunk; the branches always stay behind |
| `EbonAPI.LivingTree.shift(lead)` | nothing | moves the painted tree to the right by `lead`. The branches and their light stay behind the nodes; the mist and the root of the left edge stay at the left edge |
| `EbonAPI.LivingTree.axis(y)` | number | where the middle of the trunk is at the height `y` of the picture |
| `EbonAPI.LivingTree.layer()` | `strata, level` or nothing | where to put a frame to stand just above the raised scene |
| `EbonAPI.LivingTree.raised()` | number or `nil` | the raised level while the scene is shown, otherwise `nil` |
| `EbonAPI.LivingTree.steady()` | `true` or `false` | `true` when the scene sits at the level you asked for |
| `EbonAPI.LivingTree.frame()` | frame or `nil` | the frame of the scene, once it was built |
| `EbonAPI.LivingTree.covers(x, y)` | `true` or `false` | `true` when the point is over the raised scene |
| `EbonAPI.LivingTree.pulse(kind)` | nothing | sends a wave of embers through the tree; `kind` is one of the pulse names of the tree data, an unknown one does nothing, and nothing happens while the scene is hidden or animations are off |

```lua
local Tree = EbonAPI.LivingTree

if Tree.raised() then
  print("the tree is on screen")
end
```
