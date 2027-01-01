# Skin parameters

Every value a skin can set, with the values it accepts and its value in Azeroth, the default skin. Write them in a skin as nested tables that follow the path: `header.title.align` is `header = { title = { align = ... } }`. See [Skins](../guides/skins.md).

| Section | Parameters |
| --- | --- |
| [Player settings](#player-settings) | 8 |
| [Palette](#palette) | 41 |
| [Contrast](#contrast) | 7 |
| [Fonts](#fonts) | 16 |
| [Media](#media) | 24 |
| [Borders](#borders) | 26 |
| [Window](#window) | 31 |
| [Windows](#windows) | 11 |
| [Game menu](#game-menu) | 5 |
| [Art](#art) | 2 |
| [Header](#header) | 54 |
| [Footer](#footer) | 14 |
| [Column](#column) | 46 |
| [Page](#page) | 47 |
| [Controls](#controls) | 409 |
| [Kit](#kit) | 215 |
| [Board](#board) | 60 |
| [Skill tree and journal](#skill-tree-and-journal) | 122 |

## Player settings

The eight parameters the player sets in the EbonAPI window, tab **EbonAPI**. A skin gives their starting values; the player's choice passes over them, whatever the skin. See [What the player changes](../guides/skins.md#what-the-player-changes).

| Parameter | Accepts | Default |
| --- | --- | --- |
| `background` | color `0xRRGGBB` | `0x000000` |
| `accent` | color `0xRRGGBB` | `0xFFD100` |
| `scale` | number, 0.2 to 1.4 | `1` |
| `opacity` | number, 0.25 to 1 | `1` |
| `shadow` | number, 0 to 1 | `0.5` |
| `corners` | whole number, 0 to 16 | `0` |
| `tabs` | `LEFT`, `RIGHT` | `"LEFT"` |
| `locked` | `true` or `false` | `false` |

## Palette

The colors of the interface, by name. Elements, the Kit and other parameters refer to them by these names, such as `heading` or `muted`. A color may carry an alpha: `{ 0xRRGGBB, alpha }`. `menuBg` is the background of the menus when `widgets.menu.color` names it, as in Azeroth. `well`, `frameFill`, `frameInk`, `readInk`, `readTitle`, `woodFill` and `panelFill` are the fills and inks of frames and panels; `caution` is the warning color.

| Parameter | Accepts | Default |
| --- | --- | --- |
| `palette.bg` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0x000000` |
| `palette.bgSoft` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `{ 0x0C0C1A, 1 }` |
| `palette.well` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `{ 0x0C0C1A, 0.9 }` |
| `palette.card` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `{ 0x191919, 1 }` |
| `palette.border` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0x000000` |
| `palette.borderDim` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0x666666` |
| `palette.button` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0x2A1A0A` |
| `palette.buttonBorder` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0x8C6E3C` |
| `palette.buttonHover` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0xFFD100` |
| `palette.buttonDisabledBorder` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `{ 0x8C6E3C, 0.4 }` |
| `palette.buttonText` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0xFFD100` |
| `palette.buttonDisabledText` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `{ 0x808080, 1 }` |
| `palette.checkbox` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0x000000` |
| `palette.checkboxBorder` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0x8C6E3C` |
| `palette.checked` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0xFFD100` |
| `palette.thumb` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0x8C6E3C` |
| `palette.selected` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0x3263CC` |
| `palette.selectedText` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0xFFFFFF` |
| `palette.text` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0xFFFFFF` |
| `palette.muted` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0x9D9D9D` |
| `palette.title` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0xFFD100` |
| `palette.heading` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0xFFD100` |
| `palette.menu` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0xFFD100` |
| `palette.shadow` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0x000000` |
| `palette.focus` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0xFFD100` |
| `palette.buttonHoverFill` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0x3A2410` |
| `palette.rowHover` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `{ 0x3263CC, 0.45 }` |
| `palette.headerBg` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `{ 0x000000, 0 }` |
| `palette.navBg` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `{ 0x000000, 0.35 }` |
| `palette.pageBg` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `{ 0x000000, 0 }` |
| `palette.footerBg` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `{ 0x000000, 0 }` |
| `palette.menuBg` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `{ 0x000000, 0.8 }` |
| `palette.success` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0x40FF40` |
| `palette.danger` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0xFF4444` |
| `palette.caution` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0xFF9900` |
| `palette.frameFill` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0xFFFFFF` |
| `palette.frameInk` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0xFFFFFF` |
| `palette.readInk` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0x2B1B0E` |
| `palette.readTitle` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0x4A1A0A` |
| `palette.woodFill` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0x8C8C8C` |
| `palette.panelFill` | color `0xRRGGBB`, or `{ 0xRRGGBB, alpha }` | `0x171730` |

## Contrast

How far EbonAPI lightens or darkens colors to keep text readable. See [What the player changes](../guides/skins.md#what-the-player-changes).

`contrast.light` and `contrast.dark` are the two greys, from 0 (black) to 1 (white), that EbonAPI uses for the text of buttons and of selected items: the lighter one when the text must stand out on a dark color, the darker one on a light color.

When a color must be lightened or darkened, it moves a share of the way toward white or black at each try. `contrast.step` is that share, from 0.01 to 1, and `contrast.attempts` is the most tries, from 1 to 200. `contrast.mutedStep` is how much more opaque `muted` becomes at each try after a change of background.

| Parameter | Accepts | Default |
| --- | --- | --- |
| `contrast.minimum` | number, 1 to 21 | `4.5` |
| `contrast.enforce` | `true` or `false` | `true` |
| `contrast.light` | number, 0 to 1 | `0.96` |
| `contrast.dark` | number, 0 to 1 | `0.04` |
| `contrast.step` | number, 0.01 to 1 | `0.15` |
| `contrast.attempts` | whole number, 1 to 200 | `30` |
| `contrast.mutedStep` | number, 0.01 to 1 | `0.05` |

## Fonts

The four font roles, `small`, `normal`, `large` and `button`, and the shadow under texts. `"game"` is the game's own font.

| Parameter | Accepts | Default |
| --- | --- | --- |
| `fonts.small.file` | font file, or `"game"` | `"game"` |
| `fonts.small.size` | whole number, 6 to 40 | `10` |
| `fonts.small.outline` | `MONOCHROME`, `NONE`, `OUTLINE`, `THICKOUTLINE` | `"NONE"` |
| `fonts.normal.file` | font file, or `"game"` | `"game"` |
| `fonts.normal.size` | whole number, 6 to 40 | `12` |
| `fonts.normal.outline` | `MONOCHROME`, `NONE`, `OUTLINE`, `THICKOUTLINE` | `"NONE"` |
| `fonts.large.file` | font file, or `"game"` | `"game"` |
| `fonts.large.size` | whole number, 6 to 40 | `16` |
| `fonts.large.outline` | `MONOCHROME`, `NONE`, `OUTLINE`, `THICKOUTLINE` | `"NONE"` |
| `fonts.button.file` | font file, or `"game"` | `"game"` |
| `fonts.button.size` | whole number, 6 to 40 | `10` |
| `fonts.button.outline` | `AUTO`, `MONOCHROME`, `NONE`, `OUTLINE`, `THICKOUTLINE` | `"AUTO"` |
| `fonts.shadow.x` | number, -4 to 4 | `1` |
| `fonts.shadow.y` | number, -4 to 4 | `-1` |
| `fonts.shadow.color` | color `0xRRGGBB` | `0x000000` |
| `fonts.shadow.alpha` | number, 0 to 1 | `1` |

## Media

The textures EbonAPI draws with, such as the plain texture of fills, the arrow of drop-downs, the icon of EbonAPI's minimap button and the icon shown when an addon has none.

| Parameter | Accepts | Default |
| --- | --- | --- |
| `media.solid` | texture path, or `""` for none | `"Interface\\Buttons\\WHITE8X8"` |
| `media.rounded` | texture path, or `""` for none | `"Interface\\Tooltips\\UI-Tooltip-Border"` |
| `media.arrow` | texture path, or `""` for none | `"Interface\\Buttons\\Arrow-Down-Up"` |
| `media.shadow` | texture path, or `""` for none | `"Interface\\AddOns\\EbonAPI\\Media\\Shadow"` |
| `media.grain` | texture path, or `""` for none | `"Interface\\AddOns\\EbonAPI\\Media\\Grain"` |
| `media.circle` | texture path, or `""` for none | `"Interface\\AddOns\\EbonAPI\\Media\\Circle"` |
| `media.chevron` | texture path, or `""` for none | `"Interface\\AddOns\\EbonAPI\\Media\\Chevron"` |
| `media.sidebar` | texture path, or `""` for none | `"Interface\\AddOns\\EbonAPI\\Media\\Sidebar"` |
| `media.error` | texture path, or `""` for none | `"Interface\\AddOns\\EbonAPI\\Media\\Error"` |
| `media.warning` | texture path, or `""` for none | `"Interface\\AddOns\\EbonAPI\\Media\\Warning"` |
| `media.icon` | texture path, or `""` for none | `"Interface\\Icons\\INV_Misc_Gear_01"` |
| `media.addonIcon` | texture path, or `""` for none | `"Interface\\Icons\\INV_Misc_QuestionMark"` |
| `media.pointer` | texture path, or `""` for none | `"Interface\\AddOns\\EbonAPI\\Media\\Pointer"` |
| `media.ring` | texture path, or `""` for none | `"Interface\\AddOns\\EbonAPI\\Media\\Ring"` |
| `media.rosace` | texture path, or `""` for none | `"Interface\\AddOns\\EbonAPI\\Media\\Rosace\\"` |
| `media.icons` | the icon sheet a skin can replace: a 128×128 image, 8×8 cells of 16 px, same cell order as the default sheet (cell 0 at top left) | `"Interface\\AddOns\\EbonAPI\\Media\\Icons"` |
| `media.signs` | folder of the gold signs: `Back`, `Broom`, `Copy`, `Eye`, `EyeShut`, `Pause`, `Play`, `Reset`, `Stop` | `"Interface\\AddOns\\EbonAPI\\Media\\Signs\\"` |
| `media.skin.echoes` | texture path, or `""` for none | `"Interface\\AddOns\\EbonAPI\\Media\\Azeroth\\Living\\EchoLeather"` |
| `media.skin.affixes` | texture path, or `""` for none | `"Interface\\AddOns\\EbonAPI\\Media\\Azeroth\\Affixes"` |
| `media.skin.playerBuilds` | texture path, or `""` for none | `"Interface\\AddOns\\EbonAPI\\Media\\Azeroth\\PlayerBuilds"` |
| `media.skin.ashTree` | texture path, or `""` for none | `"Interface\\AddOns\\EbonAPI\\Media\\Azeroth\\AshTree"` |
| `media.skin.prestige` | texture path, or `""` for none | `"Interface\\AddOns\\EbonAPI\\Media\\Azeroth\\Prestige"` |
| `media.skin.living` | texture path, or `""` for none | `"Interface\\AddOns\\EbonAPI\\Media\\Azeroth\\Living\\"` |
| `media.skin.settings` | texture path, or `""` for none | `"Interface\\AddOns\\EbonAPI\\Media\\Azeroth\\Settings"` |
| `media.skin.queue` | texture path, or `""` for none | `"Interface\\AddOns\\EbonAPI\\Media\\Azeroth\\Queue"` |

## Borders

The borders of frames: flat, rounded with the player's `corners`, or drawn from textures with `border.style = "TEXTURE"`.

| Parameter | Accepts | Default |
| --- | --- | --- |
| `border.size` | whole number, 1 to 8 | `1` |
| `border.round.base` | whole number, 0 to 32 | `4` |
| `border.round.small` | whole number, 2 to 64 | `10` |
| `border.round.inset` | number, 0 to 0.5 | `0.25` |
| `border.style` | `ROUND`, `TEXTURE` | `"TEXTURE"` |
| `border.large.background` | texture path, or `""` for none | `"Interface\\DialogFrame\\UI-DialogBox-Background"` |
| `border.large.edge` | texture path, or `""` for none | `"Interface\\DialogFrame\\UI-DialogBox-Border"` |
| `border.large.size` | whole number, 1 to 64 | `32` |
| `border.large.inset` | whole number, 0 to 32 | `11` |
| `border.large.tile` | whole number, 0 to 256 | `32` |
| `border.small.background` | texture path, or `""` for none | `"Interface\\Tooltips\\UI-Tooltip-Background"` |
| `border.small.edge` | texture path, or `""` for none | `"Interface\\Tooltips\\UI-Tooltip-Border"` |
| `border.small.size` | whole number, 1 to 64 | `16` |
| `border.small.inset` | whole number, 0 to 32 | `4` |
| `border.small.tile` | whole number, 0 to 256 | `16` |
| `border.large.fill` | palette name | `"frameFill"` |
| `border.large.ink` | palette name | `"frameInk"` |
| `border.small.fill` | palette name | `"panelFill"` |
| `border.small.ink` | palette name | `"frameInk"` |
| `border.wood.background` | texture path, or `""` for none | `"Interface\\AchievementFrame\\UI-Achievement-AchievementBackground"` |
| `border.wood.edge` | texture path, or `""` for none | `"Interface\\AchievementFrame\\UI-Achievement-WoodBorder"` |
| `border.wood.size` | whole number, 1 to 64 | `32` |
| `border.wood.inset` | whole number, 0 to 32 | `8` |
| `border.wood.tile` | whole number, 0 to 256 | `0` |
| `border.wood.fill` | palette name | `"woodFill"` |
| `border.wood.ink` | palette name | `"frameInk"` |

## Window

The EbonAPI window: margins, layer, background texture and gradient, shadow, frosted glass, fading and sounds. When `window.glass.enabled` is `true`, `window.glass.edgeSize` is the thickness, in pixels, of the four glass edge lines, from 1 to 8.

| Parameter | Accepts | Default |
| --- | --- | --- |
| `window.padding` | whole number, 0 to 60 | `18` |
| `window.spacing` | whole number, 0 to 60 | `14` |
| `window.card.border` | palette name | `"border"` |
| `window.strata` | `BACKGROUND`, `DIALOG`, `FULLSCREEN`, `FULLSCREEN_DIALOG`, `HIGH`, `LOW`, `MEDIUM`, `TOOLTIP` | `"HIGH"` |
| `window.texture` | texture path, or `""` for none | `""` |
| `window.textureTile` | whole number, 0 to 1024 | `0` |
| `window.textureAlpha` | number, 0 to 1 | `1` |
| `window.gradient.orientation` | `HORIZONTAL`, `NONE`, `VERTICAL` | `"NONE"` |
| `window.gradient.color` | palette name | `"text"` |
| `window.gradient.from` | number, 0 to 1 | `0` |
| `window.gradient.to` | number, 0 to 1 | `0.06` |
| `window.shadow.base` | number, 0 to 64 | `4` |
| `window.shadow.spread` | number, 0 to 64 | `14` |
| `window.shadow.alphaBase` | number, 0 to 1 | `0.25` |
| `window.shadow.alphaSpread` | number, 0 to 1 | `0.5` |
| `window.shadow.x` | number, -32 to 32 | `0` |
| `window.shadow.y` | number, -32 to 32 | `0` |
| `window.shadow.level` | whole number, -8 to 0 | `-1` |
| `window.shadow.attached` | `true` or `false` | `false` |
| `window.glass.enabled` | `true` or `false` | `false` |
| `window.glass.tint` | color `0xRRGGBB` | `0xFFFFFF` |
| `window.glass.darken` | number, 0 to 1 | `0.35` |
| `window.glass.milk` | number, 0 to 1 | `0.1` |
| `window.glass.grain` | number, 0 to 1 | `0.06` |
| `window.glass.sheen` | number, 0 to 1 | `0.08` |
| `window.glass.sheenHeight` | number, 0 to 1 | `0.4` |
| `window.glass.edge` | number, 0 to 1 | `0.12` |
| `window.glass.edgeSize` | whole number, 1 to 8 | `1` |
| `window.fade` | number, 0 to 2 | `0` |
| `window.sound.open` | sound file or game sound name, or `""` for none | `""` |
| `window.sound.close` | sound file or game sound name, or `""` for none | `""` |

## Windows

Which parts of the EbonAPI window open in windows of their own, and how windows snap together when the player moves them.

| Parameter | Accepts | Default |
| --- | --- | --- |
| `windows.detach.header` | `true` or `false` | `false` |
| `windows.detach.nav` | `true` or `false` | `false` |
| `windows.detach.page` | `true` or `false` | `false` |
| `windows.detach.pages` | `true` or `false` | `false` |
| `windows.detach.footer` | `true` or `false` | `false` |
| `windows.detach.list` | list of texts | `{}` |
| `windows.tile.content` | `true` or `false` | `false` |
| `windows.tilePages` | list of texts: the content frame of each journal page, `+` joins frames whose union is the content | `{ "skillTreeInset", "ProjectEbonholdEchoJournalMyRunInset+ProjectEbonholdEchoJournalCatalogInset", "WardrobeCollectionFrame", "MountJournal", "PetJournal", "EbonholdPrestigeFrame" }` |
| `windows.gap` | whole number, 0 to 60 | `8` |
| `windows.snap` | whole number, 0 to 60 | `12` |
| `windows.cascade` | whole number, 0 to 120 | `24` |

## Game menu

The EbonAPI button in the game's Esc menu, and the EbonAPI page of the game's interface options.

| Parameter | Accepts | Default |
| --- | --- | --- |
| `panel.button.width` | whole number, 40 to 600 | `240` |
| `panel.button.height` | whole number, 16 to 60 | `24` |
| `panel.margin` | number, 0 to 60 | `16` |
| `panel.gap` | number, 0 to 60 | `12` |
| `gamemenu.gap` | number, 0 to 20 | `1` |

## Art

Which artwork of the game and of ProjectEbonhold stays visible.

| Parameter | Accepts | Default |
| --- | --- | --- |
| `art.game` | `true` or `false` | `true` |
| `art.parchment` | `true` or `false` | `true` |

## Header

The title bar of the EbonAPI window: title, banner, version, search box, close button, history buttons, roll-up and column buttons.

| Parameter | Accepts | Default |
| --- | --- | --- |
| `header.show` | `true` or `false` | `true` |
| `header.height` | whole number, 16 to 160 | `40` |
| `header.controls` | `LEFT`, `RIGHT` | `"RIGHT"` |
| `header.title.show` | `true` or `false` | `true` |
| `header.title.x` | number, -60 to 200 | `2` |
| `header.title.y` | number, -60 to 160 | `2` |
| `header.title.align` | `CENTER`, `SIDE` | `"CENTER"` |
| `header.title.color` | palette name | `"heading"` |
| `header.title.font` | `small`, `normal`, `large` or `button` | `"normal"` |
| `header.banner.texture` | texture path, or `""` for none | `"Interface\\DialogFrame\\UI-DialogBox-Header"` |
| `header.banner.width` | whole number, 16 to 1024 | `300` |
| `header.banner.height` | whole number, 8 to 256 | `64` |
| `header.banner.y` | number, -100 to 100 | `12` |
| `header.banner.pad` | whole number, 0 to 200 | `16` |
| `header.banner.titleY` | number, -100 to 100 | `14` |
| `header.version.show` | `true` or `false` | `false` |
| `header.version.gap` | number, 0 to 60 | `8` |
| `header.version.y` | number, -20 to 20 | `1` |
| `header.search.show` | `true` or `false` | `true` |
| `header.search.width` | whole number, 40 to 600 | `160` |
| `header.search.height` | whole number, 12 to 60 | `20` |
| `header.search.gap` | number, 0 to 60 | `10` |
| `header.search.inset` | number, 0 to 30 | `6` |
| `header.search.insetY` | number, 0 to 20 | `2` |
| `header.search.position` | `CENTER`, `CONTROLS`, `OPPOSITE` | `"CONTROLS"` |
| `header.search.dock` | `header`, `nav` | `"nav"` |
| `header.reset.brick` | brick name, slot `reset` | `"close"` |
| `header.close.show` | `true` or `false` | `true` |
| `header.close.size` | whole number, 10 to 60 | `32` |
| `header.close.y` | number, -60 to 160 | `4` |
| `header.close.brick` | brick name, slot `close` | `"native"` |
| `header.close.width` | whole number, 10 to 120 | `32` |
| `header.close.glyph` | text | `""` |
| `header.close.hover` | color `0xRRGGBB` | `0xE81123` |
| `header.close.ink` | color `0xRRGGBB` | `0x4D0000` |
| `header.inset` | number, -60 to 60 | `-14` |
| `header.spacing` | whole number, 0 to 40 | `4` |
| `header.history.show` | `true` or `false` | `false` |
| `header.history.back` | text | `"<"` |
| `header.history.forward` | text | `">"` |
| `header.history.width` | whole number, 10 to 80 | `22` |
| `header.minimize.show` | `true` or `false` | `false` |
| `header.minimize.width` | whole number, 10 to 120 | `32` |
| `header.minimize.glyph` | text | `"-"` |
| `header.minimize.color` | color `0xRRGGBB` | `0xFEBC2E` |
| `header.minimize.ink` | color `0xRRGGBB` | `0x995700` |
| `header.zoom.glyph` | text | `"+"` |
| `header.zoom.color` | color `0xRRGGBB` | `0x28C840` |
| `header.zoom.ink` | color `0xRRGGBB` | `0x006500` |
| `header.sidebar.show` | `true` or `false` | `false` |
| `header.sidebar.size` | whole number, 6 to 40 | `16` |
| `header.sidebar.width` | whole number, 10 to 120 | `22` |
| `header.rule.show` | `true` or `false` | `false` |
| `header.rule.size` | whole number, 1 to 8 | `1` |

## Footer

The status bar at the bottom of the EbonAPI window.

| Parameter | Accepts | Default |
| --- | --- | --- |
| `footer.show` | `true` or `false` | `false` |
| `footer.height` | whole number, 8 to 80 | `22` |
| `footer.version` | `true` or `false` | `true` |
| `footer.rule` | `true` or `false` | `true` |
| `footer.ruleSize` | whole number, 1 to 8 | `1` |
| `footer.inset` | number, -60 to 60 | `2` |
| `footer.refresh` | number, 0.1 to 60 | `1` |
| `footer.badge.show` | `true` or `false` | `false` |
| `footer.badge.color` | palette name | `"focus"` |
| `footer.badge.text` | palette name | `"selectedText"` |
| `footer.badge.padding` | number, 0 to 40 | `8` |
| `footer.items` | `true` or `false` | `false` |
| `footer.gap` | whole number, 0 to 60 | `10` |
| `footer.icon` | whole number, 6 to 40 | `12` |

## Column

The tabs of the EbonAPI window: their place, then the column with its width, frame, icon rail, tree, section titles and tabs.

With `nav.place = "TABS"`, the window has its tabs at the bottom, its medals at the side and the four icons that change the layout of a page; the size of the window, the column and the `page` parameters of the options do not apply. A skin does not inherit this value from its parent: without `nav.place` in its own table, it keeps the column.

| Parameter | Accepts | Default |
| --- | --- | --- |
| `nav.place` | `COLUMN`, `TABS` | `"TABS"` |
| `nav.width` | whole number, 60 to 500 | `175` |
| `nav.inset` | whole number, 0 to 40 | `10` |
| `nav.padding` | whole number, 0 to 60 | `6` |
| `nav.divider.size` | whole number, 0 to 8 | `0` |
| `nav.divider.color` | palette name | `"borderDim"` |
| `nav.frame` | `LARGE`, `NONE`, `SMALL` | `"NONE"` |
| `nav.rail.show` | `true` or `false` | `false` |
| `nav.rail.width` | whole number, 16 to 120 | `36` |
| `nav.rail.gap` | whole number, 0 to 40 | `4` |
| `nav.rail.icon` | whole number, 8 to 80 | `20` |
| `nav.rail.spacing` | whole number, 0 to 40 | `4` |
| `nav.rail.indicator` | whole number, 0 to 8 | `2` |
| `nav.rail.color` | palette name | `"headerBg"` |
| `nav.rail.crop` | number, 0 to 0.45 | `0.08` |
| `nav.rail.indicatorColor` | palette name | `"focus"` |
| `nav.rail.desaturate` | `true` or `false` | `true` |
| `nav.rail.dim` | number, 0 to 1 | `0.6` |
| `nav.rail.filter` | `true` or `false` | `true` |
| `nav.tree.collapsible` | `true` or `false` | `false` |
| `nav.tree.expanded` | `true` or `false` | `true` |
| `nav.tree.guides` | `true` or `false` | `false` |
| `nav.tree.chevron` | whole number, 4 to 40 | `10` |
| `nav.tree.chevronColor` | palette name | `"text"` |
| `nav.tree.guideColor` | palette name | `"borderDim"` |
| `nav.tree.guideWidth` | whole number, 1 to 8 | `1` |
| `nav.tree.margin` | whole number, 0 to 20 | `2` |
| `nav.section.brick` | brick name, slot `section` | `"default"` |
| `nav.section.show` | `true` or `false` | `true` |
| `nav.section.x` | number, -20 to 60 | `2` |
| `nav.section.height` | whole number, 8 to 60 | `20` |
| `nav.section.before` | whole number, 0 to 60 | `6` |
| `nav.section.after` | whole number, 0 to 60 | `2` |
| `nav.section.upper` | `true` or `false` | `false` |
| `nav.section.color` | palette name | `"muted"` |
| `nav.section.font` | `small`, `normal`, `large` or `button` | `"small"` |
| `nav.tab.brick` | brick name, slot `tab` | `"native"` |
| `nav.tab.height` | whole number, 12 to 80 | `18` |
| `nav.tab.gap` | whole number, 0 to 40 | `1` |
| `nav.tab.indent` | whole number, 0 to 80 | `12` |
| `nav.tab.align` | `CENTER`, `LEFT`, `RIGHT` | `"LEFT"` |
| `nav.tab.bar` | whole number, 1 to 16 | `3` |
| `nav.tab.font` | `small`, `normal`, `large` or `button` | `"normal"` |
| `nav.tab.padding` | number, 0 to 60 | `8` |
| `nav.tab.glow.selected` | number, 0 to 1 | `1` |
| `nav.tab.glow.hover` | number, 0 to 1 | `0.5` |

## Page

The page of the EbonAPI window: size, title, descriptions, the layout of options, the tab strip and the path above the page, and the cards of the **Addons** page. With `page.addons = "LIST"`, the cards leave out the notes and the author.

| Parameter | Accepts | Default |
| --- | --- | --- |
| `page.width` | whole number, 200 to 1600 | `739` |
| `page.height` | whole number, 150 to 1200 | `480` |
| `page.gutter` | whole number, 0 to 60 | `16` |
| `page.top` | whole number, 0 to 200 | `18` |
| `page.title.show` | `true` or `false` | `true` |
| `page.title.y` | number, -40 to 40 | `-26` |
| `page.indent` | whole number, 0 to 120 | `18` |
| `page.description.show` | `true` or `false` | `true` |
| `page.description.gap` | number, 0 to 40 | `6` |
| `page.unit` | whole number, 60 to 600 | `170` |
| `page.gap.x` | whole number, 0 to 80 | `14` |
| `page.gap.y` | whole number, 0 to 80 | `12` |
| `page.addons` | `CARDS`, `LIST` | `"CARDS"` |
| `page.inset.x` | whole number, 0 to 120 | `6` |
| `page.inset.y` | whole number, 0 to 120 | `4` |
| `page.layout` | `FLOW`, `LIST` | `"FLOW"` |
| `page.descriptions` | `BOTH`, `INLINE`, `TOOLTIP` | `"TOOLTIP"` |
| `page.description.below` | number, 0 to 40 | `4` |
| `page.title.color` | palette name | `"heading"` |
| `page.title.font` | `small`, `normal`, `large` or `button` | `"large"` |
| `page.description.color` | palette name | `"text"` |
| `page.description.font` | `small`, `normal`, `large` or `button` | `"small"` |
| `page.strip.show` | `true` or `false` | `false` |
| `page.strip.height` | whole number, 10 to 80 | `26` |
| `page.strip.padding` | number, 0 to 60 | `12` |
| `page.strip.border` | whole number, 0 to 8 | `1` |
| `page.strip.color` | palette name | `"headerBg"` |
| `page.strip.tab` | palette name | `"pageBg"` |
| `page.strip.accent` | palette name | `"focus"` |
| `page.strip.text` | palette name | `"title"` |
| `page.strip.tabs` | whole number, 1 to 12 | `1` |
| `page.strip.idle` | palette name | `"headerBg"` |
| `page.strip.idleText` | palette name | `"muted"` |
| `page.strip.separator` | palette name | `"borderDim"` |
| `page.strip.close` | whole number, 0 to 40 | `16` |
| `page.strip.font` | `small`, `normal`, `large` or `button` | `"button"` |
| `page.strip.separatorWidth` | whole number, 1 to 8 | `1` |
| `page.close.size` | whole number, 10 to 60 | `32` |
| `page.close.width` | whole number, 10 to 120 | `32` |
| `page.close.gap` | number, 0 to 60 | `10` |
| `page.close.glyph` | text | `""` |
| `page.frame` | `LARGE`, `NONE`, `SMALL` | `"NONE"` |
| `page.crumbs.show` | `true` or `false` | `false` |
| `page.crumbs.height` | whole number, 8 to 60 | `20` |
| `page.crumbs.separator` | text | `">"` |
| `page.crumbs.color` | palette name | `"muted"` |
| `page.crumbs.font` | `small`, `normal`, `large` or `button` | `"small"` |

## Controls

The controls of the pages and of the Kit: tooltips, buttons, check boxes, sliders, drop-downs, menus, color swatches, text fields, headings, texts, groups, scroll bars, lists, Echo tiles, build cards and the pieces of the Kit and of the modules. Each `brick` parameter chooses the brick of its slot, see [Bricks](../guides/skins.md#bricks).

| Parameter | Accepts | Default |
| --- | --- | --- |
| `widgets.disabledAlpha` | number, 0 to 1 | `0.5` |
| `widgets.tooltip.anchor` | `ANCHOR_BOTTOMLEFT`, `ANCHOR_BOTTOMRIGHT`, `ANCHOR_CURSOR`, `ANCHOR_LEFT`, `ANCHOR_RIGHT`, `ANCHOR_TOPLEFT`, `ANCHOR_TOPRIGHT` | `"ANCHOR_RIGHT"` |
| `widgets.tooltip.skinned` | `true` or `false` | `false` |
| `widgets.button.brick` | brick name, slot `button` | `"native"` |
| `widgets.button.height` | whole number, 10 to 80 | `22` |
| `widgets.button.padding` | number, 0 to 40 | `15` |
| `widgets.execute.brick` | brick name, slot `execute` | `"native"` |
| `widgets.execute.height` | whole number, 10 to 80 | `22` |
| `widgets.toggle.brick` | brick name, slot `toggle` | `"native"` |
| `widgets.toggle.height` | whole number, 10 to 80 | `26` |
| `widgets.toggle.size` | whole number, 6 to 60 | `26` |
| `widgets.toggle.mark` | number, -16 to 20 | `3` |
| `widgets.toggle.markTexture` | texture path, or `""` for none | `""` |
| `widgets.toggle.roundKnob` | `true` or `false` | `false` |
| `widgets.toggle.knob` | palette name | `"thumb"` |
| `widgets.toggle.gap` | number, 0 to 40 | `2` |
| `widgets.toggle.margin` | number, 0 to 40 | `2` |
| `widgets.toggle.switch.width` | whole number, 10 to 120 | `28` |
| `widgets.toggle.switch.height` | whole number, 6 to 60 | `14` |
| `widgets.range.brick` | brick name, slot `range` | `"native"` |
| `widgets.range.height` | whole number, 20 to 160 | `52` |
| `widgets.range.top` | number, 0 to 60 | `16` |
| `widgets.range.bar` | whole number, 4 to 60 | `17` |
| `widgets.range.track` | whole number, 1 to 30 | `4` |
| `widgets.range.thumb.width` | whole number, 2 to 60 | `32` |
| `widgets.range.thumb.height` | whole number, 2 to 60 | `32` |
| `widgets.range.labels` | number, 0 to 30 | `3` |
| `widgets.range.edit.width` | whole number, 20 to 200 | `60` |
| `widgets.range.edit.height` | whole number, 10 to 60 | `16` |
| `widgets.range.edit.y` | number, 0 to 30 | `2` |
| `widgets.range.fill` | `true` or `false` | `false` |
| `widgets.range.fillColor` | palette name | `"checked"` |
| `widgets.range.roundThumb` | `true` or `false` | `false` |
| `widgets.select.brick` | brick name, slot `select` | `"native"` |
| `widgets.select.height` | whole number, 20 to 160 | `42` |
| `widgets.select.top` | number, 0 to 60 | `16` |
| `widgets.select.padding` | number, 0 to 40 | `8` |
| `widgets.select.arrow.size` | whole number, 4 to 40 | `12` |
| `widgets.select.arrow.right` | number, 0 to 60 | `22` |
| `widgets.select.arrow.x` | number, 0 to 40 | `6` |
| `widgets.select.arrow.y` | number, -20 to 20 | `1` |
| `widgets.select.arrow.gray` | `true` or `false` | `false` |
| `widgets.menu.row` | whole number, 10 to 60 | `20` |
| `widgets.menu.gap` | whole number, 0 to 20 | `1` |
| `widgets.menu.padding` | whole number, 0 to 30 | `3` |
| `widgets.menu.inset` | number, 0 to 40 | `12` |
| `widgets.menu.offset` | number, -20 to 40 | `2` |
| `widgets.menu.strata` | `BACKGROUND`, `DIALOG`, `FULLSCREEN`, `FULLSCREEN_DIALOG`, `HIGH`, `LOW`, `MEDIUM`, `TOOLTIP` | `"FULLSCREEN_DIALOG"` |
| `widgets.menu.brick` | brick name, slot `row` | `"native"` |
| `widgets.menu.color` | palette name | `"menuBg"` |
| `widgets.menu.title.font` | `small`, `normal`, `large` or `button` | `"small"` |
| `widgets.menu.title.color` | palette name | `"heading"` |
| `widgets.menu.title.align` | `CENTER`, `LEFT`, `RIGHT` | `"LEFT"` |
| `widgets.menu.native.dress` | `true` or `false`: dress the game's drop-down lists, such as the Filter menus of the Collections tabs | `true` |
| `widgets.menu.native.border` | palette name | `"buttonBorder"` |
| `widgets.menu.native.text` | palette name | `"text"` |
| `widgets.menu.native.dim` | palette name | `"muted"` |
| `widgets.menu.native.check` | palette name | `"checked"` |
| `widgets.menu.native.arrow` | palette name | `"text"` |
| `widgets.menu.native.hover` | palette name | `"rowHover"` |
| `widgets.menu.native.font` | `small`, `normal`, `large` or `button` | `"normal"` |
| `widgets.menu.native.checkGlyph` | text | `"x"` |
| `widgets.menu.native.arrowGlyph` | text | `">"` |
| `widgets.menu.native.separator` | palette name | `"borderDim"` |
| `widgets.menu.native.markX` | whole number, -20 to 20 | `0` |
| `widgets.menu.native.markY` | whole number, -20 to 20 | `0` |
| `widgets.menu.native.levelBelow` | whole number, 0 to 20 | `1` |
| `widgets.color.brick` | brick name, slot `color` | `"default"` |
| `widgets.color.height` | whole number, 10 to 80 | `22` |
| `widgets.color.size` | whole number, 6 to 60 | `18` |
| `widgets.color.gap` | number, 0 to 40 | `6` |
| `widgets.color.margin` | number, 0 to 40 | `2` |
| `widgets.input.brick` | brick name, slot `input` | `"native"` |
| `widgets.input.height` | whole number, 20 to 160 | `42` |
| `widgets.input.top` | number, 0 to 60 | `16` |
| `widgets.input.field` | whole number, 10 to 80 | `20` |
| `widgets.input.padding` | number, 0 to 40 | `6` |
| `widgets.input.paddingY` | number, 0 to 20 | `2` |
| `widgets.input.line` | whole number, 8 to 40 | `14` |
| `widgets.input.lines` | whole number, 2 to 30 | `4` |
| `widgets.input.linePad` | whole number, 0 to 40 | `8` |
| `widgets.input.bottom` | whole number, 0 to 40 | `2` |
| `widgets.input.gap` | whole number, 0 to 20 | `2` |
| `widgets.heading.brick` | brick name, slot `heading` | `"default"` |
| `widgets.choice.brick` | brick name, slot `choice` | `"default"` |
| `widgets.choice.font` | `small`, `normal`, `large` or `button` | `"normal"` |
| `widgets.choice.segment.height` | whole number, 16 to 48 | `22` |
| `widgets.choice.segment.gap` | whole number, 0 to 10 | `2` |
| `widgets.choice.segment.frame` | `FLAT`, `LARGE`, `SMALL` | `"SMALL"` |
| `widgets.choice.segment.fill` | palette name | `"well"` |
| `widgets.choice.segment.border` | palette name | `"borderDim"` |
| `widgets.choice.segment.selected` | palette name | `"selected"` |
| `widgets.choice.segment.reached.frame` | `FLAT`, `LARGE`, `SMALL` | `"SMALL"` |
| `widgets.choice.segment.reached.fill` | palette name | `"well"` |
| `widgets.choice.segment.reached.border` | palette name | `"focus"` |
| `widgets.choice.segment.reached.text` | palette name | `"checked"` |
| `widgets.choice.switch.height` | whole number, 16 to 48 | `22` |
| `widgets.choice.switch.gap` | whole number, 0 to 10 | `0` |
| `widgets.choice.switch.fill` | palette name | `"bg"` |
| `widgets.choice.switch.border` | palette name | `"buttonBorder"` |
| `widgets.choice.switch.text` | palette name | `"heading"` |
| `widgets.choice.switch.selected` | palette name | `"heading"` |
| `widgets.choice.switch.ink` | palette name | `"readInk"` |
| `widgets.choice.chips.height` | whole number, 14 to 40 | `20` |
| `widgets.choice.chips.gap` | whole number, 0 to 12 | `4` |
| `widgets.choice.chips.frame` | `FLAT`, `LARGE`, `SMALL` | `"SMALL"` |
| `widgets.choice.chips.fill` | palette name | `"card"` |
| `widgets.choice.chips.border` | palette name | `"borderDim"` |
| `widgets.choice.chips.selected` | palette name | `"selected"` |
| `widgets.choice.chips.count` | palette name | `"muted"` |
| `widgets.choice.chips.reached.frame` | `FLAT`, `LARGE`, `SMALL` | `"SMALL"` |
| `widgets.choice.chips.reached.fill` | palette name | `"card"` |
| `widgets.choice.chips.reached.border` | palette name | `"focus"` |
| `widgets.choice.chips.reached.text` | palette name | `"checked"` |
| `widgets.heading.height` | whole number, 10 to 80 | `22` |
| `widgets.heading.gap` | number, 0 to 60 | `8` |
| `widgets.heading.lines` | `AFTER`, `BOTH`, `NONE` | `"BOTH"` |
| `widgets.heading.size` | whole number, 1 to 8 | `1` |
| `widgets.heading.upper` | `true` or `false` | `false` |
| `widgets.heading.color` | palette name | `"heading"` |
| `widgets.text.brick` | brick name, slot `text` | `"default"` |
| `widgets.text.extra` | whole number, 0 to 40 | `4` |
| `widgets.group.brick` | brick name, slot `group` | `"card"` |
| `widgets.group.padding` | whole number, 0 to 60 | `12` |
| `widgets.group.title` | whole number, 0 to 80 | `18` |
| `widgets.group.titleX` | number, -20 to 60 | `2` |
| `widgets.group.upper` | `true` or `false` | `false` |
| `widgets.group.color` | palette name | `"heading"` |
| `widgets.group.font` | `small`, `normal`, `large` or `button` | `"normal"` |
| `widgets.group.frame` | `FLAT`, `LARGE`, `SMALL` | `"SMALL"` |
| `widgets.scroll.brick` | brick name, slot `scroll` | `"native"` |
| `widgets.scroll.width` | whole number, 1 to 40 | `16` |
| `widgets.scroll.thumb` | whole number, 4 to 200 | `40` |
| `widgets.scroll.step` | whole number, 1 to 400 | `40` |
| `widgets.scroll.trackAlpha` | number, 0 to 1 | `1` |
| `widgets.scroll.arrowUp` | text | `"^"` |
| `widgets.scroll.arrowDown` | text | `"v"` |
| `widgets.scroll.arrowPad` | whole number, 0 to 40 | `0` |
| `widgets.list.selected` | palette name | `"selected"` |
| `widgets.list.selectedAlpha` | number, 0 to 1 | `0.5` |
| `widgets.list.rowBrick` | `fill`, `list` | `"list"` |
| `widgets.checkBox.fill` | color `0xRRGGBB` | `0x0D0D0D` |
| `widgets.railDisc.neutral` | color `0xRRGGBB` | `0x808080` |
| `widgets.railDisc.empty` | color `0xRRGGBB` | `0x0D0D0D` |
| `widgets.buildCard.selectedFill` | color `0xRRGGBB` | `0x0D1A40` |
| `widgets.buildCard.empty` | color `0xRRGGBB` | `0x666666` |
| `widgets.buildCard.avatar` | color `0xRRGGBB` | `0x595966` |
| `widgets.buildCard.missing` | color `0xRRGGBB` | `0xE6594D` |
| `widgets.buildCard.back` | color `0xRRGGBB` | `0x14141A` |
| `widgets.buildRow.neutral` | color `0xRRGGBB` | `0x737380` |
| `widgets.buildRow.fillNormal` | color `0xRRGGBB` | `0x141724` |
| `widgets.buildRow.fillSelected` | color `0xRRGGBB` | `0x1A295C` |
| `widgets.buildRow.edgeNormal` | color `0xRRGGBB` | `0x594D1F` |
| `widgets.buildRow.hole` | color `0xRRGGBB` | `0x0D0D14` |
| `widgets.buildRow.missing` | color `0xRRGGBB` | `0xE6594D` |
| `widgets.cells.shape` | `bevel`, `round`, `square` | `"bevel"` |
| `widgets.cards.shape` | `bevel`, `flat`, `line`, `pill`, `round`, `square` | `"bevel"` |
| `widgets.cards.gap` | whole number, 0 to 30 | `6` |
| `widgets.cards.pad` | whole number, 0 to 30 | `8` |
| `widgets.strip.shape` | `bevel`, `flat`, `pill`, `round`, `square` | `"bevel"` |
| `widgets.strip.label` | whole number, 20 to 300 | `84` |
| `widgets.strip.height` | whole number, 10 to 80 | `26` |
| `widgets.strip.gap` | whole number, 0 to 30 | `6` |
| `widgets.strip.tile` | whole number, 20 to 300 | `74` |
| `widgets.stacked.brick` | brick name, slot `stacked` | `"default"` |

### Echo tile

The tile of an Echo, with its disc, ring and book. `disc.0` to `disc.3` and `ring.0` to `ring.3` are the images of the four qualities.

| Parameter | Accepts | Default |
| --- | --- | --- |
| `widgets.echoTile.markColor` | color `0xRRGGBB` | `0x9A6B33` |
| `widgets.echoTile.stacksColor` | color `0xRRGGBB` | `0xC8C8C8` |
| `widgets.echoTile.missingFill` | color `0xRRGGBB` | `0x5A1414` |
| `widgets.echoTile.missingBorder` | color `0xRRGGBB` | `0xE03A3A` |
| `widgets.echoTile.round` | `true` or `false` | `true` |
| `widgets.echoTile.nameQualityColor` | `true` or `false` | `true` |
| `widgets.echoTile.disc.0` | texture path, or `""` for none | `"Interface\\AddOns\\ProjectEbonhold\\assets\\perk_quality_0"` |
| `widgets.echoTile.disc.1` | texture path, or `""` for none | `"Interface\\AddOns\\ProjectEbonhold\\assets\\perk_quality_1"` |
| `widgets.echoTile.disc.2` | texture path, or `""` for none | `"Interface\\AddOns\\ProjectEbonhold\\assets\\perk_quality_2"` |
| `widgets.echoTile.disc.3` | texture path, or `""` for none | `"Interface\\AddOns\\ProjectEbonhold\\assets\\perk_quality_3"` |
| `widgets.echoTile.ring.0` | texture path, or `""` for none | `"Interface\\AddOns\\ProjectEbonhold\\assets\\perk_border_quality_0"` |
| `widgets.echoTile.ring.1` | texture path, or `""` for none | `"Interface\\AddOns\\ProjectEbonhold\\assets\\perk_border_quality_1"` |
| `widgets.echoTile.ring.2` | texture path, or `""` for none | `"Interface\\AddOns\\ProjectEbonhold\\assets\\perk_border_quality_2"` |
| `widgets.echoTile.ring.3` | texture path, or `""` for none | `"Interface\\AddOns\\ProjectEbonhold\\assets\\perk_border_quality_3"` |
| `widgets.echoTile.book` | texture path, or `""` for none | `"Interface\\Icons\\INV_Misc_Book_09"` |
| `widgets.echoTile.width` | whole number, 20 to 200 | `60` |
| `widgets.echoTile.height` | whole number, 20 to 300 | `84` |
| `widgets.echoTile.nameTop` | whole number, 0 to 200 | `58` |
| `widgets.echoTile.nameHeight` | whole number, 8 to 100 | `24` |
| `widgets.echoTile.discScale` | number, 0.5 to 3 | `1.2` |
| `widgets.echoTile.iconScale` | number, 0.3 to 2 | `0.8` |
| `widgets.echoTile.ringScale` | number, 0.5 to 6 | `110 / 32` (about 3.44) |
| `widgets.echoTile.ringShift` | number, -10 to 10 | `2` |
| `widgets.echoTile.markScale` | number, 0.1 to 1 | `0.4` |
| `widgets.echoTile.bookScale` | number, 0 to 1 | `11 / 36` (about 0.31) |
| `widgets.echoTile.bookCorner` | number, -6 to 10 | `2` |

### Summary tiles, pills, counters and small pieces

Pieces the Kit and the modules draw: summary tiles, pills, tiles, counters, round buttons, zoom controls, mini maps, tip cards and the map of days. A `frame` is the frame size of the piece.

| Parameter | Accepts | Default |
| --- | --- | --- |
| `widgets.synthesis.brick` | brick name, slot `synthesis` | `"slots"` |
| `widgets.synthesis.tile.width` | whole number, 80 to 400 | `150` |
| `widgets.synthesis.tile.height` | whole number, 30 to 120 | `54` |
| `widgets.synthesis.gap` | whole number, 0 to 30 | `6` |
| `widgets.synthesis.label.font` | `small`, `normal`, `large` or `button` | `"small"` |
| `widgets.synthesis.value.font` | `small`, `normal`, `large` or `button` | `"normal"` |
| `widgets.synthesis.group.color` | palette name | `"heading"` |
| `widgets.synthesis.fill` | palette name | `"card"` |
| `widgets.synthesis.border` | palette name | `"borderDim"` |
| `widgets.synthesis.selected` | palette name | `"focus"` |
| `widgets.pill.brick` | brick name, slot `pill` | `"default"` |
| `widgets.pill.height` | whole number, 10 to 32 | `16` |
| `widgets.pill.frame` | `FLAT`, `LARGE`, `SMALL` | `"SMALL"` |
| `widgets.pill.font` | `small`, `normal`, `large` or `button` | `"small"` |
| `widgets.pill.fill` | palette name | `"card"` |
| `widgets.pill.border` | palette name | `"borderDim"` |
| `widgets.pill.ok` | palette name | `"success"` |
| `widgets.pill.warn` | palette name | `"caution"` |
| `widgets.pill.bad` | palette name | `"danger"` |
| `widgets.pill.info` | palette name | `"focus"` |
| `widgets.tile.brick` | brick name, slot `tile` | `"default"` |
| `widgets.tile.width` | whole number, 80 to 400 | `150` |
| `widgets.tile.height` | whole number, 30 to 160 | `64` |
| `widgets.tile.frame` | `FLAT`, `LARGE`, `SMALL` | `"SMALL"` |
| `widgets.tile.fill` | palette name | `"card"` |
| `widgets.tile.border` | palette name | `"borderDim"` |
| `widgets.tile.accent` | palette name | `"focus"` |
| `widgets.tile.label.font` | `small`, `normal`, `large` or `button` | `"small"` |
| `widgets.tile.value.font` | `small`, `normal`, `large` or `button` | `"large"` |
| `widgets.tile.sub.font` | `small`, `normal`, `large` or `button` | `"small"` |
| `widgets.tile.gauge.height` | whole number, 2 to 20 | `6` |
| `widgets.tile.gauge.fill` | palette name | `"checked"` |
| `widgets.tile.gauge.back` | palette name | `"bgSoft"` |
| `widgets.tile.gauge.warn` | palette name | `"caution"` |
| `widgets.tile.gauge.bad` | palette name | `"danger"` |
| `widgets.bare.brick` | brick name, slot `bare` | `"default"` |
| `widgets.bare.frame` | `FLAT`, `LARGE`, `SMALL` | `"FLAT"` |
| `widgets.bare.fill` | palette name | `"bg"` |
| `widgets.bare.border` | palette name | `"borderDim"` |
| `widgets.bare.borderSize` | whole number, 0 to 8 | `1` |
| `widgets.counter.brick` | brick name, slot `counter` | `"default"` |
| `widgets.counter.height` | whole number, 12 to 48 | `22` |
| `widgets.counter.frame` | `FLAT`, `LARGE`, `SMALL` | `"SMALL"` |
| `widgets.counter.fill` | palette name | `"card"` |
| `widgets.counter.font` | `small`, `normal`, `large` or `button` | `"small"` |
| `widgets.counter.text` | palette name | `"text"` |
| `widgets.counter.dot` | whole number, 4 to 24 | `10` |
| `widgets.counter.inset` | whole number, 0 to 12 | `3` |
| `widgets.counter.trim` | number, 0 to 0.45 | `0.07` |
| `widgets.counter.tint` | color `0xRRGGBB` | `0xFFFFFF` |
| `widgets.counter.medal.size` | whole number, 16 to 64 | `34` |
| `widgets.counter.medal.smallSize` | whole number, 16 to 64 | `26` |
| `widgets.counter.medal.gap` | whole number, 0 to 24 | `6` |
| `widgets.counter.medal.lineGap` | whole number, -8 to 8 | `0` |
| `widgets.counter.medal.rise` | whole number, -16 to 16 | `-2` |
| `widgets.counter.medal.gainGap` | whole number, 0 to 24 | `4` |
| `widgets.counter.medal.gainLift` | whole number, -8 to 8 | `1` |
| `widgets.counter.medal.icon` | number, 0.3 to 1 | `0.86` |
| `widgets.counter.medal.ringScale` | number, 1 to 2 | `4 / 3` |
| `widgets.counter.medal.cell` | number, 0.05 to 1 | `0.125` |
| `widgets.counter.medal.column.ash` | whole number, 0 to 7 | `0` |
| `widgets.counter.medal.column.shard` | whole number, 0 to 7 | `1` |
| `widgets.counter.medal.column.essence` | whole number, 0 to 7 | `2` |
| `widgets.counter.medal.column.artisan` | whole number, 0 to 7 | `3` |
| `widgets.counter.medal.disc.column` | whole number, 0 to 7 | `7` |
| `widgets.counter.medal.disc.row` | whole number, 0 to 7 | `2` |
| `widgets.counter.medal.disc.scale` | number, 1 to 2 | `1.1` |
| `widgets.counter.medal.pulse` | number, 0.1 to 1 | `0.8` |
| `widgets.counter.medal.glowAlpha` | number, 0 to 1 | `0.9` |
| `widgets.counter.medal.amount.font` | font role | `"large"` |
| `widgets.counter.medal.caption.font` | font role | `"small"` |
| `widgets.counter.medal.gain.font` | font role | `"small"` |
| `widgets.counter.medal.amount.color` | palette name | `"text"` |
| `widgets.counter.medal.caption.color` | palette name | `"muted"` |
| `widgets.counter.medal.gain.color` | palette name | `"success"` |
| `widgets.counter.token.gold` | palette name | `"caution"` |
| `widgets.counter.token.silver` | palette name | `"muted"` |
| `widgets.counter.token.copper` | palette name | `"danger"` |
| `widgets.counter.token.ash` | palette name | `"muted"` |
| `widgets.counter.token.shard` | palette name | `"selected"` |
| `widgets.counter.token.essence` | palette name | `"success"` |
| `widgets.counter.token.artisan` | palette name | `"caution"` |
| `widgets.round.brick` | brick name, slot `round` | `"default"` |
| `widgets.round.size` | whole number, 16 to 64 | `28` |
| `widgets.round.fill` | palette name | `"card"` |
| `widgets.round.border` | palette name | `"borderDim"` |
| `widgets.round.activeFill` | palette name | `"selected"` |
| `widgets.round.activeBorder` | palette name | `"focus"` |
| `widgets.round.text` | palette name | `"text"` |
| `widgets.round.activeText` | palette name | `"selectedText"` |
| `widgets.round.hover` | palette name | `"rowHover"` |
| `widgets.zoom.brick` | brick name, slot `zoom` | `"default"` |
| `widgets.zoom.height` | whole number, 14 to 40 | `22` |
| `widgets.zoom.gap` | whole number, 0 to 16 | `4` |
| `widgets.zoom.fill` | palette name | `"card"` |
| `widgets.zoom.border` | palette name | `"borderDim"` |
| `widgets.zoom.text` | palette name | `"text"` |
| `widgets.zoom.button` | palette name | `"button"` |
| `widgets.miniview.brick` | brick name, slot `miniview` | `"default"` |
| `widgets.miniview.width` | whole number, 60 to 400 | `190` |
| `widgets.miniview.height` | whole number, 40 to 300 | `198` |
| `widgets.miniview.fill` | palette name | `"bg"` |
| `widgets.miniview.border` | palette name | `"border"` |
| `widgets.miniview.view` | palette name | `"focus"` |
| `widgets.miniview.viewBorder` | palette name | `"focus"` |
| `widgets.miniview.dot` | palette name | `"heading"` |
| `widgets.miniview.viewAlpha` | number, 0 to 1 | `0.2` |
| `widgets.miniview.showDot` | `true` or `false` | `false` |
| `widgets.tipcard.brick` | brick name, slot `tipcard` | `"default"` |
| `widgets.tipcard.frame` | `FLAT`, `LARGE`, `SMALL` | `"SMALL"` |
| `widgets.tipcard.fill` | palette name | `"card"` |
| `widgets.tipcard.border` | palette name | `"borderDim"` |
| `widgets.tipcard.title` | palette name | `"heading"` |
| `widgets.tipcard.text` | palette name | `"text"` |
| `widgets.tipcard.muted` | palette name | `"muted"` |
| `widgets.tipcard.width` | whole number, 120 to 480 | `220` |
| `widgets.tipcard.padding` | whole number, 2 to 24 | `8` |
| `widgets.map.brick` | brick name, slot `map` | `"default"` |
| `widgets.map.gap` | whole number, 0 to 8 | `1` |
| `widgets.map.frame` | `FLAT`, `LARGE`, `SMALL` | `"FLAT"` |
| `widgets.map.border` | palette name | `"borderDim"` |
| `widgets.map.label.font` | `small`, `normal`, `large` or `button` | `"small"` |
| `widgets.map.label.min` | whole number, 16 to 200 | `36` |
| `widgets.map.accent.fill` | palette name | `"buttonBorder"` |
| `widgets.map.gray.low` | palette name | `"card"` |
| `widgets.map.gray.high` | palette name | `"borderDim"` |

### Queue

The queue views: pills, dots, bars, rings, groups and tables.

| Parameter | Accepts | Default |
| --- | --- | --- |
| `widgets.queue.shape` | `bevel`, `round`, `square` | `"bevel"` |
| `widgets.queue.radius` | whole number, 0 to 16 | no value in Azeroth |
| `widgets.queue.gap` | whole number, 0 to 20 | `1` |
| `widgets.queue.pill.height` | whole number, 8 to 40 | `16` |
| `widgets.queue.pill.pad` | whole number, 0 to 20 | `6` |
| `widgets.queue.dot.size` | whole number, 4 to 24 | `8` |
| `widgets.queue.bar.width` | whole number, 20 to 300 | `60` |
| `widgets.queue.bar.height` | whole number, 2 to 24 | no value in Azeroth |
| `widgets.queue.range.width` | whole number, 20 to 300 | `80` |
| `widgets.queue.ring.size` | whole number, 12 to 96 | `36` |
| `widgets.queue.ring.compact` | whole number, 12 to 48 | `22` |
| `widgets.queue.ring.color` | palette name | `"success"` |
| `widgets.queue.counter.size` | whole number, 12 to 64 | `29` |
| `widgets.queue.band.label.size` | number, 6 to 40 | `10.5` |
| `widgets.queue.band.value.size` | number, 6 to 40 | `20` |
| `widgets.queue.band.sub1.size` | number, 6 to 40 | `11.5` |
| `widgets.queue.band.sub2.size` | number, 6 to 40 | `10.5` |
| `widgets.queue.group.headHeight` | whole number, 16 to 80 | `34` |
| `widgets.queue.group.rowHeight` | whole number, 12 to 60 | `24` |
| `widgets.queue.group.headBg` | palette name | `"card"` |
| `widgets.queue.group.headEdge` | palette name | `"borderDim"` |
| `widgets.queue.group.bodyBg` | palette name | `"bgSoft"` |
| `widgets.queue.group.edgeAlpha` | number, 0 to 1 | no value in Azeroth |
| `widgets.queue.group.guide` | `true` or `false` | no value in Azeroth |
| `widgets.queue.table.row` | whole number, 10 to 80 | `28` |
| `widgets.queue.table.style` | `card`, `flat`, `line`, `pill`, `plain`, `zebra` | no value in Azeroth |
| `widgets.queue.table.gap` | whole number, 0 to 12 | no value in Azeroth |

### Saves

The Saves panel of the skill tree: rows, cells, groups, the drawer and the sizes of its views.

| Parameter | Accepts | Default |
| --- | --- | --- |
| `widgets.saves.brick` | brick name, slot `saves` | `"default"` |
| `widgets.saves.tiled` | `true` or `false` | `false` |
| `widgets.saves.view` | `gauge`, `grid`, `list` | `"grid"` |
| `widgets.saves.detail` | `dock`, `inline` | `"dock"` |
| `widgets.saves.denseTipAnchor` | `ANCHOR_BOTTOMLEFT`, `ANCHOR_BOTTOMRIGHT`, `ANCHOR_CURSOR`, `ANCHOR_LEFT`, `ANCHOR_RIGHT`, `ANCHOR_TOPLEFT`, `ANCHOR_TOPRIGHT` | `"ANCHOR_LEFT"` |
| `widgets.saves.denseTipGap` | number, -100 to 100 | `0` |
| `widgets.saves.width` | whole number, 160 to 400 | `240` |
| `widgets.saves.fold` | number, 0 to 2 | `0.3` |
| `widgets.saves.font` | `small`, `normal`, `large` or `button` | `"normal"` |
| `widgets.saves.small.font` | `small`, `normal`, `large` or `button` | `"small"` |
| `widgets.saves.row.height` | whole number, 20 to 48 | `28` |
| `widgets.saves.row.gap` | whole number, 0 to 10 | `2` |
| `widgets.saves.row.frame` | `FLAT`, `LARGE`, `SMALL` | `"FLAT"` |
| `widgets.saves.row.fill` | palette name | `"well"` |
| `widgets.saves.row.border` | palette name | `"borderDim"` |
| `widgets.saves.row.hover` | palette name | `"rowHover"` |
| `widgets.saves.row.selected` | palette name | `"selected"` |
| `widgets.saves.cell.size` | whole number, 36 to 80 | `50` |
| `widgets.saves.cell.gap` | whole number, 0 to 12 | `5` |
| `widgets.saves.cell.frame` | `FLAT`, `LARGE`, `SMALL` | `"FLAT"` |
| `widgets.saves.cell.fill` | palette name | `"card"` |
| `widgets.saves.group.frame` | `FLAT`, `LARGE`, `SMALL` | `"FLAT"` |
| `widgets.saves.group.fill` | palette name | `"card"` |
| `widgets.saves.group.color` | palette name | `"heading"` |
| `widgets.saves.group.upper` | `true` or `false` | `false` |
| `widgets.saves.drawer.frame` | `FLAT`, `LARGE`, `SMALL` | `"SMALL"` |
| `widgets.saves.drawer.fill` | palette name | `"well"` |
| `widgets.saves.drawer.border` | palette name | `"borderDim"` |
| `widgets.saves.owned` | palette name | `"success"` |
| `widgets.saves.now` | palette name | `"caution"` |
| `widgets.saves.later` | palette name | `"heading"` |
| `widgets.saves.ring.size` | whole number, 12 to 32 | `18` |
| `widgets.saves.ring.big` | whole number, 24 to 64 | `38` |
| `widgets.saves.dot.size` | whole number, 4 to 24 | `8` |
| `widgets.saves.dot.border` | palette name | `"borderDim"` |
| `widgets.saves.coin.size` | whole number, 4 to 24 | `6` |
| `widgets.saves.coin.border` | palette name | `"borderDim"` |
| `widgets.saves.coin.line` | `true` or `false` | `false` |
| `widgets.saves.metric.pad` | whole number, 0 to 20 | `4` |
| `widgets.saves.metric.inset` | whole number, 0 to 5 | `1` |
| `widgets.saves.metric.gap` | whole number, 0 to 20 | `4` |
| `widgets.saves.metric.iconSize` | whole number, 4 to 32 | `12` |
| `widgets.saves.metric.chevronSize` | whole number, 4 to 32 | `10` |
| `widgets.saves.metric.dotsWidth` | whole number, 8 to 40 | `16` |
| `widgets.saves.metric.stateTrim` | whole number, 0 to 12 | `4` |
| `widgets.saves.metric.stateShift` | whole number, 0 to 12 | `2` |
| `widgets.saves.metric.pctWidth` | whole number, 16 to 64 | `32` |
| `widgets.saves.metric.pctGap` | whole number, 0 to 12 | `2` |
| `widgets.saves.metric.menuReserve` | whole number, 0 to 40 | `18` |
| `widgets.saves.metric.checkReserve` | whole number, 0 to 30 | `12` |
| `widgets.saves.metric.slotInset` | whole number, 0 to 12 | `3` |
| `widgets.saves.metric.markLeft` | whole number, 0 to 40 | `18` |
| `widgets.saves.metric.dotTop` | whole number, 0 to 20 | `5` |
| `widgets.saves.metric.coinTop` | whole number, 0 to 20 | `6` |
| `widgets.saves.metric.nameTop` | whole number, 0 to 30 | `10` |
| `widgets.saves.metric.nameLines` | whole number, 1 to 6 | `3` |
| `widgets.saves.metric.miniBar` | whole number, 1 to 10 | `3` |
| `widgets.saves.metric.stripWidth` | whole number, 1 to 10 | `3` |
| `widgets.saves.metric.coinGap` | whole number, 0 to 20 | `6` |
| `widgets.saves.metric.doneWidth` | whole number, 20 to 120 | `60` |
| `widgets.saves.metric.toggleMin` | whole number, 8 to 60 | `20` |
| `widgets.saves.metric.cursorHeight` | whole number, 8 to 40 | `16` |
| `widgets.saves.metric.levelStep` | whole number, 0 to 5 | `2` |
| `widgets.saves.metric.listMargin` | whole number, 0 to 30 | `8` |
| `widgets.saves.metric.doubleClick` | number, 0.1 to 2 (seconds between two clicks of a double click) | `0.4` |
| `widgets.saves.metric.minBar` | number, 0 to 1 | `0.01` |
| `widgets.saves.metric.nodesShare` | number, 0.1 to 1 | `0.55` |
| `widgets.saves.metric.restShare` | number, 0.1 to 1 | `0.42` |
| `widgets.saves.metric.percentSuffix` | text | `"%"` |
| `widgets.saves.metric.countSeparator` | text | `" · "` |
| `widgets.saves.metric.unknown` | text | `"?"` |
| `saves.hoverMarginAdd` | number, -100 to 100 (pixels added to the hover zone of the Saves list) | `0` |

## Kit

Sizes and colors of the [Kit](../guides/kit.md): margins, icons, badges, progress bars, lists, tables, notifications, charts, dialogs, minimap buttons, models and combat fading.

| Parameter | Accepts | Default |
| --- | --- | --- |
| `kit.quality.0` | color `0xRRGGBB` | `0x9D9D9D` |
| `kit.quality.1` | color `0xRRGGBB` | `0xFFFFFF` |
| `kit.quality.2` | color `0xRRGGBB` | `0x1EFF00` |
| `kit.quality.3` | color `0xRRGGBB` | `0x0070DD` |
| `kit.quality.4` | color `0xRRGGBB` | `0xA335EE` |
| `kit.quality.5` | color `0xRRGGBB` | `0xFF8000` |
| `kit.quality.6` | color `0xRRGGBB` | `0xE6CC80` |
| `kit.category.offensive` | color `0xRRGGBB` | `0xE05A4E` |
| `kit.category.defensive` | color `0xRRGGBB` | `0x4A9BE0` |
| `kit.category.resource` | color `0xRRGGBB` | `0x4CC26A` |
| `kit.category.utility` | color `0xRRGGBB` | `0xF08A28` |
| `kit.category.mobility` | color `0xRRGGBB` | `0xB06AE0` |
| `kit.affix.equipped` | color `0xRRGGBB` | `0x4DC26B` |
| `kit.affix.none` | color `0xRRGGBB` | `0x808080` |
| `kit.followLevel` | whole number, 0 to 100 | `1` |
| `kit.followAbove` | `true` or `false` | `true` |
| `kit.followLevelInside` | whole number, 0 to 200 | `40` |
| `kit.followLevelBase` | whole number, 0 to 200 | `40` |
| `kit.releaseLevel` | whole number, 0 to 20 | `1` |
| `kit.padding` | whole number, 0 to 40 | `8` |
| `kit.spacing` | whole number, 0 to 40 | `6` |
| `kit.inset` | whole number, 0 to 20 | `4` |
| `kit.gap` | whole number, 0 to 20 | `2` |
| `kit.columns` | whole number, 1 to 20 | `4` |
| `kit.wrap` | whole number, 40 to 2000 | `320` |
| `kit.text.font` | `small`, `normal`, `large` or `button` | `"small"` |
| `kit.bar.color` | palette name | `"card"` |
| `kit.bar.border` | palette name | `"borderDim"` |
| `kit.header` | whole number, 12 to 60 | `30` |
| `kit.control` | whole number, 8 to 60 | `22` |
| `kit.version.font` | `small`, `normal`, `large` or `button` | `"small"` |
| `kit.version.color` | palette name | `"muted"` |
| `kit.version.alpha` | number, 0 to 1 | `0.85` |
| `kit.version.gap` | whole number, 0 to 40 | `6` |
| `kit.version.y` | number, -20 to 20 | `0` |
| `kit.search.icon` | texture path, or `""` for none | `"Interface\\Common\\UI-Searchbox-Icon"` |
| `kit.portrait.size` | whole number, 20 to 96 | `48` |
| `kit.portrait.out` | number, 0 to 0.5 | `0.15` |
| `kit.grip.size` | whole number, 8 to 40 | `16` |
| `kit.grip.level` | whole number, 1 to 40 | `12` |
| `kit.grip.color` | palette name | `"heading"` |
| `kit.grip.up` | texture path | `"Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up"` |
| `kit.grip.down` | texture path | `"Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down"` |
| `kit.icon.size` | whole number, 12 to 96 | `32` |
| `kit.icon.inset` | whole number, 0 to 12 | `2` |
| `kit.icon.trim` | number, 0 to 0.2 | `0.08` |
| `kit.icon.color` | palette name | `"checkbox"` |
| `kit.icon.border` | palette name | `"buttonBorder"` |
| `kit.icon.hover` | palette name | `"buttonHover"` |
| `kit.icon.checked` | palette name | `"checked"` |
| `kit.badge.size` | whole number, 6 to 40 | `14` |
| `kit.badge.level` | whole number, 1 to 10 | `3` |
| `kit.badge.color` | palette name | `"focus"` |
| `kit.badge.text` | palette name | `"selectedText"` |
| `kit.band.height` | whole number, 12 to 60 | `22` |
| `kit.band.alpha` | number, 0 to 1 | `0.35` |
| `kit.band.text` | palette name | `"text"` |
| `kit.tag.color` | palette name | `"borderDim"` |
| `kit.tag.text` | palette name | `"text"` |
| `kit.tag.font` | `small`, `normal`, `large` or `button` | `"small"` |
| `kit.tag.padding` | whole number, 0 to 20 | `8` |
| `kit.questlog.check` | whole number, 8 to 32 | `18` |
| `kit.questlog.gap` | whole number, 0 to 20 | `4` |
| `kit.questlog.box.size` | whole number, 8 to 32 | `22` |
| `kit.questlog.box.x` | whole number, -40 to 40 | `-10` |
| `kit.questlog.tabs.x` | whole number, 0 to 80 | `20` |
| `kit.questlog.tabs.y` | whole number, -20 to 20 | `2` |
| `kit.progress.height` | whole number, 4 to 60 | `14` |
| `kit.progress.color` | palette name | `"checked"` |
| `kit.progress.background` | palette name | `"bgSoft"` |
| `kit.progress.border` | palette name | `"borderDim"` |
| `kit.row` | whole number, 10 to 60 | `20` |
| `kit.slot` | whole number, 10 to 80 | `24` |
| `kit.slot.zone.tint` | number, 0 to 1 | `0.3` |
| `kit.slot.zone.edge` | whole number, 1 to 6 | `1` |
| `kit.swatch.size` | whole number, 4 to 40 | `10` |
| `kit.indent` | whole number, 0 to 60 | `12` |
| `kit.list` | whole number, 40 to 800 | `200` |
| `kit.collection.color` | palette name | `"bgSoft"` |
| `kit.collection.border` | palette name | `"borderDim"` |
| `kit.collection.padding` | whole number, 0 to 30 | `4` |
| `kit.rows.action` | whole number, 8 to 60 | `18` |
| `kit.rows.fill` | palette name | `"checked"` |
| `kit.rows.fillAlpha` | number, 0 to 1 | `0.3` |
| `kit.rows.mark` | palette name | `"danger"` |
| `kit.rows.markAlpha` | number, 0 to 1 | `0.2` |
| `kit.rows.suffix` | palette name | `"muted"` |
| `kit.rows.medium.height` | whole number, 10 to 80 | `24` |
| `kit.rows.medium.font` | `small`, `normal`, `large` or `button` | `"normal"` |
| `kit.rows.large.height` | whole number, 10 to 80 | `30` |
| `kit.rows.large.font` | `small`, `normal`, `large` or `button` | `"large"` |
| `kit.scroll.width` | whole number, 40 to 2000 | `320` |
| `kit.scroll.height` | whole number, 40 to 2000 | `240` |
| `kit.table.row` | whole number, 10 to 60 | `18` |
| `kit.table.sort` | whole number, 4 to 24 | `8` |
| `kit.table.column` | whole number, 10 to 200 | `20` |
| `kit.table.selected` | palette name | `"buttonHoverFill"` |
| `kit.table.hover` | palette name | `"buttonHoverFill"` |
| `kit.table.indent` | whole number, 0 to 40 | `14` |
| `kit.table.bar.height` | whole number, 2 to 20 | `6` |
| `kit.table.bar.fill` | palette name | `"checked"` |
| `kit.table.bar.back` | palette name | `"bgSoft"` |
| `kit.table.group.fill` | palette name | `"card"` |
| `kit.table.group.chevron` | palette name | `"text"` |
| `kit.toast.width` | whole number, 100 to 600 | `260` |
| `kit.toast.duration` | number, 1 to 30 | `4` |
| `kit.toast.top` | whole number, 0 to 600 | `120` |
| `kit.toast.icon` | whole number, 12 to 64 | `24` |
| `kit.toast.fade` | number, 0 to 5 | `0.5` |
| `kit.problem.alert.width` | whole number, 100 to 600 | `300` |
| `kit.problem.alert.max` | whole number, 1 to 10 | `3` |
| `kit.problem.alert.color` | palette name | `"bgSoft"` |
| `kit.problem.discreet.duration` | number, 1 to 30; no longer used | `6` |
| `kit.problem.discreet.quiet` | number, 0 to 3600; no longer used | `60` |
| `kit.drag` | whole number, 0 to 60 | `12` |
| `kit.ghost.width` | whole number, 20 to 600 | `170` |
| `kit.ghost.color` | palette name | `"selected"` |
| `kit.ghost.border` | palette name | `"focus"` |
| `kit.handle` | whole number, 6 to 40 | `12` |
| `kit.dot.color` | palette name | `"thumb"` |
| `kit.dot.hover` | palette name | `"buttonHover"` |
| `kit.pointer` | whole number, 16 to 160 | `48` |
| `kit.aim.every` | number, 0.01 to 1 | `0.05` |
| `kit.timer.every` | number, 0.01 to 1 | `0.1` |
| `kit.timer.font` | `small`, `normal`, `large` or `button` | `"small"` |
| `kit.chart.color` | palette name | `"checked"` |
| `kit.chart.height` | whole number, 20 to 400 | `60` |
| `kit.chart.background` | palette name | `"bgSoft"` |
| `kit.chart.border` | palette name | `"borderDim"` |
| `kit.chart.column` | palette name | `"bgSoft"` |
| `kit.chart.label` | palette name | `"muted"` |
| `kit.chart.value` | palette name | `"text"` |
| `kit.chart.font` | `small`, `normal`, `large` or `button` | `"small"` |
| `kit.chart.line` | whole number, 8 to 40 | `14` |
| `kit.chart.series.s1` | color `0xRRGGBB` | `0xFFD100` |
| `kit.chart.series.s2` | color `0xRRGGBB` | `0x0070DD` |
| `kit.chart.series.s3` | color `0xRRGGBB` | `0xA335EE` |
| `kit.chart.series.s4` | color `0xRRGGBB` | `0x1EFF00` |
| `kit.chart.series.s5` | color `0xRRGGBB` | `0xFF8000` |
| `kit.chart.others` | color `0xRRGGBB` | `0x9D9D9D` |
| `kit.dialog.width` | whole number, 160 to 800 | `320` |
| `kit.dialog.copy` | whole number, 20 to 400 | `80` |
| `kit.dialog.button` | whole number, 20 to 200 | `80` |
| `kit.dialog.choices` | whole number, 1 to 20 | `6` |
| `kit.dialog.offset` | number, -600 to 600 | `120` |
| `kit.dialog.field.color` | palette name | `"bgSoft"` |
| `kit.dialog.field.border` | palette name | `"borderDim"` |
| `kit.dialog.title.font` | `small`, `normal`, `large` or `button` | `"normal"` |
| `kit.dialog.title.color` | palette name | `"heading"` |
| `kit.dialog.title.align` | `CENTER`, `LEFT`, `RIGHT` | `"CENTER"` |
| `kit.dialog.wide` | whole number, 160 to 900 | `440` |
| `kit.dialog.rich.padding` | whole number, 0 to 60 | `16` |
| `kit.dialog.rich.spacing` | whole number, 0 to 40 | `10` |
| `kit.dialog.rich.title.font` | `small`, `normal`, `large` or `button` | `"large"` |
| `kit.dialog.rich.title.color` | palette name | `"heading"` |
| `kit.dialog.rich.title.align` | `CENTER`, `LEFT`, `RIGHT` | `"LEFT"` |
| `kit.dialog.rich.text.font` | `small`, `normal`, `large` or `button` | `"small"` |
| `kit.dialog.rich.text.color` | palette name | `"muted"` |
| `kit.dialog.rich.text.align` | `CENTER`, `LEFT`, `RIGHT` | `"LEFT"` |
| `kit.dialog.danger.color` | palette name | `"danger"` |
| `kit.dialog.danger.border` | palette name | `"danger"` |
| `kit.minimap.brick` | brick name, slot `minimap` | `"native"` |
| `kit.minimap.size` | whole number, 16 to 48 | `31` |
| `kit.minimap.inset` | whole number, 0 to 16 | `4` |
| `kit.minimap.ring` | whole number, 0 to 12 | `2` |
| `kit.minimap.offset` | number, -40 to 60 | `10` |
| `kit.minimap.corner` | number, 0 to 40 | `10` |
| `kit.minimap.angle` | number, 0 to 360 | `225` |
| `kit.minimap.group.angle` | number, 0 to 360 | `245` |
| `kit.minimap.group.columns` | whole number, 1 to 12 | `4` |
| `kit.model.width` | whole number, 40 to 800 | `160` |
| `kit.model.height` | whole number, 40 to 800 | `220` |
| `kit.model.turn` | number, 0 to 1 | `0.02` |
| `kit.model.zoom.step` | number, 0 to 2 | `0.25` |
| `kit.model.zoom.min` | number, -10 to 0 | `-1` |
| `kit.model.zoom.max` | number, 0 to 10 | `3` |
| `kit.combatAlpha` | number, 0 to 1 | `0.3` |
| `kit.animation` | number, 0 to 2 | `0.15` |
| `kit.rescale.delay` | number, 0 to 1 | `0.01` |

`kit.slot.zone.tint` and `kit.slot.zone.edge` draw the zones of [item slots](elements.md#itemslot), set by `SetZone`. `tint` is the opacity of the zone color laid over an empty slot: 0 shows no color, 1 hides the slot under it. `edge` is the thickness, in pixels, of the lines drawn along the sides of the zone. `kit.slot` itself is the height of the [slot](elements.md#slot) element, not of item slots.

`kit.version.*` is EbonAPI's version number, shown after the title of a window created with `version = true`: its font, its color, its opacity, the room in pixels between it and the title (`gap`), and how many pixels it moves up or down (`y`). `kit.search.icon` is the magnifier that opens the search box of a window created with a `search` field. `kit.portrait.*` is the round portrait of a window created with `portrait = true`: its size, and the part of it that goes past the side of the window (`out`, 0.15 for 15%). `kit.grip.*` is the [resize grip](../guides/kit.md#resize-grip): its size, its pictures (`up`, and `down` while the player pulls it), its color, and how many levels above the window it is drawn (`level`, used for the portrait too). `kit.swatch.size` is the size of a [swatch](elements.md#swatch) that has no `size` field.

### Tabs and item rows

The [iconTabs](elements.md#icontabs), [tabRow](elements.md#tabrow) and [itemCell](elements.md#itemcell) elements.

| Parameter | Accepts | Default |
| --- | --- | --- |
| `iconTabs.cell.size` | whole number, 12 to 96 | `40` |
| `iconTabs.cell.gap` | whole number, 0 to 40 | `1` |
| `iconTabs.icon.size` | whole number, 8 to 96 | `32` |
| `iconTabs.small.cell.size` | whole number, 12 to 96 | `28` |
| `iconTabs.small.cell.gap` | whole number, 0 to 40 | `2` |
| `iconTabs.small.icon.size` | whole number, 8 to 96 | `22` |
| `iconTabs.disabled.tint` | number, 0 to 1 | `0.6` |
| `iconTabs.mark.blend` | `ADD`, `BLEND` | `"ADD"` |
| `iconTabs.mark.selected.texture` | texture path, or `""` for none | `"Interface\\QuestFrame\\UI-QuestLogTitleHighlight"` |
| `iconTabs.mark.hover.texture` | texture path, or `""` for none | `"Interface\\QuestFrame\\UI-QuestLogTitleHighlight"` |
| `iconTabs.mark.selected.color` | palette name | `"selected"` |
| `iconTabs.mark.hover.color` | palette name | `"selected"` |
| `tabRow.height` | whole number, 8 to 60 | `22` |
| `tabRow.first.inset` | whole number, 0 to 40 | `4` |
| `tabRow.gap` | whole number, 0 to 20 | `2` |
| `tabRow.pad` | whole number, 0 to 40 | `12` |
| `tabRow.edge` | whole number, 1 to 4 | `1` |
| `tabRow.mark.drop` | whole number, 0 to 4 | `1` |
| `tabRow.frame.rest` | color `0xRRGGBB` | `0x595959` |
| `tabRow.frame.mark` | color `0xRRGGBB` | `0xE6BF4D` |
| `tabRow.tone.rest` | number, 0 to 1 | `0.3` |
| `tabRow.tone.mark` | number, 0 to 1 | `0.45` |
| `tabRow.tone.edge` | number, 0 to 1 | `0.7` |
| `itemCell.height` | whole number, 16 to 120 | `48` |
| `itemCell.pad` | whole number, 0 to 20 | `5` |
| `itemCell.icon.size` | whole number, 12 to 96 | `36` |
| `itemCell.icon.gap` | whole number, 0 to 40 | `8` |
| `itemCell.border.size` | whole number, 1 to 4 | `1` |
| `itemCell.cost.size` | whole number, 8 to 48 | `20` |
| `itemCell.cost.coin` | whole number, 8 to 48 | `14` |
| `itemCell.cost.gap` | whole number, 0 to 20 | `4` |
| `itemCell.cost.spacing` | whole number, 0 to 40 | `8` |
| `itemCell.stock.inset` | whole number, 0 to 20 | `2` |
| `itemCell.count.inset` | whole number, 0 to 20 | `2` |
| `itemCell.fill.alpha` | number, 0 to 1 | `0.85` |
| `itemCell.dimmed.color` | palette name | `"danger"` |

**iconTabs.** `cell.size` is the side of a tab, `cell.gap` the room between two tabs and `icon.size` the side of the icon in a tab. The `small.*` values replace them for `size = "small"`. `disabled.tint` is how bright the icon of a disabled tab stays: 1 keeps it, 0 makes it black. `mark.*` is the light behind the selected tab and behind the tab under the mouse: its picture, its color, and how it mixes with what is under it (`ADD` brightens, `BLEND` paints over). Its opacity is `nav.tab.glow.selected` and `nav.tab.glow.hover`, in [Column](#column).

**tabRow.** `height` is the height of the row. `first.inset` is the room before the first tab, `gap` the room between two tabs and `pad` the room on each side of a tab's text. `edge` is the thickness of the lines around each tab. `mark.drop` is how many pixels the selected tab drops onto the line. The lines of a tab take `frame.rest`, those of the selected tab `frame.mark`, and those of the tab under the mouse the `buttonBorder` color. The line under the row is `borderDim` and the selected tab is filled with `card`. A tab with a `tone` mixes that color into `card`: `tone.rest` is its share in the fill, `tone.mark` its share in the fill of the selected tab, and `tone.edge` its share in the lines at rest; the lines take the full color when the tab is selected or under the mouse.

**itemCell.** `height` is the height of the row and `pad` the room inside its border. `icon.size` is the side of the dark box of the icon, and `icon.gap` the room between that box and the name. `border.size` is the thickness of the border of the row, of the icon box and of the cost frames. `cost.size` is the side of a cost's framed icon, `cost.coin` the side of the icon of a `plain` cost, `cost.gap` the room between an amount and its icon, and `cost.spacing` the room between two costs. `stock.inset` and `count.inset` are the room between a corner of the icon and the stock or the count. `fill.alpha` is the opacity of the row's background, in the `card` color. `dimmed.color` tints the icon of a `dimmed` item.

## Board

ProjectEbonhold's Hero's Call Board (the window `EbonholdCallboardFrame`), dressed by the skin, and the [cards](elements.md#card) of the Kit, which look like its rows. `board.dress` is `false` in Azeroth, whose look is already the board's, and `true` in AutoCallboard and every skin that starts from it. Each other parameter has its value in Azeroth: a skin that writes none of them dresses the board with its fonts, palette and bricks. See [Dressing the Hero's Call Board](../guides/skins.md#dressing-the-heros-call-board).

| Parameter | Accepts | Default |
| --- | --- | --- |
| `board.dress` | `true` or `false` | `false` |
| `board.portrait` | `true` or `false` | `true` |
| `board.frame` | `FLAT`, `LARGE`, `SMALL` | `"LARGE"` |
| `board.color` | palette name | `"bg"` |
| `board.border` | palette name | `"border"` |
| `board.title.font` | `small`, `normal`, `large` or `button` | `"normal"` |
| `board.title.color` | palette name | `"heading"` |
| `board.title.align` | `CENTER`, `SIDE` | `"CENTER"` |
| `board.title.x` | number, -60 to 200 | `20` |
| `board.title.y` | number, 0 to 60 | `15` |
| `board.name.font` | `small`, `normal`, `large` or `button` | `"large"` |
| `board.name.color` | palette name | `"text"` |
| `board.heading.font` | `small`, `normal`, `large` or `button` | `"normal"` |
| `board.heading.color` | palette name | `"text"` |
| `board.text.font` | `small`, `normal`, `large` or `button` | `"normal"` |
| `board.text.color` | palette name | `"text"` |
| `board.note.font` | `small`, `normal`, `large` or `button` | `"small"` |
| `board.note.color` | palette name | `"heading"` |
| `board.objective.done` | palette name | `"muted"` |
| `board.header.height` | whole number, 10 to 60 | `20` |
| `board.header.font` | `small`, `normal`, `large` or `button` | `"small"` |
| `board.header.color` | palette name | `"heading"` |
| `board.header.line` | palette name | `"heading"` |
| `board.header.fold` | number, 0 to 2 | `0.3` |
| `board.header.room` | whole number, 0 to 40 | `8` |
| `board.row.height` | whole number, 20 to 120 | `46` |
| `board.row.gap` | whole number, 0 to 40 | `4` |
| `board.row.icon` | whole number, 12 to 64 | `30` |
| `board.row.font` | `small`, `normal`, `large` or `button` | `"normal"` |
| `board.panel.color` | palette name | `"bgSoft"` |
| `board.panel.border` | palette name | `"borderDim"` |
| `board.strip.color` | palette name | `"card"` |
| `board.strip.rule` | palette name | `"borderDim"` |
| `board.tab.idle` | palette name | `"button"` |
| `board.tab.border` | palette name | `"buttonBorder"` |
| `board.tab.padding` | whole number, 0 to 40 | `4` |
| `board.button.idle` | palette name | `"card"` |
| `board.art.frame` | `true` or `false` | `true` |
| `board.card.brick` | brick name, slot `card` | `"default"` |
| `board.cardHeader.brick` | brick name, slot `cardHeader` | `"default"` |
| `board.picture.brick` | brick name, slot `picture` | `"default"` |
| `board.slot.brick` | brick name, slot `slot` | `"default"` |
| `board.pe.row` | whole number, 20 to 120 | `46` |
| `board.pe.gap` | whole number, 0 to 20 | `4` |
| `board.pe.head` | whole number, 10 to 60 | `20` |
| `board.pe.portrait.size` | whole number, 20 to 120 | `60` |
| `board.pe.portrait.left` | whole number, -20 to 40 | `7` |
| `board.pe.portrait.top` | whole number, -40 to 20 | `-6` |
| `board.pe.portrait.inset` | whole number, 0 to 10 | `2` |
| `board.pe.star.size` | whole number, 6 to 40 | `14` |
| `board.pe.star.x` | whole number, -20 to 20 | `6` |
| `board.pe.star.y` | whole number, -20 to 20 | `3` |
| `board.pe.star.color` | palette name | `"heading"` |
| `board.pe.toggle.size` | whole number, 6 to 40 | `14` |
| `board.pe.toggle.x` | whole number, -20 to 20 | `2` |
| `board.pe.toggle.y` | whole number, -20 to 20 | `2` |
| `board.pe.toggle.color` | palette name | `"heading"` |
| `board.pe.toggle.open` | text | `"-"` |
| `board.pe.toggle.close` | text | `"+"` |
| `board.pe.frame.margin` | whole number, 0 to 30 | `10` |

What each one dresses:

| Parameter | On the board |
| --- | --- |
| `board.portrait` | `false` hides the round portrait in the top left corner |
| `board.frame`, `board.color`, `board.border` | the backdrop that replaces the stretched quest log frame, in the frame size of the skin (`LARGE` as the windows of EbonAPI), with the window's decor and shadow (`window.*`) |
| `board.title.*` | the title "Hero's Call Board": `CENTER` from the top middle, `SIDE` from the top left corner, `x` and `y` pixels away |
| `board.name.*` | the title of the contract shown in the detail |
| `board.heading.*` | "Objectives" and "Rewards" |
| `board.text.*` | the text of the contract, the objectives and the gold; the text of an empty tab takes `board.text.font` and `board.note.color` |
| `board.note.*` | the band: item level, caches opened and the resets; the text of the cache bar takes `board.text.color`, the line under the contract's text the palette's `meta` |
| `board.objective.done` | an objective done, which ProjectEbonhold greys |
| `board.header.*` | the group headers of the list ("Today - Durotar"), their line and their height; `board.header.fold` is the time a [stack](elements.md#stack) takes to fold or open a group, in seconds, 0 for none; `board.header.room` the pixels left under a pinned header before what scrolls is cut, in a stack and on the board's list |
| `board.row.*` | the rows of the list: height, gap above each row, size of the icon, font of the title; the line under the title takes `board.note.font` |
| `board.panel.*` | the backdrop of the detail, over its quest paper |
| `board.strip.*` | the band of Objectives and Rewards and its top line |
| `board.tab.idle`, `board.button.idle` | the plate EbonAPI lays under the brick of each tab and of each button of ProjectEbonhold (Accept, Claim All, Close), whatever the brick: it hides what ProjectEbonhold draws there, so a brick without a fill of its own never shows the original text twice |
| `board.art.frame` | `false` leaves the picture of the detail without a frame |
| `board.tab.border`, `board.tab.padding` | the border color of the tabs of ProjectEbonhold and the padding around their text |
| `board.pe.*` | the rows, portrait, star and fold button of ProjectEbonhold's own board: row height and gap, header height, portrait size and position, star and button size, position and color, the signs of the fold button, and the margin of the frame |
| `board.*.brick` | the bricks of the rows, of the headers, of the frame of the picture and of the reward slots, see [Bricks](../guides/skins.md#bricks) |

The cache bar takes `kit.progress.*`, the scroll bar of the list `widgets.scroll.width`, `thumb` and `trackAlpha`, the buttons the brick of `widgets.button.brick`, the cross the brick of `header.close.brick` with `header.close.width`, `size` and `glyph`, the tabs under the window the brick of `nav.tab.brick`, the tooltips of the board `widgets.tooltip.skinned`.

## Skill tree and journal

The Journal window (Echoes, Skill Tree, Transmog, Mounts, Companions, Prestige) and the dense skill tree. `FRAME` means `LARGE`, `SMALL` or `FLAT`. `palette key` means the name of a palette color. The footer tiles of the journal are listed with the other tiles in [Windows](#windows).

| Parameter | Accepts | Default |
| --- | --- | --- |
| `tree.stack.levelStep` | whole number, 0 to 5: frame levels the tree chrome, surface and bottom frame sit above the native frame | `1` |
| `tree.stack.compact` | whole number, 10 to 10000: frame levels of waste tolerated between the lowest and the highest window before the order is packed again | `500` |
| `tree.frames.enabled` | `true` or `false` | `false` |
| `tree.title.top` | number, -60 to 60 | `-10` |
| `tree.title.margin` | whole number, 0 to 200 | `60` |
| `tree.title.drop` | number, -60 to 60 | `-5` |
| `tree.tab.trim` | whole number, 0 to 60 | `18` |
| `tree.search.hide` | `true` or `false` | `false` |
| `tree.piece.frame` | `FRAME` | `"LARGE"` |
| `tree.piece.panel` | `FRAME` | `"FLAT"` |
| `tree.piece.bar` | `FRAME` | `"FLAT"` |
| `tree.piece.scroll` | `FRAME` | `"FLAT"` |
| `tree.piece.slot` | `FRAME` | `"SMALL"` |
| `tree.piece.fill` | palette key | `"bg"` |
| `tree.piece.barBorder` | palette key; the same key as the bar back draws no frame | `"bg"` |
| `tree.bottom.frame` | `FRAME` | `"FLAT"` |
| `tree.bottom.height` | whole number, 16 to 100 | `48` |
| `tree.bottom.wideHeight` | whole number, 16 to 100 | `56` |
| `tree.bottom.edge` | whole number, 0 to 40 | `0` |
| `tree.bottom.fill` | palette key | `"bgSoft"` |
| `tree.bottom.border` | palette key | `"borderDim"` |
| `tree.button.frame` | `FRAME` | `"SMALL"` |
| `tree.button.fill` | palette key | `"button"` |
| `tree.button.border` | palette key | `"buttonBorder"` |
| `tree.banner.frame` | `FRAME` | `"FLAT"` |
| `tree.banner.fill` | palette key | `"bg"` |
| `tree.banner.border` | palette key | `"danger"` |
| `tree.paper.frame` | `FRAME` | `"FLAT"` |
| `tree.paper.fill` | palette key | `"bg"` |
| `tree.paper.border` | palette key | `"border"` |
| `tree.paper.bare` | `true` or `false` | `false` |
| `tree.prestige.circleFrame` | `FRAME` | `"FLAT"` |
| `tree.prestige.animation` | text: `""` for none, or the name of an animation a skin registers in `EbonAPI.PrestigeAnimations` (an unknown name is none) | `"rosace"` |
| `tree.prestige.fill` | palette key | `"bg"` |
| `tree.prestige.border` | palette key | `"buttonBorder"` |
| `tree.prestige.barFill` | text: a palette color name; `""` keeps the native art | `"buttonBorder"` |
| `tree.prestige.barDesaturate` | `true` or `false` | `true` |
| `tree.prestige.text` | text: palette key of the texts of the Prestige panels; `""` keeps the native color | `""` |
| `tree.journal.height` | whole number, 400 to 1200 | `608` |
| `tree.journal.footerHeight` | whole number, 10 to 200 | `36` |
| `tree.journal.footer.SkillTree` | list of texts: global names of the native pieces placed in the footer tile | `{ "skillTreeBottomBar" }` |
| `tree.journal.footer.Transmog` | list of texts, as above | `{ "WardrobeTransmogFrame.ApplyButton" }` |
| `tree.journal.footer.Mounts` | list of texts, as above | `{ "MountJournal.MountButton" }` |
| `tree.journal.footer.Companions` | list of texts, as above | `{ "PetJournal.SummonButton" }` |
| `tree.journal.tabs` | list of texts | `{ "Echoes", "SkillTree", "Transmog", "Mounts", "Companions", "Prestige" }` |
| `tree.journal.portraitSize` | whole number, 20 to 200 | `78` |
| `tree.journal.portraitLeft` | number, -100 to 100 | `-14` |
| `tree.journal.portraitTop` | number, -100 to 100 | `11` |
| `tree.journal.iconLeft` | number, -100 to 100 | `-6` |
| `tree.journal.portraitMargin` | whole number, 0 to 20 | `2` |
| `tree.journal.ringColor` | text | `""` |
| `tree.journal.ringInset` | whole number, 0 to 20: pixels the ring disc spans beyond the icon on each side | `2` |
| `tree.journal.fadeAlpha` | number, 0 to 1 | `0` |
| `journal.tab.seat.leftAdd` | whole number, -50 to 50 | `0` |
| `journal.tab.seat.topAdd` | whole number, -50 to 50 | `0` |
| `journal.tab.seat.rightAdd` | whole number, -50 to 50 | `0` |
| `journal.tab.seat.bottomAdd` | whole number, -50 to 50 | `0` |
| `journal.tab.textPadAdd` | whole number, -50 to 50 | no value in Azeroth |
| `journal.title.gapAdd` | whole number, -50 to 50 | `0` |

### Dense tree

| Parameter | Accepts | Default |
| --- | --- | --- |
| `tree.dense.pad` | whole number, 0 to 20 | `4` |
| `tree.dense.gap` | whole number, 0 to 20 | `4` |
| `tree.dense.counterGap` | whole number, 0 to 60 | `16` |
| `tree.dense.zoomMargin` | whole number, 0 to 40 | `8` |
| `tree.dense.viewMargin` | whole number, 0 to 200 | `24` |
| `tree.dense.minZoom` | number, 0.01 to 1 | `0.09` |
| `tree.dense.maxZoom` | number, 1 to 10 | `2.0` |
| `tree.dense.zoomStep` | number, 1.01 to 2 | `1.12` |
| `tree.dense.defaultZoom` | number, 0.05 to 5 | `0.6` |
| `tree.dense.textMinZoom` | number, 0 to 5 | `0.45` |
| `tree.dense.hubKey` | palette key | `"heading"` |
| `tree.dense.hubPx` | whole number, 1 to 16 | `4` |
| `tree.dense.hubRing` | texture path | `"Interface\\AddOns\\ProjectEbonhold\\assets\\class_ring"` |
| `tree.dense.nodeKeptTex` | texture path | `"Interface\\AddOns\\EbonAPI\\Media\\Octagon"` |
| `tree.dense.nodeHaloTex` | texture path | `"Interface\\Buttons\\WHITE8x8"` |
| `tree.dense.normalHaloTex` | texture path | `"Interface\\AddOns\\ProjectEbonhold\\assets\\class_ring_glow"` |
| `tree.dense.currencyAsh` | texture path | `"Interface\\Icons\\inv_soulash"` |
| `tree.dense.currencyShard` | texture path | `"Interface\\Icons\\inv_10_jewelcrafting3_soulcage_frost"` |
| `tree.dense.currencyEssence` | texture path | `"Interface\\Icons\\inv_misc_supersoulash"` |
| `tree.dense.currencyArtisan` | texture path | `"Interface\\Icons\\ability_argus_soulbombdebufflarge"` |
| `tree.dense.nodeSize` | whole number, 8 to 128 | `30` |
| `tree.dense.nodePx` | whole number, 1 to 8 | `2` |
| `tree.dense.nodeMinPx` | whole number, 1 to 16 | `3` |
| `tree.dense.iconMinPx` | whole number, 1 to 64 | `16` |
| `tree.dense.borderPx` | whole number, 0 to 8 | `1` |
| `tree.dense.presetGrow` | whole number, 0 to 32 | `3` |
| `tree.dense.haloGrow` | whole number, 0 to 64 | `2` |
| `tree.dense.nodeHaloGrow` | whole number, 0 to 64 | `2` |
| `tree.dense.maxDots` | whole number, 1 to 32 | `8` |
| `tree.dense.dotStep` | number, 1 to 10 | `3` |
| `tree.dense.dotMin` | number, 0 to 10 | `1.5` |
| `tree.dense.dotSize` | number, 0.5 to 8 | `1` |
| `tree.dense.linkPx` | whole number, 1 to 16 | `2` |
| `tree.dense.linkLitPx` | whole number, 1 to 16 | `2` |
| `tree.dense.linkTexStraight` | texture path | `"Interface\\Buttons\\WHITE8x8"` |
| `tree.dense.linkTexTilted` | texture path | `"Interface\\AddOns\\ProjectEbonhold\\assets\\link_line"` |
| `tree.dense.linkTexFactor` | number, 0.5 to 2 | `32 / 30` |
| `tree.dense.linkKey` | palette key | `"borderDim"` |
| `tree.dense.linkLitKey` | palette key | `"success"` |
| `tree.dense.mapLinkLitKey` | palette key | `"heading"` |
| `tree.dense.stateActive` | palette key | `"success"` |
| `tree.dense.stateReady` | palette key | `"heading"` |
| `tree.dense.stateNopoints` | palette key | `"caution"` |
| `tree.dense.stateLocked` | palette key | `"borderDim"` |
| `tree.dense.stateUnknown` | palette key | `"muted"` |
| `tree.dense.presetKey` | palette key | `"danger"` |
| `tree.dense.pendingKey` | palette key | `"caution"` |
| `tree.dense.rankKey` | palette key | `"text"` |
| `tree.dense.noticeKey` | palette key | `"caution"` |
| `tree.dense.fillKey` | palette key | `"bgSoft"` |
| `tree.dense.pendingAlpha` | number, 0 to 1 | `0.55` |
| `tree.dense.haloAlpha` | number, 0 to 1 | `0.8` |
| `tree.dense.normalHaloAlpha` | number, 0 to 1 | `1` |
| `tree.dense.minimapIdleAlpha` | number, 0 to 1 | `1` |
| `tree.dense.lockedAlpha` | number, 0 to 1 | `0.6` |
| `tree.dense.fillLockedAlpha` | number, 0 to 1 | `0.5` |
| `tree.dense.noticeHeight` | whole number, 8 to 60 | `20` |
| `tree.dense.slotWidth` | whole number, 100 to 600 | `240` |
| `tree.dense.tipIcon` | whole number, 8 to 64 | `16` |
| `tree.dense.tipColor` | color `0xRRGGBB` | `0xFFD100` |
| `tree.dense.navTipFallback` | color `0xRRGGBB` | `0xFFFFFF` |

## Retired sections

EbonAPI 2.3.0 no longer reads the `chat` section, which held the colors of `EbonAPI.Log.COLOR`. A skin written for an older version that still has one loads all the same: the section is ignored. Messages now take the palette's `success` color and the warning icon `media.warning`.

The ten `chat.*` keys (`prefix`, `text`, `error`, `warn`, `success`, `highlight`, `muted`, `gold`, `silver`, `copper`) are still declared in the Catalog but have no effect.
