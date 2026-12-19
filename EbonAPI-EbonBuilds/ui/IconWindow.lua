local _, ns = ...

local L = ns.L
local match = string.match

local DEFAULT_ICON = "Spell_Shadow_SoulGem"
local ICON_DIR = "Interface\\Icons\\"
local ICON_PATTERN = "[^\\/]*$"

local IconWindow = {}
ns.IconWindow = IconWindow

IconWindow.DEFAULT_ICON = DEFAULT_ICON

ns.api:DB({ character = { buildIcons = {} } })

local targetSlot, targetName

function IconWindow.Get(slot, name)
    local entry = ns.db.char.buildIcons[slot]
    if entry and entry.build == name and type(entry.icon) == "string" then
        return match(entry.icon, ICON_PATTERN)
    end
    return DEFAULT_ICON
end

local function save(icon, name)
    local entries = ns.db.char.buildIcons
    if name == nil or name == "" then
        name = targetName
    end
    if name ~= targetName then
        local rename = EbonAPI.Actions and EbonAPI.Actions.RenamePerkLoadout
        if rename then
            rename(targetSlot, name)
        end
    end
    if icon == DEFAULT_ICON then
        entries[targetSlot] = nil
    else
        entries[targetSlot] = { icon = icon, build = name }
    end
    ns.Rail.Refresh()
end

local function accept(newName, texture)
    save(match(texture or "", ICON_PATTERN), newName)
end

local function hide()
    EbonAPI.IconPicker.Close()
end

function IconWindow.Open(slot, name)
    targetSlot, targetName = slot, name
    ns.Shell.OpenFloat("iconchoice")
    EbonAPI.IconPicker.Open({
        name = name or "",
        current = ICON_DIR .. IconWindow.Get(slot, name),
        title = L.ICONWIN_TITLE,
        default = {
            icon = ICON_DIR .. DEFAULT_ICON,
            text = L.ICONWIN_DEFAULT,
            tip = L.ICONWIN_DEFAULT_TIP,
        },
        onAccept = accept,
    })
end

ns.Shell.RegisterFloat("iconchoice", { hide = hide })
