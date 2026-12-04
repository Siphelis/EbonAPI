local Actions = EbonAPI.Actions

local type, tostring = type, tostring

local integer = Actions.integer

Actions.define({
  name = "RequestCallboard", cs = "REQUEST_CALLBOARD_DATA", service = { "Callboard", "Request" },
})

Actions.define({
  name = "AcceptCallboardQuest", cs = "REQUEST_CALLBOARD_ACCEPT", service = { "Callboard", "Accept" },
  check = Actions.within(1, nil, "the quest id must be a positive integer"),
  body = function(questId) return tostring(questId) end,
})

Actions.define({
  name = "ClaimCallboardQuest", cs = "REQUEST_CALLBOARD_CLAIM", service = { "Callboard", "Claim" },
  check = Actions.within(0, nil, "the quest id must be an integer of 0 or more (0 or nil = every finished quest)", true),
  callArgs = function(questId) return questId or 0 end,
  body = function(questId) return tostring(questId or 0) end,
})

Actions.define({
  name = "ChooseCallboardStartZone", cs = "REQUEST_CALLBOARD_START_ZONE", service = { "Callboard", "ChooseStartZone" },
  check = Actions.within(1, 8, "the start zone must be an integer from 1 to 8"),
  body = function(zone) return tostring(zone) end,
})
