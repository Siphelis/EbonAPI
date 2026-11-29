local DEFAULT_ICON = "Spell_Shadow_SoulGem"
local ICON_DIR = "Interface\\Icons\\"

local target = {}

local function T(key, fallback)
    local L = EbonBuilds.L
    local value = L and L[key]
    if type(value) == "string" and value ~= key then
        return value
    end
    return fallback
end

local function store()
    EbonAPIEbonBuildsCharDB = EbonAPIEbonBuildsCharDB or {}
    local data = EbonAPIEbonBuildsCharDB
    data.buildIcons = data.buildIcons or {}
    return data.buildIcons
end

local IconWindow = {}
EbonBuilds.Pe.IconWindow = IconWindow

IconWindow.DEFAULT_ICON = DEFAULT_ICON

function IconWindow.Get(slot, name)
    local entry = store()[slot]
    if entry and entry.build == name and type(entry.icon) == "string" then
        return string.match(entry.icon, "[^\\/]*$")
    end
    return DEFAULT_ICON
end

local function save(icon, name)
    local entries = store()
    if name == nil or name == "" then
        name = target.name
    end
    if name ~= target.name then
        local rename = EbonAPI.Actions and EbonAPI.Actions.RenamePerkLoadout
        if rename then
            rename(target.slot, name)
        end
    end
    if icon == DEFAULT_ICON then
        entries[target.slot] = nil
    else
        entries[target.slot] = { icon = icon, build = name }
    end
    local Rail = EbonBuilds.Pe.Rail
    if Rail and Rail.Refresh then
        Rail.Refresh()
    end
end

function IconWindow.Open(slot, name)
    target.slot, target.name = slot, name
    EbonBuilds.Pe.Registry.OpenFloat("iconchoice")
    EbonAPI.IconPicker.Open({
        name = name or "",
        current = ICON_DIR .. IconWindow.Get(slot, name),
        title = T("ICONWIN_TITLE", "Name and icon"),
        default = {
            icon = ICON_DIR .. DEFAULT_ICON,
            text = T("ICONWIN_DEFAULT", "Default icon"),
            tip = T("ICONWIN_DEFAULT_TIP", "Icon shown by Project Ebonhold."),
        },
        onAccept = function(newName, texture)
            save(string.match(texture or "", "[^\\/]*$"), newName)
        end,
    })
end

EbonBuilds.Pe.Registry.RegisterFloat("iconchoice", {
    hide = function()
        EbonAPI.IconPicker.Close()
    end,
})
