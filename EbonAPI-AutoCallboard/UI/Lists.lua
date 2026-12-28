local Core = AutoCallboardCore
local Skin = AutoCallboardSkin
local L = AutoCallboardLocale
local RT = AutoCallboardRuntime
local state = RT.state

local ipairs, format = ipairs, string.format

RT.noneSelectionEntry = { desiredQuests = {} }

local function refused(name, facts)
  Core.report(Core.problem(name, facts))
end

local function commit(profile, ok, err, entry, action)
  if err == "full" then
    refused("LIST.CONTAINER_FULL", { limit = Core.MAX_SAVED_SELECTIONS })
  elseif not ok then
    refused("LIST.SELECTION_CHANGE_REFUSED", { list = entry and entry.name or "?", reason = "not_found", action = action })
  else
    RT.SaveAccountProfile(profile)
    RT.RefreshBoardGraft()

    return true
  end
end

local function commitGroup(profile, ok, group, action)
  if not ok then
    refused("LIST.GROUP_CHANGE_REFUSED", { group = group and group.name or "?", reason = "not_found", action = action })
    return
  end

  RT.SaveAccountProfile(profile)
  RT.RefreshBoardGraft()
end

local function askName(title, value, accept)
  Skin.Dialog({
    title = title,
    body = "",
    editBox = { default = value, maxLetters = Core.MAX_SELECTION_NAME_LENGTH },
    acceptText = L.BUTTON_ACCEPT,
    cancelText = L.BUTTON_CANCEL,
    onAccept = accept,
  })
end

local function confirmDelete(title, body, accept)
  Skin.Dialog({ title = title, body = body, acceptText = L.BUTTON_DELETE, cancelText = L.BUTTON_CANCEL, onAccept = accept })
end

function RT.LoadSelectionPreset(entry)
  local character, active = RT.EnsureCharacterState(), RT.ActiveSelection()

  RT.KeepFills()

  if entry.id and not active then
    character.loose = Core.copyDesiredMap(state.desiredQuests)
  end

  if entry.id or active then
    RT.SetDesiredQuests(entry.id and entry.desiredQuests or character.loose)
  end

  RT.SetActiveSelectionId(entry.id)
  RT.ApplyFills()
  RT.ApplyListDifficulty(entry.difficulty, "collection")
  RT.RefreshZoneTarget("collection")
  RT.EvaluateBoard("list")
  RT.RefreshBoardGraft()
end

function RT.LoadCollection(id)
  local entry = id and Core.findSelection(RT.GetAccountProfile(), id) or RT.noneSelectionEntry

  if entry.id ~= RT.GetActiveSelectionId() then
    RT.LoadSelectionPreset(entry)
  end
end

function RT.CreateCollection(name)
  RT.KeepFills()

  local profile, entry, err = Core.createSelection(RT.GetAccountProfile(), state.desiredQuests, name, nil, RT.Plan())

  if not commit(profile, entry, err, entry, "create") then
    return
  end

  RT.SetActiveSelectionId(entry.id)
  RT.ForgetLoose()
end

function RT.RenameCollection(entry, name)
  if Core.trim(name) ~= "" and name ~= entry.name then
    local profile, ok = Core.renameSelection(RT.GetAccountProfile(), entry.id, name)

    commit(profile, ok, nil, entry, "rename")
  end
end

function RT.RestoreSelection(entry, before)
  local profile, ok = Core.restoreSelection(RT.GetAccountProfile(), entry.id, before)

  if commit(profile, ok, nil, entry, "restore") then
    local fresh = Core.findSelection(profile, entry.id)

    RT.SetDesiredQuests(fresh.desiredQuests)
    RT.ApplyFills()
    RT.EvaluateBoard("list")
  end
end

function RT.RequestDeleteSelection(entry)
  confirmDelete(entry.name, format(L.LISTS_DELETE_CONFIRM_TEXT, entry.name), function()
    if RT.GetActiveSelectionId() == entry.id then
      RT.LoadCollection(nil)
    end

    local profile, ok = Core.deleteSelection(RT.GetAccountProfile(), entry.id)

    commit(profile, ok, nil, entry, "delete")
  end)
end

function RT.SetQuestsInSelection(entry, keys, wanted)
  local profile, ok = Core.setQuestsInSelection(RT.GetAccountProfile(), entry.id, keys, wanted)

  if commit(profile, ok, nil, entry, "setquest") and RT.GetActiveSelectionId() == entry.id then
    RT.SetWantedKeys(keys, wanted)
  end
end

function RT.MoveSelection(entry, groupId)
  local profile, ok, err = Core.setSelectionGroup(RT.GetAccountProfile(), entry.id, groupId)

  commit(profile, ok, err, entry, "move")
end

function RT.SelectionBeside(entry, step)
  local entries = Core.selectionsInContainer(RT.GetAccountProfile(), entry.groupId)

  for index, each in ipairs(entries) do
    if each.id == entry.id then
      return entries[index + step], entries[index + (step > 0 and 2 or -1)]
    end
  end
end

function RT.MoveSelectionBy(entry, step)
  local beside, before = RT.SelectionBeside(entry, step)

  if beside then
    local profile, ok, err = Core.moveSelectionTo(RT.GetAccountProfile(), entry.id, entry.groupId, before and before.id)

    commit(profile, ok, err, entry, "move")
  end
end

function RT.RequestCreateGroup(entry)
  if Core.groupsFull(RT.GetAccountProfile()) then
    refused("LIST.GROUPS_FULL", { limit = Core.MAX_GROUPS })
    return
  end

  askName(L.LISTS_NEW_GROUP_TITLE, Core.peekNextGroupName(RT.GetAccountProfile()), function(name)
    local profile, group = Core.createGroup(RT.GetAccountProfile(), name)

    commitGroup(profile, group, group, "create")

    if group then
      RT.MoveSelection(entry, group.id)
    end
  end)
end

function RT.RequestRenameGroup(group)
  askName(format(L.LISTS_RENAME_GROUP_TITLE, group.name), group.name, function(name)
    local profile, ok = Core.renameGroup(RT.GetAccountProfile(), group.id, name)

    commitGroup(profile, ok, group, "rename")
  end)
end

function RT.RequestDeleteGroup(group)
  confirmDelete(L.LISTS_DELETE_GROUP_TITLE, format(L.LISTS_DELETE_GROUP_KEEPS, group.name), function()
    local profile, ok = RT.GetAccountProfile(), nil

    for _, entry in ipairs(Core.selectionsInContainer(profile, group.id)) do
      profile, ok = Core.setSelectionGroup(profile, entry.id, nil)

      if not ok then
        refused("LIST.CONTAINER_FULL", { limit = Core.MAX_SAVED_SELECTIONS })
        return
      end
    end

    profile, ok = Core.deleteGroup(profile, group.id)
    commitGroup(profile, ok, group, "delete")
  end)
end
