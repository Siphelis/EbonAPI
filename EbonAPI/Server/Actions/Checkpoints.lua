local Actions = EbonAPI.Actions

Actions.define({ name = "RequestCheckpoints", cs = "REQUEST_CHECKPOINTS_DATA", service = { "CheckpointService", "RequestCheckpoints" } })

Actions.define({
  name = "UseCheckpoint", cs = "REQUEST_USE_CHECKPOINT",
  service = { "CheckpointService", "UseCheckpoint" },
  check = Actions.within(1, nil, "the checkpoint id must be a positive integer"),
  body = Actions.spellBody,
})

Actions.define({ name = "CancelCheckpoint", cs = "REQUEST_CANCEL_CHECKPOINT" })
