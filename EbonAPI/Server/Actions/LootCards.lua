local Actions = EbonAPI.Actions

Actions.define({
  name = "PickLootCard", cs = "REQUEST_LOOT_CARDS_PICK",
  check = Actions.within(0, 2, "the card rank must be an integer from 0 to 2"),
  body = Actions.spellBody,
})

Actions.define({ name = "RequestLootCardsOffer", cs = "REQUEST_LOOT_CARDS_OFFER" })

Actions.define({
  name = "SetLootCardsMode", cs = "REQUEST_LOOT_CARDS_MODE",
  check = Actions.within(0, 2, "the mode must be an integer from 0 to 2"),
  body = Actions.spellBody,
})
