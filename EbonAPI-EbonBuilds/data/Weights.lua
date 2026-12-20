local _, ns = ...

local Weights = {}
ns.Weights = Weights

local floor, type, tonumber = math.floor, type, tonumber
local wipe = wipe

local CLASS_ECHOES, CLASS_SPAN, SPEC_SPAN = 1000000, 10000, 3000

function Weights.ResolveBuild(build)
    if type(build) == "table" then return build end
    if build ~= nil then return ns.Builds.Get(build) end
    return nil
end

function Weights.IsOwnSpec(entry, classToken, spec)
    if type(entry) ~= "table" or not classToken then return false end
    local families = entry.families
    if type(families) ~= "table" then return false end
    local card = EbonAPI.ClientData.Spec(classToken, spec)
    local family = card and card.key
    if not family then return false end
    for i = 1, #families do
        if families[i] == family then return true end
    end
    return false
end

function Weights.EchoSpec(spellId)
    if type(spellId) ~= "number" or spellId < CLASS_ECHOES then return nil end
    local spec = floor((spellId - CLASS_ECHOES) % CLASS_SPAN / SPEC_SPAN) + 1
    return spec <= ns.K.SPECS and spec or nil
end

function Weights.PlayedSpec()
    local build = ns.Builds.GetActive()
    if build and build.spec and (build.class or ns.Class()) == ns.Class() then return build.spec end
    return ns.TalentSpec()
end

local badges = {}
local badgeClass, badgeSpec

function Weights.SpecBadge(entry)
    if type(entry) ~= "table" or type(entry.families) ~= "table" then return nil end
    local classToken, spec = ns.Class(), ns.Spec()
    if badgeClass ~= classToken or badgeSpec ~= spec then
        wipe(badges)
        badgeClass, badgeSpec = classToken, spec
    end
    local key = entry.id or entry
    local icon = badges[key]
    if icon == nil then
        if Weights.IsOwnSpec(entry, classToken, spec) then
            icon = EbonAPI.ClientData.Spec(classToken, spec).icon
        else
            local families = entry.families
            for i = 1, #families do
                local card = EbonAPI.ClientData.SpecByKey(families[i])
                if card then
                    icon = card.icon
                    break
                end
            end
        end
        badges[key] = icon or false
    end
    return icon or nil
end

function Weights.Default(entry, classToken, spec)
    if type(entry) ~= "table" then return 0 end
    local mask = tonumber(entry.classMask) or 0
    local card = classToken and EbonAPI.ClientData.Class(classToken)
    local bit = card and card.bit
    if mask ~= 0 and bit and floor(mask / bit) % 2 ~= 1 then return 0 end
    local rarity = floor(tonumber(entry.quality) or 0)
    if rarity < 0 then rarity = 0 elseif rarity > 4 then rarity = 4 end
    local weight = 1 + rarity
    if Weights.IsOwnSpec(entry, classToken, spec) then weight = weight + 2 end
    return weight
end

local draft = {}

function Weights.TakeDraft()
    local taken = draft
    draft = {}
    if next(taken) then return taken end
    return nil
end

function Weights.Get(echoName, build)
    local source = Weights.ResolveBuild(build)
    if build == nil then source = ns.Builds.GetActive() end
    local weights
    if source then
        weights = source.echoWeights
    elseif build == nil then
        weights = draft
    end
    local value = weights and weights[echoName]
    if type(value) == "number" then return value end
    local names = EbonAPI.EchoCatalog.Names()
    local entry = names and names[echoName]
    if not entry then return 0 end
    local reference = source or ns.Builds.GetActive()
    local classToken = reference and reference.class or ns.Class()
    local spec = reference and reference.spec or ns.Spec()
    return Weights.Default(entry, classToken, spec)
end

function Weights.Set(echoName, value, build)
    if type(value) ~= "number" then return end
    local intValue = floor(value)
    if intValue < 0 then return end
    local target
    if build ~= nil then
        target = Weights.ResolveBuild(build)
        if not target then return end
    else
        target = ns.Builds.GetActive()
    end
    local weights
    if target then
        weights = target.echoWeights
        if not weights then
            weights = {}
            target.echoWeights = weights
        end
    else
        weights = draft
    end
    if weights[echoName] == intValue then return end
    weights[echoName] = intValue
    if not target then
        ns.Changed("active")
    elseif target == ns.Builds.GetActive() then
        ns.Changed("active", target.id)
    end
end
