EbonAPI = EbonAPI or {}

local Skins = EbonAPI.Skins

local min, max = math.min, math.max

local BuildMark = {}
EbonAPI.BuildMark = BuildMark

local SEL_UP, SEL_DOWN = 0.5, 0.18
local ACT_UP, ACT_DOWN = 0.4, 0.25

local PROVIDERS, marks, relist

PROVIDERS, marks, relist, BuildMark.register, BuildMark.available = EbonAPI.EchoMark.core("BuildMark", function(mark)
  return mark.engine and (mark.selected or mark.active)
end)

BuildMark.turned = EbonAPI.EchoMark.turned

function BuildMark.glide(sel, act, selTarget, actTarget, dt, rise)
  if dt <= 0 then
    return selTarget, actTarget
  end

  return sel + max(-dt / SEL_DOWN, min(dt / (rise or SEL_UP), selTarget - sel)),
    act + max(-dt / ACT_DOWN, min(dt / ACT_UP, actTarget - act))
end

function BuildMark.radius(size, r)
  return r * size / 40
end

function BuildMark.attach(button, anchor, size, ticks, quarters, rise)
  local mark = marks[button]

  if not mark then
    local level = button:GetFrameLevel()

    button:SetFrameLevel(level + 1)

    local under = CreateFrame("Frame", nil, button)

    under:SetFrameLevel(level)
    under:SetAllPoints(button)

    mark = { host = under, button = button, selected = false, active = false }
    marks[button] = mark

    button:HookScript("OnShow", EbonAPI.LivingPage.wake)
    button:HookScript("OnHide", EbonAPI.LivingPage.wake)
  end

  mark.anchor = anchor or button
  mark.size = size or mark.size or 32
  mark.ticks = ticks
  mark.quarters = quarters
  mark.rise = rise

  return mark
end

function BuildMark.set(button, selected, active)
  local mark = marks[button]

  if not mark then
    return false
  end

  selected = selected and true or false
  active = active and true or false

  if not mark.engine then
    local provider = PROVIDERS[Skins.active()]

    if not provider then
      return false
    end

    if not (selected or active) then
      return true
    end

    mark.engine = provider.build(mark)
  elseif selected == mark.selected and active == mark.active and not mark.quarters then
    return true
  end

  mark.selected = selected
  mark.active = active
  mark.engine.set(selected, active)
  relist(mark)
  EbonAPI.LivingPage.wake()

  return true
end

function BuildMark.fill(button, part)
  if marks[button] then marks[button].part = part end
end

function BuildMark.burst(button)
  local engine = marks[button] and marks[button].engine

  if engine and engine.burst then engine.burst() end
end

function BuildMark.lights(each)
  for button, mark in pairs(marks) do
    local engine = mark.engine

    if engine and engine.light and (mark.selected or mark.active) and button:IsVisible() then
      each(mark, engine.light())
    end
  end
end

function BuildMark.state(button)
  local mark = marks[button]

  if not mark then
    return false, false
  end

  return mark.selected, mark.active
end
