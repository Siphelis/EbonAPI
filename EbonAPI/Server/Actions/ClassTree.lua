local Actions = EbonAPI.Actions

local type, tostring = type, tostring

Actions.define({
  name = "RequestClassTree", cs = "REQUEST_CLASS_TREE_DATA", service = { "ClassTree", "Request" },
})

Actions.define({
  name = "BuyClassNode", cs = "REQUEST_CLASS_NODE_BUY",
  check = Actions.within(1, nil, "the node id must be a positive integer"),
  body = function(nodeId) return tostring(nodeId) end,
})
