local Actions = EbonAPI.Actions

Actions.define({
  name = "PurchaseShopItem", cs = "REQUEST_SHOP_PURCHASE",
  check = Actions.within(1, nil, "the shop entry id must be a positive integer"),
  body = Actions.spellBody,
})

Actions.define({ name = "RequestShopDp", cs = "REQUEST_ACCOUNT_DP" })
