local _, ns = ...
local T, L = ns.T, ns.L

local Goal = {}
ns.Goal = Goal

local STOPPED, RUNNING = "Interface\\AddOns\\EbonAPI-EbonSpecs\\Media\\Auto", "Interface\\AddOns\\EbonAPI-EbonSpecs\\Media\\AutoOn"
local SOON, SETTLE = 0.5, 5
local settled, tried = 0

function Goal.Kept(spec)
  return ns.db.char.goals[spec or 0]
end

function Goal.Get(spec)
  local kept = Goal.Kept(spec)
  return kept and T.Decode(kept.tree)
end

local function place()
  local spec = T.ActiveSpec()
  local goal, learned, points = Goal.Get(spec), T.Learned(), T.Points()
  if not (ns.db.char.auto and goal) or points == T.Sum(learned) or InCombatLockdown() or T.Editing() then return end
  local state = (spec or 0) .. ":" .. T.Encode(learned) .. ":" .. points
  local ranks = ns.Rules.Grow(goal, learned, Goal.Kept(spec).role)
  if state == tried or ns.Rules.Diff(ranks) == 0 then return end
  tried = state
  T.Learn(ranks)
end

local function soon()
  if ns.db.char.auto then ns.api:After("EbonSpecs.auto", math.max(SOON, settled - GetTime()), place) end
end

function Goal.Set(ranks, role)
  ns.db.char.goals[T.ActiveSpec() or 0] = ranks and { tree = T.Encode(ranks), role = role } or nil
  tried = nil
  T.Refresh()
end

function Goal.Refresh()
  T.ShowTarget(Goal.Get(T.ShownSpec()))
  soon()
end

local TIP = {
  anchor = "ANCHOR_TOP",
  key = function() return ns.db.char.auto and "on" or "off" end,
  fill = function(_, tip)
    local on = ns.db.char.auto
    tip:SetText(L.ES_AUTO, 1, 1, 1)
    if on then tip:AddLine(L.ES_AUTO_ON, unpack(ns.GREEN)) end
    tip:AddLine(on and L.ES_AUTO_STOP or L.ES_AUTO_START, 0.8, 0.8, 0.8, true)
  end,
}

function Goal.Button(parent)
  local button = T.IconButton(parent, ns.db.char.auto and RUNNING or STOPPED, function(self)
    local on = not ns.db.char.auto
    ns.db.char.auto, tried = on, nil
    self.mark:SetTexture(on and RUNNING or STOPPED)
    EbonAPI.Tip.refresh(self)
    if on and not InCombatLockdown() then T.Commit() end
    soon()
  end)
  return EbonAPI.Tip.bind(button, TIP)
end

function Goal.Watch()
  T.OnSpec(function()
    settled = GetTime() + SETTLE
    soon()
  end)
  T.Window():HookScript("OnHide", soon)
  ns.api:OnEvent("PLAYER_REGEN_ENABLED", soon)
  soon()
end
