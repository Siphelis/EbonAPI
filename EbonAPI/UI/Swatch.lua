local Kit = EbonAPI.Kit
local Bricks = EbonAPI.Bricks
local S = EbonAPI.Skins.value

local type = type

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

Kit.addKind("swatch", newSwatch)
