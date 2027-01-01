EbonAPI = EbonAPI or {}
EbonAPI.Catalog = {}

local Catalog = EbonAPI.Catalog
local Lib = EbonAPI.Lib

local type, pairs, ipairs, tostring = type, pairs, ipairs, tostring
local format, concat, sub, len = string.format, table.concat, string.sub, string.len
local floor = math.floor

local COLOR_MAX = 0xFFFFFF

local STRATA = {
  BACKGROUND = true, LOW = true, MEDIUM = true, HIGH = true, DIALOG = true,
  FULLSCREEN = true, FULLSCREEN_DIALOG = true, TOOLTIP = true,
}
Catalog.strataOrder = { "BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP" }
local OUTLINE = { NONE = true, OUTLINE = true, THICKOUTLINE = true, MONOCHROME = true }
local AUTO_OUTLINE = { AUTO = true, NONE = true, OUTLINE = true, THICKOUTLINE = true, MONOCHROME = true }
local SIDE = { LEFT = true, RIGHT = true }
local ALIGN = { LEFT = true, CENTER = true, RIGHT = true }
local GRADIENT = { NONE = true, VERTICAL = true, HORIZONTAL = true }
local LINES = { BOTH = true, AFTER = true, NONE = true }
local ANCHOR = {
  ANCHOR_RIGHT = true, ANCHOR_LEFT = true, ANCHOR_TOPRIGHT = true, ANCHOR_TOPLEFT = true,
  ANCHOR_BOTTOMRIGHT = true, ANCHOR_BOTTOMLEFT = true, ANCHOR_CURSOR = true,
}

local PALETTE = {
  "bg", "bgSoft", "card", "border", "borderDim", "button", "buttonBorder", "buttonHover",
  "buttonDisabledBorder", "buttonText", "buttonDisabledText", "checkbox", "checkboxBorder", "checked",
  "thumb", "selected", "selectedText", "text", "muted", "title", "heading", "menu", "shadow",
  "focus", "buttonHoverFill", "rowHover", "headerBg", "navBg", "pageBg", "footerBg", "menuBg", "success", "danger", "caution",
  "well", "frameFill", "frameInk", "readInk", "readTitle", "woodFill", "panelFill",
}

local ROLES = { small = true, normal = true, large = true, button = true }
local PALETTE_SET = {}

for _, name in ipairs(PALETTE) do
  PALETTE_SET[name] = true
end

local KEYS = {}
local BY_KEY = {}
local PLAYER = {}
local plain, numbers, wholes, choices = {}, {}, {}, {}

