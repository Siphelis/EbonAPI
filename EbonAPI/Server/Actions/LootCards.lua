local Actions = EbonAPI.Actions

local type = type

local function rank(value)
  return type(value) == "number" and value == value and value % 1 == 0 and value >= 0 and value <= 2
end

Actions.define({
  name = "PickLootCard", cs = "REQUEST_LOOT_CARDS_PICK",
  check = function(index)
    if not rank(index) then
      return "the card rank must be an integer from 0 to 2"
    end
  end,
  body = function(index)
    return tostring(index)
  end,
})

Actions.define({
  name = "RequestLootCardsOffer", cs = "REQUEST_LOOT_CARDS_OFFER",
})

Actions.define({
  name = "SetLootCardsMode", cs = "REQUEST_LOOT_CARDS_MODE",
  check = function(mode)
    if not rank(mode) then
      return "the mode must be an integer from 0 to 2"
    end
  end,
  body = function(mode)
    return tostring(mode)
  end,
})
