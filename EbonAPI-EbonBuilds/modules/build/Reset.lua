EbonBuilds.Reset = EbonBuilds.Reset or {}
local Reset = EbonBuilds.Reset

function Reset.Plan()
  local owned = EbonAPI.State.GetOwned()
  local orbs = EbonAPI.State.GetOrbs()
  if owned == nil or orbs == nil then return nil end

  local locked = {}
  local lockedState = EbonAPI.State.GetLocked()
  for _, p in ipairs(lockedState and lockedState.perks or {}) do locked[p.spellId] = true end

  local forget, seen, kept, keep = {}, {}, 0, {}
  for _, p in ipairs(owned.perks or {}) do
    local id = p.spellId
    if id and not locked[id] and not seen[id] then
      seen[id] = true
      if EbonBuilds.Reroll.Kept(id) then
        kept = kept + 1
        keep[#keep + 1] = id
      else
        forget[#forget + 1] = id
      end
    end
  end

  local charges = orbs.charges or 0
  return {
    forget = forget,
    kept = kept,
    keep = keep,
    cost = #forget,
    orbs = charges,
    enough = charges >= #forget,
  }
end

function Reset.Run()
  local plan = Reset.Plan()
  if not plan then return false, "UNKNOWN" end
  if plan.cost == 0 then return false, "EMPTY" end
  if not plan.enough then return false, "SHORT_ORBS" end
  local result = EbonAPI.Actions.SpendOrbs(plan.forget)
  local api = EbonBuilds.api
  if result and result.sent == true and api then
    local armed = false
    local function onOrbs()
      if not armed then return end
      api:Off("SERVER_ORBS", onOrbs)
      api:After("reset-granted", 1, EbonAPI.Actions.RequestGrantedEchoes)
    end
    api:On("SERVER_ORBS", onOrbs)
    armed = true
  end
  EbonAPI.Actions.RequestOrbCharges()
  if result and result.sent == true then return true, plan end
  return false, "NOT_SENT"
end
