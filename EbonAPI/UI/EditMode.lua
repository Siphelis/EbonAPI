local EbonAPI = EbonAPI

local EditMode = {}
EbonAPI.EditMode = EditMode

local Kit = EbonAPI.Kit
local Lib = EbonAPI.Lib
local Windows = EbonAPI.Windows

local floor, max, min, ipairs, pairs, type = math.floor, math.max, math.min, ipairs, pairs, type

local OWNER = EbonAPI.name

local entries = {}
local editing, hooked = false, false

local function client()
  local dragon = EbonAPI.Ebonhold.Frame("DragonUI")

  if dragon and dragon.db and dragon.EditorMode and dragon.EditorSettings and dragon.RegisterEditableFrame then
    return dragon
  end
end

local function child(holder, key)
  if type(holder[key]) ~= "table" then holder[key] = {} end

  return holder[key]
end

local function places(dragon)
  if dragon then return child(dragon.db.profile, "widgets") end

  return child(Kit.saved(OWNER), "movers")
end

local function shared(dragon)
  return child(child(dragon.db.global, "sharedLayout"), "widgets")
end

local function save(name)
  local dragon = client()
  local point, _, _, x, y = entries[name].mover:GetPoint(1)

  places(dragon)[name] = { anchor = point, posX = x, posY = y }

  if dragon then shared(dragon)[name] = { anchor = point, posX = x, posY = y } end
end

local function default(entry)
  entry.mover:ClearAllPoints()

  if entry.place then
    entry.place(entry.mover)
  else
    entry.mover:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  end
end

local function place(name, entry)
  local saved = places(client())[name]

  if type(saved) ~= "table" or not (saved.anchor or saved.posX or saved.posY) then return default(entry) end

  local point = saved.anchor or "CENTER"

  entry.mover:ClearAllPoints()
  entry.mover:SetPoint(point, UIParent, point, saved.posX or 0, saved.posY or 0)
end

local function hold(name, entry, frame)
  entry.frame = frame

  if not frame.id or frame.editMode then return end

  local function refit() EditMode.Fit(name) end

  frame.editMode = true
  frame:HookScript("OnSizeChanged", refit)
  hooksecurefunc(frame, "SetScale", refit)
  Windows.entrust(frame, function()
    Windows.snap(frame)
    EditMode.Keep(name)
  end, function()
    default(entry)
    refit()
    save(name)
  end)
end

function EditMode.Fit(name, frame)
  local entry = entries[name]

  if frame and frame ~= entry.frame then hold(name, entry, frame) end

  frame = entry.frame

  local scale = frame:GetScale()

  entry.mover:SetSize(frame:GetWidth() * scale, frame:GetHeight() * scale)
  frame:ClearAllPoints()
  frame:SetPoint("CENTER", entry.mover, "CENTER", 0, 0)
end

function EditMode.Keep(name)
  local entry, dragon = entries[name], client()
  local mover, scale = entry.mover, entry.frame:GetScale()
  local left, bottom = entry.frame:GetLeft(), entry.frame:GetBottom()

  EditMode.Fit(name)

  if left and bottom then
    mover:ClearAllPoints()
    mover:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left * scale, bottom * scale)

    local point, x, y

    if dragon and dragon.GetQuadrantAnchor then point, x, y = dragon.GetQuadrantAnchor(mover) end

    if point then
      mover:ClearAllPoints()
      mover:SetPoint(point, UIParent, point, x, y)
    end
  else
    default(entry)
  end

  save(name)
end

local function reveal(dragon)
  for _, entry in pairs(entries) do
    if not editing or (entry.shown and not entry.shown()) then
      dragon.ShowUIFrame(entry.mover)
    elseif not dragon.frames[entry.mover] then
      dragon.HideUIFrame(entry.mover)
    end
  end
end

function EditMode.Sync()
  local dragon = client()

  if not dragon or not editing then return end

  if dragon.playerOff then
    reveal(dragon)
  else
    if not dragon.EditorSettings.SyncFrames() then dragon.EditorSettings.Rebuild() end
  end
