local Actions = EbonAPI.Actions

Actions.define({
  name = "UnlearnEcho", cs = "REQUEST_UNLEARN_SPELL_ECHOES", service = { "SpellUnlearnService", "RequestUnlearn" },
  check = Actions.within(1, nil, "the spell id must be a positive integer"),
  body = Actions.spellBody,
})
