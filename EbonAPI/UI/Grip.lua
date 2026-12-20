local EbonAPI = EbonAPI
local Bricks = EbonAPI.Bricks
local Kit = EbonAPI.Kit
local Lib = EbonAPI.Lib
local S = Bricks.value

local GetCursorPosition = GetCursorPosition
local abs, max = math.abs, math.max

local AXIS_START = 6

local function cursor(window)
  local x, y = GetCursorPosition()
  local scale = window:GetEffectiveScale()

  return x / scale, y / scale
end

local function pin(grip)
  local window = grip.window
  local left, right, top = window:GetLeft(), window:GetRight(), window:GetTop()
  local _, anchor = window:GetPoint(1)

  if window:GetNumPoints() ~= 1 or (anchor and anchor ~= UIParent) then
    grip.points = {}

    for index = 1, window:GetNumPoints() do
      grip.points[index] = { window:GetPoint(index) }
    end
  end

  window:ClearAllPoints()

  if grip.sideways then
    window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
  else
    window:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", right, top)
  end
end

local function unpin(grip)
  local points = grip.points

  if not points then
    return
  end

  grip.points = nil
  grip.window:ClearAllPoints()

  for index = 1, #points do
    grip.window:SetPoint(unpack(points[index]))
  end
end

local function pull(grip)
  local x, y = cursor(grip.window)

  if x == grip.x and y == grip.y then
    return
  end

  grip.x, grip.y = x, y

  local dx, dy = x - grip.fromX, grip.fromY - y

  if grip.sideways == nil then
    if max(abs(dx), abs(dy)) < AXIS_START then
      return
    end

    grip.sideways = abs(dx) >= abs(dy)
    pin(grip)
  end

  Lib.safeCall(grip.window.spec.onResize, grip.window, grip.sideways and dx or 0, grip.sideways and 0 or dy)
end

local function release(grip)
  grip:SetScript("OnUpdate", nil)

  if grip.sideways == nil then
    return
  end

  grip.sideways = nil
  unpin(grip)

  if grip.window.spec.onResized then
    Lib.safeCall(grip.window.spec.onResized, grip.window)
  end
end

local function press(grip, mouse)
  if mouse ~= "LeftButton" then
    return
  end

  Bricks.front(grip.window)
  grip.fromX, grip.fromY = cursor(grip.window)
  grip.x, grip.y = grip.fromX, grip.fromY
  grip:SetScript("OnUpdate", pull)
end

function Kit.grip(window)
  local grip = CreateFrame("Button", nil, window)
  local size = S("kit.grip.size")

  grip.window = window
  grip:SetWidth(size)
  grip:SetHeight(size)
  grip:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", 0, 0)
  grip:SetFrameLevel(window:GetFrameLevel() + S("kit.grip.level"))
  grip:SetNormalTexture(S("kit.grip.up"))
  grip:SetPushedTexture(S("kit.grip.down"))
  grip:SetHighlightTexture(S("kit.grip.up"), "ADD")
  Bricks.paint(grip:GetNormalTexture(), "SetVertexColor", S("kit.grip.color"))
  grip:SetScript("OnMouseDown", press)
  grip:SetScript("OnMouseUp", release)
  grip:SetScript("OnHide", release)

  return grip
end
