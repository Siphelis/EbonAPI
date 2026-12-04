local Actions = EbonAPI.Actions

local type = type

Actions.define({ name = "RequestXpAuraState", cs = "REQUEST_XP_AURA_BONUS_STATE" })

Actions.define({
  name = "SetXpAuraBonus", cs = "REQUEST_XP_AURA_BONUS_SET",
  check = Actions.kind("boolean", "enabled must be a boolean"),
  body = function(enabled)
    return enabled and "0" or "1"
  end,
})
