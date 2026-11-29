EbonBuilds.Target = EbonBuilds.Target or {}
local Target = EbonBuilds.Target

local NAME_LENGTH = 32
local MAX_ECHOES = 79
local callbacks = {}
local pending = nil
local initialized = false

local function CharStore()
    EbonAPIEbonBuildsCharDB = EbonAPIEbonBuildsCharDB or {}
    return EbonAPIEbonBuildsCharDB
end

local function Emit()
    for i = 1, #callbacks do
        callbacks[i]()
    end
end

local function Aimed()
    local id = CharStore().targetBuild
    if not id then return nil end
    return EbonBuilds.Favorites.Get(id)
end

local function Owned(spellId)
    local value = EbonAPI.State.GetOwned()
    local last
    for _, perk in ipairs(value and value.perks or {}) do
        if perk.spellId == spellId then last = perk end
    end
    return last and last.stack or 0
end

local function Finish(ok, reason)
    local current = pending
    pending = nil
    if current and current.onResult then
        current.onResult(ok, reason)
    end
end

local function FindSlot(name)
    local builds = EbonAPI.State.GetBuilds()
    local slots = builds and builds.slots
    if type(slots) ~= "table" then return nil end
    for _, entry in pairs(slots) do
        if entry.kind == "wishlist" and entry.name == name then
            return entry.slot
        end
    end
    return nil
end

local function Highlight(slot)
    EbonAPI.Actions.ActivatePerkLoadout(slot)
    Finish(true)
    Emit()
end

local function TryResolve(strict)
    if not pending or not pending.created then return end
    local slot = FindSlot(pending.name)
    if slot then
        Highlight(slot)
    elseif strict then
        Finish(false, "NOT_LISTED")
    end
end

local function BuildEchoes(fav)
    local out = {}
    for _, e in ipairs(fav.echoes or {}) do
        if #out >= MAX_ECHOES then break end
        local item = { spellId = e.spellId, stacks = e.stacks or 1 }
        if e.avoid == true then item.avoid = true end
        out[#out + 1] = item
    end
    return out
end

function Target.Get()
    local id = CharStore().targetBuild
    if id and EbonBuilds.Favorites.Get(id) then return id end
    return nil
end

function Target.Set(favoriteId, onResult)
    local fav = EbonBuilds.Favorites.Get(favoriteId)
    if not fav then
        if onResult then onResult(false, "NOT_FOUND") end
        return
    end
    CharStore().targetBuild = favoriteId
    Emit()
    local name = tostring(fav.name or ""):sub(1, NAME_LENGTH)
    pending = { name = name, onResult = onResult }
    local slot = FindSlot(name)
    if slot then
        Highlight(slot)
        return
    end
    local current = pending
    EbonAPI.Actions.CreateWishlist(name, BuildEchoes(fav), {
        slot = 0,
        onResult = function(result)
            if pending ~= current then return end
            if type(result) == "table" and result.ok then
                current.created = true
                TryResolve(false)
            else
                Finish(false, type(result) == "table" and result.reason or "FAILED")
            end
        end,
    })
end

function Target.Clear()
    CharStore().targetBuild = nil
    pending = nil
    EbonAPI.Actions.ActivatePerkLoadout(0)
    Emit()
end

function Target.CanAim(favoriteId)
    local fav = EbonBuilds.Favorites.Get(favoriteId)
    if not fav then return false, "NOT_FOUND" end
    local _, class = UnitClass("player")
    if fav.class ~= class then return false, "CLASS" end
    return true
end

function Target.CanAimBuild(build)
    if not build then return false, "NOT_FOUND" end
    local _, class = UnitClass("player")
    if build.class ~= class then return false, "CLASS" end
    return true
end

local function FindEcho(fav, spellId)
    for _, e in ipairs(fav.echoes or {}) do
        if e.spellId == spellId then return e end
    end
    return nil
end

function Target.Wants(spellId, quality)
    local fav = Aimed()
    if not fav then return false end
    local e = FindEcho(fav, spellId)
    if not e or e.avoid then return false end
    if quality and quality < (e.quality or 0) then return false end
    return Owned(spellId) < (e.stacks or 1)
end

function Target.Contains(spellId)
    local fav = Aimed()
    if not fav then return false end
    local e = FindEcho(fav, spellId)
    return e ~= nil and not e.avoid
end

function Target.Avoids(spellId)
    local fav = Aimed()
    if not fav then return false end
    local e = FindEcho(fav, spellId)
    return e ~= nil and e.avoid == true
end

function Target.Missing()
    local out = {}
    local fav = Aimed()
    if not fav then return out end
    for _, e in ipairs(fav.echoes or {}) do
        if not e.avoid then
            local missing = (e.stacks or 1) - Owned(e.spellId)
            if missing > 0 then
                out[#out + 1] = { spellId = e.spellId, quality = e.quality, missing = missing }
            end
        end
    end
    return out
end

function Target.OnChanged(fn)
    callbacks[#callbacks + 1] = fn
end

function Target.Init()
    if initialized then return end
    initialized = true
    EbonAPI:On("SERVER_BUILDS", function()
        TryResolve(true)
    end)
    EbonAPI:On("SERVER_PERKS", function()
        Emit()
    end)
    EbonBuilds.Favorites.OnChanged(function(kind, id)
        if kind == "removed" and id == CharStore().targetBuild then
            Target.Clear()
        end
    end)
end