local function put(key, spec)
  KEYS[#KEYS + 1] = key
  BY_KEY[key] = spec
end

local function add(key, kind, fields)
  if fields then
    fields.kind = kind

    if fields.player then
      fields.key = key
      PLAYER[#PLAYER + 1] = fields
    end
  else
    fields = plain[kind] or { kind = kind }
    plain[kind] = fields
  end

  put(key, fields)
end

local function ranged(specs, key, low, high, isWhole)
  local name = low .. ":" .. high
  local spec = specs[name] or { kind = "number", min = low, max = high, whole = isWhole }

  specs[name] = spec
  put(key, spec)
end

local function number(key, low, high)
  ranged(numbers, key, low, high)
end

local function whole(key, low, high)
  ranged(wholes, key, low, high, true)
end

local function choice(key, values)
  local spec = choices[values] or { kind = "choice", values = values }

  choices[values] = spec
  put(key, spec)
end

local function each(kind, keys)
  for _, key in ipairs(keys) do
    add(key, kind)
  end
end

local function brick(key, slot)
  add(key, "brick", { slot = slot })
end

add("background", "color", { player = true })
add("accent", "color", { player = true })
add("scale", "number", { player = true, min = 0.2, max = 1.4, step = 0.05, isPercent = true })
add("opacity", "number", { player = true, min = 0.25, max = 1, step = 0.01, isPercent = true })
add("shadow", "number", { player = true, min = 0, max = 1, step = 0.05, isPercent = true })
add("corners", "number", { player = true, min = 0, max = 16, whole = true, step = 1 })
add("tabs", "choice", { player = true, values = SIDE })
add("locked", "boolean", { player = true })

for _, name in ipairs(PALETTE) do
  add("palette." .. name, "rgba", { palette = name })
end

number("contrast.minimum", 1, 21)
add("contrast.enforce", "boolean")
number("contrast.light", 0, 1)
number("contrast.dark", 0, 1)
number("contrast.step", 0.01, 1)
whole("contrast.attempts", 1, 200)
number("contrast.mutedStep", 0.01, 1)

for _, role in ipairs({ "small", "normal", "large", "button" }) do
  add("fonts." .. role .. ".file", "font")
  whole("fonts." .. role .. ".size", 6, 40)
  choice("fonts." .. role .. ".outline", role == "button" and AUTO_OUTLINE or OUTLINE)
end

number("fonts.shadow.x", -4, 4)
number("fonts.shadow.y", -4, 4)
add("fonts.shadow.color", "color")
number("fonts.shadow.alpha", 0, 1)

each("texture", {
  "media.solid", "media.rounded", "media.arrow", "media.shadow", "media.grain", "media.circle", "media.chevron",
  "media.ring", "media.icons", "media.signs", "media.sidebar", "media.error", "media.warning", "media.icon", "media.addonIcon",
  "media.pointer", "media.rosace", "media.skin.echoes", "media.skin.affixes", "media.skin.playerBuilds",
  "media.skin.ashTree", "media.skin.prestige", "media.skin.living", "media.skin.settings", "media.skin.queue"
})

whole("border.size", 1, 8)
whole("border.round.base", 0, 32)
whole("border.round.small", 2, 64)
number("border.round.inset", 0, 0.5)
choice("border.style", { ROUND = true, TEXTURE = true })

for _, size in ipairs({ "large", "small", "wood" }) do
  add("border." .. size .. ".background", "texture")
  add("border." .. size .. ".edge", "texture")
  add("border." .. size .. ".fill", "key")
  add("border." .. size .. ".ink", "key")
  whole("border." .. size .. ".size", 1, 64)
  whole("border." .. size .. ".inset", 0, 32)
  whole("border." .. size .. ".tile", 0, 256)
end

whole("window.padding", 0, 60)
whole("window.spacing", 0, 60)
add("window.card.border", "key")
choice("window.strata", STRATA)
add("window.texture", "texture")
whole("window.textureTile", 0, 1024)
number("window.textureAlpha", 0, 1)
choice("window.gradient.orientation", GRADIENT)
add("window.gradient.color", "key")
number("window.gradient.from", 0, 1)
number("window.gradient.to", 0, 1)
number("window.shadow.base", 0, 64)
number("window.shadow.spread", 0, 64)
number("window.shadow.alphaBase", 0, 1)
number("window.shadow.alphaSpread", 0, 1)
number("window.shadow.x", -32, 32)
number("window.shadow.y", -32, 32)
whole("window.shadow.level", -8, 0)
add("window.shadow.attached", "boolean")
add("window.glass.enabled", "boolean")
add("window.glass.tint", "color")
number("window.glass.darken", 0, 1)
number("window.glass.milk", 0, 1)
number("window.glass.grain", 0, 1)
number("window.glass.sheen", 0, 1)
number("window.glass.sheenHeight", 0, 1)
number("window.glass.edge", 0, 1)
whole("window.glass.edgeSize", 1, 8)
number("window.fade", 0, 2)
add("window.sound.open", "sound")
add("window.sound.close", "sound")

each("boolean", {
  "windows.detach.header", "windows.detach.nav", "windows.detach.page", "windows.detach.pages"
})
add("windows.detach.list", "list")
whole("windows.gap", 0, 60)
whole("windows.snap", 0, 60)
whole("windows.cascade", 0, 120)

add("header.show", "boolean")
whole("header.height", 16, 160)
choice("header.controls", SIDE)
add("header.title.show", "boolean")
number("header.title.x", -60, 200)
number("header.title.y", -60, 160)
choice("header.title.align", { SIDE = true, CENTER = true })
add("header.title.color", "key")
add("header.title.font", "role")
add("header.banner.texture", "texture")
whole("header.banner.width", 16, 1024)
whole("header.banner.height", 8, 256)
number("header.banner.y", -100, 100)
whole("header.banner.pad", 0, 200)
number("header.banner.titleY", -100, 100)
add("header.version.show", "boolean")
number("header.version.gap", 0, 60)
number("header.version.y", -20, 20)
add("header.search.show", "boolean")
whole("header.search.width", 40, 600)
whole("header.search.height", 12, 60)
number("header.search.gap", 0, 60)
number("header.search.inset", 0, 30)
number("header.search.insetY", 0, 20)
choice("header.search.position", { CONTROLS = true, CENTER = true, OPPOSITE = true })
choice("header.search.dock", { header = true, nav = true })
add("header.close.show", "boolean")
whole("header.close.size", 10, 60)
number("header.close.y", -60, 160)
brick("header.close.brick", "close")
brick("header.reset.brick", "reset")
whole("header.close.width", 10, 120)
add("header.close.glyph", "text")
add("header.close.hover", "color")
add("header.close.ink", "color")
number("header.inset", -60, 60)
whole("header.spacing", 0, 40)
add("header.history.show", "boolean")
add("header.history.back", "text")
add("header.history.forward", "text")
whole("header.history.width", 10, 80)
add("header.minimize.show", "boolean")
whole("header.minimize.width", 10, 120)
add("header.minimize.glyph", "text")
add("header.minimize.color", "color")
add("header.minimize.ink", "color")
add("header.zoom.glyph", "text")
add("header.zoom.color", "color")
add("header.zoom.ink", "color")
add("header.sidebar.show", "boolean")
whole("header.sidebar.size", 6, 40)
whole("header.sidebar.width", 10, 120)
add("header.rule.show", "boolean")
whole("header.rule.size", 1, 8)

add("footer.show", "boolean")
whole("footer.height", 8, 80)
add("footer.version", "boolean")
add("footer.rule", "boolean")
whole("footer.ruleSize", 1, 8)
number("footer.inset", -60, 60)
number("footer.refresh", 0.1, 60)
add("footer.badge.show", "boolean")
add("footer.badge.color", "key")
add("footer.badge.text", "key")
number("footer.badge.padding", 0, 40)
add("footer.items", "boolean")
whole("footer.gap", 0, 60)
whole("footer.icon", 6, 40)

whole("panel.button.width", 40, 600)
whole("panel.button.height", 16, 60)
number("panel.margin", 0, 60)
number("panel.gap", 0, 60)
number("gamemenu.gap", 0, 20)

whole("nav.width", 60, 500)
whole("nav.inset", 0, 40)
whole("nav.padding", 0, 60)
whole("nav.divider.size", 0, 8)
add("nav.divider.color", "key")
choice("nav.frame", { NONE = true, LARGE = true, SMALL = true })
choice("nav.place", { COLUMN = true, TABS = true })
add("nav.rail.show", "boolean")
whole("nav.rail.width", 16, 120)
whole("nav.rail.gap", 0, 40)
whole("nav.rail.icon", 8, 80)
whole("nav.rail.spacing", 0, 40)
whole("nav.rail.indicator", 0, 8)
add("nav.rail.color", "key")
number("nav.rail.crop", 0, 0.45)
add("nav.rail.indicatorColor", "key")
add("nav.rail.desaturate", "boolean")
number("nav.rail.dim", 0, 1)
each("boolean", {
  "nav.rail.filter", "nav.tree.collapsible", "nav.tree.expanded", "nav.tree.guides"
})
whole("nav.tree.chevron", 4, 40)
add("nav.tree.chevronColor", "key")
add("nav.tree.guideColor", "key")
whole("nav.tree.guideWidth", 1, 8)
whole("nav.tree.margin", 0, 20)
brick("nav.section.brick", "section")
add("nav.section.show", "boolean")
number("nav.section.x", -20, 60)
whole("nav.section.height", 8, 60)
whole("nav.section.before", 0, 60)
whole("nav.section.after", 0, 60)
add("nav.section.upper", "boolean")
add("nav.section.color", "key")
add("nav.section.font", "role")
brick("nav.tab.brick", "tab")
whole("nav.tab.height", 12, 80)
whole("nav.tab.gap", 0, 40)
whole("nav.tab.indent", 0, 80)
choice("nav.tab.align", ALIGN)
whole("nav.tab.bar", 1, 16)
add("nav.tab.font", "role")
number("nav.tab.padding", 0, 60)
number("nav.tab.glow.selected", 0, 1)
number("nav.tab.glow.hover", 0, 1)

whole("page.width", 200, 1600)
whole("page.height", 150, 1200)
whole("page.gutter", 0, 60)
whole("page.top", 0, 200)
add("page.title.show", "boolean")
number("page.title.y", -40, 40)
add("page.description.show", "boolean")
number("page.description.gap", 0, 40)
whole("page.unit", 60, 600)
whole("page.gap.x", 0, 80)
whole("page.gap.y", 0, 80)
whole("page.indent", 0, 120)
choice("page.addons", { LIST = true, CARDS = true })
whole("page.inset.x", 0, 120)
whole("page.inset.y", 0, 120)
choice("page.layout", { FLOW = true, LIST = true })
choice("page.descriptions", { TOOLTIP = true, INLINE = true, BOTH = true })
number("page.description.below", 0, 40)
add("page.title.color", "key")
add("page.title.font", "role")
add("page.description.color", "key")
add("page.description.font", "role")
add("page.strip.show", "boolean")
whole("page.strip.height", 10, 80)
number("page.strip.padding", 0, 60)
whole("page.strip.border", 0, 8)
each("key", {
  "page.strip.color", "page.strip.tab", "page.strip.accent", "page.strip.text"
})
whole("page.strip.tabs", 1, 12)
each("key", {
  "page.strip.idle", "page.strip.idleText", "page.strip.separator"
})
whole("page.strip.close", 0, 40)
add("page.strip.font", "role")
whole("page.strip.separatorWidth", 1, 8)
whole("page.close.size", 10, 60)
whole("page.close.width", 10, 120)
number("page.close.gap", 0, 60)
add("page.close.glyph", "text")
choice("page.frame", { NONE = true, LARGE = true, SMALL = true })
add("page.crumbs.show", "boolean")
whole("page.crumbs.height", 8, 60)
add("page.crumbs.separator", "text")
add("page.crumbs.color", "key")
add("page.crumbs.font", "role")

number("widgets.disabledAlpha", 0, 1)
choice("widgets.tooltip.anchor", ANCHOR)
add("widgets.tooltip.skinned", "boolean")

brick("widgets.button.brick", "button")
whole("widgets.button.height", 10, 80)
number("widgets.button.padding", 0, 40)

brick("widgets.execute.brick", "execute")
whole("widgets.execute.height", 10, 80)

brick("widgets.toggle.brick", "toggle")
whole("widgets.toggle.height", 10, 80)
whole("widgets.toggle.size", 6, 60)
number("widgets.toggle.mark", -16, 20)
add("widgets.toggle.markTexture", "texture")
add("widgets.toggle.roundKnob", "boolean")
add("widgets.toggle.knob", "key")
number("widgets.toggle.gap", 0, 40)
number("widgets.toggle.margin", 0, 40)
whole("widgets.toggle.switch.width", 10, 120)
whole("widgets.toggle.switch.height", 6, 60)

brick("widgets.range.brick", "range")
whole("widgets.range.height", 20, 160)
number("widgets.range.top", 0, 60)
whole("widgets.range.bar", 4, 60)
whole("widgets.range.track", 1, 30)
whole("widgets.range.thumb.width", 2, 60)
whole("widgets.range.thumb.height", 2, 60)
number("widgets.range.labels", 0, 30)
whole("widgets.range.edit.width", 20, 200)
whole("widgets.range.edit.height", 10, 60)
number("widgets.range.edit.y", 0, 30)
add("widgets.range.fill", "boolean")
add("widgets.range.fillColor", "key")
add("widgets.range.roundThumb", "boolean")

brick("widgets.select.brick", "select")
whole("widgets.select.height", 20, 160)
number("widgets.select.top", 0, 60)
number("widgets.select.padding", 0, 40)
whole("widgets.select.arrow.size", 4, 40)
number("widgets.select.arrow.right", 0, 60)
number("widgets.select.arrow.x", 0, 40)
number("widgets.select.arrow.y", -20, 20)
add("widgets.select.arrow.gray", "boolean")

whole("widgets.menu.row", 10, 60)
whole("widgets.menu.gap", 0, 20)
whole("widgets.menu.padding", 0, 30)
number("widgets.menu.inset", 0, 40)
number("widgets.menu.offset", -20, 40)
choice("widgets.menu.strata", STRATA)
brick("widgets.menu.brick", "row")
add("widgets.menu.title.font", "role")
add("widgets.menu.title.color", "key")
add("widgets.menu.color", "key")
choice("widgets.menu.title.align", ALIGN)
add("widgets.menu.native.dress", "boolean")
each("key", {
  "widgets.menu.native.border", "widgets.menu.native.text", "widgets.menu.native.dim", "widgets.menu.native.check",
  "widgets.menu.native.arrow", "widgets.menu.native.hover"
})
add("widgets.menu.native.font", "role")
add("widgets.menu.native.checkGlyph", "text")
add("widgets.menu.native.arrowGlyph", "text")
add("widgets.menu.native.separator", "key")
whole("widgets.menu.native.markX", -20, 20)
whole("widgets.menu.native.markY", -20, 20)
whole("widgets.menu.native.levelBelow", 0, 20)

brick("widgets.color.brick", "color")
whole("widgets.color.height", 10, 80)
whole("widgets.color.size", 6, 60)
number("widgets.color.gap", 0, 40)
number("widgets.color.margin", 0, 40)

brick("widgets.input.brick", "input")
whole("widgets.input.height", 20, 160)
number("widgets.input.top", 0, 60)
whole("widgets.input.field", 10, 80)
number("widgets.input.padding", 0, 40)
number("widgets.input.paddingY", 0, 20)
whole("widgets.input.line", 8, 40)
whole("widgets.input.lines", 2, 30)
whole("widgets.input.linePad", 0, 40)
whole("widgets.input.bottom", 0, 40)
whole("widgets.input.gap", 0, 20)

each("color", {
  "widgets.checkBox.fill", "widgets.echoTile.markColor", "widgets.echoTile.stacksColor",
  "widgets.echoTile.missingFill", "widgets.echoTile.missingBorder"
})
add("widgets.echoTile.round", "boolean")
add("widgets.echoTile.nameQualityColor", "boolean")
each("texture", {
  "widgets.echoTile.disc.0", "widgets.echoTile.ring.0", "widgets.echoTile.disc.1", "widgets.echoTile.ring.1",
  "widgets.echoTile.disc.2", "widgets.echoTile.ring.2", "widgets.echoTile.disc.3", "widgets.echoTile.ring.3",
  "widgets.echoTile.book"
})
whole("widgets.echoTile.width", 20, 200)
whole("widgets.echoTile.height", 20, 300)
whole("widgets.echoTile.nameTop", 0, 200)
whole("widgets.echoTile.nameHeight", 8, 100)
number("widgets.echoTile.discScale", 0.5, 3)
number("widgets.echoTile.iconScale", 0.3, 2)
number("widgets.echoTile.ringScale", 0.5, 6)
number("widgets.echoTile.ringShift", -10, 10)
number("widgets.echoTile.markScale", 0.1, 1)
number("widgets.echoTile.bookScale", 0, 1)
number("widgets.echoTile.bookCorner", -6, 10)
each("color", {
  "widgets.buildCard.selectedFill", "widgets.buildCard.empty", "widgets.buildCard.avatar",
  "widgets.buildCard.missing", "widgets.buildCard.back", "widgets.buildRow.neutral", "widgets.buildRow.fillNormal",
  "widgets.buildRow.fillSelected", "widgets.buildRow.edgeNormal", "widgets.buildRow.hole",
  "widgets.buildRow.missing", "widgets.railDisc.neutral", "widgets.railDisc.empty"
})

brick("widgets.heading.brick", "heading")
whole("widgets.heading.height", 10, 80)
number("widgets.heading.gap", 0, 60)
choice("widgets.heading.lines", LINES)
whole("widgets.heading.size", 1, 8)
add("widgets.heading.upper", "boolean")
add("widgets.heading.color", "key")

brick("widgets.text.brick", "text")
whole("widgets.text.extra", 0, 40)

brick("widgets.synthesis.brick", "synthesis")
whole("widgets.synthesis.tile.width", 80, 400)
whole("widgets.synthesis.tile.height", 30, 120)
whole("widgets.synthesis.gap", 0, 30)
add("widgets.synthesis.label.font", "role")
add("widgets.synthesis.value.font", "role")
each("key", {
  "widgets.synthesis.group.color", "widgets.synthesis.fill", "widgets.synthesis.border",
  "widgets.synthesis.selected"
})

local LOOK_FRAME = { LARGE = true, SMALL = true, FLAT = true }

brick("widgets.saves.brick", "saves")
add("widgets.saves.tiled", "boolean")
brick("widgets.stacked.brick", "stacked")
choice("widgets.saves.view", { list = true, grid = true, gauge = true })
choice("widgets.saves.detail", { inline = true, dock = true })
choice("widgets.saves.denseTipAnchor", ANCHOR)
number("widgets.saves.denseTipGap", -100, 100)
whole("widgets.saves.width", 160, 400)
number("widgets.saves.fold", 0, 2)
add("widgets.saves.font", "role")
add("widgets.saves.small.font", "role")
whole("widgets.saves.row.height", 20, 48)
whole("widgets.saves.row.gap", 0, 10)
choice("widgets.saves.row.frame", LOOK_FRAME)
each("key", {
  "widgets.saves.row.fill", "widgets.saves.row.border", "widgets.saves.row.hover", "widgets.saves.row.selected"
})
whole("widgets.saves.cell.size", 36, 80)
whole("widgets.saves.cell.gap", 0, 12)
choice("widgets.saves.cell.frame", LOOK_FRAME)
add("widgets.saves.cell.fill", "key")
choice("widgets.saves.group.frame", LOOK_FRAME)
add("widgets.saves.group.fill", "key")
add("widgets.saves.group.color", "key")
add("widgets.saves.group.upper", "boolean")
choice("widgets.saves.drawer.frame", LOOK_FRAME)
each("key", {
  "widgets.saves.drawer.fill", "widgets.saves.drawer.border", "widgets.saves.owned"
})
whole("widgets.saves.dot.size", 4, 24)
add("widgets.saves.dot.border", "key")
whole("widgets.saves.coin.size", 4, 24)
add("widgets.saves.coin.border", "key")
add("widgets.saves.coin.line", "boolean")
whole("widgets.saves.metric.pad", 0, 20)
whole("widgets.saves.metric.inset", 0, 5)
whole("widgets.saves.metric.gap", 0, 20)
whole("widgets.saves.metric.iconSize", 4, 32)
whole("widgets.saves.metric.chevronSize", 4, 32)
whole("widgets.saves.metric.dotsWidth", 8, 40)
whole("widgets.saves.metric.stateTrim", 0, 12)
whole("widgets.saves.metric.stateShift", 0, 12)
whole("widgets.saves.metric.pctWidth", 16, 64)
whole("widgets.saves.metric.pctGap", 0, 12)
whole("widgets.saves.metric.menuReserve", 0, 40)
whole("widgets.saves.metric.checkReserve", 0, 30)
whole("widgets.saves.metric.slotInset", 0, 12)
whole("widgets.saves.metric.markLeft", 0, 40)
whole("widgets.saves.metric.dotTop", 0, 20)
whole("widgets.saves.metric.coinTop", 0, 20)
whole("widgets.saves.metric.nameTop", 0, 30)
whole("widgets.saves.metric.nameLines", 1, 6)
whole("widgets.saves.metric.miniBar", 1, 10)
whole("widgets.saves.metric.stripWidth", 1, 10)
whole("widgets.saves.metric.coinGap", 0, 20)
whole("widgets.saves.metric.doneWidth", 20, 120)
whole("widgets.saves.metric.toggleMin", 8, 60)
whole("widgets.saves.metric.cursorHeight", 8, 40)
whole("widgets.saves.metric.levelStep", 0, 5)
whole("widgets.saves.metric.listMargin", 0, 30)
number("widgets.saves.metric.doubleClick", 0.1, 2)
number("widgets.saves.metric.minBar", 0, 1)
number("widgets.saves.metric.nodesShare", 0.1, 1)
number("widgets.saves.metric.restShare", 0.1, 1)
each("text", {
  "widgets.saves.metric.percentSuffix", "widgets.saves.metric.countSeparator", "widgets.saves.metric.unknown"
})

brick("widgets.choice.brick", "choice")
add("widgets.choice.font", "role")
whole("widgets.choice.segment.height", 16, 48)
whole("widgets.choice.segment.gap", 0, 10)
choice("widgets.choice.segment.frame", LOOK_FRAME)
each("key", {
  "widgets.choice.segment.fill", "widgets.choice.segment.border", "widgets.choice.segment.selected"
})
choice("widgets.choice.segment.reached.frame", LOOK_FRAME)
each("key", {
  "widgets.choice.segment.reached.fill", "widgets.choice.segment.reached.border",
  "widgets.choice.segment.reached.text"
})
whole("widgets.choice.switch.height", 16, 48)
whole("widgets.choice.switch.gap", 0, 10)
each("key", {
  "widgets.choice.switch.fill", "widgets.choice.switch.border", "widgets.choice.switch.text",
  "widgets.choice.switch.selected", "widgets.choice.switch.ink"
})
whole("widgets.choice.chips.height", 14, 40)
whole("widgets.choice.chips.gap", 0, 12)
choice("widgets.choice.chips.frame", LOOK_FRAME)
each("key", {
  "widgets.choice.chips.fill", "widgets.choice.chips.border", "widgets.choice.chips.selected",
  "widgets.choice.chips.count"
})
choice("widgets.choice.chips.reached.frame", LOOK_FRAME)
each("key", {
  "widgets.choice.chips.reached.fill", "widgets.choice.chips.reached.border", "widgets.choice.chips.reached.text"
})

brick("widgets.pill.brick", "pill")
whole("widgets.pill.height", 10, 32)
choice("widgets.pill.frame", LOOK_FRAME)
add("widgets.pill.font", "role")
each("key", {
  "widgets.pill.fill", "widgets.pill.border", "widgets.pill.ok", "widgets.pill.warn", "widgets.pill.bad",
  "widgets.pill.info"
})

brick("widgets.tile.brick", "tile")
whole("widgets.tile.width", 80, 400)
whole("widgets.tile.height", 30, 160)
choice("widgets.tile.frame", LOOK_FRAME)
each("key", {
  "widgets.tile.fill", "widgets.tile.border", "widgets.tile.accent"
})
each("role", {
  "widgets.tile.label.font", "widgets.tile.value.font", "widgets.tile.sub.font"
})
whole("widgets.tile.gauge.height", 2, 20)
each("key", {
  "widgets.tile.gauge.fill", "widgets.tile.gauge.back", "widgets.tile.gauge.warn", "widgets.tile.gauge.bad"
})

brick("widgets.bare.brick", "bare")
choice("widgets.bare.frame", LOOK_FRAME)
add("widgets.bare.fill", "key")
add("widgets.bare.border", "key")
whole("widgets.bare.borderSize", 0, 8)
brick("widgets.counter.brick", "counter")
whole("widgets.counter.height", 12, 48)
choice("widgets.counter.frame", LOOK_FRAME)
add("widgets.counter.fill", "key")
add("widgets.counter.font", "role")
add("widgets.counter.text", "key")
whole("widgets.counter.dot", 4, 24)
whole("widgets.counter.inset", 0, 12)
number("widgets.counter.trim", 0, 0.45)
add("widgets.counter.tint", "color")
whole("widgets.counter.medal.size", 16, 64)
whole("widgets.counter.medal.smallSize", 16, 64)
whole("widgets.counter.medal.gap", 0, 24)
whole("widgets.counter.medal.lineGap", -8, 8)
whole("widgets.counter.medal.rise", -16, 16)
whole("widgets.counter.medal.gainGap", 0, 24)
whole("widgets.counter.medal.gainLift", -8, 8)
number("widgets.counter.medal.icon", 0.3, 1)
number("widgets.counter.medal.ringScale", 1, 2)
number("widgets.counter.medal.cell", 0.05, 1)
whole("widgets.counter.medal.column.ash", 0, 7)
whole("widgets.counter.medal.column.shard", 0, 7)
whole("widgets.counter.medal.column.essence", 0, 7)
whole("widgets.counter.medal.column.artisan", 0, 7)
whole("widgets.counter.medal.disc.column", 0, 7)
whole("widgets.counter.medal.disc.row", 0, 7)
number("widgets.counter.medal.disc.scale", 1, 2)
number("widgets.counter.medal.pulse", 0.1, 1)
number("widgets.counter.medal.glowAlpha", 0, 1)
each("role", { "widgets.counter.medal.amount.font", "widgets.counter.medal.caption.font", "widgets.counter.medal.gain.font" })
each("key", { "widgets.counter.medal.amount.color", "widgets.counter.medal.caption.color", "widgets.counter.medal.gain.color" })
each("key", {
  "widgets.counter.token.gold", "widgets.counter.token.silver", "widgets.counter.token.copper",
  "widgets.counter.token.ash", "widgets.counter.token.shard", "widgets.counter.token.essence",
  "widgets.counter.token.artisan"
})
brick("widgets.round.brick", "round")
whole("widgets.round.size", 16, 64)
each("key", {
  "widgets.round.fill", "widgets.round.border", "widgets.round.activeFill", "widgets.round.activeBorder",
  "widgets.round.text", "widgets.round.activeText", "widgets.round.hover"
})
brick("widgets.zoom.brick", "zoom")
whole("widgets.zoom.height", 14, 40)
whole("widgets.zoom.gap", 0, 16)
each("key", {
  "widgets.zoom.fill", "widgets.zoom.border", "widgets.zoom.text", "widgets.zoom.button"
})
brick("widgets.miniview.brick", "miniview")
whole("widgets.miniview.width", 60, 400)
whole("widgets.miniview.height", 40, 300)
each("key", {
  "widgets.miniview.fill", "widgets.miniview.border", "widgets.miniview.view", "widgets.miniview.viewBorder",
  "widgets.miniview.dot"
})
number("widgets.miniview.viewAlpha", 0, 1)
add("widgets.miniview.showDot", "boolean")
brick("widgets.tipcard.brick", "tipcard")
choice("widgets.tipcard.frame", LOOK_FRAME)
each("key", {
  "widgets.tipcard.fill", "widgets.tipcard.border", "widgets.tipcard.title", "widgets.tipcard.text",
  "widgets.tipcard.muted"
})
whole("widgets.tipcard.width", 120, 480)
whole("widgets.tipcard.padding", 2, 24)

brick("widgets.map.brick", "map")
whole("widgets.map.gap", 0, 8)
choice("widgets.map.frame", LOOK_FRAME)
add("widgets.map.border", "key")
add("widgets.map.label.font", "role")
whole("widgets.map.label.min", 16, 200)
each("key", {
  "widgets.map.accent.fill", "widgets.map.gray.low", "widgets.map.gray.high", "widgets.saves.now",
  "widgets.saves.later"
})
whole("widgets.saves.ring.size", 12, 32)
whole("widgets.saves.ring.big", 24, 64)

brick("widgets.group.brick", "group")
whole("widgets.group.padding", 0, 60)
whole("widgets.group.title", 0, 80)
number("widgets.group.titleX", -20, 60)
add("widgets.group.upper", "boolean")
add("widgets.group.color", "key")
add("widgets.group.font", "role")
choice("widgets.group.frame", { LARGE = true, SMALL = true, FLAT = true })

add("widgets.list.selected", "key")
number("widgets.list.selectedAlpha", 0, 1)
choice("widgets.list.rowBrick", { list = true, fill = true })
brick("widgets.scroll.brick", "scroll")
whole("widgets.scroll.width", 1, 40)
whole("widgets.scroll.thumb", 4, 200)
whole("widgets.scroll.step", 1, 400)
number("widgets.scroll.trackAlpha", 0, 1)
add("widgets.scroll.arrowUp", "text")
add("widgets.scroll.arrowDown", "text")
whole("widgets.scroll.arrowPad", 0, 40)

choice("widgets.cells.shape", { round = true, bevel = true, square = true })

choice("widgets.queue.shape", { round = true, bevel = true, square = true })
whole("widgets.queue.radius", 0, 16)
whole("widgets.queue.gap", 0, 20)
whole("widgets.queue.pill.height", 8, 40)
whole("widgets.queue.pill.pad", 0, 20)
whole("widgets.queue.dot.size", 4, 24)
whole("widgets.queue.bar.width", 20, 300)
whole("widgets.queue.bar.height", 2, 24)
whole("widgets.queue.range.width", 20, 300)
whole("widgets.queue.ring.size", 12, 96)
whole("widgets.queue.ring.compact", 12, 48)
whole("widgets.queue.counter.size", 12, 64)
number("widgets.queue.band.label.size", 6, 40)
number("widgets.queue.band.value.size", 6, 40)
number("widgets.queue.band.sub1.size", 6, 40)
number("widgets.queue.band.sub2.size", 6, 40)
add("widgets.queue.ring.color", "key")
whole("widgets.queue.group.headHeight", 16, 80)
whole("widgets.queue.group.rowHeight", 12, 60)
each("key", {
  "widgets.queue.group.headBg", "widgets.queue.group.headEdge", "widgets.queue.group.bodyBg"
})
number("widgets.queue.group.edgeAlpha", 0, 1)
add("widgets.queue.group.guide", "boolean")
whole("widgets.queue.table.row", 10, 80)
choice("widgets.queue.table.style", { line = true, plain = true, pill = true, card = true, zebra = true, flat = true })
whole("widgets.queue.table.gap", 0, 12)

choice("widgets.strip.shape", { square = true, bevel = true, round = true, pill = true, flat = true })
whole("widgets.strip.label", 20, 300)
whole("widgets.strip.height", 10, 80)
whole("widgets.strip.gap", 0, 30)
whole("widgets.strip.tile", 20, 300)

choice("widgets.cards.shape", { square = true, bevel = true, round = true, pill = true, flat = true, line = true })
whole("widgets.cards.gap", 0, 30)
whole("widgets.cards.pad", 0, 30)

each("color", {
  "kit.quality.0", "kit.quality.1", "kit.quality.2", "kit.quality.3", "kit.quality.4", "kit.quality.5",
  "kit.quality.6", "kit.category.offensive", "kit.category.defensive", "kit.category.resource",
  "kit.category.utility", "kit.category.mobility", "kit.affix.equipped", "kit.affix.none"
})

whole("kit.padding", 0, 40)
whole("kit.followLevel", 0, 100)
add("kit.followAbove", "boolean")
whole("kit.followLevelInside", 0, 200)
whole("kit.followLevelBase", 0, 200)
whole("kit.releaseLevel", 0, 20)
whole("tree.stack.levelStep", 0, 5)
whole("tree.stack.compact", 10, 10000)
whole("kit.spacing", 0, 40)
whole("kit.inset", 0, 20)
whole("kit.gap", 0, 20)
whole("kit.columns", 1, 20)
whole("kit.wrap", 40, 2000)
add("kit.text.font", "role")
add("kit.bar.color", "key")
add("kit.bar.border", "key")
whole("kit.header", 12, 60)
whole("kit.control", 8, 60)
add("kit.version.font", "role")
add("kit.version.color", "key")
number("kit.version.alpha", 0, 1)
whole("kit.version.gap", 0, 40)
number("kit.version.y", -20, 20)
add("kit.search.icon", "texture")
whole("kit.portrait.size", 20, 96)
number("kit.portrait.out", 0, 0.5)
whole("kit.grip.size", 8, 40)
whole("kit.grip.level", 1, 40)
add("kit.grip.color", "key")
add("kit.grip.up", "texture")
add("kit.grip.down", "texture")
whole("kit.icon.size", 12, 96)
whole("kit.icon.inset", 0, 12)
number("kit.icon.trim", 0, 0.2)
each("key", {
  "kit.icon.color", "kit.icon.border", "kit.icon.hover", "kit.icon.checked"
})
whole("kit.badge.size", 6, 40)
whole("kit.badge.level", 1, 10)
add("kit.badge.color", "key")
add("kit.badge.text", "key")
whole("kit.band.height", 12, 60)
number("kit.band.alpha", 0, 1)
each("key", {
  "kit.band.text", "kit.tag.color", "kit.tag.text"
})
add("kit.tag.font", "role")
whole("kit.tag.padding", 0, 20)
whole("kit.questlog.check", 8, 32)
whole("kit.questlog.gap", 0, 20)
whole("kit.questlog.box.size", 8, 32)
whole("kit.questlog.box.x", -40, 40)
whole("kit.questlog.tabs.x", 0, 80)
whole("kit.questlog.tabs.y", -20, 20)
whole("kit.progress.height", 4, 60)
each("key", {
  "kit.progress.color", "kit.progress.background", "kit.progress.border"
})
whole("kit.row", 10, 60)
whole("kit.rows.action", 8, 60)
add("kit.rows.fill", "key")
number("kit.rows.fillAlpha", 0, 1)
add("kit.rows.mark", "key")
number("kit.rows.markAlpha", 0, 1)
add("kit.rows.suffix", "key")
whole("kit.slot", 10, 80)
number("kit.slot.zone.tint", 0, 1)
whole("kit.slot.zone.edge", 1, 6)
whole("kit.swatch.size", 4, 40)
whole("kit.indent", 0, 60)
whole("kit.list", 40, 800)
add("kit.collection.color", "key")
add("kit.collection.border", "key")
whole("kit.collection.padding", 0, 30)
whole("kit.rows.medium.height", 10, 80)
add("kit.rows.medium.font", "role")
whole("kit.rows.large.height", 10, 80)
add("kit.rows.large.font", "role")
whole("kit.scroll.width", 40, 2000)
whole("kit.scroll.height", 40, 2000)
whole("kit.table.row", 10, 60)
whole("kit.table.sort", 4, 24)
whole("kit.table.column", 10, 200)
add("kit.table.selected", "key")
add("kit.table.hover", "key")
whole("kit.table.indent", 0, 40)
whole("kit.table.bar.height", 2, 20)
each("key", {
  "kit.table.bar.fill", "kit.table.bar.back", "kit.table.group.fill", "kit.table.group.chevron"
})
whole("kit.toast.width", 100, 600)
number("kit.toast.duration", 1, 30)
whole("kit.toast.top", 0, 600)
whole("kit.toast.icon", 12, 64)
number("kit.toast.fade", 0, 5)
whole("kit.problem.alert.width", 100, 600)
whole("kit.problem.alert.max", 1, 10)
add("kit.problem.alert.color", "key")
number("kit.problem.discreet.duration", 1, 30)
number("kit.problem.discreet.quiet", 0, 3600)
whole("kit.drag", 0, 60)
whole("kit.ghost.width", 20, 600)
add("kit.ghost.color", "key")
add("kit.ghost.border", "key")
whole("kit.handle", 6, 40)
add("kit.dot.color", "key")
add("kit.dot.hover", "key")
whole("kit.pointer", 16, 160)
number("kit.aim.every", 0.01, 1)
number("kit.timer.every", 0.01, 1)
add("kit.timer.font", "role")
add("kit.chart.color", "key")
whole("kit.chart.height", 20, 400)
each("key", {
  "kit.chart.background", "kit.chart.border", "kit.chart.column", "kit.chart.label", "kit.chart.value"
})
add("kit.chart.font", "role")
each("color", {
  "kit.chart.series.s1", "kit.chart.series.s2", "kit.chart.series.s3", "kit.chart.series.s4", "kit.chart.series.s5",
  "kit.chart.others"
})
whole("kit.chart.line", 8, 40)
whole("kit.dialog.width", 160, 800)
whole("kit.dialog.copy", 20, 400)
whole("kit.dialog.button", 20, 200)
whole("kit.dialog.choices", 1, 20)
number("kit.dialog.offset", -600, 600)
add("kit.dialog.field.color", "key")
add("kit.dialog.field.border", "key")
add("kit.dialog.title.font", "role")
add("kit.dialog.title.color", "key")
choice("kit.dialog.title.align", ALIGN)
whole("kit.dialog.wide", 160, 900)
whole("kit.dialog.rich.padding", 0, 60)
whole("kit.dialog.rich.spacing", 0, 40)
add("kit.dialog.rich.title.font", "role")
add("kit.dialog.rich.title.color", "key")
choice("kit.dialog.rich.title.align", ALIGN)
add("kit.dialog.rich.text.font", "role")
add("kit.dialog.rich.text.color", "key")
choice("kit.dialog.rich.text.align", ALIGN)
add("kit.dialog.danger.color", "key")
add("kit.dialog.danger.border", "key")
brick("kit.minimap.brick", "minimap")
whole("kit.minimap.size", 16, 48)
whole("kit.minimap.inset", 0, 16)
whole("kit.minimap.ring", 0, 12)
number("kit.minimap.offset", -40, 60)
number("kit.minimap.corner", 0, 40)
number("kit.minimap.angle", 0, 360)
number("kit.minimap.group.angle", 0, 360)
whole("kit.minimap.group.columns", 1, 12)
whole("kit.model.width", 40, 800)
whole("kit.model.height", 40, 800)
number("kit.model.turn", 0, 1)
number("kit.model.zoom.step", 0, 2)
number("kit.model.zoom.min", -10, 0)
number("kit.model.zoom.max", 0, 10)
number("kit.combatAlpha", 0, 1)
number("kit.animation", 0, 2)
number("kit.rescale.delay", 0, 1)

add("board.dress", "boolean")
add("board.portrait", "boolean")
choice("board.frame", { LARGE = true, SMALL = true, FLAT = true })
add("board.color", "key")
add("board.border", "key")
add("board.title.font", "role")
add("board.title.color", "key")
choice("board.title.align", { SIDE = true, CENTER = true })
number("board.title.x", -60, 200)
number("board.title.y", 0, 60)
add("board.name.font", "role")
add("board.name.color", "key")
add("board.heading.font", "role")
add("board.heading.color", "key")
add("board.text.font", "role")
add("board.text.color", "key")
add("board.note.font", "role")
add("board.note.color", "key")
add("board.objective.done", "key")
whole("board.header.height", 10, 60)
add("board.header.font", "role")
add("board.header.color", "key")
add("board.header.line", "key")
number("board.header.fold", 0, 2)
whole("board.header.room", 0, 40)
whole("board.row.height", 20, 120)
whole("board.row.gap", 0, 40)
whole("board.row.icon", 12, 64)
add("board.row.font", "role")
each("key", {
  "board.panel.color", "board.panel.border", "board.strip.color", "board.strip.rule", "board.tab.idle",
  "board.tab.border"
})
whole("board.tab.padding", 0, 40)
add("board.button.idle", "key")
each("boolean", {
  "board.art.frame", "art.game", "art.parchment"
})
brick("board.card.brick", "card")
brick("board.cardHeader.brick", "cardHeader")
brick("board.picture.brick", "picture")
brick("board.slot.brick", "slot")

whole("iconTabs.cell.size", 12, 96)
whole("iconTabs.cell.gap", 0, 40)
whole("iconTabs.icon.size", 8, 96)
whole("iconTabs.small.cell.size", 12, 96)
whole("iconTabs.small.cell.gap", 0, 40)
whole("iconTabs.small.icon.size", 8, 96)
number("iconTabs.disabled.tint", 0, 1)
choice("iconTabs.mark.blend", { ADD = true, BLEND = true })
each("texture", { "iconTabs.mark.selected.texture", "iconTabs.mark.hover.texture" })
each("key", { "iconTabs.mark.selected.color", "iconTabs.mark.hover.color" })

whole("tabRow.height", 8, 60)
whole("tabRow.first.inset", 0, 40)
whole("tabRow.gap", 0, 20)
whole("tabRow.pad", 0, 40)
whole("tabRow.edge", 1, 4)
whole("tabRow.mark.drop", 0, 4)
each("color", { "tabRow.frame.rest", "tabRow.frame.mark" })
number("tabRow.tone.rest", 0, 1)
number("tabRow.tone.mark", 0, 1)
number("tabRow.tone.edge", 0, 1)

whole("itemCell.height", 16, 120)
whole("itemCell.pad", 0, 20)
whole("itemCell.icon.size", 12, 96)
whole("itemCell.icon.gap", 0, 40)
whole("itemCell.border.size", 1, 4)
whole("itemCell.cost.size", 8, 48)
whole("itemCell.cost.coin", 8, 48)
whole("itemCell.cost.gap", 0, 20)
whole("itemCell.cost.spacing", 0, 40)
whole("itemCell.stock.inset", 0, 20)
whole("itemCell.count.inset", 0, 20)
number("itemCell.fill.alpha", 0, 1)
add("itemCell.dimmed.color", "key")

each("color", {
  "chat.prefix", "chat.text", "chat.error", "chat.warn", "chat.success", "chat.highlight", "chat.muted", "chat.gold",
  "chat.silver", "chat.copper"
})

add("tree.frames.enabled", "boolean")
add("tree.piece.fill", "key")
number("tree.title.top", -60, 60)
whole("tree.bottom.height", 16, 100)
whole("tree.bottom.wideHeight", 16, 100)
add("tree.bottom.fill", "key")
add("tree.bottom.border", "key")
add("tree.search.hide", "boolean")
whole("tree.bottom.edge", 0, 40)
whole("tree.tab.trim", 0, 60)
whole("tree.title.margin", 0, 200)
number("tree.title.drop", -60, 60)
each("key", {
  "tree.button.fill", "tree.button.border", "tree.banner.fill", "tree.banner.border", "tree.paper.fill"
})
add("tree.paper.bare", "boolean")
choice("tree.prestige.circleFrame", LOOK_FRAME)
add("tree.prestige.animation", "text")
add("tree.prestige.fill", "key")
add("tree.prestige.border", "key")
add("tree.prestige.barFill", "text")
add("tree.prestige.barDesaturate", "boolean")
add("tree.prestige.text", "text")
add("tree.paper.border", "key")
whole("tree.dense.pad", 0, 20)
whole("tree.dense.gap", 0, 20)
whole("tree.dense.counterGap", 0, 60)
whole("tree.dense.zoomMargin", 0, 40)
add("tree.dense.hubKey", "key")
each("texture", {
  "tree.dense.hubRing",
  "tree.dense.nodeKeptTex", "tree.dense.nodeHaloTex", "tree.dense.normalHaloTex", "tree.dense.currencyAsh",
  "tree.dense.currencyShard", "tree.dense.currencyEssence", "tree.dense.currencyArtisan"
})
whole("tree.dense.nodePx", 1, 8)
whole("tree.dense.hubPx", 1, 16)
whole("tree.dense.maxDots", 1, 32)
number("tree.dense.dotStep", 1, 10)
number("tree.dense.dotMin", 0, 10)
each("key", {
  "tree.dense.linkKey", "tree.dense.linkLitKey", "tree.dense.stateActive", "tree.dense.stateReady",
  "tree.dense.stateNopoints", "tree.dense.stateLocked", "tree.dense.stateUnknown", "tree.dense.mapLinkLitKey"
})
number("tree.dense.pendingAlpha", 0, 1)
number("tree.dense.haloAlpha", 0, 1)
number("tree.dense.normalHaloAlpha", 0, 1)
number("tree.dense.minimapIdleAlpha", 0, 1)
number("tree.dense.lockedAlpha", 0, 1)
add("tree.dense.fillKey", "key")
number("tree.dense.fillLockedAlpha", 0, 1)
whole("tree.dense.iconMinPx", 1, 64)
whole("tree.dense.noticeHeight", 8, 60)
whole("tree.dense.slotWidth", 100, 600)
whole("tree.dense.tipIcon", 8, 64)
add("tree.dense.tipColor", "color")
number("tree.dense.dotSize", 0.5, 8)
choice("tree.bottom.frame", LOOK_FRAME)
choice("tree.button.frame", LOOK_FRAME)
choice("tree.banner.frame", LOOK_FRAME)
choice("tree.paper.frame", LOOK_FRAME)
choice("tree.piece.frame", LOOK_FRAME)
choice("tree.piece.panel", LOOK_FRAME)
choice("tree.piece.bar", LOOK_FRAME)
choice("tree.piece.scroll", LOOK_FRAME)
choice("tree.piece.slot", LOOK_FRAME)
add("tree.piece.barBorder", "key")
number("tree.dense.minZoom", 0.01, 1)
number("tree.dense.maxZoom", 1, 10)
number("tree.dense.zoomStep", 1.01, 2)
number("tree.dense.defaultZoom", 0.05, 5)
number("tree.dense.textMinZoom", 0, 5)
whole("tree.dense.nodeSize", 8, 128)
whole("tree.dense.nodeMinPx", 1, 16)
whole("tree.dense.borderPx", 0, 8)
whole("tree.dense.presetGrow", 0, 32)
whole("tree.dense.haloGrow", 0, 64)
whole("tree.dense.nodeHaloGrow", 0, 64)
whole("tree.dense.viewMargin", 0, 200)
whole("tree.dense.linkPx", 1, 16)
whole("tree.dense.linkLitPx", 1, 16)
add("tree.dense.linkTexStraight", "texture")
add("tree.dense.linkTexTilted", "texture")
number("tree.dense.linkTexFactor", 0.5, 2)
each("key", {
  "tree.dense.presetKey", "tree.dense.pendingKey", "tree.dense.rankKey", "tree.dense.noticeKey"
})
add("tree.dense.navTipFallback", "color")
whole("tree.journal.portraitSize", 20, 200)
number("tree.journal.portraitLeft", -100, 100)
number("tree.journal.portraitTop", -100, 100)
number("tree.journal.iconLeft", -100, 100)
whole("tree.journal.portraitMargin", 0, 20)
add("tree.journal.ringColor", "text")
whole("tree.journal.ringInset", 0, 20)
add("tree.journal.tabs", "list")
number("tree.journal.fadeAlpha", 0, 1)
add("windows.detach.footer", "boolean")
add("windows.tile.content", "boolean")
add("windows.tilePages", "list")
whole("tree.journal.height", 400, 1200)
whole("tree.journal.footerHeight", 10, 200)
each("list", {
  "tree.journal.footer.SkillTree", "tree.journal.footer.Transmog", "tree.journal.footer.Mounts",
  "tree.journal.footer.Companions"
})
number("saves.hoverMarginAdd", -100, 100)
whole("journal.tab.seat.leftAdd", -50, 50)
whole("journal.tab.seat.topAdd", -50, 50)
whole("journal.tab.seat.rightAdd", -50, 50)
whole("journal.tab.seat.bottomAdd", -50, 50)
whole("journal.tab.textPadAdd", -50, 50)
whole("journal.title.gapAdd", -50, 50)
whole("board.pe.row", 20, 120)
whole("board.pe.gap", 0, 20)
whole("board.pe.head", 10, 60)
whole("board.pe.portrait.size", 20, 120)
whole("board.pe.portrait.left", -20, 40)
whole("board.pe.portrait.top", -40, 20)
whole("board.pe.portrait.inset", 0, 10)
whole("board.pe.star.size", 6, 40)
whole("board.pe.star.x", -20, 20)
whole("board.pe.star.y", -20, 20)
add("board.pe.star.color", "key")
whole("board.pe.toggle.size", 6, 40)
whole("board.pe.toggle.x", -20, 20)
whole("board.pe.toggle.y", -20, 20)
add("board.pe.toggle.color", "key")
add("board.pe.toggle.open", "text")
add("board.pe.toggle.close", "text")
whole("board.pe.frame.margin", 0, 30)

local SECTIONS = {}
local SLOTS = {}
local SLOT_NAMES = {}

for _, key in ipairs(KEYS) do
  local entry = BY_KEY[key]

  for index = 1, len(key) do
    if sub(key, index, index) == "." then
      SECTIONS[sub(key, 1, index - 1)] = true
    end
  end

  if entry.kind == "brick" then
    SLOTS[entry.slot] = key
    SLOT_NAMES[#SLOT_NAMES + 1] = entry.slot
  end
end

table.sort(SLOT_NAMES)

Catalog.KEYS = KEYS
Catalog.PALETTE = PALETTE
Catalog.PLAYER = PLAYER

function Catalog.entry(key)
  return BY_KEY[key]
end

function Catalog.isSection(path)
  return SECTIONS[path] == true
end

function Catalog.slotKey(slot)
  return SLOTS[slot]
end

function Catalog.slotNames()
  return SLOT_NAMES
end

local function isColor(value)
  return type(value) == "number" and value == floor(value) and value >= 0 and value <= COLOR_MAX
end

local function isAlpha(value)
  return type(value) == "number" and value >= 0 and value <= 1
end

function Catalog.problem(entry, value, key)
  local name, kind = key or entry.key, entry.kind

  if kind == "color" then
    if not isColor(value) then
      return format('parameter "%s" expects a color 0xRRGGBB (0 to %d), got %s', name, COLOR_MAX, tostring(value))
    end
  elseif kind == "rgba" then
    local ok = isColor(value)
      or (type(value) == "table" and isColor(value[1]) and isAlpha(value[2]) and value[3] == nil)

    if not ok then
      return format('parameter "%s" expects a color 0xRRGGBB or { 0xRRGGBB, alpha from 0 to 1 }, got %s',
        name, tostring(value))
    end
  elseif kind == "number" then
    if type(value) ~= "number" or value ~= value or value < entry.min or value > entry.max
        or (entry.whole and value ~= floor(value)) then
      return format('parameter "%s" expects a %s from %s to %s, got %s', name,
        entry.whole and "whole number" or "number", tostring(entry.min), tostring(entry.max), tostring(value))
    end
  elseif kind == "choice" then
    if not entry.values[value] then
      return format('parameter "%s" expects one of %s, got %s', name,
        concat(Lib.sortedKeys(entry.values), ", "), tostring(value))
    end
  elseif kind == "boolean" then
    if type(value) ~= "boolean" then
      return format('parameter "%s" expects a boolean, got %s', name, type(value))
    end
  elseif kind == "font" then
    if type(value) ~= "string" or value == "" then
      return format('parameter "%s" expects a font file or "game", got %s', name, tostring(value))
    end
  elseif kind == "texture" or kind == "sound" then
    if type(value) ~= "string" then
      return format('parameter "%s" expects a %s path, or "" for none, got %s', name, kind, type(value))
    end
  elseif kind == "list" then
    if type(value) ~= "table" then
      return format('parameter "%s" expects a list of texts, got %s', name, type(value))
    end

    local count = 0

    for index, item in pairs(value) do
      if type(index) ~= "number" or type(item) ~= "string" then
        return format('parameter "%s" expects a list of texts, got %s at %s', name, type(item), tostring(index))
      end

      count = count + 1
    end

    if count ~= #value then
      return format('parameter "%s" expects a list of texts numbered 1, 2, 3 without gaps', name)
    end
  elseif kind == "brick" then
    if type(value) ~= "string" or value == "" then
      return format('parameter "%s" expects a brick name, got %s', name, tostring(value))
    end
  elseif kind == "key" then
    if not PALETTE_SET[value] then
      return format('parameter "%s" expects a palette color name (%s), got %s', name, concat(PALETTE, ", "),
        tostring(value))
    end
  elseif kind == "role" then
    if not ROLES[value] then
      return format('parameter "%s" expects one of %s, got %s', name, concat(Lib.sortedKeys(ROLES), ", "),
        tostring(value))
    end
  elseif kind == "text" then
    if type(value) ~= "string" then
      return format('parameter "%s" expects a text, got %s', name, type(value))
    end
  else
    return format('parameter "%s" has an unknown kind "%s"', name, tostring(kind))
  end

  return nil
end

EbonAPI.Common = {}

local Common = EbonAPI.Common

local DECLARED = {
  ["tree.progressTexture"] = "progression_bar",
  ["tree.searchIcon"] = "Interface\\Common\\UI-Searchbox-Icon",
  ["tree.searchIconSize"] = 14,
  ["tree.searchIconGap"] = 4,
  ["dress.timerDelay"] = 0.01,
  ["saves.statusLines"] = 2,
  ["saves.statusPad"] = 4,
  ["saves.hoverMargin"] = 8,
  ["journal.nativeArt"] = "framegeneral",
  ["journal.title.gap"] = 8,
  ["journal.tab.seat.left"] = 9,
  ["journal.tab.seat.top"] = -6,
  ["journal.tab.seat.right"] = -8,
  ["journal.tab.seat.bottom"] = 4,
  ["journal.tab.textPad"] = 8,
  ["saves.statusInset"] = 2,
  ["tree.pieceMinHeight"] = 1,
  ["tree.bottomRims"] = { top = 4 / 31, bottom = 7 / 31 },
  ["dress.replaceAll"] = true,
  ["mounts.resetCrossX"] = -3,
  ["mounts.resetCrossY"] = 0,
  ["companions.resetCrossX"] = -3,
  ["companions.resetCrossY"] = 0,
  ["transmog.resetCrossX"] = -3,
  ["transmog.resetCrossY"] = 0,
  ["board.portraitIcon"] = "Interface\\Icons\\INV_Misc_Note_01",
  ["board.travelIconSize"] = 18,
  ["board.travelIconX"] = 8,
  ["board.travelIconTrim"] = 0.08,
  ["board.travelIconLevel"] = 4,
  ["board.tabTextMax"] = 120,
  ["board.tabHeight"] = 32,
  ["board.tabMiddleMin"] = 40,
  ["board.tabTextPad"] = 20,
  ["board.tabOuterPad"] = 40,
  ["board.listBar"] = 22,
  ["board.paperWidth"] = 326,
  ["board.paperTexture"] = "Interface\\LFGFrame\\UI-LFG-BACKGROUND-QUESTPAPER",
  ["board.paperFileWidth"] = 512,
  ["board.paperLineDark"] = { 0.16, 0.11, 0.06 },
  ["board.paperLineLight"] = { 0.42, 0.32, 0.20 },
  ["board.paperLineThickness"] = 1,
  ["board.levelBox"] = 1,
  ["board.levelRow"] = 2,
  ["board.levelMap"] = 6,
  ["prestige.tolerance"] = 1,
  ["prestige.gameFill"] = "selected",
  ["prestige.gameFillTexture"] = "Interface\\TargetingFrame\\UI-StatusBar",
  ["prestige.circleTexture"] = "dragonflightmajorfactionstuskarr",
  ["prestige.separator"] = { 100, 1 },
  ["prestige.deal"] = { 420, 42 },
  ["prestige.preview"] = { 240, 310 },
  ["prestige.previewButton"] = { 26, 26 },
  ["prestige.previewEdges"] = { left = 465, top = 100, right = 0, bottom = 110 },
  ["prestige.headerTop"] = 36,
  ["prestige.sceneInset"] = 10,
  ["prestige.pagerHeight"] = 36,
  ["prestige.button"] = { 170, 34 },
  ["prestige.bar"] = { 690, 42 },
  ["prestige.bubble"] = { 30, 30 },
  ["living.prestigeLayers"] = {
    { key = "light1", texture = "Light1", rect = { 0.4420, 0.0552, 1.0000, 1.0000 } },
    { key = "light2", texture = "Light2", rect = { 0.4420, 0.0552, 1.0000, 1.0000 } },
    { key = "medal", texture = "Medal", rect = { 0.0414, 0.0000, 0.6215, 0.6446 } },
    { key = "gauge", texture = "Gauge", rect = { 0.0000, 0.7643, 0.9945, 1.0000 } },
    { key = "filigree", texture = "Filigree", rect = { 0.0000, 0.0000, 1.0000, 1.0000 } },
    { key = "garland", texture = "Garland", rect = { 0.0000, 0.7919, 1.0000, 1.0000 } },
    { key = "phoenix", texture = "Phoenix", rect = { 0.6492, 0.2394, 0.9945, 0.7182 } },
    { key = "pyre", texture = "Pyre", rect = { 0.5939, 0.5893, 0.9945, 0.8656 } },
    { key = "scorch", texture = "Scorch", blend = "BLEND", rect = { 0.5110, 0.6446, 1.0000, 1.0000 } },
    { key = "ember", texture = "Ember", rect = { 0.5110, 0.6446, 1.0000, 1.0000 } },
  },
  ["living.prestigeFront"] = {
    { key = "stones", texture = "Stones", blend = "BLEND", rect = { 0.6077, 0.6814, 0.9834, 0.8287 } },
    { key = "light", texture = "StonesLight", rect = { 0.6077, 0.6814, 0.9834, 0.8287 } },
    { key = "fire", texture = "StonesFire", rect = { 0.6077, 0.6814, 0.9834, 0.8287 } },
  },
  ["living.groundCrop"] = 0.125,
  ["living.ground"] = {
    low = 0.775, high = 0.7994,
    order = { "light1", "light2", "gauge", "filigree", "garland", "pyre", "scorch", "ember" },
  },
  ["living.prestigeShades"] = {
    { rect = { 0.3627, -0.0120, 0.6381, 0.0540 }, alpha = 0.55 },
    { rect = { -0.0482, -0.0495, 0.0840, 0.1275 }, alpha = 0.5 },
  },
  ["living.sceneShades"] = {
    circle = { width = 197, height = 192, y = -12, alpha = 0.62 },
    button = { width = 209, height = 47, y = -6, alpha = 0.6 },
    arrow = { width = 40, height = 38, y = -5, alpha = 0.6 },
    bar = { width = 718, height = 35, y = -7, alpha = 0.34 },
  },
  ["living.glass"] = {
    columns = 4,
    gold = { 1, 0.8, 0.42 },
    blue = { 0.42, 0.6, 1 },
    still = { 1, 0, 0, 1, 0, 0, 1, 0, 0, 1, 0, 0 },
    stillLevel = 0.3,
    stillWarmth = 0.22,
    rects = {
      { 0.2015, -0.1724, 0.4521, 0.1687 },
      { 0.2806, -0.1435, 0.5313, 0.1976 },
      { 0.3386, -0.0647, 0.5892, 0.2764 },
      { 0.3598, 0.0430, 0.6104, 0.3842 },
      { 0.3386, 0.1508, 0.5892, 0.4919 },
      { 0.2806, 0.2296, 0.5313, 0.5707 },
      { 0.2015, 0.2585, 0.4521, 0.5996 },
      { 0.1223, 0.2296, 0.3730, 0.5707 },
      { 0.0644, 0.1508, 0.3150, 0.4919 },
      { 0.0432, 0.0430, 0.2938, 0.3842 },
      { 0.0644, -0.0647, 0.3150, 0.2764 },
      { 0.1223, -0.1435, 0.3730, 0.1976 },
    },
  },
  ["living.prestigeTones"] = {
    plain = { 1, 1, 1 },
    medal = { 1, 0.9, 0.72 },
    gauge = { 1, 0.72, 0.32 },
    ink = { 1, 0.86, 0.6 },
    pyre = { 1, 0.86, 0.7 },
    phoenix = { 1, 0.9, 0.78 },
    ember = { 1, 0.9, 0.8 },
    stones = { 1, 0.5, 0.18 },
  },
  ["living.modelLight"] = {
    x = 0.35, y = -0.85, z = -0.4,
    ambient = 0.8, ambientColor = { 1, 0.95, 0.9 },
    base = 0.15, gain = 0.75, color = { 1, 0.58, 0.26 },
  },
  ["living.sparksBack"] = 26,
  ["living.sparksFront"] = 14,
  ["living.sparks"] = {
    base = 1.2, gain = 3.4, size = 2.5, spread = 8, tall = 1.4, ahead = 0.35,
    x = 0.834, width = 0.143, y = 0.72, height = 0.04, color = { 1, 0.85, 0.42 },
  },
  ["living.rewards"] = {
    default = { color = { 1, 0.45, 0.16 }, force = 0.16, fire = 0.2, rest = 0.7477, reach = 0.15, shade = 0.85 },
    lavahorse = { color = { 1, 0.47, 0.15 }, force = 1, fire = 0.55, rest = 0.7477, scale = 1.35, radius = 3.516, x = -0.146, y = -0.014, shade = 0.95 },
    ironjuggernautmount = { color = { 1, 0.4, 0.2 }, force = 0.06, fire = 0.12, rest = 0.7477, scale = 1.15, radius = 2.187, x = 0.186, y = -0.067, shade = 0.95 },
    ridingphoenix2 = { flying = true, color = { 1, 0.66, 0.27 }, force = 1.1, fire = 1, rest = 0.7477, radius = 6.883, x = -0.788, y = 0.08, shade = 0.6, wide = 0.6, flat = 0.3 },
    firehawk_mount = { flying = true, color = { 1, 0.5, 0.18 }, force = 1, fire = 0.9, rest = 0.7477, radius = 9.857, x = -1.41, y = -0.345, shade = 0.6, wide = 0.6, flat = 0.3 },
    fireravengodmount = { flying = true, color = { 1, 0.55, 0.2 }, force = 0.9, fire = 0.8, rest = 0.7477, radius = 5.826, x = -1.673, y = -0.152, shade = 0.7, wide = 0.6, flat = 0.3 },
    ragnarosmount = { color = { 1, 0.42, 0.12 }, force = 1.1, fire = 1, rest = 0.7477, radius = 4.494, x = 0.546, y = 0.046, shade = 0.7, wide = 0.6, flat = 0.3 },
    chimerafiremount = { color = { 1, 0.5, 0.18 }, force = 0.8, fire = 0.5, rest = 0.7477, radius = 7.305, x = -0.717, y = 0.028, shade = 0.95 },
    arathilynxmount = { color = { 1, 0.45, 0.16 }, force = 0.16, fire = 0.2, rest = 0.7477, radius = 2.39, x = -0.59, y = -0.035, shade = 0.95 },
    cosmicdragonmount = { flying = true, color = { 1, 0.45, 0.16 }, force = 0.16, fire = 0.2, rest = 0.7477, radius = 9.019, x = -2.252, y = -0.019, shade = 0.6, wide = 0.6, flat = 0.3 },
    darkphoenixmount = { flying = true, color = { 1, 0.45, 0.16 }, force = 0.16, fire = 0.2, rest = 0.7477, radius = 6.036, x = -0.646, y = 0.082, shade = 0.6, wide = 0.6, flat = 0.3 },
    infernal2 = { color = { 1, 0.45, 0.16 }, force = 0.16, fire = 0.2, rest = 0.7477, radius = 11.324, x = -0.601, y = 0.783, shade = 0.95 },
    shadowelementalmount = { color = { 1, 0.45, 0.16 }, force = 0.16, fire = 0.2, rest = 0.7477, radius = 3.601, x = -0.011, y = -0.186, shade = 0.7, wide = 0.6, flat = 0.3 },
    voiddragonmount = { flying = true, color = { 1, 0.45, 0.16 }, force = 0.16, fire = 0.2, rest = 0.7477, radius = 8.04, x = -1.777, y = -0.02, shade = 0.6, wide = 0.6, flat = 0.3 },
    voiddragonmount2ethereal_king = { flying = true, color = { 1, 0.45, 0.16 }, force = 0.16, fire = 0.2, rest = 0.7477, radius = 8.04, x = -1.777, y = -0.021, shade = 0.6, wide = 0.6, flat = 0.3 },
  },
  ["living.echoLists"] = {
    {
      scroll = "ProjectEbonholdEchoJournalScroll",
      top = { texture = "LipCatalogTop", x = -11.7, y = 28.4, width = 574.8, height = 100.3, edge = 11.7 },
      bottom = { texture = "LipCatalogBottom", x = -11.7, y = -11.7, width = 574.8, height = 86.9, edge = 15.0 },
    },
    {
      scroll = "ProjectEbonholdEchoJournalMyRunScroll",
      top = { texture = "LipRunTop", x = -16.0, y = 15.0, width = 334.2, height = 83.5, edge = 6.7 },
      bottom = { texture = "LipRunBottom", x = -16.0, y = -11.7, width = 334.2, height = 86.9, edge = 15.0 },
    },
  },
  ["living.tree"] = {
    rate = 1 / 30, breath = 3, floor = 0.012, width = 1300, height = 666, from = -0.08, span = 1.75, every = 15, first = 1.5, calm = 0.28, bead = 185 / 255,
    front = { edge = 0.0009, fall = 0.11 },
    tail = { edge = 0.0004, fall = 0.2 },
    trunk = { left = 975, from = -104, to = -60 }, side = 0.154, ground = 1385, reach = 900, root = { right = 560, top = 400 },
    bough = { width = 325, height = 166.5, from = 590, to = 680 },
    edge = { { 0, 1 }, { 39, 1 }, { 48, 0.84 }, { 56, 0.5 }, { 65, 0.16 }, { 74, 0 } },
    veil = { { -46, 0 }, { -35, 0.24 }, { -22, 0.52 }, { -10, 0.78 }, { 0, 1 } },
    tones = {
      ember = { 230 / 255, 62 / 255, 12 / 255 }, smoke = { 34 / 255, 88 / 255, 104 / 255 },
      gold = { 1, 0.62, 0.2 }, ash = { 0.72, 0.82, 0.9 },
    },
    pulses = {
      rest = { time = 10, force = 0.7, tone = "gold" },
      point = { time = 2.6, force = 0.8, tone = "gold" },
      apply = {
        time = 3.6, force = 1.1, tone = "gold", stir = 1, leaves = 6, leafDelay = 0.8,
        echo = { time = 3.8, force = 0.8, tone = "gold", delay = 0.8 },
      },
      load = { time = 4.2, force = 0.85, tone = "ash", back = true },
    },
    leaf = {
      count = 12, x = 1125, width = 150, y = 8, height = 30, speed = 38, gust = 22, spread = 1.6, drift = 5, sway = 26,
      ground = 655, fade = 90, size = 64, small = 0.65, alpha = 0.8, every = 6, first = 3,
    },
    ash = {
      count = 16, x = 1070, width = 215, y = 600, rise = 480, sway = 22, size = 1.6, alpha = 0.5, cooling = 0.35, speed = 0.035, gust = 0.03,
      hot = { 224 / 255, 138 / 255, 74 / 255 }, cold = { 169 / 255, 159 / 255, 148 / 255 },
    },
  },
  ["living.lipLevel"] = 12,
  ["living.lipSlide"] = 8,
  ["living.lipReach"] = 28,
  ["living.pulse"] = 90,
  ["living.dust"] = {
    pool = 40, count = 12, low = 0.25, margin = 20, size = 1.6, spread = 5, alpha = 0.75, color = { 1, 0.78, 0.45 },
  },
  ["living.echoShade"] = {
    size = 1, grow = 1.06, near = -4, far = -9, alpha = 0.72, lifted = 0.6, lift = 3, time = 0.12, hold = 3600,
  },
  ["stal.viewLevel"] = 1,
  ["stal.miniLevel"] = 6,
  ["stal.miniMargin"] = 8,
  ["stal.zoomReadout"] = 44,
  ["stal.spacingScale"] = 0.8,
  ["stal.previewZoom"] = 0.9,
  ["stal.defaultWidth"] = 1000,
  ["stal.defaultHeight"] = 640,
  ["stal.veilLevel"] = 3,
  ["stal.seals"] = {
    width = 1300, height = 666, roof = 0.15, floor = 0.62, pitch = 27, size = 22, ring = 27, mark = 9,
    disc = 23.6, class = 21.65, picture = 20.6, emblem = 24.9, lift = 1.4, dull = 0.58,
    side = 15, rail = 36, fade = 1.4, glide = 14, dots = 28, dot = 1.6, bead = 9, left = 1120, right = 1290, handle = 26, handleGap = 4, shade = 34,
    dotTone = { 0.553, 0.443, 0.259, 1 }, tones = {
      owned = { 0.373, 0.753, 0.290 }, now = { 0.961, 0.608, 0.180 }, track = { 0.353, 0.325, 0.298 }, bolt = { 0.647, 0.502, 0.247 },
      text = { 0.827, 0.769, 0.643 }, share = 0.26,
    },
    beadTone = { 0.753, 0.541, 0.251, 1 }, plate = { 0.161, 0.141, 0.122, 0.91 },
    axis = { { 1178, 125 }, { 1205, 170 }, { 1226, 220 }, { 1235, 275 }, { 1218, 320 }, { 1185, 370 }, { 1168, 400 } },
  },
  ["stal.jewels"] = {
    baseZoom = 0.72, farZoom = 0.45, buttons = 420, links = 1700, shelf = 200, rate = 1 / 30, glide = 0.18,
    shapes = { { radius = 11.8 }, { radius = 13.2 }, { radius = 14.6 }, { radius = 16, points = 0 }, { radius = 20.8, points = 1 } },
    ringCell = 24, ringEdge = 4.6, pointsCell = 22, keptReach = 1.1,
    light = { [0] = { 0.953, 0.812, 0.486 }, [1] = { 0.827, 0.937, 1.000 }, [2] = { 0.769, 0.961, 0.831 }, [3] = { 1.000, 0.812, 0.620 }, [4] = { 1.000, 0.965, 0.871 }, [5] = { 1.000, 0.984, 0.878 }, [6] = { 0.553, 0.518, 0.471 } },
    mid = { [0] = { 0.851, 0.643, 0.255 }, [1] = { 0.435, 0.718, 0.910 }, [2] = { 0.384, 0.788, 0.541 }, [3] = { 0.941, 0.502, 0.235 }, [4] = { 0.847, 0.788, 0.651 }, [5] = { 1.000, 0.839, 0.200 }, [6] = { 0.353, 0.322, 0.286 } },
    iconTone = { [4] = 0.72, [6] = 0.5 },
    white = { 1, 1, 1 }, path = { 1, 0.949, 0.761 }, near = { 0.522, 0.463, 0.361 }, shut = { 0.271, 0.235, 0.196 },
    rankGap = 5, markGap = 3,
    linkLeast = 1, linkMost = 3.7, linkStep = 0.42, linkThin = 1.1, linkCore = 0.46, shutWidth = 0.72,
    gemLeast = 2, gemPart = 0.75, gemRoom = 16.5, gemReach = 9, gemCrown = 2.5,
    drops = 10, dropChance = 0.06, dropTime = 0.9, dropSize = 3, burstTime = 0.8, burstGrow = 34,
    miniView = 0.1, miniEdge = 0.65, miniHub = 0.7, hubAlpha = 0.19, hubRadius = 385,
    slideLeast = 0.05, coastHold = 0.09, coastLeast = 60, coastFade = 4.2,
    milestones = "16 26 36 47 58 69 126 203 207 217 238 245 250 256 268 284 296 307 311 314 316 334 398 421 423 432 434 436 441 444 454 457 460 599-601 616-617 704-709 711 713-714 824 861-863 1027-1032 1034 1036 1038-1046 1048 30056-30095",
  },
  ["stal.well"] = {
    rate = 1 / 40, piece = 160, thread = 1, beamGlow = 9, beamCore = 3.5, stub = 190, stubSteps = 8, stubFade = 0.8,
    gold = { 1, 0.77, 0.35, 0.3 }, coreFull = { 1, 0.94, 0.78, 0.9 }, coreDim = { 0.55, 0.59, 0.69, 0.5 },
    threadLit = { 1, 0.93, 0.75, 0.59 }, threadDim = { 0.69, 0.73, 0.82, 0.22 }, stubLit = 0.75, stubDim = 0.41,
    sigil = "Interface\\Spellbook\\UI-GlyphFrame-Glow", sigilRect = { 0.015625, 0.71875, 0.041015625, 0.744140625 },
    sigilTone = { 0.30, 0.80, 0.85 }, sigilAlpha = 0.5, sigilSize = 2.5, sigilTurn = 60,
    light = "Interface\\AddOns\\ProjectEbonhold\\assets\\class_aura", lightLit = 18, lightDim = 13,
    lightToneLit = { 1, 0.78, 0.43 }, lightToneDim = { 0.75, 0.78, 0.88 },
    periodLit = 4.2, periodDim = 6.5, alphaLit = 0.85, alphaDim = 0.35, phase = 0.137,
  },
  ["stal.maxButtons"] = 300,
  ["stal.maxLinks"] = 350,
  ["stal.linkMinLength"] = 1,
  ["stal.linkAxisTolerance"] = 0.5,
  ["stal.dragThreshold"] = 2,
  ["stal.dragInterval"] = 0.016,
  ["stal.centerSeconds"] = 0.25,
  ["stal.minimapMiddle"] = 0.5,
  ["stal.roundSizeKey"] = "widgets.round.size",
  ["stal.rankOffsetX"] = -2,
  ["stal.rankOffsetY"] = 2,
  ["stal.iconTint"] = { 1, 1, 1 },
  ["stal.iconTrim"] = 0.07,
  ["stal.defaultCurrency"] = "ash",
}

local current = {}

for name, value in pairs(DECLARED) do
  current[name] = value
end

function Common.get(name)
  local value = current[name]

  if value == nil then
    error(format('EbonAPI: Common: "%s" is not declared', tostring(name)), 2)
  end

  return value
end

function Common.set(name, value)
  if DECLARED[name] == nil then
    error(format('EbonAPI: Common: "%s" is not declared', tostring(name)), 2)
  end

  if type(value) ~= type(DECLARED[name]) then
    error(format('EbonAPI: Common: "%s" expects a %s, got %s', name, type(DECLARED[name]), type(value)), 2)
  end

  current[name] = value
end

function Common.reset(name)
  Common.set(name, DECLARED[name])
end

function Common.names()
  return Lib.sortedKeys(DECLARED)
end

function EbonAPI.Handle:Common(name, value)
  if value ~= nil then
    Common.set(name, value)
  end

  return Common.get(name)
end
