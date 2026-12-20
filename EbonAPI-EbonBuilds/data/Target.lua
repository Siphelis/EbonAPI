local _, ns = ...

local EbonAPI = EbonAPI
local type, tostring, pairs, wipe = type, tostring, pairs, wipe

local NAME_LENGTH = 32
local MAX_ECHOES = 79

local Target = {}
ns.Target = Target

ns.api:DB({ character = { targetFirst = {} } })

local gen = ns.gen
local pending
local index, groups, indexTarget, indexFavorites, indexSource = {}, {}, -1, -1, nil

local function keyOf(spellId)
    return EbonAPI.EchoCatalog.GroupKey(spellId) or spellId
end

local function aimedIndex()
    local source = EbonAPI.EchoCatalog.Database()
    if indexTarget ~= gen.target or indexFavorites ~= gen.favorites or indexSource ~= source then
        indexTarget, indexFavorites, indexSource = gen.target, gen.favorites, source
        wipe(index)
        wipe(groups)
        local fav = ns.Favorites.Get(ns.db.char.targetBuild)
        local echoes = fav and fav.echoes
        if echoes then
            for i = 1, #echoes do
                local e = echoes[i]
                if index[e.spellId] == nil then
                    index[e.spellId] = e
                    if not e.avoid then
                        local key = keyOf(e.spellId)
                        groups[key] = groups[key] or {}
                        groups[key][#groups[key] + 1] = e
                    end
                end
            end
        end
    end
    return index, groups
end

local function finish(ok, reason)
    local current = pending
    pending = nil
    if current and current.onResult then
        current.onResult(ok, reason)
    end
end

local function findSlot(name)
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

local function highlight(slot)
    EbonAPI.Actions.ActivatePerkLoadout(slot)
    finish(true)
    ns.Changed("target")
end

local function tryResolve(strict)
    if not pending or not pending.created then return end
    local slot = findSlot(pending.name)
    if slot then
        highlight(slot)
    elseif strict then
        finish(false, "NOT_LISTED")
    end
end

local function wishlistEchoes(fav)
    local out = {}
    local echoes = fav.echoes
    if echoes then
        for i = 1, #echoes do
            if #out >= MAX_ECHOES then break end
            local e = echoes[i]
            local item = { spellId = e.spellId, stacks = e.stacks or 1 }
            if e.avoid == true then item.avoid = true end
            out[#out + 1] = item
        end
    end
    return out
end

function Target.Get()
    local id = ns.db.char.targetBuild
    if id and ns.Favorites.Get(id) then return id end
    return nil
end

function Target.Set(favoriteId, onResult)
    local fav = ns.Favorites.Get(favoriteId)
    if not fav then
        if onResult then onResult(false, "NOT_FOUND") end
        return
    end
    if ns.db.char.targetBuild ~= favoriteId then wipe(ns.db.char.targetFirst) end
    ns.db.char.targetBuild = favoriteId
    ns.Changed("target")
    local name = tostring(fav.name or ""):sub(1, NAME_LENGTH)
    local current = { name = name, onResult = onResult }
    pending = current
    local slot = findSlot(name)
    if slot then
        highlight(slot)
        return
    end
    EbonAPI.Actions.CreateWishlist(name, wishlistEchoes(fav), {
        slot = 0,
        onResult = function(result)
            if pending ~= current then return end
            if type(result) == "table" and result.ok then
                current.created = true
                tryResolve(false)
            else
                finish(false, type(result) == "table" and result.reason or "FAILED")
            end
        end,
    })
end

function Target.Clear()
    ns.db.char.targetBuild = nil
    wipe(ns.db.char.targetFirst)
    pending = nil
    EbonAPI.Actions.ActivatePerkLoadout(0)
    ns.Changed("target")
end

function Target.CanAim(favoriteId)
    local fav = ns.Favorites.Get(favoriteId)
    if not fav then return false, "NOT_FOUND" end
    if fav.class ~= ns.Class() then return false, "CLASS" end
    return true
end

function Target.CanAimBuild(build)
    if not build then return false, "NOT_FOUND" end
    if build.class ~= ns.Class() then return false, "CLASS" end
    return true
end

function Target.Aimed(spellId)
    local exact, byGroup = aimedIndex()
    return exact[spellId], byGroup[keyOf(spellId)]
end

function Target.Index()
    return (aimedIndex())
end

function Target.IsFirst(spellId)
    return ns.db.char.targetFirst[keyOf(spellId)] == true
end

function Target.SetFirst(spellId, on)
    ns.db.char.targetFirst[keyOf(spellId)] = on and true or nil
    ns.Changed("target")
end

function Target.Avoids(spellId)
    local e = aimedIndex()[spellId]
    return e ~= nil and e.avoid == true
end

local function onBuilds()
    tryResolve(true)
end

local function onPerks()
    ns.Changed("target")
end

local function onFavorites(_, kind, id)
    if kind == "removed" and id == ns.db.char.targetBuild then
        Target.Clear()
    end
end

ns.Start("Target", function()
    ns.api:On("SERVER_BUILDS", onBuilds)
    ns.api:On("SERVER_PERKS", onPerks)
    ns.Watch("favorites", onFavorites)
end)
