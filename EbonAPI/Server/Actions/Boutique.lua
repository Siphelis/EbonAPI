local Actions = EbonAPI.Actions

local type, tostring = type, tostring

Actions.define({
  name = "PurchaseShopItem", cs = "REQUEST_SHOP_PURCHASE",
  check = Actions.within(1, nil, "the shop entry id must be a positive integer"),
  body = function(itemId)
    return tostring(itemId)
  end,
})

Actions.define({ name = "RequestShopDp", cs = "REQUEST_ACCOUNT_DP" })