end

function EditMode.Panel()
  return EbonAPI.Ebonhold.Frame("EbonholdEditModePanel")
end

function EditMode.IsActive()
  return editing
end

local function toggled()
  local panel, dragon = EditMode.Panel(), client()

  if not panel then
    if not InCombatLockdown() then
      EbonAPI.Problems.foreign(OWNER, "Edit Mode of ProjectEbonhold: missing EbonholdEditModePanel")
    end

    return
  end

  local open = panel:IsShown() and true or false

  if open == editing then return end

  editing = open

  if dragon and dragon.playerOff then
    if not open then
      if dragon.selectedEditorFrame then dragon.selectedEditorFrame:StopMovingOrSizing() end

      dragon.DeselectEditorFrame()

      for name in pairs(entries) do save(name) end
    end

    reveal(dragon)
  end

  EbonAPI:Emit("EDIT_MODE", open)
end

local function hook(dragon)
  if hooked then return end

  hooked = true

  local server = EbonAPI.Ebonhold.Raw()
  local manager = server and server.EditMode

  if manager and manager.Enter and manager.Exit then
    hooksecurefunc(manager, "Enter", toggled)
    hooksecurefunc(manager, "Exit", toggled)
  else
    EbonAPI.Problems.foreign(OWNER, "Edit Mode of ProjectEbonhold: missing Enter or Exit")
  end

  if dragon.EditorMode.ResetAllPositions then
    hooksecurefunc(dragon.EditorMode, "ResetAllPositions", function()
      if InCombatLockdown() then return end

      for name in pairs(entries) do shared(dragon)[name] = nil end
    end)
  end

  if dragon.ModuleRegistry and dragon.ModuleRegistry.Register then
    dragon.ModuleRegistry:Register(OWNER, EditMode, OWNER, "", {
      isEnabled = function() return true end,
      lifecycle = {
        refresh = function()
          Kit.afterCombat(function()
            for name, entry in pairs(entries) do place(name, entry) end
          end)
        end,
      },
    })
  end
end

function EditMode.Add(name, entry)
  local dragon = client()
  local known = places(dragon)[name]

  entries[name] = entry

  if entry.shown then
    local shown = entry.shown

    entry.shown = function()
      local on = shown()

      Lib.setShown(entry.mover, on)

      return on
    end
  end

  if dragon then
    if type(dragon.L) == "table" then rawset(dragon.L, name, entry.title()) end

    entry.mover = dragon.CreateUIFrame(1, 1, name)
  else
    entry.mover = CreateFrame("Frame", nil, UIParent)
  end

  if known or entry.place then
    EditMode.Fit(name)
    place(name, entry)
  else
    EditMode.Keep(name)
  end

  hold(name, entry, entry.frame)

  if dragon then
    dragon:RegisterEditableFrame({
      name = name,
      frame = entry.mover,
      configPath = { "widgets", name },
      editorVisible = entry.shown,
      hasTarget = entry.shown,
      resetPosition = function()
        places(dragon)[name] = nil
        default(entry)
      end,
      module = EditMode,
    })

    for _, row in ipairs(entry.settings) do row.key = name .. "." .. row.key end

    dragon.EditorSettings.Register(name, { title = entry.title, settings = entry.settings })
    hook(dragon)
  end

  return entry.mover
end

function EditMode.Remove(name)
  local entry, dragon = entries[name], client()

  entries[name] = nil
  places(dragon)[name] = nil

  if dragon then
    shared(dragon)[name] = nil
    dragon.EditableFrames[name] = nil
    dragon.EditorSettings.frames[name] = nil

    if dragon.selectedEditorFrame == entry.mover then dragon.DeselectEditorFrame() end

    dragon.ShowUIFrame(entry.mover)
  end

  entry.mover:Hide()
end

function EditMode.Slider(row)
  local set = row.set

  row.type = "slider"
  row.set = function(value)
    set(min(row.max, max(row.min, floor(value / row.step + 0.5) * row.step)))
  end

  return row
end
