# 🪟 Interface

One window for EbonAPI and the addons that use it, and one set of appearance parameters every addon can follow.

## What it does

- EbonAPI has its own window: one tab per addon, pages with titled boxes of settings that the player shows as a list, a mosaic, a deck or flip cards, and a search box that finds an option by its name or its tooltip.
- EbonAPI's own settings live there: the appearance, the connected addons and the modules (the **Enabled** box of a module and the game's own addon list are one and the same state), the performance page and the problems. There are no slash commands. Players open the window from the game menu (**Esc → EbonAPI**), from **Interface → AddOns → EbonAPI**, or from the EbonAPI minimap button.
- Your addon can hand all of its interface, or only part of it, to EbonAPI: describe the settings in an options table and EbonAPI draws them in its window. Your addon keeps its logic.
- Your addon can also keep its own interface and read EbonAPI's appearance parameters, with values of its own.
- To build that interface, the [Kit](kit.md) gives you windows and elements that follow the player's skin.

EbonAPI imposes how options are written, not which options you offer.

## Quick example

Settings drawn by EbonAPI, in the EbonAPI window:

```lua title="MyAddon.lua"
local api = EbonAPI:NewAddon("MyAddon", 1, 0)
local db = api:DB({ account = { sounds = true, volume = 0.5, mode = "fast" } })
local L = api:Locale({
  enUS = { SOUNDS = "Play sounds", VOLUME = "Volume", MODE = "Mode", FAST = "Fast", SAFE = "Safe" },
  frFR = { SOUNDS = "Jouer les sons", VOLUME = "Volume", MODE = "Mode", FAST = "Rapide", SAFE = "Sûr" },
})

api:Options({
  type = "group",
  name = "MyAddon",
  get = function(info)
    return db.account[info[#info]]
  end,
  set = function(info, value)
    db.account[info[#info]] = value
  end,
  args = {
    sounds = { type = "toggle", order = 1, name = function() return L.SOUNDS end },
    volume = {
      type = "range", order = 2, name = function() return L.VOLUME end,
      min = 0, max = 1, step = 0.05, isPercent = true,
    },
    mode = {
      type = "select", order = 3, name = function() return L.MODE end,
      values = function() return { fast = L.FAST, safe = L.SAFE } end,
    },
  },
})
```

Your own window, following the appearance the player chose:

```lua title="MyAddon.lua"
local api = EbonAPI:NewAddon("MyAddon", 1, 0)
local frame = CreateFrame("Frame", "MyAddonFrame", UIParent)

frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })

api:SetParameter("accent", 0x3FA7F5)

local function rgb(color)
  return math.floor(color / 65536) / 255, math.floor(color / 256) % 256 / 255, color % 256 / 255
end

local function paint()
  local r, g, b = rgb(api:GetParameter("background"))

  frame:SetBackdropColor(r, g, b, api:GetParameter("opacity"))
  frame:SetBackdropBorderColor(rgb(api:GetParameter("accent")))
  frame:SetScale(api:GetParameter("scale"))
end

api:On("PARAMETER_CHANGED", paint)
paint()
```

## How it works

**Two cases, not to be confused.**

```mermaid
flowchart LR
  A[Your addon] -->|api:Options| W[EbonAPI window]
  A -->|api:GetParameter| O[Your own window]
  W -->|EbonAPI decides| X[EbonAPI's appearance]
  O -->|you decide| Y[player's choice, else your value, else the skin's]
```

- **In the EbonAPI window, EbonAPI decides.** Every page, yours included, follows EbonAPI's appearance. The values your addon set with `api:SetParameter` do not apply there.
- **In your own window, you keep control.** `api:GetParameter(name)` returns the player's choice when there is one, otherwise your own value, otherwise the value of the player's skin. The player has the last word.

### Parameters

EbonAPI offers these parameters. The player sets them in the EbonAPI window, tab **EbonAPI**; the **Defaults** button gives every parameter its default back, and your values apply again. The defaults below are those of Azeroth, the default skin; each [skin](skins.md) gives its own.

