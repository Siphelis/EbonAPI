local NS = SkillTreeAutoLoad
local tostring = tostring

NS.Dense = NS.Dense or {}
local Data = {}
NS.Dense.Data = Data

NS.Text = function(key, tokens)
    local text = NS.L[key]
    for name, value in pairs(tokens or {}) do
        text = text:gsub("{" .. name .. "}", function() return tostring(value) end)
    end
    return text
end

local GRID_CELL = 96
NS.REASON_UNAVAILABLE = "DENSE_UNAVAILABLE"
local REASON_UNAVAILABLE = NS.REASON_UNAVAILABLE
local ICON_FIELD = 3
local floor, min, max = math.floor, math.min, math.max

Data.CELL = GRID_CELL
Data.Nodes = {}
Data.ById = {}
Data.Links = {}
Data.Hubs = {}
Data.Currencies = {}
Data.CurrencyCount = {}
Data.Bounds = nil
Data.Grid = {}

local built = false
local nodeHead, nodeNext = {}, {}
local linkHead, linkChain = {}, {}
local LINK_BASE = 65536
local gridMinX, gridMinY, gridCols, gridRows = 0, 0, 1, 1
local linkStamp, stampCounter = {}, 0
local iconCache, nameCache = {}, {}

local function CellOf(x, y)
    return floor(x / GRID_CELL), floor(y / GRID_CELL)
end

local function CellKey(cx, cy)
    return (cx - gridMinX) * gridRows + (cy - gridMinY)
end

local function CellRange(x0, y0, x1, y1)
    if x0 > x1 then x0, x1 = x1, x0 end
    if y0 > y1 then y0, y1 = y1, y0 end
    local ax, ay = CellOf(x0, y0)
    local bx, by = CellOf(x1, y1)
    return max(ax, gridMinX), max(ay, gridMinY), min(bx, gridMinX + gridCols - 1), min(by, gridMinY + gridRows - 1)
end

local function ReadRect(a, b, c, d)
    if type(a) == "table" then
        return a.x0 or a[1], a.y0 or a[2], a.x1 or a[3], a.y1 or a[4]
    end
    return a, b, c, d
end

