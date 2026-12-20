local Kit = EbonAPI.Kit
local Bricks = EbonAPI.Bricks
local Palette = EbonAPI.Palette
local S = EbonAPI.Skins.value

local EMPTY_TEXTURE = "Interface\\PaperDoll\\UI-Backpack-EmptySlot"
local BANG_TEXTURE = "Interface\\ContainerFrame\\UI-Icon-QuestBang"
local QUEST_R, QUEST_G, QUEST_B = 1, 0.82, 0
local DIM_ALPHA = 0.4
local GHOST_ALPHA = 0.35
local BANG = 14

local type, pairs = type, pairs

local instances = setmetatable({}, { __mode = "k" })
local bagParents = setmetatable({}, { __mode = "k" })
local counter = 0

local function bagParent(owner, parent, bag)
  local list = bagParents[owner]

  if not list then
    list = {}
    bagParents[owner] = list
  end

  local frame = list[bag]

  if not frame then
    frame = CreateFrame("Frame", nil, parent)
    frame:SetID(bag)
    list[bag] = frame
  end

  return frame
end

local function outline(frame)
  frame:SetBackdrop({ edgeFile = Bricks.media("solid"), edgeSize = S("border.size") })
end

local function border(self)
  local edge = self.qualityEdge

  Palette.paint(self, "SetBackdropBorderColor", S("kit.icon.border"))

  if edge then
    local alpha = self.borderAlpha or 1

    if self.preview ~= nil then
      edge:Hide()
    elseif self.quest then
      edge:SetBackdropBorderColor(QUEST_R, QUEST_G, QUEST_B, alpha)
      edge:Show()
    elseif self.quality then
      local r, g, b = GetItemQualityColor(self.quality)
      edge:SetBackdropBorderColor(r, g, b, alpha)
      edge:Show()
    else
      edge:Hide()
    end
  end
end

local function ensureEdge(self)
  if not self.qualityEdge then
    self.qualityEdge = CreateFrame("Frame", nil, self)
    self.qualityEdge:SetAllPoints(self)
    outline(self.qualityEdge)
  end
end

local function shade(self)
  self.icon:SetDesaturated((self.locked or self.dim or self.moving) and true or false)
  self:SetAlpha(self.dim and DIM_ALPHA or 1)
end

local ZONE_SIDES = { "top", "bottom", "left", "right" }

local function zoneTint(self)
  local tint = self.zoneTint

  if not tint then return end

  if self.zoneR and (self.zoneOnFilled or not self.filled) and not self.zonePlain then
    tint:SetTexture(self.zoneR, self.zoneG, self.zoneB, S("kit.slot.zone.tint"))
    tint:Show()
  else
    tint:Hide()
  end
end

local function previewShow(self)
  local preview = self.preview
  local layer = self.previewTexture

  if layer then
    if preview then
      layer:SetTexture(preview)
      layer:SetVertexColor(1, 1, 1)
      layer:Show()
    elseif preview == false and self.previewEmpty then
      layer:SetTexture(EMPTY_TEXTURE)
      layer:SetVertexColor(self.slotR or 1, self.slotG or 1, self.slotB or 1)
      layer:Show()
    else
      layer:Hide()
    end
  end

  local alpha = preview == nil and 1 or 0

  self.icon:SetAlpha(alpha)
  self.count:SetAlpha(alpha)
end

local function ghostShow(self)
  local ghost = self.ghostTexture

  if not ghost then return end

  if self.ghost and (not self.filled or self.preview == false) then
    ghost:Show()
  else
    ghost:Hide()
  end
end

