# 🧱 Kit

Build your addon's own windows from ready-made elements. They take the look of the player's skin and the player's language, remember where the player put them, and respect the game's combat rules for you.

## What it does

- `api:Window` creates a window for your addon. The player moves it, and it opens at the same place next time.
- 64 elements, from buttons to tables, go into a window, into a `group`, `panel`, `bar`, `grid` or tab page, or onto any frame of yours, such as the window of ProjectEbonhold's Hero's Call Board: its `card` and `cardHeader` look like the board's own rows and headers, and a `stack` lists them with the header of the group being read pinned at the top.
- Every element follows the player's skin. Give an element a translation key (the name of one of your `api:Locale` texts) instead of a text, and it shows in the player's language.
- Dialogs, menus, notifications, keyboard shortcuts and drag and drop are ready to use.
- Secure elements cast spells, use items and run macros; EbonAPI applies the combat rules of the game for you.

Your settings can still go to the EbonAPI window with `api:Options` ([Interface](interface.md)). The Kit is for everything else: your main window, your bars, your lists.

## Quick example

```lua title="MyAddon.lua"
local api = EbonAPI:NewAddon("MyAddon", 1, 0)

local L = api:Locale({
  enUS = { TITLE = "My addon", HELLO = "Say hello", COUNT = "Hellos: %d" },
  frFR = { TITLE = "Mon addon", HELLO = "Dire bonjour", COUNT = "Bonjours : %d" },
})

local count = 0

local win = api:Window("main", { key = "TITLE" })

local label = win:Add("text", {
  text = function()
    return string.format(L.COUNT, count)
  end,
})

win:Add("button", {
  key = "HELLO",
  onClick = function()
    count = count + 1
    label:Refresh()
  end,
})

api:On("READY", function()
  win:Open()
end)
```

The window has a title bar with a close button, keeps its position between sessions, and closes with **Esc**. Its title and its button are in the player's language.

## How it works

You create a window with `api:Window`, add elements to it with `win:Add`, and call `Refresh` on an element when your data changes. The window and its elements take their sizes, gaps and colors from the player's skin, their texts from your translations, and their position from the player's last move.

The examples below add their elements to `win`, a window created with `api:Window`. They show their texts through translation keys and these translations:

```lua
local L = api:Locale({
  enUS = {
    REFRESH = "Refresh", READY = "Ready", REFRESH_KEY = "Refresh key",
    ASHES = "Ashes", SOUL_ASHES = "Soul Ashes", SPENDABLE = "Spendable", CLICK_REFRESH = "Click to refresh.",
    LOG = "Log", LINE = "Line %d",
    RENAME_TITLE = "Rename", RENAME_TEXT = "New name of the route:", RENAME = "Rename", CANCEL = "Cancel", RENAMED = "Renamed to %s",
    ROUTE_TITLE = "Route", SHOW_MAP = "Show on map", SHARE = "Share", OPACITY = "Opacity", ROUTE_SAVED = "Route saved",
    DROP_HERE = "Drop a route here", ROUTE_DROPPED = "Route %s", FROSTFIRE = "Frostfire", ASHFALL = "Ashfall",
    HEARTHSTONE = "Hearthstone",
  },
  frFR = {
    REFRESH = "Actualiser", READY = "Prêt", REFRESH_KEY = "Touche d'actualisation",
    ASHES = "Cendres", SOUL_ASHES = "Cendres d'âme", SPENDABLE = "Dépensables", CLICK_REFRESH = "Cliquez pour actualiser.",
    LOG = "Journal", LINE = "Ligne %d",
    RENAME_TITLE = "Renommer", RENAME_TEXT = "Nouveau nom de la route :", RENAME = "Renommer", CANCEL = "Annuler", RENAMED = "Renommée en %s",
    ROUTE_TITLE = "Route", SHOW_MAP = "Afficher sur la carte", SHARE = "Partager", OPACITY = "Opacité", ROUTE_SAVED = "Route enregistrée",
    DROP_HERE = "Déposez une route ici", ROUTE_DROPPED = "Route %s", FROSTFIRE = "Givrefeu", ASHFALL = "Chute de cendres",
    HEARTHSTONE = "Pierre de foyer",
  },
})
```

### Windows

```lua
local win = api:Window(id, fields)
```

`id` names the window inside your addon: letters, digits and `_`. The same `id` returns the same window, so any file can reach it. A second call with an `id` you already used returns that window as it is: its `fields` are not applied again.

