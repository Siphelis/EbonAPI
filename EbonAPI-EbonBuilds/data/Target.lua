local _, ns = ...

local EbonAPI = EbonAPI
local type, tostring, pairs, wipe = type, tostring, pairs, wipe

local NAME_LENGTH = 32
local MAX_ECHOES = 79

local Target = {}
ns.Target = Target

local gen = ns.gen
local pending
local index, indexTarget, indexFavorites = {}, -1, -1

local function aimedIndex()
    if indexTarget ~= gen.target or indexFavorites ~= gen.favorites then
        indexTarget, indexFavorites = gen.target, gen.favorites
        wipe(index)
        local fav = ns.Favorites.Get(ns.db.char.targetBuild)
        local echoes = fav and fav.echoes
        if echoes then
            for i = 1, #echoes do
                local e = echoes[i]
                if index[e.spellId] == nil then index[e.spellId] = e end
            end
        end
    end
    return index
end

local function owned(spellId)
    local value = EbonAPI.State.GetOwned()
    local perks = value and value.perks
    local stack = 0
    if perks then
        for i = 1, #perks do
            local perk = perks[i]
            if perk.spellId == spellId then stack = perk.stack or 0 end
        end
    end
    return stack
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

function Target.Wants(spellId, quality)
    local e = aimedIndex()[spellId]
    if not e or e.avoid then return false end
    if quality and quality < (e.quality or 0) then return false end
    return owned(spellId) < (e.stacks or 1)
end

function Target.Contains(spellId)
    local e = aimedIndex()[spellId]
    return e ~= nil and not e.avoid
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
