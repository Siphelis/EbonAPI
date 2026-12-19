local _, ns = ...

local EbonAPI = EbonAPI
local strtrim, tonumber, tostring, type = strtrim, tonumber, tostring, type
local concat = table.concat

local Codec = {}
ns.Codec = Codec

local function fail(code, facts)
    return nil, code, ns.api:Problem("IMPORT." .. code, facts)
end

function Codec.ParseEBH1(text)
    if type(text) ~= "string" then return fail("EBH1_BAD_FORMAT") end
    text = strtrim(text)
    if text:sub(1, 5) ~= "EBH1:" then return fail("EBH1_BAD_FORMAT") end
    local list, rest = text:match("^EBH1:([^:]*):?(.*)$")
    list = list:gsub("%s+", "")
    if list == "" then return fail("EBH1_EMPTY") end

    local class, name
    local head, tail = rest:match("^([^:]*):(.*)$")
    if head then
        class, name = head:upper():gsub("[^A-Z]", ""), tail
        if class ~= "" and not EbonAPI.ClientData.Class(class) then
            return fail("EBH1_BAD_CLASS", { class = head })
        end
    elseif EbonAPI.ClientData.Class(rest) then
        class = rest
    else
        name = rest
    end
    if class == "" then class = nil end

    local echoes = {}
    local tokens = 0
    for token in list:gmatch("[^,]+") do
        tokens = tokens + 1
        local id, quality, stacks, flag = token:match("^(%d+)%.(%d+)%.(%d+)%.(%d+)$")
        if id then
            if flag ~= "1" then id = nil end
        else
            id, quality, stacks = token:match("^(%d+)%.(%d+)%.?(%d*)$")
            flag = nil
        end
        if id then
            echoes[#echoes + 1] = {
                spellId = tonumber(id),
                quality = tonumber(quality),
                stacks  = tonumber(stacks) or 1,
                avoid   = flag and true or nil,
            }
        end
    end
    if #echoes == 0 then return fail("EBH1_NO_ECHOES", { tokens = tokens }) end

    name = ns.Favorites.CleanName(name)
    if name == "" then return fail("EBH1_NO_NAME") end

    return {
        class = class,
        name = name,
        echoes = echoes,
        refused = tokens - #echoes,
        classMismatch = class ~= nil and class ~= ns.Class(),
    }
end

function Codec.ImportEBH1(text)
    local parsed, code, problem = Codec.ParseEBH1(text)
    if not parsed then return nil, code, problem end

    local id, reason, existing = ns.Favorites.Add({
        name = parsed.name,
        class = parsed.class,
        echoes = parsed.echoes,
        source = "ebh1",
    })
    if not id then
        if reason == "FAVORITE_DUPLICATE" then
            return nil, "DUPLICATE", ns.api:Problem("IMPORT.DUPLICATE", { id = existing })
        end
        return nil, reason, ns.api:Problem("IMPORT." .. tostring(reason))
    end

    return id, {
        added = #parsed.echoes,
        refused = parsed.refused,
        classMismatch = parsed.classMismatch,
        class = parsed.class,
        name = parsed.name,
    }
end

function Codec.ExportEBH1(source)
    local echoes, class, name
    if type(source) == "table" then
        echoes = source.echoes
        class = source.class or ""
        name = source.name
    else
        local build = ns.Builds.Get(source)
        if not build then return nil, "BUILD_NOT_FOUND" end
        echoes = ns.Builds.Echoes(build)
        class = build.class and build.class ~= "" and build.class or ns.Class() or ""
        name = build.title
    end
    if type(echoes) ~= "table" or #echoes == 0 then return nil, "EXPORT_EMPTY" end
    local tokens = {}
    local catalog = EbonAPI.EchoCatalog
    for i = 1, #echoes do
        local echo = echoes[i]
        local data = catalog.Entry(echo.spellId)
        local quality = echo.quality or data and data.quality or 0
        local token = echo.spellId .. "." .. quality .. "." .. (echo.stacks or 1)
        if echo.avoid then token = token .. ".1" end
        tokens[i] = token
    end
    return "EBH1:" .. concat(tokens, ",") .. ":" .. class .. ":" .. ns.Favorites.CleanName(name)
end
