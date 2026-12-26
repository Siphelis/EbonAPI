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

local targetSlot, targetName, targetDone
local renamed = {}

function IconWindow.Get(slot, name)
    local entry = ns.db.char.buildIcons[slot]
    if entry and entry.build == name and type(entry.icon) == "string" then
        return match(entry.icon, ICON_PATTERN)
    end
    return DEFAULT_ICON
end

function IconWindow.Reserved(slot)
    local entry = ns.db.char.buildIcons[slot]
    if entry and entry.pending then
        return entry.build, IconWindow.Get(slot, entry.build)
    end
end

function IconWindow.Reserve(slot, name, icon)
    local build = EbonAPI.Actions.sanitize(name or "")
    if build == "" then build = nil end
    ns.db.char.buildIcons[slot] = { icon = icon, build = build, pending = true }
    renamed[slot] = nil
end

local function settle()
    local data = EbonAPI.State.GetBuilds()
    local slots = type(data) == "table" and data.slots
    if type(slots) ~= "table" then return end
    local changed = false
    for slot, entry in pairs(ns.db.char.buildIcons) do
        local build = entry.pending and slots[slot]
        if type(build) == "table" and build.kind == "live" then
            if entry.build == nil or entry.build == build.name then
                entry.build = build.name
                entry.pending = nil
                changed = true
            elseif not renamed[slot] then
                renamed[slot] = EbonAPI.Actions.RenamePerkLoadout(slot, entry.build).sent == true
            end
        end
    end
    if changed then ns.Rail.Refresh() end
end

local function onServerBuilds()
    ns.api:After("build-rename", 1, settle)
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
    local icon = match(texture or "", ICON_PATTERN)
    if targetDone then
        targetDone(newName, icon)
        return
    end
    save(icon, newName)
end

function IconWindow.Open(slot, name, done)
    targetSlot, targetName, targetDone = slot, name, done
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

ns.api:On("SERVER_BUILDS", onServerBuilds)