local function BuildHubs(db)
    local hubs = db.classHubs
    if type(hubs) ~= "table" then return end
    local ids = {}
    for classId in pairs(hubs) do ids[#ids + 1] = classId end
    table.sort(ids)
    for i = 1, #ids do
        local hub = hubs[ids[i]]
        Data.Hubs[i] = { classId = ids[i], name = hub.name, x = hub.x, y = hub.y, color = hub.color, token = hub.token }
    end
end

local function BuildCurrencies()
    local known = {}
    local order = NS.Cost and NS.Cost.CURRENCIES or {}
    for i = 1, #order do
        local key = order[i].key
        if Data.CurrencyCount[key] then
            known[key] = true
            Data.Currencies[#Data.Currencies + 1] = key
        end
    end
    local extra = {}
    for key in pairs(Data.CurrencyCount) do
        if not known[key] then extra[#extra + 1] = key end
    end
    table.sort(extra)
    for i = 1, #extra do Data.Currencies[#Data.Currencies + 1] = extra[i] end
end

function Data.Build()
    if built then return true end
    local db = EbonAPI and EbonAPI.Ebonhold and EbonAPI.Ebonhold.TalentDatabase()
    db = db and db[0]
    if not (db and type(db.nodes) == "table") then return nil, REASON_UNAVAILABLE end

    local nodes, byId = db.nodes, NS.Core.GetNodeDefs()
    local minX, minY, maxX, maxY
    for i = 1, #nodes do
        local node = nodes[i]
        local x, y = node.x or 0, node.y or 0
        if not minX then
            minX, minY, maxX, maxY = x, y, x, y
        else
            minX, minY, maxX, maxY = min(minX, x), min(minY, y), max(maxX, x), max(maxY, y)
        end
        local currency = node.currency or "ash"
        Data.CurrencyCount[currency] = (Data.CurrencyCount[currency] or 0) + 1
    end
    Data.Nodes, Data.ById = nodes, byId
    Data.Bounds = { minX = minX or 0, minY = minY or 0, maxX = maxX or 0, maxY = maxY or 0 }

    local cx0, cy0 = CellOf(Data.Bounds.minX, Data.Bounds.minY)
    local cx1, cy1 = CellOf(Data.Bounds.maxX, Data.Bounds.maxY)
    gridMinX, gridMinY = cx0, cy0
    gridCols, gridRows = cx1 - cx0 + 1, cy1 - cy0 + 1

    for i = #nodes, 1, -1 do
        local node = nodes[i]
        local key = CellKey(CellOf(node.x or 0, node.y or 0))
        nodeNext[i], nodeHead[key] = nodeHead[key] or 0, i
    end

    local links, source = {}, db.links or {}
    for i = 1, #source do
        local a, b = byId[source[i][1]], byId[source[i][2]]
        if a and b and (a.x ~= b.x or a.y ~= b.y) then links[#links + 1] = source[i] end
    end

    local entry = 0
    for i = #links, 1, -1 do
        local a, b = byId[links[i][1]], byId[links[i][2]]
        local ax, ay, bx, by = CellRange(a.x, a.y, b.x, b.y)
        for cx = ax, bx do
            for cy = ay, by do
                local key = CellKey(cx, cy)
                entry = entry + 1
                linkChain[entry], linkHead[key] = (linkHead[key] or 0) * LINK_BASE + i, entry
            end
        end
    end
    Data.Links = links

    BuildHubs(db)
    BuildCurrencies()
    built = true
    return true
end

function Data.Grid:Query(x0, y0, x1, y1)
    x0, y0, x1, y1 = ReadRect(x0, y0, x1, y1)
    local out = {}
    if not (built and x0 and y0 and x1 and y1) then return out end
    if x0 > x1 then x0, x1 = x1, x0 end
    if y0 > y1 then y0, y1 = y1, y0 end
    local ax, ay, bx, by = CellRange(x0, y0, x1, y1)
    local nodes = Data.Nodes
    for cx = ax, bx do
        for cy = ay, by do
            local index = nodeHead[CellKey(cx, cy)] or 0
            while index > 0 do
                local node = nodes[index]
                local x, y = node.x or 0, node.y or 0
                if x >= x0 and x <= x1 and y >= y0 and y <= y1 then out[#out + 1] = node.id end
                index = nodeNext[index]
            end
        end
    end
    return out
end

function Data.LinksIn(x0, y0, x1, y1)
    x0, y0, x1, y1 = ReadRect(x0, y0, x1, y1)
    local out = {}
    if not (built and x0 and y0 and x1 and y1) then return out end
    if x0 > x1 then x0, x1 = x1, x0 end
    if y0 > y1 then y0, y1 = y1, y0 end
    stampCounter = stampCounter + 1
    local ax, ay, bx, by = CellRange(x0, y0, x1, y1)
    local links, byId = Data.Links, Data.ById
    for cx = ax, bx do
        for cy = ay, by do
            local entry = linkHead[CellKey(cx, cy)] or 0
            while entry > 0 do
                local chained = linkChain[entry]
                local index = chained % LINK_BASE
                if linkStamp[index] ~= stampCounter then
                    linkStamp[index] = stampCounter
                    local link = links[index]
                    local a, b = byId[link[1]], byId[link[2]]
                    if max(a.x, b.x) >= x0 and min(a.x, b.x) <= x1 and max(a.y, b.y) >= y0 and min(a.y, b.y) <= y1 then
                        out[#out + 1] = link
                    end
                end
                entry = (chained - index) / LINK_BASE
            end
        end
    end
    return out
end

local function FirstSpell(id)
    local node = Data.ById[id]
    return node and node.spells and node.spells[1]
end

function Data.IconOf(id)
    local cached = iconCache[id]
    if cached then return cached end
    local spell = FirstSpell(id)
    if not spell then return nil end
    local icon = select(ICON_FIELD, GetSpellInfo(spell))
    if icon then iconCache[id] = icon end
    return icon
end

function Data.NameOf(id)
    local cached = nameCache[id]
    if cached then return cached end
    local spell = FirstSpell(id)
    local name = spell and GetSpellInfo(spell)
    if name then
        nameCache[id] = name
        return name
    end
    local node = Data.ById[id]
    return node and node.name or nil
end
