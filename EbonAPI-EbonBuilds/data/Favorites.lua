local _, ns = ...

local EbonAPI = EbonAPI
local time, tostring, tonumber, pairs, wipe, sort = time, tostring, tonumber, pairs, wipe, table.sort
local concat, setmetatable = table.concat, setmetatable

local NAME_LENGTH = 32

local Favorites = {}
ns.Favorites = Favorites

ns.api:DB({ account = { favorites = {} } })

local gen = ns.gen
local listCache, listGen = {}, -1
local idBySig, sigGen = {}, -1
local sigs = setmetatable({}, { __mode = "k" })

function Favorites.CleanName(name)
    local text = tostring(name or ""):gsub("[|;:,]", "")
    return text:match("^%s*(.-)%s*$"):sub(1, NAME_LENGTH)
end
local CleanName = Favorites.CleanName

local function bySpell(a, b)
    return a.spellId < b.spellId
end

local function byName(a, b)
    local an, bn = (a.name or ""):lower(), (b.name or ""):lower()
    if an ~= bn then return an < bn end
    return tostring(a.id) < tostring(b.id)
end

local function copyEchoes(echoes)
    local out = {}
    if echoes then
        for i = 1, #echoes do
            local e = echoes[i]
            local spellId = tonumber(e.spellId or e[1])
            if spellId then
                local stacks = tonumber(e.stacks or e[3]) or 1
                if stacks < 1 then stacks = 1 end
                local quality = tonumber(e.quality or e[2])
                if not quality then
                    local entry = EbonAPI.EchoCatalog.Entry(spellId)
                    quality = entry and tonumber(entry.quality) or 0
                end
                local item = { spellId = spellId, quality = quality, stacks = stacks }
                if e.avoid == true then item.avoid = true end
                if e.locked == true then item.locked = true end
                out[#out + 1] = item
            end
        end
    end
    sort(out, bySpell)
    return out
end

local function same(fav, class, echoes)
    if (fav.class or "") ~= (class or "") then return false end
    local mine = fav.echoes
    if #mine ~= #echoes then return false end
    for i = 1, #mine do
        local a, b = mine[i], echoes[i]
        if a.spellId ~= b.spellId or a.quality ~= b.quality or a.stacks ~= b.stacks
            or (a.avoid and true or false) ~= (b.avoid and true or false) then
            return false
        end
    end
    return true
end

local function signature(entry)
    local echoes = copyEchoes(entry.echoes)
    local parts = { entry.class or "" }
    for i = 1, #echoes do
        local e = echoes[i]
        parts[i + 1] = e.spellId .. "." .. e.quality .. "." .. e.stacks
    end
    return concat(parts, "|")
end

function Favorites.IdOf(entry)
    if entry.kind == "favorite" then return entry.id end
    if sigGen ~= gen.favorites then
        wipe(idBySig)
        for id, fav in pairs(ns.db.account.favorites) do idBySig[signature(fav)] = id end
        sigGen = gen.favorites
    end
    local sig = entry.sig or sigs[entry]
    if not sig then
        sig = signature(entry)
        sigs[entry] = sig
    end
    return idBySig[sig]
end

function Favorites.List()
    if listGen ~= gen.favorites then
        wipe(listCache)
        local n = 0
        for _, fav in pairs(ns.db.account.favorites) do
            n = n + 1
            listCache[n] = fav
        end
        sort(listCache, byName)
        listGen = gen.favorites
    end
    return listCache
end

function Favorites.Get(id)
    if not id then return nil end
    return ns.db.account.favorites[id]
end

function Favorites.Add(data)
    if not data then return nil, "FAVORITE_EMPTY" end
    local echoes = copyEchoes(data.echoes)
    if #echoes == 0 then return nil, "FAVORITE_EMPTY" end
    local class = data.class
    if class == "" then class = nil end
    local store = ns.db.account.favorites
    for id, fav in pairs(store) do
        if same(fav, class, echoes) then return nil, "FAVORITE_DUPLICATE", id end
    end
    local id = ns.Builds.NewObjectId()
    local name = CleanName(data.name)
    if name == "" then name = id:sub(1, 8) end
    local source = data.source
    if source ~= "ebh1" and source ~= "recovered" and source ~= "player" then
        source = "player"
    end
    store[id] = {
        id        = id,
        name      = name,
        class     = class,
        echoes    = echoes,
        source    = source,
        createdAt = time(),
        owner     = data.owner,
    }
    ns.Changed("favorites", "added", id)
    return id
end

function Favorites.AddFromRecovered(rec)
    if not rec then return nil, "RECOVERED_NOT_FOUND" end
    return Favorites.Add({
        name   = rec.name,
        class  = rec.class,
        echoes = rec.echoes,
        source = "recovered",
        owner  = rec.name,
    })
end

function Favorites.AddFromBuild(buildId)
    local build = ns.Builds.Get(buildId)
    if not build then return nil, "BUILD_NOT_FOUND" end
    return Favorites.Add({
        name   = build.title,
        class  = build.class,
        echoes = ns.Builds.Echoes(build),
        source = "player",
        owner  = UnitName("player"),
    })
end

function Favorites.Remove(id)
    if not Favorites.Get(id) then return nil, "FAVORITE_NOT_FOUND" end
    ns.db.account.favorites[id] = nil
    ns.Changed("favorites", "removed", id)
    return true
end
