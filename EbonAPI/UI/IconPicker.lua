EbonAPI.IconPicker = {}

local IconPicker = EbonAPI.IconPicker
local Kit = EbonAPI.Kit

local OWNER = "EbonAPI"
local COLUMNS = 10
local GAP = 4
local BAR_WIDTH = 24
local ZONE_HEIGHT = 380
local SPACE, PREVIEW, BUTTON_WIDTH, RULE, NAME_MAX = 8, 40, 110, 1, 32
local DEFAULT_WIDTH = 160
local FOOT = 6
local ICON_DIR = "Interface\\Icons\\"

local window, scroll, child, defaultCell, body, nameBox, okButton, cancelButton
local root, preview, previewCell, footIcon, footButton, ruleHead, ruleFoot
local margin, topInset, headHeight2, buttonHeight, bodyHeight, windowWidth
local pool = {}
local headers = {}
local groupButtons, subButtons = {}, {}
local icons = {}
local sorted
local model, viewGroup, viewSub = nil, 1, nil
local state = {}
local size, pitch, zoneWidth, gridWidth, headHeight, leftWidth
local zoneInset, bodyWidth, gridShift = 0, 0, 0

local OTHER_GROUP = 7
local PREFIX = { spell = 2, ability = 3, inv = 4, trade = 5, achievement = 6 }
local SCHOOL = { fire = 1, frost = 2, holy = 3, shadow = 4, nature = 5, arcane = 6 }
local CLASSES = {
  warrior = 1, paladin = 2, hunter = 3, rogue = 4, priest = 5,
  deathknight = 6, shaman = 7, mage = 8, warlock = 9, druid = 10,
}
local ITEM = {
  sword = 1, axe = 1, mace = 1, hammer = 1, staff = 1, wand = 1, weapon = 1, spear = 1,
  throwingknife = 1, throwingaxe = 1, knife = 1,
  helmet = 2, chest = 2, shoulder = 2, boots = 2, gauntlets = 2, belt = 2, bracer = 2,
  pants = 2, shirt = 2, shield = 2, crown = 2,
}
local SEGMENTS = { [2] = SCHOOL, [3] = CLASSES, [4] = ITEM }
local FALLBACK = { [2] = 7, [3] = 11, [4] = 3 }
local QUESTION = "INV_Misc_QuestionMark"

local GROUPS = {
  { key = "ICONPICK_GROUP_ALL", icon = "INV_Misc_Book_09" },
  { key = "ICONPICK_GROUP_SPELLS", icon = "Spell_Fire_FlameBolt" },
  { key = "ICONPICK_GROUP_ABILITIES", icon = "Ability_Warrior_Charge" },
  { key = "ICONPICK_GROUP_ITEMS", icon = "INV_Sword_04" },
  { key = "ICONPICK_GROUP_TRADES", icon = "Trade_BlackSmithing" },
  { key = "ICONPICK_GROUP_ACHIEVEMENTS", icon = "Achievement_General" },
  { key = "ICONPICK_GROUP_OTHER", icon = QUESTION },
}

local SUBS = {
  [2] = {
    { key = "ICONPICK_SCHOOL_FIRE", icon = "Spell_Fire_FireBolt02" },
    { key = "ICONPICK_SCHOOL_FROST", icon = "Spell_Frost_FrostBolt02" },
    { key = "ICONPICK_SCHOOL_HOLY", icon = "Spell_Holy_HolyBolt" },
    { key = "ICONPICK_SCHOOL_SHADOW", icon = "Spell_Shadow_ShadowBolt" },
    { key = "ICONPICK_SCHOOL_NATURE", icon = "Spell_Nature_Lightning" },
    { key = "ICONPICK_SCHOOL_ARCANE", icon = "Spell_Arcane_Blast" },
    { key = "ICONPICK_SUB_OTHER", icon = QUESTION },
  },
  [3] = {
    { class = "WARRIOR" }, { class = "PALADIN" }, { class = "HUNTER" }, { class = "ROGUE" },
    { class = "PRIEST" }, { class = "DEATHKNIGHT" }, { class = "SHAMAN" }, { class = "MAGE" },
    { class = "WARLOCK" }, { class = "DRUID" },
    { key = "ICONPICK_SUB_OTHER", icon = QUESTION },
  },
  [4] = {
    { key = "ICONPICK_ITEM_WEAPONS", icon = "INV_Sword_04" },
    { key = "ICONPICK_ITEM_ARMOR", icon = "INV_Chest_Plate01" },
    { key = "ICONPICK_ITEM_MISC", icon = "INV_Misc_Bag_08" },
  },
}

