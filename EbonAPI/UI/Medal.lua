local EbonAPI = EbonAPI
local Kit = EbonAPI.Kit
local Lib = EbonAPI.Lib
local S = EbonAPI.Bricks.value

local min = math.min

local function fit(self)
  local side = min(self:GetWidth(), self:GetHeight())

  if self.medal and side > 0 then
    self.medal:SetScale(side / EbonAPI.BagPieces.PITCH)
  end
end

local function build(_, parent, spec)
  local button = CreateFrame("Button", nil, parent)
  local medal = EbonAPI.BagPieces.Medal(button)
  local size = spec.size or S("kit.icon.size")

  button.medal = medal
  button:RegisterForClicks("AnyUp")
  button:SetScript("OnSizeChanged", fit)
  button:SetScript("OnClick", Kit.click)

  if medal then
    medal:EnableMouse(false)
    medal:SetPoint("CENTER", button, "CENTER", 0, 0)
    button:SetScript("OnEnter", function() medal:LockHighlight() end)
    button:SetScript("OnLeave", function() medal:UnlockHighlight() end)
    button:SetScript("OnMouseDown", function() medal:Press(true) end)
    button:SetScript("OnMouseUp", function() medal:Press(false) end)
  end

  button:SetWidth(size)
  button:SetHeight(size)
  fit(button)

  function button:kitRefresh()
    if self.medal then
      self.medal:Dress(Lib.icon(Kit.evaluate(self, self.spec.icon)), Kit.evaluate(self, self.spec.count), Kit.evaluate(self, self.spec.checked))
    end
  end

  return button
end

Kit.addKind("medal", build)
