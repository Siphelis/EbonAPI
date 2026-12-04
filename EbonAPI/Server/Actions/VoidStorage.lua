local Actions = EbonAPI.Actions

local type = type
local tostring = tostring

local integer = Actions.integer

Actions.define({
  name = "SetVoidStorageTab", cs = "REQUEST_SET_USING_VOID_STORAGE",
  check = Actions.within(0, nil, "the tab index must be a non-negative integer (0 closes the storage)"),
  body = function(tabIndex)
    return tostring(tabIndex)
  end,
})

Actions.define({
  name = "RetrieveVoidItem", cs = "REQUEST_RETRIEVE_VOID_STORAGE_ITEM",
  check = Actions.within(1, nil, "the slot index must be a positive integer"),
  body = function(slotIndex)
    return tostring(slotIndex)
  end,
})

Actions.define({
  name = "RequestVoidTab", cs = "REQUEST_RETRIEVE_ITEMS_FROM_TAB",
  check = Actions.within(1, nil, "the tab index must be a positive integer"),
  body = function(tabIndex)
    return tostring(tabIndex)
  end,
})