local function noLines() end

local function T(key, fallback)
  local L = EbonAPI.L
  local value = L and L[key]

  if type(value) == "string" and value ~= key then
    return value
  end

  return fallback
end

local function fullPath(name)
  if type(name) ~= "string" or name == "" then
    return ICON_DIR .. QUESTION
  end

  if string.find(name, "[\\/]") then
    return name
  end

  return ICON_DIR .. name
end

local function shortName(name)
  return string.lower(string.match(name or "", "[^\\/]*$") or "")
end

local function setClassIcon(tex, token)
  local card = token and EbonAPI.ClientData.Class(token)

  if card and card.texture then
    tex:SetTexture(card.texture)

    local coords = card.coords or (CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[token])

    if coords then
      tex:SetTexCoord(coords[1], coords[2], coords[3], coords[4])
    else
      tex:SetTexCoord(0, 1, 0, 1)
    end
  else
    tex:SetTexture(ICON_DIR .. QUESTION)
    tex:SetTexCoord(0, 1, 0, 1)
  end
end

local function subLabel(entry)
  if entry.class then
    return LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[entry.class] or entry.class
  end

  return T(entry.key, entry.key)
end

local function subIcon(entry)
  if entry.class then
    local card = EbonAPI.ClientData.Class(entry.class)

    return card and card.texture
  end

  return fullPath(entry.icon)
end

local function classify(name)
  if type(name) ~= "string" or name == "" then
    return OTHER_GROUP, nil
  end

  local file = shortName(name)
  local first, second = string.match(file, "^([^_]*)_?([^_]*)")
  local group = PREFIX[first]

  if not group then
    return OTHER_GROUP, nil
  end

  local segments = SEGMENTS[group]

  if not segments then
    return group, nil
  end

  return group, segments[second] or FALLBACK[group]
end

function IconPicker.Classify(name)
  return classify(name)
end

