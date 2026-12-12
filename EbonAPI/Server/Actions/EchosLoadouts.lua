local Actions = EbonAPI.Actions

local type, tostring, concat = type, tostring, table.concat
local gsub = string.gsub

local integer = Actions.integer

local sanitizeName = Actions.sanitize

local function classToken(class)
  local token = gsub(string.upper(tostring(class or "")), "[^A-Z]", "")

  if token == "" then
    local _, own = UnitClass("player")

    token = own or "UNKNOWN"
  end

  return token
end

local function slotCheck(minimum)
  return function(slot)
    if not integer(slot) or slot < minimum then
      return "the slot must be an integer of " .. minimum .. " or more"
    end
  end
end

Actions.define({
  name = "RequestEchoDiscovery", cs = "REQUEST_ECHO_DISCOVERY", service = { "PerkService", "RequestEchoDiscovery" },
})

Actions.define({
  name = "RequestSharedLoadouts", cs = "REQUEST_ECHO_LOADOUTS_SHARED",
  service = { "PerkService", "RequestSharedEchoLoadouts" },
  check = Actions.kind("string", "the class filter must be a string (a class token such as WARRIOR) or nil", true),
  body = function(class)
    return (gsub(string.upper(tostring(class or "")), "[^A-Z]", ""))
  end,
})

Actions.define({
  name = "PublishEchoLoadout", cs = "REQUEST_ECHO_LOADOUT_PUBLISH",
  service = { "PerkService", "PublishEchoLoadout" },
  check = function(name, class, echoes)
    if type(name) ~= "string" then
      return "the name must be a string"
    end

    if class ~= nil and type(class) ~= "string" then
      return "the class must be a string or nil"
    end

    return Actions.echoesCheck(echoes, true)
  end,
  callArgs = function(name, class, echoes)
    return { name = name, class = class, echoes = echoes }
  end,
  body = function(name, class, echoes)
    local parts = {}

    for index = 1, #echoes do
      local echo = echoes[index]

      parts[index] = echo.spellId .. "." .. (echo.quality or 0) .. "." .. (echo.stacks or 1)
        .. (echo.avoid and ".1" or "")
    end

    return sanitizeName(name) .. "|" .. classToken(class) .. "|" .. concat(parts, ",")
  end,
})

Actions.define({
  name = "UnpublishEchoLoadout", cs = "REQUEST_ECHO_LOADOUT_UNPUBLISH",
  service = { "PerkService", "UnpublishEchoLoadout" },
  check = function(name, class)
    if type(name) ~= "string" or name == "" then
      return "the name must be a non empty string"
    end

    if class ~= nil and type(class) ~= "string" then
      return "the class must be a string or nil"
    end
  end,
  callArgs = function(name, class)
    return { name = name, class = class }
  end,
  body = function(name, class)
    return sanitizeName(name) .. "|" .. classToken(class)
  end,
})

Actions.define({
  name = "RenamePerkLoadout", cs = "REQUEST_PERK_LOADOUT_RENAME",
  service = { "PerkService", "RenameServerBuildSlot" },
  check = function(slot, name)
    local bad = slotCheck(1)(slot)

    if bad then return bad end

    if type(name) ~= "string" or name == "" then
      return "the name must be a non empty string"
    end
  end,
  body = function(slot, name)
    return tostring(slot) .. "|" .. sanitizeName(name)
  end,
  why = Actions.busy,
})

Actions.define({
  name = "DeletePerkLoadout", cs = "REQUEST_PERK_LOADOUT_DELETE",
  service = { "PerkService", "DeleteServerBuildSlot" },
  check = slotCheck(1), body = Actions.spellBody, why = Actions.busy,
})

Actions.define({
  name = "ActivatePerkLoadout", cs = "REQUEST_PERK_LOADOUT_ACTIVATE",
  service = { "PerkService", "ActivateServerBuildSlot" },
  check = slotCheck(0), body = Actions.spellBody, why = Actions.busy,
})

Actions.define({
  name = "UnlockPerkLoadoutSlot", cs = "REQUEST_PERK_LOADOUT_UNLOCK",
  service = { "PerkService", "UnlockServerBuildSlot" },
  why = Actions.busy,
})

Actions.define({
  name = "SetHiddenVisuals", cs = "REQUEST_HIDDEN_VISUALS_SET",
  check = function(echoMode, classMode)
    if (echoMode ~= 0 and echoMode ~= 1 and echoMode ~= 2) or (classMode ~= 0 and classMode ~= 1 and classMode ~= 2) then
      return "each mode must be 0 (shown), 1 (hide others) or 2 (hide all)"
    end
  end,
  body = function(echoMode, classMode)
    return tostring((echoMode >= 1 and 1 or 0) + (echoMode == 2 and 2 or 0) + (classMode >= 1 and 4 or 0)
      + (classMode == 2 and 8 or 0))
  end,
})

Actions.define({
  name = "RequestPerkLoadouts", cs = "REQUEST_PERK_LOADOUTS", service = { "PerkService", "RequestServerBuildSlots" },
})
