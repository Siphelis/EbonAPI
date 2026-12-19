local Kit = EbonAPI.Kit
local Bricks = EbonAPI.Bricks
local S = EbonAPI.Skins.value

local type = type
local tostring = tostring
local error = error
local format = string.format

local function newSwatch(_, parent, spec)
  local frame = CreateFrame("Frame", nil, parent)
  local fill = frame:CreateTexture(nil, "ARTWORK")

  fill:SetTexture(Bricks.media("solid"))
  fill:SetAllPoints(frame)
  frame.fill = fill

  function frame:SetColor(r, g, b)
    self.fill:SetVertexColor(r or 0, g or 0, b or 0, 1)

    return self
  end

  function frame:kitRefresh()
    local size = self.spec.size or S("kit.swatch.size")
    local color = self.spec.color

    self:SetWidth(size)
    self:SetHeight(size)

    if type(color) == "function" then
      self:SetColor(color())
    elseif type(color) == "table" then
      self:SetColor(color[1], color[2], color[3])
    end
  end

  return frame
end

local function checkSwatch(owner, spec, level)
  local color = spec.color

  if color == nil or type(color) == "function" then
    return
  end

  if type(color) == "table" then
    local ok = true

    for i = 1, 3 do
      local value = color[i]

      if type(value) ~= "number" or value < 0 or value > 1 then
        ok = false
      end
    end

    if ok then
      return
    end
  end

  error(format("EbonAPI: %s: swatch color expects a function returning r, g, b or { r, g, b } from 0 to 1, got %s", owner,
    type(color) == "table" and "a table" or tostring(color)), level + 1)
end

Kit.addKind("swatch", newSwatch, checkSwatch, true)