function IconPicker.Sort(list)
  local buckets = {}

  for group = 2, OTHER_GROUP do
    local entry = {}
    local subs = SUBS[group]

    if subs then
      for sub = 1, #subs do
        entry[sub] = {}
      end
    else
      entry[0] = {}
    end

    buckets[group] = entry
  end

  for i = 1, #list do
    local name = list[i]
    local group, sub = classify(name)
    local bucket = buckets[group][sub or 0]

    bucket[#bucket + 1] = name
  end

  return buckets
end

local function readIcons()
  for i = 1, GetNumMacroIcons() do
    icons[#icons + 1] = GetMacroIconInfo(i)
  end

  for i = 1, GetNumMacroItemIcons() do
    icons[#icons + 1] = GetMacroItemIconInfo(i)
  end
end

local function ensureSorted()
  if not sorted then
    readIcons()
    sorted = IconPicker.Sort(icons)
  end

  return sorted
end

function IconPicker.BuildModel(buckets, group, sub, lead)
  local rows = {}
  local top = 0

  if lead and lead > 0 then
    rows[1] = { kind = "default", top = 0, height = lead }
    top = lead
  end

  local first = group ~= 1 and group or 2
  local last = group ~= 1 and group or OTHER_GROUP
  local started = false

  for g = first, last do
    local subs = SUBS[g]
    local from, to = 0, 0

    if subs then
      from, to = sub or 1, sub or #subs
    end

    for s = from, to do
      local list = buckets[g][s]

      if list and #list > 0 then
        local title = T(GROUPS[g].key, GROUPS[g].key)

        if subs then
          title = string.format(T("ICONPICK_SECTION", "%s · %s"), title, subLabel(subs[s]))
        end

        local height = headHeight * (started and 2 or 1)

        rows[#rows + 1] = { kind = "header", top = top, height = height, title = title, separated = started }
        top = top + height
        started = true

        for index = 1, #list, COLUMNS do
          rows[#rows + 1] = {
            kind = "icons",
            top = top,
            height = pitch,
            list = list,
            first = index,
            count = math.min(COLUMNS, #list - index + 1),
          }
          top = top + pitch
        end
      end
    end
  end

  return rows, top
end

function IconPicker.FirstVisible(rows, offset)
  local low, high = 1, #rows

  while low < high do
    local mid = math.floor((low + high) / 2)
    local row = rows[mid]

    if row.top + row.height > offset then
      high = mid
    else
      low = mid + 1
    end
  end

  return low
end

function IconPicker.NextView(group, sub, clickedGroup, clickedSub)
  if clickedGroup then
    return clickedGroup, nil
  end

  if clickedSub == sub then
    return group, nil
  end

  return group, clickedSub
end

local function scrollOffset()
  return scroll.kitScroll:Offset() or 0
end

local function scrollView()
  return scroll.kitScroll:GetHeight() or bodyHeight
end

local function scrollHeight(height)
  local content = scroll._content

  height = math.max(1, height)

  if content.spec.height == height then
    return
  end

  content.spec.height = height
  content:SetHeight(height)
  scroll:Layout()
end

local function scrollSize(width, height)
  if scroll.spec.width ~= width or scroll.spec.height ~= height then
    scroll.spec.width, scroll.spec.height = width, height
    scroll:SetWidth(width)
    scroll:Layout()
  end

  local content, view = scroll._content, scroll.kitScroll.child:GetWidth()

  if content.spec.width ~= view then
    content.spec.width = view
    content:SetWidth(view)
    scroll:Layout()
  end
end

local paintVisible, applyDefault, paintPreview

local function pick(texture)
  if state.named then
    state.current = texture
    paintVisible()
    applyDefault()
    paintPreview()
    return
  end

  local onPick = state.onPick

  state.picked = true

  if onPick then
    onPick(texture)
  end

  window:Close()
end

local function paintCell(cell, list, index, top, left)
  local icon = list[index]

  cell.iconName = icon
  cell.spec.icon = fullPath(icon)
  cell:kitRefresh()
  cell:SetCheckedState(state.current ~= nil and shortName(icon) == shortName(state.current))
  cell:ClearAllPoints()
  cell:SetPoint("TOPLEFT", child, "TOPLEFT", left + gridShift, -top)
  cell:Show()
end

local function newCell()
  local cell = Kit.create(OWNER, "icon", child, { size = size, icon = ICON_DIR .. QUESTION })

  cell.spec.onClick = function()
    pick(fullPath(cell.iconName))
  end

  return cell
end

local function newHeader()
  return {
    title = Kit.create(OWNER, "heading", child, { text = "", width = gridWidth }),
    rule = Kit.create(OWNER, "heading", child, { text = "", width = gridWidth }),
  }
end

local function placeHeader(entry, row)
  local titleTop = row.top

  if row.separated then
    entry.rule:ClearAllPoints()
    entry.rule:SetPoint("TOPLEFT", child, "TOPLEFT", gridShift, -row.top)
    entry.rule:Show()
    titleTop = row.top + headHeight
  else
    entry.rule:Hide()
  end

  entry.title.spec.text = row.title
  entry.title:kitRefresh()
  entry.title:ClearAllPoints()
  entry.title:SetPoint("TOPLEFT", child, "TOPLEFT", gridShift, -titleTop)
  entry.title:Show()
end

function paintVisible()
  if not model then
    return
  end

  local offset = scrollOffset()
  local bottom = offset + scrollView()
  local cells, heads = 0, 0

  for i = IconPicker.FirstVisible(model, offset), #model do
    local row = model[i]

    if row.top >= bottom then
      break
    end

    if row.kind == "header" then
      heads = heads + 1

      local entry = headers[heads]

      if not entry then
        entry = newHeader()
        headers[heads] = entry
      end

      placeHeader(entry, row)
    elseif row.kind == "icons" then
      for k = 0, row.count - 1 do
        cells = cells + 1

        local cell = pool[cells]

        if not cell then
          cell = newCell()
          pool[cells] = cell
        end

        paintCell(cell, row.list, row.first + k, row.top, k * pitch)
      end
    end
  end

  for i = cells + 1, #pool do
    pool[i]:Hide()
  end

  for i = heads + 1, #headers do
    headers[i].title:Hide()
    headers[i].rule:Hide()
  end
end

local function placeZone(columns)
  local left = columns * pitch - GAP + SPACE
  local width = bodyWidth - left

  scroll:ClearAllPoints()
  scroll:SetPoint("TOPLEFT", body, "TOPLEFT", left, zoneInset)
  scrollSize(width, bodyHeight + zoneInset)
  gridShift = math.floor((width - zoneWidth) / 2)
end

local function refreshColumns()
  for g = 1, #GROUPS do
    groupButtons[g]:SetCheckedState(g == viewGroup)
  end

  local subs = SUBS[viewGroup]

  placeZone(subs and 2 or 1)

  for s = 1, #subButtons do
    local button = subButtons[s]

    if subs and subs[s] then
      button.entry = subs[s]
      button:Refresh()
      button:SetCheckedState(s == viewSub)
      button:Show()
    else
      button:Hide()
    end
  end
end

function paintPreview()
  if not previewCell then
    return
  end

  local def = state.default

  previewCell.spec.icon = fullPath(state.current or (def and def.icon) or nil)
  previewCell:kitRefresh()
end

function applyDefault()
  local def = state.default

  defaultCell:Hide()
  footIcon:Hide()
  footButton:Hide()

  if not def then
    return
  end

  local checked = state.current ~= nil and shortName(def.icon) == shortName(state.current)

  if state.named then
    footIcon.spec.icon = fullPath(def.icon)
    footIcon.spec.tip = def.tip
    footIcon:kitRefresh()
    footIcon:SetCheckedState(checked)
    footIcon:Show()
    footButton.spec.text = def.text
    footButton.spec.tip = def.tip
    footButton:kitRefresh()
    footButton:Show()
    return
  end

  defaultCell:ClearAllPoints()
  defaultCell:SetPoint("TOPLEFT", child, "TOPLEFT", gridShift, 0)
  defaultCell.spec.icon = fullPath(def.icon)
  defaultCell.spec.text = def.text
  defaultCell.spec.tip = def.tip
  defaultCell:kitRefresh()
  defaultCell:SetCheckedState(checked)
  defaultCell:Show()
end

local function applyView(group, sub)
  viewGroup, viewSub = group, sub

  local total

  model, total = IconPicker.BuildModel(ensureSorted(), group, sub, state.default and not state.named and pitch or 0)
  scrollHeight(total)
  scroll.kitScroll:SetOffset(0)
  refreshColumns()
  applyDefault()
  paintVisible()
end

local function newColumnButton(parent, left, top, entryOf, onClick)
  local button = Kit.create(OWNER, "icon", parent, {
    size = size,
    icon = function(self)
      return subIcon(entryOf(self))
    end,
    text = function(self)
      return subLabel(entryOf(self))
    end,
    tip = noLines,
    onClick = onClick,
  })

  hooksecurefunc(button, "Refresh", function(self)
    local entry = entryOf(self)

    if entry.class then
      setClassIcon(self.icon, entry.class)
    else
      self.icon:SetTexCoord(0, 1, 0, 1)
    end
  end)

  button:SetPoint("TOPLEFT", parent, "TOPLEFT", left, -top)

  return button
end

local function accept()
  if not state.named then
    return
  end

  local text = nameBox.edit:GetText() or ""
  local name = text:gsub("^%s+", ""):gsub("%s+$", "")

  if name == "" then
    name = state.name or ""
  end

  local texture = state.current or (state.default and fullPath(state.default.icon)) or fullPath(nil)
  local onAccept = state.onAccept

  state.picked = true
  window:Close()

  if onAccept then
    onAccept(name, texture)
  end
end

local function cancel()
  window:Close()
end

local function buildColumns(parent)
  for g = 1, #GROUPS do
    groupButtons[g] = newColumnButton(parent, 0, (g - 1) * pitch, function()
      return GROUPS[g]
    end, function()
      applyView(IconPicker.NextView(viewGroup, viewSub, g, nil))
    end)
  end

  for s = 1, #SUBS[3] do
    local button = newColumnButton(parent, pitch, (s - 1) * pitch, function(self)
      return self.entry or {}
    end, function()
      applyView(IconPicker.NextView(viewGroup, viewSub, nil, s))
    end)

    button.entry = {}
    button:Hide()
    subButtons[s] = button
  end
end

local function newRule()
  local rule = root:CreateTexture(nil, "ARTWORK")

  rule:SetTexture(EbonAPI.Bricks.media("solid"))
  rule:SetHeight(RULE)
  EbonAPI.Palette.paint(rule, "SetVertexColor", "borderDim")

  return rule
end

local function selectDefault()
  if state.default then
    pick(fullPath(state.default.icon))
  end
end

local function build()
  local value = EbonAPI.Bricks.value

  size = value("kit.icon.size")
  pitch = size + GAP
  gridWidth = COLUMNS * pitch - GAP
  zoneWidth = COLUMNS * pitch + BAR_WIDTH
  headHeight = value("widgets.heading.height") + GAP
  leftWidth = 2 * pitch - GAP
  margin = value("kit.padding")
  topInset = value("kit.header") + value("kit.spacing")
  buttonHeight = value("widgets.button.height")
  headHeight2 = math.max(PREVIEW, value("widgets.input.height"))
  bodyHeight = math.max(ZONE_HEIGHT, #SUBS[3] * pitch - GAP)
  windowWidth = 2 * margin + leftWidth + SPACE + zoneWidth
  bodyWidth = leftWidth + SPACE + zoneWidth
  zoneInset = value("widgets.group.title")

  window = Kit.window(OWNER, "iconpicker", {
    text = function()
      return state.title or T("ICONPICK_TITLE", "Choose an icon")
    end,
    width = windowWidth,
    height = topInset + bodyHeight + margin,
  })
  window.kitStrata = "DIALOG"
  window:SetFrameStrata(window.kitStrata)
  window:HookScript("OnHide", function()
    local onClose = state.onClose
    local picked = state.picked

    state.picked = false

    if not picked and onClose then
      onClose()
    end
  end)

  root = CreateFrame("Frame", nil, window)

  root:SetAllPoints(window)
  root:SetFrameLevel(window:GetFrameLevel() + 5)

  body = CreateFrame("Frame", nil, root)
  body:SetWidth(bodyWidth)
  body:SetHeight(bodyHeight)

  buildColumns(body)

  previewCell = Kit.create(OWNER, "icon", root, { size = PREVIEW, icon = ICON_DIR .. QUESTION, tip = noLines })
  previewCell:SetPoint("TOPLEFT", root, "TOPLEFT", margin, -topInset)
  previewCell:EnableMouse(false)
  previewCell:Hide()

  nameBox = Kit.create(OWNER, "input", root, {
    text = function()
      return T("ICONPICK_NAME", "Name")
    end,
    width = windowWidth - 2 * margin - PREVIEW - SPACE,
  })
  nameBox:SetPoint("TOPLEFT", root, "TOPLEFT", margin + PREVIEW + SPACE, -topInset)
  nameBox.edit:SetMaxLetters(NAME_MAX)
  nameBox.edit:HookScript("OnEnterPressed", accept)
  nameBox.edit:HookScript("OnEscapePressed", cancel)
  nameBox:Hide()

  ruleHead = newRule()
  ruleHead:SetPoint("TOPLEFT", root, "TOPLEFT", margin, -(topInset + headHeight2 + SPACE))
  ruleHead:SetPoint("TOPRIGHT", root, "TOPRIGHT", -margin, -(topInset + headHeight2 + SPACE))
  ruleHead:Hide()

  ruleFoot = newRule()
  ruleFoot:SetPoint("BOTTOMLEFT", root, "BOTTOMLEFT", margin, margin + FOOT + buttonHeight + SPACE)
  ruleFoot:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -margin, margin + FOOT + buttonHeight + SPACE)
  ruleFoot:Hide()

  cancelButton = Kit.create(OWNER, "button", root, { text = CANCEL, width = BUTTON_WIDTH, onClick = cancel })
  cancelButton:SetPoint("BOTTOMRIGHT", root, "BOTTOMRIGHT", -margin, margin + FOOT)
  cancelButton:Hide()

  okButton = Kit.create(OWNER, "button", root, { text = OKAY, width = BUTTON_WIDTH, onClick = accept })
  okButton:SetPoint("BOTTOMRIGHT", cancelButton, "BOTTOMLEFT", -SPACE, 0)
  okButton:Hide()

  footIcon = Kit.create(OWNER, "icon", root, {
    size = buttonHeight,
    icon = ICON_DIR .. QUESTION,
    tip = "",
    onClick = selectDefault,
  })
  footIcon:SetPoint("BOTTOMLEFT", root, "BOTTOMLEFT", margin, margin + FOOT)
  footIcon:Hide()

  footButton = Kit.create(OWNER, "button", root, {
    text = "",
    tip = "",
    width = DEFAULT_WIDTH,
    onClick = selectDefault,
  })
  footButton:SetPoint("BOTTOMLEFT", footIcon, "BOTTOMRIGHT", GAP, 0)
  footButton:Hide()

  scroll = Kit.create(OWNER, "group", body, { scroll = "VERTICAL", width = zoneWidth, height = bodyHeight + zoneInset })
  scroll._content = scroll:Add("bar", { layout = "NONE", width = 1, height = 1 })
  scroll.kitScroll.bar:HookScript("OnValueChanged", paintVisible)
  scroll:SetPoint("TOPLEFT", body, "TOPLEFT", leftWidth + SPACE, zoneInset)
  scrollSize(zoneWidth, bodyHeight + zoneInset)
  child = scroll._content

  defaultCell = Kit.create(OWNER, "icon", child, {
    size = size,
    icon = ICON_DIR .. QUESTION,
    text = "",
    tip = "",
    onClick = selectDefault,
  })
  defaultCell:SetPoint("TOPLEFT", child, "TOPLEFT", 0, 0)
  defaultCell:Hide()

  return window
end

local function arrange()
  local named = state.named
  local bodyTop = topInset
  local height = topInset + bodyHeight + margin

  if named then
    bodyTop = topInset + headHeight2 + SPACE + RULE + SPACE
    height = bodyTop + bodyHeight + SPACE + RULE + SPACE + buttonHeight + margin + FOOT
  end

  window.spec.height = height
  window:SetHeight(height)
  body:ClearAllPoints()
  body:SetPoint("TOPLEFT", root, "TOPLEFT", margin, -bodyTop)

  if named then
    nameBox:SetValue(state.name)
    previewCell:Show()
    nameBox:Show()
    ruleHead:Show()
    ruleFoot:Show()
    okButton:Show()
    cancelButton:Show()
  else
    previewCell:Hide()
    nameBox:Hide()
    ruleHead:Hide()
    ruleFoot:Hide()
    okButton:Hide()
    cancelButton:Hide()
  end
end

function IconPicker.Open(options)
  options = options or {}

  if window and window:IsShown() then
    local previousClose = state.onClose

    state.onPick = nil
    state.onClose = nil

    if previousClose then
      previousClose()
    end
  end

  state.current = options.current
  state.onPick = options.onPick
  state.onClose = options.onClose
  state.named = options.name ~= nil
  state.name = options.name
  state.onAccept = options.onAccept
  state.title = options.title
  state.default = options.default
  state.picked = false

  if not window then
    build()
  end

  arrange()
  paintPreview()

  window:ClearAllPoints()

  if options.anchor then
    window:SetPoint("TOPLEFT", options.anchor, "TOPRIGHT", 8, 0)
  else
    window:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  end

  window:Open()
  applyView(1, nil)

  if state.named then
    nameBox.edit:SetFocus()
    nameBox.edit:HighlightText()
  end
end

function IconPicker.Close()
  if window and window:IsShown() then
    state.picked = true
    window:Close()
  end
end

function IconPicker.IsShown()
  return window ~= nil and window:IsShown()
end
