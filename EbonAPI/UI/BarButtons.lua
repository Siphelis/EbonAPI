local EbonAPI = EbonAPI

local BarButtons = {}
EbonAPI.BarButtons = BarButtons

local ceil, floor, ipairs, min, type = math.ceil, math.floor, ipairs, math.min, type

local templateSize

local function dress(button, secure)
  local dragon = EbonAPI.Ebonhold.Frame("DragonUI")

  if not dragon or dragon.playerOff or type(dragon.SkinIconButton) ~= "function" then return end
  if type(dragon.IsModuleEnabled) == "function" and not dragon:IsModuleEnabled("buttons") then return end

  dragon.SkinIconButton(button, button.icon)

  if secure or type(dragon.DriveButtonRingFromChecked) ~= "function" then return end

  local ring, checked = button:GetHighlightTexture(), button:GetCheckedTexture()

  checked:SetTexture(ring:GetTexture())
  checked:SetTexCoord(ring:GetTexCoord())
  checked:SetAllPoints(button:GetNormalTexture())
  dragon.DriveButtonRingFromChecked(button)
end

function BarButtons.Create(name, parent, secure)
  local button = CreateFrame("CheckButton", name, parent,
    secure and "ActionButtonTemplate, SecureActionButtonTemplate" or "ActionButtonTemplate")

  templateSize = templateSize or button:GetWidth()
  button.icon = _G[name .. "Icon"]
  button.count = _G[name .. "Count"]
  button.keybind = _G[name .. "HotKey"]
  button.cooldown = _G[name .. "Cooldown"]
  dress(button, secure)

  return button
end

function BarButtons.Arrange(frame, buttons, columns, spacing)
  local size = ActionButton1 and ActionButton1:GetWidth() or 0

  if size <= 0 then size = templateSize end

  local step = size + spacing

  columns = min(columns, #buttons)
  frame:SetSize(columns * step - spacing, ceil(#buttons / columns) * step - spacing)

  for index, button in ipairs(buttons) do
    button:ClearAllPoints()
    button:SetSize(size, size)
    button:SetPoint("TOPLEFT", frame, "TOPLEFT", (index - 1) % columns * step, -floor((index - 1) / columns) * step)
  end

  return size
end