local function zoneEdges(self)
  local edges = self.zoneEdges

  if not edges then
    edges = {}
    self.zoneEdges = edges
  end

  local pad = self.zonePad or 0
  local thick = S("kit.slot.zone.edge")

  for _, side in pairs(ZONE_SIDES) do
    local line = edges[side]

    if self.zoneR and self.zoneSides and self.zoneSides[side] then
      if not line then
        line = self:CreateTexture(nil, "OVERLAY")
        edges[side] = line
      end

      line:ClearAllPoints()

      if side == "top" then
        line:SetPoint("BOTTOMLEFT", self, "TOPLEFT", -pad, pad)
        line:SetPoint("BOTTOMRIGHT", self, "TOPRIGHT", pad, pad)
        line:SetHeight(thick)
      elseif side == "bottom" then
        line:SetPoint("TOPLEFT", self, "BOTTOMLEFT", -pad, -pad)
        line:SetPoint("TOPRIGHT", self, "BOTTOMRIGHT", pad, -pad)
        line:SetHeight(thick)
      elseif side == "left" then
        line:SetPoint("TOPRIGHT", self, "TOPLEFT", -pad, pad)
        line:SetPoint("BOTTOMRIGHT", self, "BOTTOMLEFT", -pad, -pad)
        line:SetWidth(thick)
      else
        line:SetPoint("TOPLEFT", self, "TOPRIGHT", pad, pad)
        line:SetPoint("BOTTOMLEFT", self, "BOTTOMRIGHT", pad, -pad)
        line:SetWidth(thick)
      end

      line:SetTexture(self.zoneR, self.zoneG, self.zoneB, 1)
      line:Show()
    elseif line then
      line:Hide()
    end
  end
end

local function tipKey(self)
  if self.mode == "guild" then
    if not self.slot then return nil end

    return self.bag .. "|" .. self.slot .. "|" .. tostring(self.link) .. "|" .. tostring(self.stack)
  end

  return self.link
end

local function tipFill(self, tooltip)
  if self.mode == "guild" then
    tooltip:SetGuildBankItem(self.bag, self.slot)
  else
    tooltip:SetHyperlink(self.link)
  end
end

local TIP = { key = tipKey, fill = tipFill, anchor = "ANCHOR_RIGHT" }

local function guildClick(self, mouse)
  if not self.slot then return end

  if self.link and HandleModifiedItemClick(self.link) then return end

  if IsModifiedClick("SPLITSTACK") then
    if not CursorHasItem() and not self.locked and self.stack and self.stack > 1 then
      OpenStackSplitFrame(self.stack, self, "BOTTOMRIGHT", "TOPRIGHT")
    end

    return
  end

  if mouse == "RightButton" then
    AutoStoreGuildBankItem(self.bag, self.slot)
  else
    PickupGuildBankItem(self.bag, self.slot)
  end
end