| Field | Default | Effect |
| --- | --- | --- |
| `text` or `key` | | the title: a text, a function that returns it, or a translation key |
| `subtitle` | | a second, smaller line under the title: a text, or a function that returns it, read at every refresh; an empty text hides it. While it shows, the title moves up by half its height, so the two lines stay centred in the title bar |
| `version` | `false` | `true` writes EbonAPI's version number after the title, in small text (skin parameters `kit.version.*`); when the skin centres the title, the number goes to the end of the title bar away from the close button |
| `search` | | a search field in the title bar, see [Search in the title bar](#search-in-the-title-bar) |
| `portrait` | `false` | `true` puts the player's round portrait, the one of ProjectEbonhold's bag window, at the end of the title bar away from the close button; a click on it opens the character window. The title and the search magnifier move over to leave it room. Nothing shows when ProjectEbonhold's bag window is not there. Size: skin parameters `kit.portrait.*`. Not the same as `matter = "portrait"` |
| `matter` | | `"wood"` draws the window in the skin's wood frame (`border.wood.*`) instead of its large frame. `"portrait"` draws it as a game window with a round portrait in the top left corner, under a skin that uses the game's own art (`art.game`, as Azeroth does); the content then sits inside the margins of that art. Under the other skins, a `"portrait"` window is a normal window |
| `groundAlpha` | | a number above 0 and up to 1, or a function that returns one, read at every refresh: the background of the window becomes a plain fill of its colour at that opacity (`1` is opaque); the border stays. When the function returns anything else, the usual background comes back |
| `flushHead` | `false` | `true`: while the title bar shows nothing (no title text, no close button, no badge, no header button), the content starts at the top of the window instead of under the title bar; it moves under the bar at the refresh where one of them shows |
| `band` | `true` | the red strip that appears under the title bar when your addon has a serious problem, see [band](../reference/elements.md#band); `false` leaves it out |
| `attach` | | keeps the window against another frame, see [Attaching to another frame](#attaching-to-another-frame) |
| `close` | `true` | `false` builds the title bar without a close button: the window has no `close` and only `Hide` closes it |
| `header` | `true` | a title bar with a close button; `false` gives a bare window |
| `buttons` | | a list of extra header buttons, each with the fields of a `button`, or of an `icon` when it has `icon`; `kind = "medal"` makes it a [medal](../reference/elements.md#medal) as high as the title bar |
| `layout` | `"VERTICAL"` | how the elements are placed, see [Layouts](#layouts) |
| `spacing`, `columns`, `wrap` | the skin's for `spacing` and `columns`; for `wrap`, the `width` of the container minus its padding on both sides, or the skin's 320 when it has no `width` | the gap between elements, the columns of `GRID`, the width where `FLOW` goes to the next line |
| `padding` | the skin's | the margin inside the window |
| `width`, `height` | the content | a fixed size; without them, the window fits its content |
| `minWidth` | | the smallest width when the window fits its content |
| `point` | `{ "CENTER" }` | the first position: `{ point, relativeTo, relativePoint, x, y }`; after that, the window stays where the player moves it |
| `move` | `"ALWAYS"` | how the player moves it, see [Moving](#moving) |
| `combat` | | `"HIDE"` hides it during combat, `"FADE"` dims it; a window that holds a secure element is not hidden by `"HIDE"`, use `"FADE"` for it |
| `shown` | `true` without header, `false` with | shows the window at once; a window with a header stays hidden until `win:Open()` |
| `hidden` | | `true`, or a function that returns it, hides the window at every refresh; `false` never shows a window the player closed |
| `escape` | the value of `header` | **Esc** closes the window |
| `onResize` | | gives the window a resize grip in its bottom right corner, see [Resize grip](#resize-grip) |
| `onResized` | | called when the player lets go of the resize grip |
| `scroll` | `"NONE"` | see [Scrolling](#scrolling) |

`subtitle`, `version`, `search`, `portrait` and `flushHead` act only on a window with a title bar.

| Method | Effect |
| --- | --- |
| `win:Open()`, `win:Close()`, `win:Toggle()` | show, hide, or switch; in combat they act at once, except for a window that holds a secure element or has `combat = "HIDE"`: it waits for the end of the fight, and only the last request counts (three `Toggle` in combat make one change) |
| `win:SetTitle(text)` | a new title, also when the window was created with a translation key |
| `win:SetShaded(state)` | `true` keeps only the title bar, `false` shows the content again; it does nothing on a window without a header |
| `win:InnerWidth()` | the width between the window's margins, without the scroll bar: the width of its content, or more when the title bar needs more room |
| `win:Add(kind, fields)` | adds an element and returns it |
| `win:Clear()` | removes every element, with their timers and keyboard shortcuts |
| `win:Children()` | the list of its elements |
| `win:SetOrientation(layout)` | another layout, one of those of [Layouts](#layouts) |
| `win:Layout()` | places the elements again |
| `win:Refresh()` | redraws the title and every element |
| `win:SetPortraitUnit(unit)` | with `matter = "portrait"`: shows the face of `unit` (`"player"`, `"target"`, `"npc"`...) in the round portrait. The face is taken when you call it: call it again when the unit changes, for instance each time the player talks to another merchant |
| `win:SetHoles(frames)` | lets the mouse through the window over `frames`, a list of frames inside the window: over them, a click or a hover reaches what lies behind the window, the game world for instance. Everywhere else the window still takes the mouse: a click brings it to the front and a drag moves it. The holes follow their frames when these move, change size, show or hide; a hidden frame makes no hole. The frames between a hole and the window stop taking the mouse until the next call. `nil` or an empty list closes every hole. Returns the window. Pair it with `passive` tabs ([iconTabs](../reference/elements.md#icontabs), [tabRow](../reference/elements.md#tabrow)): they answer the mouse through the hole |

`win.body` is the frame that holds the elements. With a header, `win.head` is the title bar, `win.title` its text, `win.close` the close button and `win.headButtons` the list of your extra header buttons. A bare window has none of these but `win.body`. Your header buttons are refreshed once per refresh. A skin can leave the close button out (`header.close.show`) or move it (`header.close.y`); the header buttons then start at the edge of the header.

The position of each window is saved for the account, and the window opens there next time. When the player ticks **Lock positions** under **Esc → EbonAPI**, tab **EbonAPI**, box **Layout**, no window moves.

#### Resize grip

```lua
local win = api:Window("bag", {
  text = "Bag",
  onResize = function(window, dx, dy) previewSize(dx, dy) end,
  onResized = function(window) saveSize() end,
})
```

A window with `onResize` gets a small grip in its bottom right corner. The Kit does not change the size itself: it tells you how far the player pulled, and you decide what that means, such as one more column for each 34 pixels.

- `onResize(window, dx, dy)` is called while the player drags the grip, only when the mouse moved. `dx` and `dy` are the pixels pulled since the press, not since the last call. A positive value makes the window larger.
- One drag changes one direction: the first pixels decide between the width and the height, and the other value stays at 0 until the player lets go.
- `onResized(window)` is called once when the player lets go, or when the window closes during the drag.
- During the drag, the top edge stays in place, with the left edge when the player pulls sideways and the right edge when the player pulls up or down. A window attached to another frame gets its own points back when the player lets go, before `onResized`.
- The grip hides while the window is shaded. Its look comes from the skin parameters `kit.grip.*`.

#### Layouts

| `layout` | Places the elements |
| --- | --- |
| `"VERTICAL"` | one under the other; the default of windows, groups, panels and tab pages |
| `"HORIZONTAL"` | side by side; the default of `bar` |
| `"GRID"` | in rows of `columns`; each column is as wide as its widest element; the default of `grid` |
| `"FLOW"` | side by side, going to the next line past `wrap` pixels, or past the width of the container (the skin's 320 when it has no `width`) |
| `"NONE"` | not at all: place each element with its `point`, and give the container a `width` and a `height`, since it does not grow to fit them |

A `layout` is accepted on a `bar`, `grid`, `group`, `panel` and window.

#### Moving

| `move` | The player moves the window |
| --- | --- |
| `"ALWAYS"` | by dragging it |
| `"SHIFT"` | by dragging it with **Shift** held |
| `"HANDLE"` | only by a `handle` element placed in it |
| `"NONE"` | never |

A window that holds a secure element does not move during combat. A `handle` element moves its window with a left-button drag, unless **Lock positions** is ticked or the window has `move = "NONE"`.

#### Search in the title bar

```lua
local filter = ""
local win = api:Window("Bag", {
  text = "Bag",
  search = {
    hint = "Search an item",
    get = function(window) return filter end,
    onInput = function(window, text)
      filter = text
      window:Refresh()
    end,
  },
})
```

A magnifying glass sits at the end of the title bar away from the close button (skin parameter `kit.search.icon`). A click on it opens the search field, which slides out toward the header buttons while the title fades. A second click, or **Esc**, empties the field and closes it. The field also closes when the player clicks elsewhere while it is empty.

| `search` field | Effect |
| --- | --- |
| `onInput` | needed: `function(window, text)`, with the whole text, each time the player changes it; also with `""` when closing empties a field that held text |
| `get` | `function(window)` that returns the text the field holds, read at every refresh while the player is not typing in it; a text that is not empty opens the field |
| `hint` | the grey text of the empty field and the tooltip of the magnifying glass: a text, or a function that returns it; it is looked up in the translations of your addon and shown as it is when there is none |

#### Attaching to another frame

```lua
local notes = api:Window("Notes", {
  text = "Notes",
  attach = { frame = CharacterFrame, side = "RIGHT", gap = 4, ancestor = CharacterFrame },
})
```

| `attach` field | Default | Effect |
| --- | --- | --- |
| `frame` | | needed: the frame the window stays against |
| `side` | `"LEFT"` | `"LEFT"` or `"RIGHT"`: the side of `frame` where the window sits |
| `gap` | `0` | the space in pixels between `frame` and the window |
| `inside` | `false` | `true` places the window inside `frame`, against its `side` edge, instead of beside it |
| `insets` | | with `inside`: `{ left = n, right = n, top = n, bottom = n }`, the margins in pixels between the window and the edges of `frame`; each one may be left out |
| `anchor` | `frame` | with `inside`: another frame whose edges the window follows instead of those of `frame` |
| `ancestor` | | a frame the window stays drawn just above, even when that frame comes to the front; `false` is the same as none |

An attached window keeps its own width and takes the height of `frame` (of `anchor` with `inside`, less the margins). It shows and hides with `frame`: when `frame` closes, the window closes too, and it comes back with `frame` unless the player closed it. The player cannot drag it, `point` is not used and its position is not saved.

Beside `frame`, the window is drawn above the usual game windows, or just above `ancestor` when you give one; and `frame` can no longer be dragged so far that the window leaves the screen. Inside `frame`, the window is drawn just above `frame`, or above `ancestor`.

### Elements

```lua
local button = win:Add("button", { key = "REFRESH", onClick = refresh })
local label = api:Create("text", MyAddonFrame, { key = "READY" })
```

- `container:Add(kind, fields)` adds an element to a window, a `group`, a `panel`, a `bar`, a `grid` or a tab page, and places it. These are the containers.
- `api:Create(kind, parent, fields)` creates an element on any frame. You place it, with `point` or with the frame's own methods. When `parent` is a Kit container, it behaves like `Add`.
- `api:Elements()` lists the kinds, 64 today. Each one is described in [Elements](../reference/elements.md).

The Kit also ships nine ready-made pieces for build and echo windows: echo tile, affix tile, affix slot, check box, weight row, code box, build card, build row and rail disc. Like the other elements, you create them with `api:Create` on any frame and place them yourself, and they draw the same way under every skin. Their fields are described in [Pieces](../reference/elements.md#pieces).

### Marks on buttons

Two helpers draw a small animated mark on a button you already have. They draw only under a skin that provides the mark (today, Azeroth); under any other skin they do nothing.

| Call | Returns | What it does |
| --- | --- | --- |
| `EbonAPI.BuildMark.attach(button, anchor?, size?, ticks?, quarters?, rise?)` | the mark | prepares the button for a build mark; `size` is 32 by default; `ticks` and `quarters` draw a ring of four colors, `rise` closes it slowly, see [BuildMark](../reference/elements.md#buildmark) |
| `EbonAPI.BuildMark.burst(button)` | nothing | plays one flash, then the ring goes away |
| `EbonAPI.BuildMark.fill(button, part)` | nothing | closes the ring only up to `part` (`0` to `1`), to show progress |
| `EbonAPI.BuildMark.set(button, selected, active)` | `true`, or `false` if the button was not attached or the skin has no mark | shows the build as selected, active, both or neither |
| `EbonAPI.BuildMark.state(button)` | `selected, active` | the last state set, `false, false` if none |
| `EbonAPI.EchoMark.attach(button, anchor?, size?, icon?)` | the mark | prepares the button for an echo mark |
| `EbonAPI.EchoMark.set(button, role)` | `true`, or `false` if the button was not attached or the skin has no mark | `role` is `"want"`, `"drop"` or `nil` to clear |
| `EbonAPI.EchoMark.role(button)` | the role or `nil` | the last role set |

Any other `role` raises `EbonAPI: EchoMark.set: role expects want, drop or nil, got <value>`.

#### Fields every element takes

| Field | Effect |
| --- | --- |
| `text` | the text shown: a string, or a function that returns it |
| `key` | a translation key, used instead of `text` |
| `tip` | the tooltip: a text, or `function(lines, element)` that fills it |
| `tipKey` | a translation key, for the tooltip text; a key missing from your texts is reported once and only the title shows |
| `link` | an item or spell link: hovering shows the game's tooltip |
| `hidden`, `disabled` | `true`, or a function that returns it; a function that returns `nil` means visible, or enabled. an element that cannot be greyed, such as `heading`, `text`, `status`, `bar`, `grid`, `group`, `panel`, `tabs` or a window, refuses `disabled` |
| `badge` | a small mark on the corner: a text, a number, `true` for a dot |
| `width`, `height` | a fixed size |
| `point` | `{ point, relativeTo, relativePoint, x, y }`; used when you create the element with `api:Create` on your own frame, or in a container whose layout is `NONE`; the other layouts place the element themselves |

`onClick` and `shortcut` belong to 15 kinds: `button`, `secure`, `icon`, `slot`, `round`, `medal`, `picture`, `handle`, `card`, `cardHeader`, `echoTile`, `railDisc`, `emblem`, `tabs` and `itemCell`. `menu` belongs to 8 of them, where a right-click opens it: `button`, `secure`, `icon`, `slot`, `round`, `handle`, `card` and `cardHeader`; and to `list`, `tree` and `table`, whose rows open it. Any other kind refuses these fields. An `echoTile`, an `itemCell` or a `railDisc` opens a menu through its `onClick`: when `mouseButton` is `"RightButton"`, call `api:OpenMenu(items)`, see [Menus](#menus). Most kinds call `onClick` as below; `emblem` and `tabs` give other arguments, listed in their section of [Elements](../reference/elements.md). The elements that hold a value (`toggle`, `range`, `select`, `color`, `input`) report changes through `onChange` instead. (`link` works on every kind.)

| Field | Effect |
| --- | --- |
| `onClick` | `function(element, mouseButton)` |
| `menu` | the menu opened by a right-click: a list of items, or a function that returns it; see [Menus](#menus) |
| `shortcut` | the id of a keyboard shortcut that clicks the element, see [Keyboard shortcuts](#keyboard-shortcuts) |
| `link` | **Shift**-click pastes the link into chat |

A function given as `text`, `hidden`, `disabled`, `badge` or as a value to read is called again at every refresh. Data you set by hand, such as the items of a list, stay as you set them unless you gave a function for them. Callbacks receive the element first. When one of your functions raises an error, EbonAPI reports it in the game's error display and carries on.

A `tip` function gets a `lines` object:

```lua
win:Add("button", {
  key = "ASHES",
  tip = function(lines, element)
    lines:Add(L.SOUL_ASHES, "heading")
    lines:Pair(L.SPENDABLE, 1200)
    lines:Add(L.CLICK_REFRESH, "muted", true)
  end,
})
```

`lines:Add(text, color?, wrap?)` adds a line in the color `color` (`"text"` by default); `true` as `wrap` lets a long line break. `lines:Pair(left, right, leftColor?, rightColor?)` adds two texts on one line, `"text"` on the left and `"muted"` on the right by default. Colors are palette names, such as `"heading"`, `"text"` or `"muted"`; the full list is in [Skin parameters](../reference/skin-parameters.md#palette). An unknown color raises an error; inside a `tip` function, it is reported in the game's error display. The title of the tooltip is the text of the element.

#### Icon buttons

A `button` with `glyph` is a square button with only an icon, no text. Use a `tip` so the player knows what it does. The names and all the fields are in [button](../reference/elements.md#button).

```lua
win:Add("button", { glyph = "plus", tip = "Add", onClick = addEcho })
win:Add("button", { glyph = "import", tip = "Import", onClick = importBuild })
```

#### Refreshing

Every element has `Refresh()`, `SetBadge(text)` and `Owner()`. `element:Refresh()` reads its functions again and redraws it. `element:SetBadge(text)` sets the mark on its corner; `nil` or `""` removes it. `element:Owner()` returns the name of your addon. `api:RefreshUI()` refreshes every element of your addon. EbonAPI does it for you at `READY` and when the language or the interface scale changes; after that, call `Refresh` when your data changes.

### Scrolling

`api:Window`, `group` and `panel` take a `scroll` field; any other kind refuses it:

| `scroll` | Effect |
| --- | --- |
| `"NONE"` | no scrolling: the container grows with its content; the default |
| `"VERTICAL"` | a bar on the right, the mouse wheel scrolls up and down |
| `"HORIZONTAL"` | a bar at the bottom, the mouse wheel scrolls sideways |
| `"BOTH"` | both bars; the wheel scrolls up and down, **Shift** + wheel sideways |

With a vertical bar, the container is `height` pixels high, or the skin's height when you give none: 240 pixels in the default skin. With a horizontal bar, it is `width` pixels wide, or the skin's width: 320 pixels in the default skin. In the other direction it fits its content. When a scrolled area reaches its end, the wheel scrolls the container around it. Lists, trees, tables, `api:CopyBox` and the choices of a dialog scroll on their own.

```lua
local log = win:Add("group", { key = "LOG", scroll = "VERTICAL", height = 160 })

for index = 1, 40 do
  log:Add("text", { text = string.format(L.LINE, index) })
end
```

An area that holds a secure element does not scroll during combat.

### Dialogs

```lua
api:Dialog({
  titleKey = "RENAME_TITLE",
  textKey = "RENAME_TEXT",
  input = L.FROSTFIRE,
  maxLetters = 32,
  acceptKey = "RENAME",
  cancelKey = "CANCEL",
  onAccept = function(name)
    api:Print(string.format(L.RENAMED, name))
  end,
})
```

| Field | Effect |
| --- | --- |
| `title`, `titleKey` | a title above the text |
| `text`, `textKey` | the question |
| `accept`, `acceptKey` | the label of the accept button, `OK` in the player's language by default; **Enter** in the text field accepts too |
| `cancel`, `cancelKey` | the label of the cancel button; without it, there is no cancel button |
| `input` | a text field, filled with this text |
| `maxLetters` | the longest text the field accepts |
| `choices` | a list to choose from: `{ text = ..., value = ... }` or `{ key = ..., value = ... }`; a choice without `value` is not selected at first; the accept button stays grey until a row is clicked, or until `value` matches a choice; the list scrolls past 6 rows in the default skin |
| `value` | the choice selected at first |
| `content` | `function(box)`, called at every opening, after the text and before the choices, the field and the buttons; `box` is an empty vertical container of the Kit (`box:Add(kind, fields)`, `Clear`, `Children`, `Layout`), kept as `EbonAPIKitDialog.content`; an element added without `width` is as wide as the dialog inside its margins; the dialog is as tall as the text, the box and the buttons together, and follows the box when an element in it changes its height, such as a tree that opens; an error in the function is reported and the dialog opens anyway; anything else than a function raises an error. A dialog with `content` takes the rich presentation, below |
| `danger` | `true` gives the accept button the skin's danger tone (`kit.dialog.danger.color` and `.border`), for a choice that cannot be undone; the cancel button keeps its look, and the next dialog without `danger` takes the tone off |
| `onAccept` | `function(value)`: the typed text, the chosen value, or `nil` (also for a chosen choice that has no `value`) |
| `onCancel` | `function(value)`, called by the cancel button, by **Esc**, and when another dialog opens, with the same `value` each time: the typed text, else the chosen value, else `nil` |

**Rich presentation.** A dialog with `content` is `kit.dialog.wide` pixels wide (440 in the default skin) instead of `kit.dialog.width` (320), with margins of `kit.dialog.rich.padding` (16) and gaps of `kit.dialog.rich.spacing` (10). Its title and its text start on the left, in the font, color and alignment of `kit.dialog.rich.title.*` and `kit.dialog.rich.text.*`: a large title in the heading color, then a small muted text in the default skin; an empty text takes no room. The buttons sit on the right, accept last, cancel on its left. A dialog without `content` keeps its centered look.

One dialog shows at a time: opening another one cancels the first. **Esc** cancels the dialog. Three shortcuts cover the common cases:

| Method | Shows |
| --- | --- |
| `api:Confirm(text, onYes, onNo)` | **Yes** and **No**, in the player's language |
| `api:Prompt(text, default, onAccept, onCancel)` | a text field with **OK** and **Cancel** |
| `api:Copy(text, title)` | nothing when the client can copy by itself: `text` goes straight to the clipboard. Otherwise the `api:CopyBox` dialog |
| `api:CopyBox(text, title)` | `title` as the question, then `text` selected in a field the player cannot edit, with `Press Ctrl+C to copy.` and a **Close** button |

### Menus

```lua
api:OpenMenu({
  { title = true, key = "ROUTE_TITLE" },
  { key = "SHOW_MAP", onClick = function(item) showMap() end },
  { key = "SHARE", disabled = not api:IsChannelJoined() },
  { key = "OPACITY", range = { min = 0, max = 1, step = 0.05, value = 0.8, percent = true },
    onChange = function(value, item) setOpacity(value) end },
})
```

`api:OpenMenu(items, anchor?)` opens the menu under `anchor`, as wide as `anchor`, or at the cursor. Without `anchor`, a menu already open closes first, so a second call elsewhere opens the menu at the new place of the cursor. It returns `true`, or `false` when `items` is not a table. An element's `menu` field opens the same menu on a right-click.

A click outside the menu, with any mouse button, closes it, and the click still reaches what is under the cursor. A click on `anchor` is left to `anchor`, so the button that opened the menu closes it. The click that opened the menu, and a drag that starts in the menu, close nothing.

| Item field | Effect |
| --- | --- |
| `text`, `key` | the label |
| `onClick` | `function(item)`, then the menu closes |
| `checked` | marks the current choice |
| `tip` | the text of the tooltip of the item |
| `title` | `true` makes the line a title that cannot be clicked |
| `disabled` | greys the line; a click does nothing and the menu stays open |
| `range` | a slider in the line: `min`, `max`, `step`, `value`, `percent`, `format` |
| `onChange` | `function(value, item)`, when the slider of `range` moves |

### Notifications

```lua
api:Notify(L.ROUTE_SAVED, { duration = 6, onClick = function() win:Open() end })
```

`api:Notify(text, fields?)` shows a notification at the top of the screen and returns it. Notifications shown together stack under each other, the oldest at the top. A click closes it and calls `onClick`; otherwise it fades out after `duration` seconds. Give `error = true` when the text reports a failure: it is then not shown, and nothing is returned, when the player has turned **Show errors** off.

| Field | Default |
| --- | --- |
| `title` | your addon name |
| `icon` | your addon's icon, see [Connecting your addon](connection.md) |
| `duration` | the skin's, 4 seconds by default |
| `onClick` | `function()`, called after the click closed it |
| `sound` | a game sound name, played when it appears |

### Keyboard shortcuts

```lua
win:Add("button", { key = "REFRESH", shortcut = "REFRESH", onClick = refresh })
win:Add("shortcut", { key = "REFRESH_KEY", target = "REFRESH" })
```

`shortcut` is an id of letters, digits and `_`. An element with `shortcut = "REFRESH"` is clicked when the player presses the keyboard key bound to `REFRESH`. The `shortcut` element needs a `target`, the id of the element it binds, and lets the player choose that key: a click, then the key, with **Alt**, **Ctrl** or **Shift** if wanted. A right-click removes the key, **Esc** cancels.

The `shortcut` element reads `Refresh key: None` while no key is set, and `Press a key...` while it waits. A key pressed with modifiers is saved in the order **Alt**, **Ctrl**, **Shift**, then the key.

`api:GetShortcut(id)` returns the keyboard key, such as `"CTRL-K"`, or `nil`. `api:SetShortcut(id, key)` binds a keyboard key from your code; `nil` removes it; it returns `true` when the key was saved. Shortcuts are saved for the account and applied out of combat.

### Drag and drop

A `list` or `tree` item can be dragged when it has a `drag` value, and so can a `slot`, a `card` or a `cardHeader` with `drag`; a `drag` of `false` or `nil` means it cannot be dragged, and a disabled `card` or `cardHeader` cannot be dragged either. A small box with the text of the source follows the cursor; for a `card`, its title. The click that ends the drag of a `cardHeader` does not reach its `onClick`. An element of the same addon with an `onDrop` field receives it:

```lua
local routes = win:Add("list", {
  items = { { key = "FROSTFIRE", drag = "frostfire" }, { key = "ASHFALL", drag = "ashfall" } },
})

win:Add("slot", {
  key = "DROP_HERE",
  onDrop = function(element, payload, source, item)
    api:Print(string.format(L.ROUTE_DROPPED, tostring(payload)))
  end,
})
```

`onDrop(element, payload, source, item)` gets the dragged value, the element it came from and, for a list, the item under the cursor. Dropping an element on itself does nothing. A `slot` also takes what the game cursor holds, such as an item or a spell from the spellbook: `onDrop` then gets `{ kind, id, detail }`, the values of the game's `GetCursorInfo`, as `payload`, with `nil` as `source` and `item`. A `slot` without `onDrop` leaves the object on the cursor.

### Combat

The game forbids changing secure buttons during combat. EbonAPI keeps to that rule:

- `secure` elements, and `icon` elements with a `spell`, `item` or `macro`, cannot be created during combat: that is a contract error.
- Changing their action, greying them, showing or hiding them, and placing the elements of a window that holds one wait until the fight ends.
- `api:AfterCombat(fn)` runs `fn` now when out of combat and returns `true`; during combat, it runs `fn` when the fight ends and returns `false`. An error in `fn` goes to the game's error display and never reaches the caller.
- `win:Open()`, `win:Close()` and `win:Toggle()` wait for the end of the fight only for a window that holds a secure element or has `combat = "HIDE"`.

```lua
api:AfterCombat(function()
  win:Add("secure", { key = "HEARTHSTONE", item = "Hearthstone" })
end)
```

## Events

The Kit emits no event.

## API

| Method | Arguments | Returns | Raises when |
| --- | --- | --- | --- |
| `api:Window(id, fields?)` | id, fields | the window | id not made of letters, digits and `_`; fields not a table; a field that is refused, see [Errors](#errors) |
| `api:Create(kind, parent?, fields?)` | kind, frame, fields | the element | unknown kind; fields not a table; a field that is refused, see [Errors](#errors); secure element during combat |
| `container:Add(kind, fields)` | kind, fields | the element | as `api:Create` |
| `container:Clear()` | | the container | |
| `container:Children()` | | the list of its elements | |
| `container:SetOrientation(layout)` | layout | the container | layout is not one of the five |
| `container:Layout()` | | the container | |
| `win:Open()`, `win:Close()`, `win:Toggle()` | | the window | |
| `win:SetTitle(text)` | text | the window | |
| `win:SetShaded(state)` | `true` or `false` | the window | |
| `win:InnerWidth()` | | a number | |
| `win:Refresh()` | | the window | |
| `element:Refresh()` | | the element | |
| `element:SetBadge(text)` | text, number, `true` or `nil` | the element | |
| `element:Owner()` | | the name of your addon | |
| `api:Elements()` | | sorted list of the kinds | |
| `api:RefreshUI()` | | | |
| `api:Dialog(fields)` | fields | the dialog | fields not a table; a choice that is not a table; `content` that is not a function |
| `api:Confirm(text, onYes?, onNo?)` | text, functions | the dialog | |
| `api:Prompt(text, default?, onAccept?, onCancel?)` | text, text, functions | the dialog | |
| `api:Copy(text, title?)` | text, title | `true` when the text is in the clipboard, `false` when the `api:CopyBox` dialog was opened | |
| `api:CopyBox(text, title?)` | text, title | the dialog | |
| `api:OpenMenu(items, anchor?)` | list of items, frame | `true`, or `false` when items is not a table | |
| `api:Notify(text, fields?)` | text, fields | the notification | fields given and not a table |
| `api:GetShortcut(id)` | id | the keyboard key, or `nil` | |
| `api:SetShortcut(id, key)` | id, keyboard key or `nil` | `true` when saved | id not made of letters, digits and `_` |
| `api:AfterCombat(fn)` | function | `true` when run now, `false` when waiting for the end of combat | fn is not a function |

### Errors

These are raised as written, with your addon's name in place of `MyAddon`:

- `EbonAPI: MyAddon: api:Window expects an id of letters, digits or _, got <id>`, and the same text with `api:SetShortcut`.
- `EbonAPI: MyAddon: api:Window expects a table, got <type>`
- `EbonAPI: MyAddon: scroll expects NONE, VERTICAL, HORIZONTAL or BOTH, got <value>`
- `EbonAPI: MyAddon: unknown element "<kind>" (known: <the 64 kinds>)`
- `EbonAPI: MyAddon: element "<kind>" expects a table, got <type>`
- `EbonAPI: MyAddon: a secure element cannot be created during combat`
- `EbonAPI: MyAddon: SetOrientation expects VERTICAL, HORIZONTAL, GRID, FLOW or NONE, got <value>`
- `EbonAPI: MyAddon: layout expects VERTICAL, HORIZONTAL, GRID, FLOW or NONE, got <value>`
- `EbonAPI: MyAddon: element "<kind>" does not scroll, it does not accept scroll`
- `EbonAPI: MyAddon: element "<kind>" does not handle <onClick, menu or shortcut>`
- `EbonAPI: MyAddon: element "<kind>" cannot be disabled`
- `EbonAPI: MyAddon: <field> expects a function, got <value>`, for `preClick` and every field named `on` followed by a capital, such as `onClick`
- `EbonAPI: MyAddon: <field> expects a number, got <value>`, for `min`, `max`, `step`, `spacing`, `wrap`, `padding` and `columns`
- `EbonAPI: MyAddon: columns expects a whole number of at least 1, got <value>`
- `EbonAPI: MyAddon: step expects a number above 0, got <value>`
- `EbonAPI: MyAddon: range expects min lower than max, got min <a> and max <b>`
- `EbonAPI: MyAddon: frame expects flat, small or large, got <value>`
- `EbonAPI: MyAddon: <tip or link> expects a string or a function, got <value>`
- `EbonAPI: MyAddon: tipKey expects a string, got <value>`
- `EbonAPI: MyAddon: color expects a palette color, got <value> (known: <the palette colors>)`
- `EbonAPI: MyAddon: name expects a frame name of letters, digits or _, got <value>`
- `EbonAPI: MyAddon: the frame name "<name>" is already used`
- `EbonAPI: MyAddon: shortcut expects an id of letters, digits or _, got <value>`
- `EbonAPI: MyAddon: shortcut expects a target, the shortcut name of the element it binds, got <value>`
- `EbonAPI: MyAddon: api:Dialog choices expects tables with text and value, got <value> at <index>`
- `EbonAPI: MyAddon: api:Notify expects a table, got <type>`
- `EbonAPI: MyAddon: api:Dialog expects a table, got <type>`
- `EbonAPI: MyAddon: api:Dialog content expects a function, got <type>`
- `EbonAPI: MyAddon: maxRows expects a number, got <value>`
- `EbonAPI: MyAddon: maxRows expects a whole number of at least 1, got <value>`
- `EbonAPI: MyAddon: size expects small, medium or large, got <value>`
- `EbonAPI: MyAddon: border expects a palette color, got <value> (known: <the palette colors>)`
- `EbonAPI: MyAddon: list item tag expects a text or a number, got <value>`
- `EbonAPI: MyAddon: list item tagColor "<name>" is not a palette color (known: <the palette colors>)`
- `EbonAPI: MyAddon: api:AfterCombat expects a function, got <type>`

All of them are listed in [Errors](../reference/errors.md#kit).

## Limits

| | Value |
| --- | --- |
| Window and shortcut ids | letters, digits and `_` |
| Element kinds | the 64 that `api:Elements()` lists, described in [Elements](../reference/elements.md) |
| `layout` | `VERTICAL`, `HORIZONTAL`, `GRID`, `FLOW`, `NONE` |
| `move` | `ALWAYS`, `SHIFT`, `HANDLE`, `NONE` |
| `combat` | `HIDE`, `FADE` |
| `scroll` | `NONE`, `VERTICAL`, `HORIZONTAL`, `BOTH` |
| Dialogs | one at a time |
| Notifications | no limit; they stack |

Sizes, gaps and colors come from the player's skin: see [Skin parameters](../reference/skin-parameters.md#kit).

!!! tip "🎮 Try it"
    Open the window of the quick example, then pick another **Active skin** under **Esc → EbonAPI**, tab **EbonAPI**, box **Skin**, and press **Reload the interface**: your window takes the new look.

## See also

- [Elements](../reference/elements.md) for the fields and methods of each kind.
- [Minimap button](minimap.md) for your button around the minimap.
- [Interface](interface.md) for your settings in the EbonAPI window.
- [Errors](../reference/errors.md#kit) for the messages of the Kit.