| Name | Kind | Default | Range |
| --- | --- | --- | --- |
| `background` | color `0xRRGGBB` | `0x000000` | any color |
| `accent` | color `0xRRGGBB` | `0xFFD100` | any color |
| `scale` | number | `1` | `0.2` to `1.4` |
| `opacity` | number, background alpha | `1` | `0.25` to `1` |
| `shadow` | number, shadow under windows | `0.5` | `0` to `1` |
| `corners` | whole number | `0`, sharp | `0` to `16`, softer as it grows |
| `tabs` | `"LEFT"` or `"RIGHT"`, the side of the tabs or of the medals | `"LEFT"` | |
| `locked` | boolean, window positions locked | `false` | |

The player's choices are saved for the account. Your own values are not saved: set them at every load, before you draw. `api:SetParameter(name, nil)` removes yours.

With Azeroth, the medals of the EbonAPI window stand on the right until the player chooses a side, even though `tabs` is `"LEFT"`.

### The options table

The root is a group; its `args` table lists the options, each under a key of your choice that does not change between versions. EbonAPI knows the ten types below and the fields listed after them.

| Type | Draws | Specific fields |
| --- | --- | --- |
| `group` | a part of your page, or a titled box with `inline = true` | `args`, `inline`, `columns`, `align`, `icon`, `place`, `wide`, `banner`, `sum`; see [Boxes and cards](#boxes-and-cards) |
| `header` | a title across the page, its `name` | |
| `description` | a paragraph, its `name` | `fontSize`: `"small"`, `"medium"`, `"large"` |
| `toggle` | a check box | |
| `range` | a slider with its minimum, maximum and value | `min`, `max`, `softMin`, `softMax`, `step`, `isPercent`, `labelLeft` |
| `select` | a drop-down list | `values`, `sorting`, `labelLeft` |
| `color` | a color swatch | `hasAlpha` |
| `execute` | a button, or an arrow button with `arrow` | `func`, `arrow`, `labelLeft`, `buttonText` |
| `input` | a text field | `multiline` |
| `frame` | a free frame built by your `build` function, full page width | `build`, `height` |

- `range` needs `min` and `max`, with `min` below `max`. The slider shows `softMin` to `softMax` when you give them, and the value is always kept between `min` and `max`. `step` defaults to `0.01` with `isPercent`; otherwise to `1` when the slider's range is 10 or more wide, else `0.01`. The slider's range is `softMin` to `softMax` when you give them, otherwise `min` to `max`.
- `select` takes `values` as a table `{ key = text }`, or a function or method name returning one. The choices are sorted by text. With `sorting`, a list of keys (or a function that returns one), only those keys are shown, in that order.
- `input` with `multiline = true` is a box of several lines; give a number for the number of lines.
- `execute` with `arrow = "UP"` or `"DOWN"` is a small button that shows an arrow instead of its name, such as the buttons that move an entry of a list; its name and `desc` show in its tooltip, and the skin gives its look and size.
- A `group` with `columns`, a whole number, lays its options out in a grid: the cells fill row by row, each column is as wide as its widest option, and each option is centered in the height of its row. An option without `width` takes the width of its text there. `align = "CENTER"` centers the grid on the page or in the box; `"LEFT"`, the default, keeps it on the left. A grid wider than the page lays its options out like any page. A cell holds one option: a header, a description, a titled box or a multiline `input` cannot be in a grid, and descriptions stay in the tooltips.
- `toggle`, `range`, `select`, `color` and `input` need `get` and `set`, on themselves or on a parent group. `execute` needs `func`. `group` needs `args`.

Every option except `frame` requires `name`, and every option may declare `desc` (its tooltip), `order`, `width`, `disabled`, `hidden`, `arg`, `handler`, `row`, `column`, `indent` and `dock` (see [Rows and columns](#rows-and-columns)).

- `order` is a number, `100` when missing. Options with the same order are sorted by name.
- `width` is `"half"`, `"normal"` (the default), `"double"`, `"full"`, or a number of standard widths. A standard width is 170 pixels in the default skin.
- `get`, `set`, `func` and `handler` come from the nearest parent group that defines them when the option has none. `disabled` is read the same way. `hidden = true` on a group hides everything inside it.
- A field may be a literal value or a function. `get`, `set`, `func`, `disabled`, `hidden` and `values` may also be the name of a method of `handler`.
- `arg` is any value of yours; callbacks get it back as `info.arg`. `handler` is a table of your methods: a field given as a method name calls `handler[name](handler, info, ...)`.

Every callback receives an `info` table first. `info[1]`, `info[2]`, ... are the keys from the root down to the option, so `info[#info]` is the option's own key: that is how the quick example reads and writes the right entry of `db.account`. `info` also has the fields `option`, `options` (the root table), `arg`, `handler`, `type`, `uiType` (always `"dialog"`), and `uiName` and `appName` (both the addon name). A `set` callback receives the new value after `info`. A color `get` callback returns `r, g, b, a`; its `set` callback receives those four numbers after `info`.

**Layout.** The root of your table is your addon's tab. A group with `inline = true` is a titled box on your page. A group directly under the root, without `inline`, is a part of your page: the boxes it holds join the page, and the options it holds itself make one box with its name. When the skin keeps its tabs in a column, such a group is a tab under yours instead. Groups deeper than that are always titled boxes.

**Names.** A `name` is a string or a function. A string does not change. A function is called each time the page is drawn, so the name can follow your data; the quick example gives functions:

```lua
sounds = { type = "toggle", name = function() return L.SOUNDS end },
```

**Validation.** `api:Options` checks the whole table and raises with the path of the faulty option, such as `option "general.volume"`. See [Errors](../reference/errors.md#interface). EbonAPI keeps your table itself, not a copy, and does not check it again: a change you make later is not validated. Calling `api:Options` again replaces the table.

While a page is drawn, an option whose `get`, `desc`, `disabled` or `values` raises is left out and the error is reported; the rest of the page is drawn. A `set` or `func` that raises when the player uses the option is reported too.

**Refresh.** After the player changes an option or presses a button, EbonAPI draws the page again, so `hidden` and `disabled` follow. When your values change from elsewhere, call `api:RefreshOptions()`.

**Search.** The search box finds options by their name and their `desc`, whatever the case, in the tabs of every addon. When the name of a box matches, the whole box shows. Headers, descriptions and frames are not searched.

### Boxes and cards

The player shows a page as a list, a mosaic, a deck or flip cards. Each box of your page is then a card. These fields are optional:

| Field | On | Value | What it does |
| --- | --- | --- | --- |
| `icon` | a group | name of an icon of the game, or path of a texture | the picture of the card. Without it, the card shows the icon of the root group, else the one of your addon |
| `wide` | a box | boolean | the box needs the whole width of the page: in **Mosaic** and **Flip cards**, it opens larger |
| `sum` | a box | function | returns the text shown under the name of the closed card. Without it, EbonAPI writes the number of ticked boxes, the first value and the colors |
| `banner` | a box | boolean | the box is a message at the top of the page, not a card. Use it with `hidden` |
| `place` | a group under the root | `"tab"`, `"tool"` or `"section"` | `"tab"`: a tab of its own at the bottom of the window. `"tool"`: a medal at the side. `"section"`: one of several parts of a long page; a row of names switches between them, and the page shows one at a time |
| `note` | a `description` | boolean | the text is the note of the card, under its name, instead of a line of the box |
| `tuck` | any option | boolean | while it is disabled, the option is left out of the card instead of being gray |
| `signs` | a `select` | table, key to sign | the choices are small icons at the top of the card, not a list. A sign is a picture of `EbonAPI\Media\Signs`, such as `"Full"` and `"Compact"` |
| `around` | the root group | function | builds a frame around your page, see below |

```lua
sounds = {
  type = "group", inline = true, order = 1, name = function() return L.SOUNDS end, icon = "INV_Misc_Bell_01",
  sum = function() return db.account.sounds and L.ON or L.OFF end,
  args = {
    on = { type = "toggle", order = 1, name = function() return L.PLAY end },
    volume = { type = "range", order = 2, tuck = true, name = function() return L.VOLUME end, min = 0, max = 1, step = 0.05,
      disabled = function() return not db.account.sounds end },
  },
},
```

`around(parent, width, height)` is called once, the first time your page shows. It returns your frame, the width it keeps at the left and the height it keeps at the top. EbonAPI puts your settings in the room left. EbonBuilds uses it for its search bar and its grid of echoes.

These fields only change how the page looks. A skin that keeps its tabs in a column only reads `around` and the `icon` of the root group.

### Rows and columns

Options can share a line, and a page or a box can be split into two columns. `labelLeft` and `buttonText` change how one option is drawn; `row`, `column`, `indent` and `dock` place it; `columns` splits a page or a group.

- `labelLeft`, a boolean on `range`, `select` and `execute`: the name sits to the left of the control, on one line. Without it, the name stays above the control. Any other type refuses it.

  ```lua
  volume = { type = "range", order = 2, name = function() return L.VOLUME end, min = 0, max = 1, step = 0.05, labelLeft = true },
  ```

- `buttonText`, a string on `execute`: the text of the button when `labelLeft` is true. It must be a string, not a function.

  ```lua
  reset = { type = "execute", order = 9, name = function() return L.RESET end, labelLeft = true, buttonText = "Reset", func = resetAll },
  ```

- `row`, a string or a number, on an option: consecutive options with the same `row` sit on one line. An option without `row`, or a group, ends the line, and a group cannot have a `row`. The line is as tall as its tallest option; its sliders share the width left over; when the options are too wide for the page, the line wraps.

  ```lua
  posX = { type = "range", order = 4, row = "pos", name = function() return L.POS_X end, min = 0, max = 100, step = 1 },
  posY = { type = "range", order = 5, row = "pos", name = function() return L.POS_Y end, min = 0, max = 100, step = 1 },
  ```

- `dock = "bottom"`, on an option other than a group: the option leaves the flow and sits at the foot of the page, after the other options, with the usual gap of the skin below it. When the page is shorter than the window, the space between the content and the docked options stays empty; when it is taller (scrolling), they simply follow the content, without overlap. Docked options keep their `order`; consecutive ones with the same `row` and the same `dock` share a line, so `dock` works with `row`. In a page with `columns`, the docked options of each column follow that column.
- `dock = "center"`: the same, but the docked options sit in the middle of the room left below the other options, with as much empty space above them as below. A page that mixes both values places all its docked options as the first one asks. Any other value, or a group with `dock`, is rejected.
- `indent`, a positive whole number, on an option or a group: the option is moved right by that many levels, so a setting that depends on a toggle sits under it. A level is the skin parameter `page.indent` (pixels, 18 by default); the option, and its inline description, lose that width. It works in a column, in an inline group and in a `row` (each option of the line carries its own). Without `indent`, nothing changes. A page or a tab ignores it.

  ```lua
  sounds = { type = "toggle", order = 1, name = function() return L.SOUNDS end },
  volume = { type = "range", order = 2, indent = 1, name = function() return L.VOLUME end, min = 0, max = 1, step = 0.05 },
  ```

- `column`, 1 or 2, on an option or a group: the option goes in that column of its page or box.
- `columns`, 1 or 2, on the root or on a group: the page or the box has two columns. Its height is that of the taller column. When the page is too narrow, it falls back to one column.

  ```lua
  args = {
    sounds = { type = "toggle", order = 1, column = 1, name = function() return L.SOUNDS end },
    volume = { type = "range", order = 2, column = 2, name = function() return L.VOLUME end, min = 0, max = 1, step = 0.05 },
  },
  ```

  Put `columns = 2` next to `args` on the root or on the group that holds them.
- `width = "full"` on an inline group of a page or a box with two columns: the group takes the whole width, under both columns, whatever its `column`. Several such groups follow each other by `order`.

Here `columns` on a page or a group means the number of columns, 1 or 2. It is not the grid of cells described above for a group, which keeps its meaning.

## API

| Method | Arguments | Returns | Raises when |
| --- | --- | --- | --- |
| `api:Options(options)` | options table | the table | the table is not valid; the message names the option |
| `api:RefreshOptions()` | | | |
| `api:OpenOptions(key?)` | optional key of one of your groups | the window | called before `api:Options` |
| `api:GetParameter(name)` | parameter name | the value that applies to your addon | the name is unknown |
| `api:GetParameters()` | | a table, name to value | |
| `api:SetParameter(name, value)` | name, value or `nil` to remove yours | the value that applies, the player's when set | the name is unknown or the value out of range |
| `EbonAPI:OpenOptions(addon?, key?)` | optional addon and group | the window | the named addon has no options registered with `api:Options` |
| `EbonAPI:GetParameter(name)` | parameter name | the value in the EbonAPI window | the name is unknown |

`api:OpenOptions` opens the window on your tab. `EbonAPI:OpenOptions()` without an addon opens the EbonAPI page. The messages of the errors are in [Errors](../reference/errors.md#interface).

## Events

| Event | Arguments | Sticky | When |
| --- | --- | --- | --- |
| `PARAMETER_CHANGED` | name, value | no | the player changed a parameter, or pressed **Defaults**; `value` is the one of the EbonAPI window, read yours again with `api:GetParameter` |
| `OPTIONS_CHANGED` | addon name | no | an addon registered its options or called `api:RefreshOptions` |

`api:SetParameter` does not send `PARAMETER_CHANGED`: repaint yourself after you call it.

The event also fires for a few EbonAPI display switches that are not parameters (such as `showFps`). Ignore a name you do not know, or read the parameters again with `api:GetParameters()`.

## Live tooltips

`EbonAPI.Tip` opens the tooltip of your own frames and keeps it up to date while the pointer stays on them. Bind it once, when you create the frame. Here is an item slot whose tooltip follows the item it holds:

```lua
local slot = CreateFrame("Button", nil, UIParent)
slot:SetSize(36, 36)
slot.itemID = 6948

EbonAPI.Tip.bind(slot, {
    anchor = "ANCHOR_RIGHT",
    key = function(self)
        if not self.itemID then
            return nil
        end
        return "item:" .. self.itemID
    end,
    fill = function(self, tip)
        tip:SetHyperlink("item:" .. self.itemID)
    end,
})
```

`Tip.bind` hooks `OnEnter` and `OnLeave` of the frame, so your own scripts stay. While the pointer stays on the slot, EbonAPI calls `key` every 0.2 s and calls `fill` again only when the value changed: set `slot.itemID` to another item and the tooltip changes by itself. When `key` returns `nil` (an empty slot), the tooltip closes, and it opens again when the slot is filled.

The rule: everything `fill` reads must be part of `key`. If `fill` shows a count or a price, put it in the key, for example `"item:" .. id .. ":" .. count`; otherwise the tooltip does not change when that value does. Call `EbonAPI.Tip.refresh(slot)` to check the key at once, after a change you make yourself. The full list of calls and fields is in [Modules](../reference/modules.md#ebonapitip).

## Limits

| | Value |
| --- | --- |
| Parameters | the eight in the table above |
| Option types | the ten in the table above |
| Tabs | your root; one level of groups when the skin keeps its tabs in a column |
| Width unit | 170 pixels in the default skin |

!!! tip "🎮 Try it"
    **Esc → EbonAPI**, tab **EbonAPI**: change the accent under **Colors** and the window repaints at once; set **Tabs** to **On the left** under **Layout** and the medals move. Type `vol` in the search box to find the Volume option of the first example.

## See also

- [Storage](storage.md) for the `api:DB` table the `get` and `set` of the example read and write.
- [Localization](localization.md) for names that follow the player's language.
- [Options window](../reference/options-window.md) for EbonAPI's own pages and its diagnostics.
- [Kit](kit.md) for your own windows, and [Skins](skins.md) for the look they follow.