local function newItemSlot(owner, parent, spec)
  local mode = spec.mode or "container"
  local size = spec.size or S("kit.icon.size")
  local inset = S("kit.icon.inset")
  local template

  local function overlay(self)
    local layer = self:CreateTexture(nil, "OVERLAY")
    layer:SetPoint("TOPLEFT", self, "TOPLEFT", inset, -inset)
    layer:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -inset, inset)
    Kit.trim(layer)
    return layer
  end

  counter = counter + 1

  local name = "EbonAPIItemSlot" .. counter
  local button
  local icon

  if mode == "container" then
    template = spec.bag == -1 and "BankItemButtonGenericTemplate" or "ContainerFrameItemButtonTemplate"
    button = CreateFrame("Button", name, bagParent(owner, parent, spec.bag or 0), template)
    icon = _G[name .. "IconTexture"]

    local normal = button:GetNormalTexture()
    local highlight = button:GetHighlightTexture()

    if normal then
      normal:SetTexture(nil)
      normal:Hide()
    end

    if highlight then
      highlight:SetTexture(nil)
    end

    for _, suffix in pairs({ "Count", "Cooldown", "Stock", "Border" }) do
      local extra = _G[name .. suffix]

      if extra then
        extra:Hide()
      end
    end
  else
    button = CreateFrame("Button", name, parent)
    icon = button:CreateTexture(nil, "ARTWORK")
    button:RegisterForClicks("AnyUp")
    button:RegisterForDrag("LeftButton")
    EbonAPI.Tip.bind(button, TIP)
  end

  button.mode = mode
  button.icon = icon
  button:SetWidth(size)
  button:SetHeight(size)
  Bricks.frame(button, "small", S("kit.icon.color"), S("kit.icon.border"))
  icon:ClearAllPoints()
  icon:SetPoint("TOPLEFT", button, "TOPLEFT", inset, -inset)
  icon:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -inset, inset)
  Kit.trim(icon)

  button.cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
  button.cooldown:SetAllPoints(icon)
  button.cooldown:Hide()
  button.count = Bricks.text(button, "small", "text")
  button.count:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -inset, inset)

  instances[button] = true

  button:HookScript("OnEnter", Kit.glow.on)
  button:HookScript("OnLeave", Kit.glow.off)

  if mode == "guild" then
    button:SetScript("OnClick", guildClick)
    button:SetScript("OnDragStart", function(self)
      if self.slot then PickupGuildBankItem(self.bag, self.slot) end
    end)
    button:SetScript("OnReceiveDrag", function(self)
      if self.slot then PickupGuildBankItem(self.bag, self.slot) end
    end)

    function button:SplitStack(amount)
      SplitGuildBankItem(self.bag, self.slot, amount)
    end
  end

  function button:SetSlot(bag, slot)
    self.bag = bag
    self.slot = slot
    EbonAPI.Tip.refresh(self)

    if self.mode == "container" then
      self:SetParent(bagParent(owner, parent, bag))
      self:SetID(slot)
    end

    return self
  end

  function button:SetItem(texture, count, locked, quality, link)
    self.link = link
    self.stack = count
    self.locked = locked and true or false
    self.quality = type(quality) == "number" and quality >= 0 and quality or nil
    self.icon:SetTexture(texture)
    self:SetUnusable(false)
    self.icon:Show()
    self.count:SetText(type(count) == "number" and count > 1 and count or "")
    self.filled = true
    self.preview = nil
    previewShow(self)
    ghostShow(self)

    if self.quality then
      ensureEdge(self)
    end

    zoneTint(self)
    shade(self)
    border(self)

    return self
  end

  function button:SetLock(texture, r, g, b, a)
    if not texture then
      if self.lockMark then
        self.lockMark:Hide()
      end

      return self
    end

    if not self.lockMark then
      local holder = CreateFrame("Frame", nil, self)
      holder:SetAllPoints(self)
      holder:SetFrameLevel(self:GetFrameLevel() + 2)
      self.lockMark = holder:CreateTexture(nil, "OVERLAY")
      self.lockMark:SetWidth(12)
      self.lockMark:SetHeight(12)
      self.lockMark:SetPoint("TOPRIGHT", holder, "TOPRIGHT", -1, -1)
    end

    self.lockMark:SetTexture(texture)
    self.lockMark:SetVertexColor(r or 1, g or 1, b or 1, a or 1)
    self.lockMark:Show()

    return self
  end

  function button:SetUnusable(flag)
    self.unusable = flag and true or nil

    if flag then
      self.icon:SetVertexColor(0.9, 0, 0)
    else
      self.icon:SetVertexColor(1, 1, 1)
    end

    return self
  end

  function button:SetSearchMatch(match)
    self.dim = match == false
    shade(self)

    return self
  end

  function button:SetMoving(flag)
    flag = flag and true or false

    if self.moving ~= flag then
      self.moving = flag
      shade(self)
    end

    return self
  end

  function button:SetPreview(value, showTexture)
    if value == nil and self.preview == nil then return self end

    self.previewEmpty = value == false and showTexture and true or nil

    if (value or self.previewEmpty) and not self.previewTexture then
      self.previewTexture = overlay(self)
    end

    self.preview = value
    previewShow(self)
    ghostShow(self)
    border(self)

    return self
  end

  function button:SetQuest(isQuest, starter)
    self.quest = isQuest and true or false

    if self.quest then
      ensureEdge(self)
    end

    if starter then
      if not self.bang then
        self.bang = self:CreateTexture(nil, "OVERLAY")
        self.bang:SetWidth(BANG)
        self.bang:SetHeight(BANG)
        self.bang:SetTexture(BANG_TEXTURE)
        self.bang:SetPoint("TOPLEFT", self.icon, "TOPLEFT", 0, 0)
      end

      self.bang:Show()
    elseif self.bang then
      self.bang:Hide()
    end

    border(self)

    return self
  end

  function button:SetEmpty(showTexture)
    self.link = nil
    self.stack = nil
    self.locked = false
    self.quality = nil
    self.quest = false
    self.moving = false
    self:SetUnusable(false)
    self.count:SetText("")
    self.cooldown:Hide()
    self.filled = false
    self.preview = nil
    previewShow(self)
    zoneTint(self)
    ghostShow(self)
    EbonAPI.Tip.refresh(self)

    if self.bang then
      self.bang:Hide()
    end

    if showTexture then
      self.icon:SetTexture(EMPTY_TEXTURE)
      self.icon:SetVertexColor(self.slotR or 1, self.slotG or 1, self.slotB or 1)
      self.icon:Show()
    else
      self.icon:SetTexture(nil)
      self.icon:Hide()
    end

    shade(self)
    border(self)

    return self
  end

  function button:SetBorderAlpha(a)
    self.borderAlpha = a
    border(self)

    return self
  end

  function button:SetSlotColor(r, g, b)
    self.slotR, self.slotG, self.slotB = r, g, b

    if not self.link and self.icon:IsShown() then
      self.icon:SetVertexColor(r or 1, g or 1, b or 1)
    end

    return self
  end

  function button:SetGhost(texture)
    self.ghost = texture

    if texture and not self.ghostTexture then
      self.ghostTexture = overlay(self)
      self.ghostTexture:SetDrawLayer("OVERLAY", 1)
      self.ghostTexture:SetAlpha(GHOST_ALPHA)
    end

    if self.ghostTexture then
      self.ghostTexture:SetTexture(texture)
    end

    ghostShow(self)

    return self
  end

  function button:SetZone(r, g, b, sides, pad, plain, onFilled)
    self.zoneOnFilled = onFilled
    if r == nil then
      self.zoneR, self.zoneG, self.zoneB = nil, nil, nil
      self.zoneSides = nil
      self.zonePad = 0
      self.zonePlain = nil
    else
      self.zoneR, self.zoneG, self.zoneB = r, g, b
      self.zoneSides = sides
      self.zonePad = pad or 0
      self.zonePlain = plain

      if not self.zoneTint then
        self.zoneTint = self:CreateTexture(nil, "OVERLAY")
        self.zoneTint:SetAllPoints(self)
      end
    end

    zoneTint(self)
    zoneEdges(self)

    return self
  end

  function button:UpdateCooldown()
    if self.mode ~= "guild" and self.slot and self.link then
      local start, duration, enable = GetContainerItemCooldown(self.bag, self.slot)

      if start and duration and duration > 0 and enable == 1 then
        self.cooldown:SetCooldown(start, duration)
        self.cooldown:Show()
        return self
      end
    end

    self.cooldown:Hide()

    return self
  end

  function button:kitRefresh()
    border(self)
  end

  return button
end

Kit.addKind("itemSlot", newItemSlot)

if type(hooksecurefunc) == "function" then
  hooksecurefunc(EbonAPI.Bricks, "apply", function()
    for button in pairs(instances) do
      Bricks.font(button.count, "small")
      Kit.trim(button.icon)

      if button.qualityEdge then
        outline(button.qualityEdge)
      end

      border(button)
    end
  end)
end
