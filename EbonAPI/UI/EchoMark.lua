EbonAPI = EbonAPI or {}

local Skins = EbonAPI.Skins

local type, error, format, pairs = type, error, string.format, pairs
local floor, min, cos, sin, rad = math.floor, math.min, math.cos, math.sin, math.rad

local EchoMark = {}
EbonAPI.EchoMark = EchoMark

local DT_MAX = 0.05
local DIM = 0.55
local ROLES = { want = true, drop = true }

local turns = {}

function EchoMark.core(label, moves)
  local providers = {}
  local marks = setmetatable({}, { __mode = "k" })
  local live = {}
  local liveCount = 0
  local driver

  local function register(skinName, provider)
    if type(skinName) ~= "string" or skinName == "" then
      error("EbonAPI: " .. label .. ".register: skinName expects a non empty text", 2)
    end

    if type(provider) ~= "table" or type(provider.build) ~= "function" then
      error(format("EbonAPI: %s.register: %s: provider expects a table with a build function", label, skinName), 2)
    end

    providers[skinName] = provider
  end

  local function available()
    return providers[Skins.active()] ~= nil
  end

  local function tick(_, elapsed)
    local dt = min(elapsed, DT_MAX)

    for index = 1, liveCount do
      local mark = live[index]

      if mark.host:IsVisible() then
        mark.engine.step(dt)
      end
    end
  end

  local function relist()
    local count = 0

    for _, mark in pairs(marks) do
      if moves(mark) then
        count = count + 1
        live[count] = mark
      end
    end

    for index = count + 1, liveCount do
      live[index] = nil
    end

    liveCount = count

    if count > 0 then
      if not driver then
        driver = CreateFrame("Frame", nil, UIParent)
        driver:SetScript("OnUpdate", tick)
      end

      driver:Show()
    elseif driver then
      driver:Hide()
    end
  end

  return providers, marks, relist, register, available
end

local PROVIDERS, marks, relist

PROVIDERS, marks, relist, EchoMark.register, EchoMark.available = EchoMark.core("EchoMark", function(mark)
  return mark.role and mark.engine and mark.moving
end)

function EchoMark.turned(degrees)
  local key = floor((degrees or 0) + 0.5) % 360
  local hit = turns[key]

  if not hit then
    local c, s = cos(rad(key)), sin(rad(key))
    local function corner(x, y)
      return 0.5 + x * c - y * s, 0.5 + x * s + y * c
    end
    local ulx, uly = corner(-0.5, -0.5)
    local llx, lly = corner(-0.5, 0.5)
    local urx, ury = corner(0.5, -0.5)
    local lrx, lry = corner(0.5, 0.5)

    hit = { ulx, uly, llx, lly, urx, ury, lrx, lry }
    turns[key] = hit
  end

  return hit[1], hit[2], hit[3], hit[4], hit[5], hit[6], hit[7], hit[8]
end

local function animated()
  local parameters = EbonAPI.Parameters
  local read = parameters and parameters.huntAnimation

  if type(read) ~= "function" then
    return true
  end

  return read() ~= false
end

local function dim(mark, on)
  local icon = mark.icon

  if not icon then
    return
  end

  if on then
    mark.dimmed = true

    if icon.SetDesaturated then
      icon:SetDesaturated(true)
    end

    icon:SetVertexColor(DIM, DIM, DIM)
  elseif mark.dimmed then
    mark.dimmed = nil

    if icon.SetDesaturated then
      icon:SetDesaturated(false)
    end

    icon:SetVertexColor(1, 1, 1)
  end
end

function EchoMark.attach(button, anchor, size, icon)
  local mark = marks[button]

  if not mark then
    mark = { host = button }
    marks[button] = mark
  end

  mark.anchor = anchor or button
  mark.size = size or mark.size or 32
  mark.icon = icon

  return mark
end

function EchoMark.set(button, role)
  local mark = marks[button]

  if not mark then
    return false
  end

  if role ~= nil and not ROLES[role] then
    error(format("EbonAPI: EchoMark.set: role expects want, drop or nil, got %s", tostring(role)), 2)
  end

  if role == mark.role then
    if role == "drop" then
      dim(mark, true)
    end

    return true
  end

  if role and not mark.engine then
    local provider = PROVIDERS[Skins.active()]

    if not provider then
      return false
    end

    mark.engine = provider.build(mark)
  end

  mark.role = role
  dim(mark, role == "drop")

  if mark.engine then
    mark.moving = role ~= nil and animated()
    mark.engine.set(role)

    if role and not mark.moving then
      mark.engine.step(0)
    end
  end

  relist()

  return true
end

function EchoMark.role(button)
  local mark = marks[button]

  return mark and mark.role or nil
end

if type(EbonAPI.On) == "function" then
  EbonAPI:On("PARAMETER_CHANGED", function(_, name)
    if name ~= "huntAnimation" then
      return
    end

    local moving = animated()

    for _, mark in pairs(marks) do
      if mark.role and mark.engine then
        mark.moving = moving

        if not moving then
          mark.engine.step(0)
        end
      end
    end

    relist()
  end)
end
