EbonAPI = EbonAPI or {}
EbonAPI.EchoSwirl = {}

local EchoSwirl = EbonAPI.EchoSwirl

local TEXTURE = "Interface\\Cooldown\\star4"
local SCALE = 1.7 / 1.2
local ALPHA = 0.6
local TURN = 8

function EchoSwirl.new(button, anchor, base)
  local swirl = button:CreateTexture(nil, "BACKGROUND", nil, 2)
  swirl:SetTexture(TEXTURE)
  swirl:SetBlendMode("ADD")
  swirl:SetWidth(base * SCALE)
  swirl:SetHeight(base * SCALE)
  swirl:SetPoint("CENTER", anchor, "CENTER", 0, 0)
  local group = swirl:CreateAnimationGroup()
  local turn = group:CreateAnimation("Rotation")
  group:SetLooping("REPEAT")
  turn:SetDuration(TURN)
  turn:SetDegrees(360)
  turn:SetOrigin("CENTER", 0, 0)
  group:Play()
  return swirl
end

function EchoSwirl.show(swirl, quality)
  swirl:SetVertexColor(quality.r, quality.g, quality.b, ALPHA)
  swirl:Show()
end
